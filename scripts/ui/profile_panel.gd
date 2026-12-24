class_name ProfilePanel
extends PagePanel
## Módulo 09 — perfil do aventureiro: a carteira da guilda, os feitos e as últimas
## expedições. Em grupo, mostra também o dos amigos. Só lê a ficha; quem conta é
## AdventurerLog.

const TABS := {"Carteira": 112, "Feitos": 88, "Insígnias": 124, "Viagens": 100}  # nome e largura
const CARD := Vector2(608, 272)
const FALLBACK := "user://perfis"  # quando o aparelho não abre a janela de arquivos
const WAYS := ["down", "right", "up", "left"]

var tab := "Carteira"

var _mine: String = GameSession.local_player_id
var _body: AnimatedSprite2D
var _pet: PetView
var _time := 0.0
var _saving := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	super()


func _process(delta: float) -> void:
	_time += delta
	if is_instance_valid(_body):
		var turn := int(_time / 1.6)
		var step: String = ("walk_" if turn % 2 == 1 else "idle_") + WAYS[int(turn / 2.0) % 4]
		if _body.animation != step:
			_body.play(step)
	if is_instance_valid(_pet):
		_pet.pose(0, _time)


## Os outros jogadores da sala que já têm personagem.
static func partners() -> Array:
	return ModuleRegistry.get_module("network").friends().filter(func(pid: String) -> bool:
		return ModuleRegistry.get_module("character").has_character(pid))


func show_tab(id: String) -> void:
	tab = id
	message = ""
	refresh()


## Passa do próprio perfil para o de cada amigo, um por toque, e volta.
func turn_card() -> void:
	_pid = _next_card()
	message = ""
	refresh()


func _next_card() -> String:
	var all: Array = [_mine] + partners()
	return all[(all.find(_pid) + 1) % all.size()]  # quem saiu da sala volta para o próprio


func _turn_label() -> String:
	var next := _next_card()
	if next == _mine:
		return "Meu perfil"
	return "Do amigo" if partners().size() == 1 else "Ver " + str(ModuleRegistry.get_module("character").sheet(next).identity.name).get_slice(" ", 0).left(9)


func refresh() -> void:
	super()
	var character := ModuleRegistry.get_module("character")
	if not character.has_character(_pid):
		_pid = _mine
	var x := 16.0
	for id: String in TABS:
		_button(id, Rect2(x, 8, TABS[id], 32), show_tab.bind(id), tab == id)
		x += TABS[id] + 4
	if not partners().is_empty():
		_button(_turn_label(), Rect2(x, 8, 82, 32), turn_card, _pid != _mine).name = "Amigo"
	MenuKit.button("Voltar", Rect2(536, 8, 88, 32), close, _page).grab_focus()
	match tab:
		"Carteira":
			var card := _card(_pid)
			card.position = Vector2(16, 48)
			_page.add_child(card)
			_button("Salvar imagem", Rect2(16, 324, 184, 32), save_image).name = "Imagem"
			_text(message, Rect2(212, 330, 412, 24), _page, 8, GOLD)
		"Feitos":
			_feats()
		"Insígnias":
			_insignias()
		"Viagens":
			_trips()


# --- Carteira


