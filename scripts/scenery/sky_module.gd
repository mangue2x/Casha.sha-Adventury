extends GameModule
## Módulo 04 — o relógio e o clima do mundo. Um dia dura 24 minutos reais: cada
## segundo de jogo é um minuto do mundo. O host conta o tempo e escolhe o clima;
## o amigo recebe os dois e segue contando entre um aviso e outro.
##
## A campanha guarda só os minutos (world_changes.sky.minutes). O clima sai da
## seed, da região e do bloco de horas, então reabrir o jogo não troca a chuva.
## Quem depende da hora usa hour(), day(), is_night(), between() e weather().

const DAY := 1440.0

var _loose := {}  # tempo de uma sessão sem campanha aberta
var _seen := {}   # no amigo: {minutes, weather} do anfitrião


func _init() -> void:
	id = "sky"
	agent = 4
	title = "Relógio e clima"
	version = "0.1.0"
	status = Status.WIP
	dependencies = ["core", "world"]


static func rules() -> Dictionary:
	return DataRegistry.get_def("climates", "regras")


## Roda junto da simulação: para no menu de quem joga sozinho.
func tick(delta: float) -> void:
	_book()["minutes"] = minutes() + delta * float(rules().minutes_per_second)
	Routines.follow(ModuleRegistry.get_module("world").map, self)


## Minutos do mundo desde a meia-noite do primeiro dia.
func minutes() -> float:
	var saved: Variant = _book().get("minutes")
	return maxf(0.0, float(saved)) if saved is float or saved is int else float(rules().start)


func _book() -> Dictionary:
	if not GameSession.is_authority():
		return _seen
	var campaign: Dictionary = ModuleRegistry.get_module("save").campaign
	if campaign.is_empty():
		return _loose
	if not campaign.get("world_changes") is Dictionary:
		campaign["world_changes"] = {}
	if not campaign.world_changes.get("sky") is Dictionary:
		campaign.world_changes["sky"] = {}
	return campaign.world_changes.sky


## O primeiro dia é o 1.
func day() -> int:
	return 1 + int(minutes() / DAY)


## De 0 a 24, com fração: 7.5 é sete e meia.
func hour() -> float:
	return fmod(minutes(), DAY) / 60.0


## "07h30"
func clock() -> String:
	var now := int(fmod(minutes(), DAY))
	return "%02dh%02d" % [floori(now / 60.0), now % 60]


## A faixa pode atravessar a meia-noite: between(22, 4).
func between(from: float, to: float) -> bool:
	var now := hour()
	return now >= from and now < to if from <= to else now >= from or now < to


func is_night() -> bool:
	return between(float(rules().sunset), float(rules().sunrise))


# --- Clima


## ID em data/weathers.json, na região em que o grupo está.
func weather() -> String:
	if not GameSession.is_authority():
		return _seen.get("weather", "sol")
	var map: VillageMap = ModuleRegistry.get_module("world").map
	if map == null:
		return "sol"
	return weather_at(int(ModuleRegistry.get_module("save").campaign.get("seed", 0)), map.region_id, block())


func weather_def() -> Dictionary:
	return DataRegistry.get_def("weathers", weather())


func block() -> int:
	return int(minutes() / float(rules().block))


## O clima de um bloco de horas. O primeiro dia começa com sol.
static func weather_at(world_seed: int, region: String, turn: int) -> String:
	if turn <= int(float(rules().start) / float(rules().block)):
		return "sol"
	var weights := climate(region)
	var total := 0
	for w: Variant in weights.values():
		total += int(w)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("clima|%d|%s|%d" % [world_seed, region, turn])
	var roll := rng.randi_range(1, total)
	for key: String in weights:
		roll -= int(weights[key])
		if roll <= 0:
			return key
	return "sol"


## Pesos da região, do elemento dela ou os padrões.
static func climate(region: String) -> Dictionary:
	var keys: Array = [region]
	keys.append_array(DataRegistry.get_def("regions", region).get("element", []))
	keys.append("padrao")
	for key: String in keys:
		if DataRegistry.has_def("climates", key):
			return DataRegistry.get_def("climates", key).weights
	return {}


# --- Luz


## Cor do mundo a céu aberto nesta hora e neste clima. Nunca escurece a ponto de
## esconder os avisos de perigo no chão.
static func light(at_hour: float, tint: Color) -> Color:
	var steps: Array = rules().light
	var out := Color.WHITE
	for i in range(1, steps.size()):
		if at_hour <= float(steps[i][0]):
			var part := inverse_lerp(float(steps[i - 1][0]), float(steps[i][0]), at_hour)
			out = Color(str(steps[i - 1][1])).lerp(Color(str(steps[i][1])), clampf(part, 0.0, 1.0))
			break
	out *= tint
	var least := Color(str(rules().darkest))
	return Color(maxf(out.r, least.r), maxf(out.g, least.g), maxf(out.b, least.b))


## 0 de dia, 1 de noite, com uma hora de passagem.
static func darkness(at_hour: float) -> float:
	var up := float(rules().sunrise)
	var down := float(rules().sunset)
	return 1.0 - clampf(minf(at_hour - up + 0.5, down + 0.5 - at_hour), 0.0, 1.0)


# --- Rede


## Muda a cada 15 minutos do mundo ou quando o clima troca; só então é enviado.
func net_key() -> Array:
	return [int(minutes() / 15.0), weather()]


func net_state() -> Dictionary:
	return {"minutes": minutes(), "weather": weather()}


func net_apply(state: Variant) -> void:
	if state is not Dictionary:
		return
	var now: Variant = state.get("minutes")
	if (now is float or now is int) and is_finite(now) and DataRegistry.has_def("weathers", str(state.get("weather"))):
		_seen = {"minutes": float(now), "weather": str(state.weather)}


func self_test() -> PackedStringArray:
	var errors := PackedStringArray()
	for def: Dictionary in DataRegistry.list_defs("climates"):
		for key: String in def.weights:
			if not DataRegistry.has_def("weathers", key):
				errors.append("Clima %s não existe, em %s" % [key, def.id])
	return errors
