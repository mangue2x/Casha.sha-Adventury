extends GameModule
## Módulo 07 — pets: os animais que acompanham o jogador. Têm uma vaga própria,
## separada da do Primordial (balance.json > pets.with_primordial), e ajudam
## menos do que ele. Espécies em data/pets.json; a ficha guarda em sheet.pets
## {active, team, owned: {espécie: {instance_id, name, level, xp, ...}}}.
##
## O pet nunca se perde: sem vida ele cansa, descansa e volta.

const SCENT := 220.0  # alcance do faro na vila, em pixels
const PLACE_KIND := "companheiros"
const MODES := {"seguir": "Seguir", "ficar": "Ficar", "atacar": "Atacar alvo", "proteger": "Proteger", "recuar": "Recuar"}
const FOLLOW := 26.0
const TELEPORT := 170.0
const STAY_LEASH := 260.0
const STUCK_S := 1.0
const SWARM_S := 0.6
const EFFECT_RADIUS := 80.0
const CUDDLE_RANGE := 34.0
const HOLD_S := 1.6          # tempo do carinho e de um achado
const FIND_WALK := 160.0     # quanto o dono anda entre dois achados
const NAME_MAX := 12
const FRAJOLA_PREVIEW_SHEET := "res://assets/pets/frajola_previa.png"

## player_id -> pet em campo. O host simula; o cliente recebe pela rede.
var out: Dictionary = {}

var _map: VillageMap = null


func _init() -> void:
	id = "pets"
	agent = 7
	title = "Pets"
	version = "0.1.0"
	status = Status.WIP
	dependencies = ["core", "character", "world", "combat", "quests"]


func setup() -> void:
	GameSession.register_handler("pets.choose", _on_choose)
	GameSession.register_handler("pets.rename", _on_rename)
	GameSession.register_handler("pets.look", _on_look)
	GameSession.register_handler("pets.wear", _on_wear)
	GameSession.register_handler("pets.spec", _on_spec)
	GameSession.register_handler("pets.train", _on_train)
	GameSession.register_handler("pets.team", _on_team)
	GameSession.register_handler("pets.mode", _on_mode)
	GameSession.register_handler("pets.special", _on_special)
	GameSession.register_handler("pets.cuddle", _on_cuddle)
	EventBus.entity_defeated.connect(_on_entity_defeated)
	EventBus.expedition_completed.connect(_on_expedition_completed)


# --- Consultas


static func rules() -> Dictionary:
	return DataRegistry.get_def("balance", "pets")


static func def(species: String) -> Dictionary:
	return DataRegistry.get_def("pets", species)


func owned(player_id: String) -> Dictionary:
	return _character().sheet(player_id).get("pets", {}).get("owned", {})


## Dados de um pet do jogador, ou {}.
func entry(player_id: String, species: String) -> Dictionary:
	return owned(player_id).get(species, {})


## Espécie escolhida para acompanhar, ou "".
func active(player_id: String) -> String:
	var species := str(_character().sheet(player_id).get("pets", {}).get("active", ""))
	return species if owned(player_id).has(species) and DataRegistry.has_def("pets", species) else ""


## A escolhida que está mesmo em campo. Com with_primordial desligado, o pet
## espera em casa enquanto um Primordial acompanha.
func walking(player_id: String) -> String:
	if not rules().with_primordial and _companions().active(player_id) != "":
		return ""
	return active(player_id)


static func xp_goal(level: int) -> int:
	return int(rules().xp_base) * level


## Nível de afinidade, de 0 a 4.
static func bond(e: Dictionary) -> int:
	var level := 0
	for i in rules().affinity.steps.size():
		if int(e.get("affinity", 0)) >= int(rules().affinity.steps[i]):
			level = i
	return level


## Forma mais avançada que o nível já abriu.
static func top_form(e: Dictionary) -> int:
	var form := 0
	for i in rules().forms.size():
		if int(e.get("level", 1)) >= int(rules().forms[i][0]):
			form = i
	return form


