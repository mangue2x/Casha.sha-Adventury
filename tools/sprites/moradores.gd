extends SceneTree
## Godot --headless --path . --script tools/sprites/moradores.gd
## Desenha Ronaldo, Cleitinho, Seu Silvestre e José Delivery no tamanho e nas
## proporções do personagem do jogador: quadro de 16x16, contorno escuro e cabeça
## maior que o corpo.
##
## Ronaldo e Cleitinho saem na folha comum de morador (96x64). Seu Silvestre tem
## cinco animações próprias, em quadros de 32x32 com os pés na linha 27
## (scripts/ui/art/driver_art.gd). José vem montado na moto, num quadro de 32x32.

const NPCS := "res://assets/characters/npcs/"
const INK := {"O": "1b1424", "E": "1b1424", "P": "f08aa8", "W": "f6f1e4", "w": "cfc6c4", "G": "ffcb54", "R": "e2405a"}
const WHO := {
	"ronaldo": {"S": "e8955a", "h": "3a2c34", "M": "5a3a34", "Y": "f2c03c", "A": "1f7f74", "a": "155a56", "B": "7a4a2e"},
	"cleitinho": {"S": "8a5434", "H": "241c30", "h": "8d8a98", "V": "4a2c50", "v": "341e3c"},
	"silvestre": {"S": "efa06a", "h": "8d8a98", "M": "5a3a34", "T": "3a7fa0", "t": "2a5c7c", "U": "4a8fd0", "u": "3570a8", "n": "2c3560", "C": "f6f1e4"},
}
const ART := {
	"ronaldo": {
		"down": [
			"................",
			"....OOOOOOOO....",
			"...OSSSSSSSSO...",
			"..OSSSSSSSSSSO..",
			"..OhSSSSSSSShO..",
			"..OhSSSSSSSShO..",
			"..OSSESSSSESSO..",
			"..OSSESSSSESSO..",
			"...OSSMMMMSSO...",
			"....OOSSSSOO....",
			"...OWWAYYAYYO...",
			"..OWWOAAAAOYYO..",
			"..OSSOARRAOSSO..",
			"...OOAAAAAAOO...",
			"...OBBBOOBBBO...",
			"...OOOOOOOOOO...",
		],
		"up": [
			"................",
			"....OOOOOOOO....",
			"...OSSSSSSSSO...",
			"..OSSSSSSSSSSO..",
			"..OhSSSSSSSShO..",
			"..OhhhhhhhhhhO..",
			"..OhhhhhhhhhhO..",
			"..OShhhhhhhhSO..",
			"...OShhhhhhSO...",
			"....OOSSSSOO....",
			"...OYYAYYAWWO...",
			"..OYYOYAAYOWWO..",
			"..OSSOYAAYOSSO..",
			"...OOaaaaaaOO...",
			"...OBBBOOBBBO...",
			"...OOOOOOOOOO...",
		],
		"right": [
			"................",
			"....OOOOOOO.....",
			"...OSSSSSSSO....",
			"..OSSSSSSSSSO...",
			"..OhhSSSSSSSO...",
			"..OhhhSSSSSSO...",
			"..OhhSSSSESSO...",
			"..OShSSSSESSO...",
			"...OSSSSMMMO....",
			"....OOSSMMO.....",
			"....OWWYAAO.....",
			"...OYYYAAAO.....",
			"...OYSSOAAO.....",
			"...OaAAAAAO.....",
			"...OBBBOBBBO....",
			"...OOOOOOOOO....",
		],
	},
	"cleitinho": {
		"down": [
			"................",
			"....OOOOOOOO....",
			"...OHHhHHHHHO...",
			"..OHHHHhHHHHHO..",
			"..OHHHHHSHHHHO..",
			"..OHSSSSSSSSHO..",
			"..OSSESSSSESSO..",
			"..OSSESSSSESSO..",
			"...OSPSSSSPSO...",
			"....OOSSSSOO....",
			"...OWVWRRWVWO...",
			"..OWWOVWWVOWWO..",
			"..OSSOVGVVOSSO..",
			"...OOVVVVVVOO...",
			"...OvvvOOvvvO...",
			"...OOOOOOOOOO...",
		],
		"up": [
			"................",
			"....OOOOOOOO....",
			"...OHHHHHhHHO...",
			"..OHHHHHhHHHHO..",
			"..OHHHHHHHHHHO..",
			"..OHHHHHHHHHHO..",
			"..OHHHHHHHHHHO..",
			"..OSHHHHHHHHSO..",
			"...OSHHHHHHSO...",
			"....OOSSSSOO....",
			"...OWVVVVVVWO...",
			"..OWWOVVVVOWWO..",
			"..OSSOVvvVOSSO..",
			"...OOVVVVVVOO...",
			"...OvvvOOvvvO...",
			"...OOOOOOOOOO...",
		],
		"right": [
			"................",
			"....OOOOOOO.....",
			"...OHHHHhHHO....",
			"..OHHHHHHhHHO...",
			"..OHHHHHHSHHO...",
			"..OHHHSSSSSSO...",
			"..OHHSSSSESSO...",
			"..OHHSSSSESSO...",
			"...OHSSSSPSO....",
			"....OOSSSOO.....",
			"....OWWVRWO.....",
			"...OWWWVVWO.....",
			"...OWSSOVGO.....",
			"...OVVVVVVO.....",
			"...OvvvOvvvO....",
			"...OOOOOOOOO....",
		],
	},
	"silvestre": {
		"down": [
			"....OOOOOOOO....",
			"...OTTTTTTTTO...",
			"..OTTTTGGTTTTO..",
			"..OttttGGttttO..",
			"..OOOOOOOOOOOO..",
			"..OhSSSSSSSShO..",
			"..OSSESSSSESSO..",
			"..OSSESSSSESSO..",
			"...OSSMMMMSSO...",
			"....OOSSSSOO....",
			"...OUUCUUCUUO...",
			"..OUUOUGUUOUUO..",
			"..OSSOUUUUOSSO..",
			"...OOuuuuuuOO...",
			"...OnnnOOnnnO...",
			"...OOOOOOOOOO...",
		],
		"right": [
			"....OOOOOOO.....",
			"...OTTTTTTTO....",
			"..OTTTTTTGTTO...",
			"..OttttttGttO...",
			"..OOOOOOOOOOOO..",
			"..OhhSSSSSSSO...",
			"..OhSSSSSESSO...",
			"..OSSSSSSESSO...",
			"...OSSSSMMMO....",
			"....OOSSMMO.....",
			"....OUUUUCO.....",
			"...OUUUUUGO.....",
			"...OUUSSOUO.....",
			"...OuuuuuuO.....",
			"...OnnnOnnnO....",
			"...OOOOOOOOO....",
		],
	},
}
## Quadros da folha comum: [balanço da cabeça e do tronco, pé que sai do chão].
const STEPS := [[0, 0], [1, 0], [0, 0], [-1, -1], [0, 0], [-1, 1]]


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(NPCS))
	for id: String in ["ronaldo", "cleitinho"]:
		_villager(id).save_png(NPCS + id + ".png")
	_driver().save_png("res://assets/viagem/silvestre.png")
	_rider().save_png("res://assets/bora_bora/npcs/moto.png")
	quit()


