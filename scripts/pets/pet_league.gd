class_name PetLeague
extends RefCounted
## Módulo 07 — base da futura Guerra de Pets (data/pet_league.json). Só contas e
## dados: nenhum modo abre enquanto `enabled` for false. O balanço é próprio e não
## toca nas masmorras.


static func rules() -> Dictionary:
	return DataRegistry.get_def("pet_league", "liga")


static func is_open() -> bool:
	return bool(rules().get("enabled", false))


## Vantagem de um elemento sobre outro.
static func matchup(attacker: String, defender: String) -> float:
	var strong: Dictionary = rules().strong
	if defender in strong.get(attacker, []):
		return float(rules().strong_mult)
	return float(rules().weak_mult) if attacker in strong.get(defender, []) else 1.0


## Atributos de arena, tirados da espécie e do nível, sem o balanço da aventura.
static func fighter(species: String, level: int) -> Dictionary:
	var d := DataRegistry.get_def("pets", species)
	var out := {"species": species, "element": d.element}
	var growth := 1.0 + float(rules().stats.level_pct) * (level - 1) / 100.0
	for key: String in ["hp", "attack", "defense", "speed"]:
		out[key] = float(d[key]) * float(rules().stats[key]) * growth
	return out


static func problems() -> PackedStringArray:
	var errs := PackedStringArray()
	for element: String in rules().strong:
		for id: String in [element] + rules().strong[element]:
			if not DataRegistry.has_def("elements", id):
				errs.append("liga: elemento %s não existe" % id)
	return errs
