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
	"heavy": [130.0, 40.0, 0.18, 0.5, 0.34],
	"pedra": [170.0, 60.0, 0.1, 0.8, 0.28],
	"metal": [1400.0, 700.0, 0.11, 0.15, 0.2],
	"mole": [150.0, 70.0, 0.12, 0.2, 0.26],
	"madeira": [420.0, 200.0, 0.07, 0.4, 0.26],
	"estalo": [900.0, 300.0, 0.05, 0.7, 0.26],
	"fofo": [200.0, 120.0, 0.08, 0.9, 0.14],
	"pato": [620.0, 1150.0, 0.13, 0.05, 0.2],
	"tambor": [95.0, 45.0, 0.25, 0.1, 0.36],
	"perfect": [700.0, 1600.0, 0.2, 0.0, 0.2],
	"charge_1": [330.0, 440.0, 0.1, 0.0, 0.14],
	"charge_2": [440.0, 880.0, 0.16, 0.0, 0.18],
	"flash": [1500.0, 45.0, 0.42, 0.55, 0.4],
	"finish": [2200.0, 30.0, 0.7, 0.35, 0.42],
	"wave_start": [294.0, 440.0, 0.22, 0.05, 0.2],
	"wave_last": [196.0, 98.0, 0.5, 0.15, 0.32],
	"wave_clear": [523.0, 784.0, 0.18, 0.0, 0.18],
	"elite": [330.0, 150.0, 0.34, 0.25, 0.28],
	"room_clear": [523.0, 1046.0, 0.4, 0.0, 0.22],
	"synergy": [520.0, 1560.0, 0.45, 0.0, 0.24],
	"carpete": [140.0, 90.0, 0.7, 0.9, 0.16],
	"apito": [1900.0, 2050.0, 0.45, 0.12, 0.2],
	"carimbo": [160.0, 45.0, 0.2, 0.45, 0.38],
	"baias": [700.0, 90.0, 0.22, 0.3, 0.22],
	"rugido": [150.0, 60.0, 0.7, 0.55, 0.4],
	"tremor": [90.0, 35.0, 0.35, 0.7, 0.36],
	"linguada": [260.0, 720.0, 0.12, 0.1, 0.2],
	"mordida": [420.0, 40.0, 0.35, 0.5, 0.44],
	"trombeta": [349.0, 523.0, 0.6, 0.04, 0.26],
	"trovao": [1200.0, 40.0, 0.5, 0.7, 0.4],
	"juizo": [880.0, 1760.0, 0.7, 0.1, 0.26],
	"leitor_erro": [210.0, 190.0, 0.3, 0.05, 0.26],
	"boss_down": [220.0, 30.0, 0.6, 0.5, 0.36],
	"fell": [330.0, 55.0, 0.5, 0.15, 0.34],
	"alarm": [990.0, 880.0, 0.14, 0.0, 0.24],
	"reviving": [520.0, 700.0, 0.16, 0.0, 0.12],
	"revived": [440.0, 1320.0, 0.5, 0.0, 0.24],
	"signal": [700.0, 1050.0, 0.16, 0.0, 0.2],
	"eliminated": [260.0, 40.0, 0.8, 0.1, 0.32],
	"ol_salto": [420.0, 900.0, 0.3, 0.75, 0.16],
	"ol_vidro": [2100.0, 1500.0, 0.4, 0.3, 0.2],
	"ol_impacto": [70.0, 28.0, 0.7, 0.4, 0.42],
	"ol_poc": [300.0, 90.0, 0.16, 0.35, 0.42],
	"ol_jato": [900.0, 300.0, 0.32, 0.9, 0.24],
	"ol_fogo": [240.0, 120.0, 1.1, 0.95, 0.22],
	"ol_pedra": [130.0, 45.0, 0.45, 0.85, 0.34],
	"ol_despeja": [230.0, 130.0, 2.7, 0.55, 0.3],
	"ol_gota": [700.0, 1500.0, 0.16, 0.0, 0.26],
	"ol_inverte": [60.0, 24.0, 1.4, 0.5, 0.46],
	"ol_ergue": [90.0, 260.0, 1.5, 0.7, 0.3],
	"ol_urro": [105.0, 52.0, 1.9, 0.5, 0.46],
	"ol_agua": [520.0, 160.0, 0.4, 0.85, 0.3],
	"ol_furo": [420.0, 1300.0, 0.2, 0.45, 0.24],
	"en_toc": [210.0, 95.0, 0.13, 0.35, 0.44],
	"en_porta": [330.0, 150.0, 0.5, 0.6, 0.22],
	"en_risca": [1900.0, 1300.0, 0.7, 0.92, 0.16],
	"corte": [2400.0, 300.0, 0.16, 0.6, 0.24],
	"folhas": [900.0, 500.0, 0.2, 0.95, 0.16],
}
## Som de cada forma de técnica dos caminhos; as outras soam como pancada no chão.
const PATH_SOUNDS := {"golpe": "heavy", "linha": "shot", "alvo": "slam", "avanco": "swing", "espirito": "mend", "final": "synergy", "toque": "shot"}
## Sons do jokenpô, pelo `fx` do evento.
const JO_SOUNDS := {"rocha": "tremor", "corte": "corte", "retalho": "corte", "lamina": "corte", "geral": "corte", "cerca": "", "vulto": "tremor", "parte": "metal", "junta": "metal", "rasante": "corte", "folhas": "folhas", "refaz": "folhas", "estouro": "folhas", "rasga": "corte",
	"pronto": "charge_2", "rei_mao": "charge_2", "quebrou": "guard_break",
	"garrafada": "tremor", "maozona": "tremor", "palma": "guard_break", "giro": "corte", "abraco": "tremor", "foto": "charge_2",
	"ol_salto": "ol_salto", "ol_bote": "ol_impacto", "ol_corte": "corte", "ol_giro": "corte", "ol_agita": "ol_vidro", "ol_poc": "ol_poc", "ol_jato": "ol_jato", "ol_fogo": "ol_fogo",
	"ol_ordem": "rugido", "ol_pedra": "ol_pedra", "ol_sem_escudo": "guard_break", "ol_fala": "rugido", "ol_despeja": "ol_despeja", "ol_gota": "ol_gota", "ol_inverte": "ol_inverte",
	"ol_ergue": "ol_ergue", "ol_urro": "ol_urro", "ol_poca": "ol_agua", "ol_soco": "ol_agua", "ol_martelo": "ol_impacto", "ol_gancho": "ol_impacto", "ol_furo": "ol_furo", "ol_denso": "charge_2", "en_toc": "en_toc", "en_porta": "en_porta", "en_risca": "en_risca", "en_festa": "synergy", "ol_gelo": ""}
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
	elif id == "charge":
		id = "charge_%d" % fact.level
	elif id == "path":
		id = PATH_SOUNDS.get(fact.shape, "slam")
	elif id == "jo":
		id = JO_SOUNDS.get(fact.fx, "")
	elif id == "hit":
		id = hit_sound(fact)
	if not SOUNDS.has(id) or _time - _played.get(id, -1.0) < REST:
		return
	_played[id] = _time
	_voices[_next].stream = sound(id)
	_voices[_next].play()
	_next = (_next + 1) % VOICES


## O golpe soa conforme a arma, o que ela acertou e o peso, nesta ordem.
static func hit_sound(fact: Dictionary) -> String:
	if fact.get("finish", false):
		return "finish"
	if fact.get("flash", false):
		return "flash"
	if fact.get("last", false):
		return "boss_down"
	if fact.get("crit", false):
		return "crit"
	var arm: String = fact.get("arm", "")
	if arm != "" and DataRegistry.has_def("weapon_feels", arm):
		return DataRegistry.get_def("weapon_feels", arm).sound
	if fact.get("surface", "") != "":
		return fact.surface
	return "heavy" if fact.get("weight", 0) == 2 else "hit"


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
