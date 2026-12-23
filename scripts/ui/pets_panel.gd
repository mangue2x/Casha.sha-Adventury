class_name PetsPanel
extends PagePanel
## Módulo 09 — Casa dos Companheiros: a sala com os pets do jogador, evolução e
## treino, o álbum das espécies e a Liga, que ainda está fechada.

const TABS := ["Casa", "Evoluir", "Álbum", "Liga"]
const ERRORS := {"too_far": "Só na Casa dos Companheiros.", "no_pet": "Você ainda não tem esse pet.", "bad_name": "Use de 2 a 12 letras.",
	"not_enough_coins": "Faltam moedas.", "max_level": "Seu pet já está no nível máximo.", "locked": "Ainda não está liberado.",
	"bad_team": "A equipe leva até três pets."}
const RARITY := {"comum": "Comum", "raro": "Raro", "epico": "Épico", "lendario": "Lendário"}
const RARITY_COLOR := {"comum": "c9c2b4", "raro": "5cb3ff", "epico": "c58cff", "lendario": "ffcb54"}
const BEDS := [Vector2(65, 73), Vector2(125, 73), Vector2(185, 73), Vector2(245, 73), Vector2(65, 123), Vector2(125, 123),
	Vector2(185, 123), Vector2(245, 123)]
const ROOM := Vector2(16, 52)
const SIDE := 352.0  # começo da coluna da direita
const ALBUM := 10

var tab := "Casa"
var chosen := ""
var first := ""      # pet que a casa pediu para mostrar
var page := 0
var trying := 0.0   # demonstração da habilidade

var _pets: GameModule = ModuleRegistry.get_module("pets")
var _views: Array[Array] = []  # [PetView, linha da folha]
var _time := 0.0
var _name: LineEdit


func _ready() -> void:
	chosen = _pets.active(_pid)
	if chosen == "" and not _pets.owned(_pid).is_empty():
		chosen = _pets.owned(_pid).keys()[0]
	if first != "":
		chosen = first
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	super()


func _process(delta: float) -> void:
	_time += delta
	if trying > 0.0:
		trying -= delta
		if trying <= 0.0:
			refresh()
	for v: Array in _views:
		v[0].pose(v[1], _time)


func show_tab(id: String) -> void:
	tab = id
	page = 0
	message = ""
	trying = 0.0
	refresh()


func pick(species: String) -> void:
	chosen = species
	message = ""
	trying = 0.0
	refresh()


func turn(step: int) -> void:
	page += step
	refresh()


func refresh() -> void:
	super()
	_views.clear()
	_name = null
	for i in TABS.size():
		_button(TABS[i], Rect2(16 + i * 116, 8, 112, 32), show_tab.bind(TABS[i]), TABS[i] == tab)
	_button("Fechar", Rect2(530, 8, 94, 32), close)
	match tab:
		"Casa":
			_house()
		"Evoluir":
			_growth()
		"Álbum":
			_album()
		"Liga":
			_league()
	if message != "":
		_text(message, Rect2(16, 336, 330, 14), _page, 8, GOLD)


# --- Casa


