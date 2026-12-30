class_name JoArt
extends RefCounted
## Módulo 09 — corpo e efeitos do jokenpô do Jô (scripts/combat/jokenpo.gd). As
## folhas das formas e das posturas têm uma coluna para cada momento de cada golpe,
## e aqui se escolhe qual aparece. Só lê estado.

const SHEETS := "res://assets/characters/formas/jo_%s.png"
const EFFECTS := "res://assets/effects/jo/%s.png"
const DIRS := ["right", "down", "left", "up"]
const POSE_S := 0.34     # quanto tempo o golpe fica no corpo
const SHUFFLE_S := 0.09  # troca de mão enquanto o jokenpô é tirado
## Colunas de cada golpe: [a do acerto, a da volta]. `hold` é a da carga.
const POSES := {
	"pedra": {"steps": [[7, 6], [9, 8], [11, 12]], "charged": [15, 15], "hold": [13, 14]},
	"tesoura": {"steps": [[7, 8], [7, 7]], "charged": [7, 8], "hold": [6, 6], "spin": 2},
	"papel": {"steps": [[7, 6], [9, 8], [10, 11]], "charged": [14, 14], "hold": [12, 13], "spin": 3},
	"postura_pedra": {"steps": [[7, 6], [9, 8], [11, 10]], "charged": [11, 10], "hold": [10, 10]},
	"postura_tesoura": {"steps": [[7, 8], [7, 8], [7, 8]], "charged": [7, 8], "hold": [6, 6]},
	"postura_papel": {"steps": [[7, 6], [9, 8], [11, 10]], "charged": [11, 10], "hold": [10, 10]},
}
## Quadros de cada efeito. Os que não estão em BIG ocupam metade dos pixels.
const FRAMES := {"rocha": 6, "impacto": 4, "mordida": 4, "giro": 6, "risco": 5, "cortep": 6, "ciclone": 10, "folhas": 9, "brilho": 5}
const BIG := ["impacto"]


## As animações das formas e das posturas: parado, andando e cada coluna sozinha.
static func add(frames: SpriteFrames) -> void:
	for name: String in POSES:
		var sheet := Hd.sheet(SHEETS % name) if name != "pedra" else load(SHEETS % name) as Texture2D
		var side := int(sheet.get_height() / 4.0)
		for row in 4:
			var facing: String = CharacterSpriteBuilder.DIRECTIONS[row]
			_clip(frames, "jo_%s_idle_%s" % [name, facing], sheet, [0, 1], row, side, 2.0)
			_clip(frames, "jo_%s_walk_%s" % [name, facing], sheet, [2, 3, 4, 5], row, side, 8.0)
			for column in range(6, int(sheet.get_width() / float(side))):
				_clip(frames, "jo_%s_%d_%s" % [name, column, facing], sheet, [column], row, side, 1.0)


static func _clip(frames: SpriteFrames, name: String, sheet: Texture2D, columns: Array, row: int, side: int, fps: float) -> void:
	frames.add_animation(name)
	frames.set_animation_speed(name, fps)
	for column: int in columns:
		frames.add_frame(name, CharacterSpriteBuilder._cell(sheet, column, row, side))


## A folha que o corpo usa agora, ou "" para a de sempre.
static func sheet_of(p: Dictionary) -> String:
	var form := Jokenpo.form(p)
	if form != "":
		return form
	return "postura_" + str(p.stance) if p.get("stance_on", false) else ""


## O jokenpô ainda está sendo tirado?
static func drawing(p: Dictionary) -> bool:
	return p.get("power", "") == Jokenpo.POWER and RacePowers.form(p).is_empty()


## Animação deste instante.
static func clip(name: String, p: Dictionary, facing: String, moving: bool) -> String:
	var pose: Dictionary = POSES[name]
	var since: float = p.get("since_attack", 10.0)
	var step := int(p.get("step", 0))
	var charge: float = p.get("charge", -1.0)
	if charge >= 0.0 and WeaponMoves.charge_level(charge) > 0:
		return "jo_%s_%d_%s" % [name, pose.hold[int(charge * 8.0) % 2], facing]
	if since < POSE_S:
		var columns: Array = pose.charged if step == 0 else pose.steps[mini(step, pose.steps.size()) - 1]
		if step > 0 and step == int(pose.get("spin", 0)):
			facing = DIRS[(int(since * 24.0) + DIRS.find(facing)) % 4]
		return "jo_%s_%d_%s" % [name, columns[0 if since < POSE_S * 0.65 else 1], facing]
	return "jo_%s_%s_%s" % [name, "walk" if moving else "idle", facing]


