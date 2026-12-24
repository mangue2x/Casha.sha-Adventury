class_name SettingsPanel
extends PagePanel
## Módulo 09 — configurações por categoria. Cada linha muda uma preferência de
## Settings, que grava sozinho. Uma preferência nova é uma linha em TABS.

const ON_OFF := ["Desligado", "Ligado"]
const PERCENTS := "%"
## Categoria -> linhas [preferência, nome, como mostrar o valor]. O valor é uma
## lista de textos, na ordem das opções, ou PERCENTS.
const STICK := "Analógico"
const TABS := {
	"Geral": [
		["language", "Idioma", ["Português"]],
		["fullscreen", "Tela cheia", ON_OFF],
		["pause_on_leave", "Pausar ao minimizar", ON_OFF],
		["button_sound", "Som dos botões", ON_OFF],
		["vibration", "Vibrar ao tocar", ON_OFF],
	],
	"Áudio": [
		["master_volume", "Volume geral", PERCENTS],
		["music_volume", "Música", PERCENTS],
		["sfx_volume", "Efeitos", PERCENTS],
		["ambient_volume", "Ambiente", PERCENTS],
		["muted", "Silenciar tudo", ON_OFF],
	],
	"Gráficos": [
		["particles", "Partículas", ON_OFF],
		["lights", "Iluminação", ON_OFF],
		["fps_limit", "Quadros por segundo", ["30", "60", "Sem limite"]],
		["screen_shake", "Tremor da câmera", ON_OFF],
		["ritual_anim", "Animação do ritual", ["Completa", "Reduzida", "Instantânea"]],
	],
	"Controles": [
		["button_size", "Tamanho dos botões", PERCENTS],
		["button_side", "Distância da borda", ["0", "1", "2", "3", "4", "5", "6"]],
		["button_height", "Altura", ["0", "1", "2", "3", "4", "5", "6"]],
		["button_opacity", "Opacidade", PERCENTS],
		["tap_walk", "Andar com um toque", ON_OFF],
	],
	STICK: [
		["stick_size", "Tamanho", PERCENTS],
		["stick_sense", "Sensibilidade", ["Baixa", "Normal", "Alta"]],
		["stick_fixed", "Preso no canto", ON_OFF],
		["stick_opacity", "Opacidade", PERCENTS],
		["left_handed", "Modo canhoto", ON_OFF],
	],
	"Combate": [
		["attack_mode", "Botão de atacar", ["Segurar repete", "Um por toque"]],
		["impact", "Impacto dos golpes", ["Desligado", "Leve", "Completo"]],
		["slow_motion", "Câmera lenta", ON_OFF],
		["damage_numbers", "Números de dano", ON_OFF],
	],
	"Interface": [
		["compact_hud", "HUD reduzida", ON_OFF],
		["minimap", "Minimapa", ON_OFF],
		["text_speed", "Velocidade das falas", ["Instantânea", "Rápida", "Normal", "Lenta"]],
		["toast_size", "Tamanho dos alertas", ["Pequeno", "Médio", "Grande"]],
		["flashes", "Clarões na tela", ON_OFF],
	],
}
const NOTES := {
	"Geral": "O jogo ainda só existe em português.",
	"Áudio": "Os volumes valem para todos os sons do jogo.",
	"Gráficos": "Em aparelhos mais simples, 30 quadros por segundo economizam bateria.",
	"Controles": "Vale para os botões de toque da exploração.",
	STICK: "Solto, ele nasce onde o dedo encosta. O modo canhoto troca os botões de lado com ele.",
	"Combate": "Em Um por toque, segurar o botão carrega o golpe. A câmera lenta só vale para quem joga sozinho.",
	"Interface": "A HUD reduzida mostra só nome, vida e escudo.",
}
const TAB_ICONS := {"Geral": "configuracoes", "Áudio": "master_volume", "Gráficos": "graficos",
	"Controles": "controles", "Combate": "impact", "Interface": "interface"}
## Só fazem sentido em um tipo de aparelho.
const DESKTOP_ONLY := ["fullscreen"]
const MOBILE_ONLY := ["pause_on_leave", "vibration"]

var tab := "Geral"
## No computador, Controles mostra as teclas; um botão leva aos botões de toque.
var keys_view := Shortcuts.visible()
## Áudio tem uma segunda página: a escolha da música de base.
var music_view := false

var _content: Control


