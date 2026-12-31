class_name CombatView
extends Node2D
## Módulo 09 — desenha criaturas, projéteis, números de dano e efeitos.
## Só lê o módulo de combate; não decide nada.

const SIGHT_TIME := 0.15  # a mira se fecha neste tempo
const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const GuardianArt := preload("res://scripts/ui/guardian_art.gd")
const EFFECTS := "res://assets/effects/%s.png"
## Elementos sem efeito próprio usam o mais parecido.
const RARITY_COLORS := {"comum": Color("f4e7c9"), "incomum": Color("8fd66a"), "rara": Color("6fb7ee")}
const EFFECT_ALIAS := {"": "impacto", "vento": "ar", "som": "ar", "metal": "impacto", "luz_primordial": "luz"}

## Nó com ordenação por profundidade onde ficam os corpos das criaturas.
const SynArt := preload("res://scripts/ui/syn_art.gd")

var _sighted := ""  # quem está na mira, e desde quando
var _sight_since := 0.0
var _fx_art: Dictionary = {}  # caminho -> textura dos golpes de chefe
var bodies: Node2D
## Nó entre o chão e os corpos, onde ficam as runas.
var ground: Node2D:
	set(value):
		ground = value
		ground.draw.connect(_draw_ground)
		ground.add_child(corpses)
		ground.add_child(marks)

var _combat: GameModule = ModuleRegistry.get_module("combat")
var _world: GameModule = ModuleRegistry.get_module("world")
var _alchemy: GameModule = ModuleRegistry.get_module("alchemy")
var _nodes: Dictionary = {}
var _shot_nodes: Array[Sprite2D] = []
var _time := 0.0
var _struck: Dictionary = {}  # criatura -> quando levou o último golpe
var _delta := 0.0
var sounds := CombatSounds.new()
var corpses := CorpseView.new()
var marks := WarnMarks.new()
var _stopped: Dictionary = {}  # criatura -> até quando a pausa do golpe a segura
var _carted: Dictionary = {}  # criatura que a Carroça da Peste levou
var _cut: Dictionary = {}  # criatura cuja derrota é o golpe final do Tapa da Mulesta
var _numbers: Dictionary = {}  # criatura -> {label, sum, at}: golpes seguidos somam num número só

## Pausa do golpe na tela, em segundos, por peso. A simulação nunca para.
const STOPS := [0.02, 0.035, 0.055]
const CRIT_STOP := 0.065
const FLASH_STOP := 0.14
const LAST_STOP := 0.12
const SQUASH_TIME := 0.16
const SUM_TIME := 0.25      # golpes mais juntos que isto viram um número
const MAX_LOOSE := 90       # efeitos soltos ao mesmo tempo
const DAMAGE_COLORS := {"fogo": Color("ff9a3c"), "gelo": Color("7fe8ff"), "luz": Color("fff3b0"), "": Color.WHITE}


func _exit_tree() -> void:
	SynArt.textures.clear()


func _ready() -> void:
	add_child(sounds)


func refresh(delta: float) -> void:
	_time += delta
	_delta = delta
	for eid: String in _nodes:
		_nodes[eid].visible = false  # quem saiu do alcance da rede some até voltar
	for e: Dictionary in _combat.enemies.values():
		_draw_enemy(e)
	corpses.refresh(_combat.enemies, _combat.State.DEFEATED, _time, _cut.merged(_carted))
	marks.refresh(_combat, _world.map, _time, delta)
	_draw_shots()
	queue_redraw()
	ground.queue_redraw()
	for fact: Dictionary in _combat.events:
		sounds.hear(fact)
		_show_fact(fact)


func _draw_ground() -> void:
	for pid: String in _world.player_ids():
		var p: Dictionary = _combat.player(pid)
		if p.get("power", "") != "":
			PowerArt.draw_floor(ground, p)
	for z: Dictionary in _combat.skills.zones:
		WeaponArt.draw_floor(ground, z, _time)
	for t: Dictionary in _combat.perks.things:
		if t.kind == "sabao":
			PerkArt.draw(ground, t, _time)
	for e: Dictionary in _combat.enemies.values():
		if e.state == _combat.State.DEFEATED or e.hen > 0.0 or EnemyProfiles.is_hidden(e) or e.get("mood", "") in ["some", "cena"]:
			continue
		if not OlorffArt.under(ground, e, _time):
			EnemyArt.aura(ground, e, _time)
		if not e.elite.is_empty():
			EliteArt.floor(ground, e, _time)
	EntrosaArt.puddles(ground, _combat.brain.combat.hazards)
	for h: Dictionary in _combat.brain.combat.hazards:
		EnemyArt.hazard(ground, h, _time)
	for e: Dictionary in _combat.enemies.values():
		if e.has("syn"):
			SynArt.floor_fx(ground, e, _time)
		elif e.get("mood", "") == "caixa":
			EnemyArt.disguise(ground, e, _time)
		elif e.state == _combat.State.PREPARE and e.hen <= 0.0:
			EnemyArt.warn(ground, e)
	for shot: Dictionary in _combat.shots:
		if shot.weapon.get("id", "") == ReiJokenpo.PLANE and shot.flown <= 0.0:
			KingArt.paper_aim(ground, shot, _time)
	GuardianArt.draw_floor(ground, _combat, _time)
	_draw_loot_glow()


