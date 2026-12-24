extends RefCounted
## Sessão de teste do painel Dev (docs/design/PAINEL_DEV.md). Vive no campo de
## treino: a ficha é copiada na entrada, o salvamento usa a cópia e a saída a devolve.
## Todo comando passa por "dev.command", e só o anfitrião manda.

const MAX_LEVEL := 50
const MAX_FOES := 20
const NORMAL := -1.0          # recarga sem mexer
const RECHARGES := [-1.0, 0.0, 3.0, 10.0, 30.0]
const RESETS := [0.0, 3.0, 5.0, 10.0, 30.0]
const NEAR := 12.0            # distância mínima entre o mob novo e um jogador

## Recarga de teste para especial e domínio, em segundos. NORMAL não mexe.
var recharge := NORMAL
## Segundos sem causar dano até o contador zerar sozinho. 0 desliga.
var auto_reset := 0.0

var _combat: GameModule
var _rest := {}               # player_id -> recarga do especial no quadro anterior
var _cool := {}               # player_id -> recarga do domínio no quadro anterior
var _dealt := {}              # player_id -> [dano visto, segundos desde a última mudança]


func _init(combat: GameModule) -> void:
	_combat = combat


func setup() -> void:
	GameSession.register_handler("dev.command", _on_command)


## true com a sessão de teste aberta.
func active() -> bool:
	return _training().on() and _training().target == Training.DEV


