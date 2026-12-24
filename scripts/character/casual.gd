class_name Casual
extends RefCounted
## Módulo 03 — roupa casual do Ateliê: um visual opcional por cima da aparência
## do ritual. Um perfil é {"nome": texto, "camadas": {categoria: id}}; os ids e
## as categorias são os de res://vestuario/catalogo.json. Só ids do catálogo
## entram no jogo: nenhum caminho de arquivo vem de fora.

const Compor := preload("res://vestuario/compor.gd")
const CATEGORIES: Array[String] = ["Camisa", "Pernas", "Calçados", "Cabelo", "Barba", "Óculos", "Chapéu", "Acessório", "Pele"]
const TAGS: Array[String] = ["Times", "Marcas", "Casual"]
const NAME_MAX := 24
const TEXT_MAX := 8192  # um perfil tem uns 250 caracteres
const FIRST := {"Pele": "look_002", "Pernas": "look_119", "Calçados": "look_149", "Camisa": "look_070", "Cabelo": "look_249",
	"Barba": "look_298", "Óculos": "look_213", "Chapéu": "look_172", "Acessório": "look_226"}
const NO_HAIR := {"Cabelo": "look_247", "Chapéu": "look_172"}  # as peças "Nenhum", para usar com capacete
const CACHE_MAX := 64
const PLAIN := {"á": "a", "à": "a", "â": "a", "ã": "a", "é": "e", "ê": "e", "í": "i", "ó": "o", "ô": "o", "õ": "o", "ú": "u", "ü": "u", "ç": "c"}

static var _sheets := {}  # combinação -> folha; as mais antigas saem primeiro


## Peças de uma categoria que passam na busca e no filtro ("" é tudo).
static func pieces(category: String, search := "", tag := "") -> Array:
	var wanted := plain(search.strip_edges())
	return Compor.pecas().values().filter(func(p: Dictionary) -> bool:
		return p.cat == category and (tag == "" or p.tag == tag) and (wanted == "" or wanted in plain(p.name)))


## Minúsculas e sem acentos, para a busca.
static func plain(text: String) -> String:
	var out := text.to_lower()
	for letter: String in PLAIN:
		out = out.replace(letter, PLAIN[letter])
	return out


## Todas as categorias, e só elas, com um id que é mesmo da categoria?
static func is_look(look: Variant) -> bool:
	return look is Dictionary and look.size() == CATEGORIES.size() and CATEGORIES.all(func(cat: String) -> bool:
		return look.get(cat) is String and Compor.pecas().get(look[cat], {}).get("cat", "") == cat)


## Nome de perfil, ou "" se não servir. Colchetes ficam de fora: seriam BBCode.
static func clean_name(raw: Variant) -> String:
	if not raw is String:
		return ""
	var name: String = raw.strip_edges()
	if name.length() > NAME_MAX or "[" in name or "]" in name:
		return ""
	for i in name.length():
		if name.unicode_at(i) < 32 or name.unicode_at(i) == 127:
			return ""
	return name


## Perfil conferido, só com nome e camadas, ou {} se algo estiver errado.
static func clean_profile(raw: Variant) -> Dictionary:
	if not raw is Dictionary or clean_name(raw.get("nome")) == "" or not is_look(raw.get("camadas")):
		return {}
	return {"nome": clean_name(raw.nome), "camadas": (raw.camadas as Dictionary).duplicate()}


## Lê o texto de um perfil exportado, do jogo ou do Atelie.html.
static func parse(text: String) -> Dictionary:
	var json := JSON.new()
	if text.length() > TEXT_MAX or json.parse(text) != OK:
		return {}
	return clean_profile(json.data)


static func to_text(profile: Dictionary) -> String:
	return JSON.stringify(profile, "\t", false)


## Camadas que o personagem está usando, ou {}. Peça que esta versão não conhece
## não apaga ninguém: volta a aparência do ritual.
static func worn(identity: Dictionary) -> Dictionary:
	var look: Variant = identity.get("casual")
	return look if look != null and is_look(look) else {}


## Folha de movimento ou de ações, montada uma vez por combinação.
static func sheet(look: Dictionary, actions := false) -> ImageTexture:
	var key := "%s %s" % [CATEGORIES.map(func(cat: String) -> Variant: return look.get(cat)), actions]
	if not _sheets.has(key):
		var made := Compor.montar({"camadas": look}, actions)
		if made == null:
			return null
		if _sheets.size() >= CACHE_MAX:
			_sheets.erase(_sheets.keys()[0])
		_sheets[key] = made
	return _sheets[key]


## Primeiro quadro, de frente.
static func thumbnail(look: Dictionary) -> AtlasTexture:
	var t := AtlasTexture.new()
	t.atlas = sheet(look)
	t.region = Rect2(0, 0, 16, 16)
	return t