func _villager(id: String) -> Image:
	var sheet := _blank(96, 64)
	for row in 4:
		var way: String = ["down", "up", "right", "right"][row]
		for i in STEPS.size():
			var cell := _paint(id, _pose(ART[id][way], STEPS[i][0], STEPS[i][1]))
			if row == 3:
				cell.flip_x()
			sheet.blit_rect(cell, Rect2i(0, 0, 16, 16), Vector2i(i, row) * 16)
	return sheet


## A cabeça e o tronco balançam; a barra da roupa e os pés ficam no chão.
func _pose(rows: Array, bob: int, step: int) -> Array:
	var out := rows.duplicate()
	if bob > 0:
		for y in range(12, 0, -1):
			out[y] = rows[y - 1]
		out[0] = "................"
	elif bob < 0 and rows[0] == "................":
		for y in 12:
			out[y] = rows[y + 1]
	if step != 0:
		var low: String = out[15]
		var first := low.find("O")
		var middle := (first + low.rfind("O")) / 2
		for x in range(first, low.rfind("O") + 1):
			if (x <= middle) == (step < 0):
				out[15][x] = "."
				out[14][x] = "O"
	return out


func _paint(id: String, rows: Array) -> Image:
	var colors: Dictionary = INK.merged(WHO[id], true)
	var cell := _blank(16, 16)
	for y in 16:
		assert(str(rows[y]).length() == 16, "%s, linha %d" % [id, y])
		for x in 16:
			if rows[y][x] != ".":
				cell.set_pixel(x, y, Color(str(colors[rows[y][x]])))
	return cell


func _blank(w: int, h: int) -> Image:
	return Image.create_empty(w, h, false, Image.FORMAT_RGBA8)


# --- Seu Silvestre


