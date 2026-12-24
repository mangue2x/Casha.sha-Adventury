class_name SkillsPanel
extends PagePanel
## Módulo 09 — aba Evoluir Habilidades (docs/design/EVOLUCAO.md). Mostra os
## aprimoramentos permanentes e, à parte, os bônus da expedição. Quem decide é
## o host; aqui só há pedidos.

const TABS := {"racial": "Raciais", "combate": "Combate", "primordial": "Primordiais", "bonus": "Bônus"}
const ERRORS := {"not_enough_points": "Faltam pontos de habilidade.", "max_level": "Já está no máximo.",
	"stale_level": "Esse nível já foi comprado.", "requires_upgrade": "Falta o pré-requisito.",
	"no_companion": "Você ainda não tem um Primordial.", "not_in_city": "Só dá para redistribuir na Vila Inicial."}
const SMALL := 8
const SOFT := Color("b8a9c9")
const GREEN := Color("8fd06a")
const EMPTY := Color("3a3048")

var tab := "racial"
var selected := "poder"

var _seen := ""
var _confirming := false
var _character: GameModule = ModuleRegistry.get_module("character")


static func icon(pid: String, id: String) -> Texture2D:
	var character := ModuleRegistry.get_module("character")
	match id:
		"poder":
			return PowerArt.icon(character.power(pid))
		"passiva":
			return PowerArt.passive_icon(character.passive(pid).get("id", ""))
	return load("res://assets/ui/evolucao/%s.png" % id)


## A ficha do amigo chega do anfitrião depois do pedido: redesenha quando mudar.
func _process(_delta: float) -> void:
	if _state() != _seen:
		refresh()


func _state() -> String:
	return str([_progression().get("skills"), _progression().get("level"), _character.has_companion(_pid),
		_character.in_city(_pid), _picks()])


func show_tab(id: String) -> void:
	tab = id
	message = ""
	_confirming = false
	if tab != "bonus":
		selected = _ids()[0]
	refresh()


func select(id: String) -> void:
	selected = id
	message = ""
	_confirming = false
	refresh()


func evolve() -> void:
	_confirming = false
	var to := Evolution.level(_progression(), selected) + 1
	GameSession.request("character.evolve", {"upgrade": selected, "level": to}, _answer.bind("Evoluiu!"))


## O primeiro toque pede confirmação; o segundo devolve os pontos.
func redistribute() -> void:
	if not _confirming:
		_confirming = true
		message = ""
		refresh()
		return
	_confirming = false
	GameSession.request("character.reset_skills", {}, _answer.bind("Pontos devolvidos."))


func _answer(r: Dictionary, done: String) -> void:
	if not is_inside_tree():
		return
	message = done if r.ok else str(ERRORS.get(r.error, "Não deu certo."))
	refresh()


func refresh() -> void:
	super()
	_seen = _state()
	var x := 16.0
	for id: String in TABS:
		var width: float = str(TABS[id]).length() * 12 + 20
		_button(TABS[id], Rect2(x, 8, width, 36), show_tab.bind(id), id == tab)
		x += width + 4
	_button("Fechar", Rect2(532, 8, 92, 36), close)
	_draw_points()
	if tab == "bonus":
		_draw_bonus()
		return
	var y := 92.0
	for id in _ids():
		_draw_row(id, y)
		y += 43
	_draw_detail()


func _draw_points() -> void:
	var p := _progression()
	var next := Evolution.next_point_at(int(p.level))
	_text("Evoluir Habilidades   Pontos: %d" % Evolution.points(p), Rect2(16, 48, 420, 20), _page, 16, GOLD)
	_text("Próximo ponto no nível %d." % next if next > 0 else "Todos os pontos já foram ganhos.",
		Rect2(16, 70, 260, 12), _page, SMALL, SOFT)
	_text(message, Rect2(280, 70, 170, 12), _page, SMALL, GOLD)
	var spent := not Evolution.levels(p).is_empty()
	var in_city: bool = _character.in_city(_pid)
	var b := _button("Confirmar?" if _confirming else "Redistribuir", Rect2(460, 48, 164, 36), redistribute, _confirming)
	b.disabled = not spent or not in_city
	if spent and not in_city:
		b.text = "Redistribua na vila"
		b.add_theme_font_size_override("font_size", SMALL)


func _draw_row(id: String, y: float) -> void:
	var b := _button("", Rect2(16, y, 252, 40), select.bind(id), id == selected)
	_icon(icon(_pid, id), Rect2(6, 4, 32, 32), b)
	var locked := _locked(id)
	_text(DataRegistry.get_def("upgrades", id).name, Rect2(46, 3, 202, 20), b, 16, SOFT if locked else Color("f4e7c9"))
	_pips(id, Rect2(46, 26, 20, 6), b)


## Barra de progresso: um bloco por nível.
func _pips(id: String, first: Rect2, parent: Control) -> void:
	for i in Evolution.max_level():
		var pip := ColorRect.new()
		pip.color = GOLD if i < Evolution.level(_progression(), id) else EMPTY
		pip.position = first.position + Vector2(i * (first.size.x + 4), 0)
		pip.size = first.size
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(pip)


