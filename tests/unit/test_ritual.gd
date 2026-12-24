extends TestCase
## Ritual da Casha: tabela de probabilidades, resultado gravado antes da
## cerimônia e volta à campanha no meio dela.

const DRAWS := 100000
## Qui-quadrado com 0,1% de chance de reprovar um sorteio justo.
const CHI_RARITY := 16.27  # 3 graus de liberdade
const CHI_FAMILY := 43.82  # 19 graus de liberdade
## JSON de 300 rituais feitos na v0.256.0, antes de a tabela mudar.
const OLD_RITUALS := "c976d4a9078a6d398585b2e1d9fe8bc384aa9d9b1cc0d017f8ae723e728eeb98"


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")


func _save() -> GameModule:
	return ModuleRegistry.get_module("save")


func _remove(cid: String) -> void:
	for dir in [Schema.campaign_dir(cid) + "/players", Schema.campaign_dir(cid)]:
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir + "/" + f)
		DirAccess.remove_absolute(dir)


func test_table_adds_up() -> void:
	var by_rarity := {}
	for f in DataRegistry.list_defs("families"):
		by_rarity[f.rarity] = int(by_rarity.get(f.rarity, 0)) + int(f.chance_bp)
		check(str(f.text).length() > 10, "%s sem descrição" % f.id)
	check_eq(by_rarity, {"lendaria": 700, "epica": 1800, "rara": 3000, "comum": 4500})
	for r in DataRegistry.list_defs("family_rarities"):
		check_eq(int(r.chance_bp), by_rarity[r.id], r.id)


## 100.000 rituais: a frequência de cada raridade e de cada família bate com a
## tabela, e o sorteio é o mesmo que perform() faz.
func test_hundred_thousand_draws_follow_the_table() -> void:
	var rarities := {}
	var families := {}
	for i in DRAWS:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%d|%s" % [i, "Teste"])
		var family: Dictionary = Ritual._draw_family(rng, Ritual.TABLE)
		families[family.id] = int(families.get(family.id, 0)) + 1
		rarities[family.rarity] = int(rarities.get(family.rarity, 0)) + 1
		if i % 500 == 0:
			check_eq(Ritual.perform("Teste", i).identity.family, family.id, "perform() sorteou outra família")
	var chi := _chi(rarities, "family_rarities")
	check(chi < CHI_RARITY, "raridades fora da tabela: %.1f %s" % [chi, rarities])
	chi = _chi(families, "families")
	check(chi < CHI_FAMILY, "famílias fora da tabela: %.1f %s" % [chi, families])
	check_eq(families.size(), 20)


func _chi(seen: Dictionary, category: String) -> float:
	var out := 0.0
	for d in DataRegistry.list_defs(category):
		var expected := DRAWS * int(d.chance_bp) / 10000.0
		out += pow(int(seen.get(d.id, 0)) - expected, 2.0) / expected
	return out


func test_old_table_still_gives_the_old_identity() -> void:
	var all := []
	for i in 300:
		var r := Ritual.perform("Teste", i, "", {}, Ritual.FIRST_TABLE)
		check_eq(r.identity.ritual_table, "v1")
		r.identity.erase("ritual_table")
		all.append(r)
	check_eq(JSON.stringify(all, "", true).sha256_text(), OLD_RITUALS, "a tabela antiga mudou")


## Só a família e o que vem da raridade dependem da tabela.
func test_new_table_changes_only_the_family() -> void:
	for i in 200:
		var before: Dictionary = Ritual.perform("Zefinha", i, "", {}, Ritual.FIRST_TABLE)
		var after: Dictionary = Ritual.perform("Zefinha", i)
		check_eq(after.attributes, before.attributes)
		for key: String in ["region", "talent", "quirk", "affinity", "class", "lineage", "appearance"]:
			check_eq(after.identity[key], before.identity[key], key)


func test_old_character_is_not_touched() -> void:
	var r: Dictionary = _save().new_campaign()
	var cid: String = r.campaign.campaign_id
	var pid := GameSession.local_player_id
	var old := Ritual.perform("Zefinha", 42, "", {}, Ritual.FIRST_TABLE)
	old.identity.erase("ritual_table")
	r.player.identity = old.identity.duplicate(true)
	r.player.progression.attributes = old.attributes.duplicate()
	check_eq(_save().checkpoint(), OK)
	_save().close_campaign()
	check(_save().open_campaign(cid).ok, "não abriu")
	check_eq(JSON.stringify(_character().sheet(pid).identity, "", true), JSON.stringify(JSON.parse_string(JSON.stringify(old.identity)), "", true))
	check(not _character().ritual_pending(pid), "personagem antigo voltou para a cerimônia")
	_save().close_campaign()
	_remove(cid)


## O jogo fecha no meio da cerimônia: o resultado já está no disco, a campanha
## reabre nele, e o ritual não acontece de novo.
func test_closing_during_the_ceremony_keeps_the_result() -> void:
	var pid := GameSession.local_player_id
	var r: Dictionary = _save().new_campaign()
	var cid: String = r.campaign.campaign_id
	check(GameSession.submit_intent("character.perform_ritual", {"name": "Zefinha", "ceremony": true}).ok, "ritual")
	var identity: Dictionary = JSON.parse_string(JSON.stringify(_character().sheet(pid).identity))
	_save().campaign = {}  # fecha sem gravar mais nada
	_save().close_campaign()
	check(_save().open_campaign(cid).ok, "não reabriu")
	check_eq(_character().sheet(pid).identity, identity)
	check(_character().ritual_pending(pid), "perdeu o ponto em que parou")
	check_eq(GameSession.submit_intent("character.perform_ritual", {"name": "Outra"}).get("error"), "ritual_already_done")
	check(GameSession.submit_intent("character.finish_ritual").ok, "não terminou")
	check(not _character().ritual_pending(pid), "continuou pendente")
	_save().close_campaign()
	_remove(cid)