## Forma mostrada: a que o dono escolheu, ou a mais nova (-1).
static func form(e: Dictionary) -> int:
	var chosen := int(e.get("form", -1))
	return top_form(e) if chosen < 0 else mini(chosen, top_form(e))


static func texture(species: String, form_index: int) -> Texture2D:
	# O desenho aprovado vale nas quatro evoluções. As folhas anteriores ficam
	# guardadas e as regras da evolução continuam usando o nível da ficha.
	if species == "frajola":
		return load(FRAJOLA_PREVIEW_SHEET)
	return load("res://assets/pets/%s%s.png" % [species, "" if form_index == 0 else "_%d" % form_index])


static func _spec(e: Dictionary, key: String) -> float:
	return float(rules().specs.get(e.get("spec", ""), {}).get(key, 0.0))


## Vida, ataque, defesa e velocidade com nível, especialização e melhoria.
static func stats(species: String, e: Dictionary) -> Dictionary:
	var r := rules()
	var d := def(species)
	var level := int(e.get("level", 1))
	var better := 1.0 + (float(r.improve_pct) / 100.0 if level >= int(r.improve_level) else 0.0)
	return {
		"hp": roundi(float(d.hp) * better * (1.0 + float(r.hp_level_pct) * (level - 1) / 100.0) * (1.0 + _spec(e, "hp_pct") / 100.0)),
		"attack": float(d.attack) * float(r.power) * better * (1.0 + float(r.power_level_pct) * (level - 1) / 100.0) * (1.0 + _spec(e, "attack_pct") / 100.0),
		"defense": float(d.defense) * better * (1.0 + _spec(e, "defense_pct") / 100.0),
		"speed": float(d.speed),
	}


## Valor da passiva, com afinidade e especialização. Em "recurso" o valor é um
## tempo, então o bônus encurta.
static func passive_value(species: String, e: Dictionary) -> float:
	var passive: Dictionary = def(species).passive
	var bonus := 1.0 + (bond(e) * float(rules().affinity.passive_pct) + _spec(e, "passive_pct")) / 100.0
	return float(passive.value) / bonus if passive.effect == "recurso" else float(passive.value) * bonus


static func special_rest(species: String, e: Dictionary) -> float:
	return float(def(species).special.rest) * (1.0 + _spec(e, "rest_pct") / 100.0)


static func special_value(species: String, e: Dictionary) -> float:
	return float(def(species).special.value) * (float(rules().advanced_mult) if int(e.get("level", 1)) >= int(rules().advanced_level) else 1.0)


## Os acessórios com prize também pedem a conquista do arcade.
static func accessory_open(e: Dictionary, item: String, player_id := GameSession.local_player_id) -> bool:
	for a: Dictionary in rules().accessories:
		if a.id == item:
			return int(e.get("level", 1)) >= int(a.level) and bond(e) >= int(a.affinity) \
				and (not a.has("prize") or ModuleRegistry.get_module("arcade").has_prize(player_id, a.prize))
	return false


static func train_price(e: Dictionary) -> int:
	return int(rules().train.coins) + int(rules().train.coins_level) * int(e.get("level", 1))


func at_house(player_id: String) -> bool:
	return DataRegistry.get_def("places", _world().near_place(player_id)).get("kind", "") == PLACE_KIND


# --- Ajuda ao dono, lida pelo combate


func _awake(player_id: String) -> Dictionary:
	var f: Dictionary = out.get(player_id, {})
	return {} if f.is_empty() or f.tired > 0.0 else f


func _help(player_id: String, passive: String, effect: String) -> float:
	var f := _awake(player_id)
	if f.is_empty():
		return 0.0
	var e := entry(player_id, f.species)
	var total := passive_value(f.species, e) if def(f.species).passive.effect == passive else 0.0
	if f.fx == effect and f.fx_left > 0.0:
		total += special_value(f.species, e)
	return total


func dodge_pct(player_id: String) -> float:
	return _help(player_id, "esquiva", "-")


func speed_pct(player_id: String) -> float:
	return _help(player_id, "velocidade", "velocidade")


