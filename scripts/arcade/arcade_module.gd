extends GameModule
## Módulo 08 — arcade: minijogos de habilidade, de graça e com prêmio fixo.
## Ninguém aposta, deposita ou perde moeda. Jogos em data/arcade_games.json,
## conquistas em data/arcade_prizes.json e moedas em balance.json > arcade.
## A ficha guarda em sheet.arcade {records, medals, title, hidden}.
##
## O jogo roda no aparelho de quem joga. O host marca o começo, confere o tempo
## e o teto de pontos e só então entrega medalha e prêmio.

const PLACE_KIND := "arcade"
const MEDALS := ["Sem medalha", "Bronze", "Prata", "Ouro"]

var runs: Dictionary = {}  # player_id -> {game, at}


func _init() -> void:
	id = "arcade"
	agent = 8
	title = "Arcade"
	version = "0.1.0"
	status = Status.WIP
	dependencies = ["core", "character", "world"]


func setup() -> void:
	GameSession.register_handler("arcade.start", _on_start)
	GameSession.register_handler("arcade.finish", _on_finish)
	GameSession.register_handler("arcade.title", _on_title)
	GameSession.register_handler("arcade.decor", _on_decor)


static func medal_for(game: String, score: int) -> int:
	var medal := 0
	for goal in DataRegistry.get_def("arcade_games", game).get("medals", []):
		medal += 1 if score >= int(goal) else 0
	return medal


func book(player_id: String) -> Dictionary:
	return _character().sheet(player_id).get("arcade", {})


func record(player_id: String, game: String) -> int:
	return int(book(player_id).get("records", {}).get(game, 0))


func medal(player_id: String, game: String) -> int:
	return int(book(player_id).get("medals", {}).get(game, 0))


## Quanto o jogador já juntou para uma conquista: [feito, pedido].
func progress(player_id: String, prize: String) -> Array:
	var need: Dictionary = DataRegistry.get_def("arcade_prizes", prize).get("need", {})
	var medals: Array = book(player_id).get("medals", {}).values()
	if need.has("played"):
		return [book(player_id).get("records", {}).size(), int(need.played)]
	if need.has("medals"):
		return [medals.reduce(func(sum: int, m: Variant) -> int: return sum + int(m), 0), int(need.medals)]
	if need.has("golds"):
		return [medals.filter(func(m: Variant) -> bool: return int(m) == 3).size(), int(need.golds)]
	if need.has("gold"):
		return [1 if medal(player_id, need.gold) == 3 else 0, 1]
	if need.has("quest"):
		return [1 if ModuleRegistry.get_module("quests").is_done(player_id, need.quest) else 0, 1]
	if need.has("secrets"):
		return [_character().sheet(player_id).get("secrets", []).size(), int(need.secrets)]
	return [0, 1]


func has_prize(player_id: String, prize: String) -> bool:
	if not DataRegistry.has_def("arcade_prizes", prize):
		return false
	var p := progress(player_id, prize)
	return p[0] >= p[1]


func prizes(player_id: String) -> Array:
	return Array(DataRegistry.list_ids("arcade_prizes")).filter(func(p: String) -> bool: return has_prize(player_id, p))


## Título que aparece junto do nome, ou "".
func title_of(player_id: String) -> String:
	var chosen := str(book(player_id).get("title", ""))
	return str(DataRegistry.get_def("arcade_prizes", chosen).name) if chosen != "" and has_prize(player_id, chosen) else ""


## Título ganho numa missão: entra em uso se o personagem ainda não usa nenhum.
func wear_first(player_id: String, prize: String) -> void:
	if title_of(player_id) == "" and has_prize(player_id, prize):
		_book_to_write(player_id)["title"] = prize


## Decorações conquistadas que estão à mostra no salão.
func decor(player_id: String) -> Array:
	return DataRegistry.list_defs("arcade_prizes").filter(func(p: Dictionary) -> bool:
		return p.kind == "decoracao" and has_prize(player_id, p.id) and p.id not in book(player_id).get("hidden", []))


