extends "res://tests/transicoes.gd"
## Inferno Baiano em dois jogos ligados de verdade, cada um com a sua pasta de saves.
##   CASHA_PORTA=24701 godot --headless --path . res://tests/inferno_rede.tscn -- --papel=anfitriao --caso=completo --diario=/a.jsonl
##   CASHA_PORTA=24701 godot ... --papel=amigo --caso=completo --diario=/b.jsonl
##   ... --papel=sozinho --caso=completo, sem rede
## --caso=completo: as cinco ondas, a Sentença Final e as explosões, em tempo real.
## --caso=disputa: defesa no aviso, troca de dono no aviso, queda do dono e fim antecipado.
## Com --quadros=/pasta (sem --headless) guarda as cenas da chuva e da Sentença.
## Cada lado anota só o que muda na tela dele.

const SCENES := [[8.4, 11.2], [57.6, 60.0]]
const TAIL := 1.6

var _case := "completo"
var _log: FileAccess
var _folder := ""
var _frames: Array = []
var _seen := ""
var _defeats := {}
var _guard := false
var _next_shot := 0.0
var _tail := 0.0
var _hp := {}


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--caso="):
			_case = arg.trim_prefix("--caso=")
		elif arg.begins_with("--quadros="):
			_folder = arg.trim_prefix("--quadros=")
		elif arg.begins_with("--diario=") and get_parent() == get_tree().root and get_tree().current_scene != self:
			_log = FileAccess.open(arg.trim_prefix("--diario="), FileAccess.WRITE)
	if _log != null:
		get_tree().process_frame.connect(_watch)
		EventBus.entity_defeated.connect(func(id: String, _by: String) -> void: _defeats[id] = int(_defeats.get(id, 0)) + 1)
	super()


func _view() -> Node2D:
	var view: Variant = _scene().get("_inferno_view") if _scene() != null else null
	return view if is_instance_valid(view) else null


func _time() -> float:
	return _combat.domain.DURATION - _combat.domain.left if _combat.domain.left > 0.0 else 0.0


## Uma falha já basta: não espera o resto do roteiro.
func _check(ok: bool, text: String) -> void:
	super(ok, text)
	if not ok and is_processing():
		_finish()


func _note(what: String, more := {}) -> void:
	_log.store_line(JSON.stringify({"t": Time.get_unix_time_from_system(), "o_que": what, "seg": snappedf(_time(), 0.001)}.merged(more)))
	_log.flush()


func _watch() -> void:
	var d = _combat.domain
	if _guard and GameSession.is_authority():
		for pid: String in _world.player_ids():
			if not _combat.player(pid).is_empty():
				_combat.player(pid).grace = 9.0  # ninguém cai durante a medição
	var fire = d.inferno
	var kinds := {}
	for impact: Dictionary in fire.impacts:
		kinds[impact.kind] = int(kinds.get(impact.kind, 0)) + 1
	var final: bool = not fire.warnings.is_empty() and fire.warnings[0].final
	var now := {"dono": "" if d.owner == "" else ("eu" if d.owner == _pid else "outro"), "disputa": d.clash > 0.0,
		"avisos": fire.warnings.size(), "final": final, "impactos": kinds}
	if str(now) != _seen:
		_seen = str(now)
		var view := _view()
		_note("estado", now.merged({"desenho": view != null and view.visible, "aliados": fire.allies.size(),
			"espada": d.has_sword(_pid), "vidas": _lives()}))
	if d.clash > 0.0 and not fire.warnings.is_empty() and _view() != null:
		_hp["pausa"] = _hp.get("pausa", [])
		_hp.pausa.append(_view()._warned())
	_shoot()


func _lives() -> Dictionary:
	var out := {}
	for id: String in _combat.enemies:
		out[id] = _combat.enemies[id].hp
	return out


func _shoot() -> void:
	if _folder == "" or _view() == null:
		return
	var time := _time()
	var on := SCENES.any(func(s: Array) -> bool: return time >= s[0] and time <= s[1])
	if _combat.domain.owner == "" and _tail > 0.0:
		_tail -= get_process_delta_time()
		on = true
	elif time > 59.0:
		_tail = TAIL
	if not on or Time.get_ticks_msec() < _next_shot:
		return
	_scene()._hud.hide()
	_next_shot = Time.get_ticks_msec() + 45.0
	var part := 1 if time > 50.0 or _combat.domain.owner == "" else 0
	_frames.append([part, Time.get_ticks_msec(), get_viewport().get_texture().get_image()])