## Monta a carteira inteira, solta da página, para servir também à imagem.
func _card(pid: String) -> Panel:
	var character := ModuleRegistry.get_module("character")
	var sheet: Dictionary = character.sheet(pid)
	var identity: Dictionary = sheet.identity
	var chronicle: Dictionary = ModuleRegistry.get_module("combat").chronicle.of(pid)
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", load("res://assets/ui/janela.tres"))
	card.size = CARD
	card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var stage := Panel.new()
	stage.add_theme_stylebox_override("panel", load("res://assets/ui/dialogo.tres"))
	stage.position = Vector2(14, 14)
	stage.size = Vector2(150, 156)
	card.add_child(stage)
	_body = AnimatedSprite2D.new()
	_body.sprite_frames = CharacterSpriteBuilder.build(CharacterComposer.base_sheet(identity))
	_body.scale = Vector2.ONE * 6.0
	_body.position = Vector2(75, 132)
	_body.offset = PlayerView.OFFSET
	stage.add_child(_body)
	_body.play("idle_down")
	var pets := ModuleRegistry.get_module("pets")
	var species: String = pets.active(pid)
	if species != "":
		_pet = PetView.create(species, pets.entry(pid, species), stage)
		_pet.scale = Vector2(2, 2)
		_pet.position = Vector2(124, 142)
		_pet.pose(0, 0.0)

	_line(card, "%s %s" % [identity.name, _name("families", identity.family)], Rect2(178, 14, 304, 20), GOLD)
	var title := Trophies.title_of(pid)
	_text(title if title != "" else "Aventureiro da guilda", Rect2(178, 36, 304, 10), card, 8, MenuKit.SOFT)
	_icon(Crest.of(identity.family, 32), Rect2(530, 10, 64, 64), card)
	var badge := Insignias.worn(sheet, chronicle.feats)
	if badge != "":
		_icon(Insignias.icon(badge, Insignias.level(chronicle.feats, badge)), Rect2(490, 14, 32, 32), card).name = "Insignia"
	var y := 56.0
	var rows := facts(pid, chronicle)
	for i in rows.size():
		var at := Vector2(178 + i % 2 * 210, y + int(i / 2.0) * 34)
		_text(rows[i][0], Rect2(at, Vector2(200, 10)), card, 8, MenuKit.SOFT)
		_line(card, rows[i][1], Rect2(at + Vector2(0, 11), Vector2(204, 18)), MenuKit.CREAM)

	var forge := ModuleRegistry.get_module("forge")
	var x := 14.0
	var slots: Array = ModuleRegistry.get_module("combat").loadout(pid).weapons
	for id: String in slots if slots[0] != slots[1] else slots.slice(0, 1):
		var w: Dictionary = forge.stats(forge.find(pid, id))
		if w.is_empty() or w.id == "punhos":
			continue
		_icon(ForgePanel.weapon_icon(w), Rect2(x, 188, 32, 32), card)
		_text(str(w.name), Rect2(x + 38, 200, 118, 10), card, 8)
		x += 160.0
	if x == 14.0:
		_text("Luta só com os punhos.", Rect2(14, 200, 300, 10), card, 8, MenuKit.SOFT)
	var i := 0
	for id: String in ["trips_done", "bosses", "s_ranks", "play_s"]:
		var at := Vector2(14 + i * 146, 230)
		_line(card, feat_text(id, int(chronicle.feats.get(id, 0))), Rect2(at, Vector2(140, 18)), GOLD)
		_text(DataRegistry.get_def("feats", id).name, Rect2(at + Vector2(0, 20), Vector2(142, 10)), card, 8, MenuKit.SOFT)
		i += 1
	return card


## Linhas da carteira: [nome, valor].
static func facts(pid: String, chronicle: Dictionary) -> Array:
	var sheet: Dictionary = ModuleRegistry.get_module("character").sheet(pid)
	var combat := ModuleRegistry.get_module("combat")
	var pets := ModuleRegistry.get_module("pets")
	var identity: Dictionary = sheet.identity
	var pet: String = pets.active(pid)
	var arm := AdventurerLog.favorite(chronicle)
	return [
		["Personagem", _name("lineages", identity.lineage)],
		["Família %s" % _name("family_rarities", identity.rarity).to_lower(), _name("families", identity.family)],
		["Classe", _name("combat_classes", combat.classes.current(pid), _name("classes", identity["class"]))],
		["Especialização", _name("specs", str(combat.specs.equipped(pid)[0]), "Nenhuma")],
		["Nível", str(int(sheet.progression.level))],
		["Ofício de ferreiro", "Nível %d" % int(sheet.progression.get("smith", {}).get("level", 1))],
		["Arma favorita", _name("weapons", arm, "Ainda não tem")],
		["Pet", str(pets.entry(pid, pet).get("name", _name("pets", pet))) if pet != "" else "Nenhum"],
	]


