extends TestCase
## Módulo 05: poções editáveis, ingredientes, coleta, grimório e efeitos.

var _seq := 0


func _alchemy() -> GameModule:
	return ModuleRegistry.get_module("alchemy")


func _combat() -> GameModule:
	return ModuleRegistry.get_module("combat")


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _sheet(pid: String) -> Dictionary:
	return ModuleRegistry.get_module("character").sheet(pid)


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


## Personagem nos arredores, sem criaturas, com afinidade neutra.
func _enter() -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	ModuleRegistry.get_module("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "crianca"})
	_sheet(pid).identity.affinity = "caos"
	_sheet(pid).identity.bonus.affinity_pct = 0
	_world().enter_village(pid, "ardor", 5)
	_world().travel_to("arredores")
	_run(0.05)
	_combat().enemies.clear()
	return pid


func _run(seconds: float) -> void:
	for i in ceili(seconds / 0.05):
		_world().tick(0.05)
		_alchemy().tick(0.05)
		_combat().tick(0.05)


func _leave() -> void:
	_world().leave()
	_run(0.05)


func test_starter_kit_comes_once() -> void:
	var pid := _enter()
	var potions: Array = _alchemy().potions(pid)
	check_eq(potions.size(), 5)
	for id in DataRegistry.list_ids("ingredients"):
		check_eq(_alchemy().count(pid, id), 2, id)
	for item: Dictionary in _sheet(pid).inventory.items:
		check(Ids.is_instance_id(item.instance_id, Ids.PREFIX_ITEM), "item sem instance_id")
	_alchemy().potions(pid)
	check_eq(_alchemy().count(pid, "raiz_carmim"), 2, "kit repetido")
	_leave()


func test_every_recipe_is_valid() -> void:
	var pid := _enter()
	var found := {}
	for a in DataRegistry.list_ids("ingredients"):
		for b in [""] + Array(DataRegistry.list_ids("ingredients")):
			if a == b:
				continue
			check_eq(_alchemy().combo_for(a, b), _alchemy().combo_for(b, a) if b != "" else "", "ordem muda a receita")
			for c in DataRegistry.list_ids("catalysts"):
				var info: Dictionary = _alchemy().recipe_info(pid, {"primary": a, "secondary": b, "catalyst": c})
				check(info.duration > 0.0 and info.cooldown > 0.0 and info.power > 0.0, "%s+%s" % [a, b])
				found[info.combo] = true
	for combo in DataRegistry.list_ids("combos"):
		check(found.has(combo), combo + " não pode ser preparada")
	_leave()


func test_brew_spends_ingredients_and_discovers() -> void:
	var pid := _enter()
	var r := _send(pid, "alchemy.brew", {"slot": 0, "primary": "raiz_carmim", "secondary": "semente_faisca", "catalyst": "ambar"})
	check(r.ok and r.changes.discovered, "não descobriu Plasma")
	check_eq(r.get("changes", {}).get("combo"), "plasma")
	check_eq(_alchemy().count(pid, "raiz_carmim"), 1)
	check_eq(_alchemy().count(pid, "semente_faisca"), 1)
	check_eq(_send(pid, "alchemy.brew", {"slot": 0}).get("error"), "already_full")
	r = _send(pid, "alchemy.brew", {"slot": 1, "primary": "semente_faisca", "secondary": "raiz_carmim"})
	check(r.ok and not r.changes.discovered, "Plasma descoberto duas vezes")
	check_eq(_alchemy().count(pid, "raiz_carmim"), 0)
	var before: Dictionary = _alchemy().potions(pid)[2].duplicate()
	check_eq(_send(pid, "alchemy.brew", {"slot": 2, "primary": "raiz_carmim", "secondary": ""}).get("error"), "not_enough_ingredients")
	check_eq(_alchemy().potions(pid)[2], before, "falha mudou a poção")
	check_eq(_send(pid, "alchemy.brew", {"slot": 2, "primary": "ouro"}).get("error"), "unknown_ingredient")
	check_eq(_send(pid, "alchemy.brew", {"slot": 2, "primary": "concha_azul", "secondary": "concha_azul"}).get("error"), "same_ingredient")
	check_eq(_send(pid, "alchemy.brew", {"slot": 9}).get("error"), "bad_slot")
	check_eq(_send(pid, "alchemy.brew", {"slot": -1}).get("error"), "bad_slot")
	check_eq(_alchemy().grimoire(pid).recipes, ["plasma"])
	check_eq(_alchemy().grimoire(pid).history.size(), 2)
	check(_send(pid, "alchemy.favorite", {"combo": "plasma"}).ok, "não marcou favorita")
	check_eq(_alchemy().grimoire(pid).favorites, ["plasma"])
	check_eq(_send(pid, "alchemy.favorite", {"combo": "magma"}).get("error"), "unknown_recipe")
	_leave()


func test_edit_changes_only_the_look() -> void:
	var pid := _enter()
	check(_send(pid, "alchemy.edit", {"slot": 3, "name": "  Mel\n de Engenho com nome enorme "}).ok, "não editou")
	var potion: Dictionary = _alchemy().potions(pid)[3]
	check(potion.name.length() <= 18 and not "\n" in potion.name and potion.name.begins_with("Mel de Engenho"), "nome: " + potion.name)
	check_eq([potion.seal, potion.primary, int(potion.doses)], ["selo_11", "cogumelo_ambar", 3])
	check_eq(_send(pid, "alchemy.edit", {"slot": 3, "name": "   "}).get("error"), "bad_name")
	_leave()


func test_drink_applies_then_expires() -> void:
	var pid := _enter()
	var actor: Dictionary = _world().actor(pid)
	check(_send(pid, "alchemy.drink", {"slot": 2}).ok, "não bebeu")
	check(actor.boost > 1.1, "sem velocidade")
	check_eq(int(_alchemy().potions(pid)[2].doses), 2)
	check_eq(_send(pid, "alchemy.drink", {"slot": 2}).get("error"), "cooldown")
	check(_send(pid, "alchemy.drink", {"slot": 0}).ok, "não bebeu a segunda")
	check_eq(_alchemy().infusion(pid), "fogo")
	check_eq(_send(pid, "alchemy.drink", {"slot": 1}).get("error"), "too_many_effects")
	check_eq(int(_alchemy().potions(pid)[1].doses), 3, "recusa gastou dose")
	_run(30.0)
	check(_alchemy().effects(pid).is_empty(), "efeito não acabou")
	check_eq(actor.boost, 1.0, "velocidade ficou presa")
	check_eq(_alchemy().infusion(pid), "")
	_alchemy().potions(pid)[2].doses = 0
	check_eq(_send(pid, "alchemy.drink", {"slot": 2}).get("error"), "empty")
	_leave()


func test_mods_reach_combat() -> void:
	var pid := _enter()
	var base: Dictionary = _combat()._stats(pid)
	_sheet(pid).active_effects = [{"id": "x", "slot": 0, "name": "x", "element": "metal", "visual": "", "shield": 40.0,
		"left": 9.0, "mods": {"defense": 0.0, "crit_pct": 12.0, "regen_pct": 5.0, "sight_pct": -50.0}}]
	_sheet(pid).active_effects[0].mods.defense = 30.0
	check_eq(_combat()._stats(pid).defense, base.defense + 30.0)
	_sheet(pid).active_effects[0].mods.defense = 0.0
	check_eq(_combat()._stats(pid).crit_pct, base.crit_pct + 12.0)
	var p: Dictionary = _combat().player(pid)
	_combat()._hurt_player(pid, 1, 10.0, "")
	check_eq(p.hp, float(p.max_hp), "o escudo deveria segurar o golpe")
	check(_alchemy().effects(pid)[0].shield < 40.0, "escudo não gastou")
	p.hp = 1.0
	_run(1.0)
	check(p.hp > 1.2, "não regenerou")
	p.cooldown = 1000.0  # a arma inicial é sorteada e as de longe acertariam a criatura
	var eid: String = _combat().spawn_enemy("slime", _world().actor(pid).position + Vector2(-70, 0))
	_run(0.3)
	check_eq(_combat().enemies[eid].state in [_combat().State.IDLE, _combat().State.PATROL], true, "viu de longe apesar da sombra")
	_combat()._hurt_player(pid, 1, 100000.0, "")
	check(_alchemy().effects(pid).is_empty(), "cair deveria encerrar os efeitos")
	_leave()


func test_burst_hits_slows_and_heals() -> void:
	var pid := _enter()
	var pos: Vector2 = _world().actor(pid).position
	var near: String = _combat().spawn_enemy("slime", pos + Vector2(-40, 0))
	var far: String = _combat().spawn_enemy("slime", pos + Vector2(-140, 0))
	for eid: String in [near, far]:
		_combat().enemies[eid].hp = 5000
	_combat().player(pid).cooldown = 99.0
	_send(pid, "alchemy.brew", {"slot": 0, "primary": "cristal_violeta", "secondary": "sal_de_vento", "catalyst": "ambar"})
	check(_send(pid, "alchemy.drink", {"slot": 0}).ok, "não bebeu a nevasca")
	_run(0.05)
	check(_combat().enemies[near].hp < 5000, "a explosão não acertou")
	check(_combat().enemies[near].slow > 3.0, "sem lentidão")
	check_eq(int(_combat().enemies[far].hp), 5000, "acertou fora do raio")
	_combat().enemies.clear()
	_send(pid, "alchemy.brew", {"slot": 1, "primary": "concha_azul", "secondary": "folha_lunar", "catalyst": "ambar"})
	_combat().player(pid).hp = 1.0
	_send(pid, "alchemy.drink", {"slot": 1})
	check(_combat().player(pid).hp > _combat().player(pid).max_hp * 0.2, "regeneração não curou")
	_leave()


func test_gather_and_drops() -> void:
	for region: String in ["ardor", "ludegreens", "piratobas"]:
		for s in 30:
			var m := WildMap.generate(region, s)
			var seen := m.reachable_from(m.spawn)
			check(m.resources.size() >= DataRegistry.list_ids("ingredients").size(), "%s seed %d: %d recursos" % [region, s, m.resources.size()])
			for cell: Vector2i in m.resources:
				check(seen.has(cell), "%s seed %d: recurso preso" % [region, s])
			check_eq(m.resources, WildMap.generate(region, s).resources)
	var pid := _enter()
	check_eq(_send(pid, "alchemy.gather").get("error"), "too_far")
	var cell: Vector2i = _world().map.resources.keys()[0]
	var item: String = _world().map.resources[cell]
	_world().actor(pid).position = VillageMap.center_of(cell)
	check(_send(pid, "alchemy.gather").ok, "não colheu")
	check_eq(_alchemy().count(pid, item), 4)
	check_eq(_send(pid, "alchemy.gather").get("error"), "too_far", "colheu duas vezes")
	_run(91.0)
	check(_alchemy().is_grown(cell), "não nasceu de novo")
	_alchemy().add_item(pid, item, 500)
	check_eq(_alchemy().count(pid, item), 99)
	check_eq(_send(pid, "alchemy.gather").get("error"), "full")
	_alchemy().rng.seed = 1
	var drops := 0
	for i in 40:
		if _alchemy().drop_from(pid, "eletricidade") == "semente_faisca":
			drops += 1
	check(drops > 10 and drops < 38, "%d itens em 40" % drops)
	for e in DataRegistry.list_defs("enemies").filter(func(d: Dictionary) -> bool: return d.behavior != Training.DUMMY and d.id != PrologueModule.RIVAL):
		check(DataRegistry.list_defs("ingredients").any(func(i: Dictionary) -> bool: return i.element == e.element), e.id + " não deixa nada")
	_leave()


## O JSON devolve números como float; tudo precisa continuar funcionando.
func test_survives_save_and_load() -> void:
	var pid := _enter()
	_send(pid, "alchemy.brew", {"slot": 0, "primary": "raiz_carmim", "secondary": "semente_faisca", "catalyst": "ambar"})
	_send(pid, "alchemy.drink", {"slot": 3})
	var copy: Dictionary = JSON.parse_string(JSON.stringify(_sheet(pid)))
	ModuleRegistry.get_module("character").load_sheet(copy)
	check_eq(_alchemy().count(pid, "raiz_carmim"), 1)
	check(_alchemy().knows(pid, "plasma"), "receita perdida")
	check_eq(_alchemy().effects(pid).size(), 1)
	check(_send(pid, "alchemy.drink", {"slot": 0}).ok, "não bebeu depois de carregar")
	check(_send(pid, "alchemy.edit", {"slot": 0, "name": "Raio"}).ok, "não editou depois de carregar")
	_run(1.0)
	_leave()


## Busca, ordem, itens novos e páginas da bolsa.
func _check_bag(panel: InventoryPanel, pid: String) -> void:
	panel.show_tab("selos")
	var item: String = DataRegistry.list_ids("materials")[0]
	check(not panel.has_fresh("materiais"), "novidade sem nada ter chegado")
	for id: String in DataRegistry.list_ids("materials"):
		_alchemy().add_item(pid, id, 1)
	check(panel.is_fresh(item), "o que chegou não está marcado")
	panel.show_tab("materiais")
	check(panel.is_fresh(item), "a marca sumiu antes de a pessoa ver")
	panel.turn_materials(1)
	check_eq(panel.material_page, 1)
	for l: Label in panel._page.find_children("*", "Label", true, false):
		check(l.get_global_rect().end.y <= panel._page.global_position.y + 360.0, "fora da tela: %s" % l.text)
	panel.show_tab("album")
	check(not panel.has_fresh("materiais"), "a marca ficou depois de olhar")
	var known: String = _alchemy().album(pid)[0]
	panel.find_label(InventoryPanel._plain(Seals.def(known).name).to_upper())
	check(panel.labels().any(func(s: Dictionary) -> bool: return s.id == known), "a busca não achou o rótulo")
	panel.find_label("zzzz")
	check(panel.labels().is_empty(), "a busca achou o que não existe")
	panel.find_label("")
	for i in InventoryPanel.ORDERS.size():
		panel.turn_order()
		check_eq(panel.labels().size(), DataRegistry.list_ids("seals").size(), "a ordem perdeu rótulos")
	panel.toggle_mine()
	check(panel.labels().all(func(s: Dictionary) -> bool: return _alchemy().count(pid, s.id) > 0), "filtro dos meus")
	panel.toggle_mine()


func test_scene_inventory_and_potions() -> void:
	var character := ModuleRegistry.get_module("character")
	var save := ModuleRegistry.get_module("save")
	var pid: String = GameSession.local_player_id
	var mode := GameSession.mode
	GameSession.set_mode(GameSession.Mode.SOLO)
	character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	check(GameSession.submit_intent("character.perform_ritual", {"name": "Zefa", "lineage": "crianca"}).ok, "ritual")
	save.campaign = {"seed": 12, "participants": []}
	ModuleRegistry.get_module("character").sheet(GameSession.local_player_id).progression["combat_class"] = ""
	var scene: Node = (load("res://scenes/world/vila.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(scene)
	save.campaign = {}
	scene.open_inventory()
	var panel: InventoryPanel = scene.inventory
	check(panel != null, "bolsa não abriu")
	for i in 5:
		panel.select_slot(i)
	panel.select_slot(4)
	panel.pick_primary("raiz_carmim")
	panel.pick_secondary("cristal_violeta")
	check("desconhecida" in panel.preview_text(), "revelou a receita antes da hora")
	panel.edit({"name": "Tapa na Cara"})
	check_eq(panel.primary, "raiz_carmim", "editar a aparência perdeu a receita")
	panel.brew()
	check("Choque Térmico" in panel.message, panel.message)
	check_eq(_alchemy().potions(pid)[4].name, "Tapa na Cara")
	for tab: String in InventoryPanel.TABS:
		panel.show_tab(tab)
	_check_bag(panel, pid)
	panel.toggle_favorite("choque_termico")
	panel.use_recipe("choque_termico")
	check_eq(panel.tab, "selos")
	for a in DataRegistry.list_ids("ingredients"):
		panel.pick_primary(a)
		check(panel.preview_text() != "", a)
	panel.close()
	check(scene.inventory == null, "bolsa não fechou")
	scene.open_inventory()
	check_eq(scene.inventory.tab, "selos", "a bolsa não voltou à mesma aba")
	scene.inventory.show_tab("comidas")
	scene.inventory.close()
	scene.open_inventory()
	check_eq(scene.inventory.tab, "comidas", "a bolsa não voltou à mesma aba")
	scene.inventory.show_tab("selos")
	scene.inventory.close()
	_world().travel_to("arredores")
	scene._process(0.016)
	_combat().enemies.clear()
	scene.drink(4)
	scene._process(0.016)
	check(scene._toast.visible, "sem aviso ao beber")
	for visual: String in ["gigante", "fantasma", "copias"]:
		_alchemy().clear_effects(pid)
		character.sheet(pid).active_effects.append({"id": "x", "slot": 0, "name": "x", "element": "fogo", "mods": {}, "visual": visual, "shield": 0.0, "left": 5.0})
		scene._process(0.016)
		check_eq(scene._player.scale.x > 1.0, visual == "gigante")
		check_eq(scene._player.modulate.a < 1.0, visual == "fantasma")
		check_eq(scene._player.copies[0].visible, visual == "copias")
	var cell: Vector2i = _world().map.resources.keys()[0]
	_world().actor(pid).position = VillageMap.center_of(cell)
	scene.interact()
	scene._process(0.016)
	check(not scene._plants[cell].visible, "planta colhida continua na tela")
	scene.free()
	character.unload_all()
	GameSession.set_mode(mode)
