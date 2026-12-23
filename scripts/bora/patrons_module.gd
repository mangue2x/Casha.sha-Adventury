extends GameModule
## Módulo 05 — os frequentadores dos salões do Bora Bora (data/patrons.json). O
## grupo anda junto pelo mapa, então só um salão por vez tem gente. O host
## decide o que cada um faz, quem levanta para passear e quem puxa conversa
## (data/patron_chats.json); todos os jogadores no salão veem a mesma cena.
## Sem ninguém no salão, nada anda.
##
## De madrugada só ficam os de `late`; os outros se despedem, saem pela porta e
## voltam de manhã. Quem deu uma missão a alguém do salão espera a notícia.

const ROOM := "salao_bora"  # o das vilas natais; `room` em patrons.json diz os outros
const WALK := 24.0           # pixels por segundo
const NEAR := 34.0           # daqui o freguês cumprimenta quem chega
const CHAT_WAIT := [5.0, 13.0]
const WALK_WAIT := [14.0, 30.0]
const PAUSE := [0.6, 1.4]    # silêncio entre duas falas
const STAY := [4.0, 7.0]     # na ponta do passeio
const READ_S := 1.7
const LETTER_S := 0.055
const LATE := [23.0, 5.0]    # a madrugada do bar, em horas do mundo

var who: Dictionary = {}     # freguês -> {at, anim, flip, thought, left, path, back, gone, leaving, bye}
var line: Dictionary = {}    # a fala no ar: {npc, text}; só uma de cada vez
var rng := RandomNumberGenerator.new()
var hall := ROOM             # o salão que está vivo agora

var _chat: Array = []        # falas que ainda vêm nesta conversa
var _cast: Array = []        # quem está na conversa
var _line_left := 0.0
var _chat_wait := 4.0
var _walk_wait := 12.0
var _bag: Array = []         # conversas embaralhadas: todas passam antes de uma voltar
var _last := ""
var _settled := false        # quem fica a esta hora já foi arrumado
var _due := false            # alguém está para sair ou entrar: ninguém mais puxa conversa
var _times: Array = []       # [madrugada, chuva] do último quadro
var _greeted: Dictionary = {} # player_id -> [fregueses que já deram oi nesta visita]


func _init() -> void:
	id = "patrons"
	agent = 5
	title = "Frequentadores do Bora Bora"
	version = "0.1.0"
	status = Status.WIP
	dependencies = ["core", "world", "scenery", "quests", "bora", "sky"]


func setup() -> void:
	rng.randomize()
	clear()


func clear() -> void:
	hall = ROOM
	_bag = []
	who.clear()
	for def in DataRegistry.list_defs("patrons"):
		who[def.id] = {"at": seat_of(def.id), "anim": "sentado", "flip": def.flip, "thought": "", "left": 0.0, "path": [], "back": [],
			"gone": false, "leaving": false, "bye": false}
	_settled = false
	_times = []
	_hush()
	_chat_wait = 4.0
	_walk_wait = 12.0
	_greeted.clear()


static func room_of(npc: String) -> String:
	return DataRegistry.get_def("patrons", npc).get("room", ROOM)


## Quem frequenta este salão.
func crowd(room: String) -> Array:
	return who.keys().filter(func(npc: String) -> bool: return room_of(npc) == room)


## Quem está no salão agora.
func present(room: String) -> Array:
	return crowd(room).filter(func(npc: String) -> bool: return not who[npc].gone)


func is_late() -> bool:
	return _sky().between(LATE[0], LATE[1])


func is_raining() -> bool:
	return float(_sky().weather_def().rain) > 0.0


## O salão que tem jogador dentro, ou "".
func _open_hall() -> String:
	for def in DataRegistry.list_defs("patrons"):
		if not _scenery().guests("", room_of(def.id)).is_empty():
			return room_of(def.id)
	return ""


static func seat_of(npc: String) -> Vector2:
	var def := DataRegistry.get_def("patrons", npc)
	return Vector2(def.seat[0], def.seat[1])


## Onde o freguês está agora, para quem quer conversar com ele.
func place_of(npc: String) -> Vector2:
	return who[npc].at if who.has(npc) and not who[npc].gone else Vector2.INF


func is_seated(npc: String) -> bool:
	return who[npc].path.is_empty() and who[npc].back.is_empty() and who[npc].anim not in ["levantando", Patrons.SIT]


