class_name PowersPage
extends Control
## Módulo 09 — aba Poderes da bolsa: os espaços Passiva, Especial e Expansão de
## Domínio e as opções de cada um. Só o Personalizável troca, e o anfitrião confere.
## O domínio acompanha o especial: por isso, escolher um domínio equipa também o
## especial do mesmo personagem.

const SLOTS := ["passiva", "especial", "dominio"]
const KEYS := {"passiva": "passive", "especial": "power"}
const EQUIPPED := "Poder equipado! Você pode trocá-lo aqui."
const ERRORS := {"not_in_city": "Só dá para trocar na vila ou no salão.", "locked": "Você ainda não liberou esse poder.",
	"not_custom": "Só o Personalizável troca de poderes."}
const CHOOSE := "Escolha um e toque em Equipar."
const GO := "Equipado! Feche a bolsa e use na luta."
const DIM := Color(0.35, 0.35, 0.4)

## Espaço aberto e personagem marcado na lista.
var slot := "passiva"
var picked := ""
## true durante o tutorial do primeiro poder.
var lesson := false

var _panel: InventoryPanel
var _glow: ReferenceRect
var _time := 0.0
var _pid: String = GameSession.local_player_id
var _character: GameModule = ModuleRegistry.get_module("character")
var _quests: GameModule = ModuleRegistry.get_module("quests")
var _seen := ""
var _saving_upgrade := false


static func create(panel: InventoryPanel, open_slot: String, is_lesson: bool) -> PowersPage:
	var page := PowersPage.new()
	page._panel = panel
	page.slot = open_slot
	page.lesson = is_lesson
	page.size = PagePanel.SCREEN
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page._draw_page()
	return page


## O espaço que o tutorial destaca: o que acabou de ser preenchido.
static func filled_slot(pid: String) -> String:
	return "passiva" if not ModuleRegistry.get_module("character").passive(pid).is_empty() else "especial"


## Dono do que está em um espaço, ou "" se ele está vazio.
static func owner_in(pid: String, of_slot: String) -> String:
	var character := ModuleRegistry.get_module("character")
	if of_slot == "passiva":
		return Unlocks.owner_of("passive", character.passive(pid).get("id", ""))
	if of_slot == "dominio" and ModuleRegistry.get_module("quests").domain_of(pid) == "":
		return ""
	return Unlocks.owner_of("power", character.power(pid))


## Nome, texto e ícone da opção de um personagem para um espaço.
static func option(lineage: String, of_slot: String, weak := false) -> Dictionary:
	var l := DataRegistry.get_def("lineages", lineage)
	match of_slot:
		"passiva":
			var passive := DataRegistry.get_def("passives", l.passive)
			return {"name": passive.name, "text": passive.text, "icon": PowerArt.passive_icon(l.passive)}
		"especial":
			var power := RacePowers.def(l.power, weak)
			return {"name": power.name, "text": power.text, "icon": PowerArt.icon(l.power)}
	var domain := Unlocks.domain_for(lineage)
	return {"name": domain_name(domain), "icon": PowerArt.icon(l.power) if domain != "" else null,
		"text": "Funciona junto com o especial %s. Lutando em uma masmorra, encha a barra e abra a Expansão, a partir do nível %d." % [DataRegistry.get_def("powers", l.power).name, Unlocks.DOMAIN_LEVEL]
			if domain != "" else "A Expansão de Domínio de %s ainda não existe no jogo." % l.name}


## Missão em que este passo é ganho, ou "Em breve" se ela ainda não existe.
static func mission_text(lineage: String, step: String) -> String:
	var l := DataRegistry.get_def("lineages", lineage)
	for quest in DataRegistry.list_defs("quests"):
		if quest.get("unlock", {}) == {"character": lineage, "step": step}:
			return "Missão %d de %s" % [Unlocks.STEPS.find(step) + 1, l.name]
	return "Em breve"


## O que falta para o especial: a versão base e, depois dela, a melhoria. "" sem nada.
static func upgrade_text(pid: String, lineage: String) -> String:
	var power: String = DataRegistry.get_def("lineages", lineage).power
	if Unlocks.is_weak(ModuleRegistry.get_module("character").sheet(pid), power):
		var base := RacePowers.def(power)
		return "\nVersão base: %s. %s\n%s." % [base.name, base.text, mission_text(lineage, "especial")]
	var better: Dictionary = DataRegistry.get_def("powers", power).get("upgrade", {})
	if not DataRegistry.has_def("quests", better.get("quest", "")):
		return ""  # a missão que dá a melhoria ainda não entrou
	if ModuleRegistry.get_module("quests").improved(pid, power):
		return "\nMelhoria: %s. %s" % [better.name, better.text]
	return "\nMelhoria: missão %s." % DataRegistry.get_def("quests", better.quest).name


