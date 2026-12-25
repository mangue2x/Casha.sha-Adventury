extends TestCase
## Módulo 06: traços das armas novas e maestria.

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


## Herói sem atributos, de nível alto, com a arma na mão e o ataque parado.
func _enter(weapon: String) -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_mod("forge").add_weapon(pid, weapon, "compra")
	for intent: Array in [["character.perform_ritual", {"name": "Zefa", "lineage": "clt"}], ["combat.equip", {"weapon": weapon, "slot": 0}]]:
		_seq += 1
		check(GameSession.receive_remote_intent(Intent.make(intent[0], pid, _seq, intent[1]), pid).ok, intent[0])
		_mod("character").sheet(pid).progression.level = 20
	var s: Dictionary = _mod("character").sheet(pid)
	s.identity.weapon_specialty = ""
	for a: String in s.progression.attributes:
		s.progression.attributes[a] = 0
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").travel_to("arredores")
	_combat().tick(0.0)
	_combat().enemies.clear()
	_combat().player(pid).cooldown = 1.0e6
	return pid


func _leave() -> void:
	_mod("world").leave()
	_combat().tick(0.0)


func _foe(pid: String, offset: Vector2) -> Dictionary:
	var e: Dictionary = _combat().enemies[_combat().spawn_enemy("golem", _mod("world").actor(pid).position + offset)]
	e.hp = 1000
	return e


func test_every_category_has_a_name_and_art() -> void:
	var names: Dictionary = DataRegistry.get_def("balance", "maestria").names
	for w in DataRegistry.list_defs("weapons"):
		check(names.has(w.category), w.id + " sem nome de categoria")
		check(ResourceLoader.exists("res://assets/weapons/mao/%s.png" % w.sprite), w.id + " sem desenho")
		if w.kind == "corpo":
			check_eq(w.get("art", ""), "golpe", w.id + " sem desenho de golpe")
			var size := (load("res://assets/weapons/golpe/%s.png" % w.sprite) as Texture2D).get_size()
			check(size in [Vector2(512, 192), Vector2(512, 384)], "%s com folha %s" % [w.id, size])
			check(w.move in ["corte", "estocada", "soco", "giro", "som"], w.id + " sem movimento")
			check(WeaponArt.reach(w) >= 6.0 and WeaponArt.reach(w) <= 32.0, "%s com ponta em %s" % [w.id, WeaponArt.reach(w)])
		elif w.get("art", "") == "corpo":
			for folder: String in ["corpo", "efeito"]:
				check_eq((load("res://assets/weapons/%s/%s.png" % [folder, w.sprite]) as Texture2D).get_size(), Vector2(576, 192), w.id)
		else:
			check_eq((load("res://assets/weapons/ataque/%s.png" % w.sprite) as Texture2D).get_size(), Vector2(384, 32), w.id)
		if w.kind == "projetil":
			check(ResourceLoader.exists("res://assets/weapons/projeteis/%s.png" % w.sprite), w.id + " sem projétil")


## O golpe varre o arco em volta da mira, volta ao repouso e espelha à esquerda.
func test_melee_view_swings_and_rests() -> void:
	var view := MeleeView.new()
	var sword := DataRegistry.get_def("weapons", "espada")
	view.pose(sword, "right", Vector2.RIGHT, 10.0, 0.0)
	var rest := [view.sprite.frame, view.sprite.position]
	check_eq(rest[0], 20, "em pé, um pouco para a frente")
	view.pose(sword, "right", Vector2.RIGHT, 0.0, 0.0)
	var from := view.sprite.frame
	view.pose(sword, "right", Vector2.RIGHT, MeleeView.duration(sword) * 0.5, 0.0)
	check(from > 12 and view.sprite.frame < 12, "não atravessou a mira")
	view.pose(sword, "right", Vector2.RIGHT, MeleeView.duration(sword), 0.0)
	check_eq([view.sprite.frame, view.sprite.position], rest, "não voltou")
	view.pose(sword, "left", Vector2.LEFT, 10.0, 0.0)
	check(view.sprite.flip_h and view.sprite.position.x == -rest[1].x, "não espelhou")
	# Quem muda de forma no golpe usa a segunda metade da folha, só durante ele.
	var whip := DataRegistry.get_def("weapons", "chicote_fios_negros")
	view.pose(whip, "right", Vector2.RIGHT, 0.05, 0.0)
	check(view.sprite.frame >= MeleeView.TURNS, "o chicote não esticou")
	view.pose(whip, "right", Vector2.RIGHT, 10.0, 0.0)
	check(view.sprite.frame < MeleeView.TURNS, "o chicote ficou esticado")
	view.free()


