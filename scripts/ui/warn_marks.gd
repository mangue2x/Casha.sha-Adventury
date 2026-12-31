class_name WarnMarks
extends Node2D
## Módulo 09 — avisos de ataque com a matéria de cada golpe, em pixel, e o corpo
## que se prepara antes. As medidas são as mesmas da área de dano; aqui nada decide
## acerto. A cada quadro: `begin`, um `ask` por marca e `end`. Quem deixou de ser
## pedida perto da hora do golpe se desfaz no chão; as outras somem.
## O contorno tem a forma da matéria e nunca é menor que a área. Borda laranja: saia daí. Roxa: alguém vai aparecer. Verde: cura.

const SHADER := preload("res://assets/shaders/aviso_pixel.gdshader")
const Fight := preload("res://scripts/combat/syn_ice.gd")
const Guardian := preload("res://scripts/combat/guardian.gd")
enum Shape { FAN, LANE, DISC, SIGHT }
const STUFF := ["gosma", "garras", "rachadura", "fumaca", "fios", "brasa", "bits", "corte", "queda", "raiz", "gelo", "cura", "talho", "papel", "geral"]
## Meio, escuro e brilho de cada matéria.
const TONES := {
	"gosma": [Color("38806b"), Color("1a383d"), Color("9edb8f")], "agua": [Color("3f7fc0"), Color("1b2f52"), Color("b8e6ff")],
	"barro": [Color("8a5a34"), Color("3a2418"), Color("d9a066")], "chiclete": [Color("7fae2a"), Color("2f4218"), Color("d6ff5a")],
	"garras": [Color("b89468"), Color("1b1424"), Color("dbad73")], "metal": [Color("8d97a8"), Color("1b1424"), Color("dfe6f0")],
	"rachadura": [Color("b88f66"), Color("1b1424"), Color("b88f66")], "fumaca": [Color("6d6780"), Color("2a2438"), Color("b9b3c7")],
	"fios": [Color("5a2f3e"), Color("1b1424"), Color("c0566a")], "brasa": [Color("e0562a"), Color("35202a"), Color("ffcb54")],
	"bits": [Color("2fae8c"), Color("10302f"), Color("81f5cf")], "corte": [Color("9fb0c8"), Color("2a2f48"), Color("e4ecf8")],
	"queda": [Color("5a3a2a"), Color("120c1a"), Color("ffcb54")], "raiz": [Color("7a5230"), Color("1b1424"), Color("8fd66a")],
	"gelo": [Color("8fd8ff"), Color("2c5a86"), Color("d6f3ff")], "cura": [Color("3c9a7c"), Color("1a383d"), Color("9ce6d1")],
	"talho": [Color("ff2f45"), Color("2a0c1c"), Color("ffb3a6")], "geral": [Color("ff2f45"), Color("2a0c1c"), Color("ffb3a6")], "papel": [Color("96a2be"), Color("2a2f48"), Color("ccd3e4")]}
## Tom que usa o desenho de outra matéria.
const DRAWN := {"agua": "gosma", "barro": "gosma", "chiclete": "gosma", "metal": "garras"}
## A matéria vem do elemento; aqui, quem tem uma própria.
const BY_ELEMENT := {"agua": "agua", "fogo": "brasa", "terra": "rachadura", "sombra": "fumaca", "vento": "fumaca", "natureza": "raiz",
	"eletricidade": "bits", "luz": "bits", "metal": "metal", "gelo": "gelo"}
const BY_ENEMY := {"slime": "gosma", "gosmona": "gosma", "gosma_giz": "gosma", "seboso": "gosma", "xama_do_sebo": "gosma", "casca_grossa": "gosma",
	"obelisco": "chiclete", "moletom_de_barro": "barro", "ratao_bueiro": "garras", "ratinho_bueiro": "garras", "lobo": "garras",
	"corvo_nebuloso": "garras", "mutucao": "garras", "jacarelho": "agua", "batedor_da_casca": "corte", "lanceira_do_cacho": "corte",
	"cabeludo": "fios", "marionete_rita": "fios", "dona_trancuda": "fios", "rita": "fios", "trancista_rubra": "fios", "bobe_doido": "fios",
	"pente_fino": "fios", "espadachim_da_bruma": "corte", "vigia_da_chamine": "corte", "duelista_de_cetim": "corte",
	"domador_de_ecos": "corte", "sentinela_01": "corte", "umbelino": "bits", "zerildo": "bits", "macaco_binario": "bits",
	"papelao": "papel", "dobradinha": "papel", "jacarelho_papel": "papel", "secadorzinho": "corte"}
