extends Node2D
## Cena de integração mínima (Fase 1). Dono: Módulo 01.
##
## Prova, de ponta a ponta, que a fundação funciona:
## - autoloads sobem na ordem certa e os 10 módulos se registram;
## - dados de design carregam e passam nos self-tests;
## - input -> GameSession.submit_intent("core.move") -> handler autoritativo -> render;
## - save versionado: F5 grava checkpoint, F9 recarrega.
##
## Arte: placeholder ORIGINAL desenhado em código (sem assets externos).
## Execução headless: godot --headless --path . -- --smoke  (sai com código 0/1)
## Captura de tela (QA): godot --path . -- --screenshot=user://integracao.png

const TILE := 16
const MAP_W := 30
const MAP_H := 17
const CAMPAIGN_ID := "cmp_00000000000000f1"  # campanha fixa de teste da Fase 1

var _player_pos := Vector2(MAP_W * TILE / 2.0, MAP_H * TILE / 2.0)
var _camera: Camera2D
var _hud: Label
var _stick: TouchStick
var _status_lines: PackedStringArray = []


func _ready() -> void:
	GameSession.set_mode(GameSession.Mode.SOLO)
	GameSession.campaign_id = CAMPAIGN_ID
	_core().positions[GameSession.local_player_id] = _player_pos
	_build_scene()
	_collect_status()
	EventBus.save_completed.connect(func(kind, _p): _note("Save OK (%s)" % kind))
	EventBus.save_failed.connect(func(kind, _p, e): _note("Save FALHOU (%s): %s" % [kind, e]))
	var args := OS.get_cmdline_user_args()
	if "--smoke" in args:
		_run_smoke.call_deferred()
	for a in args:
		if a.begins_with("--screenshot="):
			_take_screenshot(a.trim_prefix("--screenshot="))


func _process(delta: float) -> void:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir == Vector2.ZERO:
		dir = _stick.direction
	if dir != Vector2.ZERO:
		var r := GameSession.submit_intent("core.move", {"dir": [dir.x, dir.y], "dt": delta})
		if r.ok:
			var p: Array = r.changes.position
			_player_pos = Vector2(p[0], p[1]).clamp(Vector2(TILE, TILE), Vector2((MAP_W - 1) * TILE, (MAP_H - 1) * TILE))
			_core().positions[GameSession.local_player_id] = _player_pos
			_camera.position = _player_pos
			queue_redraw()
	if Input.is_action_just_pressed("debug_save"):
		_save_checkpoint()
	if Input.is_action_just_pressed("debug_load"):
		_load_checkpoint()


func _draw() -> void:
	# Chão em xadrez e borda — placeholder original.
	for y in MAP_H:
		for x in MAP_W:
			var edge := x == 0 or y == 0 or x == MAP_W - 1 or y == MAP_H - 1
			var c := Color("3b2a3f") if edge else (Color("2f4a3a") if (x + y) % 2 == 0 else Color("355541"))
			draw_rect(Rect2(x * TILE, y * TILE, TILE, TILE), c)
	_draw_player(_player_pos)


## Aventureiro 16x16 placeholder (frasco nas costas = alquimia).
func _draw_player(center: Vector2) -> void:
	var o := (center - Vector2(8, 8)).floor()
	var px := func(x: int, y: int, w: int, h: int, col: String) -> void:
		draw_rect(Rect2(o.x + x, o.y + y, w, h), Color(col))
	px.call(5, 1, 6, 5, "e8c39e")   # rosto
	px.call(4, 0, 8, 2, "5a3a22")   # cabelo
	px.call(6, 3, 1, 1, "1b1424")   # olho
	px.call(9, 3, 1, 1, "1b1424")   # olho
	px.call(4, 6, 8, 6, "5bb4e5")   # túnica
	px.call(11, 7, 3, 4, "f2a93b")  # frasco
	px.call(4, 12, 3, 3, "3a2a1a")  # perna
	px.call(9, 12, 3, 3, "3a2a1a")  # perna


func _build_scene() -> void:
	_camera = Camera2D.new()
	_camera.position = _player_pos
	add_child(_camera)
	_camera.make_current()
	var layer := CanvasLayer.new()
	add_child(layer)
	_stick = TouchStick.new()
	layer.add_child(_stick)
	var margin := _safe_margin()
	_hud = Label.new()
	_hud.position = Vector2(margin.x + 6, margin.y + 4)
	_hud.add_theme_font_size_override("font_size", 8)
	_hud.add_theme_color_override("font_outline_color", Color.BLACK)
	_hud.add_theme_constant_override("outline_size", 2)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.07, 0.05, 0.1, 0.75)
	bg.set_content_margin_all(3)
	_hud.add_theme_stylebox_override("normal", bg)
	layer.add_child(_hud)
	var buttons := HBoxContainer.new()
	buttons.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	buttons.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	buttons.offset_right = -margin.z - 8
	buttons.offset_top = margin.y + 8
	buttons.add_theme_constant_override("separation", 8)
	layer.add_child(buttons)
	_add_button(buttons, "Salvar", _save_checkpoint)
	_add_button(buttons, "Carregar", _load_checkpoint)
	queue_redraw()


