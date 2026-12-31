extends GameModule
## Módulo 04 — transporte: o Terminal Pelopedas Silvestre e as viagens de ônibus.
## As paradas, os requisitos e os preços ficam em data/routes.json. O que cada
## personagem já descobriu fica no diário dele (journal.stops), então nada aqui
## depende da campanha nem do anfitrião.
##
## Viagem em grupo: o anfitrião escolhe (transport.board), todos respondem
## (transport.answer) e só então o ônibus sai.

const HOME := "vila_inicial"
const DRIVER := "silvestre"
const PLACE_KIND := "terminal"
const ANSWER_TIME := 30.0

## Convite ou viagem mais recente. O host manda, o cliente recebe pela rede:
## {id, state (convite, viajando ou recusada), from, to, region, votes, riders, fresh, by}.
var trip: Dictionary = {}

var _last_id := 0
var _left := 0.0


func _init() -> void:
	id = "transport"
	agent = 4
	title = "Transporte entre regiões"
	version = "0.1.0"
	status = Status.WIP
	dependencies = ["core", "character", "world", "quests"]


func setup() -> void:
	GameSession.register_handler("transport.board", _on_board)
	GameSession.register_handler("transport.answer", _on_answer)


# --- Consultas


## Parada em que o grupo está, ou "" fora do mundo.
func here() -> String:
	return "" if _world().map == null else stop_of(_world().map.region_id)


## As três regiões natais são a mesma parada.
static func stop_of(region_id: String) -> String:
	return HOME if DataRegistry.get_def("regions", region_id).get("is_origin", false) else region_id


func visited(player_id: String, stop: String) -> bool:
	return stop == HOME or stop in _journal(player_id).get("stops", [])


## Expedições que ainda faltam para este personagem viajar até a parada. Uma
## parada já visitada nunca volta a fechar.
func missing(player_id: String, stop: String) -> Array:
	if visited(player_id, stop):
		return []
	return DataRegistry.get_def("routes", stop).get("needs", []).filter(func(id: String) -> bool:
		return _quests().expeditions_done(player_id, id) == 0)


## "aqui", "aberta", "bloqueada" ou "obras" (a região ainda não existe no jogo).
func status_of(player_id: String, stop: String) -> String:
	if stop == here():
		return "aqui"
	if not DataRegistry.get_def("routes", stop).get("open", false):
		return "obras"
	return "aberta" if missing(player_id, stop).is_empty() else "bloqueada"


## A primeira viagem até uma parada é de graça.
func price(player_id: String, stop: String) -> int:
	return int(DataRegistry.get_def("routes", stop).get("cost", 0)) if visited(player_id, stop) else 0


## Quem do grupo ainda não pode ir: {player_id: [expedições que faltam]}.
func held_back(stop: String) -> Dictionary:
	var out := {}
	for pid: String in _world().player_ids():
		var needs := missing(pid, stop)
		if not needs.is_empty():
			out[pid] = needs
	return out


func is_at_terminal(player_id: String) -> bool:
	return _world().is_near_npc(player_id, DRIVER) \
		or DataRegistry.get_def("places", _world().near_place(player_id)).get("kind", "") == PLACE_KIND


## Região em que o personagem volta ao jogo: onde salvou, se ele chegou lá pelo
## ônibus; senão, a região natal.
func start_region(player_id: String) -> String:
	var sheet: Dictionary = _character().sheet(player_id)
	var region := str(sheet.get("location", {}).get("region_id", ""))
	if DataRegistry.get_def("routes", region).get("open", false) and visited(player_id, region):
		return region
	return sheet.identity.region


## Uma fala de Seu Silvestre para a ocasião. As que citam o destino têm preferência.
static func line(when: String, to := "") -> String:
	var fits := DataRegistry.list_defs("driver_lines").filter(func(d: Dictionary) -> bool:
		return d.when == when and d.get("to", "") in ["", to])
	var exact := fits.filter(func(d: Dictionary) -> bool: return d.get("to", "") != "")
	fits = fits if exact.is_empty() else exact
	return "" if fits.is_empty() else str(fits.pick_random().text)


## O cumprimento muda com o progresso e com a hora do aparelho.
func greeting(player_id: String) -> String:
	for stop: String in DataRegistry.list_ids("routes"):
		if status_of(player_id, stop) == "aberta" and not visited(player_id, stop):
			return line("novidade")
	var world := ModuleRegistry.get_module("world")
	# Na ilha, quem ainda não venceu tudo ouve para que lado ficam as masmorras.
	if world.map is IslandMap and world.expeditions_here().any(func(d: Dictionary) -> bool:
			return ModuleRegistry.get_module("quests").expeditions_done(player_id, d.id) == 0) and randi() % 2 == 0:
		return line("rumo")
	var hour := int(Time.get_time_dict_from_system().hour)
	var part := "noite" if hour < 5 or hour >= 18 else ("manha" if hour < 12 else "tarde")
	return line(part if randi() % 3 == 0 else "ola")


