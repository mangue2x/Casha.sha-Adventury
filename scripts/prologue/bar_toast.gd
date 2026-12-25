class_name BarToast
extends Node2D
## Módulo 09 — o brinde do primeiro apagão: cada um no seu lugar ergue o copo, vira
## de uma vez e sente o efeito. Quem não bebe brinda com água e continua firme.
## Mora no palco do bar, na mesma escala dos bonecos.

signal finished

const SOBER: Array[String] = ["tavares", "rafael"]
const RAISE := 0.5    # o copo sobe
const DRINK := 1.4    # o copo vai à boca
const EMPTY := 2.6    # copo vazio: começa o efeito
const END := 4.0
const HAND := Vector2(5, -5)
const UP := Vector2(4, -15)
const MOUTH := Vector2(4, -6)
const GLASS := Color("a9bfca")
const EDGE := Color("20152c")
const LIQUOR := Color("e9b84a")
const WATER := Color("5fb4e6")

var time := 0.0

var _drinkers: Array[Dictionary] = []  # {body, sober, cup, late}
var _over := false


## `me` é o boneco do jogador; `friends`, os amigos do bar.
static func create(me: AnimatedSprite2D, friends: Array[FriendBody], parent: Node) -> BarToast:
	var t := BarToast.new()
	t.z_index = 4
	parent.add_child(t)
	t._add(me, false, 0.0)
	for i: int in friends.size():
		t._add(friends[i], friends[i].id in SOBER, 0.05 * (i % 5))
	return t


func _add(body: AnimatedSprite2D, sober: bool, late: float) -> void:
	var cup := Node2D.new()
	cup.draw.connect(_draw_cup.bind(cup, sober))
	cup.hide()
	add_child(cup)
	_drinkers.append({"body": body, "sober": sober, "cup": cup, "late": late})


## Quanto da tontura já chegou, de 0 a 1.
func dizzy() -> float:
	return clampf((time - EMPTY) / (END - EMPTY), 0.0, 1.0)


func _process(delta: float) -> void:
	time += delta
	for d in _drinkers:
		_pose(d, time - d.late)
	queue_redraw()
	if time >= END and not _over:
		_over = true
		finished.emit()


func _pose(d: Dictionary, now: float) -> void:
	var cup: Node2D = d.cup
	var body: AnimatedSprite2D = d.body
	var at := HAND
	var tilt := 0.0
	if now >= DRINK and now < EMPTY:  # três goles
		at = MOUTH + Vector2(0, -absf(sin((now - DRINK) * PI * 2.5)))
		tilt = -1.1
	elif now >= RAISE and now < DRINK:
		at = HAND.lerp(UP, smoothstep(RAISE, RAISE + 0.35, now))
	cup.visible = now > 0.15
	cup.position = (body.position + at).round()
	cup.rotation = tilt
	cup.queue_redraw()
	if not d.sober:
		body.rotation = sin(now * 5.0 + d.late * 40.0) * 0.2 * dizzy()


func _draw_cup(cup: Node2D, sober: bool) -> void:
	cup.draw_rect(Rect2(-2, -3, 5, 6), EDGE)
	cup.draw_rect(Rect2(-1, -2, 3, 4), GLASS)
	if time < EMPTY:
		var left := 3.0 if time < DRINK else 3.0 - floorf((time - DRINK) / (EMPTY - DRINK) * 3.0)
		cup.draw_rect(Rect2(-1, 2 - left, 3, left), WATER if sober else LIQUOR)


## Bolhas subindo da cabeça de quem bebeu.
func _draw() -> void:
	if dizzy() <= 0.0:
		return
	for d in _drinkers:
		if d.sober:
			continue
		for i: int in 3:
			var age := fmod(time * 0.9 + i / 3.0 + d.late * 7.0, 1.0)
			var at: Vector2 = d.body.position + Vector2(sin((age + i) * 5.0) * 4.0, -15.0 - age * 9.0)
			var side := 2.0 if i == 0 else 1.0
			draw_rect(Rect2(at.round(), Vector2(side, side)), Color(LIQUOR.lightened(0.35), 1.0 - age))
