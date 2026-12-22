extends TestCase
## Bora Bora: catálogo dos 95 selos e correspondência com as poções antigas.


func _alchemy() -> GameModule:
	return ModuleRegistry.get_module("alchemy")


func _json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func test_seals_match_the_catalog() -> void:
	var catalog: Array = _json("res://data/bora_bora/catalogo_bora.json")
	check_eq(catalog.size(), 95)
	check_eq(DataRegistry.list_ids("seals").size(), 95)
	for item: Dictionary in catalog:
		var seal := DataRegistry.get_def("seals", item.selo)
		check_eq([seal.number, seal.frame, seal.name, seal.file, seal.collection, seal.rarity, seal.price, seal.sellers],
			[item.id, item.frame, item.rotulo, item.arquivo, item.colecao, item.raridade, item.moedas, item.vendedores], item.selo)
		check_eq(int(item.frame), int(item.id) - 1, "quadro de " + str(item.selo))


## Todas as 300 receitas que o jogo aceitava têm um selo com o mesmo efeito.
func test_every_old_recipe_has_a_seal_with_the_same_effect() -> void:
	var recipes: Dictionary = _json("res://data/bora_bora/migracao_v1.json").recipes
	var total := 0
	for primary in DataRegistry.list_ids("ingredients"):
		for secondary: String in [""] + Array(DataRegistry.list_ids("ingredients")):
			if secondary == primary:
				continue
			var combo: String = _alchemy().combo_for(primary, secondary)
			for catalyst in DataRegistry.list_ids("catalysts"):
				total += 1
				var key := "+".join([primary, secondary, catalyst].filter(func(x: String) -> bool: return x != ""))
				var seal := DataRegistry.get_def("seals", recipes.get(key, ""))
				check(not seal.is_empty(), "sem selo: " + key)
				check_eq([seal.get("family"), seal.get("catalyst")], [combo if combo != "" else primary, catalyst], key)
				check(seal.get("sellers") != ["Cleitinho"], "efeito só na linha premium: " + key)
	check_eq([total, recipes.size()], [300, 300])


## A receita que representa o selo cai mesmo na família dele.
func test_seal_recipes_belong_to_their_family() -> void:
	for seal in DataRegistry.list_defs("seals"):
		var combo: String = _alchemy().combo_for(seal.primary, seal.secondary)
		check_eq(combo if combo != "" else seal.primary, seal.family, seal.id)


# --- Selos nos atalhos

var _seq := 0