## Brilho no chão, da cor da raridade, embaixo das armas caídas.
func _draw_loot_glow() -> void:
	for cell: Vector2i in _world.map.features:
		var f: Dictionary = _world.map.features[cell]
		if f.kind != "arma" or not _world.is_available(f, GameSession.local_player_id):
			continue
		var color: Color = RARITY_COLORS[DataRegistry.get_def("weapons", f.weapon).rarity]
		var beat := 0.5 + 0.5 * sin(_time * 4.0)
		for ring: Array in [[13.0 + beat * 2.0, 0.18], [9.0, 0.3]]:
			ground.draw_circle(VillageMap.center_of(cell), ring[0], Color(color, ring[1]))


## Poderes ativos e o círculo de aviso da pancada do chefe, que enche até o golpe.
func _draw() -> void:
	for pid: String in _world.player_ids():
		var p: Dictionary = _combat.player(pid)
		if p.get("power", "") != "":
			PowerArt.draw(self, p, _world.actor(pid).position, _time, _world.actor(p.copied_from).get("position", Vector2.INF))
		JoArt.draw_decoy(self, p, _time)
		JoArt.draw_storm(self, p, _world.actor(pid).position, _time)
		if p.get("lent", "") != "":
			EnemyArt.lent(self, _world.actor(pid).position, p.lent, _time)
	PowerArt.scrap(self, _combat._powers.upgrades.scrap)
	for t: Dictionary in _combat.specs.turrets:
		if t.kind == "conjurador":
			PathArt.spirit(self, t.pos, _time)
		else:
			PowerArt.turret(self, t.kind, t.pos, _time)
	for z: Dictionary in _combat.skills.zones:
		WeaponArt.draw_zone(self, z, _time)
	for a: Dictionary in _combat.tricks.allies:
		WeaponArt.draw_ally(self, a, _time)
	for t: Dictionary in _combat.perks.things:
		if t.kind not in ["sabao", "copia"]:
			PerkArt.draw(self, t, _time)
	for e: Dictionary in _combat.enemies.values():
		if e.hen > 0.0 and e.state != _combat.State.DEFEATED:
			PerkArt.hen(self, e.pos, e.dir.x < 0.0, _time)
		elif EnemyBase.is_one(e):
			EnemyArt.over(self, e, _combat.State, _time)
		if e.flash > 0.0 and e.state != _combat.State.DEFEATED and e.get("mood", "") != "cena":
			BlackFlash.cling(self, e.pos + Vector2(0, -8), _time)
		if e.state != _combat.State.DEFEATED and e.hen <= 0.0:
			EnemyArt.mood(self, e, _time)
		var beam: bool = e.def.has("beam") and (e.attack == "zero_um" or _combat.bosses.cross(e) > 0)
		if e.state == _combat.State.PREPARE and e.def.behavior == "chefe" and not beam and not e.def.get("guardian", false) and not KingArt.is_king(e) and not MaosDaCorte.is_one(e) and not Entrosa.is_one(e) and not Olorff.is_one(e) and e.attack not in ["pancada", "tiros", "pulso"]:
			EnemyArt.boss(self, e, _time)
		if (beam or e.attack == "pulso") and e.state in [_combat.State.PREPARE, _combat.State.ATTACK]:
			_draw_binary(e)
	GuardianArt.draw(self, _combat, _time)
	for e: Dictionary in _combat.enemies.values():
		if e.state == _combat.State.PREPARE and e.hen <= 0.0 and not e.has("syn") and not WarnMarks.approved(e) and not EnemyProfiles.is_hidden(e):
			EnemyShots.held(self, e, WarnMarks.areas(e, _combat))
	_draw_charges()
	_draw_sight()
	for shot: Dictionary in _combat.shots:
		_draw_trail(shot)
	for h: Dictionary in _combat.brain.combat.hazards:
		KingArt.falling(self, h)
		EntrosaArt.falling(self, h, _time)
	for e: Dictionary in _combat.enemies.values():
		if Entrosa.is_one(e):
			EntrosaArt.over(self, e, _combat, _world, _time)
		elif Olorff.is_one(e) and e.state != _combat.State.DEFEATED:
			OlorffArt.over(self, e, _time)


## Mira do jogador deste aparelho: quatro cantos em volta de quem ela segue, que
## se fecham ao prender. Os tiros não a acompanham.
func _draw_sight() -> void:
	var id: String = _combat.player(GameSession.local_player_id).get("aim", "")
	var e: Dictionary = _combat.enemies.get(id, {})
	if e.is_empty() or e.state == _combat.State.DEFEATED or not _nodes.has(id) or not _nodes[id].visible:
		_sighted = ""
		return
	if _sighted != id:
		_sighted = id
		_sight_since = _time
	var tall: float = -(_nodes[id].get_child(0) as Control).position.y - 2.0
	var center: Vector2 = (_nodes[id].position + Vector2(0, 3.0 - tall / 2.0)).round()
	var half := roundf(clampf(tall * 0.42, 9.0, 28.0) + 8.0 * maxf(0.0, 1.0 - (_time - _sight_since) / SIGHT_TIME))
	for layer: Array in [[Color("1b1424"), 1.0], [Color("ff5a4a"), 0.0]]:
		for x: float in [-1.0, 1.0]:
			for y: float in [-1.0, 1.0]:
				var corner := center + Vector2(x, y) * half
				for arm: Vector2 in [Vector2(-x * 5.0, y), Vector2(x, -y * 5.0)]:
					draw_rect(Rect2(corner, arm).abs().grow(layer[1]), layer[0])


