class_name PowerPick
extends Control
## Módulo 09 — os Dois Bolsos do Ratão: dois poderes lado a lado, escolhidos no
## clique, no toque ou nas teclas 1 e 2. Sozinho o jogo espera, com a tela escura;
## em grupo as cartas ficam no alto e o tempo corre.

signal chosen(option: int)

const CARD := Vector2(132, 96)
const GAP := 16.0
const HOLD := 0.25  # o mesmo toque que abriu as cartas não escolhe nenhuma

var picks: Array = []
var alone := true
var _note: Label
var _age := 0.0
var _done := false


static func create(ids: Array, solo: bool) -> PowerPick:
	var out := PowerPick.new()
	out.picks = ids.duplicate()
	out.alone = solo
	return out


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP if alone else MOUSE_FILTER_IGNORE
	if alone:
		var dark := ColorRect.new()
		dark.color = Color(0.08, 0.05, 0.12, 0.6)
		dark.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(dark)
		dark.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var view := get_viewport_rect().size
	var wide := CARD.x * picks.size() + GAP * (picks.size() - 1)
	var left := floorf((view.x - wide) / 2.0)
	var top := floorf(view.y * 0.24) if alone else 44.0
	for i in picks.size():
		var b := MenuKit.button("", Rect2(Vector2(left + i * (CARD.x + GAP), top), CARD), _pick.bind(i), self)
		b.name = "Carta%d" % (i + 1)
		var art := MenuKit.picture(PowerArt.icon(picks[i]), Rect2(CARD.x / 2.0 - 16, 14, 32, 32), b)
		art.mouse_filter = MOUSE_FILTER_IGNORE
		var title := MenuKit.text(RacePowers.def(picks[i]).name, Rect2(6, 52, CARD.x - 12, 18), b, 16, PagePanel.GOLD)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var key := MenuKit.text(str(i + 1), Rect2(8, 6, 16, 18), b, 16)  # no canto: há nome de duas linhas
		key.mouse_filter = MOUSE_FILTER_IGNORE
	_note = MenuKit.text("", Rect2(0, top + CARD.y + 6, view.x, 18), self, 16)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.mouse_filter = MOUSE_FILTER_IGNORE
	refresh(0.0, 0.0)


func refresh(delta: float, left: float) -> void:
	_age += delta
	var how := "Clique, ou aperte 1 ou 2" if Shortcuts.visible() else "Toque no poder que você quer"
	_note.text = how if alone else "%s: %d s" % [how, ceili(left)]


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.is_pressed() or event.is_echo():
		return
	for i in picks.size():
		if event.physical_keycode in [KEY_1 + i, KEY_KP_1 + i] or event.keycode in [KEY_1 + i, KEY_KP_1 + i]:
			get_viewport().set_input_as_handled()
			_pick(i)
			return


func _pick(option: int) -> void:
	if _done or _age < HOLD:
		return
	_done = true
	hide()
	chosen.emit(option)
