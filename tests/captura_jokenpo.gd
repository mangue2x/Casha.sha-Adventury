extends Node
## Filma o jokenpô no jogo de verdade, quadro a quadro.
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 20 res://tests/captura_jokenpo.tscn -- --cena=rei --pasta=/caminho
## Cenas: rei (os golpes, um por vez), luta (um robô joga a luta inteira, com
## vida e dano de verdade), jo (formas, posturas e botão), papel, bichos e passos.

const ACTS := [["pedra", "calcamento"], ["pedra", "meteoro"], ["tesoura", "picote"], ["tesoura", "retalho"], ["tesoura", "geral"], ["papel", "dobradura"], ["papel", "revoada"]]
const MOVES := {"move_right": Vector2.RIGHT, "move_left": Vector2.LEFT, "move_down": Vector2.DOWN, "move_up": Vector2.UP}

var _folder := "user://jokenpo"
var _scene := "rei"
var _hero := "mendigo"
var _only := ""
var _shots := true
var _n := 0
var _clock := 0.0
var _pid := ""
var _hurts := {}
var _view: Node
@onready var world := ModuleRegistry.get_module("world")
@onready var combat := ModuleRegistry.get_module("combat")


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pasta="): _folder = a.trim_prefix("--pasta=")
		if a.begins_with("--cena="): _scene = a.trim_prefix("--cena=")
		if a.begins_with("--heroi="): _hero = a.trim_prefix("--heroi=")
		if a.begins_with("--so="): _only = a.trim_prefix("--so=")
		if a == "--sem-fotos": _shots = false
	DirAccess.make_dir_recursive_absolute(_folder)
	var menu: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(menu)
	menu.create_campaign()
	GameSession.request("character.perform_ritual", {"name": "Zefa", "lineage": "jo" if _scene in ["jo", "papel"] else _hero}, func(_r: Dictionary) -> void: pass)
	menu.free()
	_pid = GameSession.local_player_id
	ModuleRegistry.get_module("character").sheet(_pid).progression.level = 12
	_view = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(_view)
	_view._asked_class = true
	_view._touch.show()
	if "--sem-hud" in OS.get_cmdline_user_args():
		_view._hud.hide()
	world.start_expedition("corte_jokenpo", 5)
	world._open_floor("corte_jokenpo", 3)
	await get_tree().create_timer(2.5).timeout
	combat.rng.seed = 11
	await call("_" + _scene)
	print("JOKENPO OK ", _scene, " ", _n)
	get_tree().quit()


func _run(seconds: float, each := Callable()) -> void:
	var until := _clock + seconds
	while _clock < until:
		if each.is_valid() and each.call() == true:
			return
		await get_tree().process_frame
		_clock += get_process_delta_time()
		if _shots:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%05d.jpg" % [_folder, _scene, _n], 0.93)
			_n += 1


func _boss_room() -> Dictionary:
	return world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "chefe")[0]


func _go_to_king() -> Dictionary:
	world.actor(_pid).position = VillageMap.center_of(_boss_room().rect.get_center() + Vector2i(0, 3))
	combat.tick(0.0)
	for e: Dictionary in combat.enemies.values():
		if ReiJokenpo.is_king(e):
			return e
	return {}


func _safe() -> void:
	combat.player(_pid).grace = 1.0


func _rei() -> void:
	var e := _go_to_king()
	await _run(4.0, _safe)
	for step: Array in ACTS + [["", "tres"]]:
		if _only != "" and step[1] != _only:
			continue
		e.king.merge({"act": "", "queue": [], "round": 60.0, "tres": 0}, true)
		combat.king.clear(e)
		combat._set_state(e, combat.State.CHASE)
		combat.shots.clear()
		e.open_left = 0.0
		e.hand = step[0]
		e.cooldown = 9.0
		e.pos = VillageMap.center_of(_boss_room().rect.get_center())
		await _run(0.8, _safe)
		combat.king._begin(e, combat._nearest_player(e.pos), step[1])
		await _run(e.king.end + 1.2, func() -> void:
			if step[1] == "geral":
				_dodge(e)
			else:
				_safe()
			_steer(e, false))
	_release()


## No Corta Geral o robô esquiva do primeiro e do terceiro, e deixa o segundo pegar.
func _dodge(e: Dictionary) -> void:
	for h: Dictionary in combat.brain.combat.hazards:
		var turn: int = 2 - e.king.queue.filter(func(q: Array) -> bool: return q[1] == "geral").size()
		if h.kind == "geral" and h.delay > 0.0 and h.delay < 0.08 and turn != 1:
			GameSession.submit_intent("world.dodge")


