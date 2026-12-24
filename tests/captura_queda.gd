extends Node
## Fotos da queda e da reanimação, com dois personagens no mesmo jogo. Uso:
##   godot --path . --rendering-driver opengl3 res://tests/captura_queda.tscn -- --pasta=/caminho

var _folder := "user://capturas"
var _seq := 0
var _scene: Node
var _me := ""
var _friend := Ids.new_id(Ids.PREFIX_PLAYER)
var _world: GameModule
var _combat: GameModule


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	_me = GameSession.local_player_id
	_world = ModuleRegistry.get_module("world")
	_combat = ModuleRegistry.get_module("combat")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_folder = arg.trim_prefix("--pasta=")
	DirAccess.make_dir_recursive_absolute(_folder)
	_save_bodies()
	_hero(_me, "Mariapolus", "mariapolus")
	_hero(_friend, "Ratão", "ratao")
	ModuleRegistry.get_module("save").campaign = {"seed": 12, "participants": []}
	_scene = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	add_child(_scene)
	await _wait(0.5)
	_scene._fallen = false
	_world.add_actor(_friend)
	_world.start_expedition("masmorra_fios", 3)
	_send(_friend, "world.enter")
	await _wait(3.0)
	_world.actor(_me).position += Vector2(24, 0)
	_world.actor(_friend).position = _world.actor(_me).position + Vector2(-22, 0)
	_drop(_friend)
	await _wait(0.4)
	await _shot("1_caindo")
	await _wait(1.0)
	_send(_friend, "combat.signal", {"kind": "socorro"})
	await _wait(0.3)
	await _shot("2_aliado_pede_ajuda")
	Input.action_press("interact")
	await _wait(2.5)
	await _shot("3_reanimando")
	await _wait(1.9)
	await _shot("4_ressurreicao")
	Input.action_release("interact")
	await _wait(0.8)
	await _shot("5_escudo")
	_drop(_friend)
	_combat.player(_friend).rescue_left = 8.0
	await _wait(1.1)
	await _shot("6_reta_final")
	_combat.downed.rise(_friend)
	_drop(_me)
	await _wait(1.5)
	_send(_me, "world.input", {"dir": [1, 0]})
	await _wait(0.4)
	await _shot("7_eu_cai")
	DownedSystem.rules().calm_px = 0  # sem criaturas por perto, a contagem pararia
	_combat.player(_me).rescue_left = 0.01
	await _wait(0.5)
	_scene._downed_hud.send("cuidado")
	await _wait(0.3)
	await _shot("8_espectador")
	var altar: Vector2i = _world.map.features.keys().filter(func(c: Vector2i) -> bool: return _world.map.features[c].kind == "altar")[0]
	_world.actor(_friend).position = VillageMap.center_of(altar + Vector2i(-1, 0))
	await _wait(0.8)
	await _shot("9_altar")
	_combat.player(_me).out = false
	_combat.downed.rise(_me, _friend)
	var tally: PartyTally = _combat.downed.tally
	tally.time = 512.0
	for i in 37:
		tally.killed(_me if i % 3 == 0 else _friend)
	tally.hit(_me, 214.0)
	tally.hit(_friend, 388.0)
	tally.healed(_me, 17.0)
	_drop(_me)
	_drop(_friend)
	await _wait(3.5)
	await _shot("10_derrota")
	get_tree().quit()


func _hero(pid: String, name: String, lineage: String) -> void:
	var character := ModuleRegistry.get_module("character")
	character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": name, "lineage": lineage})
	character.sheet(pid).progression.level = 14
	character.sheet(pid).progression["combat_class"] = ""


func _send(pid: String, type: String, payload := {}) -> void:
	_seq += 1000  # a cena também numera os pedidos do jogador local
	GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)
	GameSession._last_seq.erase(pid)


func _drop(pid: String) -> void:
	_combat.player(pid).grace = 0.0
	_combat._hurt_player(pid, 1, 1.0e6, "")


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, title])


## Todos os quadros do corpo, uma linha por animação, para cada linhagem.
func _save_bodies() -> void:
	var lineages := DataRegistry.list_ids("lineages")
	var side := DownedFrames.SIDE
	var out := Image.create(side * 12 * 3, side * 7 * ceili(lineages.size() / 3.0), false, Image.FORMAT_RGBA8)
	out.fill(Color("5a6b52"))
	for n in lineages.size():
		var pid := Ids.new_id(Ids.PREFIX_PLAYER)
		_hero(pid, "Zefa", lineages[n])
		var frames := SpriteFrames.new()
		DownedFrames.add(frames, CharacterComposer.base_sheet(ModuleRegistry.get_module("character").sheet(pid).identity))
		var corner := Vector2i(n % 3 * side * 12, n / 3 * side * 7)
		for row in DownedFrames.ANIMATIONS.size():
			var name := DownedFrames.PREFIX + str(DownedFrames.ANIMATIONS.keys()[row])
			var strip: Image = (frames.get_frame_texture(name, 0) as AtlasTexture).atlas.get_image()
			out.blend_rect(strip, Rect2i(Vector2i.ZERO, strip.get_size()), corner + Vector2i(0, row * side))
	out.resize(out.get_width() * 2, out.get_height() * 2, Image.INTERPOLATE_NEAREST)
	out.save_png(_folder + "/0_corpos.png")
