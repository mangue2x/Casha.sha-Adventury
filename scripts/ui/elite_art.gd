class_name EliteArt
extends RefCounted
## Módulo 09 — o que distingue um elite: contorno brilhante, coroa, faíscas da cor
## do modificador, nome, barra maior e os símbolos ao lado dela.

const FOLDER := "res://assets/enemies/elites/%s.png"
const OUTLINE := preload("res://assets/shaders/contorno.gdshader")
const BAR := 26.0
const SIGN := 11
const FPS := 10.0


static func color_of(e: Dictionary) -> Color:
	return Color(str(DataRegistry.get_def("elites", e.elite[0]).color))


## Alcance das auras no chão.
static func floor(canvas: CanvasItem, e: Dictionary, now: float) -> void:
	for id: String in e.elite:
		var mod := DataRegistry.get_def("elites", id)
		if id in ["congelante", "guardiao"]:
			var beat := 0.5 + 0.5 * sin(now * 3.0)
			canvas.draw_circle(e.pos, float(mod.radius), Color(str(mod.color), 0.07 + 0.03 * beat))
			canvas.draw_arc(e.pos, float(mod.radius), 0.0, TAU, 40, Color(str(mod.color), 0.4 + 0.2 * beat), 1.0)


## Monta os enfeites na primeira vez e anima as faíscas depois.
static func dress(body: Node2D, bar: ColorRect, e: Dictionary, now: float) -> void:
	if not body.has_meta("elite"):
		body.set_meta("elite", true)
		_build(body, bar, e)
	for i in e.elite.size():
		(bar.get_node("Aura%d" % i) as Sprite2D).frame = int(now * FPS + i * 4) % 8


static func _build(body: Node2D, bar: ColorRect, e: Dictionary) -> void:
	var tone := color_of(e)
	var glow := ShaderMaterial.new()
	glow.shader = OUTLINE
	glow.set_shader_parameter("glow", tone)
	body.material = glow
	var top := bar.position.y - 6.0
	bar.color = tone
	bar.size = Vector2(BAR, 4)
	bar.position = Vector2(-BAR / 2.0, top)
	var trough := ColorRect.new()
	trough.color = Color("1b1424")
	trough.position = Vector2.ONE
	trough.size = Vector2(BAR - 2.0, 2)
	trough.show_behind_parent = false
	bar.add_child(trough)
	var fill := bar.get_child(0) as ColorRect
	fill.color = Color("ffcb54")
	fill.size.y = 2
	fill.z_index = 1
	for i in e.elite.size():
		var id: String = e.elite[i]
		var aura := Sprite2D.new()
		aura.name = "Aura%d" % i
		aura.texture = load(FOLDER % id)
		aura.hframes = 8
		aura.position = Vector2(BAR / 2.0, -top - 6.0 - i * 10.0)
		bar.add_child(aura)
		var mark := Sprite2D.new()
		mark.texture = AtlasTexture.new()
		(mark.texture as AtlasTexture).atlas = load(FOLDER % "simbolos")
		(mark.texture as AtlasTexture).region = Rect2(Array(DataRegistry.list_ids("elites")).find(id) * SIGN, 0, SIGN, SIGN)
		mark.position = Vector2(-7.0 - i * 11.0, 2)
		bar.add_child(mark)
	var crown := Sprite2D.new()
	crown.texture = load(FOLDER % "coroa")
	crown.position = Vector2(BAR / 2.0, 8)
	bar.add_child(crown)
	var title := Label.new()
	title.text = e.def.name
	title.add_theme_font_override("font", CombatView.FONT)
	title.add_theme_font_size_override("font_size", 8)
	title.add_theme_color_override("font_color", tone)
	title.add_theme_color_override("font_shadow_color", Color("1b1424"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size.x = 160
	title.position = Vector2(BAR / 2.0 - 80.0, -13)
	bar.add_child(title)