## Carga do golpe: um arco que se fecha em volta de quem segura, com um risco em
## cada nível. Quem tem o bônus da esquiva perfeita brilha.
func _draw_charges() -> void:
	var goals: Array = WeaponMoves.rules().charge_s
	for pid: String in _world.player_ids():
		var p: Dictionary = _combat.player(pid)
		var at: Vector2 = _world.actor(pid).position + Vector2(0, -6)
		if p.get("focus_left", 0.0) > 0.0:
			draw_arc(at, 11.0 + sin(_time * 12.0), 0.0, TAU, 20, Color(0.6, 0.95, 1.0, 0.7), 1.0)
		var held: float = p.get("charge", -1.0)
		if held < 0.1:
			continue
		var level := WeaponMoves.charge_level(held)
		var color: Color = [Color("f4e7c9"), Color("ffcb54"), Color("ff8a3c")][level]
		var part := minf(1.0, held / float(goals[-1]))
		draw_arc(at, 15.0, -PI / 2.0, TAU - PI / 2.0, 28, Color(0.1, 0.08, 0.14, 0.5), 3.0)
		draw_arc(at, 15.0, -PI / 2.0, TAU * part - PI / 2.0, 28, color, 2.0)
		for goal: float in goals:
			var mark := Vector2.from_angle(TAU * goal / float(goals[-1]) - PI / 2.0)
			draw_line(at + mark * 12.0, at + mark * 18.0, Color.WHITE, 1.0)
		if WeaponMoves.in_flash(_combat.weapon(pid), held) and WeaponMoves.sees_moment(pid):  # a hora de soltar
			draw_arc(at, 15.0, 0.0, TAU, 28, BlackFlash.RED, 6.0)
			draw_arc(at, 15.0, 0.0, TAU, 28, BlackFlash.BLACK, 3.0)
			BlackFlash.cling(self, at, _time)
		elif level == goals.size():
			draw_arc(at, 18.0 + 2.0 * sin(_time * 18.0), 0.0, TAU, 28, Color(color, 0.6), 1.0)


## Golpes do Mago. No aviso, a linha dourada mostra o corredor do Zero Um; depois,
## os números passam por ele. O pulso abre os portais dos macacos.
func _draw_binary(e: Dictionary) -> void:
	var lit: bool = e.state == _combat.State.ATTACK
	var frame := int(_time * 10.0) % 8
	if e.attack == "pulso":
		var grow := 7 if lit else clampi(int((1.0 - e.timer / float(e.def.windup)) * 8.0), 0, 7)
		_stamp(_fx(e, "pulso"), grow, e.pos + Vector2(0, -10))
		for point: Vector2 in _combat.portal_points(e):
			_stamp(_fx(e, "portal"), frame, point)
	else:
		var width := float(e.def.beam.width)
		var tall := 64.0 * width / 22.0  # a folha foi feita para o feixe do Mago
		for line: Array in _combat.beam_lines(e):
			var length: float = line[0].distance_to(line[1])
			if not lit:
				continue  # WarnMarks avisa
			draw_set_transform(line[0], (line[1] - line[0]).angle())
			var lane := Rect2(0, -width / 2.0, length, width)
			draw_rect(lane, Color(0.44, 0.97, 0.84, 0.45))
			draw_rect(Rect2(0, -width / 7.0, length, width / 3.5), Color(0.85, 1.0, 0.95, 0.7))
			var sheet := _fx(e, "zero_um")
			var at := 0.0
			while at < length:
				var part := minf(64.0, length - at)
				draw_texture_rect_region(sheet, Rect2(at, -tall / 2.0, part, tall), Rect2(frame * 64, 0, part, 64))
				at += part
			draw_set_transform(Vector2.ZERO)


func _fx(e: Dictionary, name: String) -> Texture2D:
	var path := ExpeditionArt.FOLDER % [e.def.fx, name]
	if not _fx_art.has(path):
		_fx_art[path] = load(path)
	return _fx_art[path]


## Um quadro de 64 x 64, centrado no ponto.
func _stamp(sheet: Texture2D, frame: int, center: Vector2) -> void:
	draw_texture_rect_region(sheet, Rect2(center - Vector2(32, 32), Vector2(64, 64)), Rect2(frame * 64, 0, 64, 64))