func _house() -> void:
	_icon(load("res://assets/pets/casa.png"), Rect2(ROOM, Vector2(320, 192)))
	var mine: Array = _pets.owned(_pid).keys()
	var pages := maxi(1, ceili(mine.size() / float(BEDS.size())))
	page = clampi(page, 0, pages - 1)
	for i in mini(BEDS.size(), mine.size() - page * BEDS.size()):
		var species: String = mine[page * BEDS.size() + i]
		var spot: Vector2 = ROOM + BEDS[i]
		if species == chosen:
			var ring := ReferenceRect.new()
			ring.border_color = GOLD
			ring.border_width = 2.0
			ring.editor_only = false
			ring.position = spot - Vector2(26, 36)
			ring.size = Vector2(52, 48)
			ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_page.add_child(ring)
		_pet(species, spot + Vector2(0, 4), 2.0, 0 if species in [chosen, _pets.active(_pid)] else 5)
		var touch := Button.new()
		touch.flat = true
		touch.focus_mode = Control.FOCUS_NONE
		touch.position = spot - Vector2(28, 36)
		touch.size = Vector2(56, 50)
		touch.pressed.connect(pick.bind(species))
		_page.add_child(touch)
	if pages > 1:
		_button("Antes", Rect2(16, 250, 70, 32), turn.bind(-1)).disabled = page == 0
		_button("Mais", Rect2(266, 250, 70, 32), turn.bind(1)).disabled = page == pages - 1
	var e: Dictionary = _pets.entry(_pid, chosen)
	if e.is_empty():
		_text("Nenhum pet ainda", Rect2(SIDE, 52, 272, 20), _page, 16, GOLD)
		_text("Converse com quem cuida da casa. Nalva, na Vila Inicial, conhece três bichos que procuram companhia.", Rect2(SIDE, 78, 270, 60), _page, 8)
		return
	_name = LineEdit.new()
	_name.text = e.name
	_name.max_length = _pets.NAME_MAX
	_name.position = Vector2(SIDE, 50)
	_name.size = Vector2(186, 32)
	_name.add_theme_font_override("font", FONT)
	_name.add_theme_font_size_override("font_size", 16)
	_name.text_submitted.connect(func(_t: String) -> void: rename())
	_page.add_child(_name)
	_button("Renomear", Rect2(542, 50, 82, 32), rename)
	var d: Dictionary = _pets.def(chosen)
	_text("%s. %s" % [d.name, d.role], Rect2(SIDE, 88, 272, 12), _page, 8, Color(RARITY_COLOR[d.rarity]))
	var r: Dictionary = _pets.rules()
	_text("Nível %d de %d. Experiência %s\nAfinidade: %s (%d). %s\nVitórias: %d. Expedições: %d. Cansou: %d" % [int(e.level), int(r.max_level),
		"completa" if int(e.level) >= int(r.max_level) else "%d/%d" % [int(e.xp), _pets.xp_goal(int(e.level))],
		r.affinity.names[_pets.bond(e)], int(e.affinity), r.personalities.get(e.personality, {}).get("name", ""),
		int(e.history.wins), int(e.history.expeditions), int(e.history.tired)], Rect2(SIDE, 104, 272, 40), _page, 8)
	var s: Dictionary = _pets.stats(chosen, e)
	_text("Vida %s  Ataque %.1f  Defesa %d  Rapidez %d" % [CharacterRules.hearts_text(int(s.hp)), s.attack, roundi(s.defense), roundi(s.speed)],
		Rect2(SIDE, 146, 276, 12), _page, 8, GOLD)
	_text("Passiva, %s: %s\nAtaque, %s: %s\nEspecial, %s: %s" % [d.passive.name, d.passive.text, d.strike.name, d.strike.text, d.special.name, d.special.text],
		Rect2(SIDE, 162, 272, 82), _page, 8)
	var here: bool = _pets.active(_pid) == chosen
	_button("Deixar aqui" if here else "Levar comigo", Rect2(SIDE, 250, 272, 36), order.bind("pets.choose", {"pet": "" if here else chosen},
		"%s ficou descansando." % e.name if here else "%s vai com você." % e.name), here)
	_text("Acessório:", Rect2(16, 292, 80, 12), _page, 8)
	var x := 84
	for a: Dictionary in [{"id": "", "name": "Nenhum"}] + r.accessories:
		var open: bool = a.id == "" or _pets.accessory_open(e, a.id)
		var b := _button("" if a.id != "" else "Sem", Rect2(x, 288, 42, 42), order.bind("pets.wear", {"pet": chosen, "item": a.id}, a.name), e.wear == a.id)
		b.disabled = not open
		if a.id != "":
			var art: Texture2D = load("res://assets/pets/acessorio_%s.png" % a.id)
			_icon(art, Rect2(Vector2(21, 21) - art.get_size(), art.get_size() * 2.0), b).modulate = Color.WHITE if open else Color(0.25, 0.22, 0.3)
		x += 44
	if not r.with_primordial and ModuleRegistry.get_module("companions").active(_pid) != "":
		_text("Seu Primordial está com você, então o pet espera em casa.", Rect2(SIDE, 296, 272, 24), _page, 8)