# --- A cena


func tick(delta: float) -> void:
	if not GameSession.is_authority():
		return
	var open := _open_hall()
	if open != "" and open != hall:  # outra região, outra turma
		hall = open
		_settled = false
		_hush()
	var guests: Array = _scenery().guests("", hall)
	for pid: String in _greeted.keys():
		if pid not in guests:
			_greeted.erase(pid)
	if guests.is_empty():
		_settled = false
		if not line.is_empty() or not _cast.is_empty():
			_hush()
		return
	_keep_hours(guests)
	for npc: String in present(hall):
		_live(npc, delta)
	_greet(guests)
	_talk(delta)
	_stroll(delta)


## Quem deve estar no salão a esta hora. Com gente olhando, um por vez se despede
## e sai, ou entra; sem ninguém, a troca já aconteceu quando a pessoa chega.
func _keep_hours(guests: Array) -> void:
	var now := [is_late(), is_raining()]
	if now != _times:
		_times = now
		_bag = []
	if not _settled:
		_settled = true
		_due = false
		_bag = []
		for npc: String in crowd(hall):
			var w: Dictionary = who[npc]
			w.merge({"gone": _is_away(npc, guests), "leaving": false, "bye": false}, true)
			if w.gone:
				w.merge({"at": seat_of(npc), "path": [], "back": []}, true)
				_act(npc, "sentado", "", 0.0)
		return
	_due = crowd(hall).any(func(npc: String) -> bool: return _is_away(npc, guests) != who[npc].gone)
	if not _due or not _cast.is_empty() or present(hall).any(func(npc: String) -> bool: return not is_seated(npc)):
		return
	for npc: String in crowd(hall):
		var w: Dictionary = who[npc]
		var away := _is_away(npc, guests)
		if away == w.gone or _quests().mood_with(npc) != "":
			continue
		var def := DataRegistry.get_def("patrons", npc)
		if not away:
			w.merge({"gone": false, "at": Vector2(def.exit[-1][0], def.exit[-1][1]), "path": def.exit.slice(0, -1), "back": []}, true)
			w.path.reverse()
			w.path.append(def.seat)
			_bag = []
			_act(npc, "caminhando", "", 0.0)
		elif not w.bye:
			w.bye = true
			_begin([[npc, def.bye, "cumprimentando"]])
		else:
			w.merge({"leaving": true, "bye": false, "path": def.exit.duplicate(), "back": []}, true)
			_act(npc, "levantando", "", _length("levantando"))
		return


## Fora do salão a esta hora? Quem deu uma missão a alguém dali espera notícia.
func _is_away(npc: String, guests: Array) -> bool:
	if DataRegistry.get_def("patrons", npc).get("late", false) or not is_late():
		return false
	return not DataRegistry.list_defs("quests").any(func(q: Dictionary) -> bool:
		return q.get("giver", "") == npc and guests.any(func(pid: String) -> bool: return not _quests().current_step(pid, q.id).is_empty()))


## Um quadro da vida de um freguês.
func _live(npc: String, delta: float) -> void:
	var w: Dictionary = who[npc]
	var mood: String = _quests().mood_with(npc)
	if mood != "" and w.anim not in ["levantando", Patrons.SIT]:  # um jogador está falando com ele
		if npc in _cast:
			_hush()
		_act(npc, mood if is_seated(npc) else "parado", "", 0.4)
		return
	w.left -= delta
	if not w.path.is_empty() and w.anim != "levantando":
		var goal := Vector2(w.path[0][0], w.path[0][1])
		if absf(goal.x - w.at.x) > 0.5:
			w.flip = goal.x < w.at.x
		w.at = w.at.move_toward(goal, WALK * delta)
		_act(npc, "caminhando", "", 0.0)
		if w.at.distance_to(goal) < 0.1:
			w.path.pop_front()
			if w.path.is_empty():
				_arrive(npc)
		return
	if w.left > 0.0 or npc in _cast:
		return
	if w.anim == "levantando":
		_act(npc, "caminhando", "", 0.0)
	elif not w.back.is_empty():  # hora de voltar para a cadeira
		w.path = w.back
		w.back = []
	else:
		_habit(npc)


