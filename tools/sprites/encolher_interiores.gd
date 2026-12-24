extends SceneTree
## Diminui os móveis das casas para a medida do personagem, que cabe em 16x16.
## Cada ponto novo é a média da área que ele cobre, na cor mais próxima da paleta
## da própria peça. Peça que já está na largura certa fica como está. Uso:
##   godot --headless --path . --script res://tools/sprites/encolher_interiores.gd

const FOLDER := "res://assets/interiores/"
const WIDTHS := {
	"alambique": 38, "altar_cripta": 42, "altar_igreja": 50, "aquario": 41, "armario_pote": 43, "armas_parede":
	29, "atril": 20, "banca_cristais": 46, "banca_frutas_mata": 36, "bancada_ervas": 28, "bancada_ferro": 31,
	"bancada_livro": 54, "bancada_peixe": 42, "banco_mata": 30, "banco_verde": 34, "barril": 17, "bau_ferro": 22,
	"bau_madeira": 24, "bigorna": 42, "bromelia": 25, "caderno": 16, "caixa_mercado": 66, "caixotes": 29, "cama":
	27, "cama_dossel": 38, "cama_dourada": 31, "cama_gato": 29, "cama_verde": 34, "canteiro_lavanda": 30,
	"canteiro_pimenta": 30, "carvao": 30, "casinha_palha": 34, "cesta_brinquedos": 22, "cesto_bananas": 17,
	"cesto_la": 34, "cestos_cacau": 40, "comoda_barco": 36, "covos": 22, "cristal_verde": 20, "espelho": 19,
	"estante": 30, "estante_arquivo": 21, "estante_vasos": 20, "fogao": 29, "fogao_barro": 37, "fornalha": 31,
	"frutas_dir": 30, "frutas_esq": 32, "globo": 24, "guiche": 29, "guiche_mata": 34, "heliconia": 21,
	"janela_enfermaria": 41, "janela_estufa": 40, "janela_lago": 48, "janela_mata": 47, "janela_oeste": 53,
	"janela_onibus_mata": 41, "lancas": 24, "macaco_01": 52, "malas": 20, "malas_mata": 38, "manequim": 14,
	"maquinas_mata": 28, "mesa_arquivo": 54, "mesa_costura": 36, "mesa_mapa": 46, "mesa_registro": 44,
	"mesa_trilheiro": 46, "mesa_xadrez": 46, "mochila": 20, "monstera": 26, "mosaico_estrela": 42, "mural": 35,
	"mural_arcos": 26, "mural_mata": 46, "painel_arquivo": 34, "peixes_corda": 24, "pergaminho_mata": 24,
	"planta_vaso": 24, "planta_vermelha": 26, "prateleira_barro": 40, "prateleira_livros": 49, "prateleira_racao":
	23, "prateleira_tecidos": 45, "prateleira_trofeus": 18, "sacos": 38, "tanque_sapo": 46, "tear": 27,
	"telescopio": 21, "tina": 26, "torre_macaco": 27, "varas": 13, "vista_onibus": 55,
}


func _init() -> void:
	for piece: String in WIDTHS:
		var file := ProjectSettings.globalize_path(FOLDER + piece + ".png")
		var from := Image.load_from_file(file)
		if from.get_width() <= int(WIDTHS[piece]):
			continue
		from.convert(Image.FORMAT_RGBA8)
		var to := shrink(from, int(WIDTHS[piece]))
		to.save_png(file)
		print("%s: %s -> %s" % [piece, from.get_size(), to.get_size()])
	quit()


static func shrink(from: Image, width: int) -> Image:
	var step := from.get_width() / float(width)
	var to := Image.create(width, maxi(1, roundi(from.get_height() / step)), false, Image.FORMAT_RGBA8)
	var tall := from.get_height() / float(to.get_height())
	var palette := {}
	for y in from.get_height():
		for x in from.get_width():
			var c := from.get_pixel(x, y)
			if c.a > 0.5:
				palette[c] = true
	for y in to.get_height():
		for x in width:
			to.set_pixel(x, y, _blend(from, Rect2(x * step, y * tall, step, tall), palette.keys()))
	return to


## Cor de um ponto novo: a média do que ele cobre puxada para a cor que mais
## aparece ali, para o contorno e os detalhes não virarem borrão.
static func _blend(from: Image, area: Rect2, palette: Array) -> Color:
	var sum := Vector3.ZERO
	var solid := 0.0
	var weights := {}
	for y in range(int(area.position.y), mini(ceili(area.end.y), from.get_height())):
		for x in range(int(area.position.x), mini(ceili(area.end.x), from.get_width())):
			var part := area.intersection(Rect2(x, y, 1, 1)).get_area()
			var c := from.get_pixel(x, y)
			if c.a <= 0.5 or part <= 0.0:
				continue
			solid += part
			sum += Vector3(c.r, c.g, c.b) * part
			weights[c] = weights.get(c, 0.0) + part
	if solid < area.get_area() * 0.5:
		return Color(0, 0, 0, 0)
	var top: Color = weights.keys()[0]
	for c: Color in weights:
		if weights[c] > weights[top]:
			top = c
	var want := (sum / solid).lerp(Vector3(top.r, top.g, top.b), 0.5)
	var best := top
	for c: Color in palette:
		if want.distance_squared_to(Vector3(c.r, c.g, c.b)) < want.distance_squared_to(Vector3(best.r, best.g, best.b)):
			best = c
	return best
