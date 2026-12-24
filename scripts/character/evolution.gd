class_name Evolution
extends RefCounted
## Módulo 03 — regras puras da aba Evoluir Habilidades (docs/design/EVOLUCAO.md).
## Na ficha: progression.skills = {points: pontos livres, levels: {id: nível}}.
## Custos e ritmo ficam em data/balance.json (entrada "evolucao").


static func rules() -> Dictionary:
	return DataRegistry.get_def("balance", "evolucao")


static func max_level() -> int:
	return rules().costs.size()


## Pontos que o personagem já ganhou até este nível.
static func earned(level_now: int) -> int:
	return floori(level_now / float(rules().levels_per_point))


## Nível do personagem que dá o próximo ponto, ou 0 se não houver mais.
static func next_point_at(level_now: int) -> int:
	var next := (earned(level_now) + 1) * int(rules().levels_per_point)
	return next if next <= int(CharacterRules.balance().max_level) else 0


## Custo para chegar ao nível `to` de um aprimoramento.
static func cost(to: int) -> int:
	return int(rules().costs[to - 1])


static func spent(bought: Dictionary) -> int:
	var out := 0
	for id: String in bought:
		for to in range(1, int(bought[id]) + 1):
			out += cost(to)
	return out


static func points(progression: Dictionary) -> int:
	return int(progression.get("skills", {}).get("points", 0))


static func levels(progression: Dictionary) -> Dictionary:
	return progression.get("skills", {}).get("levels", {})


static func level(progression: Dictionary, id: String) -> int:
	return int(levels(progression).get(id, 0))


## Refaz o saldo a partir do nível do personagem. Personagens antigos recebem os
## pontos dos níveis que já têm. Uma ficha com mais gasto do que ganho volta sem
## aprimoramentos, com todos os pontos livres. O caminho da classe gasta do mesmo saldo.
static func sync(progression: Dictionary) -> void:
	var kept := {}
	var saved := levels(progression)
	for id: String in saved:
		var amount := clampi(int(saved[id]), 0, max_level())
		if amount > 0 and DataRegistry.has_def("upgrades", id):
			kept[id] = amount
	var total := earned(int(progression.get("level", 1)))
	if spent(kept) > total:
		kept = {}
	if spent(kept) + ClassPaths.spent(progression) > total:
		progression.erase("path")
	progression["skills"] = {"points": total - spent(kept) - ClassPaths.spent(progression), "levels": kept}


## Pré-requisitos em outros aprimoramentos que ainda faltam: {id: nível pedido}.
static func missing(progression: Dictionary, id: String) -> Dictionary:
	var out := {}
	var needs: Dictionary = DataRegistry.get_def("upgrades", id).get("requires", {})
	for other: String in needs:
		if level(progression, other) < int(needs[other]):
			out[other] = int(needs[other])
	return out


## Compra o nível `to`, que precisa ser o seguinte ao atual: assim um pedido
## repetido não compra duas vezes. Retorna "" ou um código de erro.
static func buy(progression: Dictionary, id: String, to: int) -> String:
	if not DataRegistry.has_def("upgrades", id):
		return "unknown_upgrade"
	var now := level(progression, id)
	if now >= max_level():
		return "max_level"
	if to != now + 1:
		return "stale_level"
	if not missing(progression, id).is_empty():
		return "requires_upgrade"
	if points(progression) < cost(to):
		return "not_enough_points"
	progression.skills.levels[id] = to
	sync(progression)
	return ""


static func reset(progression: Dictionary) -> void:
	progression["skills"] = {"points": 0, "levels": {}}
	sync(progression)


## Efeito por extenso num nível. `form` é o aprimoramento ou a variante dele.
static func effect_text(form: Dictionary, at: int) -> String:
	return form.effect % number(float(form.base) + float(form.show) * at)


## Número curto, com vírgula: 0.30 vira "0,3" e 25.0 vira "25".
static func number(value: float) -> String:
	return String.num(snappedf(value, 0.01), 2).trim_suffix(".0").replace(".", ",")
