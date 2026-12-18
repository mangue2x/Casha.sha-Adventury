extends Node
## GameLog (autoload) — log centralizado com níveis e canal por módulo.
## Dono: Agente 01. Uso: GameLog.info("save", "Checkpoint gravado").
## Mantém um buffer circular em memória para a tela de diagnóstico.

enum Level { DEBUG, INFO, WARN, ERROR }

const MAX_LINES := 200

var min_level: Level = Level.DEBUG if OS.is_debug_build() else Level.INFO
var _lines: PackedStringArray = []


func debug(channel: String, msg: String) -> void:
	_write(Level.DEBUG, channel, msg)


func info(channel: String, msg: String) -> void:
	_write(Level.INFO, channel, msg)


func warn(channel: String, msg: String) -> void:
	_write(Level.WARN, channel, msg)


func error(channel: String, msg: String) -> void:
	_write(Level.ERROR, channel, msg)


func recent(count: int = 20) -> PackedStringArray:
	var start := maxi(0, _lines.size() - count)
	return _lines.slice(start)


func _write(level: Level, channel: String, msg: String) -> void:
	if level < min_level:
		return
	var line := "[%s][%s] %s" % [Level.keys()[level], channel, msg]
	_lines.append(line)
	if _lines.size() > MAX_LINES:
		_lines = _lines.slice(_lines.size() - MAX_LINES)
	match level:
		Level.ERROR:
			push_error(line)
			printerr(line)
		Level.WARN:
			push_warning(line)
			print(line)
		_:
			print(line)