## Cada golpe da sequência e o carregado têm o seu movimento, e a arma não se solta da mão.
func test_melee_view_follows_the_sequence() -> void:
	var known := ["corte", "volta", "duplo", "estocada", "soco", "gancho", "uppercut", "giro", "esmaga", "som"]
	var view := MeleeView.new()
	for w in DataRegistry.list_defs("weapons").filter(WeaponArt.melee):
		var own: Dictionary = w.merged({"move": WeaponArt.model(w).move}, true)
		var steps: Array = WeaponMoves.family(w).get("steps", [])
		for look: Dictionary in range(steps.size() + 1).map(func(i: int) -> Dictionary: return MeleeView.strike(own, i, 0)) + [MeleeView.strike(own, 0, 1), MeleeView.strike(own, 0, 2)]:
			check(look.move in known, "%s: movimento %s" % [w.id, look.move])
			for i in 11:
				view.pose(look, "right", Vector2.RIGHT, MeleeView.duration(look) * i / 10.0, 0.0)
				check(view.sprite.position.distance_to(MeleeView.CENTER) < 14.0, "%s: a arma se soltou da mão" % w.id)
	var sword := DataRegistry.get_def("weapons", "espada")
	sword = sword.merged({"move": WeaponArt.model(sword).move}, true)
	check_eq(range(1, 4).map(func(i: int) -> String: return MeleeView.strike(sword, i, 0).move), ["corte", "volta", "estocada"])
	check_eq(MeleeView.strike(sword, 0, 2).move, "giro")
	# Segurar a carga leva a arma para trás; soltar devolve o repouso.
	view.pose(sword, "right", Vector2.RIGHT, 10.0, 0.0, 1.0)
	check(view.sprite.frame in range(13, 18), "não armou o golpe")
	view.pose(sword, "right", Vector2.RIGHT, 10.0, 0.0)
	check_eq(view.sprite.frame, 20, "não voltou ao repouso")
	view.free()


func test_everyone_starts_with_the_fists() -> void:
	for specialty: String in Ritual.CLASS_WEAPON.values() + [""]:
		var pid := Ids.new_id(Ids.PREFIX_PLAYER)
		_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
		_mod("character").sheet(pid).identity = {"weapon_specialty": specialty}
		var weapons: Array = _combat().loadout(pid).weapons.map(func(i: String) -> String: return _mod("forge").find(pid, i).def_id)
		check_eq(weapons, ["punhos", "punhos"], specialty)


func test_spear_goes_through_two_and_broom_through_all() -> void:
	for entry: Array in [["lanca", 2], ["vassoura", 3]]:
		var pid := _enter(entry[0])
		var foes: Array = [_foe(pid, Vector2(-34, 0)), _foe(pid, Vector2(-12, 0)), _foe(pid, Vector2(-23, 0))]
		_combat()._attack(pid, foes[0])
		check_eq(foes.filter(func(e: Dictionary) -> bool: return e.hp < 1000).size(), entry[1], entry[0])
		check(foes[0].hp < 1000, "o alvo escolhido ficou de fora")
		_leave()


func test_fifth_punch_hits_harder() -> void:
	var pid := _enter("manopla")
	var p: Dictionary = _combat().player(pid)
	var e := _foe(pid, Vector2(-12, 0))
	for i in 5:
		p.since_attack = 0.3
		_combat()._attack(pid, e)
	check_eq(p.combo, 5)
	p.since_attack = 5.0
	_combat()._attack(pid, e)
	check_eq(p.combo, 1, "parou de bater, perdeu a sequência")
	_leave()