func _save_frames() -> void:
	var list := FileAccess.open(_folder + "/quadros.txt", FileAccess.WRITE) if _folder != "" else null
	for i in _frames.size():
		_frames[i][2].save_png("%s/q%03d.png" % [_folder, i])
		list.store_line("%d %d" % [_frames[i][0], _frames[i][1]])


# --- Anfitrião


func _play_anfitriao() -> void:
	_scene().create_campaign()
	await _settled("nova aventura")
	var cid: String = ModuleRegistry.get_module("save").campaign.campaign_id
	await _create("taroba", "Zefa")
	_scene().host_room(cid)
	await _settled("sala aberta")
	_go_through_portal()
	await _settled("vila")
	if _scene().inventory != null:
		_scene().inventory.close()
	await _until(func() -> bool: return _world.player_ids().size() == 2, "amigo entrou no mundo")
	await _wait(1.0)
	_world.travel_to("masmorra")
	await _settled("masmorra")
	await _until(func() -> bool: return _world.player_ids().size() == 2, "amigo na masmorra")
	await _wait(0.5)
	_guard = true
	await call("_host_" + _case)
	_check(_defeats.values().all(func(n: int) -> bool: return n == 1), "baixa repetida: %s" % _defeats)
	_note("fim", {"baixas": _defeats, "abates": _combat.player(_pid).get("kills", 0), "vidas": _lives(), "pausa": _hp.get("pausa", [])})
	_save_frames()
	_network.close()


## Um jogador só, sem sala de rede.
func _play_sozinho() -> void:
	_scene().create_campaign()
	await _settled("nova aventura")
	await _create("taroba", "Zefa")
	_go_through_portal()
	await _settled("vila")
	if _scene().inventory != null:
		_scene().inventory.close()
	_world.travel_to("masmorra")
	await _until(_is_playing_in.bind("masmorra"), "masmorra")
	await _wait(0.5)
	_guard = true
	await _host_completo()
	_check(_defeats.values().all(func(n: int) -> bool: return n == 1), "baixa repetida: %s" % _defeats)
	_note("fim", {"baixas": _defeats, "abates": _combat.player(_pid).get("kills", 0), "vidas": _lives()})
	_save_frames()


## Na célula livre da sala mais perto do ponto pedido: as caixas mudam a cada partida.
func _place(pid: String, wanted: Vector2, rect: Rect2i) -> void:
	var best := Vector2.INF
	for y in range(rect.position.y + 1, rect.end.y - 1):
		for x in range(rect.position.x + 1, rect.end.x - 1):
			var at := VillageMap.center_of(Vector2i(x, y))
			if _world._fits(at) and at.distance_to(wanted) < best.distance_to(wanted):
				best = at
	_world.actor(pid).position = best


## Fecha a maior sala de combate com o grupo e as criaturas pedidas.
func _arena(list: Array) -> Array:
	var map: DungeonMap = _world.map
	var rooms := map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "combate" and not r.closed)
	rooms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.rect.get_area() > b.rect.get_area())
	var room: Dictionary = rooms[0]
	map.close_room(room)
	var middle := VillageMap.center_of(room.rect.get_center())
	_place(_pid, middle + Vector2(-20, 6), room.rect)
	if _network.friend() != "":
		_place(_network.friend(), middle + Vector2(-52, 30), room.rect)
	var foes: Array = []
	for i in list.size():
		var id: String = _combat.spawn_enemy(list[i][0], middle + list[i][3], 1)
		room.enemies.append(id)
		var foe: Dictionary = _combat.enemies[id]
		foe.rank = list[i][1]
		foe.max_hp = list[i][2]
		foe.hp = list[i][2]
		foes.append(foe)
	for pid: String in _world.player_ids():
		var sheet: Dictionary = ModuleRegistry.get_module("character").sheet(pid)
		sheet.progression.level = 10
		ModuleRegistry.get_module("quests")._quests_of(pid)["inferno_baiano"] = {"step": 2, "done": true}
		_combat.domain.bind_player(pid)
	return foes


func _ready_domain(pid: String) -> void:
	_combat.domain.players[pid].cool = 0.0
	_combat.domain.players[pid].fatigue = 0.0
	_combat.domain.players[pid].charge = 100.0