func _arrive(npc: String) -> void:
	var w: Dictionary = who[npc]
	if w.leaving:
		w.merge({"gone": true, "leaving": false, "at": seat_of(npc)}, true)
		_bag = []
		_act(npc, "sentado", "", 0.0)
	elif w.back.is_empty():
		w.at = seat_of(npc)
		w.flip = DataRegistry.get_def("patrons", npc).flip
		_act(npc, Patrons.SIT, "", _length("levantando"))
	else:
		_act(npc, "parado", DataRegistry.get_def("patrons", npc).walk_thought, rng.randf_range(STAY[0], STAY[1]))


## Sorteia um costume, sem repetir o que acabou de fazer.
func _habit(npc: String) -> void:
	var habits: Array = DataRegistry.get_def("patrons", npc).habits.filter(func(h: Array) -> bool: return h[0] != who[npc].anim)
	var pick: Array = habits[rng.randi_range(0, habits.size() - 1)]
	_act(npc, pick[0], pick[1], maxf(_length(pick[0]) * 2.0, rng.randf_range(4.0, 8.0)))


func _act(npc: String, anim: String, thought: String, time: float) -> void:
	who[npc].anim = anim
	who[npc].thought = thought
	who[npc].left = time


static func _length(anim: String) -> float:
	return Patrons.ANIMS[anim][0] / float(Patrons.ANIMS[anim][1])


## De vez em quando alguém levanta, um por vez, e volta pelo mesmo caminho.
func _stroll(delta: float) -> void:
	_walk_wait -= delta
	if _walk_wait > 0.0 or _due or present(hall).any(func(npc: String) -> bool: return not is_seated(npc)):
		return
	var free: Array = present(hall).filter(func(npc: String) -> bool: return npc not in _cast and _quests().mood_with(npc) == "")
	_walk_wait = rng.randf_range(WALK_WAIT[0], WALK_WAIT[1])
	if not free.is_empty():
		stand_up(free[rng.randi_range(0, free.size() - 1)])


func stand_up(npc: String) -> void:
	var def := DataRegistry.get_def("patrons", npc)
	who[npc].path = def.walk.duplicate(true)
	who[npc].back = def.walk.slice(0, -1).duplicate(true)
	who[npc].back.reverse()
	who[npc].back.append(def.seat)
	_act(npc, "levantando", "", _length("levantando"))


# --- As conversas


## Quem chega perto ganha um oi de cada freguês, uma vez por visita.
func _greet(guests: Array) -> void:
	if _due or not _cast.is_empty():
		return
	for pid: String in guests:
		if _quests().is_talking(pid):
			continue
		for npc: String in present(hall):
			if npc in _greeted.get(pid, []) or not is_seated(npc) or _quests().mood_with(npc) != "" \
					or _scenery().inside[pid].at.distance_to(who[npc].at) > NEAR:
				continue
			_greeted.get_or_add(pid, []).append(npc)
			var def := DataRegistry.get_def("patrons", npc)
			var hellos: Array = def.late_hello if is_late() and def.has("late_hello") else def.hello
			_begin([[npc, hellos[rng.randi_range(0, hellos.size() - 1)], "cumprimentando"]])
			return


func _talk(delta: float) -> void:
	if _cast.is_empty():
		_chat_wait -= delta
		if _chat_wait <= 0.0 and not _due:
			_chat_wait = rng.randf_range(CHAT_WAIT[0], CHAT_WAIT[1])
			var chat := _next_chat()
			if not chat.is_empty():
				_begin(chat.lines)
		return
	_line_left -= delta
	if _line_left > 0.0:
		return
	if not line.is_empty():  # acabou a fala: um silêncio antes da próxima
		line = {}
		_line_left = rng.randf_range(PAUSE[0], PAUSE[1])
		return
	if _chat.is_empty():
		_hush()
		return
	var said: Array = _chat.pop_front()
	line = {"npc": said[0], "text": said[1]}
	_line_left = READ_S + LETTER_S * str(said[1]).length()
	_act(said[0], said[2] if said.size() > 2 else "conversando", "", _line_left)


func _begin(lines: Array) -> void:
	_chat = lines.duplicate()
	_cast = []
	for said: Array in lines:
		if said[0] not in _cast:
			_cast.append(said[0])
	_line_left = 0.0
	line = {}


func _hush() -> void:
	_chat = []
	_cast = []
	line = {}
	_line_left = 0.0


