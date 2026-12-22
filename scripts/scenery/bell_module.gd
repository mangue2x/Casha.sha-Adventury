extends GameModule
## Módulo 04 — a Igreja dos Mariapolus: o que a lagoa mostra, a passagem da
## cripta e as três placas. O host confere distância e sala; quem está junto vê
## a mesma placa acender.
##
## A ficha guarda em sheet.bell, um campo opcional: {found: [descobertas]}.
## Fichas antigas não têm o campo e valem como vazias.

const CHURCH := "igreja_mariapolus"
const CRYPT := "cripta_igreja"
const LAGOON := "flor_da_lagoa"
const PULSES := "pulsos"   # já viu a lagoa piscar
const PLATE_REACH := 40.0  # folga para o atraso da rede

## Última placa pisada: {n, plate, by}. O n muda a cada toque.
var plate: Dictionary = {"n": 0, "plate": -1, "by": ""}


func _init() -> void:
	id = "bell"
	agent = 4
	title = "A igreja, a lagoa e a cripta"
	version = "0.1.0"
	status = Status.WIP
	dependencies = ["core", "character", "world", "scenery"]


func setup() -> void:
	GameSession.register_handler("bell.watch", _on_watch)
	GameSession.register_handler("bell.touch", _on_touch)


static func rules() -> Dictionary:
	return DataRegistry.get_def("balance", "sino")


## Os pulsos da lagoa, na ordem: 0 é círculo, 1 é traço.
static func sequence() -> Array:
	return rules().sequence.map(func(n: Variant) -> int: return int(n))


# --- Consultas


## Só leitura; vazio em fichas antigas.
func book(player_id: String) -> Dictionary:
	return _character().sheet(player_id).get("bell", {})


func found(player_id: String, what: String) -> bool:
	return what in book(player_id).get("found", [])


## A sala já abre para este jogador? Quem está na igreja com alguém que já fez a
## descoberta entra junto.
func is_open(player_id: String, room: String) -> bool:
	var needs := str(DataRegistry.get_def("rooms", room).get("needs", ""))
	if needs == "" or found(player_id, needs):
		return true
	var place: String = _scenery().place_of(room)
	return _scenery().inside.keys().any(func(pid: String) -> bool:
		return _scenery().place_of(_scenery().inside[pid].room) == place and found(pid, needs))


# --- Pedidos


## Só o host chama. Devolve true na primeira vez.
func discover(player_id: String, what: String) -> bool:
	if found(player_id, what):
		return false
	_character().sheet(player_id).get_or_add("bell", {}).get_or_add("found", []).append(what)
	return true


## Viu os três pulsos até o fim. Rever não muda nada.
func _on_watch(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	var spot: Dictionary = _scenery().def(LAGOON)
	if spot not in _scenery().spots() or _world().actor(pid).get("position", Vector2.INF).distance_to(_scenery().base_of(spot)) > PLATE_REACH:
		return Intent.fail("too_far")
	return Intent.ok({"fresh": discover(pid, PULSES)})


func _on_touch(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var raw: Variant = intent.payload.get("plate")
	if typeof(raw) not in [TYPE_INT, TYPE_FLOAT]:
		return Intent.fail("bad_plate")
	var piece := plate_piece(int(raw))
	var here: Dictionary = _scenery().inside.get(pid, {})
	if piece.is_empty():
		return Intent.fail("bad_plate")
	if here.get("room", "") != CRYPT or here.at.distance_to(Vector2(piece.at[0], piece.at[1])) > PLATE_REACH:
		return Intent.fail("too_far")
	plate = {"n": int(plate.n) + 1, "plate": int(raw), "by": pid}
	return Intent.ok({"plate": int(raw)})


static func plate_piece(index: int) -> Dictionary:
	for item: Dictionary in DataRegistry.get_def("rooms", CRYPT).get("items", []):
		if item.kind == "placa_runica" and int(item.plate) == index:
			return item
	return {}


func net_state() -> Dictionary:
	return {"plate": plate.duplicate()}


func net_apply(state: Dictionary) -> void:
	plate = state.get("plate", plate)


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _scenery() -> GameModule:
	return ModuleRegistry.get_module("scenery")


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	if sequence().is_empty() or sequence().any(func(n: int) -> bool: return n not in [0, 1]):
		errs.append("a sequência da lagoa só aceita 0 e 1")
	for n in sequence():
		if plate_piece(n).is_empty():
			errs.append("a cripta não tem a placa %d" % n)
	if DataRegistry.get_def("spots", LAGOON).is_empty():
		errs.append("a pedra da lagoa sumiu de spots.json")
	return errs