func _draw_detail() -> void:
	var p := _progression()
	var form: Dictionary = _character.upgrade(_pid, selected)
	var level := Evolution.level(p, selected)
	var full := level >= Evolution.max_level()
	_icon(icon(_pid, selected), Rect2(284, 92, 48, 48))
	_text(title_of(_pid, selected), Rect2(344, 92, 280, 20), _page, 16, GOLD)
	if form.is_empty():  # Personalizável sem passiva ou sem especial
		_text("Libere primeiro, em uma missão pessoal. Depois você evolui aqui.", Rect2(344, 114, 280, 28), _page, SMALL)
		return
	_text(form.text, Rect2(344, 114, 280, 28), _page, SMALL)
	_text("Nível %d de %d" % [level, Evolution.max_level()], Rect2(284, 148, 150, 20), _page)
	_pips(selected, Rect2(444, 153, 32, 8), _page)
	_text("AGORA", Rect2(284, 172, 340, 10), _page, SMALL, SOFT)
	_text(Evolution.effect_text(form, level) if level > 0 or float(form.base) != 0.0 else "Sem efeito ainda",
		Rect2(284, 182, 340, 36), _page)
	if not full:
		_text("PRÓXIMO NÍVEL", Rect2(284, 220, 340, 10), _page, SMALL, SOFT)
		_text(Evolution.effect_text(form, level + 1), Rect2(284, 230, 340, 36), _page, 16, GREEN)
		var cost := Evolution.cost(level + 1)
		_text("Custo: %d %s" % [cost, "ponto" if cost == 1 else "pontos"], Rect2(284, 268, 340, 20), _page)
	var needs := requirements(selected)
	if needs != "":
		_text(needs, Rect2(284, 290, 340, 12), _page, SMALL, Color("e2705a") if _locked(selected) else GREEN)
	var b := _button("Nível máximo" if full else "Evoluir", Rect2(284, 306, 340, 42), evolve)
	b.disabled = full or _locked(selected) or Evolution.points(p) < Evolution.cost(level + 1)


## Nos raciais, o nome do poder ou da passiva em uso.
static func title_of(pid: String, id: String) -> String:
	var character := ModuleRegistry.get_module("character")
	match id:
		"poder":
			return DataRegistry.get_def("powers", character.power(pid)).get("name", "Especial")
		"passiva":
			return character.passive(pid).get("name", "Passiva")
	return DataRegistry.get_def("upgrades", id).name


func requirements(id: String) -> String:
	var d := DataRegistry.get_def("upgrades", id)
	var parts := PackedStringArray()
	if d.get("companion", false):
		parts.append("um Primordial com você")
	for other: String in d.get("requires", {}):
		parts.append("%s no nível %d" % [DataRegistry.get_def("upgrades", other).name, int(d.requires[other])])
	return "" if parts.is_empty() else "Precisa de " + " e ".join(parts)


func _locked(id: String) -> bool:
	return not Evolution.missing(_progression(), id).is_empty() \
		or (DataRegistry.get_def("upgrades", id).get("companion", false) and not _character.has_companion(_pid))


func _draw_bonus() -> void:
	_fill(_column("Permanentes", 16), _permanent(), "Nenhuma evolução ainda.")
	_fill(_column("Nesta expedição", 328), _expedition(), "Nenhum bônus ativo. Eles duram até o fim da expedição.")


func _column(title: String, x: float) -> VBoxContainer:
	_text(title, Rect2(x, 92, 296, 20), _page, 16, GOLD)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(x, 116)
	scroll.size = Vector2(296, 236)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	return box


func _fill(box: VBoxContainer, lines: Array, empty: String) -> void:
	if lines.is_empty():
		_text(empty, Rect2(0, 0, 280, 0), box, SMALL, SOFT)
	for line: Array in lines:
		_text(line[0], Rect2(0, 0, 280, 0), box, 16)
		_text(line[1], Rect2(0, 0, 280, 0), box, SMALL, SOFT)


## [nome, efeito] do que foi evoluído na ficha.
func _permanent() -> Array:
	var out: Array = []
	var levels := Evolution.levels(_progression())
	for id in DataRegistry.list_ids("upgrades"):
		if levels.has(id) and not _character.upgrade(_pid, id).is_empty():
			out.append(["%s %d" % [title_of(_pid, id), int(levels[id])],
				Evolution.effect_text(_character.upgrade(_pid, id), int(levels[id]))])
	return out


## [nome, efeito] das escolhas do grupo, que somem no fim da expedição.
func _expedition() -> Array:
	return _picks().map(func(pick: Array) -> Array:
		return [Blessings.info(pick).name, Blessings.tier(pick).text])


func _picks() -> Array:
	return ModuleRegistry.get_module("combat").blessings.picks


func _ids() -> Array:
	return Array(DataRegistry.list_ids("upgrades")).filter(func(id: String) -> bool:
		return DataRegistry.get_def("upgrades", id).category == tab)


func _progression() -> Dictionary:
	return _character.sheet(_pid).progression
