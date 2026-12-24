import sys, json, shutil
SP=sys.argv[1]
exec(open(SP+'/wire1.py',encoding='utf8').read().split("C = '")[0])
shutil.copy(SP+'/coop_goals.gd','scripts/combat/coop_goals.gd')
G='scripts/combat/room_goals.gd'
sub(G,[
('var _module: GameModule\n\n\nfunc _init(module: GameModule) -> void:\n	_module = module\n',
 'var coop: CoopGoals\nvar _module: GameModule\n\n\nfunc _init(module: GameModule) -> void:\n	_module = module\n	coop = CoopGoals.new(self, module)\n'),
('			_marks("portal", far.slice(0, 1))\n','			_marks("portal", far.slice(0, 1))\n		_:\n			coop.start(def.id, p, entry)\n'),
('			_crack_floor(float(p.every_s), float(p.warn_s), dt)\n			if _spent():\n				_finish()\n','			_crack_floor(float(p.every_s), float(p.warn_s), dt)\n			if _spent():\n				_finish()\n		_:\n			coop.tick(now.def.id, p, dt)\n'),
('''		now.next = float(p.wave_s)
		var missing := mini(2, _module.room_amount(int(p.alive)) - alive)
		if missing > 0:
			_module._fill_room(now.room, missing, now.level, now.types)
''','''		now.next = float(p.wave_s)
		reinforce(int(p.alive))


## Reforço de até duas criaturas, até completar as que cabem.
func reinforce(limit: int) -> void:
	var missing := mini(2, _module.room_amount(limit) - _alive().size())
	if missing > 0:
		_module._fill_room(now.room, missing, now.level, now.types)
'''),
('float(now.def.coins) * _module.difficulty().coins','float(now.def.coins) * float(now.get("bonus", 1.0)) * _module.difficulty().coins'),
])
C='scripts/combat/combat_module.gd'
sub(C,[
('	run.hurt(pid, minf(p.hp, left - blocked))\n','	run.hurt(pid, minf(p.hp, left - blocked))\n	goals.coop.hurt(pid)\n'),
('perks.taken_mult(pid)\n','perks.taken_mult(pid) * goals.coop.taken_mult()\n'),
('(perks.damage_pct(pid) + domain.bonus(pid)) / 100.0','(perks.damage_pct(pid) + domain.bonus(pid) + goals.coop.damage_pct()) / 100.0'),
('		+ moves.speed_pct(pid) + (SNARE_PCT','		+ moves.speed_pct(pid) + goals.coop.speed_pct(pid) + (SNARE_PCT'),
])
sub('scripts/combat/combat_director.gd',[('	var cost: float = o.distance\n','	var cost: float = o.distance - _module.goals.coop.lure(o.id)\n')])
sub('scripts/combat/wave_manager.gd',[('"escuridao", "instavel"]','"escuridao", "instavel", "selos", "correntes", "pacto"]')])
sub('scripts/combat/room_challenge.gd',[('const SURVIVE_S := 40.0','const SURVIVE_S := 45.0')])
# dados
s=open('data/room_goals.json',encoding='utf8',newline='').read(); nl='\r\n' if '\r\n' in s else '\n'
a='"params": {"every_s": 1.3, "warn_s": 1.0}}'; assert s.count(a)==1
rows=['{"id": "selos", "name": "Dois selos", "text": "Acendam os dois selos juntos!", "floor": 1, "weight": 2, "crowd": 0.7, "coins": 10, "params": {"hold_s": 1.6, "linger_s": 4.0}}',
'{"id": "travessia", "name": "Travessia", "text": "Leve o cristal até o pedestal!", "floor": 2, "weight": 2, "crowd": 0.8, "coins": 12, "params": {"hits": 6, "slow_pct": 25, "lure": 70, "wave_s": 8, "alive": 4}}',
'{"id": "espelhos", "name": "Sala dos espelhos", "text": "Derrote os reflexos!", "floor": 2, "weight": 2, "crowd": 0.0, "coins": 12, "params": {}}',
'{"id": "correntes", "name": "Correntes", "text": "Fiquem perto: a corrente aperta!", "floor": 2, "weight": 2, "crowd": 0.8, "coins": 10, "params": {"reach": 88, "post_reach": 104, "hurt_s": 1.8, "damage": 1, "damage_pct": 15}}',
'{"id": "pacto", "name": "Altar do pacto", "text": "Todos no altar aceitam o pacto!", "floor": 1, "weight": 2, "crowd": 1.0, "coins": 6, "params": {"time_s": 20, "hold_s": 2.0, "taken_pct": 25, "prize": 4}}']
s=s.replace(a,a+''.join(','+nl+'    '+r for r in rows)); json.loads(s)
s=s.replace('Todos se resolvem com um jogador só.','Todos se resolvem com um jogador só. selos, travessia, espelhos, correntes e pacto são de CoopGoals: em dupla pedem os dois, e sozinho se adaptam.')
open('data/room_goals.json','w',encoding='utf8',newline='').write(s)
s=open('data/enemies.json',encoding='utf8',newline='').read(); nl='\r\n' if '\r\n' in s else '\n'
i=s.rindex(']')
row='{"id": "reflexo", "name": "Reflexo", "sprite": "lobo", "behavior": "investida", "hp": 30, "damage": 1, "speed": 46, "sight": 260, "reach": 58, "dash_speed": 200, "dash_time": 0.3, "windup": 0.6, "cooldown": 1.5, "xp": 45, "element": "sombra", "weakness": "luz", "areas": []}'
s=s[:i].rstrip()+','+nl+'    '+row+nl+'  '+s[i:]; json.loads(s); open('data/enemies.json','w',encoding='utf8',newline='').write(s)
# tela
sub('scripts/ui/room_goal_bar.gd',[('''		"cacada":
			return "Derrote o alvo"
''','''		"cacada":
			return "Derrote o alvo"
		"selos":
			return "%d de 2 acesos" % view.count if view.count < view.total else "Derrote quem sobrou"
		"travessia":
			if view.marks[0].part <= 0.0:
				return "Derrote quem sobrou"
			return "Ao pedestal! Cristal %d%%" % roundi(view.marks[0].part * 100.0) if view.count > 0 else "Pegue o cristal"
		"espelhos":
			return "%d de %d derrotados" % [view.count, view.total]
		"correntes":
			if view.marks.is_empty() or view.marks[0].part > 0.0:
				return "Aperta! Cheguem perto" if view.marks.size() > 1 and view.marks[0].on else "Aperta! Volte ao poste"
			return "Ligados: mais dano" if view.marks[0].on else "Preso ao poste"
		"pacto":
			if view.marks.is_empty():
				return "Sem pacto: lutem"
			return "Pacto feito!" if view.marks[0].on else "Dano +25%%, prêmio x4: %d s" % ceili(view.left)
''')])
sub('scripts/ui/room_goal_view.gd',[
('''			"jaula":
				if not m.on:
					var folk''','''			"selo":
				_seal(m)
			"pedestal":
				_block(m.pos, Color("6d5a86"), LIFE if m.on else Color(LIFE, 0.35 + 0.2 * sin(_time * 4.0)))
			"fardo":
				if m.part > 0.0:
					var held: bool = view.count > 0
					_piece("cristal", m.pos + Vector2(0, -20 if held else (-8 if m.on else 0)), int(_time * 6.0) % FRAMES, Color(1.0, 0.5 + 0.5 * m.part, 0.5 + 0.5 * m.part))
			"pacto":
				_block(m.pos, Color("7a2a3a"), Color("ff6b5a") if m.on else Color(Color("ff6b5a"), 0.5 + 0.3 * sin(_time * 5.0)))
			"elo":
				if i == 0 and not m.on:
					_block(m.pos, Color("5e5970"), GOLD)
				if i + 1 < view.marks.size():
					_chain(m.pos, view.marks[i + 1].pos, m.part)
			"jaula":
				if not m.on:
					var folk'''),
('''## Placa de chão. Acende na vez dela''','''## Selo no chão: dois anéis e quatro runas, que acendem em volta conforme enche.
func _seal(m: Dictionary) -> void:
	var tone := LIFE if m.on else Color("8f7fb8")
	for ring: float in [RoomGoals.TOUCH - 4.0, 13.0]:
		_ground.draw_arc(m.pos, ring, 0.0, TAU, 28, DARK, 4.0)
		_ground.draw_arc(m.pos, ring, 0.0, TAU, 28, tone, 2.0)
	for k in 4:
		var at: Vector2 = (m.pos + Vector2.from_angle(k * PI / 2.0 - PI / 4.0) * 7.0).round()
		var lit: bool = m.part * 4.0 > k
		_ground.draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color.WHITE if lit else DARK)


## Bloco de pedra com um brilho em cima: pedestal, altar do pacto e poste.
func _block(at: Vector2, stone: Color, glow: Color) -> void:
	at = at.round()
	_ground.draw_rect(Rect2(at + Vector2(-10, -11), Vector2(20, 15)), DARK)
	_ground.draw_rect(Rect2(at + Vector2(-9, -10), Vector2(18, 5)), stone.lightened(0.25))
	_ground.draw_rect(Rect2(at + Vector2(-8, -5), Vector2(16, 8)), stone)
	_ground.draw_rect(Rect2(at + Vector2(-8, 1), Vector2(16, 2)), stone.darkened(0.3))
	_ground.draw_rect(Rect2(at + Vector2(-4, -9), Vector2(8, 3)), glow)


## Corrente de elos quadrados. Fica vermelha quando aperta.
func _chain(from: Vector2, to: Vector2, strain: float) -> void:
	var steps := maxi(1, int(from.distance_to(to) / 6.0))
	var tone := Color("b9b3cf").lerp(Color("ff5a4a"), strain)
	for k in range(1, steps):
		var sag := sin(PI * k / steps) * 5.0 * (1.0 - strain)
		var at := (from.lerp(to, float(k) / steps) + Vector2(0, sag)).round()
		var size := Vector2(5, 3) if k % 2 == 0 else Vector2(3, 5)
		_ground.draw_rect(Rect2(at - size / 2.0 - Vector2.ONE, size + Vector2(2, 2)), DARK)
		_ground.draw_rect(Rect2(at - size / 2.0, size), tone)


## Placa de chão. Acende na vez dela'''),
('''			"jaula", "alavanca", "tocha", "portal":
				if not m.on:''','''			"fardo":
				if m.part > 0.0 and not m.on:
					var life := Rect2(m.pos + Vector2(-16, -46), Vector2(32, 5))
					draw_rect(life, DARK)
					draw_rect(Rect2(life.position + Vector2.ONE, Vector2(30.0 * m.part, 3)), LIFE)
			"pedestal":
				if not m.on:
					draw_arc(m.pos, RoomGoals.TOUCH, 0.0, TAU, 28, Color(LIFE, 0.35 + 0.2 * sin(_time * 4.0)), 2.0)
			"jaula", "alavanca", "tocha", "portal", "pacto":
				if not m.on:'''),
])
V='scripts/ui/combat_view.gd'
sub(V,[
('func _pose_creature(body: Sprite2D, e: Dictionary) -> void:\n','''func _pose_creature(body: Sprite2D, e: Dictionary) -> void:
	if body.has_meta("reflexo"):
		body.position = e.pos
		var walk: bool = e.state not in [_combat.State.IDLE, _combat.State.STUNNED, _combat.State.RECOVERY, _combat.State.PREPARE]
		var row := CharacterSpriteBuilder.DIRECTIONS.find(CharacterSpriteBuilder.direction_from_vector(e.dir))
		body.frame = row * 6 + (2 + int(_time * 8.0) % 4 if walk else int(_time * 2.0) % 2)
		return
'''),
('''	else:
		var creature := Sprite2D.new()
''','''	elif str(e.get("mood", "")).begins_with(CoopGoals.MIRROR_MOOD):
		body = _new_mirror(str(e.mood).trim_prefix(CoopGoals.MIRROR_MOOD))
		tall = 20
	else:
		var creature := Sprite2D.new()
'''),
('func _draw_shots() -> void:\n','''## Cópia de um jogador na Sala dos espelhos: o mesmo corpo, em tom de vidro escuro.
func _new_mirror(pid: String) -> Sprite2D:
	var copy := Sprite2D.new()
	var sheet: Dictionary = ModuleRegistry.get_module("character").sheet(pid)
	copy.texture = CharacterComposer.base_sheet(sheet.identity)
	copy.hframes = 6
	copy.vframes = 4
	copy.offset = Vector2(0, -5)
	copy.self_modulate = Color(0.55, 0.6, 1.0)
	copy.set_meta("reflexo", true)
	return copy


func _draw_shots() -> void:
'''),
])
# símbolos
shutil.copy(SP+'/simbolos_grupo.gd','tools/sprites/simbolos_grupo.gd')
# testes
T='tests/unit/test_room_goals.gd'
sub(T,[
('''			"cristal", "invasao", "instavel":
				_wipe()
''','''			"cristal", "invasao", "instavel", "espelhos", "correntes":
				_wipe()
			"travessia":
				_put(marks[1 if _goals().view.count > 0 else 0].pos)
'''),
('"escuridao", "fuga"]:\n		_open(goal)\n','"escuridao", "fuga", "selos", "travessia"]:\n		_open(goal)\n'),
])
s=open(T,encoding='utf8',newline='').read(); nl='\r\n' if '\r\n' in s else '\n'
s=s.rstrip()+nl+nl+nl+open(SP+'/test_coop.txt',encoding='utf8').read().replace('\r\n','\n').replace('\n',nl)
open(T,'w',encoding='utf8',newline='').write(s)