static func _name(category: String, id: String, missing := "") -> String:
	return str(DataRegistry.get_def(category, id).name) if id != "" and DataRegistry.has_def(category, id) else missing


## Uma linha só: letra grande se couber, pequena se não.
func _line(parent: Control, text: String, rect: Rect2, tint: Color) -> Label:
	var fits := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x <= rect.size.x
	var l := _text(text, rect if fits else Rect2(rect.position + Vector2(0, 5), rect.size), parent, 16 if fits else 8, tint)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size = rect.size
	return l


# --- Feitos e viagens


static func feat_text(id: String, value: int) -> String:
	match DataRegistry.get_def("feats", id).unit:
		"tempo":
			if value >= 3600 and value % 3600 < 60:
				return "%d h" % int(value / 3600.0)
			return "%d h %02d min" % [int(value / 3600.0), int(value / 60.0) % 60] if value >= 3600 else "%d min" % int(value / 60.0)
		"coracoes":
			return "%s cor." % CharacterRules.hearts_text(value)
	return str(value)


func _feats() -> void:
	var feats: Dictionary = ModuleRegistry.get_module("combat").chronicle.of(_pid).feats
	var i := 0
	for def in DataRegistry.list_defs("feats"):
		var at := Vector2(24 + i % 2 * 304, 56 + int(i / 2.0) * 34)
		_text(def.name, Rect2(at + Vector2(0, 5), Vector2(160, 10)), _page, 8)
		var value := _line(_page, feat_text(def.id, int(feats.get(def.id, 0))), Rect2(at + Vector2(160, 0), Vector2(120, 18)), GOLD)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var rule := ColorRect.new()
		rule.color = Color(1, 1, 1, 0.08)
		rule.position = at + Vector2(0, 24)
		rule.size = Vector2(280, 1)
		_page.add_child(rule)
		i += 1
	_text("Quem já jogava antes do perfil começa com as expedições e as armas que tinha. O resto conta a partir dele.",
		Rect2(24, 334, 592, 10), _page, 8, MenuKit.SOFT)


## Bronze, prata e ouro de cada feito. Tocar numa sua a põe na carteira ou a tira.
func _insignias() -> void:
	var sheet: Dictionary = ModuleRegistry.get_module("character").sheet(_pid)
	var feats: Dictionary = ModuleRegistry.get_module("combat").chronicle.of(_pid).feats
	var worn := Insignias.worn(sheet, feats)
	var i := 0
	for def in DataRegistry.list_defs("insignias"):
		var grade := Insignias.level(feats, def.id)
		var at := Vector2(16 + i % 2 * 306, 46 + int(i / 2.0) * 40)
		if grade > 0 and _pid == _mine:
			_button("", Rect2(at, Vector2(302, 38)), _wear.bind("" if worn == def.id else def.id), worn == def.id).name = def.id
		var icon := _icon(Insignias.icon(def.id, grade), Rect2(at + Vector2(6, 3), Vector2(32, 32)))
		icon.modulate = Color.WHITE if grade > 0 else Color(0.3, 0.28, 0.36)
		_text(def.name, Rect2(at + Vector2(46, 6), Vector2(180, 10)), _page, 8, GOLD if grade > 0 else MenuKit.SOFT)
		var goal := int(def.goals[mini(grade, def.goals.size() - 1)])
		var value := feat_text(def.feat, int(feats.get(def.feat, 0)))
		var note: String = value if grade == def.goals.size() else "%s de %s" % [value, feat_text(def.feat, goal)]
		_text("%s: %s" % [DataRegistry.get_def("feats", def.feat).name, note], Rect2(at + Vector2(46, 21), Vector2(254, 10)), _page, 8, MenuKit.SOFT)
		if grade > 0:
			_text(Insignias.LEVELS[grade - 1], Rect2(at + Vector2(226, 6), Vector2(68, 10)), _page, 8).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		i += 1
	_text(message if message != "" else "Toque em uma insígnia sua para mostrar na carteira." if _pid == _mine else "Insígnias de %s." % ModuleRegistry.get_module("character").sheet(_pid).identity.name,
		Rect2(16, 334, 608, 10), _page, 8, MenuKit.SOFT)