const BY_MOVE := {"racha_chao": "rachadura", "tremor": "rachadura", "ressonancia": "rachadura"}
const BY_HAZARD := {"nuvem": "fumaca", "poca": "chiclete", "raiz": "raiz", "fio": "fios", "trancas": "fios", "banana": "queda", "digito": "queda",
	"marca": "queda", "meteoro": "queda", "glitch": "bits", "espinhos": "rachadura", "rocha": "rachadura", "corte": "talho", "lamina": "talho",
	"retalho": "talho", "fila": "papel", "geral": "geral", "cerca": "talho", "vulto": "fumaca", "garra": "brasa", "impacto": ""}
const BY_DUNGEON := {"ruinas_fumaca": "fumaca", "masmorra_fios": "fios", "templo_gosma": "gosma", "masmorra_mago": "bits", "corte_jokenpo": "corte"}
const AFTER := 0.35            # a marca se desfaz depois do golpe
const AFTER_CUT := 0.5         # os talhos se abrem um depois do outro
const SIGHT := 74.0
const SHINE := Color(1.7, 1.6, 1.35)

var _marks: Dictionary = {}    # chave -> marca


class Mark extends Node2D:
	var asked := false
	var phase := 0.0
	var last := AFTER          # quanto ela dura depois do golpe
	var gone := 0.0            # tempo desde o golpe
	var owner_id := ""         # criatura que prepara o golpe, se for uma
	var box := Rect2()
	var paint := ShaderMaterial.new()

	func _init() -> void:
		paint.shader = SHADER
		material = paint

	func _draw() -> void:
		draw_rect(box, Color.WHITE)


# --- Marcas


func begin() -> void:
	for mark: Mark in _marks.values():
		mark.asked = false


## `size`: alcance e meio ângulo, comprimento e largura ou raio, conforme a forma.
func ask(key: String, shape: Shape, look: String, at: Vector2, way: Vector2, size: Vector2, phase: float, rim := AttackInk.THREAD, crest := -1.0) -> void:
	if size.x < 1.0:
		return
	var mark: Mark = _marks.get(key)
	if mark == null:
		mark = Mark.new()
		_marks[key] = mark
		mark.last = AFTER_CUT if look in ["talho", "geral"] else AFTER
		var tones: Array = TONES[look]
		mark.paint.set_shader_parameter("shape", shape)
		mark.paint.set_shader_parameter("stuff", STUFF.find(DRAWN.get(look, look)))
		mark.paint.set_shader_parameter("seed", float(hash(key.get_slice("@", 0)) % 97))
		for i in 3:
			mark.paint.set_shader_parameter(["base", "dark", "glint"][i], _rgb(tones[i]))
		mark.paint.set_shader_parameter("rim", _rgb(Color("ff5c2e") if rim == AttackInk.THREAD else rim))
		add_child(mark)
	way = way.normalized() if not way.is_zero_approx() else Vector2.RIGHT
	mark.asked = true
	mark.gone = 0.0
	mark.phase = phase
	mark.position = at.round()
	var box := Rect2(-size.x, -size.x, size.x * 2.0, size.x * 2.0)
	if shape in [Shape.LANE, Shape.SIGHT]:
		var half := way.orthogonal() * (size.y / 2.0 if shape == Shape.LANE else 6.0)
		box = Rect2(half, Vector2.ZERO).expand(-half).expand(way * size.x + half).expand(way * size.x - half)
	box = box.grow(14.0)
	if box != mark.box:
		mark.box = box
		mark.queue_redraw()
	mark.paint.set_shader_parameter("way", way)
	mark.paint.set_shader_parameter("size", size)
	mark.paint.set_shader_parameter("phase", clampf(phase, 0.0, 1.0))
	mark.paint.set_shader_parameter("fade", 0.0 if crest < 0.0 else 1.0)  # na onda só a crista aparece
	mark.paint.set_shader_parameter("crest", crest)


