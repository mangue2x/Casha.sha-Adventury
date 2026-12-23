extends GameModule
## Módulo 05 — os frequentadores dos salões do Bora Bora (data/patrons.json). O
## grupo anda junto pelo mapa, então só um salão por vez tem gente. O host
## decide o que cada um faz, quem levanta para passear e quem puxa conversa
## (data/patron_chats.json); todos os jogadores no salão veem a mesma cena.
## Sem ninguém no salão, nada anda.

const ROOM := "salao_bora"  # o das vilas natais; `room` em patrons.json diz os outros
const WALK := 24.0           # pixels por segundo
const NEAR := 34.0           # daqui o freguês cumprimenta quem chega
const CHAT_WAIT := [5.0, 13.0]
const WALK_WAIT := [14.0, 30.0]
const PAUSE := [0.6, 1.4]    # silêncio entre duas falas
const STAY := [4.0, 7.0]     # na ponta do passeio
const READ_S := 1.7
const LETTER_S := 0.055

var who: Dictionary = {}     # freguês -> {at, anim, flip, thought, left, path, back}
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
var _greeted: Dictionary = {} # player_id -> [fregueses que já deram oi nesta visita]


func _init() -> void:
	id = "patrons"
	agent = 5
	title = "Frequentadores do Bora Bora"
	version = "0.1.0"
	status = Status.WIP
	dependencies = ["core", "world", "scenery", "quests", "bora"]


func setup() -> void:
	rng.randomize()
	clear()


func clear() -> void:
	hall = ROOM
	_bag = []
	who.clear()
	for def in DataRegistry.list_defs("patrons"):
		who[def.id] = {"at": seat_of(def.id), "anim": "sentado", "flip": def.flip, "thought": "", "left": 0.0, "path": [], "back": []}
	_hush()
	_chat_wait = 4.0
	_walk_wait = 12.0
	_greeted.clear()


static func room_of(npc: String) -> String:
	return DataRegistry.get_def("patrons", npc).get("room", ROOM)


## Quem frequenta este salão.
func crowd(room: String) -> Array:
	return who.keys().filter(func(npc: String) -> bool: return room_of(npc) == room)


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
	return who[npc].at if who.has(npc) else Vector2.INF


func is_seated(npc: String) -> bool:
	return who[npc].path.is_empty() and who[npc].back.is_empty() and who[npc].anim not in ["levantando", Patrons.SIT]


# --- A cena


func tick(delta: float) -> void:
	if not GameSession.is_authority():
		return
	var open := _open_hall()
	if open != "" and open != hall:  # outra região, outra turma
		hall = open
		_bag = []
		_hush()
	var guests: Array = _scenery().guests("", hall)
	for pid: String in _greeted.keys():
		if pid not in guests:
			_greeted.erase(pid)
	if guests.is_empty():
		if not line.is_empty() or not _cast.is_empty():
			_hush()
		return
	for npc: String in crowd(hall):
		_live(npc, delta)
	_greet(guests)
	_talk(delta)
	_stroll(delta)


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
	if w.back.is_empty():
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
	if _walk_wait > 0.0 or crowd(hall).any(func(npc: String) -> bool: return not is_seated(npc)):
		return
	var free: Array = crowd(hall).filter(func(npc: String) -> bool: return npc not in _cast and _quests().mood_with(npc) == "")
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
	if not _cast.is_empty():
		return
	for pid: String in guests:
		if _quests().is_talking(pid):
			continue
		for npc: String in crowd(hall):
			if npc in _greeted.get(pid, []) or not is_seated(npc) or _quests().mood_with(npc) != "" \
					or _scenery().inside[pid].at.distance_to(who[npc].at) > NEAR:
				continue
			_greeted.get_or_add(pid, []).append(npc)
			var hellos: Array = DataRegistry.get_def("patrons", npc).hello
			_begin([[npc, hellos[rng.randi_range(0, hellos.size() - 1)], "cumprimentando"]])
			return


func _talk(delta: float) -> void:
	if _cast.is_empty():
		_chat_wait -= delta
		if _chat_wait <= 0.0:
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


## As conversas da turma deste salão. `region` guarda a conversa para uma vila.
func chats() -> Array:
	var map: VillageMap = ModuleRegistry.get_module("world").map
	return DataRegistry.list_defs("patron_chats").filter(func(c: Dictionary) -> bool:
		return room_of(c.lines[0][0]) == hall and (not c.has("region") or (map != null and map.region_id == c.region))) \
		.map(func(c: Dictionary) -> String: return c.id)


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
	for npc: String in crowd(open):
		var w: Dictionary = who[npc]
		out[npc] = [snappedf(w.at.x, 0.5), snappedf(w.at.y, 0.5), w.anim, w.flip, w.thought]
	return {"who": out, "line": line}


func net_apply(state: Dictionary) -> void:
	line = state.get("line", {})
	for npc: String in state.get("who", {}):
		if who.has(npc):
			var w: Array = state.who[npc]
			who[npc].merge({"at": Vector2(w[0], w[1]), "anim": w[2], "flip": w[3], "thought": w[4]}, true)


func _scenery() -> GameModule:
	return ModuleRegistry.get_module("scenery")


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
		for habit: Array in def.habits:
			if not Patrons.ANIMS.has(habit[0]) or habit[1] not in Patrons.THOUGHTS + [""]:
				errs.append("costume inválido de %s: %s" % [def.id, habit])
		for node: Dictionary in DataRegistry.get_def("npcs", def.id).get("nodes", {}).values():
			if not Patrons.ANIMS.has(node.get("mood", "conversando")):
				errs.append("%s com humor desconhecido: %s" % [def.id, node.mood])
	for chat in DataRegistry.list_defs("patron_chats"):
		if chat.lines.any(func(said: Array) -> bool: return room_of(said[0]) != room_of(chat.lines[0][0])):
			errs.append("conversa %s junta gente de salões diferentes" % chat.id)
		for said: Array in chat.lines:
			if not DataRegistry.has_def("patrons", said[0]) or (said.size() > 2 and not Patrons.ANIMS.has(said[2])):
				errs.append("conversa %s com fala inválida: %s" % [chat.id, said])
	return errs
