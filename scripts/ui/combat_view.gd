class_name CombatView
extends Node2D
## Módulo 09 — desenha criaturas, projéteis, números de dano e efeitos.
## Só lê o módulo de combate; não decide nada.

const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const EFFECTS := "res://assets/effects/%s.png"
## Elementos sem efeito próprio usam o mais parecido.
const EFFECT_ALIAS := {"": "impacto", "vento": "ar", "som": "ar", "metal": "impacto", "luz_primordial": "luz"}

## Nó com ordenação por profundidade onde ficam os corpos das criaturas.
var bodies: Node2D
## Nó entre o chão e os corpos, onde ficam as runas.
var ground: Node2D:
	set(value):
		ground = value
		ground.draw.connect(_draw_ground)

var _combat: GameModule = ModuleRegistry.get_module("combat")
var _world: GameModule = ModuleRegistry.get_module("world")
var _alchemy: GameModule = ModuleRegistry.get_module("alchemy")
var _nodes: Dictionary = {}
var _shot_nodes: Array[Sprite2D] = []
var _time := 0.0


func refresh(delta: float) -> void:
	_time += delta
	for eid: String in _nodes:
		_nodes[eid].visible = false  # quem saiu do alcance da rede some até voltar
	for e: Dictionary in _combat.enemies.values():
		_draw_enemy(e)
	_draw_shots()
	queue_redraw()
	ground.queue_redraw()
	for fact: Dictionary in _combat.events:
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


## Poderes ativos e o círculo de aviso da pancada do chefe, que enche até o golpe.
func _draw() -> void:
	for pid: String in _world.player_ids():
		var p: Dictionary = _combat.player(pid)
		if p.get("power", "") != "":
			PowerArt.draw(self, p, _world.actor(pid).position, _time, _world.actor(p.copied_from).get("position", Vector2.INF))
	for t: Dictionary in _combat.specs.turrets:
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
		if e.state == _combat.State.PREPARE and e.attack == "pancada":
			var radius := float(e.def.slam_radius)
			var filled := 1.0 - clampf(e.timer / float(e.def.windup), 0.0, 1.0)
			draw_circle(e.pos, radius * filled, Color(0.9, 0.25, 0.2, 0.25))
			draw_arc(e.pos, radius, 0.0, TAU, 40, Color(1.0, 0.4, 0.3, 0.9), 2.0)


func _draw_enemy(e: Dictionary) -> void:
	if not _nodes.has(e.id):
		_nodes[e.id] = _new_enemy(e)
	var body: Sprite2D = _nodes[e.id]
	var state: int = e.state
	body.visible = state != _combat.State.DEFEATED and e.hen <= 0.0
	body.position = e.pos
	if absf(e.dir.x) > 0.1:
		body.flip_h = e.dir.x < 0.0
	var attacking: bool = state == _combat.State.ATTACK
	var still: bool = state in [_combat.State.IDLE, _combat.State.STUNNED]
	body.frame = 4 + int(_time * 10) % 3 if attacking else (0 if still else int(_time * 8) % 4)
	# O aviso de ataque pisca em laranja antes do golpe.
	body.modulate = Color.WHITE
	if state == _combat.State.PREPARE and int(_time * 12) % 2 == 0:
		body.modulate = Color(1.8, 0.9, 0.5)
	elif state == _combat.State.STUNNED:
		body.modulate = Color(0.7, 0.7, 1.0)
	elif e.slow > 0.0:
		body.modulate = Color(0.6, 0.9, 1.3)
	var bar: ColorRect = body.get_child(0)
	bar.visible = e.hp < e.max_hp
	(bar.get_child(0) as ColorRect).size.x = 14.0 * e.hp / e.max_hp


func _new_enemy(e: Dictionary) -> Sprite2D:
	var body := Sprite2D.new()
	body.texture = load("res://assets/creatures/%s.png" % e.def.sprite)
	body.hframes = 7
	var tall := body.texture.get_height()
	body.offset = Vector2(0, 3 - tall / 2.0)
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
		if shot.owner == "":
			node.texture = effect_texture(shot.element)
			node.hframes = 4
			node.rotation = 0.0
			node.frame = 1 + int(_time * 10) % 2
		else:
			node.texture = WeaponArt.texture("projeteis", shot.weapon)
			node.hframes = maxi(1, int(node.texture.get_width() / float(node.texture.get_height())))
			node.frame = int(_time * 16) % node.hframes
			# O tiro nasce no jogador, mas só aparece depois da ponta da arma.
			node.visible = shot.flown >= float(shot.weapon.muzzle)


static func effect_texture(element: String) -> Texture2D:
	return load(EFFECTS % EFFECT_ALIAS.get(element, element))


func _show_fact(fact: Dictionary) -> void:
	match fact.type:
		"hit":
			_effect(effect_texture(fact.element), fact.pos)
			_text(CharacterRules.hearts_text(fact.amount) + ("!" if fact.crit else ""), fact.pos, Color("ffcb54") if fact.crit else Color.WHITE)
		"hurt":
			_effect(effect_texture(fact.element), fact.pos)
			_text("-" + CharacterRules.hearts_text(fact.amount), fact.pos, Color("ff6b6b"))
		"drink":
			_effect(effect_texture(fact.element), fact.pos)
			_ring(fact.pos, fact.radius)
		"slam":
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
		"notice":
			_text(fact.text, fact.pos + Vector2(0, -16), Color("ffcb54"))
		"loot":
			_text("+%d %s" % [fact.amount, _alchemy.item_def(fact.item).get("name", fact.item)],
				fact.pos + Vector2(0, -10), Color("9ce6d1"))
		"block":
			_text("Bloqueou!", fact.pos, Color("6fb7ee"))
		"immune":
			_text("Nem doeu!", fact.pos, Color("b98cff"))
		"dodge":
			_text("Esquivou!", fact.pos, Color("9ce6d1"))
		"alert":
			_text("!", fact.pos, Color("ffcb54"))
		"defeat":
			_effect(load(EFFECTS % "fumaca"), fact.pos)
		"level":
			_effect(load(EFFECTS % "brilho_item"), fact.pos)
			_text("Subiu de nível!", fact.pos + Vector2(0, -10), Color("ffcb54"))


func _effect(texture: Texture2D, pos: Vector2) -> void:
	if not Settings.value("particles"):
		return
	var s := Sprite2D.new()
	s.texture = texture
	s.hframes = 4
	s.position = pos + Vector2(0, -6)
	add_child(s)
	var t := s.create_tween()
	t.tween_property(s, "frame", 3, 0.3)
	t.tween_callback(s.queue_free)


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
func _streak(points: Array, width: float, color: Color) -> void:
	for layer: Array in [[width, color], [maxf(1.0, width * 0.4), Color.WHITE]]:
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


func _text(text: String, pos: Vector2, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color("1b1424"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size.x = 80
	l.position = pos + Vector2(-40, -28)
	add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "position:y", l.position.y - 12.0, 0.7)
	t.tween_callback(l.queue_free)