## `off`: criaturas cujo golpe não saiu (tontas, derrotadas): a marca some na hora.
func end(delta: float, off: Array = []) -> void:
	for key: String in _marks.keys():
		var mark: Mark = _marks[key]
		if mark.asked:
			continue
		mark.gone += delta
		if mark.phase < 0.85 or mark.gone >= mark.last or mark.owner_id in off:
			mark.queue_free()
			_marks.erase(key)
			continue
		mark.paint.set_shader_parameter("phase", 1.0)
		mark.paint.set_shader_parameter("crest", -1.0)
		mark.paint.set_shader_parameter("fade", clampf(mark.gone / mark.last, 0.01, 1.0))


## Há uma marca com centro neste ponto?
func covers(pos: Vector2) -> bool:
	return _marks.values().any(func(mark: Mark) -> bool: return mark.position.distance_to(pos) < 4.0)


static func _rgb(tone: Color) -> Vector3:
	return Vector3(tone.r, tone.g, tone.b)


# --- Combate


static func part_of(e: Dictionary) -> float:
	return clampf(1.0 - e.timer / maxf(0.01, e.span), 0.0, 1.0)


## Chefes com golpes próprios já aprovados em vídeo: o desenho deles fica como está.
static func approved(e: Dictionary) -> bool:
	return Entrosa.is_one(e) or Olorff.is_one(e) or Olorff.is_statue(e)


static func look_of(e: Dictionary) -> String:
	return BY_MOVE.get(e.get("attack", ""), BY_ENEMY.get(e.type, BY_ELEMENT.get(e.def.get("element", ""), "rachadura")))


static func look_of_hazard(h: Dictionary, dungeon: String) -> String:
	var look: String = BY_HAZARD.get(h.kind, "")
	if h.kind == "impacto" and dungeon == "masmorra_fios" and h.element == "sombra":
		return "fios"
	return look if look != "" else BY_ELEMENT.get(h.element, "rachadura")


func refresh(combat: GameModule, map: VillageMap, time: float, delta: float) -> void:
	var dungeon: String = (map as DungeonMap).expedition if map is DungeonMap else ""
	var off: Array = []
	if get_index() < get_parent().get_child_count() - 1:
		get_parent().move_child(self, -1)  # o piso dos domínios entra depois e não pode tampar o aviso
	begin()
	for e: Dictionary in combat.enemies.values():
		if e.state not in [combat.State.PREPARE, combat.State.ATTACK]:
			off.append(e.id)
		if e.get("mood", "") == "laco":  # a linha por onde o fio vai puxar
			ask("l:" + e.id, Shape.LANE, "fios", e.pos + Vector2(0, -4), e.dir, Vector2(104, DungeonQuirks.ROPE * 2.0), fposmod(time * 1.2, 0.75))
		if e.has("syn"):
			_ask_syn(e)
		elif e.def.get("guardian", false) and e.attack == "chifrada" and e.state in [combat.State.PREPARE, combat.State.ATTACK]:
			var to: Vector2 = combat.guardian.lane_end(e)
			ask("e:" + e.id, Shape.LANE, "brasa", e.pos, e.pos.direction_to(to), Vector2(e.pos.distance_to(to), combat._radius(e) * 2.0),
				part_of(e) if e.state == combat.State.PREPARE else 1.0)
		elif e.state == combat.State.PREPARE and e.hen <= 0.0 and e.get("mood", "") not in ["caixa", "some", "cena"] and not approved(e):
			ask_all(e, areas(e, combat))
	for h: Dictionary in combat.brain.combat.hazards:
		_ask_hazard(h, dungeon)
	for crack: Dictionary in combat.guardian.cracks:
		if crack.left > 0.0:
			ask("g:%s" % crack.pos, Shape.DISC, "brasa", crack.pos, Vector2.RIGHT, Vector2(Guardian.CRACK_REACH, 0), 1.0 - crack.left / Guardian.CRACK_WARNING)
	var wave: Dictionary = combat.waves.view
	for i in wave.get("spots", []).size():
		ask("s:%s" % wave.spots[i], Shape.DISC, BY_DUNGEON.get(dungeon, "rachadura"), wave.spots[i], Vector2.RIGHT, Vector2(SPAWN, 0), wave.warns[i], EnemyArt.GHOST)
	end(delta, off)