func defense(player_id: String) -> float:
	var guard: bool = _awake(player_id).get("mode", "") == "proteger"
	return _help(player_id, "defesa", "protecao") + (float(rules().guard_defense) if guard else 0.0)


# --- Simulação (só o host)


func tick(delta: float) -> void:
	if not GameSession.is_authority():
		return
	var map: VillageMap = _world().map
	if map == null:
		out.clear()
		_map = null
		return
	var dt := clampf(delta, 0.0, 0.1)
	for pid: String in out.keys():
		if _world().actor(pid).is_empty():
			out.erase(pid)
	for pid: String in _world().player_ids():
		var species := walking(pid)
		if species == "":
			out.erase(pid)
			continue
		if out.get(pid, {}).get("species", "") != species:
			out[pid] = _new_pet(pid, species)
		elif map != _map:
			out[pid].merge({"pos": _world().actor(pid).position, "mode": "seguir", "seen": {}, "still": 0.0, "stuck": 0.0,
				"walked": 0.0, "last": _world().actor(pid).position, "fx_left": 0.0, "hold": 0.0}, true)
		_tick_pet(pid, out[pid], dt)
	_map = map


func _new_pet(pid: String, species: String) -> Dictionary:
	var pos: Vector2 = _world().actor(pid).position
	var hp := int(stats(species, entry(pid, species)).hp)
	return {"species": species, "pos": pos, "last": pos, "state": "parado", "mode": "seguir", "left": false,
		"hp": float(hp), "max_hp": hp, "tired": 0.0, "since_attack": 10.0, "since_hurt": 10.0, "cooldown": 0.5, "rest": 0.0,
		"fx": "", "fx_left": 0.0, "swarm": 0.0, "still": 0.0, "stuck": 0.0, "hold": 0.0, "hold_state": "", "hits": 0,
		"find": 0.0, "walked": 0.0, "seen": {}, "roam": pos, "roam_left": 0.0, "stay": pos}


func _tick_pet(pid: String, f: Dictionary, dt: float) -> void:
	var e := entry(pid, f.species)
	var s := stats(f.species, e)
	var owner: Vector2 = _world().actor(pid).position
	f.max_hp = int(s.hp)
	f.hp = minf(f.hp, f.max_hp)
	for key: String in ["cooldown", "rest", "fx_left", "hold", "roam_left"]:
		f[key] = maxf(0.0, f[key] - dt)
	f.since_attack += dt
	f.since_hurt += dt
	var step: float = owner.distance_to(f.last)
	f.still = f.still + dt if step < 0.1 else 0.0
	f.walked += minf(step, 8.0)  # teleporte não conta como caminhada
	f.last = owner
	if f.tired > 0.0:
		f.tired = maxf(0.0, f.tired - dt)
		if f.tired == 0.0:
			f.hp = float(f.max_hp)
		_follow(f, owner, s.speed, dt, "recuperando")
		return
	if f.since_hurt > float(rules().calm_s):
		f.hp = minf(f.max_hp, f.hp + dt / float(rules().regen_s))
	if f.fx == "enxame" and f.fx_left > 0.0:
		_swarm(pid, f, e, owner, dt)
	if f.hold > 0.0:
		f.state = f.hold_state
		return
	if _guard_fallen(pid, f, s, owner, dt):
		return
	if f.mode == "ficar":
		if f.pos.distance_to(owner) > STAY_LEASH:
			f.mode = "seguir"
		else:
			f.state = "parado"
			_walk(f, f.stay, s.speed, dt, 4.0)
			return
	var target := _target(pid, f, owner)
	if target != "":
		_fight(pid, f, s, target, dt)
	elif f.mode == "recuar":
		_follow(f, owner, s.speed, dt, "recuando")
	elif not _forage(pid, f, e, owner, s.speed, dt):
		_follow(f, owner, s.speed, dt, "", e)


