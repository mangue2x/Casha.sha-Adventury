extends GameModule
## Módulo 03 — Personagem e famílias.
## Guarda as fichas da sessão (player_id -> save do jogador) e valida no host
## o Ritual da Casha, o gasto de pontos de atributo e a evolução de habilidades.

const RITUAL_PENDING := "ritual_pending"

var _sheets: Dictionary = {}
var _blessing: Dictionary = {}  # bônus da expedição, iguais para o grupo
var _rosters: Dictionary = {}   # host: amigo -> personagens que o aparelho dele liberou


func _init() -> void:
	id = "character"
	agent = 3
	title = "Personagem e famílias"
	version = "0.50.0"
	status = Status.WIP
	dependencies = ["core"]


func setup() -> void:
	GameSession.register_handler("character.perform_ritual", _on_perform_ritual)
	GameSession.register_handler("character.finish_ritual", _on_finish_ritual)
	GameSession.register_handler("character.spend_points", _on_spend_points)
	GameSession.register_handler("character.set_build", _on_set_build)
	GameSession.register_handler("character.powers_seen", _on_powers_seen)
	GameSession.register_handler("character.set_cloth", _on_set_cloth)
	GameSession.register_handler("character.set_look", _on_set_look)
	GameSession.register_handler("character.set_casual", _on_set_casual)
	GameSession.register_handler("character.dress_friend", _on_dress_friend)
	GameSession.register_handler("character.evolve", _on_evolve)
	GameSession.register_handler("character.reset_skills", _on_reset_skills)


## Entrega ao módulo a ficha carregada do save (ou nova, sem identidade).
func load_sheet(sheet: Dictionary) -> void:
	_sheets[str(sheet.player_id)] = sheet
	ClassPaths.clean(sheet.progression)
	Evolution.sync(sheet.progression)
	Armor.prepare(sheet)
	Unlocks.prepare(sheet)
	if sheet.player_id == GameSession.local_player_id:
		Roster.learn(sheet)


func unload_all() -> void:
	_sheets.clear()


func sheet(player_id: String) -> Dictionary:
	return _sheets.get(player_id, {})


## Valores de combate da ficha, sem elixires nem arma.
func stats(player_id: String) -> Dictionary:
	var s := sheet(player_id)
	var attributes: Dictionary = s.get("progression", {}).get("attributes", {})
	var gift := _gift(player_id)
	if gift.has("attributes"):
		attributes = attributes.duplicate()
		for a: String in attributes:
			attributes[a] = int(attributes[a]) + int(gift.attributes)
	var armor := Armor.bonus(s)
	var out := CharacterRules.derived(attributes, lineage(player_id), armor.defense)
	for step: Array in gift.get("life", []):
		# A vida é sempre em corações inteiros, arredondada para cima, e nunca menos de um.
		out.max_hp = maxi(2, out.max_hp + 2 * int(step[1]) if step[0] == "hearts" else 2 * ceili(out.max_hp * step[1] / 2.0))
	out.max_shield = maxi(0, out.max_shield + 2 * int(gift.get("shield", 0)) + 2 * int(armor.shield))
	out.max_alcoholism += int(gift.get("alcoholism", 0))
	out.damage_bonus += 2 * int(gift.get("damage", 0))
	out.crit_pct = minf(float(CharacterRules.balance().crit_max), out.crit_pct + float(gift.get("crit_pct", 0.0)))
	out.speed += float(gift.get("speed_pct", 0.0)) / 100.0
	out.speed += (trait_of(player_id, "speed_pct") + armor.speed_pct) / 100.0
	out.dodge_wait *= 1.0 + trait_of(player_id, "dodge_wait_pct") / 100.0
	out.heal_mult *= 1.0 + trait_of(player_id, "heal_taken_pct") / 100.0
	out.power_mult += trait_of(player_id, "power_pct") / 100.0
	out.elixir_power *= 1.0 + trait_of(player_id, "elixir_pct") / 100.0
	out.elixir_duration *= 1.0 + trait_of(player_id, "elixir_pct") / 100.0
	return out


## Quem está fora do mundo não leva os bônus da expedição.
func _gift(player_id: String) -> Dictionary:
	return {} if ModuleRegistry.get_module("world").actor(player_id).is_empty() else _blessing


