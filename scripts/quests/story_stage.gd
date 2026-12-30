class_name StoryStage
extends RefCounted
## Módulo 08 — as lutas das missões pessoais (data/stages.json), no campo de treino:
## a ficha de cada um fica guardada, ninguém cai e nada do que acontece vale fora.
## Um palco é uma lista de momentos (`beats`), um atrás do outro:
##   who, text: a fala. hint: o que fazer. foes: {tipo: quantidade} que precisam
##   estar de pé no começo. refill: quem cai volta enquanto o momento dura.
##   power: poder emprestado daqui em diante. domain: Expansão de Domínio emprestada
##   a quem abriu a missão. hold: o poder não acaba. until: o que encerra o momento:
##   "fala" (o tempo de ler), "vencer", "vida" (o primeiro inimigo em `pct` %),
##   "poder", "dominio", "vaga" (parar dentro de `zone`, já transformado), "critico"
##   (acertar um), "cansaco" (o que vem depois do poder), "bolinhas" (inimigos
##   gastaram `amount` da mãe) "carimbo" (alguém foi demitido)
##   "golpes" (o grupo acertou `amount`) ou "prova" (alguém fez `amount` de `proof`,
##   contadas em PowerUpgrades: pecas, birra, tiros, recados, raios ou copia_<poder>),
##   "passar" (acabou o poder e o que vem depois dele) ou "visitas" (as runas
##   passaram por todos os `patients`, em células).
##   improved: o poder emprestado já vem melhorado. shape: a forma sai marcada.
##   offer: os dois poderes que os Dois Bolsos mostram. hp: a vida de quem chega.
##   spare: ninguém cai a não ser demitido, para dar tempo de ver o carimbo.
##   if: o momento só acontece para quem pode: "troca" (alguém tem um especial para
##   equipar na bolsa) ou "especial" (alguém tem um especial em uso).
##   until "equipar" (escolheu o especial na bolsa, e a escolha vale fora do palco),
##   "especial" (usou o próprio) ou "bebeu" (uma bebida fazendo efeito).
##   drink: selo dado a quem chega sem nenhuma bebida. plan, ground, spawn e exit, no
##   palco: um lugar da vila já pintado (DungeonMap._build_plan, StageView.paint_ground).
##   "roubou": a Mão Leve pegou o poder de alguém.
##   near: a que distância do centro chegam, em células.
##   As brincadeiras que não são luta (teclas, copos, balde...) ficam em StageGames.
##   passive: passiva emprestada daqui em diante. wound: a parte da vida com que o
##   grupo fica durante o momento.
## O host conta tudo; o amigo recebe só o momento atual, por net_state().

const READ := 0.055      # segundos por letra
const PARK_S := 1.0
const DOMAIN_LEVEL := 10
const FAR := 6.0         # células entre o centro e quem chega

var at := -1
var time := 0.0
var parked := 0.0
var lead := ""
var over := false
var visited: Array = []  # quais `patients` já receberam a visita

var games: StageGames

var _combat: GameModule
var _passive := ""
var _power := ""
var _domain := ""
var _improved := false
var _hits := 0  # acertos do grupo quando o momento começou
var _equipped := false
var _used := false  # alguém usou o próprio especial neste momento
var _crits := 0  # críticos do grupo quando o momento começou


func _init(combat: GameModule) -> void:
	_combat = combat
	games = StageGames.new(self, combat)


static func is_one(map: VillageMap) -> bool:
	return map is DungeonMap and DataRegistry.has_def("stages", (map as DungeonMap).expedition)


func on() -> bool:
	return is_one(_world().map)


func def() -> Dictionary:
	return (_world().map as DungeonMap).definition() if on() else {}


func beat() -> Dictionary:
	var beats: Array = def().get("beats", [])
	return beats[at] if at >= 0 and at < beats.size() else {}


func reset() -> void:
	at = -1
	time = 0.0
	parked = 0.0
	lead = ""
	over = false
	games.clear()
	_passive = ""
	_power = ""
	_domain = ""
	_improved = false


