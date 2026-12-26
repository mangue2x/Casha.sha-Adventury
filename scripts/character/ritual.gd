class_name Ritual
extends RefCounted
## Módulo 03 — Ritual da Casha: sorteia a origem permanente do personagem.
## Mesma seed e mesmo nome geram sempre a mesma identidade.

## Tabela de probabilidades em uso. As anteriores ficam em data/ritual_tables.json:
## um personagem antigo, sem ritual_table na identidade, nasceu com a FIRST_TABLE.
const TABLE := "v3"
const FIRST_TABLE := "v1"
## Tabelas de antes de o nome escolher a família.
const NAMELESS_TABLES: Array[String] = ["v1", "v2"]
## Grafias do mesmo som. A ordem importa: "ph" e "qu" vêm antes das letras soltas.
const SOUNDS := [["ph", "f"], ["qu", "c"], ["h", ""], ["y", "i"], ["z", "s"], ["k", "c"], ["w", "v"]]
const ACCENTS := {"á": "a", "à": "a", "â": "a", "ã": "a", "ä": "a", "é": "e", "è": "e", "ê": "e", "ë": "e",
	"í": "i", "ì": "i", "î": "i", "ï": "i", "ó": "o", "ò": "o", "ô": "o", "õ": "o", "ö": "o",
	"ú": "u", "ù": "u", "û": "u", "ü": "u", "ç": "c", "ñ": "n"}
const NAME_MIN := 2
const NAME_MAX := 16
const HAIRS: Array[String] = ["curto", "longo", "espetado", "careca", "ondulado", "tranca", "coque", "moicano",
	"franja", "disfarce"]
const HAIR_COLORS: Array[String] = ["preto", "castanho", "ruivo", "loiro", "branco", "verde", "azul", "rosa"]
const CLOTHS: Array[String] = ["vermelho", "azul", "verde", "roxo", "marrom", "cinza", "teal"]
## Aparência do Personalizável: tudo o que as camadas de sprite oferecem.
const LOOK := {
	"skin": ["humano_claro", "humano_medio", "humano_escuro", "sylvan", "terrano", "umbrano", "feral", "aquaris"],
	"hair": HAIRS,
	"hair_color": HAIR_COLORS,
	"eye": ["preto", "brilho", "azul"],
	"hat": ["nenhum", "capuz", "elmo", "chapeu", "chapeu_mago"],
	"outfit": ["tunica", "manto", "armadura", "colete"],
	"cloth": CLOTHS,
	"accessory": ["nenhum", "cachecol", "capa"],
	"gear": ["ferro", "couro", "vermelho", "palha", "roxo", "verde"],
}
## O que dá para trocar depois do ritual. A pele e os olhos são de nascença.
const WARDROBE: Array[String] = ["outfit", "cloth", "hat", "accessory", "gear", "hair", "hair_color"]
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


## Aparência completa e só com opções que existem?
static func is_look(look: Variant) -> bool:
	return typeof(look) == TYPE_DICTIONARY and look.size() == LOOK.size() \
		and LOOK.keys().all(func(part: String) -> bool: return look.get(part) is String and look[part] in LOOK[part])