## Rastro, brilho e sombra de um tiro. Os das criaturas têm um halo vermelho que
## pulsa, para serem vistos a tempo de esquivar; os dos jogadores têm a cor do elemento.
func _draw_trail(shot: Dictionary) -> void:
	var foe: bool = shot.owner == ""
	var start := 0.0 if foe else float(shot.weapon.get("muzzle", 0.0))
	if shot.flown < start:
		return
	var color: Color = WeaponArt.COLORS.get(shot.element, WeaponArt.COLORS[""])
	var at: Vector2 = shot.pos + Vector2(0, -6)
	var length := minf(shot.flown - start, 26.0 if foe else 34.0)
	var weapon: Dictionary = shot.weapon
	var thrown := EnemyShots.kind(shot)
	if thrown != "":
		EnemyShots.trail(self, at, shot.vel.normalized(), length, thrown)
		return
	var kind: String = "papel" if weapon.get("id", "") in [ReiJokenpo.PLANE, "jo_forma_papel", "jo_papel_longe", Jokenpo.BOMB] else shot.element
	AttackInk.projectile(self, at, shot.vel.normalized(), length, color, kind, foe)


func _draw_enemy(e: Dictionary) -> void:
	if not _nodes.has(e.id):
		_nodes[e.id] = _new_enemy(e)
	var body: Node2D = _nodes[e.id]
	var state: int = e.state
	if e.has("syn"):
		SynArt.pose(body, e, _time, state == _combat.State.DEFEATED)
		return
	body.visible = state != _combat.State.DEFEATED and e.hen <= 0.0 and not EnemyProfiles.is_hidden(e)
	if _cut.has(e.id):
		if state == _combat.State.DEFEATED:
			body.visible = false  # quem aparece é a animação do golpe final
			return
		_cut.erase(e.id)
	var struck: float = _time - _struck.get(e.id, -1.0)
	if _time < _stopped.get(e.id, 0.0):
		if Settings.value("flashes"):
			body.modulate = Color(4, 4, 4)
		return  # a pausa do golpe segura a criatura no quadro em que apanhou
	var squash := 0.18 * maxf(0.0, 1.0 - struck / SQUASH_TIME) if Settings.value("impact") == 2 else 0.0
	body.scale = Vector2(1.0 + squash, 1.0 - squash) * float(e.def.get("scale", 1.0))
	if body is EnemyAnimationController:
		var person: EnemyAnimationController = body
		person.refresh(e, _combat.State, _time, _delta, _struck.get(e.id, -1.0))
		person.visible = e.hen <= 0.0 and not person.gone(_time)
	elif body is AnimatedSprite2D:
		body.position = e.pos
		var facing := CharacterSpriteBuilder.direction_from_vector(e.dir)
		var pose := "idle"
		if state in [_combat.State.ATTACK, _combat.State.PREPARE]:
			pose = "atacar"
		elif state == _combat.State.CHASE:
			pose = "walk"
		var clip := StringName(pose + "_" + facing)
		if state == _combat.State.PREPARE:
			body.animation = clip
			body.set_frame_and_progress(0, 0.0)
			body.pause()
		else:
			body.play(clip)
	else:
		_pose_creature(body, e)
	# O corpo clareia quando o golpe está para sair.
	body.modulate = Color.WHITE
	if state == _combat.State.PREPARE and WarnMarks.part_of(e) >= EnemyArt.NOW and not WarnMarks.approved(e):
		body.modulate = WarnMarks.SHINE
	elif state == _combat.State.STUNNED:
		body.modulate = Color(0.7, 0.7, 1.0)
	elif e.slow > 0.0:
		body.modulate = Color(0.6, 0.9, 1.3)
	if struck < 0.09 and Settings.value("flashes"):
		body.modulate = Color(4, 4, 4)
	var bar: ColorRect = body.get_child(0)
	bar.visible = e.hp < e.max_hp and e.hp > 0
	(bar.get_child(0) as ColorRect).size.x = (bar.size.x - 2.0) * e.hp / e.max_hp
	if KingArt.hiding(e):
		bar.visible = false
		body.modulate = Color.WHITE
	elif e.fades > 0.0 and state != _combat.State.DEFEATED:
		body.modulate.a = 0.55 + 0.1 * sin(_time * 9.0)  # cópia de um Duplicador
	if e.get("mood", "") in ["some", "cena"]:  # "cena": quem desenha é o domínio do chefe
		body.visible = false  # só a fumaça de EnemyArt.mood mostra onde está
	elif e.get("mood", "") == "filhote":
		body.scale *= 0.65
	if not e.elite.is_empty():
		EliteArt.dress(body, bar, e, _time)
		bar.visible = e.hp > 0
	if _combat.domain.carted(e.id):
		_carted[e.id] = true
	elif state != _combat.State.DEFEATED:
		_carted.erase(e.id)
	if _carted.has(e.id):
		body.visible = false  # foi embora na Carroça da Peste: não fica corpo