const SPAWN := 14.0            # onde uma criatura da onda vai surgir


func ask_all(e: Dictionary, list: Array) -> void:
	for i in list.size():
		var key := "e:%s:%d" % [e.id, i]
		callv("ask", [key] + list[i])
		if _marks.has(key):
			_marks[key].owner_id = e.id


## Tudo o que o golpe em preparo vai atingir: [forma, matéria, lugar, rumo,
## medidas, parte do aviso e, se não for perigo, a cor da borda].
static func areas(e: Dictionary, combat: GameModule = null) -> Array:
	var part := part_of(e)
	var look := look_of(e)
	var out: Array = []
	if e.def.has("herald") and e.attack in [BossHeralds.CAST, "zero_um"]:
		var s: Dictionary = e.def.herald
		match s.kind:
			"rajada":
				_sights(out, e, look, int(s.shots), deg_to_rad(float(s.fan)))
			"chicote":
				out.append([Shape.LANE, look, e.pos, e.dir, Vector2(float(s.reach), float(s.radius) * 1.4), part])
			"quebra":
				out.append([Shape.LANE, look, e.pos, e.dir, Vector2(float(s.step) * (int(s.count) + 0.5), float(s.radius) * 1.4), part])
			"onda", "anel":
				out.append([Shape.DISC, "rachadura" if s.kind == "onda" else look, e.pos, e.dir, Vector2(float(s.radius), 0), part])
			"feixe":
				_beams(out, e, combat)
		return out
	if EnemyBase.is_one(e):
		var m := EnemyBase.move(e, e.attack)
		var reach := float(m.get("reach", 0))
		match m.get("kind", ""):
			"arco":
				out.append([Shape.FAN, look, e.pos, e.dir, Vector2(reach + EnemyCombat.BLADE, deg_to_rad(float(m.arc)) / 2.0), part])
			"estocada":
				out.append([Shape.LANE, look, e.pos, e.dir, Vector2(reach + EnemyCombat.BLADE, EnemyCombat.BLADE * 2.0), part])
			"investida":
				out.append([Shape.LANE, look, e.pos, e.dir, Vector2(float(m.speed) * float(m.time) * 0.5, EnemyArt._wide(e)), part])
			"tiro":
				_sights(out, e, look, int(m.get("shots", 1)), deg_to_rad(float(m.get("fan", 0))))
			"onda":
				out.append([Shape.DISC, look, e.pos + e.dir * float(m.get("offset", 0)), e.dir, Vector2(float(m.radius), 0), part])
			"cura":
				out.append([Shape.DISC, "cura", e.pos, e.dir, Vector2(reach, 0), part, EnemyArt.HEAL])
			"teleporte":
				out.append([Shape.DISC, "fumaca", e.spot, e.dir, Vector2(12, 0), part, EnemyArt.GHOST])
		return out
	match e.def.behavior:
		"perseguidor":
			out.append([Shape.FAN, look, e.pos, e.dir, Vector2(float(e.def.reach) + EnemyCombat.BITE_ROOM, deg_to_rad(EnemyCombat.BITE_ARC) / 2.0), part])
		"investida":
			out.append([Shape.LANE, look, e.pos, e.dir, Vector2(float(e.def.dash_speed) * float(e.def.dash_time), EnemyArt._wide(e)), part])
		"atirador":
			_sights(out, e, look, 1, 0.0)
		"chefe":
			_boss(out, e, look, combat)
	return out


