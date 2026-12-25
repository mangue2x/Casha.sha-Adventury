extends RefCounted

const SPEECH := "Com esse tesouro,\neu invoco o INFERNO!"  # só o Taroba fala na entrada
const HERO := 113.0  # meia faixa e o personagem crescido, até os pés

var _domain_button: Button
var _meter: DomainMeter
var _domain_title: Label   # a disputa e a fala do Taroba
var _banner: DomainBanner
var _low := false          # o dono está no alto da tela: a faixa vai para baixo
var _title_y := 134.0
var _combat: GameModule
var _pid: String
var _busy: Callable
var _toast: Callable


func install(hud: CanvasLayer, plaque: StyleBox, combat: GameModule, pid: String, busy: Callable, notify_player: Callable) -> void:
	_combat = combat
	_pid = pid
	_busy = busy
	_toast = notify_player
	_domain_button = Button.new()
	_domain_button.size = DomainMeter.SIZE
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		_domain_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_domain_button.focus_mode = Control.FOCUS_NONE
	_domain_button.pressed.connect(activate)
	_domain_button.visible = false
	hud.add_child(_domain_button)
	_meter = DomainMeter.new()
	_domain_button.add_child(_meter)
	_domain_title = MapArt.label("", hud, Rect2(0, 0, 288, 24), 16, Color("cafe86"))
	_domain_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_domain_title.add_theme_stylebox_override("normal", plaque)
	_domain_title.hide()
	_banner = DomainBanner.new()
	hud.add_child(_banner)
	# Na entrada ninguém joga: a faixa e a fala passam por cima dos botões.
	_banner.z_index = 30
	_domain_title.z_index = 31


func available() -> bool:
	return _domain_button.visible and not _busy.call()


func activate() -> void:
	if not available():
		return
	var d = _combat.domain
	var payload := {}
	if d.clash > 0:
		payload["round"] = d.round_id
	elif d.owner == _pid or d.intro > 0:
		return
	elif d.players.get(_pid, {}).get("cool", 0) > 0:
		_toast.call("Aguarde a recarga do domínio.")
		return
	elif d.players.get(_pid, {}).get("charge", 0) < 100:
		_toast.call("Cause ou receba dano para carregar o domínio.")
		return
	var result := GameSession.submit_intent("combat.domain", payload)
	if not result.ok:
		_toast.call("Ative numa sala de masmorra com inimigos.")


func refresh(shown: bool, dungeon: bool, camera: Camera2D, zoom: float, world: GameModule) -> void:
	var d = _combat.domain
	var info: Dictionary = d.players.get(_pid, {})
	_domain_button.visible = shown and dungeon and not info.is_empty() and not _combat.player(_pid).get("down", true)
	var own: String = d.kind(d.owner)
	_domain_title.visible = shown and ((d.intro > 0 and own == "taroba") or d.clash > 0)
	_banner.refresh(own, d.NAMES.get(own, ""), DomainScene.band(d.intro) if shown else 0.0)
	camera.zoom = Vector2.ONE * (zoom + (0.18 * sin(d.intro * PI / 2.0) if d.intro > 0 else 0.0))
	if _banner.visible:
		var view := _banner.get_viewport_rect().size
		if _banner.part < 0.5 and d.intro > 1.0:
			var foot: Vector2 = world.actor(d.owner).get("position", camera.position)
			_low = view.y / 2.0 + (foot.y - camera.get_screen_center_position().y) * camera.zoom.y < view.y * 0.17 + HERO
		_banner.size.x = view.x
		_banner.position.y = roundf(view.y * (0.8 if _low else 0.17))
	if _domain_title.visible:
		# A fala fica do outro lado do personagem, longe da faixa.
		_domain_title.position.y = _title_y + ((-120.0 if _low else 84.0) if d.clash <= 0 else 0.0)
		_domain_title.add_theme_color_override("font_color", DomainScene.colors(own).light if d.clash <= 0 else Color("cafe86"))
		_domain_title.text = SPEECH if d.clash <= 0 else "Disputa! %d%% / %d%%" % [roundi(d.defender_percent()), 100 - roundi(d.defender_percent())]
	if not _domain_button.visible:
		return
	_meter.key = Shortcuts.label("domain") if Shortcuts.visible() else ""
	_meter.pressed = _domain_button.button_pressed
	_meter.refresh(state(d, info), _domain_button.get_process_delta_time())


## O que o medalhão e a barra mostram agora.
func state(d: RefCounted, info: Dictionary) -> Dictionary:
	var out := {"kind": info.get("kind", "mendigo"), "title": "Domínio", "note": "%d%%" % floori(info.charge),
		"part": float(info.charge) / 100.0, "seconds": 0, "ready": false, "hot": false, "dim": false}
	if d.clash > 0:
		out.merge({"title": "Toque!", "note": "%d s" % ceili(d.clash), "part": d.clash / 5.0, "hot": true}, true)
	elif d.owner == _pid:
		out.merge({"note": "Ativando" if d.intro > 0 else "%d s" % ceili(d.left), "part": 1.0 if d.intro > 0 else d.left / 60.0, "hot": true}, true)
	elif info.fatigue > 0:
		out.merge({"title": "Fadiga", "seconds": ceili(info.fatigue), "dim": true}, true)
	elif info.cool > 0:
		out.merge({"title": "Recarga", "seconds": ceili(info.cool), "dim": true}, true)
	elif info.charge >= 100:
		out.merge({"title": "Disputar!" if d.owner != "" else "Domínio", "note": "Pronto!", "ready": true}, true)
	return out


func layout(view: Vector2, margin: Vector4) -> void:
	_domain_button.position = Vector2(view.x - margin.z - 274, margin.y + Minimap.BELOW_POTIONS)
	_title_y = margin.y + 134
	_domain_title.position = Vector2((view.x - 288) * 0.5, _title_y)