func _open_domain() -> void:
	_ready_domain(_pid)
	GameSession.request("combat.domain", {}, func(r: Dictionary) -> void: _check(r.ok, "domínio: %s" % r.get("error")))
	await _until(func() -> bool: return _combat.domain.infernal(_pid), "domínio ativo")
	if _network.friend() != "":
		_check(_combat.domain.room.has_point(VillageMap.cell_of(_world.actor(_network.friend()).position)), "o amigo ficou fora da sala")


func _at(seconds: float) -> void:
	await _until(func() -> bool: return _time() >= seconds, "%.1f s de domínio" % seconds)


func _transform() -> void:
	_combat.player(_pid).power_rest = 0.0
	GameSession.request("combat.power", {}, func(r: Dictionary) -> void: _check(r.ok, "Hexu: %s" % r.get("error")))


func _slash() -> void:
	GameSession.request("combat.attack", {"hold": true})
	await _wait(0.1)
	GameSession.request("combat.attack", {"hold": false})


func _host_completo() -> void:
	var list := [["obelisco", "chefe", 4000, Vector2(46, -18)], ["golem", "elite", 1000, Vector2(8, 22)],
		["slime", "", 100, Vector2(-60, -28)], ["slime", "", 100, Vector2(66, 34)]]
	if _folder != "":  # filmando: quatro alvos separados, sem o círculo de ataque do obelisco
		list = [["golem", "chefe", 4000, Vector2(10, 4)], ["golem", "elite", 4000, Vector2(70, -34)],
			["slime", "", 160, Vector2(-74, -30)], ["slime", "", 160, Vector2(62, 38)]]
	var foes := _arena(list)
	if _folder != "":
		for foe: Dictionary in foes:
			foe.held = 99.0
	await _wait(0.5)
	await _open_domain()
	await _at(8.0)
	_transform()
	await _at(8.9)
	await _slash()
	await _at(10.4)
	await _slash()
	await _at(57.0)
	_transform()
	await _at(58.3)
	await _slash()
	await _at(59.2)
	_check(_combat.domain.inferno.warnings.size() == 1 and _combat.domain.inferno.warnings[0].final, "aviso da Sentença")
	await _until(func() -> bool: return _combat.domain.owner == "", "Sentença Final")
	var hp: int = foes[0].hp
	_check(hp > 0, "o chefe deveria sobrar")
	await _wait(2.0)
	_check(foes[0].hp == hp, "dano depois do fim")
	_check_clean("anfitrião")
	await _wait(1.0)


func _host_disputa() -> void:
	var friend: String = _network.friend()
	var foes := _arena([["obelisco", "chefe", 100000, Vector2(46, -18)], ["slime", "", 60, Vector2(-40, -28)],
		["slime", "", 100000, Vector2(66, 34)]])
	await _wait(0.5)
	await _open_domain()
	await _at(1.0)
	_combat.companion_hit(_pid, foes[1].id, 1.0e6, "")  # solta o demônio que converte o outro
	await _until(func() -> bool: return _combat.domain.inferno.allies.size() == 1, "convertido")
	var d = _combat.domain
	# 1. Defesa no meio do aviso.
	await _at(9.4)
	_ready_domain(friend)
	await _until(func() -> bool: return d.clash > 0.0, "disputa 1")
	var stopped := _time()
	var hp: int = foes[0].hp
	GameSession.request("combat.domain", {"round": d.round_id})
	await _until(func() -> bool: return d.clash <= 0.0, "defendeu")
	_check(d.owner == _pid and d.inferno.warnings.size() == 1 and d.inferno.allies.size() == 1,
		"a defesa retoma o aviso e o aliado: %s" % [[d.owner == _pid, d.inferno.warnings.size(), d.inferno.allies.size(), _time()]])
	_note("defesa", {"parou": stopped, "voltou": _time(), "vida_igual": hp == foes[0].hp})
	_check(_time() - stopped < 0.2 and hp == foes[0].hp, "o relógio andou na disputa")
	await _at(10.1)
	_check(d.inferno._next_wave == 2, "a primeira onda caiu uma vez: %d em %.2f" % [d.inferno._next_wave, _time()])
	# 2. O amigo toma o domínio no aviso da segunda onda.
	await _at(19.4)
	d.players[friend].erase("tomar")
	_ready_domain(friend)
	await _until(func() -> bool: return d.clash > 0.0, "disputa 2")
	await _until(func() -> bool: return d.clash <= 0.0, "disputa decidida")
	_check(d.owner == friend and d.inferno.warnings.is_empty() and d.inferno.allies.is_empty(), "a troca de dono cancela a onda")
	_check(d.inferno.impacts.all(func(i: Dictionary) -> bool: return i.kind == "cinzas_aliado"), "impacto na troca de dono")
	_check(_time() < 0.2, "relógio novo")
	# 3. O dono novo cai da sala no aviso.
	await _until(func() -> bool: return _network.friend() == "", "o dono saiu")
	await get_tree().process_frame
	await get_tree().process_frame
	hp = foes[0].hp
	_check(d.owner == "" and d.inferno.warnings.is_empty(), "queda do dono encerra")
	_check_clean("queda", false)
	await _wait(1.5)
	_check(hp == foes[0].hp, "dano depois da queda")
	_check_clean("queda do dono")
	# 4. As criaturas acabam no aviso.
	await _open_domain()
	await _at(9.4)
	_check(d.inferno.warnings.size() == 1, "aviso antes do fim antecipado")
	_combat.companion_hit(_pid, foes[0].id, 1.0e7, "")
	await _until(func() -> bool: return d.owner == "", "fim antecipado")
	_check(d.inferno.impacts.is_empty() and d.inferno.warnings.is_empty(), "Sentença ou onda adiantada")
	await _wait(1.5)
	_check_clean("fim antecipado")