## Com o dono caído, o pet larga tudo, enfrenta quem chega perto e chama o aliado
## com pulos e latidos. Ele não reanima (ver can_revive).
func _guard_fallen(pid: String, f: Dictionary, s: Dictionary, owner: Vector2, dt: float) -> bool:
	var p: Dictionary = _combat().player(pid)
	if not p.get("down", false) or p.out or not _combat().downed.party():
		return false
	f.still = 0.0
	var enemy := "" if f.mode == "recuar" else str(_combat().nearest_enemy(owner, float(rules().guard_range)))
	if enemy != "":
		_fight(pid, f, s, enemy, dt)
		f.state = "protegendo"
	else:
		_follow(f, owner, s.speed, dt, "alertando")
	return true


## Segue o dono. Com `resting`, é esse o estado; senão, parado ele passeia por
## perto e depois dorme.
func _follow(f: Dictionary, owner: Vector2, speed: float, dt: float, resting: String, e := {}) -> void:
	if f.pos.distance_to(owner) > TELEPORT:
		f.pos = owner
	var nature: Dictionary = rules().personalities.get(e.get("personality", ""), {"sleep_s": 30, "wander": 24})
	if resting == "" and f.still > float(nature.sleep_s):
		f.state = "dormindo"
		return
	if resting == "" and f.still > 5.0:
		if f.roam_left <= 0.0:
			f.roam_left = randf_range(1.5, 3.5)
			f.roam = owner + Vector2.from_angle(randf() * TAU) * randf_range(FOLLOW * 0.6, float(nature.wander))
		f.state = "explorando"
		if f.pos.distance_to(f.roam) > 3.0:
			_walk(f, f.roam, speed * 0.4, dt, 2.0, false)
		return
	if f.pos.distance_to(owner) > FOLLOW:
		f.state = resting if resting != "" else "seguindo"
		_walk(f, owner, speed * (1.6 if f.pos.distance_to(owner) > FOLLOW * 2.5 else 1.0), dt, FOLLOW)
	else:
		f.state = resting if resting != "" else "parado"


## Anda respeitando paredes. Preso por muito tempo, volta para perto do dono.
func _walk(f: Dictionary, goal: Vector2, speed: float, dt: float, near: float, rescue := true) -> void:
	var gap: float = f.pos.distance_to(goal)
	if gap <= near:
		f.stuck = 0.0
		return
	var length := minf(speed * dt, gap - near)
	f.left = goal.x < f.pos.x
	var to: Vector2 = _world().slide(f.pos, f.pos.direction_to(goal) * length)
	f.stuck = f.stuck + dt if f.pos.distance_to(to) < length * 0.3 else 0.0
	f.pos = to
	if rescue and f.stuck > STUCK_S:
		f.stuck = 0.0
		f.pos = f.last


func _target(pid: String, f: Dictionary, owner: Vector2) -> String:
	if f.mode == "recuar" or _combat().player(pid).get("down", true):
		return ""
	match f.mode:
		"atacar":
			var chosen: String = _combat().player(pid).get("target", "")
			var enemy: Dictionary = _combat().enemies.get(chosen, {})
			if not enemy.is_empty() and enemy.state != _combat().State.DEFEATED and owner.distance_to(enemy.pos) <= float(rules().attack_range):
				return chosen
			return _combat().nearest_enemy(owner, float(rules().attack_range))
		"proteger":
			return _combat().nearest_enemy(owner, float(rules().guard_range))
	return _combat().nearest_enemy(owner, float(rules().range))


