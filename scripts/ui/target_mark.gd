class_name TargetMark
extends Node2D
## Módulo 09 — o desenho que flutua sobre o que o botão de usar vai pegar: balão
## para quem conversa, porta, mão, interrogação, letra i e exclamação. Só mostra;
## quem escolhe o alvo é a cena.

const BODY := Color("f4e7c9")
const INK := Color("1b1424")
const ART := {
	"fala": [".#######.", "#########", "##.#.#.##", "#########", ".#######.", "..##.....", "..#......"],
	"porta": [".#####.", "#######", "##...##", "##...##", "##.#.##", "##...##", "##...##"],
	"mao": ["...#....", "...#....", "...#.#..", "#..#####", "##.#####", ".#######", "..#####."],
	"duvida": [".####.", "##..##", "...##.", "..##..", "......", "..##.."],
	"info": ["..##..", "......", ".###..", "..##..", "..##..", ".####."],
	"alerta": ["##", "##", "##", "##", "..", "##"],
}

var kind := ""


## Que desenho combina com o verbo do botão.
static func kind_for(verb: String) -> String:
	match verb:
		"Conversar", "Falar", "Trocar", "Aceitar":
			return "fala"
		"Entrar", "Sair", "Voltar", "Descer", "Abandonar":
			return "porta"
		"Ler", "Ver", "Consultar":
			return "info"
		"Olhar", "Examinar":
			return "duvida"
		"Reanimar", "Pisar":
			return "alerta"
	return "mao"


func point(what: String, at: Vector2, time: float) -> void:
	show()
	position = (at + Vector2(0, sin(time * 4.0) * 1.5)).round()
	if kind != what:
		kind = what
		queue_redraw()


func _draw() -> void:
	var rows: Array = ART.get(kind, [])
	if rows.is_empty():
		return
	var from := -Vector2(floorf(str(rows[0]).length() / 2.0), rows.size())
	for outline: bool in [true, false]:
		for y in rows.size():
			var row: String = rows[y]
			for x in row.length():
				if row[x] == "#":
					var r := Rect2(from + Vector2(x, y), Vector2.ONE)
					draw_rect(r.grow(1.0) if outline else r, INK if outline else BODY)