static func _boss(out: Array, e: Dictionary, look: String, combat: GameModule) -> void:
	var part := part_of(e)
	if e.attack == "pancada":
		out.append([Shape.DISC, look, e.pos, e.dir, Vector2(float(e.def.slam_radius), 0), part])
	elif e.attack == "tiros" and not e.def.get("guardian", false):
		if e.raged:
			var amount := int(e.def.ring_shots)
			_sights(out, e, look, amount, TAU * (amount - 1) / maxf(1.0, amount), false)
		else:
			_sights(out, e, look, int(e.def.fan_shots), deg_to_rad(float(e.def.fan_deg)))
	if combat == null:
		return
	if e.def.has("beam") and (e.attack == "zero_um" or combat.bosses.cross(e) > 0):
		_beams(out, e, combat)
		return
	var s: Dictionary = combat.bosses.skill(e, e.attack)
	match s.get("kind", ""):
		"investida":
			out.append([Shape.LANE, look, e.pos, e.dir, Vector2(float(s.speed) * float(s.time), EnemyArt._wide(e)), part])
		"onda":
			out.append([Shape.DISC, look, e.pos, e.dir, Vector2(float(s.radius), 0), part])
		"rajada":
			_sights(out, e, look, int(s.shots), deg_to_rad(float(s.fan)))


## Mira de cada tiro. `centered` abre o leque para os dois lados.
static func _sights(out: Array, e: Dictionary, look: String, amount: int, fan: float, centered := true) -> void:
	for i in amount:
		var angle := 0.0 if amount == 1 else fan * (float(i) / (amount - 1) - (0.5 if centered else 0.0))
		out.append([Shape.SIGHT, look, e.pos, e.dir.rotated(angle), Vector2(SIGHT, 0), part_of(e)])


static func _beams(out: Array, e: Dictionary, combat: GameModule) -> void:
	if combat == null:
		return
	for line: Array in combat.beam_lines(e):
		out.append([Shape.LANE, "bits", line[0], line[0].direction_to(line[1]), Vector2(line[0].distance_to(line[1]), float(e.def.beam.width)), part_of(e)])


func _ask_hazard(h: Dictionary, dungeon: String) -> void:
	if h.kind == "onda":
		ask("w:%s:%.2f" % [h.pos, h.span], Shape.DISC, "rachadura", h.pos, Vector2.RIGHT, Vector2(h.radius + 3.0, 0), 0.0, AttackInk.THREAD, EnemyCombat.wave_radius(h))
		return
	if h.delay <= 0.0 or not (BY_HAZARD.has(h.kind)):
		return
	var part: float = 1.0 - h.delay / h.warn
	if h.kind == "espinhos":
		if h.delay >= RoomChallenge.SPIKE_WARN:
			return
		part = 1.0 - h.delay / RoomChallenge.SPIKE_WARN
	var look := look_of_hazard(h, dungeon)
	var key := "%s@%s" % [h.kind, h.pos]
	var way: Vector2 = h.get("way", Vector2.ZERO)
	if h.kind == "cerca":
		part = minf(0.5, (h.warn - h.delay) * 0.8)  # os fios fecham a sala e ficam
	if h.kind in ["corte", "lamina", "fila", "geral", "cerca"] and not way.is_zero_approx():
		var wide: float = h.radius * (0.7 if h.kind == "lamina" else 1.0) * 2.0
		if look == "talho":
			wide = 12.0  # a largura do talho aberto; a linha avisa e quem está nela é que apanha
		ask(key + str(way), Shape.LANE, look, h.pos - way, way, Vector2(way.length() * 2.0, wide), part)
	else:
		ask(key, Shape.DISC, look, h.pos, Vector2.RIGHT, Vector2(h.radius, 0), part, EnemyArt.GHOST if h.kind == "vulto" else AttackInk.THREAD)