static func domain_name(domain: String) -> String:
	var names: Dictionary = (load("res://scripts/combat/scrap_domain.gd") as GDScript).get_script_constant_map().NAMES
	return str(names.get(domain, "Ainda não existe")).replace("\n", " ")


func _process(delta: float) -> void:
	_time += delta
	if _glow != null:
		_glow.modulate.a = 0.55 + 0.45 * sin(_time * 6.0)
	if _state() != _seen:  # a ficha do amigo chega do anfitrião depois do pedido
		_draw_page()


func _state() -> String:
	var s: Dictionary = _character.sheet(_pid)
	var identity: Dictionary = s.get("identity", {})
	var power: String = DataRegistry.get_def("lineages", picked).get("power", "") if identity.get("custom", false) else _character.power(_pid)
	return str([identity.get("passive"), identity.get("power"), Unlocks.of(s).get("rewards"),
		_character.can_swap(_pid), _quests.improved(_pid, power), Unlocks.upgrade_on(s, power)])


func open(id: String) -> void:
	slot = id
	picked = ""
	_panel.message = ""
	_draw_page()


func pick(lineage: String) -> void:
	picked = lineage
	_panel.message = ""
	_draw_page()


func _draw_page() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_glow = null
	var custom: bool = _character.sheet(_pid).get("identity", {}).get("custom", false)
	for i in SLOTS.size():
		_draw_slot(SLOTS[i], 48 + i * 78)
	var note := "As versões fracas dos especiais são livres. Nas missões de cada personagem você ganha a passiva, o especial base, a Expansão, o próprio personagem e, por último, a melhoria."
	if Unlocks.lending:
		note = "Por enquanto, está tudo livre: passivas, especiais e as Expansões que já existem. Escolher uma Expansão equipa também o especial dela."
	_panel._text(note if custom else "%s usa os próprios poderes. Só o Personalizável pode trocar." % _character.lineage(_pid).get("name", ""),
		Rect2(16, 286, 204, 64), self, 8)
	if custom:
		_draw_options()
	else:
		_draw_own()
	_seen = _state()


func _weak(lineage: String) -> bool:
	return Unlocks.is_weak(_character.sheet(_pid), DataRegistry.get_def("lineages", lineage).power)


func _draw_slot(id: String, y: float) -> void:
	var owner := owner_in(_pid, id)
	var b := _panel._button("", Rect2(16, y, 204, 72), open.bind(id), id == slot, self)
	b.name = "Espaco_" + id
	_panel._text(Unlocks.NAMES[id], Rect2(10, 6, 188, 12), b, 8, PagePanel.GOLD)
	if owner == "":
		_panel._text("Vazio", Rect2(52, 30, 146, 20), b, 16, Color("b9a9cf"))
	else:
		var o := option(owner, id, _weak(owner))
		_panel._icon(o.icon, Rect2(10, 26, 32, 32), b)
		_panel._text(o.name, Rect2(52, 24, 146, 42), b, 16 if str(o.name).length() < 13 else 8)
	if lesson and id == slot:
		_glow = ReferenceRect.new()
		_glow.name = "Destaque"
		_glow.border_color = Color.WHITE
		_glow.border_width = 3.0
		_glow.editor_only = false
		_glow.size = Vector2(212, 80)
		_glow.position = Vector2(-4, -4)
		_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(_glow)


## Personagens fixos: só o texto do que está no espaço.
func _draw_own() -> void:
	var owner := owner_in(_pid, slot)
	if owner == "":
		_panel._text("Nenhuma Expansão de Domínio ainda. O Mestre das Expansões ensina a de quem já tem uma no jogo.",
			Rect2(236, 56, 388, 60), self, 16)
		return
	var o := option(owner, slot)
	_panel._text(o.name, Rect2(236, 52, 388, 20), self, 16, PagePanel.GOLD)
	_panel._text(o.text + (upgrade_text(_pid, owner) if slot == "especial" else ""), Rect2(236, 80, 388, 170), self, 16)
	if slot == "especial":
		_draw_upgrade(owner, Rect2(236, 264, 208, 40))
		_panel._text(_panel.message, Rect2(236, 309, 388, 22), self, 8, PagePanel.GOLD)