## Este é o momento de escolher o especial na bolsa: a troca vale aqui também.
func swaps() -> bool:
	return on() and beat().get("until", "") == "equipar"


## O palco está emprestando este poder? Ele vem na versão base.
func lends(power: String) -> bool:
	return on() and power != "" and power == _power


## O poder emprestado aqui é o melhorado?
func improves(power: String) -> bool:
	return on() and _improved and power == _power


# --- Só o host


func equipped() -> void:
	_equipped = true


func special_used() -> void:
	_used = true


## Leva o grupo. Retorna "" ou um código de erro.
func open(pid: String, id: String) -> String:
	if not DataRegistry.has_def("stages", id):
		return "unknown_stage"
	if _world().difficulty.waiting():
		return "busy"
	if _world().player_ids().any(func(other: String) -> bool: return _world().actor(other).frozen):
		return "ally_down"
	_world().start_expedition(id)
	reset()
	lead = pid
	for other: String in _world().player_ids():
		_combat.training.keep(other)
	return ""


## Domínio emprestado a quem abriu a missão, ou "".
func domain_of(pid: String) -> String:
	return _domain if pid == lead else ""


func tick(dt: float) -> void:
	if over:
		return
	if at < 0:
		_go(0)
	_lend()
	var now := beat()
	time += dt
	var live := _live()
	if now.get("until", "fala") == "fala" or (StageGames.is_game(now.until) and now.get("calm", false)):
		for e: Dictionary in live:
			e.cooldown = maxf(e.cooldown, 0.8)  # ninguém bate no meio da fala
	if now.get("refill", false) and live.is_empty():
		_bring(now)
	if _is_done(now, dt, live):
		_go(at + 1)


func _is_done(now: Dictionary, dt: float, live: Array) -> bool:
	if StageGames.is_game(now.get("until", "")):
		return games.tick(dt)
	match now.get("until", "fala"):
		"vencer":
			return live.is_empty()
		"vida":
			return live.is_empty() or int(live[0].hp) * 100 <= int(live[0].max_hp) * int(now.pct)
		"poder":
			return _world().player_ids().any(func(pid: String) -> bool: return _shaped(pid))
		"roubou":
			return _world().player_ids().any(func(pid: String) -> bool: return _combat.player(pid).get("copied", false) and _combat.player(pid).get("power", "") != "")
		"critico":
			return _count("crits") > _crits
		"golpes":
			return _count("hits") - _hits >= int(now.amount)
		"equipar":
			return _equipped
		"especial":
			return _used
		"bebeu":
			return _world().player_ids().any(func(pid: String) -> bool: return _alchemy().is_drunk(pid))
		"cansaco":
			return _world().player_ids().any(func(pid: String) -> bool: return _combat.player(pid).get("after", "") == _power)
		"prova":
			return _world().player_ids().any(func(pid: String) -> bool:
				return _combat._powers.upgrades.count(pid, now.proof) >= int(now.amount))
		"visitas":
			_visit(now)
			return visited.size() >= now.patients.size()
		"passar":
			return time > 0.5 and _world().player_ids().all(func(pid: String) -> bool:
				return _combat.player(pid).get("after", "") == "" and _combat.player(pid).get("power", "") == "")
		"bolinhas":
			return _balls() >= int(now.amount)
		"carimbo":
			return not _combat.domain.office.stamps.is_empty()
		"dominio":
			return _combat.domain.owner == lead and _combat.domain.left > 0.0
		"vaga":
			var zone := zone_of(now)
			var inside: bool = _world().player_ids().any(func(pid: String) -> bool:
				var a: Dictionary = _world().actor(pid)
				return _shaped(pid) and a.dir == Vector2.ZERO and zone.has_point(a.position))
			parked = parked + dt if inside else 0.0
			return parked >= PARK_S
	return time >= clampf(str(now.get("text", "")).length() * READ, 2.4, 8.0)


## O poder emprestado já vale: com forma, só depois da montagem.
func _shaped(pid: String) -> bool:
	var p: Dictionary = _combat.player(pid)
	return _power != "" and p.get("power", "") == _power and RacePowers.calling(p) <= 0.0 and (RacePowers.shape(p).is_empty() or not RacePowers.form(p).is_empty())


