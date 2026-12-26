class_name QuestSign
extends Node2D
## Módulo 09 — o sinal sobre a cabeça de quem a missão espera: exclamação dourada
## para a missão atual e interrogação para as outras, verde quando é só entregar.

const INK := Color("1b1424")
const BANG := ["####", "####", "####", "####", "####", "####", ".##.", "....", "####", "####"]
const ASK := [".#####.", "##...##", "##...##", ".....##", "....##.", "...##..", "...##..", ".......", "...##..", "...##.."]

var kind := ""


func _init() -> void:
	z_index = 45
	hide()


## `kind` é um dos ícones de missão de MapArt.
func point(what: String, at: Vector2, time: float) -> void:
	show()
	position = (at + Vector2(0, sin(time * 4.0) * 2.0)).round()
	if kind != what:
		kind = what
		queue_redraw()


func _draw() -> void:
	var rows: Array = BANG if kind == MapMarkers.CURRENT else ASK
	var tint := Color(MapArt.ICONS[kind][0])
	var from := -Vector2(floorf(str(rows[0]).length() / 2.0), rows.size())
	for outline: bool in [true, false]:
		for y in rows.size():
			for x in str(rows[y]).length():
				if rows[y][x] == "#":
					var dot := Rect2(from + Vector2(x, y), Vector2.ONE)
					draw_rect(dot.grow(1.0) if outline else dot, INK if outline else tint)
