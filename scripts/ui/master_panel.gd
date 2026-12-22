class_name MasterPanel
extends CounterPanel
## Módulo 09 — Mestre de Lutas: classe de combate, aulas de punhos e maestria das
## armas. Também é a primeira escolha de classe, na chegada à vila.

const ERRORS := {"not_in_city": "Só na vila, fora de expedição.", "too_far": "Fale com o Mestre de Lutas, no campo de treino.",
	"not_enough_coins": "Faltam moedas para a aula.", "no_lessons": "Agora só a prática ensina: vença com os punhos."}

var _combat: GameModule = ModuleRegistry.get_module("combat")
var _first := false


static func open(first := false) -> MasterPanel:
	var panel := MasterPanel.new()
	panel._first = first
	panel.title = "Escolha sua classe. Fechar decide depois, no campo de treino." if first else "Mestre de Lutas"
	panel.tabs = {"Classe": panel._class_rows}
	if not first:
		panel.tabs.merge({"Punhos": panel._fist_rows, "Maestria": panel._mastery_rows})
	panel.tab = "Classe"
	return panel


## Fechar a primeira escolha é decidir depois.
func close() -> void:
	if _first and not _combat.classes.asked(_pid):
		GameSession.request("combat.set_class", {"id": ""}, func(_r: Dictionary) -> void: _checkpoint())
	super()


func _class_rows() -> Array:
	var rows: Array = []
	for c in DataRegistry.list_defs("combat_classes"):
		var here: bool = _combat.classes.current(_pid) == c.id
		rows.append({"icon": load("res://assets/classes/%s.png" % c.id), "title": c.name, "enabled": not here,
			"text": "%s\nDomínio: %s (+%d%% de dano)" % [c.text, domain_text(c), int(CombatClasses.domain_pct())],
			"button": "Atual" if here else "Escolher", "action": choose.bind(c.id)})
	return rows


func choose(id: String) -> void:
	order("combat.set_class", {"id": id}, func(_r: Dictionary) -> String:
		if _first:  # na dupla, a resposta do anfitrião chega depois
			close()
		return "Agora você é %s." % CombatClasses.def(id).name, ERRORS)


static func domain_text(c: Dictionary) -> String:
	var names: Dictionary = DataRegistry.get_def("balance", "maestria").names
	var parts := PackedStringArray(c.categories.map(func(id: String) -> String: return str(names[id]).to_lower()))
	if "tecnologica" in c.groups:
		parts.append("armas tecnológicas")
	for id: String in c.weapons if c.groups.is_empty() else []:
		parts.append(DataRegistry.get_def("weapons", id).name)
	return ", ".join(parts)


func _fist_rows() -> Array:
	var fists: Fists = _combat.fists
	var now := fists.level(_pid)
	var goal := fists.goal(_pid)
	var icon: Texture2D = load("res://assets/weapons/mao/punhos.png")
	var rows: Array = []
	if goal > 0:
		var left := fists.lessons_left(_pid)
		rows.append({"icon": icon, "title": "Aula de punhos: %d/%d" % [fists.points(_pid), goal], "enabled": left > 0,
			"text": "+%d de domínio por %d moedas. Aulas neste nível: %d.\nCada vitória com punhos ou manoplas dá +%d." % [
				int(Fists.rules().lesson_points), fists.lesson_price(_pid), left, int(Fists.rules().win)],
			"button": "Treinar", "action": order.bind("combat.train_fists", {}, func(r: Dictionary) -> String:
				return "Domínio %d, com %d pontos." % [r.level, r.points], ERRORS)})
	var levels: Array = Fists.rules().levels
	for i in levels.size():
		rows.append({"icon": icon, "title": "%d. %s%s" % [i + 1, levels[i].name, " (atual)" if i + 1 == now else ""],
			"text": levels[i].text if i < now else "%s\nPede %d pontos." % [levels[i].text, int(levels[i].points)]})
	return rows


func _mastery_rows() -> Array:
	var rules := DataRegistry.get_def("balance", "maestria")
	var wins: Dictionary = ModuleRegistry.get_module("character").sheet(_pid).progression.mastery
	var rows: Array = []
	for id: String in rules.names:
		var level: int = _combat.mastery_level(_pid, id)
		var next := "Máxima" if level >= rules.wins.size() else "%d/%d vitórias" % [int(wins.get(id, 0)), int(rules.wins[level])]
		rows.append({"title": "%s: %d de %d" % [rules.names[id], level, rules.wins.size()],
			"text": "%s. +%d%% de dano e de rapidez." % [next, level * int(rules.pct)]})
	return rows
