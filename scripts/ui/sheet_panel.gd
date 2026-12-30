class_name SheetPanel
extends PagePanel
## Módulo 09 — ficha do personagem para consulta durante a aventura. Cor da
## roupa, pontos e poderes continuam sendo escolhidos na ficha do salão.


static func origin_text(d: Dictionary) -> String:
	return "Família %s (%s)\n%s, classe %s\nTerra natal: %s\nTalento: %s\nAfinidade: %s" % [
		_name_of("families", d.family), _name_of("family_rarities", d.rarity),
		_name_of("lineages", d.lineage), _name_of("classes", d["class"]), _name_of("regions", d.region),
		_name_of("talents", d.talent), _name_of("elements", d.affinity)]


static func traits_text(lineage: Dictionary, passive_id: String, power_id: String, weak := false) -> String:
	var passive := DataRegistry.get_def("passives", passive_id)
	var power := RacePowers.def(power_id, weak)
	return "%s\n%s\nVantagem: %s. Fraqueza: %s." % [
		"Passiva: nenhuma ainda" if passive.is_empty() else "Passiva %s: %s" % [passive.name, passive.text],
		"Poder: nenhum ainda" if power.is_empty() else "Poder %s: %s" % [power.name, power.text], lineage.strength, lineage.weakness]


static func stats_text(stats: Dictionary) -> String:
	return "Vida %s   Escudo %s   Alcoolismo %d\nCrítico %d%%   Bloqueio %d%%" % [CharacterRules.hearts_text(stats.max_hp),
		CharacterRules.hearts_text(stats.max_shield), stats.max_alcoholism, roundi(stats.crit_pct), mini(int(CharacterRules.balance().block_max), roundi(stats.defense))]


static func _name_of(category: String, id: String) -> String:
	return str(DataRegistry.get_def(category, id).get("name", id))


func _open_trophies() -> void:
	var panel := TrophyPanel.new()
	panel.closed.connect(refresh)
	add_child(panel)


func _open_armor() -> void:
	var panel := ArmorPanel.new()
	panel.closed.connect(refresh)
	add_child(panel)


func refresh() -> void:
	super()
	var character := ModuleRegistry.get_module("character")
	var combat := ModuleRegistry.get_module("combat")
	var sheet: Dictionary = character.sheet(_pid)
	var p: Dictionary = sheet.progression
	MenuKit.button("Voltar", Rect2(512, 8, 112, 32), close, _page).grab_focus()
	_icon(CharacterComposer.detail(sheet.identity), Rect2(24, 24, 96, 96))
	var frame := Trophies.frame_of(_pid)
	if frame != null:
		_icon(frame, Rect2(16, 16, 112, 112))
	var title := Trophies.title_of(_pid)
	if title != "":
		_text(title, Rect2(24, 130, 112, 12), _page, 8, GOLD)
	_button("Troféus", Rect2(536, 106, 88, 32), _open_trophies)
	_button("Armaduras", Rect2(400, 8, 104, 32), _open_armor)
	_icon(Crest.of(sheet.identity.family, 32), Rect2(550, 40, 64, 64))
	_text(sheet.identity.name, Rect2(136, 20, 260, 20), _page, 16, GOLD)
	_text(origin_text(sheet.identity), Rect2(136, 44, 400, 100), _page)
	_text("Nível %d   Experiência %d/%d   Moedas %d" % [int(p.level), int(p.xp), CharacterRules.xp_goal(int(p.level)),
		int(p.get("coins", 0))], Rect2(24, 146, 592, 20), _page)
	var i := 0
	for a in DataRegistry.list_defs("attributes"):
		_text("%s %d" % [a.name, int(p.attributes[a.id])], Rect2(24 + i % 4 * 150, 174 + int(i / 4.0) * 18, 148, 12), _page, 8)
		i += 1
	_text(stats_text(character.stats(_pid)), Rect2(24, 214, 592, 40), _page)
	_icon(PowerArt.passive_icon(character.passive(_pid).get("id", "")), Rect2(24, 260, 16, 16))
	_text(traits_text(character.lineage(_pid), character.passive(_pid).get("id", ""), character.power(_pid), Unlocks.is_weak(character.sheet(_pid), character.power(_pid))),
		Rect2(48, 260, 568, 48), _page, 8)
	var forge := ModuleRegistry.get_module("forge")
	var weapons := PackedStringArray()
	var slots: Array = combat.loadout(_pid).weapons
	for id: String in slots if slots[0] != slots[1] else slots.slice(0, 1):
		weapons.append(forge.stats(forge.find(_pid, id)).name)
	_text("Armas: %s" % " e ".join(weapons), Rect2(24, 326, 592, 12), _page, 8, GOLD)
