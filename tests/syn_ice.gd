extends Node
## Abra com tools/testar_syn.bat para manter a campanha de teste isolada.
var _boss := {}
var _safe := false

func _unhandled_key_input(event: InputEvent) -> void:
	if _boss.is_empty() or not event is InputEventKey or not event.pressed or event.echo:
		return
	var combat := ModuleRegistry.get_module("combat")
	if event.keycode == KEY_F2 and not _boss.raged and _boss.hp > 0:
		combat.companion_hit(GameSession.local_player_id, _boss.id, 1.0e6, "")
	elif event.keycode == KEY_F3:
		_safe = not _safe
		DisplayServer.window_set_title("SYN Ice • treino protegido" if _safe else "SYN Ice • teste")

func _process(_delta: float) -> void:
	if _safe:
		var player: Dictionary = ModuleRegistry.get_module("combat").player(GameSession.local_player_id)
		if not player.is_empty():
			player.grace = 0.25

func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	var pid := GameSession.local_player_id
	var world := ModuleRegistry.get_module("world")
	var combat := ModuleRegistry.get_module("combat")
	var menu: Node = load("res://scenes/menus/abertura.tscn").instantiate()
	add_child(menu)
	menu.create_campaign()
	GameSession.request("character.perform_ritual", {"name":"Zefa", "lineage":"crianca"}, func(_r: Dictionary) -> void: pass)
	menu.free()
	var view: Node = load("res://scenes/world/vila.tscn").instantiate()
	add_child(view)
	view._asked_class = true
	world.open_expedition("ruinas_antigas","cerveja")
	await get_tree().create_timer(1.5).timeout
	var room: Dictionary = world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind=="chefe")[0]
	world.actor(pid).position = VillageMap.center_of(room.rect.get_center()+Vector2i(0,3))
	combat.tick(0.0)
	var e: Dictionary = combat.enemies[room.enemies[0]]
	_boss = e
	print("SYN ARENA ",e.def.name)
	if "--verificar" not in OS.get_cmdline_user_args():
		combat.player(pid).grace = 3.0
		e.cooldown = 2.5
		return
	var seen := {}
	var photos := {}
	for j in 1300:
		combat.player(pid).grace = 1.0
		if j in [300,1050]:
			combat.companion_hit(pid,e.id,1000000.0,"")
		combat.tick(0.05)
		if "--fotos" in OS.get_cmdline_user_args() and e.attack in ["pulinho_gasoso","renascer","mao_de_pilao"] and not photos.has(e.attack) and e.span-e.timer >= (1.8 if e.attack=="renascer" else 0.35):
			photos[e.attack] = true
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://output/SYN/arena_"+e.attack+".png")
		seen[e.attack] = true
		if j%4==0:
			await get_tree().process_frame
		if room.cleared:
			break
	print("SYN TESTE ",room.cleared," ",seen.keys())
	get_tree().quit(0 if room.cleared and seen.has("renascer") and seen.has("ressaca_cosmica") else 1)
