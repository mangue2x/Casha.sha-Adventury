class_name CharacterRules
extends RefCounted
## Módulo 03 — regras puras de atributos, experiência e dano.
## Os números ficam em data/balance.json (entrada "personagem").


static func balance() -> Dictionary:
	return DataRegistry.get_def("balance", "personagem")


## Atributos derivados. weapon_damage, elixir_power e armor vêm do equipamento.
static func derived(attributes: Dictionary, weapon_damage := 0.0, elixir_power := 0.0, armor := 0.0) -> Dictionary:
	var b := balance()
	return {
		"max_hp": int(b.hp_base) + _attr(attributes, "vit") * int(b.hp_per_vit),
		"max_energy": int(b.energy_base) + _attr(attributes, "int") * int(b.energy_per_int),
		"physical_attack": weapon_damage + _attr(attributes, "for") * float(b.physical_per_for),
		"magic_attack": elixir_power + _attr(attributes, "int") * float(b.magic_per_int),
		"defense": armor + _attr(attributes, "vit") * float(b.defense_per_vit),
		"crit_pct": minf(float(b.crit_max), float(b.crit_base)
			+ _attr(attributes, "des") * float(b.crit_per_des) + _attr(attributes, "sor") * float(b.crit_per_sor)),
	}


static func damage_taken(raw: float, defense: float) -> int:
	if raw <= 0.0:
		return 0
	return maxi(1, roundi(raw * 100.0 / (100.0 + maxf(defense, 0.0))))


static func xp_to_next(level: int) -> int:
	var b := balance()
	return roundi(float(b.xp_base) * pow(maxi(level, 1), float(b.xp_exponent)))


## Aplica experiência em `progression` (altera o dicionário). `learning_pct` é o
## bônus hereditário de aprendizado. Retorna quantos níveis subiram.
static func grant_xp(progression: Dictionary, amount: int, learning_pct := 0) -> int:
	var b := balance()
	var max_level := int(b.max_level)
	var level := int(progression.get("level", 1))
	if amount <= 0 or level >= max_level:
		return 0
	var xp := int(progression.get("xp", 0)) + roundi(amount * (100 + learning_pct) / 100.0)
	var gained := 0
	while level < max_level and xp >= xp_to_next(level):
		xp -= xp_to_next(level)
		level += 1
		gained += 1
	progression["level"] = level
	progression["xp"] = 0 if level >= max_level else xp
	progression["points"] = int(progression.get("points", 0)) + gained * int(b.points_per_level)
	return gained


## Gasta pontos livres em um atributo. Retorna "" ou um código de erro.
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
