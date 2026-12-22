class_name LoadingScreen
extends Control
## Módulo 09 — tela de carregamento. Só desenha: quem manda é o Transitions.
## O fundo tem 848x480 e fica centralizado; a tela corta o que sobra.

signal cancelled

const PARTICLES := "res://assets/ui/carregamento/particulas.png"
const PARTICLE_ROWS := ["folha", "poeira", "fagulha", "espuma", "confete", "raio", "luz_primordial", "nevoa"]
const PARTICLE_COUNT := 18
const PARTICLE_FPS := 6.0
const CELL := 8

@onready var _art: TextureRect = $Fundo
@onready var _particles: Node2D = $Particulas
@onready var _walker: AnimatedSprite2D = $Centro/Personagem
@onready var _bar: TextureProgressBar = $Centro/Barra
@onready var _percent: Label = $Centro/Percentual
@onready var _place: Label = $Centro/Regiao
@onready var _tip: Label = $Centro/Dica
@onready var _cancel: Button = $Centro/Cancelar

## Carregada em _ready: um preload daria erro na primeira importação do projeto.
var _sheet: Texture2D
var _drops: Array[Vector2] = []
var _drift := Vector2.ZERO
var _row := 0
var _time := 0.0
var _tip_text := ""
var _look := ""      # aparência do personagem que está na tela
var _last_tip := ""


func _ready() -> void:
	_sheet = load(PARTICLES)
	_particles.draw.connect(_draw_particles)
	_cancel.pressed.connect(func() -> void: cancelled.emit())
	resized.connect(_fit_art)
	set_process(false)


func open(theme: Dictionary, place: String, art: Texture2D, can_cancel: bool) -> void:
	_art.texture = art
	_fit_art()
	_place.text = place
	_row = maxi(0, PARTICLE_ROWS.find(str(theme.get("particle", ""))))
	var drift: Array = theme.get("drift", [0, 0])
	_drift = Vector2(drift[0], drift[1])
	_drops.clear()
	for i in PARTICLE_COUNT:
		_drops.append(Vector2(randf(), randf()) * size)
	_tip_text = pick_tip(str(theme.get("id", "")), _last_tip)
	_last_tip = _tip_text
	set_status("")
	set_progress(0.0)
	_dress_walker()
	_cancel.visible = can_cancel
	show()
	if can_cancel:
		_cancel.grab_focus()
	set_process(true)


func close() -> void:
	hide()
	set_process(false)
	_art.texture = null


func set_progress(value: float) -> void:
	_bar.value = value
	_percent.text = "%d%%" % floori(value * 100.0)


## Aviso no lugar da dica, enquanto se espera alguém. Vazio devolve a dica.
func set_status(text: String) -> void:
	_tip.text = _tip_text if text == "" else text


## Dica que serve para o destino, diferente da anterior.
static func pick_tip(theme: String, last := "") -> String:
	var fits := DataRegistry.list_defs("tips").filter(func(d: Dictionary) -> bool:
		return d.text != last and (not d.has("in") or theme in d["in"]))
	return "" if fits.is_empty() else str(fits.pick_random().text)


func _process(delta: float) -> void:
	_time += delta
	for i in _drops.size():
		# Cada partícula tem uma velocidade um pouco diferente.
		var p := _drops[i] + _drift * delta * (0.6 + 0.8 * fposmod(i * 0.37, 1.0))
		_drops[i] = Vector2(fposmod(p.x, size.x), fposmod(p.y, size.y))
	_particles.queue_redraw()


func _draw_particles() -> void:
	if not Settings.value("particles"):
		return
	for i in _drops.size():
		var frame := (int(_time * PARTICLE_FPS) + i) % 4
		_particles.draw_texture_rect_region(_sheet, Rect2(_drops[i].floor(), Vector2(CELL, CELL)),
			Rect2(frame * CELL, _row * CELL, CELL, CELL))


## Fundos menores que a tela crescem até cobrir; os outros ficam em 1:1.
func _fit_art() -> void:
	if _art.texture == null:
		return
	var extent := _art.texture.get_size()
	extent *= maxf(1.0, maxf(size.x / extent.x, size.y / extent.y))
	_art.size = extent
	_art.position = ((size - extent) / 2.0).floor()


## O próprio personagem anda na tela; antes do ritual, um dos prontos.
func _dress_walker() -> void:
	var identity: Dictionary = ModuleRegistry.get_module("character").sheet(GameSession.local_player_id).get("identity", {})
	if identity.is_empty():
		var l: Dictionary = DataRegistry.list_defs("lineages")[0]
		identity = {"lineage": l.id, "race": l.body, "appearance": l.appearance}
	var look := JSON.stringify([identity.lineage, identity.race, identity.appearance])
	if look != _look:
		_look = look
		_walker.sprite_frames = CharacterSpriteBuilder.build(CharacterComposer.base_sheet(identity))
	_walker.play("walk_right")