func _draw_options() -> void:
	var sheet: Dictionary = _character.sheet(_pid)
	var owner := owner_in(_pid, slot)
	if picked == "":
		picked = owner if owner != "" else str(DataRegistry.list_ids("lineages")[0])
	var y := 48
	for l in DataRegistry.list_defs("lineages"):
		var free := Unlocks.is_free(sheet, l.id, slot)
		var o := option(l.id, slot, _weak(l.id))
		var b := _panel._button("", Rect2(228, y, 396, 23), pick.bind(l.id), l.id == picked, self)
		b.name = "Opcao_" + str(l.id)
		if o.icon != null:
			_panel._icon(o.icon, Rect2(6, 2, 22, 22), b).modulate = Color.WHITE if free else DIM
		_panel._text(o.name, Rect2(36, 6, 186, 12), b, 8, Color("f4e7c9") if free else Color("8d7fa3"))
		var state := "Em uso" if l.id == owner else (("Versão fraca" if slot == "especial" and _weak(l.id) else "Liberado") if free else mission_text(l.id, slot))
		if not free and Unlocks.is_prize(l.id):
			state = "Prêmio de chefe"
		elif not free and slot == "dominio" and Unlocks.domain_for(l.id) == "":
			state = "Ainda não existe"
		_panel._text(state, Rect2(224, 6, 168, 12), b, 8, InventoryPanel.FRESH if l.id == owner else (PagePanel.GOLD if free else Color("8d7fa3")))
		y += 24
	var chosen := option(picked, slot, _weak(picked))
	var description := ScrollContainer.new()
	description.position = Vector2(228, y + 3)
	description.size = Vector2(396, 290 - y)
	description.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(description)
	var details := _panel._text(chosen.text + (upgrade_text(_pid, picked) if slot == "especial" else ""),
		Rect2(Vector2.ZERO, description.size), description, 8)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var free := Unlocks.is_free(sheet, picked, slot)
	var note := _panel.message
	var must: bool = _character.must_swap(_pid)
	if note == "" and lesson:
		note = CHOOSE if must else EQUIPPED
	_panel._text(note, Rect2(228, 294, 396, 18), self, 8, PagePanel.GOLD)
	if slot == "especial":
		_draw_upgrade(picked, Rect2(228, 314, 208, 38))
	var there: bool = _character.can_swap(_pid)
	var b := _panel._button("Equipar" if there or note == GO else "Só na vila", Rect2(504, 314, 120, 38), equip, false, self)
	b.name = "Equipar"
	# Na aula, ficar com o que já está em uso também é uma escolha.
	b.disabled = not free or (picked == owner and not (must and slot == "especial")) or not there or (slot == "dominio" and Unlocks.domain_for(picked) == "")


func _draw_upgrade(lineage: String, rect: Rect2) -> void:
	var power: String = DataRegistry.get_def("lineages", lineage).power
	if not _quests.improved(_pid, power):
		return
	var enabled: bool = _quests.upgrade_enabled(_pid, power)
	var label := "Melhoria: ligada" if enabled else "Melhoria: desligada"
	var button := MenuKit.button(label, rect, _toggle_upgrade.bind(power, not enabled), self, null, enabled)
	button.name = "AlternarMelhoria"
	button.disabled = _saving_upgrade


func _toggle_upgrade(power: String, enabled: bool) -> void:
	if _saving_upgrade:
		return
	_saving_upgrade = true
	_draw_page()
	GameSession.request("quests.set_upgrade", {"power": power, "enabled": enabled}, func(r: Dictionary) -> void:
		if not is_instance_valid(_panel) or not is_inside_tree():
			return
		_saving_upgrade = false
		_panel.message = "Vale no próximo uso do especial." if r.ok else "Não deu para alterar a melhoria."
		_draw_page()
		var button := get_node_or_null("AlternarMelhoria") as Button
		if button != null:
			button.grab_focus())


func equip() -> void:
	var key: String = KEYS.get(slot, "power")
	var taught: bool = _character.must_swap(_pid) and slot == "especial"
	GameSession.request("character.set_build", {key: DataRegistry.get_def("lineages", picked)[key]}, func(r: Dictionary) -> void:
		if not is_instance_valid(_panel) or not is_inside_tree():
			return
		lesson = false
		_panel.message = (GO if taught else "Pronto!") if r.ok else ERRORS.get(r.error, "Não deu certo.")
		if r.ok:
			_panel._checkpoint()
		_draw_page())