## Golpes do SYN Ice: as medidas são as de sempre do desenho dele.
func _ask_syn(e: Dictionary) -> void:
	if e.syn.flavor != "" or e.attack not in Fight.MOVES or e.hp <= 0:
		return
	var age: float = e.span - e.timer
	var delay: float = Fight.MOVES[e.attack][1]
	if age >= delay:
		return
	var key := "e:" + str(e.id)
	var part := age / delay
	match e.attack:
		"ressaca_cosmica":
			for p: Vector2 in Fight.spikes(e):
				ask("%s:%s" % [key, p], Shape.DISC, "rachadura", p, Vector2.RIGHT, Vector2(21, 0), part)
		"braco_de_chiclete":
			ask(key, Shape.LANE, "chiclete", e.pos, e.pos.direction_to(e.spot), Vector2(e.pos.distance_to(e.spot), 26), part)
		"mao_de_pilao", "pulinho_gasoso", "gelo_e_limao", "abducao":
			var wide: float = {"mao_de_pilao": 28, "pulinho_gasoso": 26, "gelo_e_limao": 23, "abducao": 54}[e.attack]
			ask(key, Shape.DISC, "gelo" if e.attack == "gelo_e_limao" else ("queda" if e.attack in ["pulinho_gasoso", "abducao"] else "chiclete"), e.spot, Vector2.RIGHT, Vector2(wide, 0), part)
		"estourou", "ressurgir":
			ask(key, Shape.DISC, "chiclete", e.pos, Vector2.RIGHT, Vector2(54 if e.attack == "estourou" else 36, 0), part)


# --- Corpo


## Quem tem poses próprias não é mexido aqui.
static func braces(e: Dictionary) -> bool:
	return not e.def.get("guardian", false) and not MaosDaCorte.is_one(e) and e.def.behavior != Training.DUMMY


## O corpo avisa antes da marca: a gosma murcha e incha, quem investe recua
## agachado, quem atira enche o peito, e a pancada do chefe começa no ar.
static func brace(body: Sprite2D, e: Dictionary, now: float) -> void:
	var part := part_of(e)
	var late := part >= EnemyArt.NOW
	var shake := 1.0 if int(now * 24.0) % 2 == 0 else -1.0
	var way := "atirador"
	if e.def.get("herald", {}).get("kind", "") == "onda":
		way = "toque"
	elif e.def.behavior == "chefe":
		way = "pancada" if e.attack == "pancada" else "atirador"
	elif e.def.behavior == "investida":
		way = "bote"
	elif e.def.behavior == "perseguidor":
		way = "gosma" if DRAWN.get(look_of(e), look_of(e)) == "gosma" else "mordida"
	match way:
		"gosma":
			var swell := smoothstep(0.35, 0.9, part)
			body.frame = 4 if part < 0.4 else 3
			body.scale *= Vector2(lerpf(1.25, 1.1, swell), lerpf(0.75, 1.3, swell))
			body.position.x += shake if late else 0.0
		"bote":
			body.frame = 5 if late else 1
			body.scale.y *= 1.0 if late else 0.85
			body.position -= (e.dir * 6.0 * smoothstep(0.0, 0.6, part)).round()
			body.position.x += shake if part > 0.5 and not late else 0.0
		"mordida":
			body.frame = 5 if late else 4
			body.scale *= Vector2.ONE if late else Vector2(1.1, 0.88)
			body.position -= (e.dir * 4.0 * smoothstep(0.0, 0.5, part) * (0.0 if late else 1.0)).round()
			body.position.x += shake if part > 0.45 and not late else 0.0
		"toque":
			body.frame = 4 if part < 0.3 else 5 + int(now * 20.0) % 2
			body.position += Vector2(shake * (1.0 + roundf(part)), -absf(sin(part * PI * 5.0)) * 5.0 * part).round()
		"pancada":
			body.frame = 5 if late else 4
			body.position.y -= roundf(12.0 * smoothstep(0.1, 0.7, part) * (1.0 - smoothstep(0.88, 1.0, part)))
		_:
			body.frame = 5 if late else 4
			body.scale *= 1.0 + 0.14 * smoothstep(0.0, EnemyArt.NOW, part) * (0.0 if late else 1.0)
			body.position -= (e.dir * 3.0 * smoothstep(0.0, 0.6, part) * (0.0 if late else 1.0)).round()
