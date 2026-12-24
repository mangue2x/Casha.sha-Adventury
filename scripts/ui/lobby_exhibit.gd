class_name LobbyExhibit
extends PagePanel
## Módulo 09 — as páginas da ala da memória: troféus, armas lendárias, biblioteca
## de descobertas e Primordiais. Só mostra; as escolhas continuam nas telas de
## sempre. As conquistas do arcade usam o ArcadeBoard.

const TITLES := {"trofeus": "Sala de troféus", "armas": "Armas lendárias", "biblioteca": "Biblioteca de descobertas",
	"primordial": "Pedestal dos Primordiais"}
const ROWS := 6
const LOCKED := Color(0.55, 0.5, 0.65)

var kind := "trofeus"
var sheet := 0  # página da lista


static func create(which: String) -> LobbyExhibit:
	var p := LobbyExhibit.new()
	p.kind = which
	return p


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	super()


## Armas lendárias da ferraria e armas de chefe com troféu, uma por modelo.
static func legends(pid: String) -> Array:
	var forge := ModuleRegistry.get_module("forge")
	var prized := DataRegistry.list_defs("trophies").map(func(t: Dictionary) -> String: return t.get("weapon", ""))
	var seen := {}
	var out: Array = []
	for w: Dictionary in forge.weapons(pid) + forge.trade.chest(pid):
		if str(w.get("rarity", "")) != "lendaria" and w.def_id not in prized:
			continue
		var look: Dictionary = forge.stats(w)
		if not seen.has(look.name):
			seen[look.name] = true
			out.append(look)
	return out


## Linhas da página: [nome, texto, conquistada, ícone ou null].
static func rows(which: String, pid: String) -> Array:
	match which:
		"trofeus":
			return DataRegistry.list_defs("trophies").map(func(t: Dictionary) -> Array:
				var goal := Trophies.goal(t.id)
				var part := "" if goal < 2 else "  %d/%d" % [Trophies.count(pid, t.id), goal]
				return [t.name, t.text + part, Trophies.has(pid, t.id), null])
		"armas":
			return legends(pid).map(func(w: Dictionary) -> Array:
				return [w.name, w.description, true, WeaponArt.texture("mao", w)])
		"biblioteca":
			return _found(pid)
		"primordial":
			return DataRegistry.list_defs("companions").map(func(c: Dictionary) -> Array:
				var bond: Dictionary = ModuleRegistry.get_module("companions").bonded(pid, c.id)
				var icon := AtlasTexture.new()
				icon.atlas = load("res://assets/primordiais/%s.png" % c.id)
				icon.region = Rect2(0, 0, 16, 16)
				return [c.name if not bond.is_empty() else "?", "%s Nível %d." % [c.identity, int(bond.get("level", 1))] if not bond.is_empty() \
					else "Elemento: %s. Ainda sem vínculo." % DataRegistry.get_def("elements", c.element).name, not bond.is_empty(), icon])
	return []


## Os cinco livros: [assunto, o que já se achou, completo, null].
static func _found(pid: String) -> Array:
	var character := ModuleRegistry.get_module("character")
	var homes := ModuleRegistry.get_module("homes")
	var fish: Dictionary = character.sheet(pid).get("journal", {}).get("fish", {})
	var secrets: Array = character.sheet(pid).get("secrets", [])
	var heard: Array = ModuleRegistry.get_module("rumors").heard(pid).map(func(r: Dictionary) -> String: return r.def.id)
	return [
		_book("Peixes", "fish", func(d: Dictionary) -> bool: return fish.has(d.id)),
		_book("Rumores", "rumors", func(d: Dictionary) -> bool: return d.id in heard),
		_book("Pistas das casas", "notes", func(d: Dictionary) -> bool: return homes.knows(pid, d.id)),
		_book("Plantas", "ingredients", func(d: Dictionary) -> bool: return homes.studied(pid, d.id)),
		["Segredos", "%d achados. Quantos faltam, ninguém conta." % secrets.size(), not secrets.is_empty(), null],
	]


static func _book(title: String, category: String, known: Callable) -> Array:
	var all := DataRegistry.list_defs(category)
	var mine := all.filter(known)
	var names := ", ".join(mine.map(func(d: Dictionary) -> String: return d.name)) if not mine.is_empty() else "Página em branco."
	return ["%s  %d/%d" % [title, mine.size(), all.size()], names, mine.size() == all.size(), null]


func turn(step: int) -> void:
	sheet += step
	refresh()


func refresh() -> void:
	super()
	var list := rows(kind, _pid)
	_text(TITLES[kind], Rect2(16, 10, 460, 20), _page, 16, GOLD)
	_button("Fechar", Rect2(528, 6, 100, 32), close)
	var pages := maxi(1, ceili(list.size() / float(ROWS)))
	sheet = clampi(sheet, 0, pages - 1)
	if list.is_empty():
		_text("A vitrine está vazia. Entram aqui as armas lendárias da ferraria e as armas dos chefes com troféu.",
			Rect2(40, 140, 560, 60), _page)
	var y := 48.0
	for row: Array in list.slice(sheet * ROWS, (sheet + 1) * ROWS):
		var left := 24.0
		if row[3] != null:
			_icon(row[3], Rect2(20, y, 32, 32)).modulate = Color.WHITE if row[2] else Color(0.1, 0.08, 0.16)
			left = 64.0
		_text(row[0], Rect2(left, y, 590 - left, 14), _page, 8, GOLD if row[2] else LOCKED)
		var words := _text(row[1], Rect2(left, y + 13, 590 - left, 28), _page, 8, Color("f4e7c9") if row[2] else LOCKED)
		words.clip_text = true
		words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		y += 44.0
	if pages > 1:
		_button("Anterior", Rect2(16, 318, 130, 34), turn.bind(-1)).disabled = sheet == 0
		_text("%d de %d" % [sheet + 1, pages], Rect2(290, 328, 80, 14), _page, 8)
		_button("Próxima", Rect2(494, 318, 130, 34), turn.bind(1)).disabled = sheet == pages - 1