func _count(what: String) -> int:
	var out := 0
	for pid: String in _world().player_ids():
		out += int(_combat.training.row(pid)[what])
	return out


## Quem está nas runas de alguém conta como visitado.
func _visit(now: Dictionary) -> void:
	for pid: String in _world().player_ids():
		var p: Dictionary = _combat.player(pid)
		if p.get("power", "") != "invocacao":
			continue
		for i in now.patients.size():
			var spot := spot_of(now.patients[i])
			if i not in visited and RacePowers._inside(p, spot):
				visited.append(i)
				_combat.events.append({"type": "mend", "pos": spot, "amount": 2.0})
				_combat.notice(spot, "Consulta %d de %d" % [visited.size(), now.patients.size()])


## Meio de uma célula contada a partir do centro da sala.
func spot_of(cell: Array) -> Vector2:
	return VillageMap.center_of(_middle() + Vector2i(int(cell[0]), int(cell[1])))


## Poderes que os Dois Bolsos mostram neste momento, ou vazio para sortear.
func offer() -> Array:
	return beat().get("offer", []) if on() else []


## Bolinhas da mãe que já bateram em alguém.
func _balls() -> int:
	var out := 0
	for id in _combat.domain.mother.used.size() * 8:
		out += int(_combat.domain.mother.is_spent(id))
	return out


## Neste momento, os inimigos ficam com 1 de vida em vez de cair por este golpe.
func spares(category: String) -> bool:
	return category != "demissao" and beat().get("spare", false)


## Lugar marcado no chão, em pixels.
func zone_of(now: Dictionary) -> Rect2:
	var z: Array = now.zone
	return Rect2(Vector2(_middle() + Vector2i(int(z[0]), int(z[1]))) * VillageMap.TILE, Vector2(z[2], z[3]) * VillageMap.TILE)


func _middle() -> Vector2i:
	return (_world().map as DungeonMap).rooms[0].rect.get_center()


func _go(next: int) -> void:
	while next < def().beats.size() and not _fits(def().beats[next]):
		next += 1
	at = next
	_equipped = false
	_used = false
	time = 0.0
	parked = 0.0
	if at >= def().beats.size():
		over = true
		return
	var now := beat()
	_crits = _count("crits")
	_hits = _count("hits")
	if now.get("until", "") == "cansaco":
		for pid: String in _world().player_ids():
			_combat.player(pid).merge({"after": "", "after_left": 0.0}, true)
	if now.has("power"):
		_power = now.power
	_improved = now.get("improved", _improved)
	_passive = now.get("passive", _passive)
	_combat._powers.upgrades.clear_proofs()
	visited.clear()
	if now.has("domain"):
		_domain = now.domain
		_combat.domain.bind_player(lead)
	if now.has("drink"):
		_pour(now.drink)
	_set_solids()
	games.begin(now)
	_bring(now)


func _fits(b: Dictionary) -> bool:
	match b.get("if", ""):
		"troca":
			return _world().player_ids().any(func(pid: String) -> bool: return _character().can_choose_power(pid))
		"especial":
			return _world().player_ids().any(func(pid: String) -> bool: return _character().power(pid) != "")
	return true


## Quem já bebeu tudo recebe outra, porque a ficha daqui é uma cópia, e ninguém
## espera a recarga de uma bebida tomada antes.
func _pour(seal: String) -> void:
	for pid: String in _world().player_ids():
		_alchemy().ready_drinks(pid)
		if not _alchemy().potions(pid).any(func(p: Dictionary) -> bool: return int(p.doses) > 0):
			_alchemy().receive(pid, seal, 1)


