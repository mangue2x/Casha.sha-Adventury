class_name ActivePerksPanel
extends PagePanel
## Módulo 09 — moldura do menu para a lista de perks (PerksPage). O menu só a
## abre quando o arquivo da lista existe.


func refresh() -> void:
	super()
	MenuKit.text("Elixires ativos", Rect2(16, 14, 300, 20), _page, 16, GOLD)
	MenuKit.button("Voltar", Rect2(512, 8, 112, 32), close, _page).grab_focus()
	if ResourceLoader.exists(ExitRules.PERKS):
		_page.add_child((load(ExitRules.PERKS) as GDScript).call("create", Rect2(16, 48, 608, 304)))
