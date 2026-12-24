class_name PathsPanel
extends PagePanel
## Módulo 09 — Mestre de Habilidades: consulta as nove classes, mostra a árvore dos
## três caminhos de cada uma, ensina, experimenta no campo de treino e devolve pontos.
## Quem decide é o host; aqui só há pedidos.

const ERRORS := {"not_in_city": "Só na vila, fora de expedição.", "too_far": "Fale com o Mestre de Habilidades, no campo de treino.",
	"other_class": "Este caminho é de outra classe.", "other_path": "Esqueça o caminho atual antes de trocar.",
	"requires_node": "Aprenda antes os anteriores.", "not_enough_points": "Faltam pontos de habilidade.",
	"already_known": "Você já sabe isto.", "host_only": "Em dupla, quem começa o teste é o anfitrião.",
	"busy": "Resolva antes a expedição proposta.", "same_class": "Esta já é a sua classe."}
const SOFT := Color("b8a9c9")
const GREEN := Color("8fd06a")
const KINDS := {"t1": "Talento", "t2": "Talento", "tec": "Técnica", "t3": "Talento", "t4": "Talento", "fim": "Talento definitivo"}
## Lugar de cada nó na árvore, dentro da página.
const SPOTS := {"t1": Vector2(16, 124), "t2": Vector2(162, 124), "tec": Vector2(89, 170), "t3": Vector2(16, 216), "t4": Vector2(162, 216),
	"fim": Vector2(89, 262)}
const NODE := Vector2(140, 36)

var picked := ""    # classe aberta
var path := ""      # caminho aberto, ou "" quando a classe ainda não tem nenhum
var node := "t1"

var _seen := ""
var _confirming := ""
var _combat: GameModule = ModuleRegistry.get_module("combat")
var _character: GameModule = ModuleRegistry.get_module("character")


func _init() -> void:
	picked = _combat.classes.current(_pid)
	if picked == "":
		picked = DataRegistry.list_defs("combat_classes")[0].id
	path = _combat.paths.current(_pid)
	if path == "":
		_first_path()


func _first_path() -> void:
	var all := ClassPaths.of_class(picked)
	path = "" if all.is_empty() else all[0].id


## A ficha do amigo chega do anfitrião depois do pedido: redesenha quando mudar.
func _process(_delta: float) -> void:
	if _state() != _seen:
		refresh()


func _progression() -> Dictionary:
	return _character.sheet(_pid).get("progression", {})


func _state() -> String:
	return str([_progression().get("path"), _progression().get("skills"), _progression().get("combat_class")])


func show_class(id: String) -> void:
	picked = id
	_first_path()
	if ClassPaths.def(_combat.paths.current(_pid)).get("class", "") == id:
		path = _combat.paths.current(_pid)
	_pick("t1")


func show_path(id: String) -> void:
	path = id
	_pick("t1")


func _pick(id: String) -> void:
	node = id
	message = ""
	_confirming = ""
	refresh()


func _ask(intent: String, payload: Dictionary, done: String) -> void:
	_confirming = ""
	GameSession.request(intent, payload, func(r: Dictionary) -> void:
		message = done if r.ok else str(ERRORS.get(r.error, "Não deu certo."))
		if r.ok:
			_checkpoint()
		if is_inside_tree():
			refresh())


## O primeiro toque avisa; o segundo faz.
func _twice(key: String, warning: String, act: Callable) -> void:
	if _confirming == key:
		act.call()
		return
	_confirming = key
	message = warning
	refresh()


func learn() -> void:
	_ask("combat.learn_path", {"path": path, "node": node}, "Aprendido!")


func forget() -> void:
	_twice("forget", "Todos os pontos do caminho voltam. Confirma?", _ask.bind("combat.reset_path", {}, "Pontos devolvidos."))


func become() -> void:
	var act := _ask.bind("combat.set_class", {"id": picked}, "Agora você é %s." % CombatClasses.def(picked).name)
	if _combat.paths.current(_pid) == "":
		act.call()
	else:
		_twice("become", "O caminho atual sai e os pontos voltam. Confirma?", act)


func try_out() -> void:
	GameSession.request("combat.try_path", {"path": path}, func(r: Dictionary) -> void:
		if r.ok:
			close()
			return
		message = str(ERRORS.get(r.error, "Não deu certo."))
		refresh())


func toggle_technique() -> void:
	var on: bool = _combat.paths.technique(_pid).is_empty()
	_ask("combat.path_tech", {"on": on}, "Técnica no botão." if on else "Técnica fora do botão.")


# --- Desenho