func rename() -> void:
	if _name != null:
		order("pets.rename", {"pet": chosen, "name": _name.text}, "Nome novo!")


# --- Evoluir


func _growth() -> void:
	var e: Dictionary = _pets.entry(_pid, chosen)
	if e.is_empty():
		_text("Quando você tiver um pet, a evolução dele aparece aqui.", Rect2(24, 60, 590, 40), _page)
		return
	var r: Dictionary = _pets.rules()
	var level := int(e.level)
	_text("%s, nível %d" % [e.name, level], Rect2(16, 48, 320, 20), _page, 16, GOLD)
	for i in r.forms.size():
		var open: bool = i <= int(_pets.top_form(e))
		var x: int = 16 + i * 80
		var b := _button("", Rect2(x, 72, 76, 76), order.bind("pets.look", {"pet": chosen, "form": i}, "Aparência trocada."), i == _pets.form(e))
		b.disabled = not open
		var v := _pet(chosen, Vector2(x + 38, 136), 2.5, 0, i)
		v.modulate = Color.WHITE if open else Color(0.12, 0.1, 0.16)
		_text("%s\nNível %d" % [r.forms[i][1], maxi(1, int(r.forms[i][0]))], Rect2(x, 152, 78, 34), _page, 8)
	var special: Dictionary = _pets.def(chosen).special
	var show := _pet(chosen, Vector2(500, 108), 2.4, 3 if trying > 0.0 else 0)
	if trying > 0.0:
		var f := {"pos": show.position, "left": false, "state": "parado", "since_attack": 10.0, "tired": 0.0, "fx": special.effect, "fx_left": trying}
		show._draw_ghosts(f, _time)
		show.queue_redraw()
	_button("Testar habilidade", Rect2(SIDE + 40, 146, 232, 32), test)
	var steps := [[int(r.improve_level), "Vida, ataque e defesa +%d%%" % int(r.improve_pct)],
		[int(r.double_level), "Golpe duplo a cada %d ataques" % int(r.double_every)], [15, "Evolução visual"],
		[int(r.spec_level), "Especialização"], [int(r.advanced_level), "%s mais forte" % special.name], [int(r.max_level), "Forma máxima"]]
	for i in steps.size():
		_text("%s  Nível %d: %s" % ["ok" if level >= steps[i][0] else "..", steps[i][0], steps[i][1]], Rect2(16, 192 + i * 14, 330, 12), _page, 8,
			Color("8fd66a") if level >= steps[i][0] else Color("a79fb5"))
	_text("Especialização", Rect2(SIDE, 188, 270, 12), _page, 8, GOLD)
	var y := 202
	for id: String in r.specs:
		_button(r.specs[id].name, Rect2(SIDE, y, 110, 30), order.bind("pets.spec", {"pet": chosen, "spec": id}, "%s agora é %s." % [e.name, r.specs[id].name]),
			e.spec == id).disabled = level < int(r.spec_level)
		_text(r.specs[id].text, Rect2(SIDE + 118, y + 5, 156, 24), _page, 8)
		y += 34
	var full := level >= int(r.max_level)
	_button("Treinar", Rect2(16, 288, 130, 40), order.bind("pets.train", {"pet": chosen}, "%s treinou bastante." % e.name)).disabled = full
	_text("Nível máximo." if full else "%d moedas por %d%% do nível.\nVocê tem %d." % [_pets.train_price(e), int(r.train.xp_pct),
		ModuleRegistry.get_module("shops").coins(_pid)], Rect2(156, 296, 190, 28), _page, 8)


## Mostra o especial na sala de treino, sem gastar nada.
func test() -> void:
	trying = 2.0
	message = str(_pets.def(chosen).special.name)
	refresh()


# --- Álbum