func at_arcade(player_id: String) -> bool:
	return DataRegistry.get_def("places", _world().near_place(player_id)).get("kind", "") == PLACE_KIND


func _book_to_write(player_id: String) -> Dictionary:
	return _character().sheet(player_id).get_or_add("arcade", {"records": {}, "medals": {}, "title": "", "hidden": []})


func _on_start(intent: Dictionary) -> Dictionary:
	var game := str(intent.payload.get("game", ""))
	if not DataRegistry.has_def("arcade_games", game):
		return Intent.fail("bad_game")
	if not at_arcade(intent.player_id):
		return Intent.fail("too_far")
	runs[intent.player_id] = {"game": game, "at": Time.get_ticks_msec()}
	return Intent.ok({"game": game, "seed": randi()})


## Cada medalha paga uma vez só. Jogar de novo vale pelo recorde.
func _on_finish(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var run: Dictionary = runs.get(pid, {})
	var score: Variant = intent.payload.get("score")
	if run.is_empty() or not _character().has_character(pid):
		return Intent.fail("no_run")
	var def := DataRegistry.get_def("arcade_games", run.game)
	if (score is not int and score is not float) or not is_finite(score) or score < 0 or score > int(def.max):
		return Intent.fail("bad_score")
	var points := int(score)
	var reached := medal_for(run.game, points)
	if reached > 0 and Time.get_ticks_msec() - int(run.at) < float(def.min_s) * 1000.0:
		return Intent.fail("too_fast")
	runs.erase(pid)
	var known := prizes(pid)
	var mine := _book_to_write(pid)
	var best := record(pid, run.game)
	mine.records[run.game] = maxi(best, points)
	var coins := 0
	for m in range(medal(pid, run.game), reached):
		coins += int(DataRegistry.get_def("balance", "arcade").medal_coins[m])
	mine.medals[run.game] = maxi(medal(pid, run.game), reached)
	if coins > 0:
		_character().add_coins(pid, coins)
	return Intent.ok({"score": points, "medal": reached, "record": points > best, "coins": coins,
		"prizes": prizes(pid).filter(func(p: String) -> bool: return p not in known)})


func _on_title(intent: Dictionary) -> Dictionary:
	var prize: Variant = intent.payload.get("id")
	if prize is not String or not _character().has_character(intent.player_id):
		return Intent.fail("locked")
	if prize != "" and (DataRegistry.get_def("arcade_prizes", prize).get("kind", "") != "titulo" or not has_prize(intent.player_id, prize)):
		return Intent.fail("locked")
	_book_to_write(intent.player_id)["title"] = prize
	if prize != "":
		Trophies.drop_title(intent.player_id)  # vale o último escolhido
	return Intent.ok()


func _on_decor(intent: Dictionary) -> Dictionary:
	var prize: Variant = intent.payload.get("id")
	if prize is not String or DataRegistry.get_def("arcade_prizes", prize).get("kind", "") != "decoracao" or not has_prize(intent.player_id, prize):
		return Intent.fail("locked")
	var hidden: Array = _book_to_write(intent.player_id).get_or_add("hidden", [])
	if prize in hidden:
		hidden.erase(prize)
	else:
		hidden.append(prize)
	return Intent.ok()


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	for d in DataRegistry.list_defs("arcade_games"):
		if not ArcadeGame.GAMES.has(d.id):
			errs.append("minijogo sem código: %s" % d.id)
		if not (d.medals[0] < d.medals[1] and d.medals[1] < d.medals[2] and d.medals[2] <= d.max):
			errs.append("medalhas fora de ordem: %s" % d.id)
	for p in DataRegistry.list_defs("arcade_prizes"):
		if p.kind not in ["titulo", "decoracao", "acessorio"]:
			errs.append("conquista de tipo desconhecido: %s" % p.id)
		if p.need.has("gold") and not DataRegistry.has_def("arcade_games", p.need.gold):
			errs.append("conquista pede um jogo que não existe: %s" % p.id)
	return errs
