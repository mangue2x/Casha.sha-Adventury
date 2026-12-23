class_name Blessings
extends RefCounted
## Módulo 06 — Perks temporárias da expedição: sorteio, votação, consulta e
## remoção (docs/design/PERKS.md). Reúne as bênçãos de blessings.json, com uma
## raridade por versão, e as perks de perks.json. A frequência fica em
## balance.json (bencaos.every e bencaos.unit). As escolhas valem para todos e só
## até o fim da expedição. Só o host decide. Os efeitos ficam em PerkEffects.

const RARITIES := ["comum", "raro", "epico", "lendario"]
const PENDING := "pendente"  # raridade ainda sem classificação
const OPTIONS := 3
## O que muda atributos do grupo, somado em CharacterModule.stats().
const SUMS := ["hearts", "shield", "alcoholism", "damage", "crit_pct", "speed_pct", "attributes", "xp_pct", "kill_heal", "burn"]

var picks: Array = []        # [id, raridade] na ordem escolhida
## Oferta aberta: {options: [[id, raridade] x3], votes: {player_id: opção}, left,
## looks: semente do visual de cada opção}. Vazia se não houver.
var offer: Dictionary = {}

var _combat: GameModule
var _done := 0
var _due := 0
var _swaps := 0  # trocas de oferta já pagas nesta expedição
## O visual dos frascos nunca gasta os sorteios do jogo.
var _look_rng := RandomNumberGenerator.new()


func _init(combat: GameModule) -> void:
	_combat = combat
	_look_rng.randomize()


## Fim da expedição: nada do que foi escolhido continua.
func reset() -> void:
	picks.clear()
	offer = {}
	_done = 0
	_due = 0
	_swaps = 0
	_apply()


static func is_perk(pick: Array) -> bool:
	return DataRegistry.has_def("perks", pick[0])


## O que a tela mostra de uma escolha: {name, rarity, text, gain, loss, mods}.
static func info(pick: Array) -> Dictionary:
	if is_perk(pick):
		return DataRegistry.get_def("perks", pick[0])
	var def := DataRegistry.get_def("blessings", pick[0])
	var t: Dictionary = def.tiers[pick[1]]
	return {"name": def.name, "rarity": pick[1], "text": "", "gain": t.text, "loss": "", "mods": t.mods}


## {text, mods} dos dois tipos, para quem só quer uma linha.
static func tier(pick: Array) -> Dictionary:
	var i := info(pick)
	return {"text": i.gain if i.loss == "" else "%s %s" % [i.gain, i.loss], "mods": i.mods}


## Antes e depois dos limites do jogador `p`, se a escolha mexer neles.
static func preview(pick: Array, p: Dictionary) -> String:
	var extra: Dictionary = info(pick).mods
	var out: PackedStringArray = []
	if (extra.has("hearts") or extra.has("hearts_mult")) and p.has("max_hp"):
		var life: int = int(p.max_hp)
		if extra.has("hearts"):
			life = maxi(2, life + 2 * int(extra.hearts))
		if extra.has("hearts_mult"):
			life = maxi(2, 2 * ceili(life * float(extra.hearts_mult) / 2.0))
		out.append("Vida: %s para %s" % [CharacterRules.hearts_text(p.max_hp), CharacterRules.hearts_text(life)])
	if extra.has("shield") and p.has("max_shield"):
		out.append("Escudo: %s para %s" % [CharacterRules.hearts_text(p.max_shield),
			CharacterRules.hearts_text(maxi(0, int(p.max_shield) + 2 * int(extra.shield)))])
	return ". ".join(out)


func has(id: String) -> bool:
	return picks.any(func(pick: Array) -> bool: return pick[0] == id)


## Soma das escolhas. `life` guarda, na ordem, o que mexe na vida máxima:
## dobrar ou cortar vale para a vida daquele momento.
func mods() -> Dictionary:
	var out := {"life": []}
	for pick: Array in picks:
		var extra: Dictionary = info(pick).mods
		for key: String in extra:
			if key in ["hearts", "hearts_mult"]:
				out.life.append([key, float(extra[key])])
			if key in SUMS:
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


## Uma sala de luta ("sala") ou um andar ("andar") terminou. Só conta a unidade
## escolhida em balance.json.
func cleared(unit: String) -> void:
	if unit != str(_rules().unit):
		return
	_done += 1
	if _done % int(_rules().every) == 0:
		_due += 1


## Algumas salas guardam um selo lacrado: uma oferta a mais, fora da conta dos
## andares. Quais são fica em balance.json (bencaos.seal_rooms).
func found_seal(kind: String) -> void:
	if kind in _rules().seal_rooms:
		_due += 1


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


## Preço para trocar a oferta aberta. Sobe a cada troca da expedição.
func swap_price() -> int:
	var prices: Array = _rules().swap_coins
	return int(prices[mini(_swaps, prices.size() - 1)])


## Um jogador paga e o grupo recebe outra oferta, com a votação do zero. `price`
## é o que ele viu: dois toques não pagam duas trocas.
func swap(pid: String, price: Variant) -> Dictionary:
	if offer.is_empty():
		return Intent.fail("no_offer")
	if _world().actor(pid).is_empty():
		return Intent.fail("not_in_world")
	if typeof(price) not in [TYPE_INT, TYPE_FLOAT] or int(price) != swap_price():
		return Intent.fail("old_offer")
	if not _character().spend_coins(pid, int(price)):
		return Intent.fail("not_enough_coins")
	_swaps += 1
	_open(offer.options)
	return Intent.ok({"coins": int(price)})


