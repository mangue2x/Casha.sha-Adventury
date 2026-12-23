class_name BregaFunk
extends AudioStreamPlayer
## Módulo 09 — batida própria de brega funk, gerada por código, que toca para
## o grupo enquanto alguém usa a Mão Leve.

const RATE := 11025
const STEP := 0.112  # segundos por semicolcheia
const STEPS := 32
const KICKS := [0, 3, 8, 11, 16, 19, 24, 27]
const CLAPS := [4, 7, 12, 14, 20, 23, 28, 30]
## Passo -> semitons acima do lá.
const MELODY := {0: 0, 2: 0, 3: 3, 6: 5, 8: 7, 10: 5, 11: 3, 14: 0, 16: 0, 18: 0, 19: 3, 22: 7, 24: 10, 26: 7, 27: 5, 30: 3}


func refresh(active: bool) -> void:
	if active and not playing:
		if stream == null:
			stream = compose()
			volume_db = -10.0
			bus = "Musica"
		play()
		MusicManager.claim(self)
	elif not active and playing:
		stop()
		MusicManager.release(self)


static func compose() -> AudioStreamWAV:
	var mix := PackedFloat32Array()
	mix.resize(int(STEPS * STEP * RATE))
	var noise := RandomNumberGenerator.new()
	noise.seed = 1
	for step: int in KICKS:
		_add(mix, step, 0.16, func(t: float) -> float: return 0.7 * sin(TAU * (50.0 * t + 6.0 * (1.0 - exp(-t * 30.0)))))
	for step: int in CLAPS:
		_add(mix, step, 0.09, func(_t: float) -> float: return noise.randf_range(-0.4, 0.4))
	for step: int in MELODY:
		var pitch := 440.0 * pow(2.0, MELODY[step] / 12.0)
		_add(mix, step, 0.14, func(t: float) -> float: return 0.18 * signf(sin(TAU * pitch * t)))
	var data := PackedByteArray()
	data.resize(mix.size())
	for i in mix.size():
		data.encode_s8(i, int(clampf(mix[i], -1.0, 1.0) * 127.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = RATE
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = mix.size()
	wav.data = data
	return wav


static func _add(mix: PackedFloat32Array, step: int, time: float, wave: Callable) -> void:
	var start := int(step * STEP * RATE)
	var length := int(time * RATE)
	for i in length:
		if start + i < mix.size():
			mix[start + i] += float(wave.call(float(i) / RATE)) * (1.0 - float(i) / length)
