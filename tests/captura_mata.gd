extends Node
## Fotos das missões da Igarasselva: um palco por vez, momento por momento, com um
## jogador que anda sozinho.
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/captura_mata.tscn -- --palco=palco_disque --pasta=/caminho
## `--momento=1 --filme=6` grava só aquele momento, por seis segundos, em quadros de 640x360.

const LOOK := {"skin": "feral", "hair": "tranca", "hair_color": "rosa", "eye": "azul", "hat": "chapeu", "outfit": "manto",
	"cloth": "teal", "accessory": "capa", "gear": "palha"}
const PACE := 92.0

var _args := {}
var _pid: String
var _world: GameModule
var _combat: GameModule
var _stage: StoryStage
var _scene: Node
var _wait_s := 0.0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		_args[pair[0]] = pair[1] if pair.size() > 1 else ""
	DirAccess.make_dir_recursive_absolute(_args.pasta)
	_pid = GameSession.local_player_id
	_world = ModuleRegistry.get_module("world")
	_combat = ModuleRegistry.get_module("combat")
	_stage = _combat.training.stage
	ModuleRegistry.get_module("save").new_campaign()
	GameSession.request("character.perform_ritual", {"name": "Zefa", "look": LOOK}, func(_r: Dictionary) -> void: pass)
	_world.enter_village(_pid, "igarasselva", 5)
	_combat.classes.choose(_pid, "")
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	_scene = get_child(-1)
	_scene._asked_class = true
	Shortcuts.touch = true
	_scene._touch.show()
	await _pause(1.0)
	_stage.open(_pid, _args.palco)
	await _pause(1.6)
	var only := int(_args.get("momento", -1))
	for i in _stage.def().beats.size():
		if not _stage.on() or (only >= 0 and i > only):
			break
		var now: Dictionary = _stage.def().beats[i]
		if only >= 0 and i < only:
			for key: String in ["power", "domain"]:  # o que o palco já tinha emprestado
				if now.has(key):
					_stage.set("_" + key, now[key])
					if key == "domain":
						_combat.domain.bind_player(_pid)
			continue
		if _stage.at != i:
			_combat.enemies.clear()
			_combat._map.rooms[0].enemies.clear()
			_stage._go(i)
		_stage._improved = _stage._improved or now.get("improved", false)
		_combat.player(_pid).merge({"hp": float(_combat.player(_pid).max_hp)}, true)
		if only >= 0 and now.get("hold", false):  # o poder já vinha do momento anterior
			await _pause(0.3)
			GameSession.submit_intent("combat.power", {})
			await _pause(0.5)
		if _args.has("filme"):
			await _film(float(_args.filme), i)
			break
		if StageGames.is_game(now.get("until", "")):
			await _act(1.3, i)
			await _shot("%s_%02da" % [_args.palco, i])
		await _act(2.2 if StageGames.is_game(now.get("until", "")) or now.get("until", "") in ["dominio", "poder", "roubou"] else 1.4, i)
		await _shot("%s_%02d" % [_args.palco, i])
	get_tree().quit()


func _film(seconds: float, beat: int) -> void:
	var t := 0.0
	var n := 0
	while t < seconds and _stage.on() and _stage.at <= beat + 1:
		await _act(0.1, beat)
		t += 0.1
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.resize(640, 360, Image.INTERPOLATE_NEAREST)
		im.save_png("%s/%s_%03d.png" % [_args.pasta, _args.palco, n])
		n += 1


func _act(seconds: float, beat: int) -> void:
	var t := 0.0
	while t < seconds and _stage.at == beat:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		_drive(dt)


func _go_to(goal: Vector2, dt: float) -> void:
	var a: Dictionary = _world.actor(_pid)
	var way: Vector2 = goal - a.position
	a.dir = way.normalized() if way.length() > 3.0 else Vector2.ZERO
	if a.dir != Vector2.ZERO:
		a.position = _world.slide(a.position, a.dir * minf(PACE * dt, way.length()))


func _drive(dt: float) -> void:
	var now := _stage.beat()
	var s: Dictionary = _stage.games.state
	var games := _stage.games
	var a: Dictionary = _world.actor(_pid)
	_combat.player(_pid).grace = 1.0
	match now.get("until", "fala"):
		"poder", "especial", "roubou":
			_wait_s += dt
			if _wait_s > 1.6:
				GameSession.submit_intent("combat.power", {})
		"dominio":
			_wait_s += dt
			if _wait_s > 1.6:
				GameSession.submit_intent("combat.domain", {})
		"vencer":
			for e: Dictionary in _combat.enemies.values():
				if e.hp > 0:
					_go_to(e.pos + Vector2(0, 14), dt)
					GameSession.submit_intent("combat.attack", {"hold": true})
					break
		"teclas":
			if s.show >= 0.0:
				return
			var goal := _stage.spot_of(now.pads[int(now.order[mini(s.n, now.order.size() - 1)])])
			_go_to(games.shade(goal) if now.get("mirror", false) else goal, dt)
		"escuta":
			for i in now.spots.size():
				if i not in s.found:
					_go_to(_stage.spot_of(now.spots[i]), dt)
					return
		"almas":
			for i in s.pos.size():
				if s.who[i] == "":
					_go_to(s.pos[i], dt)
					return
			_go_to(_stage.zone_of(now).get_center(), dt)
		"estatua":
			if s.mode == "ronca":
				_go_to(_stage.zone_of(now).get_center(), dt)
			else:
				a.dir = Vector2.ZERO
		"balde":
			var goal := _stage.spot_of(now.source) + Vector2(0, 12)
			if _pid in s.full:
				for i in now.patients.size():
					if i not in s.done:
						goal = _stage.spot_of(now.patients[i]) + Vector2(0, 14)
						break
			_go_to(goal, dt)
		"plantao":
			if now.has("noise"):
				_go_to(_stage.spot_of([8, 3]), dt)
				GameSession.submit_intent("combat.attack", {"hold": true})
				return
			if _combat.player(_pid).power == "invocacao":
				_go_to(_stage.spot_of([0, 0]), dt)
				return
			var low := 0
			for i in s.bars.size():
				if s.bars[i] < s.bars[low]:
					low = i
			_go_to(_stage.spot_of(now.patients[low]) + Vector2(0, 14), dt)
		"copos":
			_go_to(games.cup_spot(now, s.prize) if s.mode == "escolhe" else _stage.spot_of([0, 4]), dt)
		"furtivo":
			var goal := _stage.zone_of(now).get_center()
			var next: Vector2 = a.position.move_toward(goal, 12.0)
			var seen := false
			var t: float = s.t
			for k in 14:
				s.t = t + k * 0.06
				seen = seen or now.guards.any(func(g: Dictionary) -> bool: return games.sees(games.guard(g), next))
			s.t = t
			if seen:
				a.dir = Vector2.ZERO
			else:
				_go_to(goal, dt)
		"chuva":
			for drop: Array in s.drops:
				if not drop[2]:
					_go_to(drop[0], dt)
					return
		"ratoeiras":
			for i in now.items.size():
				if i not in s.got:
					_go_to(_stage.spot_of(now.items[i]), dt)
					return
		_:
			a.dir = Vector2.ZERO


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_args.pasta, title])


func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
