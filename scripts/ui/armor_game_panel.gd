class_name ArmorGamePanel
extends ForgeGamePanel
## Módulo 09 — o minigame da forja para uma peça de armadura. As regras do jogo
## são as mesmas; muda o pedido ao host e o resultado.


func _load_job() -> Dictionary:
	var job := ArmorSmith.pending(ModuleRegistry.get_module("character").sheet(_pid)).duplicate(true)
	job["name"] = Armor.def(job.armor).name
	return job


func _job_icon() -> Texture2D:
	return Armor.icon(_job.armor)


func _order() -> Array:
	return ["armor.finish", {"trace": game.trace, "job": _job.id}]


func _rank() -> String:
	return result.piece.quality


func _draw_result() -> void:
	var p: Dictionary = result.piece
	_text("Armadura forjada!", Rect2(40, 14, 560, 20), _page, 16, GOLD)
	_icon(Armor.icon(p.def_id), Rect2(56, 60, 96, 96))
	_text(Armor.def(p.def_id).name, Rect2(180, 52, 420, 40), _page, 16, GOLD)
	_text("%s\nIntegridade %d\nFeita por %s\n\nEla está com você. Vista na Ficha, em Armaduras." % [ArmorPanel.bonus_text(Armor.piece_bonus(p)),
		int(p.max_integrity), p.maker], Rect2(180, 100, 420, 160), _page, 8)
	_text("Rank %s" % p.quality, Rect2(56, 170, 110, 24), _page, 16, RANK_COLORS[p.quality])
	_text("Nota %d" % int(result.score), Rect2(56, 194, 110, 14), _page, 8)
	if int(result.levels) > 0:
		_text("O ofício subiu para o nível %d!" % _forge.smith_level(str(p.maker_id)), Rect2(40, 280, 560, 16), _page, 8, GOLD)
	_button("Pegar a peça", Rect2(200, 304, 240, 44), close)
