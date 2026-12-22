class_name ArcadeMusic
extends RefCounted
## Módulo 08 — música do salão e os sons das máquinas, compostos por código.

const RATE := 11025
const STEP := 0.125  # segundos por semicolcheia
const STEPS := 64
## Baixo, um por tempo, em semitons a partir do lá grave.
const BASS := [0, 0, 7, 0, -4, -4, 3, -4, 5, 5, 0, 5, 7, 7, 2, 10]
## Passo -> semitons acima do lá.
const LEAD := {0: 12, 3: 15, 6: 19, 8: 17, 11: 15, 14: 12, 16: 8, 19: 12, 22: 15, 24: 20, 27: 19, 30: 15, 32: 17, 35: 20, 38: 24, 40: 22,
	43: 20, 46: 17, 48: 19, 50: 17, 52: 14, 54: 19, 56: 22, 58: 19, 60: 14, 62: 11}
const SOUNDS := {"bom": [880.0, 1320.0], "ruim": [220.0, 150.0], "toque": [520.0, 520.0], "medalha": [660.0, 1760.0]}

static var _song: AudioStreamWAV
static var _made: Dictionary = {}


static func song() -> AudioStreamWAV:
	if _song != null:
		return _song
	var mix := PackedFloat32Array()
	mix.resize(int(STEPS * STEP * RATE))
	var noise := RandomNumberGenerator.new()
	noise.seed = 7
	for beat in BASS.size():
		var low := 110.0 * pow(2.0, BASS[beat] / 12.0)
		for half in 2:
			_add(mix, beat * 4 + half * 2, 0.2, func(t: float) -> float: return 0.22 * (2.0 * absf(2.0 * fposmod(low * t, 1.0) - 1.0) - 1.0))
		_add(mix, beat * 4, 0.14, func(t: float) -> float: return 0.5 * sin(TAU * (48.0 * t + 5.0 * (1.0 - exp(-t * 32.0)))))
		_add(mix, beat * 4 + 2, 0.05, func(_t: float) -> float: return noise.randf_range(-0.16, 0.16))
		if beat % 2 == 1:
			_add(mix, beat * 4, 0.1, func(_t: float) -> float: return noise.randf_range(-0.28, 0.28))
	for step: int in LEAD:
		var pitch := 220.0 * pow(2.0, LEAD[step] / 12.0)
		_add(mix, step, 0.24, func(t: float) -> float: return 0.12 * signf(sin(TAU * pitch * t) + 0.35))
	_song = _wav(mix)
	_song.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_song.loop_end = mix.size()
	return _song


static func sound(id: String) -> AudioStreamWAV:
	if not _made.has(id):
		var mix := PackedFloat32Array()
		mix.resize(int(RATE * (0.4 if id == "medalha" else 0.12)))
		var phase := 0.0
		for i in mix.size():
			var part := float(i) / mix.size()
			phase += lerpf(SOUNDS[id][0], SOUNDS[id][1], part) / RATE
			mix[i] = 0.3 * signf(sin(TAU * phase)) * (1.0 - part)
		_made[id] = _wav(mix)
	return _made[id]


static func _add(mix: PackedFloat32Array, step: int, length: float, wave: Callable) -> void:
	var start := int(step * STEP * RATE)
	var count := int(length * RATE)
	for i in count:
		if start + i < mix.size():
			mix[start + i] += float(wave.call(float(i) / RATE)) * (1.0 - float(i) / count)


static func _wav(mix: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(mix.size())
	for i in mix.size():
		data.encode_s8(i, int(clampf(mix[i], -1.0, 1.0) * 127.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav
