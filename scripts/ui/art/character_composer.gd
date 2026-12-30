class_name CharacterComposer
extends RefCounted
## Módulo 09 — monta as folhas do personagem a partir das camadas modulares e
## da aparência sorteada no ritual. As camadas usam as cores de BASE_HAIR e
## BASE_CLOTH; as outras cores saem trocando a paleta do manifesto.

const MANIFEST_PATH := "res://assets/characters/modular/manifest.json"
const BASE_HAIR := "castanho"
const BASE_CLOTH := "vermelho"
const BASE_GEAR := "ferro"
const EYES := {"preto": "#1b1424", "brilho": "#f2e24a", "azul": "#2a6ad0"}

const STOLE: Array[Color] = [Color("f6f1e4"), Color("4f86f2"), Color("4f86f2"), Color("ffcb54")]

static var _manifest: Dictionary = {}


## Folha própria de um personagem fixo: 13 colunas x 4 linhas, em
## assets/characters/<linhagem>.png. Enquanto ela não existe, valem as camadas.
const OWN_DIR := "res://assets/characters/"
const OWN_SIZE := Vector2i(208, 64)  # no mundo; os pixels são o dobro (ver Hd)
const PX := 32  # lado do quadro em pixels
const OWN_DODGE := [9, 10]
## Guardado para a próxima revisão dos sprites dos moradores. Os desenhos
## atuais usam a orientação e o ritmo originais nas quatro direções.
const NPC_FRONTAL := false
const NPC_WALK_FPS := 9.0
## Coluna da folha própria usada em cada coluna das folhas do jogo.
const OWN_COLUMNS := {
	"base": [0, 1, 2, 3, 4, 5],
	"actions": [6, 7, 8, 11, 12, 12, 0, 1, 0, 1],
}


## Folha de um morador: a pronta, em assets/characters/npcs/<id>.png, ou a
## montada pelas camadas enquanto ela não existe.
static func npc_sheet(npc_id: String) -> Texture2D:
	var path := OWN_DIR + "npcs/%s.png" % npc_id
	return Hd.sheet(path) if ResourceLoader.exists(path) else base_sheet(DataRegistry.get_def("npcs", npc_id), {}, false)


## Retrato próprio de um morador, ou null.
static func npc_portrait(npc_id: String) -> Texture2D:
	var path := OWN_DIR + "npcs/%s_retrato.png" % npc_id
	return load(path) if ResourceLoader.exists(path) else null


## Quadros de um morador. Quem tem folha de gesto ganha gesto_down, gesto_up...
static func npc_frames(npc_id: String) -> SpriteFrames:
	var frames := CharacterSpriteBuilder.build(npc_sheet(npc_id), NPC_FRONTAL)
	if not NPC_FRONTAL:
		for direction: String in CharacterSpriteBuilder.DIRECTIONS:
			frames.set_animation_speed("walk_" + direction, NPC_WALK_FPS)
	var path := OWN_DIR + "npcs/%s_gesto.png" % npc_id
	if ResourceLoader.exists(path):
		var sheet := Hd.sheet(path)
		for row in CharacterSpriteBuilder.DIRECTIONS.size():
			var name := "gesto_" + CharacterSpriteBuilder.DIRECTIONS[row]
			frames.add_animation(name)
			frames.set_animation_speed(name, 3.0)
			for col in 2:
				var cell := AtlasTexture.new()
				cell.atlas = sheet
				cell.region = Rect2(col * 16, row * 16, 16, 16)
				frames.add_frame(name, cell)
	return frames


static func npc_facing(motion: Vector2, previous: String) -> String:
	if NPC_FRONTAL:
		return CharacterSpriteBuilder.walk_direction(motion, previous)
	return CharacterSpriteBuilder.direction_from_vector(motion, previous)


