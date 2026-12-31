class_name EnemyShots
extends RefCounted
## Módulo 09 — o que cada criatura atira, como objeto que dá para reconhecer: bituca,
## banana, pente, zero ou um. A mesma figura aparece na mão antes do tiro e voa depois.
## O tiro leva o tipo de quem atirou em `weapon.id`; aqui nada decide acerto.

const SHEET := preload("res://assets/effects/tiros.png")
## Na ordem das colunas de tools/sprites/gen_tiros.py.
const ART := ["bituca", "fumaca", "fofoca", "brasa", "chama", "banana", "coco", "casca", "zero", "um", "pente", "grampo", "bobe",
	"gelo", "espuma", "pedra", "tijolo", "dobradura", "martelo"]
const BY_ENEMY := {"renato": "bituca", "cigarrito": "bituca", "beque_lerdo": "bituca", "morcego": "fofoca", "isqueirinho": "chama",
	"gorilson": "coco", "seu_bugio": "coco", "mucacao": "coco", "casca_grossa": "casca", "vigia_um": "um", "um": "um", "zerildo": "zero",
	"zero": "zero", "discipulo_zero": "zero", "mago": "bits", "zero_um": "bits", "pente_fino": "pente", "rita": "grampo", "dona_trancuda": "grampo",
	"chapinha_quente": "grampo", "secadorzinho": "bobe", "paredaozinho": "tijolo", "dobradinha": "dobradura", "papelao": "dobradura", "juizinho": "martelo"}
const BY_ELEMENT := {"vento": "fumaca", "sombra": "fumaca", "fogo": "brasa", "natureza": "banana", "eletricidade": "bits", "luz": "um",
	"terra": "pedra", "gelo": "gelo", "agua": "espuma", "metal": "pedra"}
const FLIES := ["bituca", "chama", "pente", "grampo"]  # apontam para onde vão; os números e a fofoca ficam em pé
const STANDS := ["zero", "um", "fofoca", "fumaca"]
const TRAIL := {"bituca": Color("b9b3c7"), "fumaca": Color("8a8399"), "fofoca": Color("fff0c5"), "brasa": Color("ff8a3a"), "chama": Color("ff8a3a"),
	"zero": Color("2fae8c"), "um": Color("2fae8c"), "gelo": Color("8fd8ff"), "espuma": Color("fff0c5"), "dobradura": Color("ccd3e4"),
	"banana": Color("ffcb54"), "casca": Color("ffcb54"), "pente": Color("f6809a"), "grampo": Color("ccd3e4"), "bobe": Color("f6809a")}


## "" quando o tiro tem desenho próprio em outro lugar (avião do Rei, bolha do SYN, choro do Entrosa).
static func kind(shot: Dictionary) -> String:
	var id: String = shot.weapon.get("id", "")
	if shot.owner != "" or shot.has("syn_owner") or not DataRegistry.has_def("enemies", id):
		return ""
	return of(id, DataRegistry.get_def("enemies", id).element, roundi(shot.vel.angle() * 10.0))


## `turn` separa os tiros de um leque: quem mistura números alterna zero e um.
static func of(type: String, element: String, turn := 0) -> String:
	var look: String = BY_ENEMY.get(type, BY_ELEMENT.get(element, "pedra"))
	return look if look != "bits" else ("zero" if posmod(turn, 2) == 0 else "um")


static func region(look: String) -> Rect2:
	return Rect2(ART.find(look) * 16, 0, 16, 16)


## Giro em quartos de volta, para o pixel não entortar.
static func turn_of(look: String, way: Vector2, time: float) -> float:
	if look in STANDS:
		return 0.0
	return way.angle() if look in FLIES else floorf(time * 12.0) * PI / 2.0


static func trail(on: CanvasItem, at: Vector2, way: Vector2, length: float, look: String) -> void:
	on.draw_rect(Rect2((at + Vector2(-5, 9)).round(), Vector2(10, 2)), Color(AttackInk.INK, 0.6))  # sombra no chão
	var tone: Color = TRAIL.get(look, Color("b07a44"))
	for i in range(1, 4):
		var far := 6.0 + i * 5.0
		if far > length:
			return
		var wide := 5.0 - i
		var p := at - way * far + way.orthogonal() * (1.0 if i % 2 == 0 else -1.0)
		on.draw_rect(Rect2((p - Vector2.ONE * (wide / 2.0 + 1.0)).round(), Vector2.ONE * (wide + 2.0)), Color(AttackInk.INK, 0.7))
		on.draw_rect(Rect2((p - Vector2.ONE * wide / 2.0).round(), Vector2.ONE * wide), tone)


## O objeto na mão de quem vai atirar, um por mira.
static func held(on: CanvasItem, e: Dictionary, list: Array) -> void:
	var part := WarnMarks.part_of(e)
	if part < 0.25:
		return
	for area: Array in list:
		if area[0] != WarnMarks.Shape.SIGHT:
			continue
		var way: Vector2 = area[3]
		var look := of(e.type, e.def.element, roundi(way.angle() * 10.0))
		var at: Vector2 = e.pos + Vector2(0, -6) + way * (float(e.def.get("radius", 7)) + 6.0 + 3.0 * part)
		on.draw_set_transform(at.round(), way.angle() if look in FLIES else 0.0, Vector2(1, -1 if look in FLIES and way.x < 0.0 else 1))
		on.draw_texture_rect_region(SHEET, Rect2(-8, -8, 16, 16), region(look))
	on.draw_set_transform(Vector2.ZERO)