func _on_command(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not DevGate.allowed():
		return Intent.fail("dev_off")
	if not GameSession.is_authority() or pid != GameSession.local_player_id:
		return Intent.fail("host_only")
	if _world().actor(pid).is_empty() or _combat.player(pid).is_empty():
		return Intent.fail("not_in_world")
	var order: Dictionary = intent.payload
	var what := str(order.get("do", ""))
	if what == "start":
		return _result(_start(pid))
	if not active():
		return Intent.fail("not_testing")
	match what:
		"leave":
			_world().travel_to("vila")
			return Intent.ok()
		"restart":
			_restart()
			return Intent.ok()
		"restore":
			_restore()
			return Intent.ok()
		"clear":
			_training().clear_field()
			return Intent.ok()
		"rest":
			_end_rests()
			return Intent.ok()
		"recharge":
			if not _is_time(order.get("seconds"), NORMAL):
				return Intent.fail("bad_value")
			recharge = float(order.seconds)
			if recharge == 0.0:
				_end_rests()
			return Intent.ok()
		"zero":
			_zero()
			return Intent.ok()
		"auto_reset":
			if not _is_time(order.get("seconds"), 0.0):
				return Intent.fail("bad_value")
			auto_reset = float(order.seconds)
			_dealt.clear()
			return Intent.ok()
		"level":
			return _result(_set_level(pid, order.get("level")))
		"character":
			return _result(_set_character(pid, order.get("id")))
		"passive", "power", "domain":
			return _result(_set_power(pid, what, order.get("id")))
		"weapon":
			return _result(_give_weapon(pid, order.get("id")))
		"elixir":
			return _result(_give_elixir(pid, order.get("id"), order.get("slot")))
		"spawn":
			return _spawn(order)
	return Intent.fail("unknown_command")


static func _result(error: String) -> Dictionary:
	return Intent.ok() if error == "" else Intent.fail(error)


static func _is_time(value: Variant, least: float) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and float(value) >= least and float(value) <= 600.0


# --- Entrar, reiniciar e sair


func _start(pid: String) -> String:
	if _training().on():
		return "already_training"
	if _world().map == null or _world().map.area not in ["vila", "arredores"]:
		return "not_in_city"
	var err := _training().open(pid, Training.DEV)
	if err != "":
		return err
	recharge = NORMAL
	auto_reset = 0.0
	_combat.tick(0.0)  # o combate troca de mapa agora, e os comandos já valem
	_open_everything()
	return ""


## Todos os poderes liberados, só na ficha emprestada. `dev` impede que ela libere
## personagem no aparelho.
func _open_everything() -> void:
	var rewards := {}
	for lineage: String in DataRegistry.list_ids("lineages"):
		rewards[lineage] = Unlocks.CHARACTER
	for pid: String in _world().player_ids():
		_training().keep(pid)
		var sheet: Dictionary = _character().sheet(pid)
		sheet["dev"] = true
		sheet["unlocks"] = {"rewards": rewards.duplicate(), "met": Array(DataRegistry.list_ids("lineages")), "tutorial": Unlocks.DONE}
		_character()._powers_changed(pid)


## Volta à ficha de antes do teste e começa outro do zero.
func _restart() -> void:
	for pid: String in _world().player_ids():
		_drop_power(pid)
		_training().release(pid)
	_open_everything()
	recharge = NORMAL
	auto_reset = 0.0
	_training().restart()
	_restore()
	_end_rests()
	_zero()


func _restore() -> void:
	for pid: String in _world().player_ids():
		var p: Dictionary = _combat.player(pid)
		if p.is_empty():
			continue
		if p.down:
			p.down = false
			_world().set_frozen(pid, false)
		p.max_hp = _combat.full_hp(pid)
		p.hp = float(p.max_hp)
		p.max_shield = int(_combat._stats(pid).max_shield)
		p.shield = float(p.max_shield)
		p.max_alcoholism = int(_combat._stats(pid).max_alcoholism)
		p.alcoholism = float(p.max_alcoholism)


# --- Recargas e contador


func _end_rests() -> void:
	for pid: String in _world().player_ids():
		var p: Dictionary = _combat.player(pid)
		if not p.is_empty():
			_combat._powers.shorten_rest(p, p.power_rest)
		_ready_domain(pid)


## O domínio pede a barra cheia: zerar a recarga também a enche.
func _ready_domain(pid: String) -> void:
	_combat.domain.bind_player(pid)
	var d: Dictionary = _combat.domain.players.get(pid, {})
	if not d.is_empty():
		d.merge({"cool": 0.0, "fatigue": 0.0, "charge": 100.0}, true)


func _zero() -> void:
	_training().zero()
	_dealt.clear()


## Chamado pelo treino, depois de tudo o que o combate fez no quadro.
func tick(dt: float) -> void:
	for pid: String in _world().player_ids():
		var p: Dictionary = _combat.player(pid)
		if p.is_empty():
			continue
		if recharge != NORMAL:
			_hold_recharge(pid, p)
		_rest[pid] = p.power_rest
		_cool[pid] = float(_combat.domain.players.get(pid, {}).get("cool", 0.0))
		_watch_damage(pid, dt)


## Uma recarga que acabou de começar passa a durar o tempo de teste.
func _hold_recharge(pid: String, p: Dictionary) -> void:
	if p.power_rest > float(_rest.get(pid, 0.0)):
		var until_ready: bool = p.after != "" and is_equal_approx(p.after_left, p.power_rest)
		p.power_rest = recharge
		if until_ready:
			p.after_left = recharge
	var d: Dictionary = _combat.domain.players.get(pid, {})
	if d.is_empty() or pid == _combat.domain.owner:
		return
	if float(d.cool) > float(_cool.get(pid, 0.0)):
		d.merge({"cool": recharge, "fatigue": minf(d.fatigue, recharge)}, true)
	if d.cool <= 0.0:
		d.charge = 100.0


func _watch_damage(pid: String, dt: float) -> void:
	if auto_reset <= 0.0 or not _training().rows.has(pid):
		return
	var damage := int(_training().rows[pid].damage)
	var seen: Array = _dealt.get_or_add(pid, [damage, 0.0])
	seen[1] = seen[1] + dt if seen[0] == damage else 0.0
	seen[0] = damage
	if seen[1] >= auto_reset and damage > 0:
		_training().rows.erase(pid)
		_dealt.erase(pid)


# --- Personagem e equipamento


## Quanto cada atributo já cresceu sozinho até `level`.
static func _grown(lineage: String, level: int) -> Dictionary:
	var out := {}
	for step in range(2, level + 1):
		CharacterRules._grow(out, DataRegistry.get_def("lineages", lineage), step)
	return out


## Refaz os atributos a partir da ficha guardada: assim dá para subir e descer.
func _rebuild(pid: String, level: int) -> void:
	var before: Dictionary = _training().saved(pid)
	var sheet: Dictionary = _character().sheet(pid)
	var old := _grown(before.identity.lineage, int(before.progression.level))
	var new := _grown(sheet.identity.lineage, level)
	var cap := int(CharacterRules.balance().attribute_cap)
	for id: String in DataRegistry.list_ids("attributes"):
		sheet.progression.attributes[id] = clampi(int(before.progression.attributes.get(id, 0)) - int(old.get(id, 0)) + int(new.get(id, 0)), 1, cap)
	sheet.progression.level = level
	sheet.progression.xp = 0
	Evolution.sync(sheet.progression)
	_character()._powers_changed(pid)
	_restore()


func _set_level(pid: String, level: Variant) -> String:
	if not (level is int and level >= 1 and level <= MAX_LEVEL):
		return "bad_value"
	_rebuild(pid, level)
	return ""


## Uma linhagem, ou "personalizavel".
func _set_character(pid: String, id: Variant) -> String:
	if not (id is String and (id == "personalizavel" or DataRegistry.has_def("lineages", id))):
		return "bad_value"
	var sheet: Dictionary = _character().sheet(pid)
	var identity: Dictionary = sheet.identity
	var before: Dictionary = _training().saved(pid).identity
	identity.erase("casual")
	if id == "personalizavel":
		if before.get("custom", false):
			identity.assign(before.duplicate(true))
		else:
			var l := DataRegistry.get_def("lineages", identity.lineage)
			identity.merge({"custom": true, "race": "humano", "passive": l.passive, "power": l.power,
				"appearance": {"skin": "humano_medio", "hair": "tranca", "hair_color": "rosa", "eye": "azul", "hat": "chapeu",
					"outfit": "manto", "cloth": "teal", "accessory": "capa", "gear": "palha"}}, true)
	else:
		for key: String in ["custom", "passive", "power"]:
			identity.erase(key)
		var l := DataRegistry.get_def("lineages", id)
		identity.merge({"lineage": id, "race": l.body, "appearance": (l.appearance as Dictionary).duplicate(true)}, true)
	_drop_power(pid)
	_rebuild(pid, int(sheet.progression.level))
	return ""


## Desliga o poder e o domínio em uso, que são do personagem de antes.
func _drop_power(pid: String) -> void:
	var p: Dictionary = _combat.player(pid)
	if p.power != "":
		_combat._powers.finish(pid)
	_combat._powers.shorten_rest(p, p.power_rest)
	if _combat.domain.owner != "":
		_combat.domain.stop()


func _set_power(pid: String, what: String, id: Variant) -> String:
	if not (id is String and DataRegistry.has_def("lineages", id)):
		return "bad_value"
	var identity: Dictionary = _character().sheet(pid).identity
	if not identity.get("custom", false):
		return "not_custom"
	if what == "domain" and Unlocks.domain_for(id) == "":
		return "no_domain"
	var key := "passive" if what == "passive" else "power"
	if key == "power":
		_drop_power(pid)
	identity[key] = DataRegistry.get_def("lineages", id)[key]
	_character()._powers_changed(pid)
	if what == "domain":
		_ready_domain(pid)
	return ""


func _give_weapon(pid: String, id: Variant) -> String:
	if not (id is String and DataRegistry.has_def("weapons", id)):
		return "bad_value"
	_forge().lend(pid, id)
	return ""


func _give_elixir(pid: String, id: Variant, slot: Variant) -> String:
	var potions: Array = _alchemy().potions(pid)
	if not (id is String and DataRegistry.has_def("seals", id) and slot is int and slot >= 0 and slot < potions.size()):
		return "bad_value"
	_alchemy()._load_seal(potions[slot], id)
	potions[slot].doses = int(_alchemy()._rules().doses)
	return ""


# --- Mobs


## Todos os mobs que dá para gerar, bonecos incluídos.
static func foes() -> Array:
	return DataRegistry.list_defs("enemies")


## "" se um mob cabe neste ponto do chão. A marca na tela usa a mesma conta.
func spot_error(point: Vector2) -> String:
	if not active():
		return "not_testing"
	if not point.is_finite():
		return "bad_spot"
	var map: DungeonMap = _world().map
	var cell := VillageMap.cell_of(point)
	if not map.rooms[0].rect.has_point(cell) or not map.is_free(cell) or not _world()._fits(point):
		return "bad_spot"
	for pid: String in _world().player_ids():
		if _world().actor(pid).position.distance_to(point) < NEAR:
			return "on_player"
	return ""


func _spawn(order: Dictionary) -> Dictionary:
	var type: Variant = order.get("type")
	var level: Variant = order.get("level")
	if not (type is String and DataRegistry.has_def("enemies", type)):
		return Intent.fail("unknown_foe")
	if not (level is int and level >= 1 and level <= MAX_LEVEL):
		return Intent.fail("bad_value")
	for key: String in ["x", "y"]:
		if not (order.get(key) is float or order.get(key) is int):
			return Intent.fail("bad_spot")
	var point := Vector2(order.x, order.y)
	var err := spot_error(point)
	if err != "":
		return Intent.fail(err)
	if _combat.enemies.values().filter(func(e: Dictionary) -> bool: return e.state != _combat.State.DEFEATED).size() >= MAX_FOES:
		return Intent.fail("too_many")
	var e: Dictionary = _combat.arrive(_world().map.rooms[0], type, point, level)
	if e.def.behavior == "chefe":
		e.rank = "chefe"
	e.cooldown = maxf(e.cooldown, Training.START_GRACE)
	return Intent.ok({"id": e.id})


func _training() -> Training:
	return _combat.training


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func _forge() -> GameModule:
	return ModuleRegistry.get_module("forge")


func _alchemy() -> GameModule:
	return ModuleRegistry.get_module("alchemy")
