extends TestCase
## Caminhos das classes: árvore, pontos, redistribuição, técnica, talento definitivo
## e o teste emprestado no campo de treino.

var _seq := 0
var _world := ModuleRegistry.get_module("world")
var _combat := ModuleRegistry.get_module("combat")
var _character := ModuleRegistry.get_module("character")


func _p() -> ClassPaths:
	return _combat.paths


func _send(pid: String, action: String, payload := {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(action, pid, _seq, payload), pid)


func _progression(pid: String) -> Dictionary:
	return _character.sheet(pid).progression


## Personagem ao lado do Mestre de Habilidades. Nível 40 dá oito pontos.
func _student(class_id := "lutador", level := 40) -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	check(_send(pid, "character.perform_ritual", {"name": "Zefa", "lineage": "crianca"}).ok, "ritual")
	_progression(pid).level = level
	_progression(pid)["combat_class"] = class_id
	Evolution.sync(_progression(pid))
	_world.enter_village(pid, "ardor", 5)
	_combat.tick(0.0)
	_world.actor(pid).position = VillageMap.center_of(VillageMap.NPC_CELLS[ClassPaths.MASTER] + Vector2i.DOWN)
	return pid


func _learn(pid: String, id: String, node: String) -> String:
	var r := _send(pid, "combat.learn_path", {"path": id, "node": node})
	return "" if r.ok else r.error


func _learn_all(pid: String, id: String) -> void:
	for node: String in ClassPaths.NODES:
		check_eq(_learn(pid, id, node), "", node)


## Nos arredores, com o caminho inteiro e a arma do domínio, sem criaturas.
func _fighter(id: String) -> String:
	var class_id: String = ClassPaths.def(id)["class"]
	var pid := _student(class_id)
	_learn_all(pid, id)
	_combat._forge().lend(pid, ClassPaths.LENT[class_id])
	_world.travel_to("arredores")
	_combat.tick(0.0)
	_combat.enemies.clear()
	_combat.player(pid).cooldown = 1.0e6
	return pid


func _enemy(pid: String, offset := Vector2(-20, 0)) -> Dictionary:
	var e: Dictionary = _combat.enemies[_combat.spawn_enemy("slime", _world.actor(pid).position + offset)]
	e.hp = 5000
	e.max_hp = 5000
	return e


func _leave() -> void:
	_world.leave()
	_combat.tick(0.0)


func test_ready_classes_have_three_paths_each() -> void:
	check_eq(ClassPaths.problems(), PackedStringArray())
	var names: Array = DataRegistry.list_defs("combat_classes").map(func(c: Dictionary) -> String: return c.name)
	check_eq(names.size(), 9)
	for id: String in ClassPaths.LENT:
		check_eq(ClassPaths.of_class(id).size(), 3, id)
	for d in DataRegistry.list_defs("class_paths"):
		check(d.name not in names, d.name + " repete nome de classe")
		check(ResourceLoader.exists("res://assets/classes/caminhos/%s.png" % d.id), d.id + " sem ícone")


func test_learning_follows_the_tree_and_the_points() -> void:
	var pid := _student("lutador", 10)
	check_eq(_learn(pid, "boxeador", "tec"), "requires_node")
	check_eq(_learn(pid, "samurai", "t1"), "other_class")
	check_eq(_learn(pid, "boxeador", "t1"), "")
	check_eq(_learn(pid, "boxeador", "t1"), "already_known")
	check_eq(_learn(pid, "monge", "t1"), "other_path")
	check_eq(_learn(pid, "boxeador", "t2"), "")
	check_eq(Evolution.points(_progression(pid)), 0)
	check_eq(_learn(pid, "boxeador", "tec"), "not_enough_points")
	check_eq(_learn(pid, "boxeador", "nada"), "unknown_path")
	_world.actor(pid).position += Vector2(200, 100)
	check_eq(_learn(pid, "boxeador", "tec"), "too_far")
	_leave()


func test_old_investments_stay_and_share_the_points() -> void:
	var pid := _student()
	var upgrade: String = DataRegistry.list_defs("upgrades").filter(func(u: Dictionary) -> bool: return u.get("requires", {}).is_empty() and not u.get("companion", false))[0].id
	check(_send(pid, "character.evolve", {"upgrade": upgrade, "level": 1}).ok, "aprimoramento")
	_learn_all(pid, "boxeador")
	check_eq(Evolution.points(_progression(pid)), 0)
	check_eq(Evolution.level(_progression(pid), upgrade), 1)
	check(_send(pid, "combat.reset_path").ok, "devolver")
	check_eq(Evolution.points(_progression(pid)), 7)
	check_eq(Evolution.level(_progression(pid), upgrade), 1, "o aprimoramento não é do caminho")
	check_eq(_learn(pid, "monge", "t1"), "", "outro caminho depois de devolver")
	check(_send(pid, "character.reset_skills").ok, "redistribuir")
	check(_p().has(pid, "t1"), "o caminho não é da aba Evoluir")
	check_eq(Evolution.points(_progression(pid)), 7)
	_leave()


func test_changing_class_returns_the_points() -> void:
	var pid := _student()
	_learn_all(pid, "boxeador")
	check(_send(pid, "combat.set_class", {"id": "mago"}).ok, "o Mestre de Habilidades também troca a classe")
	check_eq(_p().current(pid), "")
	check_eq(Evolution.points(_progression(pid)), 8)
	_leave()


func test_saved_path_is_checked() -> void:
	var p := {"level": 40, "combat_class": "mago", "path": {"id": "arcanista", "got": ["t1", "fim", "x", "t1"], "tech": true, "lent": true}}
	ClassPaths.clean(p)
	check_eq(p.path.got, ["t1"])
	check(not p.path.tech and not p.path.has("lent"), "técnica que não foi aprendida")
	for bad: Variant in [{"id": "samurai", "got": ["t1"]}, {"id": "nada"}, 3, {"id": "arcanista", "got": 7}]:
		p.path = bad
		ClassPaths.clean(p)
		check(not p.has("path"), str(bad))
	p.merge({"level": 5, "path": {"id": "arcanista", "got": ["t1", "t2"], "tech": false}}, true)
	Evolution.sync(p)
	check(not p.has("path"), "mais gasto do que ganho")
	check_eq(p.skills.points, 1)
	var old := {"level": 20}
	ClassPaths.clean(old)
	Evolution.sync(old)
	check_eq(old.skills.points, 4, "personagem antigo segue igual")


func test_talents_change_the_domain_weapon_only() -> void:
	var pid := _student("espadachim")
	_combat._forge().lend(pid, "espada")
	var plain: Dictionary = _combat.weapon(pid)
	var shield: int = _combat.player(pid).max_shield
	_learn_all(pid, "samurai")
	var cut: Dictionary = _combat.weapon(pid)
	check(cut.bleed and cut.range > plain.range and cut.crit_pct > plain.crit_pct, "talentos do Samurai")
	check_eq(_p().step_mult(pid, cut, {"last": true}), 1.2)
	_combat._forge().lend(pid, "cajado")
	check(not _combat.weapon(pid).get("bleed", false), "fora do domínio")
	_send(pid, "combat.reset_path")
	_learn_all(pid, "cavaleiro")
	check_eq(int(_combat.player(pid).max_shield), shield + 2)
	_leave()


func test_every_technique_hits_and_draws() -> void:
	for d in DataRegistry.list_defs("class_paths"):
		var pid := _fighter(d.id)
		var e := _enemy(pid)
		_combat.player(pid).alcoholism = float(_combat.player(pid).max_alcoholism)
		_combat.events.clear()
		var r := _send(pid, "combat.technique")
		check(r.ok, "%s: %s" % [d.id, r.get("error", "")])
		var seen: Array = []
		for i in 20:
			_combat.tick(0.05)
			seen.append_array(_combat.events)
		check(e.hp < 5000, d.id + " não acertou")
		check(seen.any(func(f: Dictionary) -> bool: return f.type == "path" and f.path == d.id), d.id + " sem efeito")
		check(_combat.player(pid).tech_rest > 0.0, d.id + " sem recarga")
		_leave()


func test_every_final_talent_fires() -> void:
	for d in DataRegistry.list_defs("class_paths"):
		var pid := _fighter(d.id)
		_enemy(pid)
		var p: Dictionary = _combat.player(pid)
		p.shield = 0.0
		p.tech_rest = 5.0
		_combat.events.clear()
		for i in int(d.final.every):
			check(not _combat.events.any(func(f: Dictionary) -> bool: return f.type == "path"), d.id + " cedo demais")
			_p().trigger(pid, d.final.on)
		check(_combat.events.any(func(f: Dictionary) -> bool: return f.type == "path" and f.shape == "final"), d.id + " não disparou")
		var gives: Dictionary = d.final.gives
		check(not gives.has("shield") or p.shield > 0.0, d.id + " sem escudo")
		check(not gives.has("crit") or p.sure_crit, d.id + " sem crítico")
		check(not gives.has("recharge_s") or p.tech_rest < 5.0, d.id + " sem recarga")
		check(not gives.has("rage_pct") or _p().hit_mult(pid, p, _combat.weapon(pid)) > 1.0, d.id + " sem embalo")
		_leave()


func test_real_events_feed_the_final_talents() -> void:
	var pid := _fighter("boxeador")
	var e := _enemy(pid)
	for i in 10:
		_combat._hit_enemy(e, pid, _combat.weapon(pid), Vector2.LEFT)
	check(_combat.player(pid).sure_crit, "dez acertos")
	_leave()
	pid = _fighter("brigao")
	e = _enemy(pid)
	e.hp = 1
	_combat._hit_enemy(e, pid, _combat.weapon(pid), Vector2.LEFT)
	check(_combat.player(pid).path_left > 0.0, "vitória")
	_leave()
	pid = _fighter("cavaleiro")
	var p: Dictionary = _combat.player(pid)
	for i in 40:  # a defesa pode bloquear alguns
		p.grace = 0.0
		p.hp = float(p.max_hp)
		if p.path_rest <= 0.0:
			p.shield = 1.0
			_combat._hurt_player(pid, 1, 3.0, "")
	check(p.path_rest > 0.0, "escudo quebrado")
	_leave()


func test_priest_and_bastion_help_whoever_is_near() -> void:
	for id: String in ["sacerdote", "bastiao"]:
		var pid := _fighter(id)
		var friend := Ids.new_id(Ids.PREFIX_PLAYER)
		_character.load_sheet(Schema.new_player_save("cmp_0000000000000001", friend))
		_send(friend, "character.perform_ritual", {"name": "Bento", "lineage": "crianca"})
		_world.add_actor(friend)
		_combat.tick(0.0)
		_combat.enemies.clear()
		var p: Dictionary = _combat.player(friend)
		var aid: Dictionary = ClassPaths.def(id).technique.aid
		for near: bool in [false, true]:
			_world.actor(friend).position = _world.actor(pid).position + Vector2(20 if near else 400, 0)
			p.hp = 1.0
			p.shield = 0.0
			_p()._aid(pid, aid)
			check_eq(p.hp > 1.0, near and aid.has("heal"), id + " cura")
			check_eq(p.shield > 0.0, near and aid.has("shield"), id + " escudo")
		_leave()


func test_technique_button_is_a_choice() -> void:
	var pid := _student()
	_progression(pid)["specs"] = {"wins": {"brasa": 99}, "trials": {}}
	_character.sheet(pid).equipment["specs"] = ["brasa", ""]
	_learn_all(pid, "boxeador")
	check_eq(_combat.specs.technique(pid).name, Specs.def("brasa").technique.name, "a técnica antiga continua no botão")
	check(_send(pid, "combat.path_tech", {"on": true}).ok, "trocar")
	check_eq(_combat.specs.technique(pid).name, ClassPaths.def("boxeador").technique.name)
	_send(pid, "combat.path_tech", {"on": false})
	check_eq(_combat.specs.technique(pid).name, Specs.def("brasa").technique.name)
	_leave()


func test_trying_a_path_changes_nothing() -> void:
	var me := GameSession.local_player_id
	for id: String in ["boxeador", "samurai", "arcanista", "pistoleiro", "carrasco", "bastiao"]:
		var pid := _student("arqueiro", 1)
		var before: Dictionary = _character.sheet(pid).duplicate(true)
		GameSession.local_player_id = pid
		var r := _send(pid, "combat.try_path", {"path": id})
		check(r.ok, "%s: %s" % [id, r.get("error", "")])
		_combat.tick(0.0)
		check(_combat.training.on() and _p().has(pid, "fim"), "caminho emprestado")
		check(CombatClasses.in_domain(CombatClasses.def(ClassPaths.def(id)["class"]), _combat.weapon(pid)), "arma do domínio")
		check_eq(_combat.training.saved(pid).progression, before.progression, "o que vai para o disco")
		check(_send(pid, "combat.technique").ok, "técnica no treino")
		check(_send(pid, "combat.train_leave").ok, "sair")
		_combat.tick(0.0)
		check_eq(_progression(pid), before.progression)
		check_eq(_character.sheet(pid).inventory, before.inventory)
		check_eq(_character.sheet(pid).equipment, before.equipment)
		_leave()
	GameSession.local_player_id = me


func test_panel_shows_every_class() -> void:
	var me := GameSession.local_player_id
	var pid := _student()
	GameSession.local_player_id = pid
	var panel := PathsPanel.new()
	for c in DataRegistry.list_defs("combat_classes"):
		panel.show_class(c.id)
		check_eq(panel.path != "", ClassPaths.LENT.has(c.id), c.id)
		for d in ClassPaths.of_class(c.id):
			panel.show_path(d.id)
			for node: String in ClassPaths.NODES:
				panel._pick(node)
	panel.free()
	_leave()
	GameSession.local_player_id = me