func _wear(id: String) -> void:
	GameSession.request("world.insignia", {"id": id}, func(result: Dictionary) -> void:
		if not is_inside_tree():
			return
		message = "" if result.get("ok") == true else "Essa insígnia ainda não é sua."
		_checkpoint()
		refresh())


func _trips() -> void:
	var trips: Array = ModuleRegistry.get_module("combat").chronicle.of(_pid).trips
	if trips.is_empty():
		_text("Nenhuma expedição por aqui ainda.", Rect2(24, 60, 592, 20), _page)
		return
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(16, 48)
	scroll.size = Vector2(612, 304)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page.add_child(scroll)
	var list := Control.new()
	list.mouse_filter = Control.MOUSE_FILTER_PASS  # a roda do mouse chega à lista
	list.custom_minimum_size = Vector2(596, trips.size() * 38)
	scroll.add_child(list)
	for i in trips.size():
		_trip_row(list, trips[i], i * 38.0)


func _trip_row(list: Control, trip: Dictionary, y: float) -> void:
	var done: bool = trip.get("done") == true
	_line(list, _name("expeditions", str(trip.get("id", "")), "Expedição"), Rect2(8, y + 2, 300, 18), MenuKit.CREAM if done else MenuKit.SOFT)
	var mode := DungeonDifficulty.of(str(trip.get("mode", "")))
	var notes := PackedStringArray()
	if mode.id != "":
		notes.append(mode.title)
	var party := int(trip.get("party", 1))
	notes.append("Sozinho" if party < 2 else "Em dupla" if party == 2 else "Grupo de %d" % party)
	notes.append(MenuKit.clock(float(trip.get("time", 0))))
	var day := Time.get_date_dict_from_unix_time(int(trip.get("at", 0)) + int(Time.get_time_zone_from_system().bias) * 60)
	notes.append("%02d/%02d/%d" % [day.day, day.month, day.year])
	_text("   ".join(notes), Rect2(8, y + 22, 420, 10), list, 8, MenuKit.SOFT)
	var result := "Rank %s" % trip.get("rank", "D") if done else "Andar %d de %d" % [int(trip.get("floor", 1)), int(trip.get("floors", 1))]
	_line(list, result, Rect2(430, y + 2, 160, 18), GOLD if done else MenuKit.SOFT).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if done:
		_text("+%d moedas" % int(trip.get("coins", 0)), Rect2(430, y + 22, 160, 10), list, 8).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


# --- Imagem


## A carteira em PNG, sem os botões, ou na tela inteira no iPhone.
func save_image() -> void:
	if _saving:
		return
	_saving = true
	var image: Image = await picture()
	_saving = false
	if not is_inside_tree():
		return
	if image == null:
		_tell("Não deu para montar a imagem.")
		return
	var file := "perfil_%s.png" % str(ModuleRegistry.get_module("character").sheet(_pid).identity.name).validate_filename().replace(" ", "_")
	ImageSaver.save(self, image, "Salvar imagem do perfil", file, FALLBACK, func(ok: bool, where: String) -> void:
		if is_inside_tree():
			_tell(where if ok else "Não deu para gravar nesse lugar."))


## A carteira desenhada fora da tela; null sem placa de vídeo.
func picture() -> Image:
	var body := _body
	var pet := _pet
	var card := _card(_pid)
	_body = body  # a carteira da tela continua se mexendo
	_pet = pet
	return await ImageSaver.render(self, card, Vector2i(CARD))


func _tell(text: String) -> void:
	message = text
	refresh()