func _pose_creature(body: Sprite2D, e: Dictionary) -> void:
	if KingArt.is_king(e):
		KingArt.pose(body, e, _time)
		return
	if Entrosa.is_one(e):
		EntrosaArt.pose(body, e, _time)
		return
	if Olorff.is_one(e) or Olorff.is_statue(e):
		OlorffArt.pose(body, e, _time)
		return
	if e.raged and e.def.has("rage_sprite") and not body.has_meta("raged"):
		body.set_meta("raged", true)
		body.texture = Hd.creature("res://assets/creatures/%s.png" % e.def.rage_sprite)
	body.position = e.pos
	if absf(e.dir.x) > 0.1:
		body.flip_h = e.dir.x < 0.0
	var attacking: bool = e.state == _combat.State.ATTACK
	var still: bool = e.state in [_combat.State.IDLE, _combat.State.STUNNED, _combat.State.RECOVERY]
	var frame := 4 + int(_time * 10) % 3 if attacking else (0 if still else int(_time * 8) % 4)
	if e.def.behavior == Training.DUMMY and float(e.def.speed) <= 0.0:
		frame = 1 if _time - _struck.get(e.id, -1.0) < 0.2 else 0  # o de pé verga com o golpe
	if MaosDaCorte.is_one(e):
		var own := KingArt.court_frame(e, _time)
		frame = own if own >= 0 else int(_time * 7.0) % 4
	if e.def.get("guardian", false):
		GuardianArt.pose(body, e, _combat.State, _time, frame)
	else:
		body.frame = frame
	if e.state == _combat.State.PREPARE and WarnMarks.braces(e):
		WarnMarks.brace(body, e, _time)


func _new_enemy(e: Dictionary) -> Node2D:
	var body: Node2D
	var tall := 30
	if e.type == PrologueModule.RIVAL:
		var rival := AnimatedSprite2D.new()
		var sheet := preload("res://assets/characters/mendigo.png")
		rival.sprite_frames = CharacterSpriteBuilder.build(CharacterComposer.pick_columns(sheet, CharacterComposer.OWN_COLUMNS.base))
		CharacterSpriteBuilder.merge(rival.sprite_frames,
			CharacterSpriteBuilder.build_actions(CharacterComposer.pick_columns(sheet, CharacterComposer.OWN_COLUMNS.actions)))
		rival.offset = PlayerView.OFFSET
		tall = 16
		body = rival
	elif EnemyBase.is_one(e):
		body = EnemyAnimationController.new().setup(e.def.sprite)
		tall = EnemyAnimationController.TALL
	else:
		var creature := Sprite2D.new()
		creature.texture = Hd.creature("res://assets/creatures/%s.png" % e.def.sprite)
		creature.hframes = 7
		tall = creature.texture.get_height()
		creature.offset = Vector2(0, 3 - tall / 2.0)
		body = creature
	var back := ColorRect.new()
	back.color = Color("1b1424")
	back.size = Vector2(16, 3)
	back.position = Vector2(-8, -tall - 2)
	var fill := ColorRect.new()
	fill.color = Color("d54d58")
	fill.size = Vector2(14, 1)
	fill.position = Vector2(1, 1)
	back.add_child(fill)
	body.add_child(back)
	bodies.add_child(body)
	var strong: bool = e.def.sprite in Hd.PEOPLE and e.def.get("elite", false)
	body.material = null if Entrosa.is_one(e) else EnemyArt.outline(EnemyArt.STRONG if strong else EnemyArt.FOE)
	return body


func _draw_shots() -> void:
	while _shot_nodes.size() < _combat.shots.size():
		var s := Sprite2D.new()
		add_child(s)
		_shot_nodes.append(s)
	for i in _shot_nodes.size():
		var node := _shot_nodes[i]
		node.visible = i < _combat.shots.size()
		if not node.visible:
			continue
		var shot: Dictionary = _combat.shots[i]
		node.position = shot.pos + Vector2(0, -6)
		node.rotation = shot.vel.angle()
		node.frame = 0  # antes de mudar hframes, para o quadro nunca passar do fim
		node.offset = Vector2.ZERO
		node.flip_v = false
		node.region_enabled = false
		var thrown := EnemyShots.kind(shot)
		if thrown != "":
			node.texture = EnemyShots.SHEET
			node.hframes = 1
			node.scale = Vector2.ONE
			node.region_enabled = true
			node.region_rect = EnemyShots.region(thrown)
			node.rotation = EnemyShots.turn_of(thrown, shot.vel, _time)
			node.flip_v = thrown in EnemyShots.FLIES and shot.vel.x < 0.0
			continue
		if shot.has("syn_owner"):
			node.texture = SynArt.art("fx/bolha")
			node.hframes = 8
			node.rotation = 0.0
			node.frame = int(_time*10)%8
			node.scale = Vector2.ONE*0.65
			node.offset = Vector2(0,-31)
		elif shot.owner == "":
			node.texture = effect_texture(shot.element)
			node.hframes = 4
			node.rotation = 0.0
			node.frame = 1 + int(_time * 10) % 2
			node.scale = Vector2(1.2, 1.2)
			if shot.weapon.get("id", "") == ReiJokenpo.PLANE:
				node.frame = 0
				node.texture = KingArt.plane()
				node.hframes = 1
				node.scale = Vector2.ONE
				node.rotation = shot.vel.angle()
		else:
			node.scale = Vector2.ONE
			if shot.weapon.get("jo", false):
				node.texture = JoArt.shot_texture(shot.weapon)
				node.hframes = 1
				node.rotation = _time * 9.0 if shot.weapon.id == "jo_forma_pedra" else node.rotation
				continue
			node.texture = WeaponArt.texture("projeteis", shot.weapon)
			node.hframes = maxi(1, int(node.texture.get_width() / float(node.texture.get_height())))
			node.frame = int(_time * 16) % node.hframes
			# O tiro nasce no jogador, mas só aparece depois da ponta da arma.
			node.visible = shot.flown >= float(shot.weapon.muzzle)


