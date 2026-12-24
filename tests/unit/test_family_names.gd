extends TestCase
## Quem escreve um nome parecido com o de uma família nasce nela. Sem
## semelhança, vale o sorteio de sempre.

const EXPECTED := {
	"julius": ["Julio", "Júlio", "JULIO", "Julyo", "Jullio", "Juliana", "Júlia", "Julieta", "Giulia", "Julinho", "Julio123", "Ana Julia", "julioxd-v7"],
	"romulus": ["Romulo", "Rômulo", "Romulus", "Rômula", "Romu"],
	"liras": ["Lira", "Lyra", "Liriel", "Pedro Lira"],
	"nerysters": ["Nery", "Neri", "Nerissa", "Nereu"],
	"henbraicos": ["Henrique", "Henry", "Enrico", "Hebraico", "Abraão", "Ibrahim"],
	"rodrigues": ["Rodrigo", "Rodrigues", "Rodriguez", "Rodrigão"],
	"valkyrios": ["Valquíria", "Walkíria", "Valkyrie", "Valéria", "Valcir"],
	"tururures": ["Turu", "Artur", "Arthur", "Arturo"],
	"pompozos": ["Pompeu", "Pomposo", "Pompílio"],
	"matheuses": ["Matheus", "Mateus", "Matteo", "Matias", "Matthew"],
	"nicolos": ["Nicolas", "Nicholas", "Nikolas", "Nicole", "Nicolly", "Nick"],
	"sousas": ["Sousa", "Souza", "Suzana"],
	"pherlaros": ["Fernando", "Fernanda", "Ferreira", "Pérola"],
	"joseres": ["José", "Jose", "Josefa", "Josué", "Zé", "Zeca", "Joseph"],
	"carloz": ["Carlos", "Karla", "Carla", "Carlinhos", "Charles"],
	"mauricius": ["Maurício", "Mauricio", "Mauro", "Maura"],
	"gomester": ["Gomes", "Gomez"],
	"isabelos": ["Isabel", "Izabel", "Isabella", "Isa", "Elisabete", "Maria Isabel"],
	"malutes": ["Malu", "Maluh"],
	"tavaroz": ["Tavares", "Távora", "Otávio", "Octavio"],
}
const NOBODY: Array[String] = ["Teste", "Zefinha", "Zefa", "Tonho", "Pedro", "Maria", "Tulio", "Lara", "Livia", "Marcos",
	"Bruno", "Gabriel", "Ana", "Isaac", "12", "!!", "龍王"]


func _family(name: String, i := 0) -> String:
	return Ritual.perform(name, i).identity.family


func test_similar_names_get_the_family() -> void:
	check_eq(EXPECTED.size(), DataRegistry.list_ids("families").size())
	for id: String in EXPECTED:
		for name: String in EXPECTED[id]:
			for i in 5:
				check_eq(_family(name, i), id, name)


func test_family_name_itself_gives_the_family() -> void:
	for f in DataRegistry.list_defs("families"):
		check_eq(_family(f.name), f.id, f.name)


## O primeiro nome que lembra uma família vence.
func test_first_name_wins() -> void:
	check_eq(_family("Julio Rodrigues"), "julius")
	check_eq(_family("Rodrigo Julio"), "rodrigues")
	check_eq(_family("José Carlos"), "joseres")
	check_eq(_family("Julio Ou Romulo"), "julius")


func test_other_names_are_still_drawn() -> void:
	for name in NOBODY:
		check_eq(Ritual.family_for_name(name), "", name)
		var seen := {}
		for i in 60:
			seen[_family(name, i)] = true
		check(seen.size() > 5, "%s ficou preso em %s" % [name, seen.keys()])


## Raridade e bônus acompanham a família, e o resto da identidade é o do sorteio.
func test_only_family_and_rarity_change() -> void:
	for i in 100:
		var drawn := Ritual.perform("Julio", i, "", {}, "v2")
		var named := Ritual.perform("Julio", i)
		check_eq(named.identity.rarity, "lendaria")
		check_eq(int(named.identity.bonus.resistance_pct), int(DataRegistry.get_def("family_rarities", "lendaria").resistance_pct))
		check_eq(named.attributes, drawn.attributes)
		check_eq(named.biography, drawn.biography)
		for key: String in ["lineage", "region", "talent", "quirk", "affinity", "class", "appearance"]:
			check_eq(named.identity[key], drawn.identity[key], key)


## A tabela anterior não olha o nome: personagens já criados se refazem iguais.
func test_previous_table_ignores_the_name() -> void:
	var seen := {}
	for i in 60:
		var r := Ritual.perform("Julio", i, "", {}, "v2")
		check_eq(r.identity.ritual_table, "v2")
		seen[r.identity.family] = true
		check_eq(Ritual.perform("Teste", i, "", {}, "v2").identity.family, _family("Teste", i), "o sorteio mudou")
	check(seen.size() > 5, "a tabela antiga olhou o nome")


## Vale igual para quem entra na sala de um amigo: quem decide é o anfitrião.
func test_host_applies_it_to_every_player() -> void:
	var character := ModuleRegistry.get_module("character")
	var look := {}
	for part: String in Ritual.LOOK:
		look[part] = Ritual.LOOK[part][0]
	for payload: Dictionary in [{"name": "Júlio"}, {"name": "Júlio", "look": look}]:
		character.load_sheet(Schema.new_player_save("cmp_0000000000000001", "amigo"))
		var r: Dictionary = character._on_perform_ritual({"player_id": "amigo", "payload": payload})
		check(r.ok, str(r))
		check_eq(character.sheet("amigo").identity.family, "julius")
		character._sheets.erase("amigo")


## A cerimônia não chama de sorte o que veio do nome.
func test_ceremony_tells_where_the_family_came_from() -> void:
	check_eq(RitualCeremony.origin_text(Ritual.perform("Julio", 1).identity), "Lendária, veio do seu nome")
	var drawn: Dictionary = Ritual.perform("Teste", 1).identity
	check(RitualCeremony.origin_text(drawn).ends_with("de chance"), RitualCeremony.origin_text(drawn))
	check(RitualCeremony.origin_text(Ritual.perform("Julio", 1, "", {}, "v2").identity).ends_with("de chance"), "tabela antiga")
