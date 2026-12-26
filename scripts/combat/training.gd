class_name Training
extends RefCounted
## Módulo 06 — o campo de treino: uma sala só, aberta por um boneco da vila, com o
## alvo que o grupo escolher e os números de cada jogador em tempo real.
##
## Nada do que acontece aqui vale fora: a ficha de cada um é copiada na entrada, o
## salvamento usa a cópia, e a saída a devolve. Só o host conta; o amigo recebe `net`.

const FIELD := "campo_treino"  # em expeditions.json
const DUMMIES := ["boneco_comum", "boneco_blindado", "boneco_movel"]
const FIGHTERS := ["espadachim_da_bruma", "besteira_de_fuligem"]
const DEV := "dev"            # alvo da sessão de teste: o campo fica vazio, e o painel põe os mobs
const DUMMY := "boneco"        # comportamento de quem só apanha
const BACK_S := 2.0            # até o alvo derrotado voltar
const PAUSE_S := 3.0           # uma pausa maior que esta não conta como combate
const COMBO_S := AdventurerLog.COMBO_S
const WALK := 72.0             # quanto o boneco móvel se afasta do meio, para cada lado
const START_GRACE := 1.5
## Ordem dos números pela rede.
const KEYS := ["damage", "best_hit", "crits", "hits", "best_combo", "attacks", "aimed", "landed", "time", "elemental", "healed"]

var target := ""
var rows: Dictionary = {}      # player_id -> números (ver blank())
## Golpe da vez: os tiros levam este número, para saber depois se ele acertou.
var swing := 0

## A briga da abertura: um oponente só, que não volta, no espaço da roda.
var story := false
var beaten := false            # o oponente da abertura caiu

## As lutas das missões pessoais usam o mesmo campo, com o roteiro delas.
var stage: StoryStage

var _combat: GameModule
var _kept: Dictionary = {}     # player_id -> ficha como estava antes do treino
var _open: Dictionary = {}     # golpes que ainda não acertaram ninguém -> player_id
var _swings := 0
var _clock := 0.0
var _foe := ""
var _wait := 0.0


func _init(combat: GameModule) -> void:
	_combat = combat
	stage = StoryStage.new(combat)


func setup() -> void:
	GameSession.register_handler("combat.train", _on_train)
	GameSession.register_handler("combat.train_reset", func(intent: Dictionary) -> Dictionary:
		if not on() or stage.on() or _combat.player(intent.player_id).is_empty():
			return Intent.fail("not_training")
		restart()
		return Intent.ok())
	GameSession.register_handler("combat.train_leave", func(intent: Dictionary) -> Dictionary:
		if not on() or _combat.player(intent.player_id).is_empty():
			return Intent.fail("not_training")
		_world().travel_to("vila")
		return Intent.ok())


# --- Consulta


static func is_field(map: VillageMap) -> bool:
	return map is DungeonMap and ((map as DungeonMap).expedition == FIELD or StoryStage.is_one(map))


## true com o grupo no campo de treino. Vale também no aparelho do amigo.
func on() -> bool:
	return is_field(_world().map)


## Alvos que este jogador pode escolher: {id, name, kind, open}. Chefe só depois de
## vencido em uma expedição.
static func targets(pid: String) -> Array:
	var out: Array = []
	for id: String in DUMMIES + FIGHTERS:
		out.append({"id": id, "name": DataRegistry.get_def("enemies", id).name, "kind": "boneco" if id in DUMMIES else "inimigo", "open": true})
	for trip in DataRegistry.list_defs("expeditions"):
		if trip.id != FIELD:
			out.append({"id": trip.boss, "name": DataRegistry.get_def("enemies", trip.boss).name, "kind": "chefe",
				"open": ModuleRegistry.get_module("quests").expeditions_done(pid, trip.id) > 0})
	return out


static func blank() -> Dictionary:
	return {"damage": 0, "best_hit": 0, "crits": 0, "hits": 0, "combo": 0, "best_combo": 0, "combo_at": -COMBO_S,
		"attacks": 0, "aimed": 0, "landed": 0, "time": 0.0, "last": -1.0, "elemental": 0, "healed": 0.0}


## Números prontos para mostrar. Dano por segundo e ritmo contam só o tempo de combate.
static func report(row: Dictionary) -> Dictionary:
	var time := maxf(1.0, float(row.time))
	return {"dps": row.damage / time, "damage": row.damage, "best_hit": row.best_hit, "crits": row.crits,
		"crit_pct": 100.0 * row.crits / maxi(1, row.hits), "best_combo": row.best_combo, "pace": row.attacks / time,
		"time": row.time, "elemental": row.elemental, "healed": row.healed,
		"aim_pct": 100.0 * row.landed / maxi(1, row.aimed)}