func _fight(pid: String, f: Dictionary, s: Dictionary, target: String, dt: float) -> void:
	var enemy: Dictionary = _combat().enemies[target]
	var reach: float = float(rules().reach) + _combat()._radius(enemy)
	f.state = "protegendo" if f.mode == "proteger" else "atacando"
	_walk(f, enemy.pos, float(s.speed) * 1.3, dt, reach - 2.0)
	if f.cooldown > 0.0 or f.pos.distance_to(enemy.pos) > reach:
		return
	f.cooldown = float(rules().interval)
	f.since_attack = 0.0
	f.left = enemy.pos.x < f.pos.x
	f.hits += 1
	var e := entry(pid, f.species)
	var twice: bool = int(e.level) >= int(rules().double_level) and f.hits % int(rules().double_every) == 0
	for i in 2 if twice else 1:
		_combat().companion_hit(pid, target, float(s.attack), def(f.species).element)
	# A criatura revida de tempos em tempos, e a defesa do pet reduz o golpe.
	if enemy.state in [_combat().State.DEFEATED, _combat().State.STUNNED] or f.since_hurt < float(rules().hurt_every_s):
		return
	f.since_hurt = 0.0
	f.hp = maxf(0.0, f.hp - maxf(0.5, _combat()._enemy_damage(enemy) * 6.0 / (10.0 + float(s.defense))))
	if f.hp <= 0.0:
		f.tired = float(rules().tired_s)
		f.fx_left = 0.0
		e.history.tired = int(e.history.tired) + 1
		_combat().notice(f.pos, "%s cansou!" % e.name)


## Passivas de exploração: farejar baús e achar ingredientes. True se está nisso.
func _forage(pid: String, f: Dictionary, e: Dictionary, owner: Vector2, speed: float, dt: float) -> bool:
	var map: VillageMap = _world().map
	var passive: String = def(f.species).passive.effect
	if map.area == "vila":
		return passive == "faro" and _smell_secret(pid, f, e, owner, speed, dt)
	if passive == "faro":
		for cell: Vector2i in map.features:
			var chest := VillageMap.center_of(cell)
			if map.features[cell].kind != "bau" or map.features[cell].used or owner.distance_to(chest) > passive_value(f.species, e):
				continue
			if not f.seen.has(cell):
				f.seen[cell] = true
				_combat().notice(f.pos, "Faro de Ouro!" if f.species == "caramelo" else "Achou algo!")
			f.state = "procurando"
			_walk(f, chest, speed, dt, 18.0)
			return true
	elif passive == "recurso":
		f.find += dt
		if f.find >= passive_value(f.species, e) and f.walked >= FIND_WALK:
			f.find = 0.0
			f.walked = 0.0
			var item: String = DataRegistry.list_ids("ingredients")[randi() % DataRegistry.list_ids("ingredients").size()]
			_alchemy().add_item(pid, item, 1)
			_combat().notice(f.pos, "+1 " + str(DataRegistry.get_def("ingredients", item).name))
			f.hold = HOLD_S
			f.hold_state = "procurando"
			return true
	return false


## Na vila não há baús comuns, mas o faro ainda acha os segredos com cheiro.
func _smell_secret(pid: String, f: Dictionary, e: Dictionary, owner: Vector2, speed: float, dt: float) -> bool:
	var scenery := ModuleRegistry.get_module("scenery")
	for spot: Dictionary in scenery.spots():
		var at: Vector2 = scenery.base_of(spot)
		if not spot.get("scent", false) or scenery.found(pid, spot.id) or owner.distance_to(at) > maxf(SCENT, passive_value(f.species, e)):
			continue
		if not f.seen.has(spot.id):
			f.seen[spot.id] = true
			_combat().notice(f.pos, "Faro de Ouro!" if f.species == "caramelo" else "Achou algo!")
		f.state = "procurando"
		_walk(f, at, speed, dt, 14.0)
		return true
	return false


func _swarm(pid: String, f: Dictionary, e: Dictionary, owner: Vector2, dt: float) -> void:
	f.swarm -= dt
	if f.swarm > 0.0:
		return
	f.swarm = SWARM_S
	var target: String = _combat().nearest_enemy(owner, EFFECT_RADIUS)
	if target != "":
		_combat().companion_hit(pid, target, float(stats(f.species, e).attack) * special_value(f.species, e), def(f.species).element)


# --- Ganhar, crescer e cuidar


