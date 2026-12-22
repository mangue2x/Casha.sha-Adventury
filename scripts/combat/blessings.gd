class_name Blessings
extends RefCounted
## Módulo 06 — Bênçãos da masmorra (docs/design/HABILIDADES.md §8 e C10).
## A cada duas salas de luta vencidas o grupo escolhe uma de três, e o fim do
## segundo andar de uma expedição sempre dá uma. As escolhas
## valem para todos e só até o fim da expedição. Só o host decide.

const RARITIES := ["comum", "raro", "epico", "lendario"]
const OPTIONS := 3

var picks: Array = []        # [id, raridade] na ordem escolhida
## Oferta aberta: {options: [[id, raridade] x3], votes: {player_id: opção}, left}. Vazia se não houver.
var offer: Dictionary = {}

var _combat: GameModule
var _rooms := 0
var _due := 0


func _init(combat: GameModule) -> void:
	_combat = combat


func reset() -> void:
	picks.clear()
	offer = {}
	_rooms = 0
	_due = 0
	_character().set_blessing({})


static func tier(pick: Array) -> Dictionary:
	return DataRegistry.get_def("blessings", pick[0]).tiers[pick[1]]


## Soma das bênçãos escolhidas.
func mods() -> Dictionary:
	var out := {}
	for pick: Array in picks:
		var extra: Dictionary = tier(pick).mods
		for key: String in extra:
			out[key] = float(out.get(key, 0.0)) + float(extra[key])
	return out


## Sorteio de raridade. Cada ponto de sorte tira 1% das comuns e dá às lendárias.
static func roll_rarity(roll: float, luck: float) -> String:
	var chances: Dictionary = DataRegistry.get_def("balance", "bencaos").chances
	roll = roll * 100.0 + luck
	for rarity: String in RARITIES:
		roll -= float(chances[rarity])
		if roll < 0.0:
			return rarity
	return "lendario"


func room_cleared() -> void:
	_rooms += 1
	if _rooms % int(_rules().rooms) == 0:
		_due += 1


## Fim de andar com bênção garantida: completa a conta se faltar sala.
func floor_cleared() -> void:
	while _rooms % int(_rules().rooms) != 0:
		room_cleared()


func tick(dt: float) -> void:
	if offer.is_empty():
		if _due > 0:
			_due -= 1
			_open()
		return
	var voters: Array = _world().player_ids()
	for pid: String in offer.votes.keys():
		if pid not in voters:
			offer.votes.erase(pid)
	if offer.votes.is_empty():
		return
	offer.left -= dt
	if offer.votes.size() >= voters.size() or offer.left <= 0.0:
		_grant(offer.options[_winner()])
		offer = {}


func _open() -> void:
	var options: Array = []
	for i in OPTIONS:
		var rarity := roll_rarity(_combat.rng.randf(), _combat.party_luck())
		var pool := _pool(options, [rarity])
		if pool.is_empty():
			pool = _pool(options, RARITIES)
		if not pool.is_empty():
			options.append(pool[_combat.rng.randi_range(0, pool.size() - 1)])
	if not options.is_empty():
		offer = {"options": options, "votes": {}, "left": float(_rules().vote_s)}


## Bênçãos ainda não escolhidas, sem repetir o tipo na mesma oferta.
func _pool(options: Array, rarities: Array) -> Array:
	var out: Array = []
	for d in DataRegistry.list_defs("blessings"):
		if options.any(func(o: Array) -> bool: return o[0] == d.id):
			continue
		for rarity: String in rarities:
			if d.tiers.has(rarity) and [d.id, rarity] not in picks:
				out.append([d.id, rarity])
	return out


## A mais votada. No empate vale o voto do anfitrião, se for de uma das empatadas.
func _winner() -> int:
	var count := {}
	for option: int in offer.votes.values():
		count[option] = int(count.get(option, 0)) + 1
	var most: int = count.values().max()
	var tied: Array = count.keys().filter(func(o: int) -> bool: return count[o] == most)
	var host: int = offer.votes.get(GameSession.local_player_id, -1)
	return host if host in tied else tied[0]


func vote(pid: String, option: Variant) -> Dictionary:
	if offer.is_empty():
		return Intent.fail("no_offer")
	if _world().actor(pid).is_empty():
		return Intent.fail("not_in_world")
	if typeof(option) not in [TYPE_INT, TYPE_FLOAT] or int(option) not in range(offer.options.size()):
		return Intent.fail("bad_option")
	offer.votes[pid] = int(option)
	return Intent.ok({"option": int(option)})


## Vida e escudo extras chegam cheios; o Alcoolismo extra chega vazio.
func _grant(pick: Array) -> void:
	picks.append(pick)
	_character().set_blessing(mods())
	for pid: String in _world().player_ids():
		_world().refresh_stats(pid)
		_combat.grow(pid)
		_combat.notice(_world().actor(pid).position, tier(pick).text)


func _rules() -> Dictionary:
	return DataRegistry.get_def("balance", "bencaos")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")