static func effect_texture(element: String) -> Texture2D:
	return load(EFFECTS % EFFECT_ALIAS.get(element, element))


func _show_fact(fact: Dictionary) -> void:
	match fact.type:
		"practice":
			if fact.good:
				_black_flash(fact)
			else:
				_bits(fact.pos + Vector2(0, -8), Color("e8c46a"), 6, 18.0)
		"hit":
			if not fact.get("burn", false):  # a brasa já mostra a queimadura do domínio
				_struck[fact.get("id", "")] = _time
				_effect(effect_texture(fact.element), fact.pos)
				_impact(fact)
			if fact.get("flash", false):
				_black_flash(fact)
			elif fact.crit:
				_ring(fact.pos + Vector2(0, -8), 18.0, Color("ffcb54"))
				_bits(fact.pos + Vector2(0, -8), Color("ffe9a8"), 8, 26.0)
			_number(fact)
		"hurt":
			_effect(effect_texture(fact.element), fact.pos)
			var mine: bool = fact.get("player", "") == GameSession.local_player_id
			if Settings.value("damage_numbers"):
				_text("-" + CharacterRules.hearts_text(fact.amount), fact.pos,
					Color("6fb7ee") if fact.get("shield", false) else Color("ff6b6b"), 16 if mine else 8)
		"ail":
			var def := DataRegistry.get_def("ailments", fact.ailment)
			if fact.amount <= 0.0:
				_text(def.name + "!", fact.pos + Vector2(0, -14), Color(def.color))
			elif Settings.value("damage_numbers"):
				_text("-" + CharacterRules.hearts_text(fact.amount), fact.pos, Color(def.color), 16 if fact.player == GameSession.local_player_id else 8)
			_bits(fact.pos + Vector2(0, -8), Color(def.color), 5, 14.0)
		"move":
			if not JoArt.show_move(self, _combat.weapon(fact.player), int(_combat.player(fact.player).get("step", 0)), fact):
				_show_move(fact)
		"jo":
			if not KingArt.show_fact(self, fact) and not EntrosaArt.show_fact(self, fact) and not OlorffArt.show_fact(self, fact, _time):
				JoArt.show_fact(self, fact)
		"charge":
			_ring(fact.pos + Vector2(0, -6), 10.0 + 8.0 * fact.level, Color("ffcb54") if fact.level < 2 else Color("ff8a3c"))
		"perfect":
			_text("ESQUIVA PERFEITA!", fact.pos + Vector2(0, -14), Color("7fe8ff"))
			if fact.text != "":
				_text(fact.text, fact.pos + Vector2(0, -4), Color("f4e7c9"))
			_ring(fact.pos + Vector2(0, -6), 26.0, Color("7fe8ff"))
			_bits(fact.pos + Vector2(0, -6), Color("d8fbff"), 8, 24.0)
		"spark":
			_effect(effect_texture(fact.element), fact.pos)
			_ring(fact.pos + Vector2(0, -6), 7.0, WeaponArt.COLORS.get(fact.element, WeaponArt.COLORS[""]))
		"drink":
			_effect(effect_texture(fact.element), fact.pos)
			_ring(fact.pos, fact.radius)
		"path":
			if fact.shape == "final":
				_text(str(ClassPaths.def(fact.path).final.name) + "!", fact.pos + Vector2(0, -28), PathArt.tint(fact.path))
			if Settings.value("particles") and get_child_count() <= MAX_LOOSE:
				PathArt.show_on(self, fact)
		"slam":
			if marks.covers(fact.pos):  # a marca do golpe já mostra o alcance: só lascas do chão
				_bits(fact.pos, WarnMarks.TONES["rachadura"][0], 14, fact.radius)
			else:
				_ring(fact.pos, fact.radius)
			_effect(effect_texture(fact.element), fact.pos)
		"burst":
			_ring(fact.pos, fact.radius, WeaponArt.palette(fact.skill)[0])
		"beam":
			_streak([fact.pos, fact.to], fact.width, WeaponArt.palette(fact.skill)[0])
		"chain":
			_streak(fact.points, 3.0, WeaponArt.palette(fact.skill)[0])
		"arc":
			_streak(fact.points, 3.0, WeaponArt.COLORS.get(fact.element, WeaponArt.COLORS[""]))
		"bolt":
			var way: Array = []
			for i in 6:
				way.append(fact.pos + Vector2(0.0 if i == 0 else randf_range(-7.0, 7.0), -26.0 * i))
			_streak(way, 5.0, Color("ffd24a"))
			_streak(way, 2.0, Color.WHITE)
			_effect(effect_texture("luz"), fact.pos)
		"tongue":
			_streak([fact.pos + Vector2(0, 1), fact.to], 5.0, Color("8e1f3a"), Color("e0466a"))
			_bits(fact.to + Vector2(0, -6), Color("9ad66a"), 4, 10.0)
		"notice":
			_text(fact.text, fact.pos + Vector2(0, -16), Color("ffcb54"))
		"loot":
			_text("+%d %s" % [fact.amount, _alchemy.item_def(fact.item).get("name", fact.item)],
				fact.pos + Vector2(0, -10), CoinPurse.GOLD if fact.item == "moedas" else Color("9ce6d1"))
		"block":
			_text("Bloqueou!", fact.pos, Color("6fb7ee"))
		"guard":
			_bits(fact.pos + Vector2(0, -9), Color("ffe9a8"), 6, 18.0)
		"guard_break":
			_bits(fact.pos + Vector2(0, -9), Color("6fb7ee"), 12, 30.0, 3.0)
			_text("Defesa quebrada!", fact.pos + Vector2(0, -8), Color("6fb7ee"))
		"dust":
			_bits(fact.pos, Color("b8a68c"), 6, 14.0)
		"swing":
			if fact.kind in ["investida", "estocada", "arco"]:
				_bits(fact.pos + Vector2(0, 2), Color("b8a68c"), 3, 9.0)
		"puff":
			_effect(load(EFFECTS % "fumaca"), fact.pos)
		"pulse":
			_ring(fact.pos, fact.radius, EnemyArt.HEAL)
		"mend":
			_text("+" + CharacterRules.hearts_text(fact.amount), fact.pos + Vector2(0, -10), EnemyArt.HEAL)
		"immune":
			for e: Dictionary in _combat.enemies.values():
				if Entrosa.is_one(e) and e.pos.distance_to(fact.pos) < 4.0:
					EntrosaArt.poked(e)
			_text("Nem doeu!", fact.pos, Color("b98cff"))
		"dodge":
			_text("Esquivou!", fact.pos, Color("9ce6d1"))
		"alert":
			_text("!", fact.pos, Color("ffcb54"))
		"finish":
			if _nodes.has(fact.id):
				_cut[fact.id] = true
				_nodes[fact.id].visible = false
				FlashFinish.show_on(self, _nodes[fact.id], fact, fact.boss and fact.player == GameSession.local_player_id)
		"defeat":
			_effect(load(EFFECTS % "fumaca"), fact.pos)
			var finished: bool = _combat.events.any(func(f: Dictionary) -> bool: return f.type == "finish" and f.pos == fact.pos)
			if fact.get("foe", "") == "guardiao" and not finished:
				GuardianArt.fall(self, fact.pos)
		"level":
			_effect(load(EFFECTS % "brilho_item"), fact.pos)
			_text("Subiu de nível!", fact.pos + Vector2(0, -10), Color("ffcb54"))


