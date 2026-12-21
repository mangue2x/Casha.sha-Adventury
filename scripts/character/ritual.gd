class_name Ritual
extends RefCounted
## Módulo 03 — Ritual da Casha: sorteia a origem permanente do personagem.
## Mesma seed e mesmo nome geram sempre a mesma identidade.

const NAME_MIN := 2
const NAME_MAX := 16
const HUMAN_SKINS: Array[String] = ["humano_claro", "humano_medio", "humano_escuro"]
const HAIRS: Array[String] = ["curto", "longo", "espetado", "careca", "ondulado", "tranca", "coque", "moicano",
	"franja", "disfarce"]
const HAIR_COLORS: Array[String] = ["preto", "castanho", "ruivo", "loiro", "branco", "verde", "azul", "rosa"]
const CLOTHS: Array[String] = ["vermelho", "azul", "verde", "roxo", "marrom", "cinza", "teal"]
const CLASS_OUTFIT := {
	"guerreiro": "armadura", "guardiao": "armadura", "alquimista": "manto",
	"espiritualista": "manto", "arcanista": "manto", "curandeiro": "tunica",
	"cacador": "colete", "explorador": "colete", "duelista": "colete",
}
const CLASS_WEAPON := {
	"guerreiro": "espada", "guardiao": "martelo", "alquimista": "cajado",
	"espiritualista": "cajado", "arcanista": "cajado", "curandeiro": "cajado",
	"cacador": "arco", "explorador": "adaga", "duelista": "cimitarra",
}
const OPENINGS: Array[String] = [
	"Na noite em que %s nasceu, todo frasco de %s ferveu sozinho.",
	"Contam que %s chegou a %s antes da parteira, e já reclamando.",
	"Quando %s abriu os olhos em %s, três lampiões se apagaram de susto.",
]
const ENDINGS: Array[String] = [
	"Desde o Grande Esvaziamento, procura nos elixires a magia que o mundo perdeu.",
	"O Grande Esvaziamento levou a magia da família, e alguém precisa ir buscar.",
	"Dizem que o Grande Esvaziamento deixou uma única gota de magia, e ela sabe esse nome.",
]


## Remove espaços das pontas. Retorna "" se o nome não puder ser usado.
static func clean_name(raw: String) -> String:
	var name := raw.strip_edges()
	if name.length() < NAME_MIN or name.length() > NAME_MAX:
		return ""
	for i in name.length():
		if name.unicode_at(i) < 32:
			return ""
	return name


## Retorna { identity, attributes, biography }.
static func perform(name: String, ritual_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|%s" % [ritual_seed, name])
	var rarity := _weighted(rng, DataRegistry.list_defs("family_rarities"), "chance_bp")
	var family := _pick(rng, DataRegistry.list_defs("families").filter(
		func(f: Dictionary) -> bool: return f.rarity == rarity.id))
	var race := _pick(rng, DataRegistry.list_defs("races"))
	var region := _weighted(rng, DataRegistry.list_defs("regions").filter(
		func(r: Dictionary) -> bool: return r.is_origin), "origin_chance_bp")
	var talent := _pick(rng, DataRegistry.list_defs("talents"))
	var quirk := _pick(rng, DataRegistry.list_defs("quirks"))
	var element := _pick(rng, DataRegistry.list_defs("elements").filter(
		func(e: Dictionary) -> bool: return e.id != "luz_primordial"))
	var attributes := _roll_attributes(rng, race, talent)
	var origin_class := class_for(attributes)
	var identity := {
		"name": name,
		"ritual_seed": str(ritual_seed),
		"race": race.id,
		"family": family.id,
		"rarity": rarity.id,
		"region": region.id,
		"talent": talent.id,
		"quirk": quirk.id,
		"affinity": element.id,
		"class": origin_class,
		"weapon_specialty": CLASS_WEAPON[origin_class],
		"bonus": {
			"resistance_pct": int(rarity.resistance_pct),
			"learning_pct": int(rarity.learning_pct),
			"affinity_pct": int(rarity.affinity_pct),
		},
		"appearance": {
			"skin": HUMAN_SKINS[rng.randi_range(0, 2)] if race.id == "humano" else str(race.id),
			"hair": HAIRS[rng.randi_range(0, HAIRS.size() - 1)],
			"hair_color": HAIR_COLORS[rng.randi_range(0, HAIR_COLORS.size() - 1)],
			"cloth": CLOTHS[rng.randi_range(0, CLOTHS.size() - 1)],
			"outfit": CLASS_OUTFIT[origin_class],
		},
	}
	var biography := " ".join(PackedStringArray([
		OPENINGS[rng.randi_range(0, OPENINGS.size() - 1)] % [name, region.name],
		"Da família %s, povo %s, %s." % [family.name, race.name, talent.text],
		"Também %s." % quirk.text,
		ENDINGS[rng.randi_range(0, ENDINGS.size() - 1)],
	]))
	return {"identity": identity, "attributes": attributes, "biography": biography}


## Classe de maior afinidade. Empate fica com a primeira em data/classes.json.
static func class_for(attributes: Dictionary) -> String:
	var best := ""
	var best_score := -1
	for c in DataRegistry.list_defs("classes"):
		var score := int(attributes.get(c.primary, 0)) * 2 + int(attributes.get(c.secondary, 0))
		if score > best_score:
			best_score = score
			best = c.id
	return best


static func _roll_attributes(rng: RandomNumberGenerator, race: Dictionary, talent: Dictionary) -> Dictionary:
	var b := CharacterRules.balance()
	var ids := DataRegistry.list_ids("attributes")
	var out := {}
	var rolled := {}
	for id in ids:
		out[id] = int(b.origin_base)
		rolled[id] = 0
	var points := int(b.origin_points)
	while points > 0:
		var id := ids[rng.randi_range(0, ids.size() - 1)]
		if int(rolled[id]) >= int(b.origin_max_roll):
			continue
		rolled[id] = int(rolled[id]) + 1
		out[id] = int(out[id]) + 1
		points -= 1
	for id: String in race.attribute_bonus:
		out[id] = int(out[id]) + int(race.attribute_bonus[id])
	out[talent.attribute] = int(out[talent.attribute]) + int(b.talent_bonus)
	return out


static func _pick(rng: RandomNumberGenerator, list: Array) -> Dictionary:
	return list[rng.randi_range(0, list.size() - 1)]


static func _weighted(rng: RandomNumberGenerator, list: Array, field: String) -> Dictionary:
	var total := 0
	for d: Dictionary in list:
		total += int(d[field])
	var roll := rng.randi_range(1, total)
	for d: Dictionary in list:
		roll -= int(d[field])
		if roll <= 0:
			return d
	return list[-1]