func _check_clean(where: String, drawn := true) -> void:
	var fire = _combat.domain.inferno
	_check(fire.warnings.is_empty() and fire.impacts.is_empty() and fire.allies.is_empty() and fire.demons.is_empty(), "sobra no estado: " + where)
	if drawn and _view() != null:
		_check(not _view().visible and _view()._puffs.is_empty(), "sobra no desenho: " + where)


# --- Amigo


func _play_amigo() -> void:
	_scene().join_room("127.0.0.1")
	await _settled("procurou a sala")
	while _network.state != _network.State.ONLINE:
		await _wait(0.3)
		_scene().join_room("127.0.0.1")
		await _settled("procurou de novo")
	await _create("taroba" if _case == "disputa" else "clt", "Tonha")
	await _until(func() -> bool: return _world.map != null, "anfitrião no mundo")
	_go_through_portal()
	await _settled("entrei")
	if _scene().inventory != null:
		_scene().inventory.close()
	await _until(_is_playing_in.bind("masmorra"), "masmorra")
	if _scene().inventory != null:
		_scene().inventory.close()
	await _until(func() -> bool: return _combat.domain.left > 0.0, "vejo o domínio")
	await call("_friend_" + _case)
	_check(_combat.domain.inferno._next_wave == 1 and _combat.domain.inferno._burn_tick == 1, "o amigo simulou o domínio")
	_check(_defeats.is_empty(), "o amigo creditou uma baixa")
	_note("fim", {"baixas": _defeats, "vidas": _lives(), "pausa": _hp.get("pausa", [])})
	_save_frames()


func _friend_completo() -> void:
	await _until(func() -> bool: return _combat.domain.owner == "", "vi o fim")
	await _wait(2.0)
	_check_clean("amigo")


func _challenge(taps: int) -> void:
	await _until(func() -> bool: return _combat.domain.clash <= 0.0 and _combat.domain.players.get(_pid, {}).get("charge", 0.0) >= 100.0, "minha carga")
	GameSession.request("combat.domain")
	await _until(func() -> bool: return _combat.domain.clash > 0.0, "desafiei")
	for i in taps:
		GameSession.request("combat.domain", {"round": _combat.domain.round_id})
		await _wait(0.1)
	await _until(func() -> bool: return _combat.domain.clash <= 0.0, "disputa acabou")


func _friend_disputa() -> void:
	await _challenge(0)
	_check(_combat.domain.owner != _pid, "não deveria tomar")
	await _challenge(5)
	_check(_combat.domain.owner == _pid and _combat.domain.infernal(_pid), "tomei o domínio")
	await _at(9.4)
	_check(not _combat.domain.inferno.warnings.is_empty(), "aviso no meu domínio")
	_network.close()
	await _until(_is_in_lobby, "salão depois da queda")
	_note("depois da queda", {"dono": _combat.domain.owner, "avisos": _combat.domain.inferno.warnings.size()})
	_check(_combat.domain.owner == "" and _combat.domain.inferno.warnings.is_empty(), "domínio preso em quem saiu")
