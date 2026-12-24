extends PagePanel
## Painel de teste: só manda comandos para o anfitrião (dev_session.gd).

const Session := preload("res://scripts/dev/dev_session.gd")
const TABS := {"sessao": "Sessão", "heroi": "Ficha", "armas": "Armas", "elixires": "Elixires", "mobs": "Mobs", "dano": "Dano"}
const PER_PAGE := 24
const ERRORS := {"host_only": "Só o anfitrião usa o painel de teste.", "not_in_city": "Comece na vila ou nos arredores.",
	"busy": "Resolva antes a expedição proposta.", "already_training": "Saia do campo de treino antes.", "not_testing": "Comece a sessão de teste.",
	"not_custom": "Personagem fixo usa os próprios poderes. Escolha o Personalizável.", "no_domain": "Essa Expansão ainda não existe.",
	"dev_off": "Painel desligado nesta versão."}

static var _tab := "sessao"
static var _level := 10
static var _slot := 0
static var _pages := {}

var overlay: Node2D

var _combat: GameModule = ModuleRegistry.get_module("combat")
var _character: GameModule = ModuleRegistry.get_module("character")


func command(what: String, more := {}, done := "Feito.", leave := false) -> void:
	GameSession.request("dev.command", {"do": what}.merged(more), func(r: Dictionary) -> void:
		if not is_inside_tree():
			return
		message = done if r.ok else ERRORS.get(r.error, "Não deu certo.")
		if r.ok and leave:
			close()
		else:
			refresh())


func show_tab(id: String) -> void:
	_tab = id
	message = ""
	refresh()


func turn(step: int) -> void:
	_pages[_tab] = int(_pages.get(_tab, 0)) + step
	refresh()


func refresh() -> void:
	super()
	_button("Fechar", Rect2(532, 8, 92, 32), close)
	_text(message if message != "" else "Painel de teste. Nada daqui vai para o save.", Rect2(16, 344, 600, 12), _page, 8, GOLD)
	if not _combat.dev.active():
		_draw_start()
		return
	var x := 16.0
	for id: String in TABS:
		_button(TABS[id], Rect2(x, 8, 82, 32), show_tab.bind(id), id == _tab)
		x += 85
	call("_draw_" + _tab)


func _draw_start() -> void:
	_text("Painel de teste", Rect2(16, 14, 400, 20), _page, 16, GOLD)
	_text("A sessão abre no campo de treino, com uma cópia da sua ficha e tudo liberado. Ao sair ou reiniciar, a ficha volta como estava. XP, itens, moedas e desbloqueios de teste não são gravados.",
		Rect2(16, 60, 600, 100), _page, 16)
	_button("Começar a sessão de teste", Rect2(170, 200, 300, 48), command.bind("start", {}, "", true))


func _draw_sessao() -> void:
	_row("Campo", 48, [["Restaurar vida e Alcoolismo", "restore", {}], ["Limpar mobs", "clear", {}], ["Reiniciar teste", "restart", {}]])
	_text("Recarga de especiais e domínios", Rect2(16, 114, 400, 12), _page, 8, GOLD)
	var x := 16.0
	for s: float in Session.RECHARGES:
		var name := "Normal" if s < 0.0 else ("Zero" if s == 0.0 else "%d s" % int(s))
		_button(name, Rect2(x, 128, 96, 40), command.bind("recharge", {"seconds": s}), _combat.dev.recharge == s)
		x += 100
	_button("Zerar agora", Rect2(x, 128, 108, 40), command.bind("rest", {}, "Recargas zeradas e barra de domínio cheia."))
	_text("Com uma recarga de teste, a barra de domínio fica cheia sozinha. O domínio pede nível %d e um mob por perto." % Unlocks.domain_level(), Rect2(16, 174, 600, 24), _page, 8)
	_button("Sair e voltar para a vila", Rect2(16, 280, 300, 48), command.bind("leave", {}, "", true))


func _row(title: String, y: float, buttons: Array) -> void:
	_text(title, Rect2(16, y, 400, 12), _page, 8, GOLD)
	for i in buttons.size():
		_button(buttons[i][0], Rect2(16 + i * 204, y + 14, 200, 40), command.bind(buttons[i][1], buttons[i][2]))