## `old`: a oferta que saiu numa troca. Ela só volta se não houver mais nada.
func _open(old: Array = []) -> void:
	var options: Array = []
	for i in OPTIONS:
		var rarity := roll_rarity(_combat.rng.randf(), _combat.party_luck())
		var pool := _pool(options + old, [rarity])
		if pool.is_empty():
			pool = _pool(options + old, RARITIES)
		if pool.is_empty():
			pool = _pool(options, RARITIES)
		# Metade de uma sinergia chama a outra, sem mexer na raridade sorteada.
		if not options.any(_completes):
			var pairs := pool.filter(_completes)
			if not pairs.is_empty() and _combat.rng.randf() * 100.0 < float(_rules().partner_pct):
				pool = pairs
		if not pool.is_empty():
			options.append(pool[_combat.rng.randi_range(0, pool.size() - 1)])
	if not options.is_empty():
		offer = {"options": options, "votes": {}, "left": float(_rules().vote_s), "swap": swap_price(),
			"looks": options.map(func(_o: Array) -> int: return _look_rng.randi())}


## true se esta opção fecha uma sinergia com o que o grupo já tem.
func _completes(option: Array) -> bool:
	return not Synergies.completed_by(option[0], picks).is_empty()


## O que ainda pode aparecer, sem repetir o tipo na mesma oferta. As perks sem
## raridade definida entram em qualquer sorteio; as classificadas, só no delas.
func _pool(options: Array, rarities: Array) -> Array:
	var out: Array = []
	for d in DataRegistry.list_defs("blessings"):
		if options.any(func(o: Array) -> bool: return o[0] == d.id) or _excluded(d.id):
			continue
		for rarity: String in rarities:
			if d.tiers.has(rarity) and [d.id, rarity] not in picks:
				out.append([d.id, rarity])
	for d in DataRegistry.list_defs("perks"):
		if (d.rarity in rarities or d.rarity == PENDING) and not options.any(func(o: Array) -> bool: return o[0] == d.id) and allowed(d):
			out.append([d.id, d.rarity])
	return out


## true se a perk pode aparecer agora: funciona nesta versão, ainda não foi
## escolhida, não briga com outra e serve para alguém do grupo.
func allowed(d: Dictionary) -> bool:
	if d.has("waits") or has(d.id) or _excluded(d.id):
		return false
	var needs: Dictionary = d.needs
	var group: Array = _world().player_ids()
	if needs.has("coop") and group.size() < 2:
		return false
	if needs.has("ahead") and not _ahead(needs.ahead):
		return false
	return group.any(func(pid: String) -> bool: return _serves(needs, pid))


func _excluded(id: String) -> bool:
	for pick: Array in picks:
		if id in info(pick).get("excludes", []) or (DataRegistry.has_def("perks", id) and pick[0] in DataRegistry.get_def("perks", id).get("excludes", [])):
			return true
	return false


## true se este jogador tem o que a perk pede. Vale para o sorteio.
func _serves(needs: Dictionary, pid: String) -> bool:
	if not is_owner(needs, pid):
		return false
	var forge := ModuleRegistry.get_module("forge")
	if needs.has("weapon") and not _combat.loadout(pid).weapons.any(func(w: String) -> bool:
			return forge.stats(forge.find(pid, w)).kind == needs.weapon):
		return false
	if needs.has("companion") and ModuleRegistry.get_module("companions").active(pid) == "":
		return false
	# Com a vida presa em um coração, esta perk não teria efeito ou não teria preço.
	if needs.has("life") and _character().is_mixed(pid):
		return false
	if needs.has("revive") and _world().player_ids().size() < 2 and not _combat.perks.can_revive(pid):
		return false
	return true


## Perk racial: só funciona para quem tem o poder, a passiva ou a linhagem dela.
## O Personalizável vale pelo que equipou.
static func is_owner(needs: Dictionary, pid: String) -> bool:
	var character := ModuleRegistry.get_module("character")
	return (not needs.has("power") or character.power(pid) == needs.power) \
		and (not needs.has("passive") or character.passive(pid).get("id", "") == needs.passive) \
		and (not needs.has("lineage") or character.lineage(pid).get("id", "") == needs.lineage)


## true se ainda vem uma sala deste tipo. A última da expedição não conta,
## porque nada continua depois dela.
func _ahead(kind: String) -> bool:
	var dungeon := _world().map as DungeonMap
	if dungeon == null:
		return false
	var floors := DungeonMap.FLOORS.size() if dungeon.expedition != "" else 1
	var here := dungeon.floor_number if dungeon.expedition != "" else 1
	if dungeon.rooms.any(func(r: Dictionary) -> bool: return r.kind == kind and not r.cleared and not (r.last and here == floors)):
		return true
	for number in range(here + 1, floors + 1):
		var plan: Dictionary = DungeonMap.FLOORS[number - 1]
		if kind in plan.rooms or (plan.last == kind and number < floors):
			return true
	return false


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
	_apply()
	for pid: String in _world().player_ids():
		_combat.perks.granted(pid, pick[0])
		_combat.notice(_world().actor(pid).position, info(pick).name if is_perk(pick) else info(pick).gain)


## Tira uma escolha antes do fim da expedição.
func remove(id: String) -> void:
	picks.assign(picks.filter(func(pick: Array) -> bool: return pick[0] != id))
	_apply()


## Leva a soma atual para as fichas e refaz os limites de cada jogador.
func _apply() -> void:
	_character().set_blessing(mods())
	for pid: String in _world().player_ids():
		_world().refresh_stats(pid)
		_combat.grow(pid)


func _rules() -> Dictionary:
	return DataRegistry.get_def("balance", "bencaos")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")