func row(pid: String) -> Dictionary:
	return rows.get(pid, blank())


# --- Entrada, alvo e saída


func _on_train(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if _world().actor(pid).is_empty() or _combat.player(pid).is_empty():
		return Intent.fail("not_in_world")
	var asked := targets(pid).filter(func(t: Dictionary) -> bool: return t.id == intent.payload.get("target"))
	if asked.is_empty():
		return Intent.fail("unknown_target")
	if not asked[0].open:
		return Intent.fail("not_conquered")
	if on() and (target == DEV or stage.on()):
		return Intent.fail("busy")
	if on():
		target = asked[0].id
		restart()
		return Intent.ok({"target": target})
	if WeaponMoves.dummy_near(_world().map, _world().actor(pid).position) == Vector2.INF or _combat._indoors(pid):
		return Intent.fail("too_far")
	var err := open(pid, asked[0].id)
	return Intent.ok({"target": target}) if err == "" else Intent.fail(err)


## Leva o grupo ao campo e guarda a ficha de cada um. Retorna "" ou um código de erro.
func open(pid: String, foe: String) -> String:
	if _world().player_ids().size() > 1 and pid != GameSession.local_player_id:
		return "host_only"
	if _world().difficulty.waiting():
		return "busy"
	_world().start_expedition(FIELD)
	target = foe  # depois da viagem, que encerra qualquer treino anterior
	for other: String in _world().player_ids():
		keep(other)
	return ""


## A briga da abertura, no mesmo campo: a ficha fica guardada, ninguém cai e nada
## do que acontece vale fora. `area` é onde se pisa, em células.
func open_story(pid: String, foe: String, area: Rect2i) -> String:
	var err := open(pid, foe)
	if err != "":
		return err
	story = true
	var map := _world().map as DungeonMap
	map.rooms[0].rect = area
	map.exits = {}
	map.plaza.clear()
	map.blocked.clear()
	for y in map.size.y:
		for x in map.size.x:
			var cell := Vector2i(x, y)
			if area.has_point(cell):
				map.plaza[cell] = true
			else:
				map.blocked[cell] = true
	map.spawn = Vector2i(area.position.x + 2, area.get_center().y)
	_world().actor(pid).position = VillageMap.center_of(map.spawn)
	return ""


## O combate abriu o campo.
func enter() -> void:
	if target == "" and not stage.on():
		target = DUMMIES[0]
	var room: Dictionary = (_combat._map as DungeonMap).rooms[0]
	(_combat._map as DungeonMap).close_room(room)
	restart()


## Zera os números do grupo e traz o alvo inteiro de volta.
func restart() -> void:
	zero()
	_place()


func zero() -> void:
	rows.clear()
	_open.clear()


func _place() -> void:
	var map := _combat._map as DungeonMap
	if not is_field(map):
		return  # o combate ainda não trocou de mapa: enter() cuida disso
	_wait = 0.0
	clear_field()
	if target == DEV or stage.on():
		return
	var room: Dictionary = map.rooms[0]
	var e: Dictionary = _combat.arrive(room, target, VillageMap.center_of(room.rect.get_center()), 1 + int(_combat._party_level() / 5.0))
	if e.def.behavior == "chefe":
		e.rank = "chefe"
	e.cooldown = maxf(e.cooldown, START_GRACE)
	_foe = e.id


## Tira do campo todas as criaturas e o que elas deixaram.
func clear_field() -> void:
	_combat.enemies.clear()
	_combat.shots.clear()
	_combat.brain.combat.hazards.clear()
	_combat.guardian.reset()
	(_combat._map as DungeonMap).rooms[0].enemies.clear()


## Guarda a ficha de quem entrou no campo, uma vez por visita.
func keep(pid: String) -> void:
	var sheet: Dictionary = _character().sheet(pid)
	if GameSession.is_authority() and not _kept.has(pid) and not sheet.is_empty():
		_kept[pid] = sheet.duplicate(true)


## O poder escolhido no palco vale de verdade: entra também na ficha guardada.
func keep_build(pid: String, build: Dictionary) -> void:
	if _kept.has(pid):
		_kept[pid].identity.merge(build, true)
	if build.has("power"):
		stage.equipped()


func holds(pid: String) -> bool:
	return _kept.has(pid)


## A ficha que vai para o disco: durante o treino, a de antes dele.
func saved(pid: String) -> Dictionary:
	return _kept.get(pid, _character().sheet(pid))


## Devolve a ficha de um jogador, como estava antes do treino.
func release(pid: String) -> void:
	if not _kept.has(pid):
		return
	var before: Dictionary = _kept[pid]
	_kept.erase(pid)
	rows.erase(pid)
	if not _character().sheet(pid).is_empty():
		_character().load_sheet(before)
		_world().refresh_stats(pid)


func end() -> void:
	stage.reset()
	for pid: String in _kept.keys():
		release(pid)
	target = ""
	story = false
	beaten = false
	rows.clear()
	_open.clear()
	_foe = ""


## Outra campanha vai abrir: as fichas guardadas não são dela.
func clear() -> void:
	_kept.clear()
	end()


# --- A cada quadro


func tick(dt: float) -> void:
	_clock += dt
	if target == DEV:
		if _combat.dev != null:
			_combat.dev.tick(dt)
		return
	if stage.on():
		stage.tick(dt)
		return
	for pid: String in _combat._players:
		var p: Dictionary = _combat._players[pid]
		p.alcoholism = float(p.max_alcoholism)  # treinar não gasta
	if beaten:
		return
	if _wait > 0.0:
		_wait -= dt
		if _wait <= 0.0:
			_place()
	elif not _combat.enemies.has(_foe):
		_place()


## Boneco: não ataca, não cai e se conserta. O móvel vai e volta.
func tick_dummy(e: Dictionary, dt: float) -> void:
	if e.hp * 2 <= e.max_hp:
		e.hp = e.max_hp
	if e.state == _combat.State.STUNNED and e.timer > 0.0:
		return
	var speed: float = _combat._speed(e)
	e.state = _combat.State.PATROL if speed > 0.0 else _combat.State.IDLE
	if float(e.def.speed) <= 0.0:
		return
	if e.dir.y != 0.0:
		e.dir = Vector2.RIGHT
	if (e.pos.x - e.home.x) * signf(e.dir.x) >= WALK:
		e.dir = -e.dir
	e.pos = _world().slide(e.pos, e.dir * speed * dt)


## Alguém caiu no treino: o alvo volta sozinho, sem prêmio nenhum.
func fell(e: Dictionary) -> void:
	if e.id == _foe and story:
		beaten = true
	elif e.id == _foe:
		_wait = BACK_S


# --- Contagem


func _row(pid: String) -> Dictionary:
	return rows.get_or_add(pid, blank())


## O tempo de combate junta os intervalos curtos entre dois acontecimentos.
func _beat(r: Dictionary) -> void:
	if r.last >= 0.0 and _clock - r.last <= PAUSE_S:
		r.time += _clock - r.last
	r.last = _clock


## Um ataque começou. O de quem chama ajudante não mira em ninguém.
func attacked(pid: String, aims: bool) -> void:
	if not on():
		return
	var r := _row(pid)
	_beat(r)
	r.attacks += 1
	if aims:
		r.aimed += 1
		_swings += 1
		swing = _swings
		_open[swing] = pid


func attack_done() -> void:
	swing = 0


func hit(pid: String, blow: Dictionary, amount: int) -> void:
	var r := _row(pid)
	_beat(r)
	r.damage += amount
	r.best_hit = maxi(r.best_hit, amount)
	if blow.element != "":
		r.elemental += amount
	if not blow.has("arm"):
		return
	r.hits += 1
	r.crits += int(blow.crit)
	r.combo = r.combo + 1 if _clock - r.combo_at <= COMBO_S else 1
	r.combo_at = _clock
	r.best_combo = maxi(r.best_combo, r.combo)
	if _open.get(swing, "") == pid:
		_open.erase(swing)
		r.landed += 1


func break_combo(pid: String) -> void:
	if rows.has(pid):
		rows[pid].combo = 0


## Vida recuperada, mesmo com ela cheia: o boneco não machuca, e a cura também se mede.
func healed(pid: String, points: float) -> void:
	if points > 0.0 and on():
		_row(pid).healed += points


# --- Rede


## Os tiros que ainda voam não são erro: saem da conta até acertarem ou sumirem.
func net_state() -> Dictionary:
	if not on():
		return {}
	var out := {}
	for pid: String in rows:
		out[pid] = KEYS.map(func(key: String) -> Variant: return view(pid)[key])
	return {"target": target, "rows": out, "stage": stage.net_state()}


## Números de um jogador, com os tiros no ar fora da mira.
func view(pid: String) -> Dictionary:
	var r := row(pid).duplicate()
	var flying := {}
	for s: Dictionary in _combat.shots:
		if s.get("swing", 0) > 0 and _open.get(s.swing, "") == pid:
			flying[s.swing] = true
	r.aimed -= flying.size()
	return r


func net_apply(data: Dictionary) -> void:
	target = data.get("target", "")
	stage.net_apply(data.get("stage", {}))
	rows.clear()
	for pid: String in data.get("rows", {}):
		var r := blank()
		for i in KEYS.size():
			r[KEYS[i]] = data.rows[pid][i]
		rows[pid] = r


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")
