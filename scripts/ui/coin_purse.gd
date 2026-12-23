class_name CoinPurse
extends Control
## Módulo 09 — o saldo de moedas, igual em todas as telas: ícone, número e, por
## um instante, quanto entrou ou saiu. Só lê a ficha; quem dá e cobra é o host.
## O que mudou é guardado para todas as cópias, porque os painéis se redesenham.

const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const ICON := preload("res://assets/ui/icone_moedas.png")
const HEIGHT := 18.0
const GOLD := Color("ffcb54")
const GAIN := Color("8fe388")
const LOSS := Color("ff8f7a")
const SHOW_MS := 1800  # ganhos seguidos neste prazo se somam

static var _whose := ""
static var _known := 0
static var _change := 0
static var _until := 0

var tail := true  # mostra "+12" ao lado; sem espaço, só a cor do número muda

var _plate := Panel.new()
var _number := Label.new()
var _delta := Label.new()


static func create(at: Vector2, with_tail := true) -> CoinPurse:
	var p := CoinPurse.new()
	p.position = at
	p.tail = with_tail
	return p


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var look := StyleBoxFlat.new()
	look.bg_color = Color("191326d8")
	look.border_color = Color("6d5a86")
	look.set_border_width_all(1)
	look.set_corner_radius_all(5)
	_plate.add_theme_stylebox_override("panel", look)
	_plate.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_plate)
	var icon := TextureRect.new()
	icon.texture = ICON
	icon.position = Vector2(2, 1)
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(icon)
	for l: Label in [_number, _delta]:
		l.add_theme_font_override("font", FONT)
		l.add_theme_font_size_override("font_size", 16)
		l.add_theme_color_override("font_shadow_color", Color("1b1424"))
		l.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(l)


func _ready() -> void:
	_process(0.0)


func _process(_dt: float) -> void:
	var pid := GameSession.local_player_id
	var now := Time.get_ticks_msec()
	watch(str(ModuleRegistry.get_module("character").sheet(pid).get("campaign_id", "")) + pid,
		ModuleRegistry.get_module("shops").coins(pid), now)
	var change := shown_change(now)
	_number.text = str(_known)
	var wide := _number.get_minimum_size()
	_number.position = Vector2(21, floorf((HEIGHT - wide.y) / 2.0))
	_number.add_theme_color_override("font_color", GOLD if change == 0 else GAIN if change > 0 else LOSS)
	_plate.size = Vector2(wide.x + 27, HEIGHT)
	size = _plate.size
	_delta.visible = tail and change != 0
	_delta.text = "%+d" % change
	_delta.position = Vector2(wide.x + 32, _number.position.y)
	_delta.add_theme_color_override("font_color", GAIN if change > 0 else LOSS)


## Confere o saldo de agora. Trocar de personagem ou campanha não é ganho.
static func watch(whose: String, coins: int, now: int) -> void:
	if whose != _whose:
		_whose = whose
		_until = 0
	elif coins != _known:
		var step := coins - _known
		_change = _change + step if now < _until and signi(step) == signi(_change) else step
		_until = now + SHOW_MS
	_known = coins


static func shown_change(now: int) -> int:
	return _change if now < _until else 0
