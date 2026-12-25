class_name CurvePanel
extends ForgeGamePanel
## Módulo 09 — O Robô Que Só Dá Ré: o minigame da forja com a espada velha do
## Ferreiro. Aqui o golpe bom é o que pega fora do meio, e entorta a lâmina.

const STEEL := Color("aebed5")


func _load_job() -> Dictionary:
	return {"name": "a espada velha do Ferreiro", "seed": CurveTask.seed_of(_pid)}


func _new_game() -> ForgeGame:
	return ForgeGame.new(int(_job.seed), CurveTask.AIM)


func _guide() -> String:
	return "O câmbio do robô precisa de uma curva. Segure o fole para manter o calor e martele na ponta dourada, longe do meio."


func send() -> void:
	_sent = true
	GameSession.request("quests.curve", {"trace": game.trace}, func(r: Dictionary) -> void:
		if not is_inside_tree():
			return
		result = r.changes if r.ok else {"score": 0, "bent": false}
		_play("rank_a" if result.bent else "rank_d")
		refresh())


func _again() -> void:
	game = _new_game()
	result = {}
	_sent = false
	_countdown = 1.0
	_late = 0.0
	refresh()


func _draw_result() -> void:
	if _board.get_parent() == null:
		add_child(_board)
	_board.queue_redraw()
	_text("Saiu torta! Do jeitinho que o robô gosta." if result.bent else "Continua reta. O Ferreiro ficou até orgulhoso.",
		Rect2(40, 14, 560, 20), _page, 16, GOLD)
	_text("Leve para o Mendigo, perto da ferraria." if result.bent else "Bata mais perto da faixa dourada, com a lâmina quente.",
		Rect2(40, 40, 560, 20), _page, 8)
	if result.bent:
		_button("Pegar a espada torta", Rect2(200, 304, 240, 44), close)
	else:
		_button("Tentar de novo", Rect2(80, 304, 220, 44), _again)
		_button("Deixar para depois", Rect2(340, 304, 220, 44), close)


## Quanto a lâmina já entortou, de 0 a 1.
func bend() -> float:
	var sum := 0.0
	for s in game.strikes:
		sum += maxf(0.0, s)
	return sum / ForgeGame.ROUNDS


func _draw_piece(shake: Vector2) -> void:
	var points := PackedVector2Array()
	var at := Vector2(300, 158) + shake
	var way := Vector2.RIGHT
	for i in 13:
		points.append(at)
		at += way * 10.0
		way = way.rotated(-bend() * 0.2 if i > 3 else 0.0)
	var tint := STEEL.lerp(HOT, clampf(game.heat / 130.0, 0.0, 1.0))
	_board.draw_line(Vector2(272, 158) + shake, Vector2(300, 158) + shake, Color("6b4a2f"), 8.0)
	_board.draw_line(Vector2(300, 146) + shake, Vector2(300, 170) + shake, Color("a9744a"), 5.0)
	_board.draw_polyline(points, tint.darkened(0.35), 14.0)
	_board.draw_polyline(points, tint, 9.0)
