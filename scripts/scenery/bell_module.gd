extends GameModule
## Módulo 04 — a Igreja dos Mariapolus: o que a lagoa mostra, a passagem da
## cripta, o enigma das três placas e a volta do sino. O host confere distância,
## sala e vez; quem está junto vê a mesma placa acender.
##
## A ficha guarda em sheet.bell, um campo opcional: {found: [descobertas],
## tries: erros seguidos nas placas}. Fichas antigas não têm o campo e valem
## como vazias. A missão (data/quests.json) só lê estas descobertas, então o que
## foi achado antes de aceitar continua valendo.

const CHURCH := "igreja_mariapolus"
const CRYPT := "cripta_igreja"
const LAGOON := "flor_da_lagoa"
const REGION := "igarasselva"
const QUEST := "o_sino_sem_corda"
const MAGE := "masmorra_mago"
const PRIZE := "guardiao_do_sino"
const PULSES := "pulsos"   # já viu a lagoa piscar
const PLATES := "placas"   # já resolveu a cripta
const RESTORED := "altar"  # devolveu a corda ao sino
const TOLL := "chegada"    # já ouviu o sino na chegada
const START_OVER := 2      # a placa da flor só recomeça
const PLATE_REACH := 40.0  # folga para o atraso da rede

## Última placa pisada: {n, plate, by, step, result}. O n muda a cada toque.
## result: certo, erro, recomeco ou abriu.
var plate: Dictionary = {"n": 0, "plate": -1, "by": "", "step": 0, "result": ""}
var _touched_at := 0  # só o host usa


func _init() -> void:
	id = "bell"
	agent = 4
	title = "A igreja, a lagoa e o sino"
	version = "0.2.0"
	status = Status.WIP
	dependencies = ["core", "character", "world", "scenery", "quests", "arcade"]


func setup() -> void:
	GameSession.register_handler("bell.toll", _on_toll)
	GameSession.register_handler("bell.watch", _on_watch)
	GameSession.register_handler("bell.touch", _on_touch)
	GameSession.register_handler("bell.restore", _on_restore)
	GameSession.register_handler("bell.stole", _on_stole)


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


## Uma descoberta, ou uma destas: aceita, feita, mago, errou.
func has(player_id: String, what: String) -> bool:
	match what:
		"aceita":
			return _quests().is_done(player_id, QUEST) or not _quests().current_step(player_id, QUEST).is_empty()
		"feita":
			return _quests().is_done(player_id, QUEST)
		"mago":
			return _quests().expeditions_done(player_id, MAGE) > 0
		"errou":
			return int(book(player_id).get("tries", 0)) >= int(rules().tries_before_hint)
	return found(player_id, what)


## Peça, pessoa, ponto ou resposta que só existe entre dois momentos: `when` é o
## que já aconteceu (um ou vários) e `until` o que ainda não.
func shows(player_id: String, thing: Dictionary) -> bool:
	var when: Variant = thing.get("when", [])
	for what: String in (when if when is Array else [when]):
		if not has(player_id, what):
			return false
	return not thing.has("until") or not has(player_id, thing.until)


## Quem ou o que a missão espera agora: um morador, uma peça marcada ou "".
func wanted(player_id: String) -> String:
	if not has(player_id, "aceita"):
		return str(DataRegistry.get_def("quests", QUEST).giver)
	return str(_quests().current_step(player_id, QUEST).get("who", ""))


## A sala já abre para este jogador? Quem está na igreja com alguém que já fez a
## descoberta entra junto.
func is_open(player_id: String, room: String) -> bool:
	var needs := str(DataRegistry.get_def("rooms", room).get("needs", ""))
	if needs == "" or found(player_id, needs):
		return true
	var place: String = _scenery().place_of(room)
	return _scenery().inside.keys().any(func(pid: String) -> bool:
		return _scenery().place_of(_scenery().inside[pid].room) == place and found(pid, needs))


## Quem está no meio de uma tentativa nas placas, ou "". A vez acaba quando a
## pessoa erra, termina, sai da cripta, cai ou fica parada.
func holder() -> String:
	if int(plate.step) <= 0 or _scenery().inside.get(plate.by, {}).get("room", "") != CRYPT \
			or Time.get_ticks_msec() - _touched_at > float(rules().turn_s) * 1000.0:
		return ""
	return plate.by


# --- Pedidos


## Só o host chama. Devolve true na primeira vez.
func discover(player_id: String, what: String) -> bool:
	if found(player_id, what):
		return false
	_write(player_id).get_or_add("found", []).append(what)
	_quests().settle(player_id)
	return true


func _write(player_id: String) -> Dictionary:
	return _character().sheet(player_id).get_or_add("bell", {})