# --- Viagem (só o host)


func tick(delta: float) -> void:
	if not GameSession.is_authority():
		return
	refresh()
	if trip.get("state", "") != "convite":
		return
	_left -= delta
	if _left <= 0.0:
		_refuse("")


## Encerra um convite que perdeu o sentido e parte quando todos aceitaram.
func refresh() -> void:
	if not GameSession.is_authority():
		return
	if _world().map == null:
		trip = {}
		return
	if trip.get("state", "") != "convite":
		return
	if _world().actor(trip.by).is_empty() or here() != trip.from or _world().map.area != _world().SAFE_CHECKPOINT:
		_refuse("")
	elif _world().player_ids().all(func(pid: String) -> bool: return trip.votes.has(pid)):
		if refusal(trip.to) == "":
			_depart()
		else:
			_refuse("")


## Motivo para o grupo não poder ir agora, ou "".
func refusal(stop: String) -> String:
	if not DataRegistry.has_def("routes", stop):
		return "unknown_stop"
	if stop == here():
		return "already_here"
	if not DataRegistry.get_def("routes", stop).open:
		return "closed"
	if _world().player_ids().any(func(pid: String) -> bool: return _world().actor(pid).frozen):
		return "down"
	if not held_back(stop).is_empty():
		return "locked"
	if _world().player_ids().any(func(pid: String) -> bool:
			return int(_character().sheet(pid).progression.get("coins", 0)) < price(pid, stop)):
		return "not_enough_coins"
	return ""


func _on_board(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if _world().actor(pid).is_empty():
		return Intent.fail("not_in_world")
	if pid != GameSession.local_player_id and _world().player_ids().size() > 1:
		return Intent.fail("host_only")
	if not is_at_terminal(pid):
		return Intent.fail("too_far")
	refresh()
	if trip.get("state", "") == "convite":
		return Intent.fail("busy")
	var stop := str(intent.payload.get("to", ""))
	var reason := refusal(stop)
	if reason != "":
		return Intent.fail(reason)
	_last_id += 1
	_left = ANSWER_TIME
	trip = {"id": _last_id, "state": "convite", "from": here(), "to": stop, "region": "", "by": pid,
		"votes": {pid: true}, "riders": [], "fresh": []}
	refresh()
	return Intent.ok({"state": trip.state})


func _on_answer(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if trip.get("state", "") != "convite" or intent.payload.get("id") != trip.id:
		return Intent.fail("no_trip")
	if _world().actor(pid).is_empty():
		return Intent.fail("not_in_world")
	if intent.payload.get("yes") is not bool:
		return Intent.fail("bad_answer")
	if intent.payload.yes:
		trip.votes[pid] = true
		refresh()
	else:
		_refuse(pid)
	return Intent.ok()


func _refuse(player_id: String) -> void:
	trip["state"] = "recusada"
	trip["by"] = player_id  # quem preferiu ficar; vazio se o tempo acabou


func _depart() -> void:
	var stop: String = trip.to
	var riders: Array = _world().player_ids()
	for pid: String in riders:
		_character().spend_coins(pid, price(pid, stop))
		if not visited(pid, stop):
			trip.fresh.append(pid)
			var journal := _journal(pid)
			journal["stops"] = journal.get("stops", []) + [stop]
			_remember(pid, stop)
	var region: String = DataRegistry.get_def("routes", stop).region
	if stop == HOME:
		region = _character().sheet(trip.by).identity.region
	trip["riders"] = riders
	trip["old_region"] = _world().map.region_id
	trip["region"] = region
	trip["state"] = "viajando"
	_world().travel_region(region)


## A descoberta entra no Livro de Memórias.
func _remember(player_id: String, stop: String) -> void:
	var text: String = DataRegistry.get_def("routes", stop).get("memory", "")
	if text != "":
		_journal(player_id).get_or_add("memories", []).append({"id": "descoberta_" + stop, "text": text})
		EventBus.memory_recorded.emit("descoberta_" + stop)


# --- Apoio


func _journal(player_id: String) -> Dictionary:
	return _character().sheet(player_id).get("journal", {})


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func _quests() -> GameModule:
	return ModuleRegistry.get_module("quests")


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	for route in DataRegistry.list_defs("routes"):
		for need: String in route.needs:
			if not DataRegistry.has_def("expeditions", need):
				errs.append("%s pede a expedição %s, que não existe" % [route.id, need])
		if route.open and route.region != "" and not DataRegistry.has_def("regions", route.region):
			errs.append("%s abre a região %s, que não existe" % [route.id, route.region])
	for when: String in ["ola", "manha", "tarde", "noite", "novidade", "historia", "aqui", "bloqueado", "obras", "saida"]:
		if line(when) == "":
			errs.append("Seu Silvestre não tem fala para " + when)
	return errs
