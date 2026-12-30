class_name BrawlCircle
extends Control
## Módulo 09 — a cena da roda: a janela cresce do estacionamento até a tela toda e
## chega um pouco mais perto. O mendigo acerta Júlio, Júlio cai, a galera ri, e a
## pessoa escolhe o que fazer.

signal chosen(help: bool)

const GROUND := preload("res://assets/abertura/bora_bora_briga.png")
const ALL := Vector2(640, 360)
const OPEN_S := 0.8
const RUN_S := 1.7      # o mendigo chega em Júlio
const HIT_S := 2.0
const FALL_S := 2.3
const LAUGH_S := 2.6
const ASK_S := 4.2
const CLOSER := 1.25
const JULIO := Vector2(148, 119)
const RIVAL_FROM := Vector2(206, 114)
const RIVAL_TO := Vector2(164, 119)

var talk: StoryTalk
var from := Rect2(440, 150, 120, 68)  # janela de onde a cena cresce, na página

var _window := Control.new()
var _ground := Sprite2D.new()
var _stage := Node2D.new()
var _time := 0.0
var _crowd: Array[FriendBody] = []
var _julio: FriendBody
var _rival: AnimatedSprite2D
var _hits: SpriteFrames
var _laughs: Array[Label] = []
var _sound := AudioStreamPlayer.new()
var _hit := false


## O corpo do Mendigo do catálogo, com os golpes dele.
static func rival_identity() -> Dictionary:
	var l := DataRegistry.get_def("lineages", "mendigo")
	return {"lineage": l.id, "race": l.body, "appearance": l.appearance}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_window.clip_contents = true
	add_child(_window)
	var back := ColorRect.new()
	back.color = Color("0b0812")
	_window.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ground.texture = GROUND
	_ground.centered = false
	_window.add_child(_ground)
	_window.add_child(_stage)
	_stage.y_sort_enabled = true
	_crowd = FriendBody.ring(Vector2.ZERO, JULIO, _stage)
	_julio = FriendBody.create("julio", JULIO, _stage)
	_julio.look(RIVAL_FROM)
	_rival = AnimatedSprite2D.new()
	_rival.sprite_frames = CharacterSpriteBuilder.build(CharacterComposer.base_sheet(rival_identity(), {}, false))
	_hits = CharacterSpriteBuilder.build_actions(CharacterComposer.action_sheet(rival_identity(), {}, false))
	_rival.offset = FriendBody.FEET
	_rival.position = RIVAL_FROM
	_stage.add_child(_rival)
	_rival.play("idle_left")
	_sound.stream = load("res://assets/audio/abertura/batida.wav")
	_sound.pitch_scale = 1.5
	_sound.bus = "Efeitos"
	add_child(_sound)
	_place()


func _process(delta: float) -> void:
	_time += delta
	if _time < RUN_S:
		if _time > OPEN_S:
			_rival.position = RIVAL_FROM.lerp(RIVAL_TO, (_time - OPEN_S) / (RUN_S - OPEN_S))
			_play(_rival, "walk_left")
	elif _time < LAUGH_S:
		_rival.position = RIVAL_TO
		if _rival.sprite_frames != _hits:
			_rival.sprite_frames = _hits
			_rival.play("atacar_left")
	else:
		if _rival.sprite_frames == _hits:
			_rival.sprite_frames = CharacterSpriteBuilder.build(CharacterComposer.base_sheet(rival_identity(), {}, false))
		_play(_rival, "idle_left")
	if _time >= HIT_S and not _hit:
		_hit = true
		_sound.play()
	if _time >= HIT_S and _time < FALL_S:  # o tranco do golpe
		_julio.position = JULIO + Vector2(-6.0 * (_time - HIT_S) / (FALL_S - HIT_S), 0)
	if _time >= FALL_S and not _julio.fallen:
		_julio.fall()
	if _time >= LAUGH_S:
		_laugh()
	if _time >= ASK_S and talk == null:
		_ask()
	_place()


static func _play(body: AnimatedSprite2D, anim: String) -> void:
	if body.animation != anim:
		body.play(anim)


## Um toque adianta a cena até a pergunta.
func _unhandled_input(event: InputEvent) -> void:
	var tap: bool = event is InputEventMouseButton and event.is_pressed()
	if talk == null and _time > OPEN_S and _time < ASK_S and (tap or event.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		_rival.position = RIVAL_TO
		_julio.position = JULIO + Vector2(-6, 0)
		_time = ASK_S


func _laugh() -> void:
	for i in _crowd.size():
		_crowd[i].offset.y = FriendBody.FEET.y - (1.0 if int(_time * 9.0 + i * 1.7) % 2 == 0 else 0.0)
	if not _laughs.is_empty():
		return
	for i: int in [0, 4, 7, 9]:
		var l := SpeechBox.dress(MenuKit.text("KKKKK" if i % 2 == 0 else "kkkkkk", Rect2(), _window, 8))
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.set_meta("over", _crowd[i])
		_laughs.append(l)


func _ask() -> void:
	var roda := PrologueModule.def("roda")
	talk = StoryTalk.create([{"name": "", "face": StoryTalk.face_of("julio"), "text": roda.ask}], roda.options, true)
	talk.closed.connect(func() -> void: chosen.emit(talk.answer == 0))
	add_child(talk)
	for l in _laughs:
		l.hide()


func _place() -> void:
	var open := ease(clampf(_time / OPEN_S, 0.0, 1.0), -2.0)
	var page := ((size - ALL) / 2.0).max(Vector2.ZERO)
	var begin := Rect2(from.position + page, from.size)
	var end := Rect2(Vector2.ZERO, size.max(ALL))
	_window.position = begin.position.lerp(end.position, open).floor()
	_window.size = begin.size.lerp(end.size, open).floor()
	var near := lerpf(1.0, CLOSER, ease(clampf(_time / ASK_S, 0.0, 1.0), -1.6))
	var zoom := 2.0 * near
	_stage.scale = Vector2.ONE * zoom
	var middle := Vector2(156, 90)
	_stage.position = (size.max(ALL) / 2.0 - middle * zoom - _window.position).floor()
	_ground.scale = _stage.scale
	_ground.position = _stage.position
	for l in _laughs:
		var b: FriendBody = l.get_meta("over")
		SpeechBox.fit(l, 0.0, 0.0)
		l.position = (_stage.position + (b.position + Vector2(0, -16)) * zoom - Vector2(l.size.x / 2.0, l.size.y)).clamp(Vector2(4, 4), (_window.size - l.size - Vector2(4, 4)).max(Vector2(4, 4))).floor()