func _sheet(pid: String) -> Dictionary:
	return ModuleRegistry.get_module("character").sheet(pid)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _enter() -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	ModuleRegistry.get_module("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "crianca"})
	ModuleRegistry.get_module("world").enter_village(pid, "ardor", 5)
	ModuleRegistry.get_module("world").travel_to("arredores")
	ModuleRegistry.get_module("combat").tick(0.05)
	ModuleRegistry.get_module("combat").enemies.clear()
	return pid


func test_starters_fill_the_album() -> void:
	var pid := _enter()
	_alchemy().potions(pid)
	check_eq(_alchemy().album(pid), _alchemy().STARTERS)
	ModuleRegistry.get_module("world").leave()


func test_equip_moves_charges_without_losing_any() -> void:
	var pid := _enter()
	_alchemy().potions(pid)
	check_eq(_send(pid, "alchemy.equip", {"slot": 0, "seal": "selo_19"}).get("error"), "not_enough_items")
	check_eq(_send(pid, "alchemy.equip", {"slot": 0, "seal": "selo_96"}).get("error"), "unknown_seal")
	_alchemy().add_item(pid, "selo_19", 5)
	check(_send(pid, "alchemy.equip", {"slot": 0, "seal": "selo_19"}).ok, "não trocou")
	var potion: Dictionary = _alchemy().potions(pid)[0]
	check_eq([potion.seal, int(potion.doses), _alchemy().count(pid, "selo_19"), _alchemy().count(pid, "selo_01")], ["selo_19", 3, 2, 3])
	check_eq(_send(pid, "alchemy.equip", {"slot": 0, "seal": "selo_19"}).get("error"), "already_full")
	# Uma mistura fora da ordem do rótulo não cabe na bolsa: as cargas ficam onde estão.
	check(_send(pid, "alchemy.brew", {"slot": 1, "primary": "folha_lunar", "secondary": "concha_azul", "catalyst": "ambar"}).ok, "não carregou")
	check_eq(_alchemy().potions(pid)[1].seal, "selo_26")
	check_eq(_send(pid, "alchemy.equip", {"slot": 1, "seal": "selo_19"}).get("error"), "mixed_charges")
	check_eq(int(_alchemy().potions(pid)[1].doses), 3)
	ModuleRegistry.get_module("world").leave()


func test_last_charge_refills_from_the_bag_and_family_shares_the_recharge() -> void:
	var pid := _enter()
	_alchemy().potions(pid)
	_alchemy().add_item(pid, "selo_01", 2)
	_alchemy().add_item(pid, "selo_19", 3)
	_send(pid, "alchemy.equip", {"slot": 3, "seal": "selo_19"})
	_alchemy().potions(pid)[0].doses = 1
	check(_send(pid, "alchemy.drink", {"slot": 0}).ok, "não ativou")
	check_eq([int(_alchemy().potions(pid)[0].doses), _alchemy().count(pid, "selo_01")], [2, 0])
	check_eq(_send(pid, "alchemy.drink", {"slot": 3}).get("error"), "cooldown", "mesma família sem recarga comum")
	check(_send(pid, "alchemy.drink", {"slot": 1}).ok, "outra família também travou")
	check("selo_01" in _alchemy().album(pid), "ativar tirou do álbum")
	ModuleRegistry.get_module("world").leave()


## Os épicos e lendários fazem o mesmo que o selo comum, incomum ou raro indicado.
func test_looks_do_not_change_power() -> void:
	var pid := _enter()
	var premium := 0
	for seal in DataRegistry.list_defs("seals"):
		if seal.look_of != "":
			check_eq(_alchemy().recipe_info(pid, seal), _alchemy().recipe_info(pid, Seals.def(seal.look_of)), seal.id)
			check(Seals.def(seal.look_of).sellers != ["Cleitinho"], seal.id + " copia um premium")
		premium += int(seal.sellers == ["Cleitinho"])
		check_eq(seal.sellers == ["Cleitinho"], seal.rarity in Seals.PREMIUM, seal.id)
		for side: int in [32, 64, 256]:
			check_eq(Seals.icon(seal.id, side).get_size(), Vector2(side, side), seal.id)
	check_eq(premium, 22)
	ModuleRegistry.get_module("world").leave()


# --- Fichas antigas


func _old_player(cid: String, pid: String) -> Dictionary:
	var s := Schema.new_player_save(cid, pid)
	s.inventory.items = [{"instance_id": Ids.new_id(Ids.PREFIX_ITEM), "def_id": "raiz_carmim", "qty": 7}]
	s.inventory.shortcuts = [
		{"name": "Brasa na Goela", "flask": "redondo", "color": 0, "primary": "raiz_carmim", "secondary": "", "catalyst": "brasa", "doses": 2},
		{"name": "Tapa na Cara", "flask": "alto", "color": 3, "primary": "cristal_violeta", "secondary": "raiz_carmim", "catalyst": "sereno", "doses": 0},
		{"name": "Chá", "flask": "alto", "color": 3, "primary": "folha_lunar", "secondary": "concha_azul", "catalyst": "ambar", "doses": 3},
	]
	s.active_effects = [{"id": "magma", "slot": 1, "name": "Tapa na Cara", "element": "fogo", "mods": {"damage_pct": 20.0},
		"visual": "", "shield": 1.5, "left": 4.25}]
	return s


func _drop_seals(player: Dictionary) -> Dictionary:
	var copy: Dictionary = JSON.parse_string(JSON.stringify(player))
	copy.inventory.erase("album")
	copy.inventory.erase("seals_version")
	for potion: Dictionary in copy.inventory.shortcuts:
		potion.erase("seal")
	return copy


func test_old_save_becomes_seals_once() -> void:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	var made := CampaignStore.create(pid, 5)
	var cid: String = made.campaign.campaign_id
	var old := _old_player(cid, pid)
	var path := Schema.player_path(cid, pid)
	check_eq(CampaignStore.save(made.campaign, [old]), OK)
	var before := FileAccess.get_file_as_string(path)
	CampaignStore.list(pid)
	check(not FileAccess.file_exists(path + CampaignStore.SEALS_COPY), "a lista de campanhas criou cópia")
	var first := CampaignStore.open(cid, pid)
	check(first.ok, first.error)
	check_eq(first.player.inventory.shortcuts.map(func(p: Dictionary) -> String: return p.seal), ["selo_01", "selo_14", "selo_26"])
	check_eq(_drop_seals(first.player), JSON.parse_string(JSON.stringify(old)), "a troca mexeu em outra coisa")
	check_eq(FileAccess.get_file_as_string(path + CampaignStore.SEALS_COPY), before, "cópia diferente do original")
	check_eq(CampaignStore.save(first.campaign, [first.player]), OK)
	var second := CampaignStore.open(cid, pid)
	check_eq(second.player, JSON.parse_string(JSON.stringify(first.player)), "a segunda abertura converteu de novo")
	check_eq(FileAccess.get_file_as_string(path + CampaignStore.SEALS_COPY), before, "a cópia foi trocada")


func test_unknown_potion_is_kept_and_not_marked_done() -> void:
	var old := _old_player("cmp_0000000000000001", Ids.new_id(Ids.PREFIX_PLAYER))
	old.inventory.shortcuts[1].primary = "essencia_perdida"
	var copy: Dictionary = old.inventory.shortcuts[1].duplicate()
	check_eq(Seals.migrate(old).size(), 1)
	check_eq(old.inventory.shortcuts[1], copy)
	check(not old.inventory.has("seals_version"), "marcada como pronta com poção desconhecida")
	var pid := _enter()
	_sheet(pid).inventory.shortcuts = old.inventory.shortcuts
	for type: String in ["alchemy.drink", "alchemy.brew"]:
		check_eq(_send(pid, type, {"slot": 1, "primary": "raiz_carmim"}).get("error"), "unknown_seal", type)
	ModuleRegistry.get_module("world").leave()