## Folha própria do personagem, ou null. Personagens de antes da v0.7 guardam a
## aparência sorteada e continuam com ela. De roupa casual, ninguém usa a folha.
static func own_sheet(identity: Dictionary) -> Texture2D:
	var id := str(identity.get("lineage", ""))
	var path := OWN_DIR + id + ".png"
	if not ResourceLoader.exists(path) or not _uses_stock_look(identity):
		return null
	var sheet := Hd.sheet(path)
	if Vector2i(sheet.get_size()) != OWN_SIZE:
		push_error("%s: tamanho %s, esperado %s" % [path, sheet.get_size(), OWN_SIZE])
		return null
	return _dyed(sheet, id, identity.appearance.cloth)


static func _uses_stock_look(identity: Dictionary) -> bool:
	var original: Dictionary = DataRegistry.get_def("lineages", str(identity.get("lineage", ""))).get("appearance", {})
	if original.is_empty() or not Casual.worn(identity).is_empty():
		return false
	return (identity.appearance as Dictionary).merged({"cloth": original.cloth}, true) == original


## Folha própria de um poder ("clt_hora_extra") ou do que vem depois dele
## ("clt_hora_extra_depois"), com a cor da roupa, ou null.
static func power_sheet(identity: Dictionary, power: String, after := false) -> Texture2D:
	var path := OWN_DIR + "formas/%s_%s%s.png" % [identity.get("lineage", ""), power, "_depois" if after else ""]
	if own_sheet(identity) == null or not ResourceLoader.exists(path):
		return null
	return _dyed(Hd.sheet(path), identity.lineage, identity.appearance.cloth)


## Quadros da ligação e da invocação, com a cor da roupa.
static func call_sheet(identity: Dictionary, path: String) -> Texture2D:
	return _dyed(Hd.sheet(path), identity.lineage, identity.appearance.cloth)


## Troca a cor da roupa numa arte própria. As cores de roupa da folha, da base
## para a sombra, ficam em own_cloth na linhagem; sem isso, valem as do manifesto.
static func _dyed(art: Texture2D, id: String, to: String) -> Texture2D:
	var lineage := DataRegistry.get_def("lineages", id)
	var from: String = lineage.appearance.cloth
	if from == to:
		return art
	var img := Hd.image(art)
	var swap := _swap("cloth", from, to)
	if lineage.has("own_cloth"):
		swap = {}
		for i in lineage.own_cloth.size():
			swap[Color(str(lineage.own_cloth[i])).to_rgba32()] = Color(str(_manifest.palettes.cloth[to][i]))
	_recolor(img, swap)
	var out := ImageTexture.create_from_image(img)
	out.set_size_override(Vector2i(art.get_size()))
	return out


## Rosto para telas e cartões: o retrato próprio ou o primeiro quadro da folha.
static func portrait(identity: Dictionary) -> Texture2D:
	var path := OWN_DIR + str(identity.get("lineage", "")) + "_retrato.png"
	if own_sheet(identity) != null and ResourceLoader.exists(path):
		return _dyed_portrait(load(path), identity)
	return sprite_portrait(identity)


## Quadro no tamanho de jogo, usado quando a tela precisa mostrar o sprite.
static func sprite_portrait(identity: Dictionary) -> Texture2D:
	var frame := AtlasTexture.new()
	frame.atlas = base_sheet(identity)
	frame.region = Rect2(0, 0, 16, 16)
	return frame


## Desenho grande para a ficha, quando o personagem tem um; senão, o retrato.
static func detail(identity: Dictionary) -> Texture2D:
	var path := "res://assets/ui/%s_detalhe.png" % identity.get("lineage", "")
	if own_sheet(identity) != null and ResourceLoader.exists(path):
		return _dyed(load(path), identity.lineage, identity.appearance.cloth)
	return portrait(identity)


## A boca do Cachorro Ouvido tem a cor do colete: portrait_keep guarda essa parte.
static func _dyed_portrait(art: Texture2D, identity: Dictionary) -> Texture2D:
	var keep: Array = DataRegistry.get_def("lineages", identity.lineage).get("portrait_keep", [])
	var dyed := _dyed(art, identity.lineage, identity.appearance.cloth)
	if keep.is_empty() or dyed == art:
		return dyed
	var img := Hd.image(dyed)
	img.blit_rect(Hd.image(art), Rect2i(keep[0], keep[1], keep[2], keep[3]), Vector2i(keep[0], keep[1]))
	return ImageTexture.create_from_image(img)


