extends TestCase
## Dados de design (GDD §3, §15, §16).


func test_families_match_gdd() -> void:
	check_eq(DataRegistry.list_ids("families").size(), 20)
	var per_rarity := {}
	for f in DataRegistry.list_defs("families"):
		per_rarity[f.rarity] = per_rarity.get(f.rarity, 0) + 1
	check_eq(per_rarity, {"lendaria": 2, "epica": 3, "rara": 5, "comum": 10})
	check_eq(int(DataRegistry.get_def("families", "julius").chance_bp), 350, "Julius 3,5%")
	check_eq(int(DataRegistry.get_def("families", "liras").chance_bp), 600, "Liras 6%")


func test_family_rarity_bonuses() -> void:
	var l := DataRegistry.get_def("family_rarities", "lendaria")
	check_eq([int(l.resistance_pct), int(l.learning_pct), int(l.affinity_pct)], [12, 15, 10])
	check_eq(DataRegistry.get_def("family_rarities", "comum").origin_difficulty, "desafiadora")


func test_regions_and_origins() -> void:
	check_eq(DataRegistry.list_ids("regions").size(), 11)
	var origins := DataRegistry.list_defs("regions").filter(func(r): return r.is_origin)
	var ids := origins.map(func(r): return r.id)
	ids.sort()
	check_eq(ids, ["ardor", "ludegreens", "piratobas"])


func test_classes_reference_valid_attributes() -> void:
	check_eq(DataRegistry.list_ids("classes").size(), 9)
	for c in DataRegistry.list_defs("classes"):
		check(DataRegistry.has_def("attributes", c.primary), "%s.primary" % c.id)
		check(DataRegistry.has_def("attributes", c.secondary), "%s.secondary" % c.id)


func test_companions_reference_valid_elements() -> void:
	for c in DataRegistry.list_defs("companions"):
		check(DataRegistry.has_def("elements", c.element), "%s.element" % c.id)
	for r in DataRegistry.list_defs("regions"):
		for e in r.element:
			check(DataRegistry.has_def("elements", e), "%s.element %s" % [r.id, e])