## Pés no mesmo ponto em folhas de qualquer tamanho.
static func offset(frames: SpriteFrames, name: String) -> Vector2:
	return Vector2(0, 2.0 - frames.get_frame_texture("jo_%s_idle_down" % name, 0).get_height() / 2.0)


## Ícone da mão no botão do poder.
static func hand_icon(hand: String) -> Texture2D:
	return load("res://assets/ui/mao_%s.png" % hand) if hand != "" else null


## As mãos passando em cima da cabeça; a que vale aparece por último.
static func draw_hand(on: CanvasItem, p: Dictionary, pos: Vector2, time: float) -> void:
	var total: float = RacePowers.shape(p).assembly_s
	var passed := clampf((RacePowers.time_of(p) - float(p.power_left)) / total, 0.0, 1.0)
	var hand: String = p.shape if passed > 0.72 else Jokenpo.HANDS[int(time / SHUFFLE_S) % 3]
	var art := Hd.sheet(EFFECTS % ("mao_" + hand))
	var size := art.get_size() * (1.4 if passed > 0.72 else 1.0)
	var at := pos + Vector2(0, -30.0 - 3.0 * absf(sin(time * 9.0)))
	on.draw_texture_rect(art, Rect2((at - size / 2.0).round(), size), false)


## A cópia de papel que ficou no lugar da esquiva.
static func draw_decoy(on: CanvasItem, p: Dictionary, time: float) -> void:
	if p.get("decoy", Jokenpo.NEVER) == Jokenpo.NEVER:
		return
	var art := CharacterSpriteBuilder._cell(Hd.sheet(SHEETS % "postura_papel"), int(time * 2.0) % 2, 0, 32)
	var size := art.get_size()
	on.draw_texture_rect(art, Rect2((p.decoy + Vector2(-size.x / 2.0, 2.0 - size.y)).round(), size), false, Color(1, 1, 1, 0.75))


static func texture(name: String) -> Texture2D:
	return load(EFFECTS % name) if name in BIG else Hd.sheet(EFFECTS % name)


## O que sai voando do golpe de segurar: o pedregulho ou uma folha.
static func shot_texture(w: Dictionary) -> Texture2D:
	if w.id == Jokenpo.BOMB:
		return Hd.sheet(EFFECTS % "folha_bomba")
	return load(EFFECTS % "pedregulho") if w.id == "jo_forma_pedra" else Hd.sheet(EFFECTS % "folha")


## A forma de Papel flutua no meio da tempestade dela.
static func lift(name: String, time: float) -> Vector2:
	return Vector2(0, roundf(-4.0 + 1.5 * sin(time * 4.0))) if name == "papel" else Vector2.ZERO


## Folhas girando em volta da forma de Papel, em duas rodas, e a borda de até onde
## elas cortam. As últimas aceleram: é o aviso do estouro.
static func draw_storm(on: CanvasItem, p: Dictionary, pos: Vector2, time: float) -> void:
	if Jokenpo.form(p) != "papel" or p.get("down", false):
		return
	var reach := float(Jokenpo.rules().storm.px)
	var hurry := 1.0 + 1.5 * clampf(1.0 - float(p.power_left), 0.0, 1.0)
	var art := Hd.sheet(EFFECTS % "folha")
	var size := art.get_size()
	on.draw_arc(pos, reach, 0.0, TAU, 40, Color(0.93, 0.95, 1.0, 0.22), 1.0)
	for i in 14:
		var outer := i < 9
		var count := 9.0 if outer else 5.0
		var turn := time * (4.2 if outer else -5.6) * hurry + TAU * i / count
		var far := reach - 3.0 if outer else reach * 0.58
		var at := pos + Vector2(cos(turn) * far, sin(turn) * far * 0.78 - 5.0 + 3.0 * sin(turn * 2.0 + i))
		var way := turn + (PI / 2.0 if outer else -PI / 2.0)
		for trail in 2:
			var back := turn - (0.16 * (trail + 1)) * (1.0 if outer else -1.0)
			on.draw_circle(pos + Vector2(cos(back) * far, sin(back) * far * 0.78 - 5.0 + 3.0 * sin(turn * 2.0 + i)), 1.0, Color(0.93, 0.95, 1.0, 0.5 - 0.2 * trail))
		on.draw_set_transform(at.round(), way, Vector2(1.0, 0.45 + 0.55 * absf(sin(time * 7.0 + i * 1.7))))
		on.draw_texture_rect(art, Rect2(-size / 2.0, size), false)
	on.draw_set_transform(Vector2.ZERO)


