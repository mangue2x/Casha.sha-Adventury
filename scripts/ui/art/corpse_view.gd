class_name CorpseView
extends Node2D
## Módulo 09 — quem foi derrotado fica caído no chão, cinza escuro e com X nos
## olhos. É só desenho: não bloqueia ninguém e fica embaixo dos vivos e do que
## caiu. O estado vem do host como o das outras criaturas, então todos veem os
## mesmos corpos. Some quando a criatura renasce ou quando se sai do lugar.

const ART := "res://assets/creatures/mortos/%s.png"
const MAX := 40          # os mais antigos saem primeiro, para não pesar no celular
const FALL := 0.12       # a criatura sem animação de queda cai logo depois do golpe
const GUARDIAN := 1.0    # a queda dele tem desenho próprio (GuardianArt.fall)
const FINISH := 1.2      # e o Tapa da Mulesta também tem o dele
const FADE := 0.25

var _bodies := {}  # criatura -> Sprite2D, na ordem em que caíram
var _fallen := {}  # criatura -> quando caiu; -1 se já estava no chão ao chegar
var _seen := {}    # criatura -> true, se já apareceu viva


static func art(e: Dictionary) -> String:
	var sprite: String = e.def.rage_sprite if e.get("raged", false) and e.def.has("rage_sprite") else e.def.sprite
	return ART % sprite.get_file()


## Quem deixa corpo: cópias e ilusões somem no ar.
static func leaves(e: Dictionary, defeated: int) -> bool:
	return not e.has("syn") and e.state == defeated and float(e.get("fades", 0.0)) <= 0.0 and e.def.has("sprite")


func refresh(enemies: Dictionary, defeated: int, now: float, finished: Dictionary) -> void:
	for eid: String in _fallen.keys():
		if not enemies.has(eid) or not leaves(enemies[eid], defeated):
			_forget(eid)
	for eid: String in enemies:
		var e: Dictionary = enemies[eid]
		if not leaves(e, defeated):
			_seen[eid] = true
			continue
		if not _fallen.has(eid):
			_fallen[eid] = now if _seen.has(eid) else -1.0
		if not _bodies.has(eid):
			if _fallen[eid] >= 0.0 and now - _fallen[eid] < _wait(e, finished.has(eid)):
				continue
			_lay(eid, e, _fallen[eid] >= 0.0)
		if _bodies[eid] != null:
			_bodies[eid].position = e.pos


static func _wait(e: Dictionary, finished: bool) -> float:
	if finished:
		return FINISH
	if e.def.get("guardian", false):
		return GUARDIAN
	return EnemyAnimationController.FALL_TIME if EnemyBase.is_one(e) else FALL


func _lay(eid: String, e: Dictionary, fresh: bool) -> void:
	var path := art(e)
	if not ResourceLoader.exists(path):
		_bodies[eid] = null
		return
	var body := Sprite2D.new()
	body.texture = Hd.sheet(path) if EnemyBase.is_one(e) or e.def.sprite in Hd.PEOPLE else Hd.creature(path)
	body.offset = Vector2(0, 4.0 - body.texture.get_height() / 2.0)
	body.flip_h = e.dir.x < 0.0
	body.scale = Vector2.ONE * float(e.def.get("scale", 1.0)) * (0.65 if e.get("mood", "") == "filhote" else 1.0)
	add_child(body)
	_bodies[eid] = body
	if fresh:
		body.modulate.a = 0.0
		body.create_tween().tween_property(body, "modulate:a", 1.0, FADE)
	if _bodies.size() > MAX:
		for other: String in _bodies:
			if _bodies[other] != null:
				_bodies[other].queue_free()
				_bodies[other] = null  # continua na lista: não volta a aparecer
				break


func _forget(eid: String) -> void:
	_fallen.erase(eid)
	if _bodies.get(eid) != null:
		_bodies[eid].queue_free()
	_bodies.erase(eid)


## Corpos na tela agora.
func count() -> int:
	return _bodies.values().filter(func(b: Variant) -> bool: return b != null).size()