## Peso do golpe na tela: pausa, lascas na direção da pancada e o jeito da arma.
func _impact(fact: Dictionary) -> void:
	var weight := int(fact.get("weight", 0))
	var full: int = Settings.value("impact")
	if full > 0:
		var stop: float = FLASH_STOP if fact.get("flash", false) else LAST_STOP if fact.get("last", false) else (CRIT_STOP if fact.crit else STOPS[weight])
		_stopped[fact.id] = _time + stop * (1.0 if full == 2 else 0.5)
	var dir: Vector2 = fact.get("dir", Vector2.ZERO)
	var at: Vector2 = fact.pos + Vector2(0, -8)
	if dir != Vector2.ZERO and full > 0:
		_bits(at, {"pedra": Color("b8a68c"), "metal": Color("ffe9a8"), "mole": Color("9ad66a")}.get(fact.get("surface", ""), Color("fff3d0")),
			2 + weight * 2, 14.0 + weight * 8.0, 2.0, dir)
	if weight == 2 and full == 2:
		_ring(at, 20.0, Color(1, 1, 1, 0.8))
	var feel := DataRegistry.get_def("weapon_feels", fact.get("arm", "")) if DataRegistry.has_def("weapon_feels", fact.get("arm", "")) else {}
	if feel.is_empty():
		return
	var color := Color(str(feel.color))
	match feel.shape:
		"onda":
			_ring(at, 24.0, color)
			_ring(at, 14.0, Color(color, 0.6))
		"pena":
			_bits(at, color, int(feel.amount), 20.0, 3.0)
		"farinha":
			_bits(at, color, int(feel.amount), 16.0, 3.0)
		_:
			_bits(at, color, int(feel.amount), 22.0)