## Entrega um pet novo. O primeiro já sai acompanhando.
func adopt(player_id: String, species: String) -> bool:
	var sheet: Dictionary = _character().sheet(player_id)
	if sheet.is_empty() or not DataRegistry.has_def("pets", species) or owned(player_id).has(species):
		return false
	var pets: Dictionary = sheet.get_or_add("pets", {"active": "", "team": [], "owned": {}})
	var natures: Array = rules().personalities.keys()
	pets.get_or_add("owned", {})[species] = {"instance_id": Ids.new_id(Ids.PREFIX_COMPANION), "name": str(def(species).name).left(NAME_MAX) if species not in SHORT else SHORT[species],
		"level": 1, "xp": 0, "affinity": 0, "personality": natures[randi() % natures.size()], "form": -1, "wear": "", "spec": "",
		"cuddle_at": 0, "history": {"wins": 0, "expeditions": 0, "tired": 0}}
	if str(pets.get("active", "")) == "":
		pets["active"] = species
	EventBus.pet_adopted.emit(player_id, species)
	return true


func gain_xp(player_id: String, species: String, amount: int) -> void:
	var e := entry(player_id, species)
	if e.is_empty():
		return
	e.xp = int(e.xp) + amount
	while int(e.level) < int(rules().max_level) and int(e.xp) >= xp_goal(int(e.level)):
		e.xp = int(e.xp) - xp_goal(int(e.level))
		e.level = int(e.level) + 1
		if out.has(player_id):
			_combat().notice(out[player_id].pos, "%s: nível %d!" % [e.name, int(e.level)])
	if int(e.level) >= int(rules().max_level):
		e.xp = 0


func gain_affinity(player_id: String, species: String, amount: int) -> void:
	var e := entry(player_id, species)
	if not e.is_empty():
		e.affinity = mini(int(e.affinity) + amount, int(rules().affinity.steps[-1]))


func _on_entity_defeated(target_id: String, _by: String) -> void:
	var enemy: Dictionary = _combat().enemies.get(target_id, {})
	for pid: String in enemy.get("hitters", {}):
		var f := _awake(pid)
		if f.is_empty():
			continue
		var e := entry(pid, f.species)
		e.history.wins = int(e.history.wins) + 1
		gain_xp(pid, f.species, int(float(enemy.def.xp) * int(enemy.level) * float(rules().xp_share)))


func _on_expedition_completed(player_id: String, _expedition: String) -> void:
	var species := walking(player_id)
	if species != "":
		var e := entry(player_id, species)
		e.history.expeditions = int(e.history.expeditions) + 1
		gain_affinity(player_id, species, int(rules().affinity.expedition))


# --- Pedidos


## Confere a espécie do pedido. Retorna o pet, ou {} se ele não é do jogador.
func _asked(intent: Dictionary) -> Dictionary:
	var species: Variant = intent.payload.get("pet")
	return entry(intent.player_id, species) if species is String else {}


