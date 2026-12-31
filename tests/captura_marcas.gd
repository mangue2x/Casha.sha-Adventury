extends Node
## Filma o aviso de ataque de cada criatura de WarnMarks, uma por vez.
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 --write-movie x.avi res://tests/captura_marcas.tscn -- [--elenco=lobo,rita] [--seg=6] [--masmorra=ruinas_fumaca] [--perto]

var cast: Array = ["slime", "lobo", "despertaldo"]
var each := 6.0
var near := false             # fica ao lado do golpe, para a câmera não sair dele
var dungeon := "ruinas_fumaca"
@onready var world := ModuleRegistry.get_module("world")
@onready var combat := ModuleRegistry.get_module("combat")
var view: Node
var clock := 0.0
var turn := -1
var foe := ""
var home := Vector2.ZERO


func _ready() -> void:
	process_priority = -10
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--elenco="):
			cast = arg.trim_prefix("--elenco=").split(",")
		elif arg.begins_with("--seg="):
			each = float(arg.trim_prefix("--seg="))
		elif arg == "--perto":
			near = true
		elif arg.begins_with("--masmorra="):
			dungeon = arg.trim_prefix("--masmorra=")
	set_process(false)
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	seed(11)
	var menu: Node = (load("res://scenes/menus/abertura.tscn") as PackedScene).instantiate()
	add_child(menu)
	menu.create_campaign()
	GameSession.request("character.perform_ritual", {"name": "Tonho", "lineage": "taroba"}, func(_r: Dictionary) -> void: pass)
	menu.free()
	view = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(view)
	world.start_expedition(dungeon, 5)
	for i in 60:
		await get_tree().process_frame
	var room: Dictionary = world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "combate")[0]
	home = VillageMap.center_of(room.rect.get_center())
	_clear()
	world.actor(GameSession.local_player_id).position = home
	combat.rng.seed = 7
	set_process(true)


func _process(dt: float) -> void:
	var me: Dictionary = world.actor(GameSession.local_player_id)
	var p: Dictionary = combat.player(GameSession.local_player_id)
	p.grace = 9.0
	p.hp = p.max_hp
	for item in [view._touch, view.minimap, view._info, view._objective, view._toast, view._xp_bar, view._purse, view._alcoholism, view._alcoholism_bar, view._effects]:
		if item is CanvasItem:
			item.modulate.a = 0.0
	if int(clock / each) != turn:
		turn = int(clock / each)
		_clear()
		combat.brain.combat.hazards.clear()
		if turn >= cast.size():
			get_tree().quit()
			return
		me.position = home + Vector2(20, 6)
		foe = combat.spawn_enemy(cast[turn], home + Vector2(-34, 6), 1)
		if cast[turn] == "obelisco":
			preload("res://scripts/combat/syn_ice.gd").start(combat.enemies[foe])
		combat.enemies[foe].max_hp = 999
		combat.enemies[foe].hp = 999
		print("%s quadro %d" % [cast[turn], Engine.get_frames_drawn()])
	clock += dt
	for id: String in combat.enemies.keys():  # só o da vez fica na sala
		if id != foe:
			for room: Dictionary in world.map.rooms:
				room.enemies.erase(id)
			combat.enemies.erase(id)
	_step(me, combat.enemies.get(foe, {}))


## Espera o aviso e sai para o lado (ou para longe) antes do golpe, como quem joga.
func _step(me: Dictionary, e: Dictionary) -> void:
	var goal := home + Vector2(20, 6)
	if not e.is_empty() and e.state in [combat.State.PREPARE, combat.State.ATTACK] and (e.state == combat.State.ATTACK or 1.0 - e.timer / e.span > 0.3):
		goal = me.position + (Vector2(40, 0) if not combat.enemies[foe].def.behavior in ["perseguidor", "investida"] else Vector2(20, 40))
	if near:
		goal = home + Vector2(20, 6)
	var gap: Vector2 = goal - me.position
	for pair: Array in [["move_left", -gap.x], ["move_right", gap.x], ["move_up", -gap.y], ["move_down", gap.y]]:
		if pair[1] > 3.0:
			Input.action_press(pair[0])
		else:
			Input.action_release(pair[0])


func _clear() -> void:
	for room: Dictionary in world.map.rooms:
		room.enemies = []
	combat.enemies.clear()
