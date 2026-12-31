class_name QuestRewardCard
extends PanelContainer
## Entregas do anfitrião, mostradas em ordem quando a conversa acaba.

const FADE_IN := 0.28
const FADE_OUT := 0.30
const WIDTH := 344.0
const Alchemy := preload("res://scripts/alchemy/alchemy_module.gd")

var _pending: Array[Dictionary] = []
var _elapsed := 0.0
var _duration := 0.0
var _icon: TextureRect
var _heading: Label
var _title: Label
var _details: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_theme_stylebox_override("panel", SpeechBox.style)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	_icon = TextureRect.new()
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.custom_minimum_size = Vector2(36, 36)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(_icon)
	var copy := VBoxContainer.new()
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 3)
	row.add_child(copy)
	_heading = Label.new()
	_title = Label.new()
	_details = Label.new()
	for label: Label in [_heading, _title, _details]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_override("font", MenuKit.FONT)
		label.add_theme_font_size_override("font_size", MenuKit.MEDIUM)
		copy.add_child(label)
	_heading.add_theme_color_override("font_color", MenuKit.GOLD)
	_title.add_theme_color_override("font_color", MenuKit.CREAM)
	_details.add_theme_color_override("font_color", MenuKit.SOFT)
	hide()


func enqueue(reward: Dictionary) -> void:
	_pending.append(reward)


func tick(delta: float, view: Vector2, blocked: bool) -> void:
	if blocked:
		hide()
		return
	if _elapsed >= _duration:
		if _pending.is_empty():
			hide()
			return
		_open(_pending.pop_front())
	_elapsed += delta
	var margin := SafeArea.margins(view)
	var width := minf(WIDTH, view.x - margin.x - margin.z - 24.0)
	custom_minimum_size.x = width
	size = Vector2(width, 0.0)  # a altura segue o texto, que só quebra a linha certa depois da largura
	var enter := smoothstep(0.0, FADE_IN, _elapsed)
	var leave := smoothstep(_duration - FADE_OUT, _duration, _elapsed)
	modulate.a = enter * (1.0 - leave)
	_icon.pivot_offset = _icon.size * 0.5
	_icon.scale = Vector2.ONE * (0.8 + 0.2 * enter)
	position = Vector2(margin.x + (view.x - margin.x - margin.z - size.x) * 0.5,
		margin.y + 30.0 - (1.0 - enter) * 14.0 - leave * 8.0).round()
	show()


func _open(reward: Dictionary) -> void:
	var quest := DataRegistry.get_def("quests", reward.get("quest", ""))
	var done: bool = reward.get("done", false)
	var unlocked: Array = reward.get("unlocks", [])
	var items: Dictionary = reward.get("items", {})
	var lines := PackedStringArray()
	var art: Texture2D
	var featured := false
	_heading.text = "Missão concluída" if done else ("Personagem liberado" if quest.is_empty() else "Você recebeu")
	_title.text = quest.get("name", "")
	for entry: Array in unlocked:
		var lineage := DataRegistry.get_def("lineages", entry[0])
		var step: String = entry[1]
		if step == "personagem":
			_heading.text = "Personagem liberado"
			_title.text = lineage.name
			lines.append("Disponível para escolher em Nova Aventura.")
			art = PowerArt.icon(lineage.power)
			featured = true
		elif step != "dominio" or Unlocks.domain_for(entry[0]) != "":
			var option := PowersPage.option(entry[0], step)
			if featured:
				lines.append("%s: %s" % [Unlocks.NAMES[step], option.name])
			else:
				_heading.text = {"passiva": "Passiva liberada", "especial": "Especial liberado", "dominio": "Expansão liberada"}[step]
				_title.text = option.name
				art = option.icon
				featured = true
			lines.append(option.text)
	if done and quest.has("improves"):
		var power := DataRegistry.get_def("powers", quest.improves)
		_heading.text = "Melhoria liberada"
		_title.text = power.upgrade.name
		lines.append(power.upgrade.text)
		lines.append("Você pode desligar ou ligar na aba Poderes.")
		art = PowerArt.icon(quest.improves)
		featured = true
	if done and quest.get("id") == WeaponMoves.LESSON:
		lines.append("Técnica liberada: Tapa da Mulesta")
	var items_text := PackedStringArray()
	for id: String in items:
		items_text.append("%d× %s" % [items[id], Alchemy.item_def(id).get("name", id)])
		if art == null:
			art = Alchemy.item_icon(id)
	if not items_text.is_empty():
		if not done and items.size() == 1:
			_title.text = items_text[0]
			featured = true
			var id: String = items.keys()[0]
			if Alchemy.item_kind(id) == "seals":
				var effect := BoraPanel.short_effect(Seals.def(id))
				if effect != "":
					lines.append(effect)
		else:
			lines.append(" · ".join(items_text))
	if done:
		lines.append_array(_other_rewards(quest))
	if featured and not quest.is_empty():
		lines.append(quest.name)
	_icon.texture = art if art != null else CharacterComposer.npc_portrait(quest.get("giver", ""))
	_icon.visible = _icon.texture != null
	_title.visible = not _title.text.is_empty()
	_details.text = "\n".join(lines)
	_details.visible = not lines.is_empty()
	_elapsed = 0.0
	_duration = clampf(2.5 + _details.text.length() * 0.027, 3.0, 10.0)


func _other_rewards(quest: Dictionary) -> PackedStringArray:
	var lines := PackedStringArray()
	var rewards: Dictionary = quest.rewards
	if rewards.has("pet"):
		lines.append("Companheiro: " + str(DataRegistry.get_def("pets", rewards.pet).name))
	for recipe: String in rewards.get("recipes", []):
		lines.append("Receita: " + str(DataRegistry.get_def("recipes", recipe).name))
	for trophy: String in Trophies.of_quest(quest.id):
		lines.append("Troféu: " + str(DataRegistry.get_def("trophies", trophy).name))
	if rewards.has("rarity"):
		lines.append("Forja: " + str(DataRegistry.get_def("forge_rarities", rewards.rarity).name))
	var totals := PackedStringArray()
	if int(rewards.get("coins", 0)) > 0:
		totals.append("+%d moedas" % int(rewards.coins))
	if int(rewards.xp) > 0:
		totals.append("+%d XP" % int(rewards.xp))
	if not totals.is_empty():
		lines.append(" · ".join(totals))
	return lines
