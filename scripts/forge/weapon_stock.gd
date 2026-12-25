class_name WeaponStock
extends RefCounted
## Módulo 11 — onde cada arma pode ser conseguida (data/weapon_stock.json).
## Arma fora da lista está reservada para uma região que ainda não abriu: não é
## vendida, fabricada nem achada. Quem já tem uma continua com ela, e com tudo o
## que dá para fazer com ela. Só consulta dados: quem entrega é a ferraria.

static var _index := {}  # arma -> {stop, how, ...}


## Origem da arma: {stop, how, name, ...}, ou {} se está reservada.
static func origin(def_id: String) -> Dictionary:
	if _index.is_empty():
		for entry in DataRegistry.list_defs("weapon_stock"):
			for o: Dictionary in entry.origins:
				for id: String in o.weapons:
					_index[id] = o.merged({"stop": entry.id})
	return _index.get(def_id, {})


## Lugar que vende a arma, ou "". As de "forja" não têm preço: lá só se fabricam.
static func shop(def_id: String) -> String:
	return origin(def_id).get("place", "")


static func shops() -> Array:
	var out := []
	for entry in DataRegistry.list_defs("weapon_stock"):
		for o: Dictionary in entry.origins:
			if o.has("place") and o.place not in out:
				out.append(o.place)
	return out


## Armas de uma parada que chegam de um jeito: loja, criatura, bau, missao, forja ou chefe.
static func from(stop: String, how: String) -> Array:
	var out := []
	for o: Dictionary in DataRegistry.get_def("weapon_stock", stop).get("origins", []):
		if o.how == how:
			out.append_array(o.weapons)
	return out


## Regras de quem deixa a arma cair numa parada, ou {}.
static func rule(stop: String, how: String) -> Dictionary:
	for o: Dictionary in DataRegistry.get_def("weapon_stock", stop).get("origins", []):
		if o.how == how:
			return o
	return {}


static func self_test() -> PackedStringArray:
	var errs := PackedStringArray()
	var seen := {}
	for entry in DataRegistry.list_defs("weapon_stock"):
		if not DataRegistry.has_def("routes", entry.id):
			errs.append("armas de uma parada que não existe: %s" % entry.id)
		for o: Dictionary in entry.origins:
			if o.how not in ["inicio", "loja", "criatura", "bau", "missao", "forja", "chefe"]:
				errs.append("origem de arma desconhecida: %s" % o.how)
			if o.has("place") and not DataRegistry.has_def("places", o.place):
				errs.append("loja de armas que não existe: %s" % o.place)
			for id: String in o.weapons:
				var recipe := DataRegistry.get_def("recipes", "receita_" + id)
				if not DataRegistry.has_def("weapons", id) or seen.has(id):
					errs.append("arma repetida ou que não existe: %s" % id)
				if o.how == "loja" and int(DataRegistry.get_def("weapons", id).get("price", 0)) < 1:
					errs.append("arma à venda sem preço: %s" % id)
				if o.how == "forja" and recipe.is_empty():
					errs.append("arma de forja sem receita: %s" % id)
				if o.how == "missao" and not recipe.has("quest"):
					errs.append("arma de missão sem missão: %s" % id)
				seen[id] = true
	return errs