## Efeito solto, que toca uma vez e some.
static func effect(on: Node2D, name: String, at: Vector2, fps := 16.0, angle := 0.0, flip := false, size := 1.0) -> void:
	var s := Sprite2D.new()
	s.texture = texture(name)
	s.hframes = FRAMES[name]
	s.position = at
	s.rotation = angle
	s.flip_v = flip
	s.scale = Vector2(size, size)
	on.add_child(s)
	var t := s.create_tween()
	t.tween_property(s, "frame", s.hframes - 1, (s.hframes - 1) / fps)
	t.tween_interval(1.0 / fps)
	t.tween_callback(s.queue_free)


## Folhas que se juntam: o mesmo efeito, de trás para a frente.
static func gather(on: Node2D, at: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = texture("folhas")
	s.hframes = FRAMES.folhas
	s.position = at
	s.frame = s.hframes - 1
	on.add_child(s)
	var t := s.create_tween()
	t.tween_property(s, "frame", 0, 0.45)
	t.tween_callback(s.queue_free)


## O que cada golpe solta no ar. false se a arma não é daqui.
static func show_move(on: Node2D, weapon: Dictionary, step: int, fact: Dictionary) -> bool:
	if not weapon.get("jo", false):
		return false
	var dir: Vector2 = fact.dir
	var chest: Vector2 = fact.pos + Vector2(0, -9)
	var last: bool = step == WeaponMoves.family(weapon).steps.size()
	match str(weapon.id).trim_prefix(Jokenpo.PREFIX):
		"forma_pedra":
			if step == 0 or last:
				effect(on, "rocha", fact.pos + dir * (26.0 if step == 0 else 34.0), 10.0)
			else:
				effect(on, "impacto", chest + dir * 38.0 + Vector2(0, -6), 14.0, 0.0, false, 0.75)
		"pedra":
			if step == 0 or last:
				effect(on, "rocha", fact.pos + dir * 14.0, 12.0, 0.0, false, 0.7)
			else:
				effect(on, "impacto", chest + dir * 18.0, 16.0, 0.0, false, 0.5)
		"forma_tesoura":
			if step == 1:
				effect(on, "mordida", chest + dir * 24.0, 14.0)
			elif step == 2:
				effect(on, "giro", chest + Vector2(0, 3), 16.0)
		"tesoura":
			effect(on, "mordida", chest + dir * 16.0, 16.0, 0.0, false, 0.75)
		"forma_papel":
			effect(on, "cortep", chest + dir * 10.0, 24.0, dir.angle(), step == 2, 0.8 if last or step == 0 else 0.55)
		"papel_longe":
			effect(on, "cortep", chest + dir * 8.0, 24.0, dir.angle(), step == 2, 0.45)
		"papel":
			effect(on, "cortep", chest + dir * 10.0, 20.0, dir.angle(), step == 2, 0.7)
	return true


## Os fatos "jo" de scripts/combat/jokenpo.gd.
static func show_fact(on: Node2D, fact: Dictionary) -> void:
	match fact.fx:
		"pronto":
			effect(on, "brilho", fact.pos + Vector2(0, -8), 14.0)
		"postura":
			effect(on, "brilho", fact.pos + Vector2(0, -8), 18.0, 0.0, false, 0.7)
		"folhas":
			effect(on, "folhas", fact.pos + Vector2(0, -9), 16.0)
		"estouro":
			var wide: float = float(fact.size) / 24.0
			effect(on, "ciclone", fact.pos + Vector2(0, -8), 22.0, 0.0, false, wide * 0.6)
			effect(on, "folhas", fact.pos + Vector2(0, -8), 18.0, 0.0, false, wide)
			effect(on, "brilho", fact.pos + Vector2(0, -8), 18.0, 0.0, false, wide * 0.7)
		"rasga":
			effect(on, "folhas", fact.pos + Vector2(0, -6), 24.0, 0.0, false, 0.5)
		"refaz":
			gather(on, fact.pos + Vector2(0, -9))
		"rasante":
			effect(on, "risco", (fact.pos + fact.to) / 2.0 + Vector2(0, -8), 12.0, (fact.dir as Vector2).angle())