## Retorna { identity, attributes, biography }. Com `look`, cria um
## Personalizável: a aparência é a escolhida, a linhagem é sorteada e os poderes
## vêm depois, pelas missões. Sem `lineage_id`, a linhagem
## também é sorteada. Com `table`, refaz o sorteio de uma tabela antiga.
static func perform(name: String, ritual_seed: int, lineage_id := "", look := {}, table := TABLE) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|%s" % [ritual_seed, name])
	var family := _draw_family(rng, table)  # sorteia sempre: o resto da identidade não muda com o nome
	var named := named_family(name, table)
	if named != "":
		family = DataRegistry.get_def("families", named)
	var rarity := DataRegistry.get_def("family_rarities", family.rarity)
	var drawn := _pick(rng, DataRegistry.list_defs("lineages").filter(func(l: Dictionary) -> bool: return not l.has("prize_of")))
	var lineage := drawn if lineage_id == "" else DataRegistry.get_def("lineages", lineage_id)
	var region := _weighted(rng, DataRegistry.list_defs("regions").filter(
		func(r: Dictionary) -> bool: return r.is_origin), "origin_chance_bp")
	var talent := _pick(rng, DataRegistry.list_defs("talents"))
	var quirk := _pick(rng, DataRegistry.list_defs("quirks"))
	var element := _pick(rng, DataRegistry.list_defs("elements").filter(
		func(e: Dictionary) -> bool: return e.id != "luz_primordial"))
	var attributes := _roll_attributes(rng, lineage, talent)
	var origin_class := class_for(attributes)
	var identity := {
		"name": name,
		"ritual_seed": str(ritual_seed),
		"ritual_table": table,
		"lineage": lineage.id,
		"race": lineage.body,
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
		"appearance": (lineage.appearance as Dictionary).duplicate(),
	}
	if not look.is_empty():
		var skin := str(look.skin)
		identity.merge({"custom": true, "appearance": look.duplicate(), "passive": "", "power": "",
			"race": "humano" if skin.begins_with("humano") else skin}, true)
	var biography := " ".join(PackedStringArray([
		OPENINGS[rng.randi_range(0, OPENINGS.size() - 1)] % [name, region.name],
		"%s." % (str(talent.text).left(1).to_upper() + str(talent.text).substr(1)),
		"Também %s." % quirk.text,
		ENDINGS[rng.randi_range(0, ENDINGS.size() - 1)],
	]))
	return {"identity": identity, "attributes": attributes, "biography": biography}


## Família que o nome deu nesta tabela, ou "" se ela foi sorteada.
static func named_family(name: String, table: String) -> String:
	return "" if table in NAMELESS_TABLES else family_for_name(name)


## Família com que o nome se parece, ou "". Em nome composto, vale a primeira
## palavra que lembra alguma.
static func family_for_name(name: String) -> String:
	for word in _words(name):
		for f in DataRegistry.list_defs("families"):
			for known: String in f.names:
				var start := _sound(known.trim_suffix("*"))
				if word == start or (known.ends_with("*") and word.begins_with(start)):
					return f.id
	return ""


## Palavras do nome, só com letras e já na grafia de _sound().
static func _words(name: String) -> PackedStringArray:
	var letters := ""
	for c in name.to_lower():
		var code := c.unicode_at(0)
		if code >= 0x300 and code <= 0x36F:
			continue  # acento solto, como alguns teclados mandam
		c = ACCENTS.get(c, c)
		letters += c if c >= "a" and c <= "z" else " "
	var out := PackedStringArray()
	for word in letters.split(" ", false):
		out.append(_sound(word))
	return out


## Uma grafia só para nomes que soam igual: Matheus e Mateus, Souza e Sousa.
static func _sound(word: String) -> String:
	for pair: Array in SOUNDS:
		word = word.replace(pair[0], pair[1])
	var out := ""
	for c in word:
		if not out.ends_with(c):
			out += c
	return out


## Raridade primeiro, família depois: sempre dois números do gerador, para que
## mudar a tabela não mexa no resto da identidade.
static func _draw_family(rng: RandomNumberGenerator, table: String) -> Dictionary:
	var old: Dictionary = DataRegistry.get_def("ritual_tables", table).get("rarities", {})
	var rarity := _weighted(rng, DataRegistry.list_defs("family_rarities").map(func(r: Dictionary) -> Dictionary:
		return {"id": r.id, "chance_bp": old.get(r.id, r.chance_bp)}), "chance_bp")
	var families := DataRegistry.list_defs("families").filter(func(f: Dictionary) -> bool: return f.rarity == rarity.id)
	return _pick(rng, families) if table == FIRST_TABLE else _weighted(rng, families, "chance_bp")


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


static func _roll_attributes(rng: RandomNumberGenerator, lineage: Dictionary, talent: Dictionary) -> Dictionary:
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
	out[lineage.primary] = int(out[lineage.primary]) + int(b.primary_bonus)
	out[lineage.secondary] = int(out[lineage.secondary]) + int(b.secondary_bonus)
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