## Bônus temporários da expedição, à parte das evoluções permanentes da ficha.
## Nunca vão para o save. Só o host chama.
func set_blessing(mods: Dictionary) -> void:
	_blessing = mods


func lineage(player_id: String) -> Dictionary:
	return DataRegistry.get_def("lineages", str(sheet(player_id).get("identity", {}).get("lineage", "")))


func passive(player_id: String) -> Dictionary:
	return DataRegistry.get_def("passives", str(_choice(player_id, "passive")))


## Id do Poder de Raça, ou "" se o Personalizável ainda não tem nenhum.
func power(player_id: String) -> String:
	return str(_choice(player_id, "power"))


## Só o Personalizável guarda escolhas próprias; os outros usam as da linhagem.
func _choice(player_id: String, key: String) -> String:
	return str((sheet(player_id).get("identity", {}) as Dictionary).get(key, lineage(player_id).get(key, "")))


## Soma do modificador `key` na vantagem, na fraqueza, na passiva e nos
## aprimoramentos. 0 se não houver.
func trait_of(player_id: String, key: String) -> float:
	var out := float(lineage(player_id).get("mods", {}).get(key, 0.0)) + float(passive(player_id).get("mods", {}).get(key, 0.0))
	var levels := Evolution.levels(sheet(player_id).get("progression", {}))
	for id: String in levels:
		out += float(upgrade(player_id, id).get("mods", {}).get(key, 0.0)) * int(levels[id])
	return out


## Aprimoramento como vale para este personagem: os raciais mudam conforme o
## poder ou a passiva em uso.
func upgrade(player_id: String, id: String) -> Dictionary:
	var d := DataRegistry.get_def("upgrades", id)
	match d.get("by", ""):
		"power":
			return d.variants.get(power(player_id), {})
		"passive":
			return d.variants.get(str(_choice(player_id, "passive")), {})
	return d


## Só o host chama. Moedas que já eram de outro jogador não contam como ganhas.
func add_coins(player_id: String, amount: int, earned := true) -> void:
	if GameSession.is_authority() and has_character(player_id):
		var p: Dictionary = sheet(player_id).progression
		p["coins"] = int(p.get("coins", 0)) + amount
		if earned:
			ModuleRegistry.get_module("combat").chronicle.add(player_id, "coins", amount)


## Só o host chama. Sem saldo, não gasta nada e retorna false.
func spend_coins(player_id: String, amount: int) -> bool:
	if amount < 0 or not GameSession.is_authority() or not has_character(player_id):
		return false
	var p: Dictionary = sheet(player_id).progression
	# O que um ladrão levou não dá para gastar até voltar.
	if ModuleRegistry.get_module("shops").coins(player_id) < amount:
		return false
	p["coins"] = int(p.get("coins", 0)) - amount
	return true


func has_character(player_id: String) -> bool:
	return not (sheet(player_id).get("identity", {}) as Dictionary).is_empty()


## Dá experiência a um personagem. Só o host chama.
func grant_xp(player_id: String, amount: int) -> int:
	if not GameSession.is_authority() or not has_character(player_id):
		return 0
	var s := sheet(player_id)
	var purse := int(s.progression.get("coins", 0))
	var gained := CharacterRules.grant_xp(s.progression, amount,
		int(s.identity.bonus.learning_pct) + int(trait_of(player_id, "xp_pct")) + int(_gift(player_id).get("xp_pct", 0.0)),
		str(s.identity.lineage))
	# No nível máximo, a experiência vira moeda.
	ModuleRegistry.get_module("combat").chronicle.add(player_id, "coins", int(s.progression.get("coins", 0)) - purse)
	if gained > 0:
		Evolution.sync(s.progression)
		EventBus.player_leveled_up.emit(player_id, int(s.progression.level))
	return gained