func _draw_heroi() -> void:
	var sheet: Dictionary = _character.sheet(_pid)
	var level := int(sheet.progression.level)
	_text("Nível %d" % level, Rect2(16, 54, 100, 20), _page, 16, GOLD)
	var x := 116.0
	for option: Array in [["-10", level - 10], ["-1", level - 1], ["+1", level + 1], ["+10", level + 10], ["1", 1], ["10", 10], ["30", 30], ["50", 50]]:
		_button(option[0], Rect2(x, 46, 60, 32), command.bind("level", {"level": clampi(option[1], 1, Session.MAX_LEVEL)}))
		x += 63
	var custom: bool = sheet.identity.get("custom", false)
	var who: Array = Array(DataRegistry.list_ids("lineages")) + ["personalizavel"]
	for i in who.size():
		var here: bool = custom if who[i] == "personalizavel" else (not custom and sheet.identity.lineage == who[i])
		_button("Personalizável" if who[i] == "personalizavel" else DataRegistry.get_def("lineages", who[i]).name,
			Rect2(16 + (i % 4) * 152, 84 + int(i / 4.0) * 32, 149, 30), command.bind("character", {"id": who[i]}), here)
	var y := 152.0
	for l in DataRegistry.list_defs("lineages"):
		var column := 0
		for slot: String in PowersPage.SLOTS:
			var what: String = {"passiva": "passive", "especial": "power", "dominio": "domain"}[slot]
			var missing: bool = slot == "dominio" and Unlocks.domain_for(l.id) == ""
			var b := _button("" if missing else str(PowersPage.option(l.id, slot).name), Rect2(16 + column * 203, y, 200, 25),
				command.bind(what, {"id": l.id}), PowersPage.owner_in(_pid, slot) == l.id)
			_shrink(b, 200)
			b.disabled = missing or not custom
			column += 1
		y += 27


func _draw_armas() -> void:
	var held: String = _combat.held(_pid).get("def_id", "")
	_grid("weapons", 48, func(d: Dictionary) -> void: command("weapon", {"id": d.id}, "%s na mão." % d.name),
		func(d: Dictionary) -> bool: return d.id == held)


func _draw_elixires() -> void:
	var alchemy := ModuleRegistry.get_module("alchemy")
	var potions: Array = alchemy.potions(_pid)
	for i in potions.size():
		_button("Atalho %d" % (i + 1), Rect2(16 + i * 122, 46, 118, 28), func() -> void:
			_slot = i
			refresh(), i == _slot)
	_grid("seals", 80, func(d: Dictionary) -> void: command("elixir", {"id": d.id, "slot": _slot}, "%s no atalho %d." % [d.name, _slot + 1]),
		func(d: Dictionary) -> bool: return Seals.of(potions[_slot]) == d.id)


func _draw_mobs() -> void:
	_text("Mob nível %d" % _level, Rect2(16, 54, 160, 20), _page, 16, GOLD)
	var x := 196.0
	for option: Array in [["-10", -10], ["-1", -1], ["+1", 1], ["+10", 10]]:
		_button(option[0], Rect2(x, 46, 70, 28), func() -> void:
			_level = clampi(_level + option[1], 1, Session.MAX_LEVEL)
			refresh())
		x += 74
	_button("Limpar mobs", Rect2(x, 46, 130, 28), command.bind("clear"))
	_grid("enemies", 80, func(d: Dictionary) -> void:
		close()
		overlay.place(d.id, _level), func(_d: Dictionary) -> bool: return false)


func _draw_dano() -> void:
	var r := Training.report(_combat.training.view(_pid))
	var y := 50
	for line: Array in [["Dano acumulado", r.damage], ["Dano por segundo", r.dps], ["Maior golpe", r.best_hit]]:
		_text(line[0], Rect2(16, y, 220, 20), _page, 16)
		_text("%s corações (%s pontos)" % [TrainingHud.hearts(line[1]), String.num(line[1], 1).trim_suffix(".0").replace(".", ",")],
			Rect2(240, y, 380, 20), _page, 16, GOLD)
		y += 26
	_button("Zerar contador", Rect2(16, 140, 200, 44), command.bind("zero", {}, "Contador zerado."))
	_text("Zerar sozinho depois deste tempo sem causar dano", Rect2(16, 202, 500, 12), _page, 8, GOLD)
	var x := 16.0
	for s: float in Session.RESETS:
		_button("Não" if s == 0.0 else "%d s" % int(s), Rect2(x, 218, 96, 40), command.bind("auto_reset", {"seconds": s}), _combat.dev.auto_reset == s)
		x += 100
	_text("Os mesmos números aparecem na tela durante a luta.", Rect2(16, 268, 600, 12), _page, 8)


## Letra pequena, sem deixar o nome comprido alargar o botão.
static func _shrink(b: Button, width: float) -> void:
	b.add_theme_font_size_override("font_size", 8)
	b.clip_text = true
	b.size = Vector2(width, 25)


## Lista em três colunas, com páginas. O nome diz a escolha; a cor, a atual.
func _grid(category: String, top: float, choose: Callable, is_current: Callable) -> void:
	var all: Array = DataRegistry.list_defs(category)
	var pages := ceili(all.size() / float(PER_PAGE))
	var at := posmod(int(_pages.get(_tab, 0)), pages)
	_pages[_tab] = at
	var i := 0
	for d: Dictionary in all.slice(at * PER_PAGE, (at + 1) * PER_PAGE):
		var level := " (Nv %d)" % int(d.min_level) if d.has("min_level") else ""
		var b := _button(str(d.name) + level, Rect2(16 + (i % 3) * 203, top + int(i / 3.0) * 27, 200, 25), choose.bind(d), is_current.call(d))
		_shrink(b, 200)
		i += 1
	_button("Antes", Rect2(400, 306, 80, 32), turn.bind(-1))
	_text("%d/%d" % [at + 1, pages], Rect2(490, 316, 40, 12), _page, 8)
	_button("Mais", Rect2(540, 306, 80, 32), turn.bind(1))
