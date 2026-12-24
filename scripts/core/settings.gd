extends Node
## Settings (autoload) — preferências deste aparelho, em `settings` do
## profile.json. Cada uma tem uma lista fixa de valores; o que vier diferente do
## arquivo volta ao padrão. Mudou, grava sozinho.

signal changed(key: String)

const PERCENT := [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0]
const SWITCH := [false, true]
## [padrão, valores aceitos]
const OPTIONS := {
	"language": ["pt_BR", ["pt_BR"]],
	"fullscreen": [false, SWITCH],
	"pause_on_leave": [true, SWITCH],
	"master_volume": [1.0, PERCENT],
	"music_volume": [0.8, PERCENT],
	"sfx_volume": [0.8, PERCENT],
	"ambient_volume": [0.7, PERCENT],
	"muted": [false, SWITCH],
	"button_sound": [true, SWITCH],
	"vibration": [false, SWITCH],
	"base_music": [0, [0, 1, 2]],  # ordem das faixas com base em music_tracks.json
	"particles": [true, SWITCH],
	"lights": [true, SWITCH],
	"fps_limit": [0, [30, 60, 0]],
	"button_size": [1.0, [0.8, 0.9, 1.0, 1.1, 1.2]],
	"button_side": [0, [0, 10, 20, 30, 40, 50, 60]],
	"button_height": [0, [0, 10, 20, 30, 40, 50, 60]],
	"button_opacity": [1.0, [0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0]],
	"drinks": [7, [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31]],  # bebidas na ilhinha da tela, um bit por espaço
	"compact_hud": [false, SWITCH],
	"minimap": [true, SWITCH],
	"screen_shake": [true, SWITCH],
	"toast_size": [16, [8, 16, 24]],
	"text_speed": [2, [0, 1, 2, 3]],  # letra por letra: na hora, rápida, normal, lenta
	"tap_walk": [false, SWITCH],  # tocar no chão dos interiores também anda
	"stick_size": [1.0, [0.8, 0.9, 1.0, 1.1, 1.2]],
	"stick_sense": [1, [0, 1, 2]],     # quanto arrastar para correr: muito, normal, pouco
	"stick_fixed": [false, SWITCH],    # preso no canto, em vez de nascer onde o dedo encosta
	"stick_opacity": [1.0, [0.4, 0.6, 0.8, 1.0]],
	"left_handed": [false, SWITCH],    # analógico à direita e botões à esquerda
	"attack_mode": [0, [0, 1]],  # 0 segurar repete, 1 um golpe por toque
	"impact": [2, [0, 1, 2]],    # pausa no golpe, deformação e rastros: nada, leve ou tudo
	"slow_motion": [true, SWITCH],
	"damage_numbers": [true, SWITCH],
	"flashes": [true, SWITCH],
	"ritual_anim": [0, [0, 1, 2]],  # cerimônia do ritual: completa, reduzida, instantânea
}
const BUSES := {"music_volume": "Musica", "sfx_volume": "Efeitos", "ambient_volume": "Ambiente"}
const SAVE_WAIT := 0.4  # segundos sem mudança antes de gravar

var _values: Dictionary = {}
var _timer := Timer.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: String in BUSES.values():
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	_timer.one_shot = true
	_timer.wait_time = SAVE_WAIT
	_timer.timeout.connect(flush)
	add_child(_timer)
	reload()


func _notification(what: int) -> void:
	# O aparelho pode fechar o jogo antes de o tempo de espera acabar.
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST] and not _timer.is_stopped():
		flush()


func reload() -> void:
	var r := SaveManager.read(Schema.PROFILE_PATH, Schema.KIND_PROFILE)
	var saved: Variant = r.data.get("settings", {}) if r.ok else {}
	_values.clear()
	for key: String in OPTIONS:
		_values[key] = accept(key, saved.get(key) if saved is Dictionary else null)
	for key: String in OPTIONS:
		_apply(key)
	Shortcuts.apply(saved.get("keys") if saved is Dictionary else null)


func value(key: String) -> Variant:
	return _values[key]


## Valor da lista igual ao pedido, ou o padrão. O JSON devolve inteiros como
## decimais, então números são comparados com folga.
static func accept(key: String, wanted: Variant) -> Variant:
	for choice: Variant in OPTIONS[key][1]:
		if choice is int or choice is float:
			if (wanted is int or wanted is float) and is_equal_approx(float(choice), float(wanted)):
				return choice
		elif typeof(choice) == typeof(wanted) and choice == wanted:
			return choice
	return OPTIONS[key][0]


func put(key: String, wanted: Variant) -> void:
	var next: Variant = accept(key, wanted)
	if next == _values[key]:
		return
	_values[key] = next
	_apply(key)
	_timer.start()
	changed.emit(key)


## Teclas trocadas pela pessoa (ver Shortcuts).
func put_keys(keys: Dictionary) -> void:
	Shortcuts.apply(keys)
	_timer.start()
	changed.emit("keys")


## Grava já. O perfil guarda também a identidade do jogador: sem conseguir
## lê-lo, não mexe no arquivo.
func flush() -> Error:
	_timer.stop()
	var r := SaveManager.read(Schema.PROFILE_PATH, Schema.KIND_PROFILE)
	if not r.ok:
		return ERR_FILE_CANT_READ
	r.data["settings"] = _values.merged({"keys": Shortcuts.changes()})
	return SaveManager.write(Schema.PROFILE_PATH, Schema.KIND_PROFILE, r.data)


func _apply(key: String) -> void:
	match key:
		"master_volume", "muted":
			AudioServer.set_bus_volume_db(0, linear_to_db(_values.master_volume))
			AudioServer.set_bus_mute(0, _values.muted)
		"music_volume", "sfx_volume", "ambient_volume":
			AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUSES[key]), linear_to_db(_values[key]))
		"fps_limit":
			Engine.max_fps = _values[key]
		"language":
			TranslationServer.set_locale(_values[key])
		"fullscreen":
			if OS.has_feature("mobile") or DisplayServer.get_name() == "headless":
				return
			var full := get_window().mode == Window.MODE_FULLSCREEN
			if full != _values[key]:
				get_window().mode = Window.MODE_FULLSCREEN if _values[key] else Window.MODE_WINDOWED