## Raios pretos e vermelhos no ponto do impacto.
func _black_flash(fact: Dictionary) -> void:
	var at: Vector2 = fact.pos + Vector2(0, -8)
	var last: bool = fact.get("finish", false)
	var label := _text("GOLPE FINAL!" if last else "TAPA DA MULESTA!", fact.pos + Vector2(0, -26), Color.WHITE if last else BlackFlash.RED, 16)
	label.z_index = 7  # por cima do fundo escuro do golpe final
	label.add_theme_color_override("font_outline_color", BlackFlash.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	label.position.x = fact.pos.x - label.get_minimum_size().x / 2.0
	_ring(at, 34.0, BlackFlash.RED)
	if Settings.value("particles"):
		BlackFlash.burst(self, at, fact.get("dir", Vector2.ZERO))


## Rastro do golpe do jogador e o nome de quem fecha a sequência.
func _show_move(fact: Dictionary) -> void:
	if fact.name != "":
		_text(fact.name + "!", fact.pos + Vector2(0, -12), Color("ffcb54") if fact.level < 2 else Color("ff8a3c"))
	# A arma corpo a corpo já traz o próprio rastro; esta linha fica para as formas de poder.
	if WeaponArt.melee(_combat.weapon(fact.player)) and RacePowers.shape(_combat.player(fact.player)).is_empty():
		return
	if Settings.value("impact") < 2 or fact.weight < 1 or fact.arc <= 0.0 or get_child_count() > MAX_LOOSE:
		return
	var line := Line2D.new()
	line.width = 3.0 + 2.0 * fact.weight
	line.default_color = Color(1.0, 0.95, 0.8, 0.55)
	var taper := Curve.new()
	taper.add_point(Vector2(0, 0.1))
	taper.add_point(Vector2(1, 1))
	line.width_curve = taper
	var half := deg_to_rad(fact.arc) / 2.0
	for i in 17:
		line.add_point(Vector2.from_angle(fact.dir.angle() - half + half * 2.0 * i / 16.0) * fact.range * 0.85)
	line.position = fact.pos + Vector2(0, -5)
	add_child(line)
	var t := line.create_tween()
	t.tween_property(line, "modulate:a", 0.0, 0.18)
	t.tween_callback(line.queue_free)


## Dano numa criatura. Golpes quase juntos somam no mesmo número.
func _number(fact: Dictionary) -> void:
	if not Settings.value("damage_numbers"):
		return
	var id: String = fact.get("id", "")
	var last: Dictionary = _numbers.get(id, {})
	var sum: int = fact.amount
	var crit: bool = fact.crit
	if not last.is_empty() and _time - last.at < SUM_TIME and is_instance_valid(last.label):
		sum += last.sum
		crit = crit or last.crit
		last.label.queue_free()
	elif get_child_count() > MAX_LOOSE:
		return
	var color: Color = Color("ffcb54") if crit else DAMAGE_COLORS.get(fact.element, Color("d9b3ff"))
	var label := _text(CharacterRules.hearts_text(sum) + (" CRÍTICO!" if fact.crit else ("!" if crit else "")), fact.pos, color)
	_numbers[id] = {"label": label, "sum": sum, "at": _time, "crit": crit}


func _effect(texture: Texture2D, pos: Vector2) -> void:
	if not Settings.value("particles") or get_child_count() > MAX_LOOSE:
		return
	var s := Sprite2D.new()
	s.texture = texture
	s.hframes = 4
	s.position = pos + Vector2(0, -6)
	add_child(s)
	var t := s.create_tween()
	t.tween_property(s, "frame", 3, 0.3)
	t.tween_callback(s.queue_free)


## Fagulhas, poeira ou lascas que saltam de um ponto, para todo lado ou num cone.
func _bits(pos: Vector2, color: Color, amount: int, reach: float, size := 2.0, dir := Vector2.ZERO) -> void:
	if not Settings.value("particles") or get_child_count() > MAX_LOOSE:
		return
	for i in amount:
		var bit := ColorRect.new()
		bit.color = color
		bit.size = Vector2(size, size)
		bit.position = pos
		bit.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bit)
		var t := bit.create_tween().set_parallel()
		var angle := randf() * TAU if dir == Vector2.ZERO else dir.angle() + randf_range(-0.6, 0.6)
		t.tween_property(bit, "position", pos + Vector2.from_angle(angle) * reach * randf_range(0.5, 1.0), 0.3).set_ease(Tween.EASE_OUT)
		t.tween_property(bit, "modulate:a", 0.0, 0.3)
		t.chain().tween_callback(bit.queue_free)


## Mostra até onde a explosão da poção chegou.
func _ring(pos: Vector2, radius: float, color := Color("ffcb54")) -> void:
	if radius <= 0.0:
		return
	var ring := Line2D.new()
	ring.closed = true
	ring.width = 2.0
	ring.default_color = color
	for i in 32:
		ring.add_point(Vector2.from_angle(TAU * i / 32.0) * radius)
	ring.position = pos
	ring.scale = Vector2(0.2, 0.2)
	add_child(ring)
	var t := ring.create_tween()
	t.tween_property(ring, "scale", Vector2.ONE, 0.2)
	t.tween_property(ring, "modulate:a", 0.0, 0.25)
	t.tween_callback(ring.queue_free)


## Raio de uma habilidade: uma faixa larga com o miolo claro, que some depressa.
func _streak(points: Array, width: float, color: Color, core := Color.WHITE) -> void:
	for layer: Array in [[width, color], [maxf(1.0, width * 0.4), core]]:
		var line := Line2D.new()
		line.width = layer[0]
		line.default_color = layer[1]
		for i in points.size():
			var at: Vector2 = points[i] + Vector2(0, -6)
			if i > 0 and points.size() > 2:  # quebra no meio, como um raio
				line.add_point((line.points[-1] + at) / 2.0 + Vector2(5, -5))
			line.add_point(at)
		add_child(line)
		var t := line.create_tween()
		t.tween_property(line, "modulate:a", 0.0, 0.35)
		t.tween_callback(line.queue_free)


func _text(text: String, pos: Vector2, color: Color, size := 8) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color("1b1424"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size.x = 80
	l.position = pos + Vector2(-40, -28)
	add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "position:y", l.position.y - 12.0, 0.7)
	t.tween_callback(l.queue_free)
	return l
