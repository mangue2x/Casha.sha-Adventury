class_name TelescopePanel
extends PagePanel
## Módulo 09 — o lago pela lente do telescópio: a paisagem passa devagar e
## alguma coisa se mexe na água.

const VIEW := Vector2(420, 280)
const ZOOM := 9.0
const NIGHT := Color(0.5, 0.55, 0.85)
const LINES := {
	"manha": "Neblina baixa. Uma garça anda na margem como quem perdeu a chave.",
	"tarde": "O sol bate na água e o lago inteiro finge que é ouro.",
	"noite": "A mata some primeiro. Depois sobra uma luz no fundo, passeando.",
}

var _lens: Control
var _time := 0.0
var _art: Texture2D = load("res://assets/interiores/janela_lago.png")


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	super()


static func part_of_day() -> String:
	var hour := int(Time.get_time_dict_from_system().hour)
	return "noite" if hour < 5 or hour >= 18 else ("manha" if hour < 12 else "tarde")


func refresh() -> void:
	super()
	_text("Telescópio", Rect2(16, 14, 400, 20), _page, 16, GOLD)
	_button("Fechar", Rect2(530, 8, 94, 32), close)
	_lens = Control.new()
	_lens.position = Vector2(110, 40)
	_lens.size = VIEW
	_lens.clip_contents = true
	_lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lens.draw.connect(_draw_lens)
	_page.add_child(_lens)
	_text(LINES[part_of_day()], Rect2(20, 334, 600, 14), _page, 8, GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _process(delta: float) -> void:
	_time += delta
	if is_instance_valid(_lens):
		_lens.queue_redraw()


func _draw_lens() -> void:
	var night := part_of_day() == "noite"
	var pan := Vector2(-78.0 + sin(_time * 0.25) * 60.0, -48.0)
	var tint := NIGHT if night else Color.WHITE
	_lens.draw_texture_rect(_art, Rect2(pan, _art.get_size() * ZOOM), false, tint)
	for i in 7:  # brilhos na água
		var x := fposmod(i * 71.0 + _time * 9.0, VIEW.x)
		_lens.draw_rect(Rect2(x, 170 + i * 9 % 50, 18 + i % 3 * 9, 3), Color(1, 1, 1, 0.12 + 0.1 * sin(_time * 2.0 + i)))
	var glow := Vector2(fposmod(_time * 14.0, VIEW.x + 80.0) - 40.0, 205.0 + sin(_time) * 8.0)
	_lens.draw_rect(Rect2(glow, Vector2(18, 6)), Color("ffe27a", 0.8) if night else Color("14504f", 0.55))
	var middle := VIEW / 2.0
	for y in range(0, int(VIEW.y), 5):  # a borda redonda da lente
		var half := sqrt(maxf(0.0, 138.0 * 138.0 - pow(y + 2.5 - middle.y, 2.0)))
		half = floorf(half / 5.0) * 5.0
		_lens.draw_rect(Rect2(0, y, middle.x - half, 5), Color("140d1f"))
		_lens.draw_rect(Rect2(middle.x + half, y, middle.x - half, 5), Color("140d1f"))
