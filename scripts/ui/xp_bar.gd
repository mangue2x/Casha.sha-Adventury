class_name XpBar
extends Control
## Módulo 09 — experiência do personagem: selo "XP", barra dourada em blocos e
## quanto falta para o próximo nível. O que entra acende antes de assentar, e
## subir de nível faz a barra piscar.

const SIZE := Vector2(98, 14)
const FRAME := Rect2(19, 1, 74, 13)
const COLOR := Color("f0a92e")
const FLASH_TIME := 1.6

var part := 0.0
var _shown := -1.0
var _level := -1
var _flash := 0.0
var _text := ""


func _init() -> void:
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func refresh(xp: int, goal: int, level: int, delta: float) -> void:
	var before := [part, _shown, _text, _flash]
	part = clampf(float(xp) / maxf(1.0, goal), 0.0, 1.0)
	_text = "%d/%d" % [xp, goal]
	if _level >= 0 and level > _level:
		_flash = FLASH_TIME
		_shown = 0.0
	_level = level
	_flash = maxf(0.0, _flash - delta)
	_shown = part if _shown < 0.0 else PixelBar.follow(_shown, part, delta)
	if before != [part, _shown, _text, _flash]:
		queue_redraw()


func _draw() -> void:
	var lit := _flash > 0.0 and fmod(_flash, 0.3) > 0.15
	PixelBar.draw(self, FRAME, 1.0 if lit else part, 1.0 if lit else maxf(0.0, _shown), PixelBar.GOLD if lit else COLOR, 5)
	# O selo cobre o começo da barra.
	var seal := Rect2(0, 0, 21, 15)
	PixelBar.cut_rect(self, seal, PixelBar.BACK)
	PixelBar.cut_rect(self, seal.grow(-1.0), PixelBar.GOLD)
	PixelBar.cut_rect(self, seal.grow(-2.0), Color("5a2f1c"))
	PixelBar.write(self, "XP", Vector2(roundf((seal.size.x - PixelBar.wide("XP")) / 2.0) + 1.0, 11), PixelBar.CREAM)
	var text := "Nível!" if _flash > 0.0 else _text
	var room := FRAME.size.x - 4.0
	PixelBar.write(self, text, Vector2(FRAME.position.x + 3.0 + roundf((room - PixelBar.wide(text)) / 2.0), 11), PixelBar.CREAM)
