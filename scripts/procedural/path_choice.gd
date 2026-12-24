class_name PathChoice
extends RefCounted
## Módulo 04 — qual caminho o grupo segue na escada. Cada caminho de
## data/floor_paths.json troca algumas salas do andar seguinte.
##
## Sozinho, escolher já desce. Em grupo, a primeira escolha abre a votação para
## todos: vale a mais votada, e no empate a do anfitrião.

const VOTE_TIME := 20.0

## Votação em curso ou a última. O host manda, o cliente recebe pela rede:
## {id, state (aberta, partiu ou desfeita), by, votes: {jogador: caminho}}.
var ballot: Dictionary = {}

var _world: GameModule
var _last_id := 0
var _left := 0.0


func _init(world: GameModule) -> void:
	_world = world


## Salas de um andar depois da escolha. Um caminho vazio não muda nada.
static func apply(kinds: Array, path: String) -> Array:
	var out := kinds.duplicate()
	if path != "":
		var def := DataRegistry.get_def("floor_paths", path)
		for kind: String in def.drop:
			out.erase(kind)
		out.append_array(def.add)
	# As salas especiais escolhem lugar antes das lutas comuns.
	return out.filter(func(k: String) -> bool: return k != "combate") + out.filter(func(k: String) -> bool: return k == "combate")


## Níveis a mais das criaturas neste caminho.
static func levels(path: String) -> int:
	return 0 if path == "" else int(DataRegistry.get_def("floor_paths", path).levels)


static func is_valid(path: Variant) -> bool:
	return path is String and (path == "" or DataRegistry.has_def("floor_paths", path))


func voting() -> bool:
	return ballot.get("state", "") == "aberta"


## Voto de um jogador. O primeiro, dado na escada, abre a votação.
func vote(pid: String, path: String) -> void:
	if not voting():
		_last_id += 1
		_left = VOTE_TIME
		ballot = {"id": _last_id, "state": "aberta", "by": pid, "votes": {}}
	ballot.votes[pid] = path
	_settle()


## O tempo só decide entre quem já votou. Quem cai no meio desfaz a votação,
## porque ninguém desce carregado.
func tick(dt: float) -> void:
	if not voting():
		return
	_left -= dt
	_settle()


func _settle() -> void:
	var here: Array = _world.player_ids()
	for pid: String in ballot.votes.keys():
		if pid not in here:
			ballot.votes.erase(pid)
	var dungeon := _world.map as DungeonMap
	if ballot.votes.is_empty() or dungeon == null or here.any(func(pid: String) -> bool: return _world.actor(pid).frozen):
		ballot["state"] = "desfeita"
	elif ballot.votes.size() >= here.size() or _left <= 0.0:
		ballot["state"] = "partiu"
		_world.descend(winner())


func winner() -> String:
	var count := {}
	for path: String in ballot.votes.values():
		count[path] = int(count.get(path, 0)) + 1
	var most: int = count.values().max()
	var tied: Array = count.keys().filter(func(p: String) -> bool: return count[p] == most)
	var host: Variant = ballot.votes.get(GameSession.local_player_id)
	return host if host in tied else tied[0]


static func problems() -> PackedStringArray:
	var errs := PackedStringArray()
	for def in DataRegistry.list_defs("floor_paths"):
		for kind: String in def.add + def.drop:
			if kind not in ["combate", "elite", "tesouro", "descanso"]:
				errs.append("caminho %s mexe em sala desconhecida: %s" % [def.id, kind])
	return errs