## Trocar, treinar e especializar pedem a Casa dos Companheiros.
func _on_choose(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not at_house(pid):
		return Intent.fail("too_far")
	var species: Variant = intent.payload.get("pet")
	if species is not String or (species != "" and not owned(pid).has(species)):
		return Intent.fail("no_pet")
	_character().sheet(pid).get_or_add("pets", {})["active"] = species
	return Intent.ok({"pet": species})


func _on_rename(intent: Dictionary) -> Dictionary:
	var e := _asked(intent)
	if e.is_empty():
		return Intent.fail("no_pet")
	if intent.payload.get("name") is not String:
		return Intent.fail("bad_name")
	var name := Ritual.clean_name(intent.payload.name).left(NAME_MAX).strip_edges()
	if name == "":
		return Intent.fail("bad_name")
	e.name = name
	return Intent.ok({"name": name})


func _on_look(intent: Dictionary) -> Dictionary:
	var e := _asked(intent)
	var wanted: Variant = intent.payload.get("form")
	if e.is_empty():
		return Intent.fail("no_pet")
	if wanted is not int or wanted < 0 or wanted > top_form(e):
		return Intent.fail("locked")
	e.form = -1 if wanted == top_form(e) else wanted  # na mais nova, acompanha a próxima evolução
	return Intent.ok()


func _on_wear(intent: Dictionary) -> Dictionary:
	var e := _asked(intent)
	var item: Variant = intent.payload.get("item")
	if e.is_empty():
		return Intent.fail("no_pet")
	if item is not String or (item != "" and not accessory_open(e, item, intent.player_id)):
		return Intent.fail("locked")
	e.wear = item
	return Intent.ok()


func _on_spec(intent: Dictionary) -> Dictionary:
	var e := _asked(intent)
	var spec: Variant = intent.payload.get("spec")
	if e.is_empty():
		return Intent.fail("no_pet")
	if not at_house(intent.player_id):
		return Intent.fail("too_far")
	if spec is not String or not rules().specs.has(spec) or int(e.level) < int(rules().spec_level):
		return Intent.fail("locked")
	e.spec = spec
	return Intent.ok()


func _on_train(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var e := _asked(intent)
	if e.is_empty():
		return Intent.fail("no_pet")
	if not at_house(pid):
		return Intent.fail("too_far")
	if int(e.level) >= int(rules().max_level):
		return Intent.fail("max_level")
	if not _character().spend_coins(pid, train_price(e)):
		return Intent.fail("not_enough_coins")
	var gain := ceili(xp_goal(int(e.level)) * float(rules().train.xp_pct) / 100.0)
	gain_xp(pid, intent.payload.pet, gain)
	return Intent.ok({"xp": gain, "level": int(e.level)})


## Equipe da futura Guerra de Pets. Hoje só fica guardada.
func _on_team(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var team: Variant = intent.payload.get("pets")
	if team is not Array or team.size() > int(PetLeague.rules().team_max):
		return Intent.fail("bad_team")
	var clean: Array = []
	for species: Variant in team:
		if species is not String or not owned(pid).has(species) or species in clean:
			return Intent.fail("bad_team")
		clean.append(species)
	if owned(pid).is_empty():
		return Intent.fail("no_pet")
	_character().sheet(pid).pets["team"] = clean
	return Intent.ok({"team": clean})


func _on_mode(intent: Dictionary) -> Dictionary:
	var f: Dictionary = out.get(intent.player_id, {})
	var mode: Variant = intent.payload.get("mode")
	if f.is_empty():
		return Intent.fail("no_pet")
	if mode is not String or not MODES.has(mode):
		return Intent.fail("bad_mode")
	f.mode = mode
	f.stay = f.pos
	f.still = 0.0
	return Intent.ok({"mode": mode})


## Só um especial com `revive: true` em pets.json levanta o dono, e nenhum pet
## de hoje tem um. O gancho fica pronto para uma habilidade futura.
func can_revive(pid: String) -> bool:
	var f := _awake(pid)
	return not f.is_empty() and f.rest <= 0.0 and def(f.species).special.get("revive", false) \
		and int(entry(pid, f.species).level) >= int(rules().special_level)


func spend_special(pid: String) -> void:
	out[pid].rest = special_rest(out[pid].species, entry(pid, out[pid].species))


func _on_special(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var f: Dictionary = out.get(pid, {})
	if f.is_empty():
		return Intent.fail("no_pet")
	if f.tired > 0.0:
		return Intent.fail("tired")
	if f.rest > 0.0:
		return Intent.fail("resting")
	if _combat().player(pid).get("down", true):
		return Intent.fail("down")
	var e := entry(pid, f.species)
	if int(e.level) < int(rules().special_level):
		return Intent.fail("locked")
	var special: Dictionary = def(f.species).special
	f.rest = special_rest(f.species, e)
	f.fx = special.effect
	f.fx_left = maxf(0.8, float(special.seconds))
	f.swarm = 0.0
	f.still = 0.0
	_burst(pid, special.effect, special_value(f.species, e))
	_combat().notice(f.pos, special.name)
	return Intent.ok({"special": special.name})


## A parte do especial que acontece na hora.
func _burst(pid: String, effect: String, value: float) -> void:
	var center: Vector2 = _world().actor(pid).position
	if effect == "cura":
		for ally: String in _world().player_ids():
			if not _combat().player(ally).get("down", true) and center.distance_to(_world().actor(ally).position) <= EFFECT_RADIUS:
				_combat().heal(ally, value, pid)
	if effect not in ["protecao", "atordoar"]:
		return
	for enemy: Dictionary in _combat().enemies.values():
		if enemy.state == _combat().State.DEFEATED or center.distance_to(enemy.pos) > EFFECT_RADIUS:
			continue
		if effect == "protecao":
			_combat().push(enemy, pid, center.direction_to(enemy.pos) * 40.0)
		else:
			_combat().daze(enemy, value)


## O jogador está perto do próprio pet, num lugar calmo.
func can_cuddle(player_id: String) -> bool:
	var f := _awake(player_id)
	return not f.is_empty() and _world().map != null and _world().map.area == "vila" and f.state not in ["interagindo"] \
		and _world().actor(player_id).get("position", Vector2.INF).distance_to(f.pos) <= CUDDLE_RANGE


func _on_cuddle(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not can_cuddle(pid):
		return Intent.fail("too_far")
	var f: Dictionary = out[pid]
	var e := entry(pid, f.species)
	f.hold = HOLD_S
	f.hold_state = "interagindo"
	f.still = 0.0
	var now := int(Time.get_unix_time_from_system())
	var fresh := absi(now - int(e.cuddle_at)) >= int(rules().affinity.cuddle_rest_s)
	if fresh:
		e.cuddle_at = now
		gain_affinity(pid, f.species, int(rules().affinity.cuddle))
	return Intent.ok({"name": e.name, "fresh": fresh})


# --- Rede


func net_state() -> Dictionary:
	var state := {}
	for pid: String in out:
		var f: Dictionary = out[pid]
		state[pid] = [f.species, f.pos, f.state, f.mode, f.left, f.hp, f.max_hp, f.tired, f.since_attack, f.rest, f.fx, f.fx_left]
	return state


func net_apply(state: Dictionary) -> void:
	for pid: String in out.keys():
		if not state.has(pid):
			out.erase(pid)
	for pid: String in state:
		var s: Array = state[pid]
		if out.get(pid, {}).get("species", "") != s[0]:
			out[pid] = {"species": s[0], "pos": s[1]}
		out[pid].merge({"net_pos": s[1], "state": s[2], "mode": s[3], "left": s[4], "hp": s[5], "max_hp": s[6], "tired": s[7],
			"since_attack": s[8], "rest": s[9], "fx": s[10], "fx_left": s[11]}, true)


func net_advance(delta: float) -> void:
	for f: Dictionary in out.values():
		f.pos = _world().net_glide(f.pos, f.net_pos, delta)
		f.since_attack += delta
		for key: String in ["rest", "tired", "fx_left"]:
			f[key] = maxf(0.0, f[key] - delta)


# --- Apoio


## Nome que o pet recebe ao chegar, quando o da espécie é comprido.
const SHORT := {"caramelo": "Caramelo", "frajola": "Frajola", "carijo": "Carijó", "macaco": "Travesso", "sapo": "Coaxo"}


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _combat() -> GameModule:
	return ModuleRegistry.get_module("combat")


func _alchemy() -> GameModule:
	return ModuleRegistry.get_module("alchemy")


func _companions() -> GameModule:
	return ModuleRegistry.get_module("companions")


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	for d in DataRegistry.list_defs("pets"):
		for i in rules().forms.size():
			if not ResourceLoader.exists("res://assets/pets/%s%s.png" % [d.id, "" if i == 0 else "_%d" % i]):
				errs.append("pet %s sem a forma %d" % [d.id, i])
		if not DataRegistry.has_def("routes", d.stop):
			errs.append("pet %s vive numa parada que não existe" % d.id)
		if d.passive.effect not in ["faro", "esquiva", "recurso", "defesa", "velocidade"]:
			errs.append("pet %s com passiva desconhecida" % d.id)
		if d.special.effect not in ["protecao", "velocidade", "enxame", "atordoar", "cura"]:
			errs.append("pet %s com especial desconhecido" % d.id)
	for a: Dictionary in rules().accessories:
		if not ResourceLoader.exists("res://assets/pets/acessorio_%s.png" % a.id):
			errs.append("acessório %s sem desenho" % a.id)
	return errs + PetLeague.problems()