## O robô desvia do que vê no chão e no ar, e bate quando dá.
func _luta() -> void:
	var e := _go_to_king()
	var hits := [0]
	var last := [0.0, 0.0]
	var p: Dictionary = combat.player(_pid)
	await _run(300.0, func() -> bool:
		var life: float = p.hp + p.shield
		if life < last[0] - 0.01:
			hits[0] += 1
			var act: String = e.king.act if e.has("king") else ""
			_hurts[act] = int(_hurts.get(act, 0)) + 1
		last[0] = life
		_steer(e, true)
		if p.down:
			print("CAIU com o Rei em %d%%" % int(100.0 * e.hp / e.max_hp))
			return true
		return e.state == combat.State.DEFEATED)
	_release()
	print("LUTA %.0f s, golpes levados %d %s, vida do Rei %d/%d, coração %s de %s" % [_clock, hits[0], _hurts, e.hp, e.max_hp, p.hp, p.max_hp])
	await _run(5.0)


func _steer(e: Dictionary, fights: bool) -> void:
	var me: Vector2 = world.actor(_pid).position
	var best := Vector2.ZERO
	var least := INF
	var area: Rect2i = _boss_room().rect.grow(-2)
	for i in 17:
		var way := Vector2.ZERO if i == 0 else Vector2.from_angle(TAU * i / 8.0)
		var cost := 0.0 if i == 0 else 0.5
		for reach: float in [14.0, 34.0]:
			if i > 8 and reach < 20.0:
				continue
			var at := me + way * reach
			if not area.has_point(VillageMap.cell_of(at)) or not world.map.is_free(VillageMap.cell_of(at)):
				cost += 60.0
			for h: Dictionary in combat.brain.combat.hazards:
				if h.kind in ["geral", "cerca", "vulto"]:
					continue  # destes não se sai andando
				var near: Vector2 = combat.brain.combat._nearest(h, _pid) if h.has("way") else h.pos
				if h.has("way"):
					near = Geometry2D.get_closest_point_to_segment(at, h.pos - h.way, h.pos + h.way)
				if at.distance_to(near) < h.radius + 9.0:
					cost += 40.0 / (0.4 + maxf(0.0, h.delay))
			for s: Dictionary in combat.shots:
				if s.owner == "" and Geometry2D.get_closest_point_to_segment(at, s.pos, s.pos + s.vel * 0.7).distance_to(at) < 14.0:
					cost += 50.0
			if fights:
				cost += absf(at.distance_to(e.pos) - (16.0 if e.open_left > 0.0 or e.pose == "" else 44.0)) * 0.12
			else:
				cost += absf(at.distance_to(e.pos) - 70.0) * 0.04
		if cost < least:
			least = cost
			best = way
	for name: String in MOVES:
		if best.dot(MOVES[name]) > 0.35:
			Input.action_press(name)
		else:
			Input.action_release(name)
	if fights and me.distance_to(e.pos) < 40.0:
		Input.action_press("attack")
	else:
		Input.action_release("attack")
	if fights and _hero == "jo" and combat.player(_pid).power_rest <= 0.0 and combat.player(_pid).power == "":
		GameSession.submit_intent("combat.power")


func _release() -> void:
	for name: String in MOVES.keys() + ["attack", "charge"]:
		Input.action_release(name)


func _bichos() -> void:
	var room: Dictionary = _boss_room()
	var e := _go_to_king()
	combat.enemies.erase(e.id)
	room.enemies = []
	room.cleared = true
	var center := VillageMap.center_of(room.rect.get_center())
	world.actor(_pid).position = center + Vector2(0, 40)
	var kinds: Array = DataRegistry.get_def("expeditions", "corte_jokenpo").enemies
	for i in kinds.size():
		combat.spawn_enemy(kinds[i], center + Vector2(-90 + 30 * i, -26), 5)
	await _run(6.0, _safe)


func _jo() -> void:
	var room: Dictionary = _boss_room()
	var e := _go_to_king()
	combat.enemies.erase(e.id)
	room.enemies = []
	room.cleared = true
	var center := VillageMap.center_of(room.rect.get_center())
	world.actor(_pid).position = center
	for at: Vector2 in [Vector2(26, 0), Vector2(52, 14), Vector2(48, -18)]:
		var foe: Dictionary = combat.enemies[combat.spawn_enemy("rochinha", center + at, 5)]
		foe.max_hp = 100000
		foe.hp = 100000
	var p: Dictionary = combat.player(_pid)
	for hand: String in Jokenpo.HANDS:
		p.power_rest = 0.0
		p.next_hand = hand
		p.power = ""
		GameSession.submit_intent("combat.power")
		await _run(1.4, _safe)
		for turn in 2:
			Input.action_press("attack")
			await _run(0.15, _safe)
			await _run(2.0, _safe)
			Input.action_release("attack")
			Input.action_press("charge")
			await _run(1.0, _safe)
			Input.action_release("charge")
			await _run(0.7, _safe)
		await _run(1.5, _safe)
		Input.action_press("attack")
		await _run(2.5, _safe)
		Input.action_release("attack")
	await _run(0.5, _safe)