## Enquanto o empréstimo vale, nada precisa recarregar. Quem chega no meio também recebe.
func _lend() -> void:
	for pid: String in _world().player_ids():
		var p: Dictionary = _combat.player(pid)
		if p.is_empty():
			continue
		p.alcoholism = float(p.max_alcoholism)
		if beat().get("until", "") == "especial":
			p.power_rest = 0.0
		var identity: Dictionary = _character().sheet(pid).get("identity", {})
		if _passive != "" and identity.get("passive", "") != _passive and _combat.training.holds(pid):
			identity["passive"] = _passive
			_character()._powers_changed(pid)
		if beat().has("wound"):
			p.shield = 0.0
			p.hp = minf(p.hp, maxf(1.0, float(p.max_hp) * float(beat().wound)))
		if _power == "":
			continue
		if identity.get("power", "") != _power and _combat.training.holds(pid):
			identity["power"] = _power
			_character()._powers_changed(pid)
		if p.power != "" and _power != RacePowers.COPY and (p.power != _power or p.weak or p.copied):
			_combat._powers.finish(pid)  # o que a pessoa já tinha ligado dá lugar ao emprestado
			p.merge({"after": "", "after_left": 0.0}, true)
		p.power_rest = 0.0
		if beat().has("shape") and p.power == _power:
			p.shape = beat().shape
		if beat().get("hold", false) and p.power == _power:
			p.power_left = maxf(p.power_left, RacePowers.time_of(p) * 0.5)
	if _domain != "" and _combat.domain.owner == "" and _combat.domain.players.has(lead):
		_combat.domain.players[lead].merge({"charge": 100.0, "cool": 0.0, "fatigue": 0.0}, true)


## Peças que se contornam: valem do momento `from` até antes de `to`.
func _set_solids() -> void:
	var map := _world().map as DungeonMap
	var changed := false
	for prop: Dictionary in def().get("props", []):
		if not prop.get("solid", false):
			continue
		for y in int(prop.size[1]):
			for x in int(prop.size[0]):
				var cell := _middle() + Vector2i(int(prop.at[0]) + x, int(prop.at[1]) + y)
				if shows(prop) == map.blocked.has(cell):
					continue
				changed = true
				if shows(prop):
					map.blocked[cell] = true
				else:
					map.blocked.erase(cell)
	if changed:
		_world().check_spawns()


func shows(prop: Dictionary) -> bool:
	return at >= int(prop.get("from", 0)) and at < int(prop.get("to", 999))


## Completa os inimigos do momento, em volta do centro da sala.
func _bring(now: Dictionary) -> void:
	var room: Dictionary = (_combat._map as DungeonMap).rooms[0]
	var level := 1 + int(_combat._party_level() / 5.0)
	var i := 0
	for type: String in now.get("foes", {}):
		var here := _live().filter(func(e: Dictionary) -> bool: return e.type == type).size()
		for n in int(now.foes[type]) - here:
			var spot: Vector2 = VillageMap.center_of(_middle()) + Vector2.from_angle(-2.2 + i * 1.3) * float(now.get("near", FAR)) * VillageMap.TILE * Vector2(1.0, 0.6)
			if not _combat._map.is_free(VillageMap.cell_of(spot)):
				spot = _combat._spot_in(room)
			var e: Dictionary = _combat.arrive(room, type, spot, level)
			e.cooldown = maxf(e.cooldown, Training.START_GRACE)
			if now.has("hp"):
				e.max_hp = int(now.hp)
				e.hp = e.max_hp
			i += 1


func _live() -> Array:
	return _combat.enemies.values().filter(func(e: Dictionary) -> bool: return e.hp > 0 and e.state != _combat.State.DEFEATED)


## Acabou: o grupo volta para onde estava, com a ficha de antes, e a missão anda.
## Chamado no começo de um quadro, porque troca o mapa.
func leave() -> void:
	var id: String = def().get("id", "")
	over = false
	if id == "":
		return
	var group: Array = Array(_world().player_ids())
	_world().travel_to("vila")
	for pid: String in group:
		ModuleRegistry.get_module("quests").stage_done(pid, id)


# --- Rede


func net_state() -> Dictionary:
	return {"at": at, "lead": lead, "parked": parked, "game": games.state} if on() else {}


func net_apply(data: Dictionary) -> void:
	at = data.get("at", -1)
	lead = data.get("lead", "")
	parked = data.get("parked", 0.0)
	games.state = data.get("game", {})


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _alchemy() -> GameModule:
	return ModuleRegistry.get_module("alchemy")


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")
