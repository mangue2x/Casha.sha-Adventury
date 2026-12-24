class_name Armor
extends RefCounted
## Módulo 11 — regras puras das armaduras, sobre a ficha do jogador. Cada peça é
## uma instância em inventory.armor e equipment.armor guarda, por espaço, o
## instance_id ou "". Os conjuntos ficam em data/armors.json.

const SLOTS := {"capacete": "Capacete", "peitoral": "Peitoral", "luvas": "Luvas", "calca": "Calça", "sapatos": "Sapatos"}


static func rules() -> Dictionary:
	return DataRegistry.get_def("balance", "armaduras")


## Prepara fichas de qualquer versão: cria os cinco espaços vazios e solta o que
## não existe na bolsa ou está no espaço errado. Nenhuma peça é apagada.
static func prepare(sheet: Dictionary) -> void:
	if not sheet.get("inventory") is Dictionary or not sheet.get("equipment") is Dictionary:
		return
	if not sheet.inventory.get("armor") is Array:
		sheet.inventory["armor"] = []
	var before: Variant = sheet.equipment.get("armor")
	var slots := {}
	for slot: String in SLOTS:
		var id := str(before.get(slot, "")) if before is Dictionary else ""
		var piece := find(sheet, id)
		slots[slot] = id if not piece.is_empty() and slot_of(piece) == slot else ""
	sheet.equipment["armor"] = slots


static func owned(sheet: Dictionary) -> Array:
	return sheet.get("inventory", {}).get("armor", [])


static func find(sheet: Dictionary, instance_id: String) -> Dictionary:
	if instance_id != "":
		for piece: Dictionary in owned(sheet):
			if piece.instance_id == instance_id:
				return piece
	return {}


## Peça do catálogo, como "couro_luvas": {id, set, slot, name, defense, coins...}. Vazio se não existe.
static func def(piece_id: String) -> Dictionary:
	var slot := piece_id.get_slice("_", piece_id.get_slice_count("_") - 1)
	var kit := DataRegistry.get_def("armors", piece_id.trim_suffix("_" + slot))
	if kit.is_empty() or not kit.pieces.has(slot):
		return {}
	return (kit.pieces[slot] as Dictionary).merged({"id": piece_id, "set": kit.id, "slot": slot,
		"name": "%s, %s" % [SLOTS[slot], kit.name], "rarity": kit.rarity, "price": int(kit.price)})


static func slot_of(piece: Dictionary) -> String:
	return str(def(str(piece.get("def_id", ""))).get("slot", ""))


static func create(piece_id: String, owner: String, origin: String) -> Dictionary:
	return {"instance_id": Ids.new_id(Ids.PREFIX_ITEM), "def_id": piece_id, "owner": owner, "refine": 0, "quality": "",
		"integrity": 100, "max_integrity": 100, "maker": "", "made_at": int(Time.get_unix_time_from_system()),
		"favorite": false, "origin": origin}


## As peças vestidas, por espaço.
static func worn(sheet: Dictionary) -> Dictionary:
	var out := {}
	var slots: Dictionary = sheet.get("equipment", {}).get("armor", {})
	for slot: String in slots:
		var piece := find(sheet, slots[slot])
		if not piece.is_empty():
			out[slot] = piece
	return out


## O que uma peça dá. Quebrada, ela só mantém a aparência.
static func piece_bonus(piece: Dictionary) -> Dictionary:
	var d := def(str(piece.get("def_id", "")))
	if d.is_empty() or int(piece.get("integrity", 100)) <= 0:
		return {}
	var out := {"defense": int(d.defense) + int(piece.get("refine", 0))}
	out.merge(rules().slots[d.slot])
	return out


## Soma do traje, refeita do zero: defense (% de bloqueio), shield (escudos), hand_pct (dano manual), push_pct
## (empurrão recebido), speed_pct e debuff_pct (duração dos efeitos negativos).
static func bonus(sheet: Dictionary) -> Dictionary:
	var out := {"defense": 0.0, "shield": 0.0, "hand_pct": 0.0, "push_pct": 0.0, "speed_pct": 0.0, "debuff_pct": 0.0}
	var pieces := worn(sheet)
	for slot: String in pieces:
		var gain := piece_bonus(pieces[slot])
		for key: String in gain:
			out[key] += float(gain[key])
	return out


## Conjunto que aparece em cada espaço do corpo: {capacete: "couro", ...}.
static func look(sheet: Dictionary) -> Dictionary:
	var out := {}
	if sheet.get("equipment", {}).get("hide_armor", false):
		return out
	var pieces := worn(sheet)
	for slot: String in pieces:
		if slot != "capacete" or not sheet.equipment.get("hide_helmet", false):
			out[slot] = def(pieces[slot].def_id).set
	return out


static func texture(set_id: String, slot: String, kind := "") -> Texture2D:
	return load("res://armaduras/%s/%s%s.png" % [set_id, slot, kind])


static func icon(piece_id: String) -> Texture2D:
	var d := def(piece_id)
	return texture(d.set, d.slot)
