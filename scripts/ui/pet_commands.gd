class_name PetCommands
extends PagePanel
## Módulo 09 — comandos rápidos do pet: cinco modos e o especial. O jogo continua
## por trás, e um toque já escolhe e fecha.

const ERRORS := {"tired": "Seu pet está descansando.", "resting": "O especial ainda está voltando.", "down": "Agora não dá.",
	"no_pet": "Nenhum pet está com você.", "locked": "Seu pet ainda não aprendeu."}
const HELP := {"seguir": "Anda com você", "ficar": "Espera aqui", "atacar": "Vai no seu alvo", "proteger": "Fica por perto", "recuar": "Não luta"}

signal said(text: String)

var _pets: GameModule = ModuleRegistry.get_module("pets")


func _ready() -> void:
	super()
	color = Color(0.08, 0.05, 0.12, 0.45)


func refresh() -> void:
	super()
	var f: Dictionary = _pets.out.get(_pid, {})
	if f.is_empty():
		_text(ERRORS.no_pet, Rect2(120, 150, 400, 20), _page)
		_button("Fechar", Rect2(254, 190, 132, 40), close)
		return
	var e: Dictionary = _pets.entry(_pid, f.species)
	var box := Panel.new()
	box.add_theme_stylebox_override("panel", load("res://assets/ui/janela.tres"))
	box.position = Vector2(96, 72)
	box.size = Vector2(448, 224)
	_page.add_child(box)
	_text("%s, nível %d" % [e.name, int(e.level)], Rect2(116, 86, 300, 20), _page, 16, GOLD)
	_button("Fechar", Rect2(436, 82, 94, 32), close)
	var i := 0
	for mode: String in _pets.MODES:
		_choice(i, _pets.MODES[mode], HELP[mode], _send.bind("pets.mode", {"mode": mode}), f.mode == mode)
		i += 1
	var special: Dictionary = _pets.def(f.species).special
	var note := "Descansando" if f.tired > 0.0 else ("Volta em %ds" % ceili(f.rest) if f.rest > 0.0 else str(special.name))
	_choice(i, "Habilidade", note, _send.bind("pets.special", {}), false)


func _choice(i: int, text: String, note: String, action: Callable, selected: bool) -> void:
	var corner := Vector2(112 + (i % 3) * 139, 124 + (i / 3) * 80)
	_button(text, Rect2(corner, Vector2(134, 44)), action, selected)
	_text(note, Rect2(corner + Vector2(4, 47), Vector2(130, 24)), _page, 8)


func _send(intent: String, payload: Dictionary) -> void:
	GameSession.request(intent, payload, func(r: Dictionary) -> void:
		if not r.ok:
			said.emit(ERRORS.get(r.error, "Não deu certo."))
		elif r.changes.has("mode"):
			said.emit("%s: %s" % [_pets.entry(_pid, _pets.active(_pid)).get("name", "Pet"), _pets.MODES[r.changes.mode]]))
	close()