func _on_perform_ritual(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not _sheets.has(pid):
		return Intent.fail("no_sheet")
	if has_character(pid):
		return Intent.fail("ritual_already_done")
	if typeof(intent.payload.get("name")) != TYPE_STRING:
		return Intent.fail("bad_name")
	var name := Ritual.clean_name(intent.payload.name)
	if name.is_empty():
		return Intent.fail("bad_name")
	var lineage: Variant = intent.payload.get("lineage", "")
	if typeof(lineage) != TYPE_STRING or (lineage != "" and not DataRegistry.has_def("lineages", lineage)):
		return Intent.fail("bad_lineage")
	var look: Variant = intent.payload.get("look", {})
	if look is Dictionary and look.is_empty():
		look = {}
	elif not Ritual.is_look(look):
		return Intent.fail("bad_look")
	if look.is_empty():
		var free := roster(pid)
		if free.is_empty() or (lineage != "" and lineage not in free):
			return Intent.fail("locked_character")
		if lineage == "" and free.size() < DataRegistry.list_ids("lineages").size():
			lineage = free.pick_random()  # sorteia só entre os que a pessoa liberou
	# A seed é sorteada pelo host e nunca vem do jogador.
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var result := Ritual.perform(name, rng.randi(), lineage if look.is_empty() else "", look)
	var s := sheet(pid)
	s.identity = result.identity
	Unlocks.prepare(s)
	s.progression = {"level": 1, "xp": 0, "points": 0, "coins": 0, "attributes": result.attributes, "mastery": {}}
	Evolution.sync(s.progression)
	s.journal.biography = result.biography
	# O resultado é gravado antes da cerimônia: se o jogo fechar no meio dela, a
	# campanha reabre na ficha, com esta mesma identidade.
	if intent.payload.get("ceremony") is bool and intent.payload.ceremony:
		s.journal[RITUAL_PENDING] = true
	s.location.region_id = result.identity.region
	EventBus.character_created.emit(pid)
	return Intent.ok({"player_id": pid, "identity": s.identity.duplicate(true),
		"progression": s.progression.duplicate(true), "biography": result.biography})


## Quem pediu a cerimônia ainda não passou da ficha?
func ritual_pending(player_id: String) -> bool:
	return has_character(player_id) and sheet(player_id).get("journal", {}).has(RITUAL_PENDING)


func _on_finish_ritual(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not has_character(pid):
		return Intent.fail("no_character")
	sheet(pid).journal.erase(RITUAL_PENDING)
	return Intent.ok({"player_id": pid})


func _on_spend_points(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not has_character(pid):
		return Intent.fail("no_character")
	var p: Dictionary = intent.payload
	if typeof(p.get("attribute")) != TYPE_STRING or typeof(p.get("amount")) not in [TYPE_INT, TYPE_FLOAT]:
		return Intent.fail("bad_payload")
	var err := CharacterRules.spend_points(sheet(pid).progression, p.attribute, int(p.amount))
	if err != "":
		return Intent.fail(err)
	return Intent.ok({"player_id": pid, "progression": sheet(pid).progression.duplicate(true)})


## Evolui um aprimoramento. `level` é o nível que o jogador viu e quer comprar.
func _on_evolve(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not has_character(pid):
		return Intent.fail("no_character")
	var id: Variant = intent.payload.get("upgrade")
	var to: Variant = intent.payload.get("level")
	if typeof(id) != TYPE_STRING or typeof(to) not in [TYPE_INT, TYPE_FLOAT]:
		return Intent.fail("bad_payload")
	if DataRegistry.get_def("upgrades", id).get("companion", false) and not has_companion(pid):
		return Intent.fail("no_companion")
	if upgrade(pid, id).is_empty() and DataRegistry.has_def("upgrades", id):
		return Intent.fail("power_locked")  # sem passiva ou sem poder não há o que evoluir
	var err := Evolution.buy(sheet(pid).progression, id, int(to))
	if err != "":
		return Intent.fail(err)
	EventBus.skills_changed.emit(pid)
	return Intent.ok({"player_id": pid, "upgrade": id, "level": int(to)})


## Devolve todos os pontos. Só na cidade, antes de uma expedição.
func _on_reset_skills(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not has_character(pid):
		return Intent.fail("no_character")
	if not in_city(pid):
		return Intent.fail("not_in_city")
	Evolution.reset(sheet(pid).progression)
	EventBus.skills_changed.emit(pid)
	return Intent.ok({"player_id": pid})


func has_companion(player_id: String) -> bool:
	return str(sheet(player_id).get("companions", {}).get("active", "")) != ""


# --- Desbloqueios (docs/design/DESBLOQUEIOS.md)


## Personagens fixos que este jogador pode escolher. O amigo manda a lista dele ao
## entrar na sala; ela nunca vem junto do pedido do ritual.
func roster(player_id: String) -> Array:
	return Roster.list() if player_id == GameSession.local_player_id or Roster.everyone else _rosters.get(player_id, [])


func set_roster(player_id: String, raw: Variant) -> void:
	_rosters[player_id] = Roster.clean(raw)


## Encontrou ou resgatou alguém: as missões dele passam a poder ser oferecidas, e
## nada mais. Só o host chama.
func meet(player_id: String, lineage_id: String) -> bool:
	if not GameSession.is_authority() or not has_character(player_id) or not Unlocks.meet(sheet(player_id), lineage_id):
		return false
	EventBus.character_met.emit(player_id, lineage_id)
	return true


## Entrega uma das quatro recompensas de um personagem. É por aqui que as missões
## liberam cada uma. Retorna "" ou um código de erro. Só o host chama.
func grant_unlock(player_id: String, lineage_id: String, step: String) -> String:
	if not GameSession.is_authority():
		return "not_authority"
	if not has_character(player_id):
		return "no_character"
	var s := sheet(player_id)
	var err := Unlocks.grant(s, lineage_id, step)
	if err != "":
		return err
	var key: String = {"passiva": "passive", "especial": "power"}.get(step, "")
	# O especial base toma o lugar de uma versão fraca de outro personagem.
	var weak: bool = key == "power" and Unlocks.is_weak(s, str(s.identity.get("power", "")))
	if key != "" and s.identity.get("custom", false) and (weak or str(s.identity.get(key, "")) == ""):
		s.identity[key] = DataRegistry.get_def("lineages", lineage_id)[key]
		if s.unlocks.tutorial == "":
			s.unlocks.tutorial = Unlocks.WAITING
	_powers_changed(player_id)
	if step == "personagem" and player_id == GameSession.local_player_id and not s.has("dev"):
		Roster.release(lineage_id)
	EventBus.unlock_granted.emit(player_id, lineage_id, step)
	# A prova feita com um especial emprestado não se repete: conta quando ele é ganho.
	if step == "especial" and by_unlocks(player_id) and Unlocks.passed_trial(s, lineage_id):
		grant_unlock(player_id, lineage_id, "dominio")
	return ""


## A passiva ou o poder mudou: velocidade, vida e domínio acompanham.
func _powers_changed(player_id: String) -> void:
	ModuleRegistry.get_module("world").refresh_stats(player_id)
	ModuleRegistry.get_module("combat").powers_changed(player_id)


## Expansão de Domínio que o Personalizável liberou para o poder que está usando,
## ou "". Sem o poder certo, ela fica guardada.
func unlocked_domain(player_id: String) -> String:
	var owner := Unlocks.owner_of("power", power(player_id))
	return Unlocks.domain_for(owner) if Unlocks.is_free(sheet(player_id), owner, "dominio") else ""


## Quem depende dos desbloqueios para ter poderes: o Personalizável e, na sessão de
## teste, qualquer um.
func by_unlocks(player_id: String) -> bool:
	return sheet(player_id).get("identity", {}).get("custom", false) or sheet(player_id).has("dev")


## A pessoa abriu a bolsa e viu onde o poder fica: o tutorial não volta.
func _on_powers_seen(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not has_character(pid):
		return Intent.fail("no_character")
	if Unlocks.of(sheet(pid)).get("tutorial", "") != Unlocks.WAITING:
		return Intent.fail("nothing_new")
	sheet(pid).unlocks.tutorial = Unlocks.DONE
	EventBus.skills_changed.emit(pid)
	return Intent.ok({"player_id": pid})


## Passiva e poder do Personalizável, só entre os que ele liberou. O que não vier no
## pedido fica como está. Só muda na cidade: no salão ou na vila.
func _on_set_build(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not has_character(pid):
		return Intent.fail("no_character")
	var identity: Dictionary = sheet(pid).identity
	if not identity.get("custom", false):
		return Intent.fail("not_custom")
	if not can_swap(pid):
		return Intent.fail("not_in_city")
	var wanted := {}
	var chosen := {}
	for key: String in ["passive", "power"]:
		if not intent.payload.has(key):
			continue
		var id: Variant = intent.payload[key]
		if id is String and id == identity.get(key, ""):
			if id != "":
				chosen[key] = id
			continue
		if not (id is String and DataRegistry.has_def(key + "s", id)):
			return Intent.fail("unknown_build")
		if not Unlocks.can_use(sheet(pid), key, id):
			return Intent.fail("locked")
		wanted[key] = id
	identity.merge(wanted, true)
	_powers_changed(pid)
	if _stage().swaps():
		ModuleRegistry.get_module("combat").training.keep_build(pid, chosen.merged(wanted))
	return Intent.ok({"player_id": pid, "identity": identity.duplicate(true)})


## Os personagens fixos só trocam a cor da roupa.
func _on_set_cloth(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not has_character(pid):
		return Intent.fail("no_character")
	if not in_city(pid):
		return Intent.fail("not_in_city")
	var cloth: Variant = intent.payload.get("cloth")
	if not (cloth is String and cloth in Ritual.CLOTHS):
		return Intent.fail("unknown_cloth")
	sheet(pid).identity.appearance.cloth = cloth
	sheet(pid).identity.erase("casual")
	return Intent.ok({"player_id": pid, "identity": sheet(pid).identity.duplicate(true)})


## Partes que o espelho e o ateliê podem mudar neste personagem. Os fixos têm
## desenho próprio, então só a cor da roupa.
func look_parts(player_id: String) -> Array:
	return Ritual.WARDROBE if sheet(player_id).get("identity", {}).get("custom", false) else ["cloth"]


## Preço de uma peça de roupa para este jogador: 0 se é de graça ou já é dele.
func look_price(player_id: String, part: String, value: String) -> int:
	var s := sheet(player_id)
	if value in s.get("wardrobe", {}).get(part, []) or s.identity.appearance.get(part, "") == value:
		return 0
	return int(DataRegistry.get_def("balance", "provador").get(part, {}).get(value, 0))


## A peça fica no guarda-roupa da campanha.
func _keep_look(player_id: String, part: String, value: String) -> void:
	if DataRegistry.get_def("balance", "provador").get(part, {}).has(value):
		var kept: Array = sheet(player_id).get_or_add("wardrobe", {}).get_or_add(part, [])
		if value not in kept:
			kept.append(value)


## Troca várias partes da aparência de uma vez: ou valem todas, ou nenhuma.
## As peças que o jogador ainda não tem são cobradas aqui.
func _on_set_look(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not has_character(pid):
		return Intent.fail("no_character")
	if not in_city(pid):
		return Intent.fail("not_in_city")
	var look: Variant = intent.payload.get("look")
	if not look is Dictionary or look.is_empty():
		return Intent.fail("bad_look")
	for part: Variant in look:
		if part not in look_parts(pid) or not (look[part] is String and look[part] in Ritual.LOOK[part]):
			return Intent.fail("bad_look")
	var worn: Dictionary = sheet(pid).identity.appearance
	var total := 0
	for part: String in look:
		total += look_price(pid, part, look[part])
	if not spend_coins(pid, total):
		return Intent.fail("not_enough_coins")
	for part: String in look:
		_keep_look(pid, part, str(worn.get(part, "")))
		_keep_look(pid, part, look[part])
	worn.merge(look, true)
	sheet(pid).identity.erase("casual")  # quem mexe na fantasia quer ser visto com ela
	return Intent.ok({"player_id": pid, "coins": total, "identity": sheet(pid).identity.duplicate(true)})


## Veste uma roupa casual do Ateliê; {} volta para a fantasia. É só o desenho:
## linhagem, atributos, poderes e equipamento não mudam.
func _on_set_casual(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not has_character(pid):
		return Intent.fail("no_character")
	if not in_city(pid):
		return Intent.fail("not_in_city")
	var look: Variant = intent.payload.get("look")
	var identity: Dictionary = sheet(pid).identity
	if look is Dictionary and look.is_empty():
		identity.erase("casual")
	elif Casual.is_look(look):
		identity.casual = (look as Dictionary).duplicate()
	else:
		return Intent.fail("bad_look")
	return Intent.ok({"player_id": pid, "identity": identity.duplicate(true)})


## Roupa do Ateliê que um amigo do salão usa, ou {} para o desenho dele. Vale a
## escolha do anfitrião, que chega ao outro jogador dentro da ficha.
func friend_look(friend: String) -> Dictionary:
	var host: String = ModuleRegistry.get_module("network").host_id
	var looks: Variant = sheet(host if host != "" else GameSession.local_player_id).get("friend_looks")
	return Casual.worn({"casual": looks.get(friend)}) if looks is Dictionary else {}


func _stage() -> StoryStage:
	return ModuleRegistry.get_module("combat").training.stage


## Passiva e especial trocam na cidade ou quando a aula da praça pede.
func can_swap(player_id: String) -> bool:
	return in_city(player_id) or _stage().swaps()


## Tem ao menos um especial para pôr no espaço: só o Personalizável escolhe.
func can_choose_power(player_id: String) -> bool:
	var s := sheet(player_id)
	return s.get("identity", {}).get("custom", false) \
		and Array(DataRegistry.list_ids("lineages")).any(func(l: String) -> bool: return Unlocks.is_free(s, l, "especial"))


## A aula espera esta pessoa abrir a bolsa e equipar.
func must_swap(player_id: String) -> bool:
	return _stage().swaps() and can_choose_power(player_id)


## Só quem criou a sala. {} devolve o desenho original.
func _on_dress_friend(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	if not has_character(pid):
		return Intent.fail("no_character")
	if pid != GameSession.local_player_id:
		return Intent.fail("not_host")
	var friend: Variant = intent.payload.get("friend")
	var look: Variant = intent.payload.get("look")
	if not (friend is String and DataRegistry.has_def("friends", friend)):
		return Intent.fail("unknown_friend")
	if look is Dictionary and look.is_empty():
		sheet(pid).get("friend_looks", {}).erase(friend)
	elif Casual.is_look(look):
		sheet(pid).get_or_add("friend_looks", {})[friend] = (look as Dictionary).duplicate()
	else:
		return Intent.fail("bad_look")
	return Intent.ok({"player_id": pid, "friend": friend})


func in_city(player_id: String) -> bool:
	var world := ModuleRegistry.get_module("world")
	return world.actor(player_id).is_empty() or world.map.area == "vila"


func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	var prices := DataRegistry.get_def("balance", "provador")
	for part: String in ["hat", "outfit", "accessory"]:
		for value: String in Ritual.LOOK[part]:
			if value != "nenhum" and not prices[part].has(value):
				errs.append("provador sem preço para %s" % value)
	for l in DataRegistry.list_defs("lineages"):
		for a: String in [l.primary, l.secondary]:
			if not DataRegistry.has_def("attributes", a):
				errs.append("linhagem %s com atributo inexistente %s" % [l.id, a])
		if not DataRegistry.has_def("passives", l.passive):
			errs.append("linhagem %s com passiva inexistente" % l.id)
		if not DataRegistry.has_def("powers", l.power):
			errs.append("linhagem %s com poder inexistente" % l.id)
		if l.primary == l.secondary:
			errs.append("linhagem %s com atributos iguais" % l.id)
	for u in DataRegistry.list_defs("upgrades"):
		var forms: Array = u.variants.values() if u.has("by") else [u]
		if u.has("by") and Array(DataRegistry.list_ids(u.by + "s")).any(func(v: String) -> bool: return not u.variants.has(v)):
			errs.append("aprimoramento %s sem variante para todos" % u.id)
		for form: Dictionary in forms:
			if not form.has_all(["text", "effect", "base", "show", "mods"]):
				errs.append("aprimoramento %s incompleto" % u.id)
		for other: String in u.get("requires", {}):
			if not DataRegistry.has_def("upgrades", other):
				errs.append("aprimoramento %s pede %s, que não existe" % [u.id, other])
	for t in DataRegistry.list_defs("talents"):
		if not DataRegistry.has_def("attributes", t.attribute):
			errs.append("talento %s com atributo inexistente" % t.id)
	for c in DataRegistry.list_ids("classes"):
		if not Ritual.CLASS_OUTFIT.has(c) or not Ritual.CLASS_WEAPON.has(c):
			errs.append("classe %s sem roupa ou arma de origem" % c)
	return errs
