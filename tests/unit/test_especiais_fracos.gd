extends TestCase
## Módulo 06: os três níveis do especial. O Personalizável começa com a versão fraca,
## ganha a base na segunda missão e a melhoria na última.

const LOOK := {"skin": "feral", "hair": "tranca", "hair_color": "rosa", "eye": "azul", "hat": "chapeu", "outfit": "manto",
	"cloth": "teal", "accessory": "capa", "gear": "palha"}

var _seq := 9000
var _world: GameModule = ModuleRegistry.get_module("world")
var _combat: GameModule = ModuleRegistry.get_module("combat")
var _character: GameModule = ModuleRegistry.get_module("character")


func _init() -> void:
	Unlocks.lending = false


func _send(pid: String, type: String, payload := {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _enter(power: String) -> String:
	GameSession.set_mode(GameSession.Mode.SOLO)
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	check(_send(pid, "character.perform_ritual", {"name": "Zefa", "look": LOOK}).ok, "ritual")
	_character.sheet(pid).identity.power = power
	_world.enter_village(pid, "ardor", 5)
	_world.travel_to("arredores")
	_combat.tick(0.0)
	_combat.enemies.clear()
	return pid


func _powers() -> Array:
	return DataRegistry.list_defs("powers").filter(func(d: Dictionary) -> bool: return not Unlocks.is_prize(Unlocks.owner_of("power", d.id)))


func test_every_special_has_a_weaker_version() -> void:
	for d: Dictionary in _powers():
		var weak := RacePowers.def(d.id, true)
		check(d.has("weak"), d.id)
		check(weak.name != d.name and weak.text != d.text, "%s: mesmo nome ou texto" % d.id)
		check(weak.duration <= d.duration and weak.recharge > d.recharge, "%s: não é pior" % d.id)
		check_eq(RacePowers.def(d.id).name, d.name, "a fraca mexeu na base")


func test_the_mission_turns_it_into_the_base() -> void:
	for d: Dictionary in _powers():
		if d.id == RacePowers.COPY:
			continue
		var pid := _enter(d.id)
		var owner := Unlocks.owner_of("power", d.id)
		check(_send(pid, "combat.power").ok, d.id)
		var p: Dictionary = _combat.player(pid)
		check_eq([p.weak, RacePowers.of(p).name], [true, d.weak.name], d.id)
		_combat._powers.finish(pid)
		check(is_equal_approx(p.power_rest, float(d.weak.recharge)), "%s: recarga %s" % [d.id, p.power_rest])
		p.power_rest = 0.0
		_character.grant_unlock(pid, owner, "passiva")
		_character.grant_unlock(pid, owner, "especial")
		p = _combat.player(pid)
		check(_send(pid, "combat.power").ok, d.id + " base")
		check_eq([p.weak, RacePowers.of(p).name], [false, d.name], d.id)
		_world.leave()


func _foe(pid: String, away: Vector2) -> Dictionary:
	return _combat.enemies[_combat.spawn_enemy("slime", _world.actor(pid).position + away)]


func _run(seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		_combat.tick(0.05)


func test_the_pout_makes_enemies_stop() -> void:
	var pid := _enter("choro")
	var near := _foe(pid, Vector2(30, 0))
	var far := _foe(pid, Vector2(140, 0))
	check(_send(pid, "combat.power").ok, "não fez bico")
	check_eq([near.state, far.state == _combat.State.STUNNED], [_combat.State.STUNNED, false])
	# A força do poder muda com os atributos sorteados no ritual.
	check(absf(near.timer - 2.0 * _combat.player(pid).power_scale) < 0.1, "pena de %s s" % near.timer)
	check_eq(_combat.player(pid).cry, "", "o bico não promete crítico")
	_world.leave()


func test_the_coffee_only_speeds_up() -> void:
	var pid := _enter("hora_extra")
	check(_send(pid, "combat.power").ok, "não tomou café")
	var p: Dictionary = _combat.player(pid)
	check_eq([RacePowers.calling(p), _combat._powers.mod(p, "twin")], [0.0, 0.0], "a chefia não liga e o ataque não dobra")
	check(_combat._powers.mod(p, "speed_pct") >= 10.0 and _combat._powers.mod(p, "haste_pct") >= 20.0, "não acelerou")
	_run(5.2)
	check_eq([p.power, p.after], ["", ""], "o café não cansa")
	_world.leave()


func test_the_failed_hexu_leaves_hat_and_sword() -> void:
	var pid := _enter("hexu")
	var own: Dictionary = _combat.weapon(pid)
	check(own.id != "espada_inferno", own.id)
	check(_send(pid, "combat.power").ok, "não chamou")
	var p: Dictionary = _combat.player(pid)
	check(RacePowers.shape(p).is_empty(), "o corpo continua o mesmo")
	check_eq(_combat.weapon(pid).id, "espada_inferno")
	check(not _combat._powers.untouchable(pid, p) and _combat._powers.mod(p, "taken_pct") < 0.0, "leva metade do dano")
	_run(3.1)
	check_eq([_combat.weapon(pid).id, p.after], [own.id, "hexu"], "a arma volta e vem a ressaca")
	p.power_rest = 0.0
	_character.grant_unlock(pid, "taroba", "passiva")
	_character.grant_unlock(pid, "taroba", "especial")
	check(_send(pid, "combat.power").ok, "não chamou o inteiro")
	p = _combat.player(pid)
	check_eq([p.weak, RacePowers.shape(p).is_empty(), _combat.weapon(pid).id], [false, false, "espada_inferno"], "o inteiro usa a mesma espada")
	p.power = ""
	p.after = "hexu"
	p.echo = Vector2(40, 40)
	check_eq(_combat.weapon(pid).id, "espada_inferno", "a sombra também")
	_world.leave()


## A espada guarda a força da arma coberta, por segundo.
func test_the_sword_keeps_the_strength_of_the_weapon() -> void:
	for w: Dictionary in DataRegistry.list_defs("weapons"):
		if float(w.damage) * maxf(1.0, float(w.get("pellets", 1))) / float(w.interval) < 2.0:
			continue
		var sword: Dictionary = load("res://scripts/combat/inferno.gd").hexu_sword(w)
		check(is_equal_approx(float(sword.damage) / float(sword.interval), float(w.damage) * maxf(1.0, float(w.get("pellets", 1))) / float(w.interval)), w.id)


func test_it_is_always_the_toad() -> void:
	for i in 12:
		var pid := _enter("estouro")
		check(_send(pid, "combat.power").ok, "não virou")
		check_eq(_combat.player(pid).shape, "sapo")
		_run(1.0)
		check(_combat._powers.mod(_combat.player(pid), "speed_pct") > 20.0, "o sapo não ficou ligeiro")
		check(_combat._powers.mod(_combat.player(pid), "damage_pct") < 0.0, "o sapo não ficou fraco")
		_world.leave()


func test_the_small_runes_protect_and_heal() -> void:
	var pid := _enter("invocacao")
	check(_send(pid, "combat.power").ok, "não rezou")
	var p: Dictionary = _combat.player(pid)
	p.hp = 2.0
	p.shield = 0.0
	p.grace = 0.0
	_combat._hurt_player(pid, 5, 4.0, "")
	check_eq([p.hp, p.shield], [2.0, 0.0], "levou dano em cima das runas")
	_run(1.05)
	check(p.hp > 2.9, "não curou meio coração: %s" % p.hp)
	p.hp = float(p.max_hp)
	_run(1.0)
	check(p.shield > 0.9, "inteira, ganha escudo: %s" % p.shield)
	_world.actor(pid).position += Vector2(60, 0)
	p.grace = 0.0
	check(not _combat._powers.untouchable(pid, p), "fora das runas não protege")
	_run(1.2)
	check_eq(p.power, "", "dura 3 s")
	_world.leave()


func test_the_weak_hand_steals_weak_versions() -> void:
	for i in 200:
		check(Jokenpo.POWER not in _combat._powers._draw_powers(1, true), "o Jokenpô não tem versão fraca")
	var drawn := {}
	for i in 300:
		drawn[_combat._powers._draw_powers(1)[0]] = true
	check(drawn.has(Jokenpo.POWER), "a mão inteira também rouba o Jokenpô")
	var pid := _enter(RacePowers.COPY)
	check(_send(pid, "combat.power").ok, "não copiou")
	var p: Dictionary = _combat.player(pid)
	check(p.weak and p.copied, "a cópia é da versão fraca")
	check(is_equal_approx(p.power_scale, _character.stats(pid).power_mult * p.gift_scale * 0.7), "70%% da força: %s" % p.power_scale)
	_combat._powers.finish(pid)
	p.power_rest = 0.0
	_character.grant_unlock(pid, "ratao", "passiva")
	_character.grant_unlock(pid, "ratao", "especial")
	check(_send(pid, "combat.power").ok, "não copiou de novo")
	check(not _combat.player(pid).weak, "a base rouba a versão inteira")
	_world.leave()


## O amigo vê o nome e a duração da versão que a pessoa ligou.
func test_the_friend_sees_the_version() -> void:
	var pid := _enter("hexu")
	check(_send(pid, "combat.power").ok, "não ligou")
	_combat.net_apply(_combat.net_state())
	check_eq(RacePowers.of(_combat.player(pid)).name, DataRegistry.get_def("powers", "hexu").weak.name)
	_world.leave()


## Os quatro que faltavam moram em Igarasselva, e a primeira conversa é o encontro.
func test_people_of_igarasselva_can_be_met() -> void:
	var pid := _enter("choro")
	_world.enter_village(pid, "igarasselva", 5)
	var reach: Dictionary = _world.map.reachable_from(_world.map.spawn)
	for id: String in ["taroba", "peludinho", "mariapolus", "ratao"]:
		var cell: Vector2i = _world.map.npcs[id]
		check([Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT].any(func(d: Vector2i) -> bool: return reach.has(cell + d)), id + " fora de alcance")
		_world.actor(pid).position = VillageMap.center_of(cell) + Vector2(0, 16)
		check(_send(pid, "quests.talk", {"npc": id}).ok, "conversa com " + id)
		check(_send(pid, "quests.choose", {"option": 0}).ok, "resposta a " + id)
		check(Unlocks.met(_character.sheet(pid), id), "não encontrou " + id)
		check_eq(Unlocks.count(_character.sheet(pid), id), 0, "o encontro não dá recompensa")
	_world.leave()
