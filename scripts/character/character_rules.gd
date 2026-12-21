class_name CharacterRules
extends RefCounted
## Módulo 03 — regras puras de atributos, experiência e dano.
## Os números ficam em data/balance.json (entrada "personagem").


static func balance() -> Dictionary:
	return DataRegistry.get_def("balance", "personagem")


## Valores de combate de um personagem. Vida, escudo e dano são contados em
## meios corações: 2 = 1 coração. `armor` vem do equipamento.
static func derived(attributes: Dictionary, lineage: Dictionary, armor := 0.0) -> Dictionary:
	var b := balance()
	var step := int(b.points_per_step)
	return {
		"max_hp": 2 * (int(lineage.get("hearts", 3)) + floori(_attr(attributes, "vit") / float(step))),
		"max_shield": 2 * int(lineage.get("shield", 3)),
		"max_alcoholism": int(lineage.get("alcoholism", 100)),
		"damage_bonus": 2 * floori(_attr(attributes, "for") / float(step)),
		"defense": armor,
		"crit_pct": minf(float(b.crit_max), float(b.crit_base) + _attr(attributes, "des") * float(b.crit_per_des)),
		"luck_pct": floori(_attr(attributes, "sor") / float(step)),
		"heal_mult": 1.0 + _attr(attributes, "esp") * float(b.heal_pct_per_esp) / 100.0,
		"power_mult": 1.0 + _attr(attributes, "esp") * float(b.power_pct_per_esp) / 100.0,
		"elixir_power": 1.0 + _attr(attributes, "int") * float(b.elixir_power_pct_per_int) / 100.0,
		"elixir_duration": 1.0 + _attr(attributes, "int") * float(b.elixir_duration_pct_per_int) / 100.0,
		"speed": 1.0 + _attr(attributes, "agi") * float(b.speed_pct_per_agi) / 100.0,
		"dodge_wait": maxf(0.3, 1.0 - _attr(attributes, "agi") * float(b.dodge_pct_per_agi) / 100.0),
	}


## Dano quebrado vira meio coração inteiro por sorteio: 2,3 dá 2 ou, em 30% das
## vezes, 3. Assim os bônus pequenos continuam valendo. `roll` vai de 0 a 1.
static func round_damage(raw: float, roll: float, least := 1) -> int:
	if raw <= 0.0:
		return 0
	return maxi(least, floori(raw) + (1 if roll < raw - floorf(raw) else 0))


## Meios corações por extenso: 3 vira "1,5".
static func hearts_text(points: int) -> String:
	return "%d,5" % floori(points / 2.0) if points % 2 == 1 else str(floori(points / 2.0))


static func xp_to_next(level: int) -> int:
	var b := balance()
	return roundi(float(b.xp_base) * pow(maxi(level, 1), float(b.xp_exponent)))


## Aplica experiência em `progression` (altera o dicionário). `learning_pct` é o
## bônus hereditário de aprendizado. Os atributos crescem conforme a linhagem e,
## no nível máximo, a experiência vira moedas. Retorna quantos níveis subiram.
static func grant_xp(progression: Dictionary, amount: int, learning_pct := 0, lineage := "") -> int:
	var b := balance()
	var max_level := int(b.max_level)
	var level := int(progression.get("level", 1))
	if amount <= 0:
		return 0
	var xp := int(progression.get("xp", 0)) + roundi(amount * (100 + learning_pct) / 100.0)
	var gained := 0
	while level < max_level and xp >= xp_to_next(level):
		xp -= xp_to_next(level)
		level += 1
		gained += 1
		_grow(progression.attributes, DataRegistry.get_def("lineages", lineage), level)
	if level >= max_level:
		progression["coins"] = int(progression.get("coins", 0)) + floori(float(xp) / int(b.xp_per_coin))
		xp %= int(b.xp_per_coin)
	progression["level"] = level
	progression["xp"] = xp
	return gained


## Experiência que falta juntar: o próximo nível ou, no nível máximo, a próxima moeda.
static func xp_goal(level: int) -> int:
	return int(balance().xp_per_coin) if level >= int(balance().max_level) else xp_to_next(level)


## Crescimento automático ao chegar a `level`.
static func _grow(attributes: Dictionary, lineage: Dictionary, level: int) -> void:
	if lineage.is_empty():
		return
	var b := balance()
	for id in DataRegistry.list_ids("attributes"):
		var every := int(b.others_every)
		if id == lineage.primary:
			every = 1
		elif id == lineage.secondary:
			every = int(b.secondary_every)
		if level % every == 0:
			attributes[id] = mini(int(b.attribute_cap), _attr(attributes, id) + 1)


## Gasta pontos livres, que só existem em personagens de antes da v0.7. Retorna "" ou um código de erro.
static func spend_points(progression: Dictionary, attribute: String, amount: int) -> String:
	if not DataRegistry.has_def("attributes", attribute):
		return "unknown_attribute"
	if amount < 1 or amount > int(progression.get("points", 0)):
		return "not_enough_points"
	var attributes: Dictionary = progression.attributes
	if _attr(attributes, attribute) + amount > int(balance().attribute_cap):
		return "attribute_cap"
	attributes[attribute] = _attr(attributes, attribute) + amount
	progression["points"] = int(progression.points) - amount
	return ""


static func _attr(attributes: Dictionary, id: String) -> int:
	return int(attributes.get(id, 0))