func _driver() -> Image:
	var sheet := _blank(DriverArt.CELL * DriverArt.COLUMNS, DriverArt.CELL * DriverArt.ROWS.size())
	for anim: String in DriverArt.ROWS:
		for f in DriverArt.COLUMNS:
			var cell := _blank(32, 32)
			var shift := Vector2i(8, 13)
			var rows: Array = ART.silvestre.right if anim == "walk_right" else ART.silvestre.down
			match anim:
				"idle_down":
					rows = _pose(rows, 1 if f >= 4 else 0, 0)
					if f == 7:
						rows = _eyes_shut(rows)
				"walk_right":
					rows = _pose(rows, 1 if f % 4 >= 2 else 0, [0, -1, -1, 0, 0, 1, 1, 0][f])
				"chamar":
					rows = _raise_arm(_pose(rows, 0, 0))
				"susto":
					shift.y -= [0, 1, 3, 4, 3, 1, 0, 0][f]
				"cochilo":
					rows = _eyes_shut(_pose(rows, 1 if f in [2, 3, 4, 5] else 0, 0))
			cell.blend_rect(_paint("silvestre", rows), Rect2i(0, 0, 16, 16), shift)
			if anim == "chamar":
				_wave(cell, shift, [0, 1, 1, 0, -1, -1, 0, 0][f])
			elif anim == "susto" and f in [1, 2, 3, 4, 5]:  # o pingo do susto
				cell.fill_rect(Rect2i(25, 9, 1, 3), Color("ffcb54"))
				cell.set_pixel(25, 13, Color("ffcb54"))
			elif anim == "cochilo" and f >= 3:
				_snore(cell, Vector2i(22 + (f - 3) / 2, 13 - (f - 3)))
			sheet.blit_rect(cell, Rect2i(0, 0, 32, 32), Vector2i(f, DriverArt.ROWS[anim][0]) * 32)
	return sheet


func _eyes_shut(rows: Array) -> Array:
	var out := rows.duplicate()
	for y in range(1, 13):
		if str(rows[y]).contains("E") and str(rows[y - 1]).contains("E"):
			out[y - 1] = str(rows[y - 1]).replace("E", "S")
			out[y] = str(rows[y]).replace("SE", "EE")
	return out


## Tira o braço da direita, que passa a acenar.
func _raise_arm(rows: Array) -> Array:
	var out := rows.duplicate()
	out[10] = "...OUUCUUCUOO..."
	out[11] = "..OUUOUGUUO....."
	out[12] = "..OSSOUUUUO....."
	return out


func _wave(cell: Image, at: Vector2i, swing: int) -> void:
	var ink := Color("1b1424")
	cell.fill_rect(Rect2i(at.x + 12, at.y + 7, 4, 5), ink)
	cell.fill_rect(Rect2i(at.x + 12 + swing, at.y + 4, 4, 4), ink)
	cell.fill_rect(Rect2i(at.x + 12, at.y + 8, 2, 3), Color(WHO.silvestre.U))
	cell.fill_rect(Rect2i(at.x + 13, at.y + 7, 2, 2), Color(WHO.silvestre.U))
	cell.fill_rect(Rect2i(at.x + 13 + swing, at.y + 5, 2, 2), Color(WHO.silvestre.S))


func _snore(cell: Image, at: Vector2i) -> void:
	for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]:
		cell.set_pixelv(at + d, Color("f6f1e4"))


# --- José Delivery


const RIDER := [
	"................................",
	"...........OOOOOOO..............",
	"..........OKKKKkKKO.............",
	".........OKKKKKKkKKO............",
	".........OKKKWWWWWWO............",
	".........OKKKSSSSSSO............",
	".........OKKSSSSESSO............",
	"...OOOOOOOKKSSSSESSO............",
	"..ObbbbbbbOKKSSSPSO.............",
	"..ObBBBBBBOOOSSSOO.....OO.......",
	"..ObBBWWBBOTTWTTO.....OmmO......",
	"..ObBBWWBBOTTTTTOO...OmOO.......",
	"..ObBBBBBBOTTTTTTTOOOSSO........",
	"..ObBBBBBBOtTTOTTTTTTSSO........",
	"..OOOOOOOOOttTTOOOOOOOmOOO......",
	"...OvvvvvvOnnnnnOvvvvvvvOGGO....",
	"..OVVVVVVVOnnnnnnOVVVVVVOGGO....",
	"...OOOOVVVVOOnnnnOVVVVVVVOO.....",
	"....OOOOOVVmmOnnOmmVVOOOOO......",
	"...OddddOOmmmOnnOmmmOOddddO.....",
	"..OddOOddOmmmBBBOmmOOddOOddO....",
	"..OdOwwOdOOOOOOOOOOOOdOwwOdO....",
	"..OddOOddO..........OddOOddO....",
	"...OddddO............OddddO.....",
	"....OOOO..............OOOO......",
]


func _rider() -> Image:
	var colors := {"O": "1b1424", "E": "1b1424", "K": "f07a24", "k": "ffb46a", "W": "f6f1e4", "S": "a8683c", "P": "d9808a",
		"b": "ffa04a", "B": "e2641c", "T": "2aa8a8", "t": "1c7a80", "n": "3a3148", "V": "18a0b0", "v": "4fd0d8",
		"m": "8a8494", "G": "fff3b0", "d": "5a5266", "w": "cfc6c4"}
	var out := _blank(32, 32)
	for y in RIDER.size():
		assert(RIDER[y].length() == 32, "moto, linha %d: %d" % [y, RIDER[y].length()])
		for x in 32:
			if RIDER[y][x] != ".":
				out.set_pixel(x, y + 6, Color(str(colors[RIDER[y][x]])))
	return out
