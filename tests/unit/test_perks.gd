extends TestCase
## Módulo 06: perks temporárias da expedição (docs/design/PERKS.md).

const NEEDS := ["power", "passive", "lineage", "weapon", "companion", "life", "coins", "revive", "coop", "ahead"]
const FIELDS := ["id", "name", "group", "rarity", "text", "gain", "loss", "mods", "params", "needs", "excludes", "waits", "pending"]
## Perks por parte do design, da 2 à 8.
const GROUPS := {"combate": 12, "movimento": 12, "elementos": 12, "amaldicoadas": 12, "cooperacao": 12, "caoticas": 12, "raciais": 14}
const WAITING := ["intimidacao"]

var _seq := 0


func _mod(id: String) -> GameModule:
	return ModuleRegistry.get_module(id)


func _combat() -> GameModule:
	return _mod("combat")


func _gifts() -> Blessings:
	return _combat().blessings


func _perks() -> PerkEffects:
	return _combat().perks


func _hero(lineage := "clt", pid := Ids.new_id(Ids.PREFIX_PLAYER)) -> String:
	_mod("character").load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_seq += 1
	var ritual := {"name": "Zefa", "lineage": lineage}
	if pid == GameSession.local_player_id:
		GameSession.submit_intent("character.perform_ritual", ritual)
	else:
		GameSession.receive_remote_intent(Intent.make("character.perform_ritual", pid, _seq, ritual), pid)
	var attributes: Dictionary = _mod("character").sheet(pid).progression.attributes
	for a: String in attributes:
		attributes[a] = 0
	return pid


## Herói na masmorra clássica, com criaturas só quando o teste pede.
func _enter(lineage := "clt") -> String:
	var pid := _hero(lineage)
	_mod("world").enter_village(pid, "ardor", 5)
	_mod("world").travel_to("masmorra")
	_combat().tick(0.0)
	return pid


func _join(lineage := "clt") -> String:
	var pid := _hero(lineage)
	_mod("world").add_actor(pid)
	_mod("world").place(pid, _mod("world").actor(_mod("world").player_ids()[0]).position)
	_combat().tick(0.0)
	return pid


func _leave() -> void:
	_mod("world").leave()
	_combat().tick(0.0)


func _take(ids: Array) -> void:
	for id: String in ids:
		_gifts()._grant([id, _def(id).rarity])


func _def(id: String) -> Dictionary:
	return DataRegistry.get_def("perks", id)


func _p(pid: String) -> Dictionary:
	return _combat().player(pid)


func _foe(pid: String, away := Vector2(-20, 0), type := "golem") -> Dictionary:
	return _combat().enemies[_combat().spawn_enemy(type, _mod("world").actor(pid).position + away)]


func _kill(pid: String, times := 1) -> void:
	for i in times:
		_combat().companion_hit(pid, _foe(pid, Vector2(-20, 0), "morcego").id, 1.0e6, "")


