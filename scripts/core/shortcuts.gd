class_name Shortcuts
extends RefCounted
## Teclas do jogo no computador. As padrões vêm do project.godot; as trocadas
## pela pessoa ficam em `settings.keys` do profile.json, como {ação: tecla física}.

## Ações que podem mudar de tecla, na ordem em que aparecem em Configurações.
const ACTIONS := {
	"domain": "Expansão de domínio",
	"move_up": "Andar para cima", "move_down": "Andar para baixo", "move_left": "Andar à esquerda", "move_right": "Andar à direita",
	"attack": "Atacar", "charge": "Golpe carregado", "dodge": "Esquivar", "interact": "Usar e pegar", "swap_weapon": "Trocar de arma",
	"special": "Poder de raça", "technique": "Técnica", "weapon_skill": "Magia da arma", "inventory": "Bolsa",
	"weapons": "Armas", "skills": "Habilidades", "map": "Mapa", "pet_commands": "Comandos do pet", "pet_special": "Habilidade do pet",
	"potion_1": "Selo 1", "potion_2": "Selo 2", "potion_3": "Selo 3", "potion_4": "Selo 4", "potion_5": "Selo 5",
}
## Teclas com função fixa: menu, corrida, setas e as de teste.
const RESERVED := [KEY_ESCAPE, KEY_SHIFT, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_ENTER, KEY_F5, KEY_F9]
const NAMES := {"Space": "Espaço", "Escape": "Esc", "Ctrl": "Ctrl", "Backspace": "Apagar", "CapsLock": "Caps"}


## Aparelho de toque. "-- --toque" mostra no computador os controles do celular.
static var touch := OS.has_feature("mobile") or "--toque" in OS.get_cmdline_user_args()


## Teclado só interessa onde não há toque.
static func visible() -> bool:
	return not touch


static func key(action: String) -> int:
	var event := _event(action)
	return 0 if event == null else event.physical_keycode


## Nome curto da tecla, no teclado da pessoa.
static func label(action: String) -> String:
	var code := key(action)
	if code == 0:
		return ""
	var shown := DisplayServer.keyboard_get_keycode_from_physical(code) if DisplayServer.get_name() != "headless" else code
	var text := OS.get_keycode_string(shown if shown != 0 else code)
	return NAMES.get(text, text)


static func _event(action: String) -> InputEventKey:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			return event
	return null


## Volta ao padrão e aplica o que a pessoa trocou. O que vier estranho do
## arquivo é ignorado.
static func apply(saved: Variant) -> void:
	for action: String in ACTIONS:
		InputMap.action_erase_events(action)
		for event: InputEvent in ProjectSettings.get_setting("input/" + action).events:
			InputMap.action_add_event(action, event)
	if saved is Dictionary:
		for action: Variant in saved:
			var code: Variant = saved[action]
			if ACTIONS.has(action) and (code is int or code is float) and int(code) > 0 and int(code) not in RESERVED:
				_set_key(action, int(code))


static func _set_key(action: String, code: int) -> void:
	var rest := InputMap.action_get_events(action)
	rest.erase(_event(action))
	var event := InputEventKey.new()
	event.device = -1
	event.physical_keycode = code as Key
	InputMap.action_erase_events(action)
	for one: InputEvent in [event] + rest:
		InputMap.action_add_event(action, one)


## Liga uma ação a uma tecla. Se outra ação já usava essa tecla, as duas trocam.
static func bind(action: String, code: int) -> bool:
	if code <= 0 or code in RESERVED or not ACTIONS.has(action):
		return false
	for other: String in ACTIONS:
		if other != action and key(other) == code:
			_set_key(other, key(action))
	_set_key(action, code)
	return true


## Só o que é diferente do padrão, para guardar.
static func changes() -> Dictionary:
	var out := {}
	for action: String in ACTIONS:
		for event: InputEvent in ProjectSettings.get_setting("input/" + action).events:
			if event is InputEventKey:
				if (event as InputEventKey).physical_keycode != key(action):
					out[action] = key(action)
				break
	return out
