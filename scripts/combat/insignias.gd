class_name Insignias
extends RefCounted
## Módulo 06 — insígnias do perfil (data/insignias.json): bronze, prata e ouro para
## os números de AdventurerLog. Nenhuma muda atributos.
##
## Ter uma insígnia sai sempre dos feitos; a ficha só guarda a escolha, em
## journal.honor.insignia. Quem nunca escolheu mostra a melhor que tem, e "" é nenhuma.

const LEVELS := ["Bronze", "Prata", "Ouro"]
const SHEET := "res://assets/ui/insignias.png"
const SIZE := 16


## 0 sem a insígnia; 1, 2 e 3 para bronze, prata e ouro.
static func level(feats: Dictionary, id: String) -> int:
	if not DataRegistry.has_def("insignias", id):
		return 0
	var def := DataRegistry.get_def("insignias", id)
	var value := int(feats.get(def.feat, 0))
	return def.goals.filter(func(goal: float) -> bool: return value >= int(goal)).size()


## {id: nível} das que o personagem já tem.
static func owned(feats: Dictionary) -> Dictionary:
	var out := {}
	for def in DataRegistry.list_defs("insignias"):
		var grade := level(feats, def.id)
		if grade > 0:
			out[def.id] = grade
	return out


## A que aparece na carteira, ou "".
static func worn(sheet: Dictionary, feats: Dictionary) -> String:
	var honor: Variant = sheet.get("journal", {}).get("honor")
	if honor is Dictionary and honor.get("insignia") is String:
		return honor.insignia if level(feats, honor.insignia) > 0 else ""
	var have := owned(feats)
	var best := ""
	for id: String in have:
		if best == "" or have[id] > have[best]:
			best = id
	return best


## Só o host. "" tira a insígnia da carteira. Retorna o erro, ou "".
static func wear(pid: String, id: Variant) -> String:
	var character := ModuleRegistry.get_module("character")
	if id is not String or not character.has_character(pid):
		return "locked"
	if id != "" and level(ModuleRegistry.get_module("combat").chronicle.of(pid).feats, id) == 0:
		return "locked"
	var journal: Dictionary = character.sheet(pid).journal
	if journal.get("honor") is not Dictionary:
		journal["honor"] = {}
	journal.honor["insignia"] = id
	return ""


static func title(id: String, grade: int) -> String:
	return "%s de %s" % [DataRegistry.get_def("insignias", id).name, LEVELS[grade - 1].to_lower()]


## O desenho; sem nível, o de bronze.
static func icon(id: String, grade: int) -> AtlasTexture:
	var row := 0
	for def in DataRegistry.list_defs("insignias"):
		if def.id == id:
			break
		row += 1
	var t := AtlasTexture.new()
	t.atlas = load(SHEET)
	t.region = Rect2((maxi(grade, 1) - 1) * SIZE, row * SIZE, SIZE, SIZE)
	return t