func refresh() -> void:
	super()
	MenuKit.text("Configurações", Rect2(16, 14, 300, 20), _page, 16, GOLD)
	MenuKit.button("Voltar", Rect2(512, 8, 112, 32), close, _page)
	var x := 16
	for id: String in TABS:
		if id == STICK:
			continue  # é uma página de Controles
		var lit := id == tab or (tab == STICK and id == "Controles")
		var wide := id.length() * 12 + 8
		var b := MenuKit.button("", Rect2(x, 44, wide, 44), show_tab.bind(id), _page, null, lit)
		var art := MenuKit.icon(TAB_ICONS[id])
		if art.get_width() > 16:  # só o miolo, sem a moldura redonda
			var core := AtlasTexture.new()
			core.atlas = art
			core.region = Rect2(6, 6, 12, 12)
			art = core
		MenuKit.picture(art, Rect2((Vector2(wide / 2.0, 13) - art.get_size() / 2.0).floor(), art.get_size()), b)
		MenuKit.text(id, Rect2(0, 21, wide, 20), b, 16, GOLD if lit else MenuKit.CREAM).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if lit and is_inside_tree():
			b.grab_focus()
		x += wide + 5
	_draw_rows()


func show_tab(id: String) -> void:
	if id == tab:
		return
	tab = id
	music_view = false
	refresh()
	MenuKit.slide_in(_content, Vector2(12, 0), MenuKit.TAB_TIME)


static func rows(id: String) -> Array:
	var hidden := DESKTOP_ONLY if OS.has_feature("mobile") else MOBILE_ONLY
	return TABS[id].filter(func(row: Array) -> bool: return row[0] not in hidden)


func _draw_rows() -> void:
	_content = Control.new()
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(_content)
	if tab == "Controles" and Shortcuts.visible():
		MenuKit.button("Botões da tela" if keys_view else "Teclado", Rect2(338, 8, 166, 32), _flip_keys, _content)
		if keys_view:
			_content.add_child(KeysPage.new())
			return
	if tab in ["Controles", STICK]:
		var other := "Controles" if tab == STICK else STICK
		MenuKit.button("Botões" if tab == STICK else STICK, Rect2(180, 8, 150, 32), show_tab.bind(other), _content)
	if tab == "Áudio":
		MenuKit.button("Volumes" if music_view else "Música de base", Rect2(308, 2, 196, 40), _flip_music, _content)
		if music_view:
			_content.add_child(MusicPage.new())
			return
	var y := 96
	var pitch := 54 if rows(tab).size() < 5 else 45  # cinco linhas cabem mais juntas
	var up := 0 if pitch == 54 else 3
	for row: Array in rows(tab):
		var frame := Panel.new()
		frame.add_theme_stylebox_override("panel", load("res://assets/ui/dialogo.tres"))
		frame.position = Vector2(16, y)
		frame.size = Vector2(608, pitch - 5)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_content.add_child(frame)
		MenuKit.picture(MenuKit.icon("mapa" if row[0] == "minimap" else row[0]), Rect2(28, y + 12 - up, 24, 24), _content)
		MenuKit.text(row[1], Rect2(64, y + 15 - up, 270, 20), _content)
		var shown := MenuKit.text(value_text(row), Rect2(380, y + 15 - up, 180, 20), _content, 16, GOLD)
		shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var fixed: bool = Settings.OPTIONS[row[0]][1].size() < 2
		for step: int in [-1, 1]:
			var b := MenuKit.button("", Rect2(338 if step < 0 else 562, y + 6 - up, 40, 36), _turn.bind(row, step, shown), _content,
				load("res://assets/ui/seta_%s.png" % ("esquerda" if step < 0 else "direita")))
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.disabled = fixed
		y += pitch
	MenuKit.text(NOTES[tab], Rect2(20, 324, 600, 16), _content, 8, GOLD)


func _flip_keys() -> void:
	keys_view = not keys_view
	refresh()


func _flip_music() -> void:
	music_view = not music_view
	refresh()


static func value_text(row: Array) -> String:
	var now: Variant = Settings.value(row[0])
	if row[2] is String:
		return "%d%%" % roundi(float(now) * 100.0)
	return row[2][Settings.OPTIONS[row[0]][1].find(now)]


## Chaves dão a volta; as outras param no fim da lista.
func _turn(row: Array, step: int, shown: Label) -> void:
	var choices: Array = Settings.OPTIONS[row[0]][1]
	var at := choices.find(Settings.value(row[0])) + step
	Settings.put(row[0], choices[posmod(at, choices.size()) if choices.size() == 2 else clampi(at, 0, choices.size() - 1)])
	shown.text = value_text(row)