## Recorta da folha própria as colunas pedidas, na ordem.
static func pick_columns(sheet: Texture2D, columns: Array) -> ImageTexture:
	return Hd.half(_picked(sheet, columns))


static func _picked(sheet: Texture2D, columns: Array) -> Image:
	var source := Hd.image(sheet)
	var out := Image.create(columns.size() * PX, PX * 4, false, Image.FORMAT_RGBA8)
	for i in columns.size():
		out.blit_rect(source, Rect2i(int(columns[i]) * PX, 0, PX, PX * 4), Vector2i(i * PX, 0))
	return out


## Folha de 96x64 no mundo (parado e andar), para CharacterSpriteBuilder.build().
static func base_sheet(identity: Dictionary, armor := {}, compact := true) -> ImageTexture:
	if compact and not identity.get("custom", false) and _uses_stock_look(identity):
		var drawn := PlayerProportions.drawn_base(identity.lineage)
		if drawn != null:
			var art := _dyed(drawn, identity.lineage, identity.appearance.cloth) as ImageTexture
			if armor.is_empty() and not identity.get("stole", false):
				return art
			var dressed := Hd.image(art)
			ArmorArt.dress(dressed, OWN_COLUMNS.base, armor)
			return _with_stole(dressed) if identity.get("stole", false) else Hd.half(dressed)
	var sheet := _compose(identity, "base", Vector2i(6, 4) * PX, armor)
	return PlayerProportions.apply(sheet, _body_style(identity)) if compact else sheet


## Folha de 160x64 no mundo (ações), para CharacterSpriteBuilder.build_actions().
static func action_sheet(identity: Dictionary, armor := {}, compact := true) -> ImageTexture:
	var sheet := _compose(identity, "actions", Vector2i(10, 4) * PX, armor)
	return PlayerProportions.apply(sheet, _body_style(identity), [4, 5]) if compact else sheet


## Esquiva da folha própria, com a armadura.
static func dodge_sheet(identity: Dictionary, armor := {}) -> ImageTexture:
	var img := _picked(own_sheet(identity), OWN_DODGE)
	ArmorArt.dress(img, OWN_DODGE, armor)
	return PlayerProportions.apply(Hd.half(img), _body_style(identity))


static func _body_style(identity: Dictionary) -> String:
	return str(identity.get("lineage", "")) if not identity.get("custom", false) and Casual.worn(identity).is_empty() else ""


