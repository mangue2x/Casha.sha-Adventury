extends Node
## Fotos dos especiais melhorados pela missão, na tela de um celular.
##   godot --path . --rendering-driver opengl3 --resolution 1560x720 res://tests/captura_melhorias.tscn -- --pasta=/caminho

const LOOK := {"skin": "feral", "hair": "tranca", "hair_color": "rosa", "eye": "azul", "hat": "chapeu", "outfit": "manto",
	"cloth": "teal", "accessory": "capa", "gear": "palha"}
const WHO := {"robo_lixo": "mendigo", "choro": "crianca", "hexu": "taroba", "estouro": "peludinho", "invocacao": "mariapolus", "mao_leve": "ratao"}

var _folder := "user://melhorias"
var _pid: String
var _world: GameModule
var _combat: GameModule
var _scene: Node


func _ready() -> void:
	_pid = GameSession.local_player_id
	_world = ModuleRegistry.get_module("world")
	_combat = ModuleRegistry.get_module("combat")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	ModuleRegistry.get_module("save").new_campaign()
	GameSession.set_mode(GameSession.Mode.SOLO)
	GameSession.request("character.perform_ritual", {"name": "Zefa", "look": LOOK}, func(_r: Dictionary) -> void: pass)
	_world.enter_village(_pid, "ardor", 5)
	_combat.classes.choose(_pid, "")
	add_child((load("res://scenes/world/vila.tscn") as PackedScene).instantiate())
	_scene = get_child(-1)
	_scene._asked_class = true
	Shortcuts.touch = true
	_scene._touch.show()
	await _wait(1.5)
	_world.travel_to("arredores")
	await _wait(3.0)
	_scene._touch.hide()
	_world.actor(_pid).position += Vector2(-150, 30)  # longe dos botões e do bar
	await _wait(1.0)
	var character := ModuleRegistry.get_module("character")
	for power: String in WHO:
		var quest: String = PowerUpgrades.rules(power).quest
		if not DataRegistry.has_def("quests", quest):  # as que esperam em tools/missoes
			DataRegistry._defs["quests"][quest] = {"id": quest, "name": "", "giver": "", "steps": [], "type": "secundaria"}
		var sheet: Dictionary = character.sheet(_pid)
		sheet.journal.get_or_add("quests", {})[quest] = {"step": 9, "done": true}
		sheet.identity.lineage = WHO[power]
		sheet.identity.power = power
		_combat.enemies.clear()
		_combat.player(_pid).merge(RacePowers.blank(), true)
		_combat.player(_pid).hp = 5.0
		await _wait(0.4)
		await call("_" + power)
	character.sheet(_pid).identity.power = "robo_lixo"
	for id: String in ["palco_revisao", "palco_profissional"]:
		_world.travel_to("vila")
		await _wait(2.0)
		print(_combat.training.stage.open(_pid, id))
		await _wait(3.5)
		await _shot(id + "_fala")
		_combat.training.stage._go(2)
		await _wait(0.6)
		_press()
		await _wait(1.8)
		await _shot(id + "_prova")
		_combat.training.stage.leave()
	get_tree().quit()


func _press() -> void:
	GameSession.submit_intent("combat.power", {})


func _foe(at: Vector2, type := "slime") -> Dictionary:
	var e: Dictionary = _combat.enemies[_combat.spawn_enemy(type, _world.actor(_pid).position + at)]
	e.max_hp = 400
	e.hp = 400
	e.stun = 1.0e6
	return e


func _robo_lixo() -> void:
	_press()
	await _wait(1.6)
	for i in 5:
		_foe(Vector2(-60 + 30 * i, -34 if i % 2 else 34))
	_combat.player(_pid).scraps = 5
	await _wait(0.3)
	await _shot("robo_pecas")
	_combat._powers.finish(_pid)
	await _wait(0.35)
	await _shot("robo_voa")


func _choro() -> void:
	_foe(Vector2(-50, 0), "morcego")
	for i in 6:
		_combat._enemy_shot(_combat.enemies.values()[0], Vector2.from_angle(TAU * i / 6))
		_combat.shots[-1].pos = _world.actor(_pid).position + Vector2.from_angle(TAU * i / 6) * 36.0
		_combat.shots[-1].vel = Vector2.ZERO
	await _shot("choro_antes")
	_press()
	await _wait(0.2)
	await _shot("choro_onda")


func _hexu() -> void:
	_press()
	_foe(Vector2(60, 10))
	_foe(Vector2(70, -20))
	await _wait(1.6)
	await _shot("hexu_dentro")
	_combat._powers.finish(_pid)
	for i in 5:
		await _wait(0.45)
		await _shot("hexu_fora_%d" % i)


func _estouro() -> void:
	_press()
	await _wait(1.4)
	_world.actor(_pid).position += Vector2(0, 30)
	for shape: String in ["lobisomem", "gorila", "sapo"]:
		_combat.enemies.clear()
		_foe(Vector2(-60, 14))
		_combat.player(_pid).merge({"shape": shape, "power_left": 8.0, "form_time": 0.0 if shape == "lobisomem" else 9.0}, true)
		await _wait(0.12)
		await _shot("bicho_" + shape)


func _invocacao() -> void:
	_press()
	await _wait(1.0)
	_foe(Vector2(-26, 8))
	_foe(Vector2(24, -14))
	await _wait(0.12)
	await _shot("runas_raio")
	_world.actor(_pid).position += Vector2(0, 20)
	await _wait(0.2)
	await _shot("runas_andam")


func _mao_leve() -> void:
	_foe(Vector2(-40, 0))
	_press()
	await _wait(0.5)
	_combat.player(_pid).pick = ["estouro", "robo_lixo"]  # os nomes mais compridos
	await _wait(0.5)
	await _shot("dois_bolsos")
	GameSession.submit_intent("combat.pick_power", {"option": 0})
	await _wait(1.5)
	await _shot("dois_bolsos_escolhido")


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(title: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])