func test_scimitar_bleeds_for_the_attacker() -> void:
	var pid := _enter("cimitarra")
	var e := _foe(pid, Vector2(-16, 0))
	_combat()._attack(pid, e)
	var after: int = e.hp
	for i in 70:
		_combat().player(pid).grace = 1.0
		_combat()._tick_wounds(e, 0.05)
	check_eq(after - int(e.hp), 2, "1 coração em 3 s")
	check(e.wounds.is_empty(), "não parou de sangrar")
	_leave()


func test_spoon_heals_on_victory() -> void:
	var pid := _enter("colher")
	var p: Dictionary = _combat().player(pid)
	p.hp = 1.0
	var e := _foe(pid, Vector2(-16, 0))
	_combat()._attack(pid, e)
	check_eq(p.hp, 1.0, "curou sem vencer")
	e.hp = 1
	_combat()._attack(pid, e)
	check_eq(p.hp, 2.0)
	_leave()


func test_pan_blocks_one_shot_every_five_seconds() -> void:
	var pid := _enter("panela")
	var p: Dictionary = _combat().player(pid)
	var before: float = p.hp + p.shield
	var shot := {"owner": "", "pos": _mod("world").actor(pid).position, "level": 1, "damage": 2.0, "element": ""}
	check(_combat()._shot_landed(shot), "o projétil passou")
	check_eq(p.hp + p.shield, before, "a panela não bloqueou")
	check_eq(p.parry_left, 5.0)
	check(_combat()._shot_landed(shot), "o segundo sumiu")
	check_eq(p.parry_left, 5.0, "bloqueou dois seguidos")
	_leave()


func test_slipper_stuns_and_intern_staff_surprises() -> void:
	var pid := _enter("chinelo")
	var e := _foe(pid, Vector2(-14, 0))
	var stunned := 0
	for i in 400:
		e.hp = 1000
		e.state = _combat().State.CHASE
		e.poise = 0.0  # cada chinelada vale por si, sem o fôlego de quem já foi atordoado
		e.pos = _mod("world").actor(pid).position + Vector2(-14, 0)
		_combat()._attack(pid, e)
		stunned += int(e.state == _combat().State.STUNNED)
	check(stunned > 10 and stunned < 90, "atordoou %d de 400" % stunned)
	_leave()
	pid = _enter("cajado_estagiario")
	e = _foe(pid, Vector2(-60, 0))
	var strong := 0
	var astray := 0
	for i in 1500:
		_combat().shots.clear()
		_combat().player(pid).alcoholism = 100.0
		_combat()._attack(pid, e)
		strong += int(_combat().shots[0].strength >= 5.0)  # 10x, vezes o passo da sequência
		astray += int(_combat().shots[0].vel.x > -80.0 or absf(_combat().shots[0].vel.y) > 80.0)
	check(strong > 1 and strong < 45, "10x em %d de 1500" % strong)
	check(astray > 90 and astray < 220, "errou %d de 1500" % astray)
	_leave()


func test_mastery_levels_make_the_weapon_better() -> void:
	var pid := _enter("espada")
	var mastery: Dictionary = _mod("character").sheet(pid).progression.mastery
	var levels: Array = []
	for victories: int in [0, 9, 10, 29, 30, 70, 150, 299, 300, 5000]:
		mastery["espadas"] = victories
		levels.append(_combat().mastery_level(pid, "espadas"))
	check_eq(levels, [0, 0, 1, 1, 2, 3, 4, 4, 5, 5])
	_combat()._attack(pid, _foe(pid, Vector2(-16, 0)))
	check(is_equal_approx(_combat().player(pid).cooldown, 0.6 / 1.25), "cadência com nível 5")
	mastery["espadas"] = 9
	var e := _foe(pid, Vector2(-16, 0))
	e.hp = 1
	_combat().companion_hit(pid, e.id, 10.0, "")
	check_eq(mastery, {"espadas": 9}, "vitória do Primordial não é da arma")
	e = _foe(pid, Vector2(-16, 0))
	e.hp = 1
	_combat()._hit_enemy(e, pid, _combat().weapon(pid), Vector2.LEFT)
	check_eq(_combat().mastery_level(pid, "espadas"), 1)
	_leave()
