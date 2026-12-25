extends TestCase
## Módulo 06: as katanas das bebidas, na mão e na ferraria.

const FRUIT := "katana_slova_"

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


func _katanas() -> Array:
	return DataRegistry.list_defs("weapons").filter(func(w: Dictionary) -> bool: return w.has("drink"))


## Herói nos arredores com a katana na mão, sem crítico e com o ataque parado.
func _enter(weapon: String) -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_mod("forge").add_weapon(pid, weapon, "fabrica")
	check(_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "clt"}).ok, "ritual")
	_mod("character").sheet(pid).progression.level = 20
	check(_send(pid, "combat.equip", {"weapon": weapon, "slot": 0}).ok, "não equipou " + weapon)
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").travel_to("arredores")
	_combat().tick(0.0)
	_combat().enemies.clear()
	_combat().player(pid).cooldown = 1.0e6
	return pid


func _send(pid: String, type: String, payload := {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _foe(pid: String, offset: Vector2, hp := 1000) -> Dictionary:
	var e: Dictionary = _combat().enemies[_combat().spawn_enemy("golem", _mod("world").actor(pid).position + offset)]
	e.hp = hp
	return e


func _drink(pid: String, seal: String) -> void:
	var alchemy := _mod("alchemy")
	alchemy._load_seal(alchemy.potions(pid)[0], seal)
	alchemy.potions(pid)[0].doses = 3
	var r := _send(pid, "alchemy.drink", {"slot": 0})
	check(r.ok, str(r))


func _leave() -> void:
	_mod("world").leave()
	_combat().tick(0.0)


func test_one_katana_for_each_drink_that_is_found() -> void:
	var drinks: Array = _katanas().map(func(w: Dictionary) -> String: return w.drink)
	check_eq(drinks.size(), 11)
	for id: String in ["selo_01", "selo_70", "selo_17", "selo_07", "selo_11", "selo_79", "selo_80", "selo_81", "selo_82", "selo_83", "selo_84"]:
		check_eq(drinks.count(id), 1, id)
	for w: Dictionary in _katanas():
		check(float(w.cost) >= 1.0 and w.drink_text != "", w.id)
		check(int(SmithTrade.recipe_of(w.id).materials.get(w.drink, 0)) > 0, w.id + " sem garrafa na receita")
		check(WeaponTricks.AWAKE_GLOW.has(w.element), w.id + " sem brilho")
		check(w.name in ForgePanel.weapon_text(w) or Seals.def(w.drink).name in ForgePanel.weapon_text(w), w.id + " sem o texto da bebida")


func test_only_its_own_drink_wakes_it() -> void:
	var pid := _enter("katana_jureminha")
	check(not _combat().weapon(pid).has("awake"), "acordou sozinha")
	_drink(pid, "selo_01")
	check(not _combat().weapon(pid).has("awake"), "acordou com a Pitú")
	_mod("alchemy").clear_effects(pid)
	_mod("alchemy")._cooldowns.clear()
	_mod("alchemy")._families.clear()
	_drink(pid, "selo_17")
	var w: Dictionary = _combat().weapon(pid)
	check_eq([w.awake, int(w.chain), w.look.efeito], [true, 3, "efeito_estatica"])
	check(not DataRegistry.get_def("weapons", "katana_jureminha").has("look"), "mudou o catálogo")
	_mod("alchemy").clear_effects(pid)
	check_eq(int(_combat().weapon(pid).chain), 1, "não voltou a dormir")
	_leave()


func test_spark_jumps_and_foam_closes_the_sequence() -> void:
	var pid := _enter("katana_jureminha")
	var near := _foe(pid, Vector2(-14, 0))
	var far := _foe(pid, Vector2(-62, 0))
	_combat()._attack(pid, near)
	check(near.hp < 1000 and far.hp < 1000, "a faísca não pulou")
	_leave()
	pid = _enter("katana_itaipava")
	near = _foe(pid, Vector2(-20, 0))
	far = _foe(pid, Vector2(-50, 0))
	for i in 2:
		_combat().player(pid).since_attack = 0.0
		_combat()._attack(pid, near)
	check_eq(far.hp, 1000, "espuma cedo demais")
	far.pos = near.pos + Vector2(-24, 0)
	_combat().player(pid).since_attack = 0.0
	_combat()._attack(pid, near)
	check(far.hp < 1000, "a espuma não estourou")
	_leave()


func test_sips_give_life_and_shield() -> void:
	for entry: Array in [["katana_famosinha", 8, "hp"], ["katana_matuta", 6, "shield"]]:
		var pid := _enter(entry[0])
		var p: Dictionary = _combat().player(pid)
		var foe := _foe(pid, Vector2(-14, 0), 100000)
		p.hp = 2.0
		p.max_shield = 6
		p.shield = 0.0
		var before: float = p[entry[2]]
		for i in entry[1] - 1:
			_combat()._attack(pid, foe)
		check_eq(float(p[entry[2]]), before, entry[0] + " cedo demais")
		_combat()._attack(pid, foe)
		check(p[entry[2]] > before, entry[0] + " não devolveu nada")
		_leave()


func test_victory_and_control_traits() -> void:
	var pid := _enter(FRUIT + "kiwi")
	var p: Dictionary = _combat().player(pid)
	p.max_shield = 6
	p.shield = 0.0
	_combat()._attack(pid, _foe(pid, Vector2(-14, 0), 1))
	check_eq(float(p.shield), 1.0, "a vitória não deu escudo")
	_leave()
	pid = _enter(FRUIT + "limao")
	var foe := _foe(pid, Vector2(-14, 0))
	var whole: float = _combat()._enemy_damage(foe)
	_combat()._attack(pid, foe)
	check(absf(_combat()._enemy_damage(foe) - whole * 0.85) < 0.001, "não azedou")
	_drink(pid, "selo_80")
	_combat()._attack(pid, foe)
	check(absf(_combat()._enemy_damage(foe) - whole * 0.7) < 0.001, "a bebida não azedou mais")
	_leave()
	pid = _enter("katana_pitu")
	_drink(pid, "selo_01")
	foe = _foe(pid, Vector2(-14, 0))
	_combat()._attack(pid, foe)
	check(foe.wounds.has("queimadura"), "não queimou")
	_leave()


## Sem Alcoolismo, a katana é só um porrete.
func test_dry_katana_loses_its_tricks() -> void:
	var pid := _enter("katana_jureminha")
	_combat().player(pid).alcoholism = 0.0
	var near := _foe(pid, Vector2(-14, 0))
	var far := _foe(pid, Vector2(-62, 0))
	_combat()._attack(pid, near)
	check(near.hp < 1000 and far.hp == 1000, "a faísca saiu sem Alcoolismo")
	_leave()


func test_forged_with_bottles_and_never_sold() -> void:
	var pid := _enter("punhos")
	_mod("world").leave()
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").actor(pid).position = VillageMap.center_of(_mod("world").map.places.ferraria)
	var recipe := SmithTrade.recipe_of("katana_pitu")
	_mod("character").add_coins(pid, 1000)
	check_eq(_send(pid, "forge.buy", {"id": "katana_pitu"}).get("error"), "not_for_sale")
	check_eq(_send(pid, "forge.craft", {"recipe": recipe.id}).get("error"), "unknown_recipe")
	_mod("forge").smith(pid).level = int(recipe.smith_level)
	_mod("alchemy").add_item(pid, "ferro_bruto", 9)
	check_eq(_send(pid, "forge.craft", {"recipe": recipe.id}).get("error"), "not_enough_items")
	_mod("alchemy").add_item(pid, "selo_01", int(recipe.materials.selo_01))
	var r := _send(pid, "forge.craft", {"recipe": recipe.id})
	check(r.ok, str(r))
	check_eq([r.changes.weapon.def_id, _mod("alchemy").count(pid, "selo_01")], ["katana_pitu", 0])
	_leave()
