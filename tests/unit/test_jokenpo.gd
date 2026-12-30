extends TestCase
## Módulo 06: Jô Quempô (Jokenpo) — formas, posturas, armas e o desbloqueio.

var _seq := 0
var _world: GameModule = ModuleRegistry.get_module("world")
var _combat: GameModule = ModuleRegistry.get_module("combat")
var _character: GameModule = ModuleRegistry.get_module("character")
var _forge: GameModule = ModuleRegistry.get_module("forge")


func _send(pid: String, type: String, payload: Dictionary = {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _hero(lineage := "jo") -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": lineage})
	_character.sheet(pid).progression.level = 20
	return pid


func _enter(lineage := "jo") -> String:
	var pid := _hero(lineage)
	_world.enter_village(pid, "ardor", 5)
	_world.travel_to("arredores")
	_combat.rng.seed = 3
	_combat.tick(0.0)
	_combat.enemies.clear()
	return pid


func _leave() -> void:
	_world.leave()
	_combat.tick(0.0)


func _run(seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		_world.tick(0.05)
		_combat.tick(0.05)


func _p(pid: String) -> Dictionary:
	return _combat.player(pid)


func _pos(pid: String) -> Vector2:
	return _world.actor(pid).position


func _foe(pid: String, at: Vector2) -> Dictionary:
	var e: Dictionary = _combat.enemies[_combat.spawn_enemy("slime", _pos(pid) + at)]
	e.max_hp = 100000
	e.hp = 100000
	e.state = _combat.State.STUNNED
	e.timer = 1.0e6
	return e


## Usa o poder com a mão pedida e espera a forma valer.
func _become(pid: String, hand: String) -> void:
	_p(pid).next_hand = hand
	_p(pid).power_rest = 0.0
	var sent := _send(pid, "combat.power")
	check(sent.ok, "o poder sai: %s" % [sent])
	_run(0.9)


func test_a_mao_nunca_repete_e_a_proxima_ja_aparece() -> void:
	var pid := _enter()
	_run(0.05)
	var last := ""
	for i in 12:
		var next: String = _p(pid).next_hand
		check(next in Jokenpo.HANDS and next != last, "a próxima mão se sabe e é outra")
		_p(pid).power_rest = 0.0
		_send(pid, "combat.power")
		check_eq(_p(pid).shape, next, "saiu a mão que o botão mostrava")
		last = next
		_run(8.1)
		check_eq(_p(pid).power, "", "o poder acabou")
	_leave()


func test_formas_mudam_vida_forca_e_passo() -> void:
	var pid := _enter()
	_run(0.05)
	var shield: int = _p(pid).max_shield
	var speed: float = _combat.speed_pct(pid)
	_become(pid, "pedra")
	check_eq(int(_p(pid).max_shield), shield + 6, "três escudos a mais")
	check_eq(int(_p(pid).shield), shield + 6, "e já cheios")
	check_eq(signf(_combat.speed_pct(pid) - speed + 29.0), -1.0, "a Pedra é lenta")
	check_eq(_combat.weapon(pid).id, "jo_forma_pedra", "bate com as mãos de pedra")
	_run(8.0)
	check_eq(int(_p(pid).max_shield), shield, "os escudos vão embora com ela")
	check(int(_p(pid).shield) <= shield, "sem sobra")
	_become(pid, "tesoura")
	check_eq(signf(_combat.speed_pct(pid) - speed - 34.0), 1.0, "a Tesoura voa")
	_leave()


func test_postura_fica_ate_o_proximo_uso_e_so_com_a_arma_dela() -> void:
	var pid := _enter()
	_run(0.05)
	check_eq(_combat.weapon(pid).id, "punhos", "antes do primeiro jokenpô, os punhos")
	var speed: float = _combat.speed_pct(pid)
	_become(pid, "tesoura")
	_run(8.0)
	check_eq(_p(pid).stance, "tesoura", "ficou a postura")
	check_eq(_combat.weapon(pid).id, "jo_tesoura", "com a arma dela na mão")
	check_eq(_combat.speed_pct(pid), speed + 10.0, "10% mais rápido")
	check(_send(pid, "combat.swap").ok, "troca para a arma comum")
	_run(0.1)
	check_eq(_combat.speed_pct(pid), speed, "a postura descansa")
	_send(pid, "combat.swap")
	_run(0.1)
	check(_p(pid).stance_on, "e volta com a arma")
	_become(pid, "papel")
	check_eq(_p(pid).stance, "", "o uso seguinte desfaz a anterior")
	_leave()


func test_papel_se_refaz_longe_no_primeiro_golpe() -> void:
	var pid := _enter()
	_become(pid, "papel")
	var hp: float = _p(pid).hp + _p(pid).shield
	var before := _pos(pid)
	_p(pid).grace = 0.0
	_combat._hurt_player(pid, 1, 4.0, "")
	check_eq(_p(pid).hp + _p(pid).shield, hp, "só pegou papel")
	check(_pos(pid).distance_to(before) > 10.0, "e ele voltou em outro lugar")
	var foe := _foe(pid, Vector2(12, 0))
	_p(pid).grace = 0.0
	_combat._hurt_player(pid, 1, 4.0, "")
	check(foe.hp < 100000, "a folha que ficou estoura")
	_combat.enemies.erase(foe.id)
	_p(pid).grace = 0.0
	_combat._hurt_player(pid, 1, 4.0, "")
	check_eq(_p(pid).hp + _p(pid).shield, hp, "três vezes")
	_p(pid).grace = 0.0
	_combat._hurt_player(pid, 1, 1.0, "")
	check(hp - (_p(pid).hp + _p(pid).shield) >= 4.0, "o quarto golpe tira um escudo a mais")
	_leave()


func test_um_a_cada_cinco_papeis_explode() -> void:
	var pid := _enter()
	_become(pid, "papel")
	_combat.shots.clear()
	for i in 10:
		_combat.shoot(pid, _combat.weapon(pid), _pos(pid), Vector2.RIGHT, "", 1.0)
	var bombs: Array = _combat.shots.map(func(s: Dictionary) -> bool: return s.weapon.id == Jokenpo.BOMB)
	check_eq(bombs, [false, false, false, false, true, false, false, false, false, true])
	var foe := _foe(pid, Vector2(60, 0))
	var other := _foe(pid, Vector2(60, 18))
	var bomb: Dictionary = _combat.shots[4]
	bomb.pos = foe.pos
	_combat._shot_landed(bomb)
	check(foe.hp < 100000 and other.hp < 100000, "a explosão pega quem está do lado")
	_leave()


func test_tempestade_corta_rasga_e_estoura() -> void:
	var pid := _enter()
	_become(pid, "papel")
	var near := _foe(pid, Vector2(20, 0))
	var far := _foe(pid, Vector2(48, 0))
	_combat.shots.clear()
	for i in 2:
		_combat.shots.append({"pos": _pos(pid) + Vector2(0, 22), "vel": Vector2.ZERO, "left": 99.0, "flown": 0.0, "hold": 9.0,
			"owner": "", "level": 1, "damage": 1.0, "element": "", "weapon": {}})
	_combat.tick(0.05)
	check_eq(_combat.shots.size(), 1, "rasga um tiro de cada vez")
	_run(0.5)
	check(near.hp < 100000, "as folhas cortam quem encosta")
	check_eq(far.hp, 100000, "e só quem encosta")
	_run(8.0)
	check_eq(_p(pid).power, "", "acabou")
	check(far.hp < 100000, "no estouro do fim")
	_leave()


func test_postura_de_papel_muda_com_a_distancia() -> void:
	var pid := _enter()
	_become(pid, "papel")
	_run(8.0)
	_combat.enemies.clear()
	_run(0.1)
	check_eq(_combat.weapon(pid).id, "jo_papel_longe", "sem ninguém perto, atira")
	var foe := _foe(pid, Vector2(80, 0))
	_combat.shots.clear()
	_combat._attack(pid, foe)
	check_eq(_combat.shots.size(), 1, "um papel")
	check(_combat.shots[0].weapon.id != Jokenpo.BOMB, "que nunca explode")
	foe.pos = _pos(pid) + Vector2(20, 0)
	_combat.shots.clear()
	_combat.tick(0.05)
	check_eq(_combat.weapon(pid).id, "jo_papel", "com alguém perto, espada")
	_combat._attack(pid, foe)
	check(_combat.shots.is_empty() and foe.hp < 100000, "corpo a corpo")
	_leave()


func test_golpes_de_segurar() -> void:
	var pid := _enter()
	_become(pid, "papel")
	_combat.shots.clear()
	var far := _foe(pid, Vector2(60, 0))
	_combat._attack(pid, far, 1)
	check_eq(_combat.shots.size(), 9, "leque de nove folhas")
	_run(1.2)
	check(far.hp < 100000, "as folhas fazem curva até ele")
	_p(pid).power = ""
	_become(pid, "pedra")
	_combat.shots.clear()
	_combat._attack(pid, far, 1)
	check_eq(_combat.shots.size(), 1, "um pedregulho")
	_p(pid).power = ""
	_become(pid, "tesoura")
	var way := Vector2.RIGHT
	for turn in 8:
		var to := Vector2.from_angle(TAU * turn / 8.0)
		if _world.slide(_pos(pid), to * 90.0, Vector2(6, 4), _world.obstacles()).distance_to(_pos(pid)) > 80.0:
			way = to
	far.pos = _pos(pid) + way * 20.0
	var other := _foe(pid, way * 34.0)
	var a: int = far.hp
	var before := _pos(pid)
	_combat._attack(pid, far, 1)
	check(far.hp < a and other.hp < 100000, "o rasante corta todo mundo na linha")
	check(_pos(pid).distance_to(before) > 8.0, "e leva o corpo junto")
	_leave()


## Dano médio por segundo batendo parado, sem crítico.
func _per_second(pid: String, taps := 24) -> float:
	var foe := _foe(pid, Vector2(12, 0))
	var time := 0.0
	var start: float = foe.hp
	for i in taps:
		foe.pos = _pos(pid) + Vector2(12, 0)
		_combat._attack(pid, foe)
		for s: Dictionary in _combat.shots.duplicate():
			s.pos = foe.pos
			_combat._shot_landed(s)
		_combat.shots.clear()
		time += _p(pid).cooldown
		_p(pid).since_attack = 0.0
	_combat.enemies.erase(foe.id)
	return (start - foe.hp) / time


func test_forca_segue_a_arma_comum() -> void:
	var pid := _enter()
	_run(0.05)
	var fists := _per_second(pid)
	var found: Dictionary = {}
	for hand: String in Jokenpo.HANDS:
		_become(pid, hand)
		found[hand] = _per_second(pid)
		_run(8.0)
		found["postura_" + hand] = _per_second(pid)
	print("DANO POR SEGUNDO  punhos ", fists, "  ", found)
	check(found.papel > found.postura_papel * 1.2, "o especial bate bem mais que a postura")
	for id: String in found:
		check(found[id] >= fists * 0.6, "%s não fica atrás dos punhos" % id)
	var sword: Dictionary = _forge.add_weapon(pid, "espada", "achada") if _forge.has_room(pid) else {}
	check(not _forge.has_room(pid), "e só uma")
	_run(0.1)
	check_eq(_combat.loadout(pid).weapons[0], sword.instance_id, "ela fica no primeiro espaço")
	check_eq(_combat.weapon(pid).id, "jo_papel_longe", "o segundo segue com a postura")
	_leave()


func test_copia_de_papel_na_esquiva() -> void:
	var pid := _enter()
	_become(pid, "papel")
	_run(8.0)
	_world.actor(pid).dir = Vector2.RIGHT
	_send(pid, "world.dodge")
	_run(0.1)
	check(_p(pid).decoy != Jokenpo.NEVER, "a esquiva deixa a cópia")
	var foe := _foe(pid, Vector2(30, 0))
	check(_combat.jokenpo.decoy_for(foe).get("decoy", false), "e ela chama a atenção")
	_run(3.2)
	check(_p(pid).decoy == Jokenpo.NEVER, "por pouco tempo")
	_leave()


func test_so_se_ganha_do_chefe() -> void:
	var sheet := Schema.new_player_save("cmp_0000000000000001", Ids.new_id(Ids.PREFIX_PLAYER))
	check(Unlocks.is_prize("jo") and not Unlocks.is_prize("ratao"), "só o Jô é prêmio")
	for step: String in ["passiva", "especial", "dominio"]:
		check(not Unlocks.is_free(sheet, "jo", step), "nem emprestado: %s" % step)
	for i in 60:
		check(Ritual.perform("Zé", i).identity.lineage != "jo", "o ritual não sorteia")
	Roster.pretend([], false)
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	check_eq(_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "jo"}).error, "locked_character", "bloqueado")
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	var thief := _enter("ratao")
	var got := false
	for i in 200:
		_p(thief).power = ""
		_p(thief).power_rest = 0.0
		_send(thief, "combat.power")
		got = got or _p(thief).power == "jokenpo"
	check(got, "a Mão Leve inteira também rouba o Jokenpô")
	_leave()


func test_a_rede_leva_a_postura() -> void:
	var p := Jokenpo.blank()
	p.merge({"next_hand": "papel", "stance": "pedra", "stance_on": true, "paper": 1, "decoy": Vector2(3, 4), "far": true}, true)
	var back := Jokenpo.unpack(Jokenpo.pack(p))
	for key: String in back:
		check_eq(back[key], p[key], key)