func refresh() -> void:
	super()
	_seen = _state()
	var x := 16
	for c in DataRegistry.list_defs("combat_classes"):
		var b := _button("", Rect2(x, 8, 40, 40), show_class.bind(c.id), c.id == picked)
		_icon(load("res://assets/classes/%s.png" % c.id), Rect2(5, 5, 30, 30), b)
		x += 44
	_text("Pontos: %d" % Evolution.points(_progression()), Rect2(418, 18, 112, 20), _page, 16, GOLD)
	_button("Fechar", Rect2(532, 8, 92, 40), close)
	var c := CombatClasses.def(picked)
	var mine: bool = _combat.classes.current(_pid) == picked
	_text(c.name + (" (sua classe)" if mine else ""), Rect2(16, 54, 300, 18), _page, 16, GOLD)
	if not mine:
		_button("Confirmar?" if _confirming == "become" else "Virar " + c.name, Rect2(414, 52, 210, 32), become, _confirming == "become")
	if path == "":
		_text(c.text, Rect2(16, 80, 420, 20), _page)
		_text("Domínio: " + MasterPanel.domain_text(c), Rect2(16, 116, 600, 40), _page, 8)
		_text("Os caminhos desta classe ainda não chegaram.", Rect2(16, 170, 600, 20), _page, 16, SOFT)
		_text(message, Rect2(16, 330, 600, 14), _page, 8, GOLD)
		return
	x = 16
	for d in ClassPaths.of_class(picked):
		var b := _button("", Rect2(x, 86, 200, 34), show_path.bind(d.id), d.id == path)
		_icon(PathArt.icon(d.id), Rect2(6, 3, 28, 28), b)
		_text(d.name, Rect2(40, 8, 158, 20), b, 16, GREEN if _combat.paths.current(_pid) == d.id else Color("f4e7c9"))
		x += 204
	_draw_tree()
	_draw_detail(mine)


func _has(id: String) -> bool:
	return _combat.paths.current(_pid) == path and _combat.paths.has(_pid, id)


static func piece(d: Dictionary, id: String) -> Dictionary:
	return d.technique if id == "tec" else d.final if id == "fim" else d.talents[ClassPaths.TALENTS[id]]


func _draw_tree() -> void:
	for id: String in ClassPaths.NODES:
		for need: String in ClassPaths.NODES[id]:
			var line := Line2D.new()
			line.width = 2.0
			line.default_color = PathArt.tint(path) if _has(need) else Color("3a3048")
			line.add_point(SPOTS[need] + NODE / 2.0)
			line.add_point(SPOTS[id] + NODE / 2.0)
			_page.add_child(line)
	for id: String in SPOTS:
		var b := _button("", Rect2(SPOTS[id], NODE), _pick.bind(id), id == node)
		_text(KINDS[id], Rect2(8, 5, 124, 10), b, 8, GREEN if _has(id) else SOFT)
		_text(piece(ClassPaths.def(path), id).name, Rect2(8, 18, 130, 12), b, 8)
	_text("Verde: você já sabe.", Rect2(16, 304, 280, 10), _page, 8, SOFT)


func _draw_detail(mine: bool) -> void:
	var d := ClassPaths.def(path)
	var part := piece(d, node)
	_text(d.text, Rect2(318, 126, 306, 24), _page, 8, SOFT)
	_text(part.name, Rect2(318, 150, 306, 20), _page, 16, PathArt.tint(path))
	_text(detail_text(d, node), Rect2(318, 172, 306, 60), _page, 8)
	var cost := int(ClassPaths.COSTS[node])
	var note := "Aprendido." if _has(node) else "Custa %d ponto%s." % [cost, "" if cost == 1 else "s"]
	var why := "" if _has(node) else _blocked(mine, cost)
	_text(note + (" " + why if why != "" else ""), Rect2(318, 234, 306, 24), _page, 8, GREEN if _has(node) else SOFT)
	if node == "tec" and _has("tec"):
		_button("Tirar do botão" if not _combat.paths.technique(_pid).is_empty() else "Pôr no botão", Rect2(318, 262, 306, 36), toggle_technique)
	elif not _has(node):
		_button("Aprender", Rect2(318, 262, 306, 36), learn).disabled = why != ""
	_button("Experimentar", Rect2(318, 304, 164, 36), try_out)
	if _combat.paths.current(_pid) != "":
		_button("Certeza?" if _confirming == "forget" else "Esquecer", Rect2(486, 304, 138, 36), forget, _confirming == "forget")
	_text(message, Rect2(16, 322, 296, 24), _page, 8, GOLD)


func _blocked(mine: bool, cost: int) -> String:
	if not mine:
		return ERRORS.other_class
	if _combat.paths.current(_pid) not in ["", path]:
		return ERRORS.other_path
	if not ClassPaths.NODES[node].all(_has):
		return ERRORS.requires_node
	return "" if Evolution.points(_progression()) >= cost else ERRORS.not_enough_points


static func detail_text(d: Dictionary, id: String) -> String:
	var part := piece(d, id)
	if id != "tec":
		return part.text
	return "%s.\nGasta %d de Alcoolismo e recarrega em %d s. Usa o dano da arma na mão." % [
		str(part.text).left(1).to_upper() + str(part.text).substr(1), int(part.cost), int(part.recharge)]
