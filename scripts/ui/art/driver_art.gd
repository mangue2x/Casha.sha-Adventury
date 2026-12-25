class_name DriverArt
extends RefCounted
## Módulo 09 — animações da folha própria de Seu Silvestre (8 quadros de 32x32
## por linha, no mundo). idle_down e walk_right seguem os nomes dos outros bonecos.

const SHEET := "res://assets/viagem/silvestre.png"
const CELL := 32
const COLUMNS := 8
const ROWS := {"idle_down": [0, 6.0, true], "walk_right": [1, 10.0, true], "chamar": [2, 10.0, true],
	"susto": [3, 10.0, false], "cochilo": [4, 8.0, false]}
const OFFSET := Vector2(0, -9)  # os pés ficam na linha 27 do quadro

static var _frames: SpriteFrames


static func frames() -> SpriteFrames:
	if _frames == null:
		_frames = SpriteFrames.new()
		for name: String in ROWS:
			_frames.add_animation(name)
			_frames.set_animation_speed(name, ROWS[name][1])
			_frames.set_animation_loop(name, ROWS[name][2])
			for i in COLUMNS:
				var cell := AtlasTexture.new()
				cell.atlas = Hd.sheet(SHEET)
				cell.region = Rect2(i * CELL, ROWS[name][0] * CELL, CELL, CELL)
				_frames.add_frame(name, cell)
	return _frames
