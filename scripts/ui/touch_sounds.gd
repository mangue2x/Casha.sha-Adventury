class_name TouchSounds
extends AudioStreamPlayer
## Módulo 09 — o som de mexer no cenário: sentar, acender, colher, bater à porta.
## Um arquivo por tipo de ponto, em assets/audio/interacoes. Volume "Ambiente".

const FOLDER := "res://assets/audio/interacoes/%s.wav"

var last := ""  # o último que tocou


func _init() -> void:
	bus = &"Ambiente"


static func has(kind: String) -> bool:
	return ResourceLoader.exists(FOLDER % kind)


func touch(kind: String) -> void:
	if has(kind):
		last = kind
		stream = load(FOLDER % kind)
		pitch_scale = randf_range(0.95, 1.05)
		play()
