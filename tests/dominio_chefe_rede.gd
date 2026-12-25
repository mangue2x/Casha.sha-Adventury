extends "res://tests/inferno_rede.gd"
## O domínio de um chefe em dois jogos ligados de verdade, do começo ao fim.
##   CASHA_PORTA=24711 godot --headless --path . res://tests/dominio_chefe_rede.tscn -- --papel=anfitriao --chefe=renato
##   CASHA_PORTA=24711 godot ... --papel=amigo --chefe=renato
## O anfitrião abre o domínio na sala do chefe; o amigo confere que vê todos os poderes.

const PLACES := {"renato": "ruinas_fumaca", "mago": "masmorra_mago"}

var _boss := "renato"
var _acts := {}


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--chefe="):
			_boss = arg.trim_prefix("--chefe=")
	super()


func _boss_view() -> Node2D:
	return _scene().get("_smoke_view" if _boss == "renato" else "_drop_view") if _scene() != null else null


## Anota os poderes vistos até o domínio fechar.
func _follow() -> void:
	var domain = _combat.domain
	while domain.owner != "":
		if domain.boss.realm != null:
			for act: String in domain.boss.realm.acts:
				_acts[act] = _acts.get(act, false) or _boss_view().visible
		if GameSession.is_authority():
			for pid: String in _world.player_ids():
				_combat.player(pid).grace = 9.0
		await get_tree().process_frame
	for step: Array in DataRegistry.get_def("boss_domains", _boss).plan:
		_check(_acts.get(step[1], false), "não apareceu: " + step[1])
	print("PODERES VISTOS %s: %s" % [_boss, _acts.keys()])
	await _wait(1.5)
	_check(domain.boss.realm == null and not _boss_view().visible, "sobrou domínio depois do fim")
	_check(_combat.enemies.values().filter(func(e: Dictionary) -> bool: return e.mood == "cena" and e.state != _combat.State.DEFEATED).is_empty(), "sobrou cópia do chefe")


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
	_world.start_expedition(PLACES[_boss], 5)
	_world._open_floor(PLACES[_boss], 3)
	await _settled("andar do chefe")
	await _until(func() -> bool: return _world.player_ids().size() == 2, "amigo no andar")
	await _wait(1.0)
	var room: Dictionary = _world.map.rooms.filter(func(r: Dictionary) -> bool: return r.kind == "chefe")[0]
	var middle := VillageMap.center_of(room.rect.get_center())
	_place(_pid, middle + Vector2(30, 50), room.rect)
	_place(_network.friend(), middle + Vector2(-30, 50), room.rect)
	await _until(func() -> bool: return _combat.domain.boss_id != "", "chefe na sala")
	var boss: Dictionary = _combat.enemies[_combat.domain.boss_id]
	boss.hp = int(boss.max_hp * 0.25)
	await _until(func() -> bool: return _combat.domain.owner == boss.id, "domínio do chefe")
	await _follow()
	await _wait(2.0)
	_network.close()


func _play_amigo() -> void:
	_scene().join_room("127.0.0.1")
	await _settled("procurou a sala")
	while _network.state != _network.State.ONLINE:
		await _wait(0.3)
		_scene().join_room("127.0.0.1")
		await _settled("procurou de novo")
	await _create("clt", "Tonha")
	await _until(func() -> bool: return _world.map != null, "anfitrião no mundo")
	_go_through_portal()
	await _settled("entrei")
	if _scene().inventory != null:
		_scene().inventory.close()
	await _until(func() -> bool: return _combat.domain.owner != "", "vejo o domínio")
	_check(_combat.domain.kind(_combat.domain.owner) == _boss, "o dono é o chefe")
	await _follow()