func _add_button(parent: Control, text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(72, 36)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 12)
	b.pressed.connect(func() -> void: action.call())
	parent.add_child(b)


## Margens (esquerda, topo, direita, base) para fugir do recorte da câmera no celular.
func _safe_margin() -> Vector4:
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	var screen := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if screen.x <= 0.0 or screen.y <= 0.0 or not safe.has_area():
		return Vector4.ZERO
	var k := get_viewport_rect().size / screen
	var left := maxf(safe.position.x, 0.0) * k.x
	var top := maxf(safe.position.y, 0.0) * k.y
	var right := maxf(screen.x - safe.end.x, 0.0) * k.x
	var bottom := maxf(screen.y - safe.end.y, 0.0) * k.y
	return Vector4(left, top, right, bottom)


func _collect_status() -> void:
	_status_lines.clear()
	_status_lines.append("Casha.sha Adventury v%s — integração Fase 1" % Schema.GAME_VERSION)
	_status_lines.append("Jogador: %s | modo %s" % [GameSession.local_player_id, GameSession.Mode.keys()[GameSession.mode]])
	var tests := ModuleRegistry.run_self_tests()
	for m in ModuleRegistry.report():
		var errs: PackedStringArray = tests.get(m.id, PackedStringArray())
		_status_lines.append("A%02d %-10s %-5s %s" % [m.agent, m.id, m.status, "ok" if errs.is_empty() else "ERRO: " + "; ".join(errs)])
	_status_lines.append("Arraste o dedo ou use WASD para andar")
	_refresh_hud()


func _note(text: String) -> void:
	GameLog.info("integration", text)
	if _status_lines.size() > 0 and _status_lines[-1].begins_with(">"):
		_status_lines.remove_at(_status_lines.size() - 1)
	_status_lines.append("> " + text)
	_refresh_hud()


func _refresh_hud() -> void:
	if _hud:
		_hud.text = "\n".join(_status_lines)


func _save_checkpoint() -> Error:
	var data := Schema.new_player_save(CAMPAIGN_ID, GameSession.local_player_id)
	data.location.position = [_player_pos.x, _player_pos.y]
	data.location.region_id = "ardor"
	return SaveManager.write(Schema.player_path(CAMPAIGN_ID, GameSession.local_player_id), Schema.KIND_PLAYER, data)


func _load_checkpoint() -> bool:
	var r := SaveManager.read(Schema.player_path(CAMPAIGN_ID, GameSession.local_player_id), Schema.KIND_PLAYER)
	if not r.ok:
		_note("Nada para carregar (%s)" % r.error)
		return false
	var p: Array = r.data.location.position
	_player_pos = Vector2(p[0], p[1])
	_core().positions[GameSession.local_player_id] = _player_pos
	_camera.position = _player_pos
	queue_redraw()
	_note("Checkpoint carregado (%s)" % r.source)
	return true


func _core() -> GameModule:
	return ModuleRegistry.get_module("core")


## Teste de fumaça headless: valida o caminho completo e sai com código.
func _run_smoke() -> void:
	var fails := PackedStringArray()
	if not ModuleRegistry.errors().is_empty():
		fails.append("registry: %s" % ModuleRegistry.errors())
	if ModuleRegistry.report().size() != 10:
		fails.append("esperados 10 módulos")
	var t := ModuleRegistry.run_self_tests()
	for id in t:
		if not t[id].is_empty():
			fails.append("%s: %s" % [id, t[id]])
	var start := _player_pos
	var r := GameSession.submit_intent("core.move", {"dir": [1, 0], "dt": 0.1})
	if not r.ok or not is_equal_approx(float(r.changes.position[0]), start.x + 6.4):
		fails.append("core.move não aplicou: %s" % r)
	var cheat := GameSession.submit_intent("core.move", {"dir": [50, 0], "dt": 0.1})
	if cheat.ok:
		fails.append("core.move aceitou direção inválida")
	_player_pos = Vector2(123, 45)
	if _save_checkpoint() != OK:
		fails.append("save falhou")
	_player_pos = Vector2.ZERO
	if not _load_checkpoint() or _player_pos != Vector2(123, 45):
		fails.append("load não restaurou posição")
	if fails.is_empty():
		print("SMOKE OK — %d módulos, jogador %s" % [ModuleRegistry.report().size(), GameSession.local_player_id])
		get_tree().quit(0)
	else:
		for f in fails:
			printerr("SMOKE FAIL: " + f)
		get_tree().quit(1)


## Salva uma captura após alguns quadros e encerra (usado em QA/documentação).
func _take_screenshot(path: String) -> void:
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var err := get_viewport().get_texture().get_image().save_png(path)
	print("SCREENSHOT %s -> %s" % [path, error_string(err)])
	get_tree().quit(0 if err == OK else 1)
