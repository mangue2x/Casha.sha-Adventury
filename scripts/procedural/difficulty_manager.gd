class_name DifficultyManager
extends RefCounted
## Módulo 04 — dificuldade da masmorra em curso, a combinação em grupo antes de
## entrar e os recordes de cada personagem.
##
## Sozinho, confirmar já abre a masmorra. Em grupo, o anfitrião propõe, todos
## veem e confirmam, e só então o andar é gerado.

const ANSWER_TIME := 30.0
const RANKS := ["D", "C", "B", "A", "S"]

## Dificuldade em curso; sem id fora de uma expedição escolhida na entrada.
var current := DungeonDifficulty.new()
## Proposta mais recente. O host manda, o cliente recebe pela rede:
## {id, state (convite, partiu ou recusada), expedition, difficulty, by, votes}.
var proposal: Dictionary = {}

var _world: GameModule
var _last_id := 0
var _left := 0.0


func _init(world: GameModule) -> void:
	_world = world


func choose(mode: String) -> void:
	if current.id != mode:
		current = DungeonDifficulty.of(mode)


# --- Combinação em grupo (só o host)


## Registra a escolha de quem está na entrada. Retorna true se já pode partir.
func propose(pid: String, expedition: String, mode: String) -> bool:
	_last_id += 1
	_left = ANSWER_TIME
	proposal = {"id": _last_id, "state": "convite", "expedition": expedition, "difficulty": mode, "by": pid, "votes": {pid: true}}
	return _all_ready()


func waiting() -> bool:
	return proposal.get("state", "") == "convite"


## Resposta de um jogador. Retorna o erro, ou "".
func answer(pid: String, id: Variant, yes: Variant) -> String:
	if not waiting() or id is not int or id != proposal.id:
		return "no_proposal"
	if yes is not bool:
		return "bad_answer"
	if yes:
		proposal.votes[pid] = true
	else:
		refuse(pid)
	return ""


## `pid` é quem preferiu esperar; vazio se o tempo acabou ou algo mudou.
func refuse(pid := "") -> void:
	proposal["state"] = "recusada"
	proposal["by"] = pid


## Encerra uma proposta que perdeu o sentido e abre a masmorra quando todos
## confirmaram.
func tick(delta: float) -> void:
	if not waiting():
		return
	_left -= delta
	if _left <= 0.0 or _world.map.area != "arredores" or _world.actor(proposal.by).is_empty():
		refuse()
	elif _all_ready():
		if _world.player_ids().any(func(pid: String) -> bool: return _world.actor(pid).frozen):
			refuse()
		else:
			_world.open_expedition(proposal.expedition, proposal.difficulty)


func _all_ready() -> bool:
	return _world.player_ids().all(func(pid: String) -> bool: return proposal.votes.has(pid))


# --- Recordes: journal.records, {expedição: {dificuldade: {times, rank, time}}}


func record(pid: String, expedition: String, mode: String) -> Dictionary:
	var saved: Variant = _journal(pid).get("records", {})
	for key: String in [expedition, mode]:
		saved = saved.get(key, {}) if saved is Dictionary else {}
	return saved if saved is Dictionary else {}


## Guarda uma conclusão. Retorna true quando o rank ou o tempo melhorou.
func save_record(pid: String, expedition: String, mode: String, rank: String, time: float) -> bool:
	if not DungeonDifficulty.exists(mode):
		return false
	var old := record(pid, expedition, mode)
	var before := RANKS.find(str(old.get("rank", "")))
	var now := RANKS.find(rank)
	var better := now > before or (now == before and time < float(old.get("time", INF)))
	var records: Variant = _journal(pid).get("records")
	if records is not Dictionary:
		records = {}
		_journal(pid)["records"] = records
	if records.get(expedition) is not Dictionary:
		records[expedition] = {}
	records[expedition][mode] = {"times": int(old.get("times", 0)) + 1, "rank": rank if better else old.rank,
		"time": snappedf(time, 0.1) if better else old.time}
	return better


func _journal(pid: String) -> Dictionary:
	return ModuleRegistry.get_module("character").sheet(pid).get("journal", {})