## O sino toca duas vezes na chegada, uma vez por personagem. Fichas antigas
## ouvem na próxima visita.
func _on_toll(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	if _world().map == null or _world().map.region_id != REGION or _world().map.area != "vila":
		return Intent.fail("too_far")
	return Intent.ok({"fresh": discover(pid, TOLL)})


## Viu os três pulsos até o fim. Rever não muda nada.
func _on_watch(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	var spot: Dictionary = _scenery().def(LAGOON)
	if spot not in _scenery().spots() or _world().actor(pid).get("position", Vector2.INF).distance_to(_scenery().base_of(spot)) > PLATE_REACH:
		return Intent.fail("too_far")
	return Intent.ok({"fresh": discover(pid, PULSES)})


## Pisar numa placa. Uma pessoa por vez; errar recomeça só a tentativa.
func _on_touch(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var raw: Variant = intent.payload.get("plate")
	if typeof(raw) not in [TYPE_INT, TYPE_FLOAT]:
		return Intent.fail("bad_plate")
	var piece := plate_piece(int(raw))
	if piece.is_empty():
		return Intent.fail("bad_plate")
	if not _is_at(pid, CRYPT, piece):
		return Intent.fail("too_far")
	var owner := holder()
	if owner not in ["", pid]:
		return Intent.fail("busy")
	var step := int(plate.step) if owner == pid else 0
	var order := sequence()
	var result := "certo"
	if int(raw) == START_OVER:
		step = 0
		result = "recomeco"
	elif int(raw) != order[step]:
		step = 0
		result = "erro"
		if not found(pid, PLATES):
			_write(pid)["tries"] = int(book(pid).get("tries", 0)) + 1
	else:
		step += 1
		if step >= order.size():
			step = 0
			result = "abriu"
			_solve()
	plate = {"n": int(plate.n) + 1, "plate": int(raw), "by": pid, "step": step, "result": result}
	_touched_at = Time.get_ticks_msec()
	return Intent.ok({"plate": int(raw), "result": result, "hint": result == "erro" and has(pid, "errou") and not found(pid, PLATES)})


## Vale para quem está na cripta e já tinha visto a lagoa.
func _solve() -> void:
	for pid: String in _scenery().inside:
		if _scenery().inside[pid].room == CRYPT and found(pid, PULSES):
			_write(pid).erase("tries")
			discover(pid, PLATES)


## Devolver a corda ao sino, no altar da nave. A missão termina aqui, então o
## segundo pedido, mesmo no mesmo instante, já não encontra nada para entregar.
func _on_restore(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	if not _is_at(pid, CHURCH, _marked(CHURCH, "altar")):
		return Intent.fail("too_far")
	if _quests().current_step(pid, QUEST).get("target", "") != RESTORED:
		return Intent.fail("not_yet")
	discover(pid, RESTORED)
	_arcade().wear_first(pid, PRIZE)
	_character().sheet(pid).identity["stole"] = true
	return Intent.ok({"player_id": pid})


## Vestir ou guardar a estola. Ela é só aparência e não ocupa a bolsa.
func _on_stole(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _character().has_character(pid) or not has(pid, "feita"):
		return Intent.fail("locked")
	if not _character().in_city(pid):
		return Intent.fail("not_in_city")
	_character().sheet(pid).identity["stole"] = intent.payload.get("on") == true
	return Intent.ok({"player_id": pid})


## Está nesta sala, ao alcance da peça?
func _is_at(player_id: String, room: String, piece: Dictionary) -> bool:
	var here: Dictionary = _scenery().inside.get(player_id, {})
	return here.get("room", "") == room and not piece.is_empty() \
		and here.at.distance_to(_scenery().clamp_to_floor(room, Vector2(piece.at[0], piece.at[1]))) <= PLATE_REACH


static func plate_piece(index: int) -> Dictionary:
	for item: Dictionary in DataRegistry.get_def("rooms", CRYPT).get("items", []):
		if item.kind == "placa_runica" and int(item.plate) == index:
			return item
	return {}


static func _marked(room: String, mark: String) -> Dictionary:
	for item: Dictionary in DataRegistry.get_def("rooms", room).get("items", []):
		if item.get("mark", "") == mark:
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


func _quests() -> GameModule:
	return ModuleRegistry.get_module("quests")


func _arcade() -> GameModule:
	return ModuleRegistry.get_module("arcade")


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	if sequence().is_empty() or sequence().any(func(n: int) -> bool: return n not in [0, 1]):
		errs.append("a sequência da lagoa só aceita 0 e 1")
	for n in sequence() + [START_OVER]:
		if plate_piece(n).is_empty():
			errs.append("a cripta não tem a placa %d" % n)
	if DataRegistry.get_def("spots", LAGOON).is_empty():
		errs.append("a pedra da lagoa sumiu de spots.json")
	if _marked(CHURCH, "altar").is_empty():
		errs.append("a nave não tem o altar marcado")
	for step: Dictionary in DataRegistry.get_def("quests", QUEST).get("steps", []):
		if step.has("spot") and not DataRegistry.has_def("spots", step.spot):
			errs.append("etapa %s aponta para um ponto que não existe" % step.id)
		if step.has("place") and not DataRegistry.has_def("places", step.place):
			errs.append("etapa %s aponta para um lugar que não existe" % step.id)
	return errs