## As conversas que a turma presente pode ter agora. `region` guarda a conversa
## para uma vila, e `when`, para a madrugada ou a chuva.
func chats() -> Array:
	var map: VillageMap = ModuleRegistry.get_module("world").map
	return DataRegistry.list_defs("patron_chats").filter(func(c: Dictionary) -> bool:
		return room_of(c.lines[0][0]) == hall and _is_time(c.get("when", "")) \
			and c.lines.all(func(said: Array) -> bool: return not who[said[0]].gone) and (not c.has("region") or (map != null and map.region_id == c.region))) \
		.map(func(c: Dictionary) -> String: return c.id)


func _is_time(when: String) -> bool:
	return when == "" or (when == "madrugada" and is_late()) or (when == "chuva" and is_raining())


## Próxima conversa em que todo mundo está sentado e livre, ou {}.
func _next_chat() -> Dictionary:
	if _bag.is_empty():
		_bag = chats()
		for i in range(_bag.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var kept: String = _bag[i]
			_bag[i] = _bag[j]
			_bag[j] = kept
	for chat_id: String in _bag:
		var chat := DataRegistry.get_def("patron_chats", chat_id)
		if chat_id != _last and chat.lines.all(func(said: Array) -> bool: return is_seated(said[0]) and _quests().mood_with(said[0]) == ""):
			_bag.erase(chat_id)
			_last = chat_id
			return chat
	return {}


# --- Rede


func net_state() -> Dictionary:
	var open := _open_hall()
	if open == "":
		return {}
	var out := {}
	for npc: String in present(open):
		var w: Dictionary = who[npc]
		out[npc] = [snappedf(w.at.x, 0.5), snappedf(w.at.y, 0.5), w.anim, w.flip, w.thought]
	return {"who": out, "line": line}


func net_apply(state: Dictionary) -> void:
	line = state.get("line", {})
	var here: Dictionary = state.get("who", {})
	if not here.is_empty():  # quem não veio na lista já foi para casa
		for npc: String in crowd(room_of(here.keys()[0])):
			who[npc].gone = not here.has(npc)
	for npc: String in here:
		if who.has(npc):
			var w: Array = state.who[npc]
			who[npc].merge({"at": Vector2(w[0], w[1]), "anim": w[2], "flip": w[3], "thought": w[4]}, true)


func _scenery() -> GameModule:
	return ModuleRegistry.get_module("scenery")


func _sky() -> GameModule:
	return ModuleRegistry.get_module("sky")


func _quests() -> GameModule:
	return ModuleRegistry.get_module("quests")


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	for def in DataRegistry.list_defs("patrons"):
		var seated: Array = DataRegistry.get_def("rooms", room_of(def.id)).get("items", []).filter(func(i: Dictionary) -> bool: return i.kind == "fregues").map(func(i: Dictionary) -> String: return i.npc)
		if not DataRegistry.has_def("npcs", def.id) or def.id not in seated:
			errs.append("freguês %s sem conversa ou sem lugar no salão" % def.id)
		if not ResourceLoader.exists(Patrons.ART + def.id + ".png"):
			errs.append("freguês %s sem desenho" % def.id)
		if not def.get("late", false) and (def.get("exit", []).is_empty() or def.get("bye", "") == ""):
			errs.append("freguês %s não sabe ir embora de madrugada" % def.id)
		for habit: Array in def.habits:
			if not Patrons.ANIMS.has(habit[0]) or habit[1] not in Patrons.THOUGHTS + [""]:
				errs.append("costume inválido de %s: %s" % [def.id, habit])
		for node: Dictionary in DataRegistry.get_def("npcs", def.id).get("nodes", {}).values():
			if not Patrons.ANIMS.has(node.get("mood", "conversando")):
				errs.append("%s com humor desconhecido: %s" % [def.id, node.mood])
	for chat in DataRegistry.list_defs("patron_chats"):
		if chat.lines.any(func(said: Array) -> bool: return room_of(said[0]) != room_of(chat.lines[0][0])):
			errs.append("conversa %s junta gente de salões diferentes" % chat.id)
		if chat.get("when", "") not in ["", "madrugada", "chuva"]:
			errs.append("conversa %s em hora desconhecida" % chat.id)
		for said: Array in chat.lines:
			if not DataRegistry.has_def("patrons", said[0]) or (said.size() > 2 and not Patrons.ANIMS.has(said[2])):
				errs.append("conversa %s com fala inválida: %s" % [chat.id, said])
	return errs