## Só o Papel: papéis e a bomba, leque, tiros rasgados, escapadas, estouro do fim e
## a postura de longe e de perto.
func _papel() -> void:
	var room: Dictionary = _boss_room()
	combat.enemies.erase(_go_to_king().id)
	room.enemies = []
	room.cleared = true
	var center := VillageMap.center_of(room.rect.get_center())
	var foes: Array = []
	for at: Vector2 in [Vector2(-78, 40), Vector2(-60, 54), Vector2(-90, 22)]:
		var foe: Dictionary = combat.enemies[combat.spawn_enemy("rochinha", center + at, 5)]
		foe.max_hp = 100000
		foe.hp = 100000
		foes.append([foe, center + at])
	var hold := func() -> void:
		_safe()
		for f: Array in foes:
			f[0].pos = f[1]
			f[0].state = combat.State.STUNNED
			f[0].timer = 9.0
	world.actor(_pid).position = center
	var p: Dictionary = combat.player(_pid)
	p.next_hand = "papel"
	GameSession.submit_intent("combat.power")
	await _run(1.2, hold)
	Input.action_press("attack")
	await _run(2.4, hold)
	Input.action_release("attack")
	Input.action_press("charge")
	await _run(1.2, hold)
	Input.action_release("charge")
	await _run(0.8, hold)
	for i in 3:
		combat.shots.append({"pos": center + Vector2(-80, 0).rotated(i * 0.7 - 0.7), "vel": Vector2(90, 0).rotated(i * 0.7 - 0.7), "left": 120.0,
			"flown": 0.0, "hold": 0.0, "owner": "", "level": 5, "damage": 1.0, "element": "fogo", "weapon": {}})
	await _run(1.0, hold)
	for i in 2:
		foes[0][1] = world.actor(_pid).position + Vector2(20, 0)
		await _run(0.4, hold)
		p.grace = 0.0
		combat._hurt_player(_pid, 5, 1.0, "")
		await _run(0.7, hold)
	await _run(maxf(0.0, p.power_left) + 1.0, hold)
	world.actor(_pid).position = center
	foes[0][1] = center + Vector2(-78, 40)
	await _run(0.5, hold)
	Input.action_press("attack")
	await _run(2.4, hold)
	foes[0][1] = center + Vector2(-22, 0)
	foes[1][1] = center + Vector2(-16, 18)
	await _run(2.6, hold)
	Input.action_release("attack")
	await _run(0.5, hold)


## Percorre o piso com a câmera e as posições reais do jogador.
func _passos() -> void:
	var room := _boss_room()
	_go_to_king()
	combat.enemies.clear()
	room.enemies = []
	room.cleared = true
	var center := VillageMap.center_of(room.rect.get_center())
	var actor: Dictionary = world.actor(_pid)
	actor.position = center + Vector2(-38, 34)
	await _run(0.3)
	Input.action_press("move_right")
	await _run(1.0)
	Input.action_release("move_right")
	await _run(0.2)
	Input.action_press("move_left")
	await _run(1.0, func() -> void:
		# Em vez de depender de um teclado físico no roteiro.
		actor.run = true)
	Input.action_release("move_left")
	await _run(0.3)


## Os três subchefes, um de cada vez, com os dois golpes de cada um.
func _maos() -> void:
	var room: Dictionary = _boss_room()
	var king := _go_to_king()
	combat.enemies.erase(king.id)
	var center := VillageMap.center_of(room.rect.get_center())
	for type: String in MaosDaCorte.SKILLS:
		if _only != "" and type != _only:
			continue
		room.enemies = []
		var e: Dictionary = combat.enemies[combat.spawn_enemy(type, center, 5)]
		room.enemies = [e.id]
		world.actor(_pid).position = center + Vector2(20, 60)
		await _run(1.0, _safe)
		for act: String in MaosDaCorte.SKILLS[type]:
			e.open_left = 0.0
			e.pos = center
			combat.court._begin(e, act)
			await _run(e.court.end + 1.4, func() -> void:
				_safe()
				_steer(e, false))
		room.enemies = []
		combat.enemies.erase(e.id)
	_release()
