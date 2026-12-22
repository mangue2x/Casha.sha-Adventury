class_name CombatSounds
extends Node
## Módulo 09 — sons curtos do combate, feitos por código como os do arcade. Saem no
## canal Efeitos, com o volume das Configurações.

const RATE := 11025
const VOICES := 4
## [frequência no começo, no fim, segundos, parte de ruído, volume]
const SOUNDS := {
	"swing": [520.0, 160.0, 0.11, 0.8, 0.16],
	"shot": [760.0, 300.0, 0.12, 0.2, 0.16],
	"hit": [240.0, 90.0, 0.09, 0.5, 0.26],
	"crit": [420.0, 120.0, 0.16, 0.4, 0.32],
	"hurt": [180.0, 60.0, 0.16, 0.4, 0.34],
	"guard": [1250.0, 900.0, 0.09, 0.2, 0.22],
	"guard_break": [900.0, 80.0, 0.32, 0.6, 0.34],
	"slam": [110.0, 35.0, 0.28, 0.55, 0.36],
	"mend": [440.0, 880.0, 0.22, 0.0, 0.16],
	"fell": [330.0, 55.0, 0.5, 0.15, 0.34],
	"alarm": [990.0, 880.0, 0.14, 0.0, 0.24],
	"reviving": [520.0, 700.0, 0.16, 0.0, 0.12],
	"revived": [440.0, 1320.0, 0.5, 0.0, 0.24],
	"signal": [700.0, 1050.0, 0.16, 0.0, 0.2],
	"eliminated": [260.0, 40.0, 0.8, 0.1, 0.32],
}
const REST := 0.05  # o mesmo som não se repete antes disso

static var _made: Dictionary = {}

var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _played: Dictionary = {}
var _time := 0.0


func _ready() -> void:
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.bus = "Efeitos"
		add_child(voice)
		_voices.append(voice)


func _process(delta: float) -> void:
	_time += delta


func hear(fact: Dictionary) -> void:
	var id: String = fact.type
	if id == "swing" and fact.get("kind", "") in ["tiro", "area", "teleporte"]:
		id = "shot"
	elif id == "hit" and fact.get("crit", false):
		id = "crit"
	if not SOUNDS.has(id) or _time - _played.get(id, -1.0) < REST:
		return
	_played[id] = _time
	_voices[_next].stream = sound(id)
	_voices[_next].play()
	_next = (_next + 1) % VOICES


static func sound(id: String) -> AudioStreamWAV:
	if _made.has(id):
		return _made[id]
	var s: Array = SOUNDS[id]
	var noise := RandomNumberGenerator.new()
	noise.seed = hash(id)
	var data := PackedByteArray()
	data.resize(int(RATE * s[2]))
	var phase := 0.0
	for i in data.size():
		var part := float(i) / data.size()
		phase += lerpf(s[0], s[1], part) / RATE
		var wave := lerpf(signf(sin(TAU * phase)), noise.randf_range(-1.0, 1.0), s[3])
		data.encode_s8(i, int(clampf(wave * s[4] * (1.0 - part), -1.0, 1.0) * 127.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = RATE
	wav.data = data
	_made[id] = wav
	return wav