func _album() -> void:
	var all := DataRegistry.list_defs("pets")
	var pages := ceili(all.size() / float(ALBUM))
	page = clampi(page, 0, pages - 1)
	for i in mini(ALBUM, all.size() - page * ALBUM):
		var d: Dictionary = all[page * ALBUM + i]
		var corner := Vector2(16 + (i % 5) * 122, 46 + (i / 5) * 132)
		var box := Panel.new()
		box.add_theme_stylebox_override("panel", load("res://assets/ui/janela.tres"))
		box.position = corner
		box.size = Vector2(118, 128)
		_page.add_child(box)
		var mine: bool = _pets.owned(_pid).has(d.id)
		_pet(d.id, corner + Vector2(59, 60), 2.0, 0, 0 if not mine else -1).modulate = Color.WHITE if mine else Color(0.1, 0.08, 0.14)
		_text(d.name if mine else "???", Rect2(corner + Vector2(3, 66), Vector2(116, 12)), _page, 8, Color(RARITY_COLOR[d.rarity]))
		var stop: Dictionary = DataRegistry.get_def("routes", d.stop)
		_text("%s\n%s" % [RARITY[d.rarity], stop.name], Rect2(corner + Vector2(8, 80), Vector2(104, 24)), _page, 8)
		_text("Com você" if mine else ("Missão" if stop.open and not d.how.begins_with("Ainda") else "Em breve"),
			Rect2(corner + Vector2(8, 108), Vector2(104, 12)), _page, 8, Color("8fd66a") if mine else Color("a79fb5"))
	_text("%d de %d espécies" % [_pets.owned(_pid).size(), all.size()], Rect2(16, 320, 300, 12), _page, 8, GOLD)
	_button("Antes", Rect2(430, 314, 64, 34), turn.bind(-1)).disabled = page == 0
	_text("%d/%d" % [page + 1, pages], Rect2(504, 324, 40, 14), _page, 8)
	_button("Mais", Rect2(548, 314, 64, 34), turn.bind(1)).disabled = page == pages - 1


# --- Liga


func _league() -> void:
	var rules := PetLeague.rules()
	_icon(load("res://assets/pets/arena.png"), Rect2(ROOM, Vector2(320, 192))).modulate = Color(0.55, 0.5, 0.6)
	_text(rules.name, Rect2(SIDE, 48, 272, 24), _page, 8, GOLD)
	_text("A arena ainda não abriu. Você já pode montar sua equipe de até %d pets." % int(rules.team_max), Rect2(SIDE, 64, 272, 26), _page, 8)
	var y := 96
	for mode: Array in rules.modes:
		_text(mode[1], Rect2(SIDE, y, 190, 12), _page, 8)
		_text("Aberto" if PetLeague.is_open() else "Em breve", Rect2(556, y, 68, 12), _page, 8, Color("a79fb5"))
		y += 16
	var team: Array = _team()
	for i in team.size():
		_pet(team[i], ROOM + Vector2(110 + i * 50, 118), 2.0, 0)
	_text("Equipe: toque para pôr ou tirar.", Rect2(16, 252, 330, 12), _page, 8)
	var x := 16
	for species: String in _pets.owned(_pid):
		if x > 580:
			break
		_button("", Rect2(x, 268, 48, 48), toggle.bind(species), species in team)
		_pet(species, Vector2(x + 24, 304), 1.5, 0)
		x += 52


func _team() -> Array:
	return ModuleRegistry.get_module("character").sheet(_pid).get("pets", {}).get("team", []).duplicate()


func toggle(species: String) -> void:
	var team := _team()
	if species in team:
		team.erase(species)
	else:
		team.append(species)
	order("pets.team", {"pets": team}, "Equipe guardada.")


# --- Apoio


## Um pet na página. `form` -1 usa a aparência atual dele.
func _pet(species: String, feet: Vector2, zoom: float, row: int, form := -1) -> PetView:
	var v := PetView.create(species, _pets.entry(_pid, species) if form < 0 else {"level": 99, "form": form, "wear": ""}, _page)
	v.position = feet
	v.scale = Vector2(zoom, zoom)
	v.pose(row, _time)
	_views.append([v, row])
	return v


func order(intent: String, payload: Dictionary, done: String) -> void:
	GameSession.request(intent, payload, func(r: Dictionary) -> void:
		message = done if r.ok else ERRORS.get(r.error, "Não deu certo.")
		if r.ok:
			_checkpoint()
		refresh())