func _run(seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		_combat().tick(0.05)


func _hurt(pid: String, points: float) -> void:
	_p(pid).grace = 0.0
	_combat()._hurt_player(pid, 1, points, "")


# --- Catálogo


func test_catalog_has_the_whole_design() -> void:
	var defs := DataRegistry.list_defs("perks")
	check_eq(defs.size(), 86)
	var groups := {}
	var names := {}
	for d in defs:
		groups[d.group] = int(groups.get(d.group, 0)) + 1
		check(not names.has(d.name), "nome repetido: %s" % d.name)
		names[d.name] = true
		check(not DataRegistry.has_def("blessings", d.id), "%s já é bênção" % d.id)
		check(d.gain != "" and d.text != "", "%s sem texto" % d.id)
		check(d.rarity in Blessings.RARITIES or d.rarity == Blessings.PENDING, "%s: raridade" % d.id)
		check(d.group != "amaldicoadas" or d.loss != "", "%s sem penalidade" % d.id)
		check(d.keys().all(func(k: String) -> bool: return k in FIELDS), "%s: campo desconhecido" % d.id)
		check(d.needs.keys().all(func(k: String) -> bool: return k in NEEDS), "%s: exigência desconhecida" % d.id)
		check(d.mods.keys().all(func(k: String) -> bool: return k in Blessings.SUMS or k == "hearts_mult"), "%s: atributo desconhecido" % d.id)
		for other: String in d.get("excludes", []):
			check(DataRegistry.has_def("perks", other) or DataRegistry.has_def("blessings", other), "%s exclui %s" % [d.id, other])
		for pair: Array in [["power", "powers"], ["passive", "passives"], ["lineage", "lineages"]]:
			if d.needs.has(pair[0]):
				check(DataRegistry.has_def(pair[1], d.needs[pair[0]]), "%s pede %s" % [d.id, d.needs[pair[0]]])
	check_eq(groups, GROUPS)
	check_eq(defs.filter(func(d: Dictionary) -> bool: return d.has("waits")).map(func(d: Dictionary) -> String: return d.id), WAITING)


func test_approved_rarity_chances_stay() -> void:
	check_eq(DataRegistry.get_def("balance", "bencaos").chances, {"comum": 40.0, "raro": 35.0, "epico": 20.0, "lendario": 5.0})


# --- Oferta


func test_offers_never_repeat_nor_show_useless_perks() -> void:
	var pid := _enter()
	for expedition in 40:
		_gifts().reset()
		var seen := {}
		for turn in 12:
			_gifts()._open()
			var options: Array = _gifts().offer.options
			check_eq(options.size(), 3)
			check_eq(_gifts().offer.looks.size(), 3, "um visual por opção")
			for o: Array in options:
				check(not (Blessings.is_perk(o) and seen.has(o[0])), "%s voltou" % o[0])
				check(o[0] not in WAITING, "%s ainda não funciona" % o[0])
				check(not Blessings.is_perk(o) or Blessings.is_owner(_def(o[0]).needs, pid), "%s não serve" % o[0])
				check(not Blessings.is_perk(o) or not _def(o[0]).needs.has("coop"), "%s sozinho" % o[0])
			var pick: Array = options[turn % 3]
			seen[pick[0]] = true
			_gifts()._grant(pick)
			_gifts().offer = {}
	_leave()


## O visual tem sorteio próprio: não muda o que a masmorra sorteia.
func test_looks_do_not_touch_the_game_dice() -> void:
	_enter()
	var dice: RandomNumberGenerator = _combat().rng
	var saved := dice.state
	_gifts()._open()
	var first: Array = _gifts().offer.options
	var after := dice.state
	var look: Array = _gifts().offer.looks
	_gifts()._look_rng.seed = 99
	dice.state = saved
	_gifts()._open()
	check_eq(_gifts().offer.options, first, "mesmo sorteio, mesmas perks")
	check_eq(dice.state, after)
	check(_gifts().offer.looks != look, "o visual pode mudar")
	_leave()


func test_compatibility() -> void:
	var pid := _enter("crianca")
	check(_gifts().allowed(_def("birra")), "Birra é da Criança")
	for id: String in ["reciclagem", "promocao", "malandro_nato", "furia_absoluta", "irmaos_guerra", "elo_espiritual", "oxe_voltei"]:
		check(not _gifts().allowed(_def(id)), "%s apareceu" % id)
	var friend := _join("mendigo")
	for id: String in ["irmaos_guerra", "medico_campo", "ate_o_fim", "reciclagem", "sucata_reforcada"]:
		check(_gifts().allowed(_def(id)), "%s serve ao grupo" % id)
	_take(["reciclagem"])
	check(_perks().has(friend, "reciclagem") and not _perks().has(pid, "reciclagem"), "perk racial só para o dono")
	check(not _gifts().allowed(_def("reciclagem")), "já escolhida")
	_take(["combustao"])
	check(_gifts()._excluded("brasa"), "Combustão e Crítico em Brasa")
	_mod("world").remove_actor(friend)
	_leave()


## A maior linha de sinergia que o cartão desta perk pode mostrar.
func _pair_line(id: String) -> String:
	return PerksPage.pair_text(id, DataRegistry.list_defs("perks").filter(func(d: Dictionary) -> bool: return d.id != id).map(
		func(d: Dictionary) -> Array: return [d.id, d.rarity]), "")


## Todo texto cabe no cartão, e o visual só depende da semente.
func test_cards_and_elixirs() -> void:
	var font: Font = PerksPage.FONT
	var card: Vector2 = (load("res://scripts/ui/village_scene.gd") as GDScript).get_script_constant_map().CARD
	for d in DataRegistry.list_defs("perks"):
		var tall := 24.0 + ElixirArt.SIZE.y * 2
		for line: Array in [[d.name, 16], ["Raridade a definir", 8], [d.text, 8], [d.gain, 8], ["Penalidade: " + d.loss if d.loss != "" else "", 8],
				[Blessings.preview([d.id, d.rarity], {"max_hp": 20, "max_shield": 10}), 8], [_pair_line(d.id), 8], ["2 votos", 8]]:
			if line[0] != "":
				tall += 5.0 + font.get_multiline_string_size(line[0], HORIZONTAL_ALIGNMENT_CENTER, card.x - 24.0, line[1]).y
		check(tall <= card.y, "%s passa do cartão: %d" % [d.id, tall])
	for value in 300:
		check_eq(ElixirArt.pick(value), ElixirArt.pick(value))
		var three := ElixirArt.seeds([value, value, value]).map(func(s: int) -> Dictionary: return ElixirArt.pick(s))
		check(three[0].frasco != three[1].frasco and three[1].frasco != three[2].frasco and three[0].liquido != three[2].liquido, "frascos iguais")
		check_eq(ElixirArt.texture(three[0]).get_size(), Vector2(ElixirArt.SIZE))


# --- Atributos


func test_life_changes_follow_the_order_and_round_up() -> void:
	var pid := _enter()
	var base: int = _mod("character").stats(pid).max_hp
	_take(["coracao_divino", "alma_blindada"])
	check_eq(_mod("character").stats(pid).max_hp, base * 2 - 4, "dobra e depois tira")
	_gifts().reset()
	_take(["alma_blindada", "coracao_divino"])
	check_eq(_mod("character").stats(pid).max_hp, (base - 4) * 2, "tira e depois dobra")
	_gifts().reset()
	_take(["veloz_fragil", "pacto_abismo"])
	check_eq(_mod("character").stats(pid).max_hp, 2 * ceili((base - 2) / 4.0), "meio coração não existe")
	_gifts().reset()
	_take(["pacto_abismo", "alma_blindada", "veloz_fragil"])
	check(_mod("character").stats(pid).max_hp >= 2, "mínimo de um coração")
	check(_p(pid).hp <= _p(pid).max_hp and _p(pid).max_hp >= 2, "vida acima do limite")
	_leave()


func test_limits() -> void:
	var pid := _enter()
	_take(["canhao_vidro", "corpo_vidro"])
	check(_mod("character").stats(pid).max_shield >= 0, "escudo negativo")
	_mod("character").sheet(pid).progression.attributes["sor"] = 100
	check(_combat()._stats(pid).crit_pct <= float(CharacterRules.balance().crit_max), "teto do crítico")
	_take(["casca_grossa"])
	check(is_equal_approx(_perks().taken_mult(pid), 0.85 * 1.3), "reduções e aumentos multiplicam")
	check_eq(CharacterRules.round_damage(2.0 * 0.85, 0.69), 2, "sorteio da parte quebrada")
	check_eq(CharacterRules.round_damage(2.0 * 0.85, 0.71), 1)
	_leave()


func test_coracao_divino_heals_everything() -> void:
	var pid := _enter()
	_p(pid).hp = 1.0
	_take(["coracao_divino"])
	check_eq(_p(pid).hp, float(_p(pid).max_hp))
	_leave()


func test_everything_ends_with_the_expedition() -> void:
	var pid := _enter()
	var before: Dictionary = _mod("character").stats(pid)
	var saved: String = var_to_str(_mod("character").sheet(pid))
	var speed: float = _mod("world").actor(pid).speed_factor
	_take(["pe_de_vento", "corpo_vidro", "alma_blindada", "coracao_divino", "imortalidade_imperfeita", "buraco_negro", "aprendizado_rapido"])
	_hurt(pid, 1.0e4)
	check(_perks().shield_lost(pid), "reviveu sem escudo")
	check_eq(var_to_str(_mod("character").sheet(pid)), saved, "nada temporário na ficha")
	_perks().things.append({"kind": "esfera", "owner": pid, "pos": Vector2.ZERO, "left": 9.0})
	_mod("world").travel_to("arredores")
	_combat().tick(0.05)
	check_eq(_mod("character").stats(pid), before)
	check_eq(_mod("world").actor(pid).speed_factor, speed, "movimento")
	check(_perks().things.is_empty() and not _perks().shield_lost(pid) and _gifts().picks.is_empty(), "sobrou efeito")
	check_eq(_p(pid).max_shield, before.max_shield)
	_leave()


func test_a_perk_can_be_removed() -> void:
	var pid := _enter()
	var before: Dictionary = _mod("character").stats(pid)
	_take(["coracao_divino", "pe_de_vento"])
	_gifts().remove("coracao_divino")
	_gifts().remove("pe_de_vento")
	check_eq(_mod("character").stats(pid), before)
	check_eq(_p(pid).hp, float(before.max_hp), "a vida volta ao limite")
	_leave()


# --- Combate


func test_damage_bonuses() -> void:
	var pid := _enter()
	var p := _p(pid)
	check_eq(_perks().damage_pct(pid), 0.0)
	_take(["furia_crescente"])
	_kill(pid, 7)
	check_eq(_perks().damage_pct(pid), 25.0, "até 25%")
	_perks().state(pid).room = 77
	_combat().tick(0.0)
	check_eq(_perks().damage_pct(pid), 0.0, "zera em outra sala")
	_take(["ultimo_suspiro", "instinto_berserker"])
	p.shield = 1.0
	p.hp = 2.0
	check_eq(_perks().damage_pct(pid), 50.0)
	p.shield = 0.0
	check_eq(_perks().damage_pct(pid), 100.0, "somam entre si")
	_take(["carrasco", "canhao_vidro", "precisao_mortal", "lamina_longa"])
	var e := _foe(pid)
	check_eq(_perks().foe_mult(pid, e), 1.0)
	e.hp = e.max_hp / 5.0
	check(is_equal_approx(_perks().foe_mult(pid, e), 1.3), "Carrasco")
	check_eq(_perks().crit_mult(pid, 2.0), 2.5)
	check_eq([_perks().weapon_mult(pid, {"kind": "projetil"}), _perks().weapon_mult(pid, {"kind": "corpo"})], [1.75, 1.0])
	check(is_equal_approx(_perks().range_mult(pid, {"kind": "corpo"}), 1.4), "Lâmina Longa")
	_leave()


func test_kills_heal_and_shield() -> void:
	var pid := _enter("ratao")
	var p := _p(pid)
	_take(["coracao_divino", "vampirismo", "escudo_vampirico", "alma_blindada"])
	p.hp = 1.0
	p.shield = 0.0
	var e := _foe(pid)
	for i in 9:  # direto na perk: subir de nível também cura
		_perks().won(pid, e)
	check_eq([p.hp, p.shield], [1.0, 2.0])
	_perks().won(pid, e)
	check_eq([p.hp, p.shield], [3.0, 4.0])
	_leave()


func test_shield_break_and_counter() -> void:
	var pid := _enter()
	var p := _p(pid)
	_take(["alma_blindada", "coracao_divino", "escudo_emergencia", "caranguejao", "contra_ataque", "visse"])
	var e := _foe(pid)
	var from: float = e.pos.distance_to(_mod("world").actor(pid).position)
	p.shield = 1.0
	_hurt(pid, 2.0)
	check(p.grace >= 2.0, "Escudo de Emergência")
	check_eq(_perks().things.filter(func(t: Dictionary) -> bool: return t.kind == "caranguejo").size(), 1)
	check(e.pos.distance_to(_mod("world").actor(pid).position) >= from, "Visse empurra")
	_perks().tick(0.0)
	check(e.hp < e.max_hp, "a onda fere")
	p.shield = 1.0
	_hurt(pid, 2.0)
	check(p.grace < 2.0, "recarga de 30 s")
	_leave()


func test_elements() -> void:
	var pid := _enter()
	_take(["combustao", "inferno"])
	var e := _foe(pid)
	_perks().burn(pid, e, true)
	check(e.wounds.queimadura.left >= 3.0, "crítico queima 3 s")
	_combat().wound(e, pid, "queimadura", "fogo", 1.0)
	check(e.wounds.queimadura.left >= 3.0, "queimadura mais curta não encurta")
	_take(["congelamento", "corrente_eletrica"])
	var frozen := 0
	for i in 400:
		frozen += int(_perks().freeze(pid) == 2.0)
	check(frozen > 25 and frozen < 110, "15%% de congelar: %d em 400" % frozen)
	_leave()


## Uma explosão derruba outra criatura, que explode depois: cada uma paga uma vez.
func test_chain_explosions_pay_once() -> void:
	var pid := _enter()
	_take(["explosao_cadeia", "calamidade", "alma_blindada"])
	for turn in 30:
		_p(pid).shield = float(_p(pid).max_shield)
		var before: int = _p(pid).kills
		for i in 5:
			_foe(pid, Vector2(-20 + i * 8, 0), "morcego").hp = 1.0
		var alive: Array = _combat().enemies.values().filter(func(e: Dictionary) -> bool: return e.state != _combat().State.DEFEATED)
		_combat().companion_hit(pid, alive[0].id, 1.0e6, "")
		for i in 8:
			_perks().tick(0.0)
		var dead: int = alive.filter(func(e: Dictionary) -> bool: return e.state == _combat().State.DEFEATED).size()
		check_eq(_p(pid).kills - before, dead, "vitórias contadas")
		_combat().enemies.clear()
	check(_p(pid).shield >= 0.0, "a Calamidade não deixa escudo negativo")
	_leave()


func test_calamity_waits_for_shield() -> void:
	var pid := _enter()
	_take(["calamidade"])
	_p(pid).shield = 0.0
	_kill(pid, 12)
	check_eq(int(_perks().state(pid).counts.calamidade), 10, "fica pronta")
	_p(pid).max_shield = 4
	_p(pid).shield = 3.0
	_kill(pid)
	check_eq(_p(pid).shield, 1.0, "gasta um ponto")
	_leave()


func test_things_on_the_ground() -> void:
	var pid := _enter()
	_take(["buraco_negro", "banana_cosmica", "galinha", "molejo", "pe_de_sabao"])
	_kill(pid, 15)
	check_eq(_perks().things.map(func(t: Dictionary) -> String: return t.kind), ["esfera"])
	_perks().things.clear()
	var e := _foe(pid, Vector2(-40, 0), "slime")
	for i in 10:
		_perks().attacked(pid, e.pos)
	check_eq(_perks().things.size(), 1, "dez ataques, uma banana")
	var hp: float = e.hp
	for i in 12:
		_perks().tick(0.05)
	check(e.hp < hp or e.state == _combat().State.DEFEATED, "a banana explode")
	_combat().enemies.clear()
	e = _foe(pid, Vector2(-30, 0), "slime")
	e.hen = 5.0
	_p(pid).cooldown = 1.0e6
	var life: float = _p(pid).hp + _p(pid).shield
	_run(4.0)
	check_eq(_p(pid).hp + _p(pid).shield, life, "galinha não ataca")
	_combat().enemies.clear()
	_perks().things = [{"kind": "copia", "owner": pid, "pos": _mod("world").actor(pid).position + Vector2(20, 0), "left": 3.0}]
	e = _foe(pid, Vector2(30, 0), "slime")
	check(_combat()._foe_of(e).has("decoy"), "a cópia distrai")
	_perks().things = [{"kind": "sabao", "owner": pid, "pos": e.pos, "left": 3.0, "hit": {}}]
	_perks().tick(0.05)
	check_eq(e.state, _combat().State.STUNNED, "escorregou")
	_leave()


func test_projectiles() -> void:
	var pid := _enter()
	_take(["ricochete", "tiro_duplo"])
	check_eq(_perks().bounces(pid), 2, "um do Ricochete e um da Bala Perdida")
	var room: Dictionary = _mod("world").map.rooms[0]
	var bow: Dictionary = DataRegistry.list_defs("weapons").filter(func(w: Dictionary) -> bool: return w.kind == "projetil")[0].duplicate()
	bow.range = 4000
	_combat().shoot(pid, bow, VillageMap.center_of(room.rect.get_center()), Vector2.UP, "", 1.0)
	var bounced := false
	for i in 600:  # o centro da sala pode dar num corredor comprido
		_combat()._tick_shots(0.02)
		if _combat().shots.is_empty():
			break
		bounced = bounced or _combat().shots[0].vel.y > 0.0
	check(bounced and _combat().shots.is_empty(), "bate uma vez e some na segunda")
	_leave()


# --- Morte e retorno


func test_second_chance_once() -> void:
	var pid := _enter()
	_take(["segunda_chance"])
	_hurt(pid, 1.0e4)
	check_eq([_p(pid).down, _p(pid).hp], [false, 2.0])
	_hurt(pid, 1.0e4)
	check(_p(pid).down, "só uma vez")
	_leave()


## Cada volta gasta uma defesa por golpe, na ordem poder, Segunda Chance, Imortalidade.
func test_resurrections_do_not_stack_on_one_hit() -> void:
	var pid := _enter()
	_take(["segunda_chance", "imortalidade_imperfeita", "fenix"])
	_hurt(pid, 1.0e4)
	check_eq(_p(pid).hp, 2.0, "primeiro a Segunda Chance")
	_hurt(pid, 1.0e4)
	check_eq([_p(pid).hp, _p(pid).max_shield], [float(_p(pid).max_hp), 0], "depois a Imortalidade")
	check(_p(pid).grace >= 5.0, "Fênix protege por 5 s")
	_take(["alma_blindada"])
	check_eq(_combat()._stats(pid).max_shield, 0, "escudo novo não devolve o perdido")
	_perks().leave_floor()
	_hurt(pid, 1.0e4)
	check(_p(pid).down, "outro andar não devolve a chance")
	_leave()


# --- Poder de Raça


func test_power_time_and_recharge() -> void:
	var pid := _enter("crianca")
	var d := RacePowers.def("choro")
	_take(["chororo", "ascensao", "eterno_cansaco", "sangue_divino", "sobrecarga_divina"])
	check(_combat()._powers.use(pid).ok, "Choro")
	check(is_equal_approx(RacePowers.time_of(_p(pid)), (float(d.duration) + 3.0) * 2.25), "segundos antes dos percentuais")
	_combat()._powers.finish(pid)
	check(is_equal_approx(_p(pid).power_rest, float(d.recharge) * 0.8 * 1.5), "recarga")
	_take(["frenesi"])
	var rest: float = _p(pid).power_rest
	_kill(pid)
	check(is_equal_approx(_p(pid).power_rest, rest - 1.0), "Frenesi")
	_leave()


func test_racial_extension_has_a_limit() -> void:
	for pair: Array in [["mendigo", "reciclagem", "robo_lixo"], ["mariapolus", "cacada_selvagem", "estouro"], ["hexo", "", ""]]:
		var owner := ""
		for l in DataRegistry.list_defs("lineages"):
			if l.get("power", "") == pair[2] and pair[2] != "":
				owner = l.id
		if owner == "":
			continue
		var pid := _enter(owner)
		_take([pair[1]])
		check(_combat()._powers.use(pid).ok, pair[2])
		var left: float = _p(pid).power_left
		_kill(pid, 8)
		check(is_equal_approx(_p(pid).power_left, left + 5.0), "%s: até 5 s" % pair[1])
		_leave()


## O dobro de potência não pode deixar uma forma imune nem piorar o que é ruim.
func test_overload_keeps_forms_vulnerable() -> void:
	for l in DataRegistry.list_defs("lineages"):
		if l.get("power", "") == "":
			continue
		var pid := _enter(l.id)
		_take(["sobrecarga_divina"])
		_combat()._powers.use(pid)
		var p := _p(pid)
		var pct: float = _combat()._powers.mod(p, "taken_pct")
		check(pct == 0.0 or _perks().form_taken(p, pct) >= PerkEffects.LEAST_TAKEN - 0.001, "%s ficou imune" % l.id)
		_leave()


# --- Grupo, rede e recompensas


func test_group_perks() -> void:
	var a := _enter()
	var b := _join()
	_take(["irmaos_guerra", "medico_campo", "ate_o_fim"])
	check_eq(_perks().damage_pct(a), 15.0)
	check(is_equal_approx(_perks().taken_mult(b), 0.85), "defesa do grupo")
	check_eq([_combat().downed.help_time(a), _perks().help_time(a, 4.0)], [6.0, 3.0])
	_p(b).down = true
	check_eq(_perks().damage_pct(a), 40.0, "caído não conta como próximo, mas dá Até o Fim")
	_mod("world").remove_actor(b)
	_leave()


func test_rewards() -> void:
	var pid := _enter("ratao")
	_take(["midas"])
	check_eq(_perks().give_coins(pid, 5.0, false), 10)
	_take(["mao_de_ouro"])
	var total := 0
	for i in 1000:
		total += _perks().give_coins(pid, 1.0, true)
	check(total > 2400 and total < 2800, "1 moeda x1,3 x2, mil vezes: %d" % total)
	_take(["mochileiro"])
	total = 0
	for i in 1000:
		total += _perks().materials(1)
	check(total > 1200 and total < 1400, "materiais: %d" % total)
	_leave()


func test_net_state_shows_perks_to_clients() -> void:
	var pid := _enter()
	_take(["pe_de_vento"])
	_perks().things.append({"kind": "sombra", "owner": pid, "pos": Vector2(9, 9), "left": 3.0, "beat": 0.0, "points": 2.0})
	_foe(pid).hen = 2.0
	_gifts()._open()
	_p(pid).power_time = 12.0
	var data: Dictionary = bytes_to_var(var_to_bytes(_combat().net_state()))
	var picks: Array = _gifts().picks.duplicate(true)
	_combat().net_apply(data)
	check_eq(_gifts().picks, picks)
	check_eq(_gifts().offer.looks.size(), 3, "todos veem o mesmo frasco")
	check_eq(_perks().things[0].kind, "sombra")
	check_eq(_p(pid).power_time, 12.0)
	check_eq(_combat().enemies.values()[-1].hen, 2.0)
	_combat().net_clear()
	check(_perks().things.is_empty(), "sobrou ajudante")
	_leave()


## Todas juntas, com todas as linhagens: nenhum limite quebra e nada trava.
func test_every_perk_together() -> void:
	for l in DataRegistry.list_defs("lineages"):
		var pid := _enter(l.id)
		var mate := _join(l.id)
		for d in DataRegistry.list_defs("perks"):
			if not d.has("waits"):
				_take([d.id])
		for turn in 6:
			for who: String in [pid, mate]:
				_combat()._powers.use(who)
				for i in 4:
					_foe(who, Vector2(-20 + 12 * i, 14), "slime")
				_hurt(who, 2.0)
			_run(1.0)
			for who: String in [pid, mate]:
				var p := _p(who)
				check(p.max_hp >= 2 and p.hp <= p.max_hp and p.hp >= 0.0, "%s: vida %s/%s" % [l.id, p.hp, p.max_hp])
				check(p.shield >= 0.0 and p.shield <= maxf(0.0, p.max_shield), "%s: escudo %s/%s" % [l.id, p.shield, p.max_shield])
				check(_combat()._stats(who).crit_pct <= float(CharacterRules.balance().crit_max) + _combat()._powers.mod(p, "crit_pct"), "crítico %s" % _combat()._stats(who).crit_pct)
				check(_perks().taken_mult(who) > 0.0, "imune")
				check(is_finite(p.power_left) and p.power_rest >= 0.0, "recarga")
		check(_perks().things.size() < 200, "coisas demais em campo: %d" % _perks().things.size())
		_mod("world").remove_actor(mate)
		_leave()
	_mod("character").unload_all()