static func _compose(identity: Dictionary, sheet: String, size: Vector2i, armor := {}) -> ImageTexture:
	var own := own_sheet(identity)
	if own != null:
		var picked := _picked(own, OWN_COLUMNS[sheet])
		ArmorArt.dress(picked, OWN_COLUMNS[sheet], armor)
		return _with_stole(picked) if identity.get("stole", false) else Hd.half(picked)
	var casual := Casual.worn(identity)
	if not casual.is_empty():
		# A roupa casual usa o mesmo corpo das camadas; o capacete cobre cabelo e chapéu.
		var bald: Dictionary = casual.merged(Casual.NO_HAIR, true) if armor.has("capacete") else casual
		var dressed := Casual.sheet(bald, sheet == "actions")
		if armor.is_empty() and not identity.get("stole", false):
			return dressed
		var clad := Hd.image(dressed)
		for slot: String in ArmorArt.ORDER:
			if armor.has(slot):
				clad.blend_rect(ArmorArt.layer(armor[slot], slot, sheet), Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
		return _with_stole(clad) if identity.get("stole", false) else Hd.half(clad)
	_load_manifest()
	var look: Dictionary = identity.appearance
	var options: Dictionary = _manifest.options
	var body: Dictionary = options.pele[look.skin] if identity.race == "humano" else options.corpo[identity.race]
	var hair: Dictionary = options.cabelo[look.hair]
	var outfit: Dictionary = options.roupa[look.outfit]
	var hat: Dictionary = options.chapeu.get(look.get("hat", ""), {})
	var extra: Dictionary = options.acessorio.get(look.get("accessory", ""), {})
	if armor.has("capacete"):
		hat = {}
	var covered: bool = armor.has("capacete") or look.get("hat", "") in ["capuz", "elmo"]  # escondem cabelo e orelhas
	var dye := _swap("cloth", BASE_CLOTH, look.cloth).merged(_swap("gear", BASE_GEAR, look.get("gear", BASE_GEAR)))
	var layers := [
		[extra.get("acessorio_tras", {}), dye],
		[body.corpo, {}],
		[outfit.roupa, dye],
		"sapatos", "calca", "peitoral",
		[body.rosto, _eye_swap(look.get("eye", ""), identity.race)],
		[{} if covered else hair.cabelo, _swap("hair", BASE_HAIR, look.hair_color)],
		[{} if covered else body.raca, {}],
		[hat.get("chapeu", {}), dye],
		"capacete",
		[extra.get("acessorio_frente", {}), dye],
		[body.gesto, {}],
		"luvas",
	]
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for layer: Variant in layers:
		if layer is String:
			if armor.has(layer):
				out.blend_rect(ArmorArt.layer(armor[layer], layer, sheet), Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
			continue
		if not (layer[0] as Dictionary).has(sheet):
			continue
		var img := Hd.image(load("res://" + str(layer[0][sheet])))
		_recolor(img, layer[1])
		out.blend_rect(img, Rect2i(Vector2i.ZERO, size), Vector2i.ZERO)
	return _with_stole(out) if identity.get("stole", false) else Hd.half(out)


## Estola do Guardião do Sino: duas faixas azuis com ponta dourada na frente, uma
## de lado e a gola atrás. Acompanha o corpo em cada quadro e nunca sai dele.
static func _with_stole(img: Image) -> ImageTexture:
	for row in 4:
		for col in img.get_width() / PX:
			var used := img.get_region(Rect2i(col * PX, row * PX, PX, PX)).get_used_rect()
			if used.size.y < 26:  # caído
				continue
			var corner := Vector2i(col, row) * PX
			var middle := PX / 2
			var foot := used.end.y - 1
			var dots: Array = []
			match row:
				0:
					for y in 8:
						for x: int in [middle - 4, middle - 3, middle + 2, middle + 3]:
							dots.append([x, foot - 10 + y, STOLE[y / 2]])
				1:
					for x in range(middle - 4, middle + 4):
						dots.append([x, foot - 10, STOLE[1]])
						dots.append([x, foot - 9, STOLE[1]])
				_:
					for y in 8:
						for x in 2:
							dots.append([middle + x, foot - 10 + y, STOLE[y / 2]])
			for dot: Array in dots:
				var at := corner + Vector2i(dot[0], dot[1])
				if img.get_pixelv(at).a > 0.9:
					img.set_pixelv(at, dot[2])
	return Hd.half(img)


static func _load_manifest() -> void:
	if _manifest.is_empty():
		_manifest = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))


## Sem escolha, cada corpo fica com os olhos dele.
static func _eye_swap(eye: String, race: String) -> Dictionary:
	if not EYES.has(eye):
		return {}
	return {Color(EYES["brilho" if race == "umbrano" else "preto"]).to_rgba32(): Color(EYES[eye])}


static func _swap(group: String, from: String, to: String) -> Dictionary:
	_load_manifest()
	var swap := {}
	if from != to:
		var a: Array = _manifest.palettes[group][from]
		var b: Array = _manifest.palettes[group][to]
		for i in a.size():
			swap[Color(str(a[i])).to_rgba32()] = Color(str(b[i]))
	return swap


static func _recolor(img: Image, swap: Dictionary) -> void:
	if swap.is_empty():
		return
	for y in img.get_height():
		for x in img.get_width():
			var key := img.get_pixel(x, y).to_rgba32()
			if swap.has(key):
				img.set_pixel(x, y, swap[key])
