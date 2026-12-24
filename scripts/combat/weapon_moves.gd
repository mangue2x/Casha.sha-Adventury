class_name WeaponMoves
extends RefCounted
## Módulo 06 — sequência de golpes, golpe carregado e esquiva perfeita. Cada
## família de arma tem os seus golpes em data/weapon_moves.json; os tempos e as
## forças ficam em balance.json, em `golpes`. Só o host muda estado; a tela lê
## `step`, `charge` e `focus_left` do jogador e os fatos "move" e "perfect".
## Soltar a carga na hora em que ela se completa, com arma corpo a corpo, dá o
## Tapa da Mulesta (o Flash Negro, nos nomes internos), para quem já aprendeu com a
## Vó Mulesta: é a missão LESSON, com um treino no boneco da vila.

const LESSON := "tapa_mulesta"
const DUMMY_RANGE := 26.0  # até onde se treina num boneco
const THROUGH := 16.0     # até onde a adaga sai do outro lado do alvo
const FAN := 14.0         # abertura mínima, em graus, de um disparo múltiplo

var _combat: GameModule
var _told: Array = []  # fatos do golpe solto, que esperam o próximo quadro


func _init(combat: GameModule) -> void:
	_combat = combat


static func blank() -> Dictionary:
	return {"step": 0, "charge": -1.0, "focus_left": 0.0, "focus_pct": 0.0, "focus_crit": 0.0, "perfect_rest": 0.0,
		"flash_due": false, "crit_due": false, "crit_wait": 0.0}


static func rules() -> Dictionary:
	return DataRegistry.get_def("balance", "golpes")


## Família da arma, ou {}. Uma arma citada pelo id vence a categoria dela.
static func family(w: Dictionary) -> Dictionary:
	if w.is_empty() or w.has("summon"):
		return {}
	var found := {}
	for f in DataRegistry.list_defs("weapon_moves"):
		if w.id in f.weapons:
			return f
		if w.category in f.categories:
			found = f
	return found


static func can_charge(w: Dictionary) -> bool:
	return family(w).has("charged")


## Nível da carga: 0 ainda é o golpe comum, 1 é parcial e 2 é completa.
static func charge_level(seconds: float) -> int:
	return rules().charge_s.filter(func(s: float) -> bool: return seconds >= s).size()


## Começo e fim, em segundos de carga, da hora certa de soltar. A Criança tem o
## dobro do tempo: a sobra fica no fim, depois que a carga se completa.
static func flash_window(pid := "") -> Array:
	var window: Array = rules().flash_s
	var more: float = 0.0 if pid == "" else ModuleRegistry.get_module("character").trait_of(pid, "flash_window_pct")
	return [float(window[0]), float(window[1]) + (float(window[1]) - float(window[0])) * more / 100.0]


## true se este é o momento e a arma do Tapa da Mulesta. Quem ainda não aprendeu não o solta.
static func in_flash(w: Dictionary, seconds: float, pid := "") -> bool:
	var window := flash_window(pid)
	return seconds >= float(window[0]) and seconds <= float(window[1]) and w.get("kind", "") == "corpo" and can_charge(w)


static func knows(pid: String) -> bool:
	return ModuleRegistry.get_module("quests").is_done(pid, LESSON)


## true se a Vó Mulesta espera o jogador acertar o tempo num boneco.
static func in_lesson(pid: String) -> bool:
	return ModuleRegistry.get_module("quests").current_step(pid, LESSON).get("kind", "") == "treinar"


## O anel que mostra a hora de soltar aparece para quem sabe e para quem treina.
static func sees_moment(pid: String) -> bool:
	return knows(pid) or in_lesson(pid)


## Pés do boneco de treino ao alcance, ou Vector2.INF.
static func dummy_near(map: VillageMap, from: Vector2) -> Vector2:
	for prop: Dictionary in map.props:
		var at := Vector2(prop.cell.x * VillageMap.TILE + 8, (prop.cell.y + prop.size.y) * VillageMap.TILE - 8)
		if prop.art == "boneco_treino" and from.distance_to(at) <= DUMMY_RANGE:
			return at
	return Vector2.INF


## Solta a carga no boneco: não machuca nem gasta nada, só confere o tempo.
func _practice(pid: String, p: Dictionary, held: float) -> void:
	var at := dummy_near(_world().map, _pos(pid))
	if at == Vector2.INF or charge_level(held) == 0:
		return
	var good := in_flash(_combat.weapon(pid), held, pid)
	p.attack_left = _combat.ATTACK_ANIM
	p.since_attack = 0.0
	p.attack_dir = _pos(pid).direction_to(at)
	_told.append({"type": "practice", "pos": at, "dir": p.attack_dir, "player": pid, "good": good})
	if good:
		ModuleRegistry.get_module("quests").practiced(pid, LESSON)
	else:
		_told.append({"type": "notice", "pos": _pos(pid), "amount": 0, "crit": false, "element": "",
			"text": "Cedo demais!" if held < float(rules().flash_s[0]) else "Passou da hora!"})


## Guarda para o próximo quadro os fatos criados por um pedido, de `before` em
## diante: o quadro começa limpando a lista, e a cena não os veria.
func keep(before: int) -> void:
	_told.append_array(_combat.events.slice(before))
	_combat.events.resize(before)


## Entrega os fatos dos golpes soltos desde o quadro anterior.
func tell() -> void:
	_combat.events.append_array(_told)
	_told.clear()


func tick(pid: String, p: Dictionary, dt: float) -> void:
	p.perfect_rest = maxf(0.0, p.perfect_rest - dt)
	p.focus_left = maxf(0.0, p.focus_left - dt)
	p.crit_wait = maxf(0.0, p.crit_wait - dt)
	if _world().is_dodging(pid):
		p.attack_left = 0.0  # a esquiva corta a recuperação do golpe, mas não a espera do próximo
		p.charge = -1.0
	if p.down:
		p.charge = -1.0
	elif p.charge >= 0.0:
		var before := charge_level(p.charge)
		p.charge = minf(p.charge + dt, 60.0)
		if charge_level(p.charge) > before:
			_combat.events.append({"type": "charge", "player": pid, "pos": _pos(pid), "level": charge_level(p.charge)})


## Enquanto carrega, o peso da arma segura o passo.
func speed_pct(pid: String) -> float:
	return -float(family(_combat.weapon(pid)).get("heft", 0.0)) if float(_combat.player(pid).get("charge", -1.0)) >= 0.0 else 0.0


## Começa, solta ou desiste da carga. Soltar ataca na força alcançada.
func on_charge(intent: Dictionary) -> Dictionary:
	var pid: String = intent.player_id
	var p: Dictionary = _combat.player(pid)
	if p.is_empty():
		return Intent.fail("not_in_world")
	if intent.payload.get("hold") == true:
		if p.down or _combat.domain.locked(pid):
			return Intent.fail("down")
		if _world().map.area == "vila" and (not in_lesson(pid) or dummy_near(_world().map, _pos(pid)) == Vector2.INF):
			return Intent.fail("not_here")
		if not can_charge(_combat.weapon(pid)) or (_world().map.area == "vila" and _combat.weapon(pid).kind != "corpo"):
			return Intent.fail("no_charge")
		if p.cooldown > 0.0 or _world().is_dodging(pid):
			return Intent.fail("cooldown")
		if p.charge < 0.0:
			p.charge = 0.0
		return Intent.ok()
	var held: float = p.charge
	p.charge = -1.0
	if held < 0.0 or p.down or intent.payload.get("cancel") == true:
		return Intent.ok()
	# O amigo solta pelo que vê na tela dele, que chega um pouco atrasada.
	var seen: Variant = intent.payload.get("held")
	if seen is float and absf(seen - held) <= float(rules().flash_lag_s):
		held = seen
	if _world().map.area == "vila":
		_practice(pid, p, held)
		return Intent.ok()
	var flash := knows(pid) and in_flash(_combat._striking_weapon(pid), held, pid)
	var level: int = rules().charge_s.size() if flash else charge_level(held)
	# O pedido chega entre dois quadros, e cada quadro começa limpando os fatos:
	# sem guardar os deste golpe, o número, o som e as faíscas não apareceriam.
	var before: int = _combat.events.size()
	_combat._attack(pid, _combat._pick_target(pid), level, flash)
	keep(before)
	return Intent.ok({"level": level, "flash": flash})


## Próximo golpe da sequência, ou o carregado. {} se a arma não tem família.
func next(pid: String, w: Dictionary, level: int) -> Dictionary:
	var f := family(w)
	var p: Dictionary = _combat.player(pid)
	if f.is_empty():
		return {}
	if level > 0 and f.has("charged"):
		p.step = 0
		var power: Dictionary = f.charged if level > 1 else f.get("half", {"name": "Golpe carregado", "damage": 1.0, "weight": 1})
		return power.merged({"damage": float(power.damage) * float(rules().charge_mult[level]), "level": level}, true)
	if f.steps.is_empty():
		return {"name": f.name, "damage": 1.0, "weight": 0, "kick": f.get("kick", 0)}
	# A sequência se perde ao parar de bater. A espera da arma não conta como parar.
	var late: bool = p.since_attack > float(w.interval) * 1.2 + float(rules().chain_s)
	p.step = 1 if late or p.step >= f.steps.size() else p.step + 1
	return f.steps[p.step - 1].merged({"index": p.step, "last": p.step == f.steps.size()})


## A arma com o que este golpe muda nela.
func shape(w: Dictionary, step: Dictionary) -> Dictionary:
	if step.is_empty():
		return w
	var out := {"weight": int(step.weight), "crit_pct": float(w.crit_pct) + float(step.get("crit", 0.0))}
	out["range"] = float(w.range) + float(step.get("range", 0.0))
	out["knockback"] = maxf(0.0, float(w.knockback) + float(step.get("knockback", 0.0)))
	if w.kind == "corpo":
		out["arc"] = clampf(float(w.arc) + float(step.get("arc", 0.0)), minf(24.0, float(w.arc)), 360.0)
		if float(step.get("pull", 0.0)) > 0.0:
			out["pull"] = maxf(float(w.get("pull", 0.0)), float(step.pull))
	else:
		out["speed"] = float(w.speed) * float(step.get("shot_speed", 1.0))
		out["area"] = maxf(float(w.area), float(step.get("area", 0.0)))
		if step.has("shots"):
			out["pellets"] = int(w.pellets) * (1 + int(step.shots))
			out["spread"] = maxf(FAN, float(w.spread))
	if step.has("stun"):
		out["stun_chance"] = 100
		out["stun_s"] = maxf(float(step.stun), float(w.get("stun_s", 0.0)))
		out["stun_text"] = w.get("stun_text", "Atordoou!")
	var shaped := w.merged(out, true)
	if step.get("sweep", false):
		shaped.erase("pierce")
	return shaped


## O corpo acompanha o golpe: avança, ou atravessa o alvo com a adaga.
func move_body(pid: String, target: Dictionary, step: Dictionary, dir: Vector2) -> void:
	var through: bool = step.get("through", false)
	var length := THROUGH if through else float(step.get("lunge", 0.0))
	if not target.is_empty():
		var gap: float = _pos(pid).distance_to(target.pos)
		length = gap + THROUGH if through else minf(length, gap - _combat._radius(target) - _combat.PLAYER_RADIUS)
	if length <= 0.0 or _world().map.area == "vila":
		return
	if through:
		_combat.player(pid).grace = maxf(_combat.player(pid).grace, 0.15)
	_world().shove(pid, dir * length)
	_combat.events.append({"type": "dust", "pos": _pos(pid)})


# --- Tapa da Mulesta


## Com tão pouca vida, o Tapa da Mulesta derrota de vez.
static func can_finish(e: Dictionary) -> bool:
	var pct := float(rules().flash_finish_boss_pct if _is_boss(e) else rules().flash_finish_pct)
	return e.hp > 0 and e.hp * 100.0 <= e.max_hp * pct


static func _is_boss(e: Dictionary) -> bool:
	return e.def.behavior == "chefe" and e.fades <= 0.0


## O golpe acertou esta criatura: defesa menor, passo lento e nenhum ataque por um
## tempo, e ela voa para trás a partir de `from`. Quem bateu recupera Alcoolismo e
## as esperas, uma vez por golpe.
func flash_hit(pid: String, p: Dictionary, e: Dictionary, from: Vector2, dir: Vector2, finish: bool) -> void:
	if p.flash_due:
		p.flash_due = false
		_combat.gain_alcoholism(pid, p.max_alcoholism * float(rules().flash_alcoholism_pct) / 100.0)
		p.tech_rest = 0.0
		p.power_rest = 0.0
		p.skill_rest = 0.0
		_combat.held(pid).erase("rest")
		_combat.domain.end_rest(pid)
	if e.state == _combat.State.DEFEATED:
		if finish:
			var boss := _is_boss(e)
			var show := float(rules().flash_finish_boss_s if boss else rules().flash_finish_s)
			p.grace = maxf(p.grace, show)  # ninguém apanha olhando a própria animação
			_combat.events.append({"type": "finish", "id": e.id, "pos": e.pos, "player": pid, "dir": dir, "boss": boss, "time": show})
		return
	var time := float(rules().flash_time_s)
	e.flash = time
	e.slow = maxf(e.slow, time)
	e.blind = maxf(e.blind, float(rules().flash_boss_s) if e.def.behavior == "chefe" else time)
	if e.state in [_combat.State.PREPARE, _combat.State.ATTACK, _combat.State.BLOCK]:
		_combat.brain.coordinator.release(e)
		_combat._set_state(e, _combat.State.CHASE)
	# Um quadrado para trás, até para chefes; `slide` para na parede, na caixa e na água.
	# Uma arma que já empurra mais do que isso continua empurrando mais.
	var goal: Vector2 = _world().slide(from, dir * float(rules().flash_push))
	if from.distance_to(goal) > from.distance_to(e.pos):
		e.pos = goal


# --- Crítico que chama o Poder de Raça


## Um crítico encurta a espera do Poder de Raça de quem tem essa vantagem. Vale
## uma vez por ataque, por mais que ele acerte, e com um intervalo mínimo: arma
## rápida ou de área não deixa o poder sempre pronto.
func crit_hit(pid: String, p: Dictionary) -> void:
	var seconds: float = _character().trait_of(pid, "crit_rest_s")
	if seconds <= 0.0 or not p.crit_due or p.crit_wait > 0.0 or p.power_rest <= 0.0:
		return
	p.crit_due = false
	p.crit_wait = float(rules().crit_rest_wait_s)
	_combat._powers.shorten_rest(p, seconds)


# --- Esquiva perfeita


## Um golpe chegou durante a esquiva. true se ela foi perfeita.
func dodged(pid: String) -> bool:
	var p: Dictionary = _combat.player(pid)
	var since: float = _world().DODGE_TIME - float(_world().actor(pid).dodge_left)
	if p.perfect_rest > float(rules().perfect_rest_s) - 0.3:
		return true  # o mesmo golpe, no quadro seguinte
	if p.perfect_rest > 0.0 or since > float(rules().perfect_s):
		return false
	p.perfect_rest = float(rules().perfect_rest_s)
	p.focus_left = float(rules().focus_s)  # renova, nunca soma
	_combat.chronicle.add(pid, "perfects")
	p.focus_pct = float(rules().focus_pct) + _combat.paths.sum(pid, "focus_pct")
	p.focus_crit = 0.0
	var reply: Dictionary = CombatClasses.def(_combat.classes.current(pid)).get("dodge", {})
	_combat.events.append({"type": "perfect", "player": pid, "pos": _pos(pid), "amount": 0, "crit": false, "element": "",
		"text": reply.get("name", "")})
	_answer(pid, p, reply.get("kind", ""))
	_combat.paths.trigger(pid, "perfect")
	return true


## Bônus da esquiva perfeita: [arma, multiplicador]. Vale para um ataque só.
func spend_focus(p: Dictionary, w: Dictionary) -> Array:
	if p.focus_left <= 0.0:
		return [w, 1.0]
	p.focus_left = 0.0
	return [w.merged({"crit_pct": float(w.crit_pct) + p.focus_crit}, true), 1.0 + p.focus_pct / 100.0]


## O que cada classe ganha além do bônus de dano.
func _answer(pid: String, p: Dictionary, kind: String) -> void:
	match kind:
		"rapido":
			p.cooldown = 0.0
		"forca":
			p.focus_pct = float(rules().force_pct)
		"precisao":
			p.focus_crit = float(rules().precise_crit)
		"escudo":
			_combat.gain_shield(pid, float(rules().shield_points))
		"recarga":
			p.tech_rest = maxf(0.0, p.tech_rest - float(rules().recharge_s))
			p.power_rest = maxf(0.0, p.power_rest - float(rules().recharge_s))
		"corte":
			var foe: String = _combat.nearest_enemy(_pos(pid), float(rules().answer_radius))
			if foe != "":
				_reply_hit(pid, _combat.enemies[foe])
		"pulso":
			var radius := float(rules().pulse_radius)
			_combat.events.append({"type": "slam", "pos": _pos(pid), "amount": 0, "crit": false, "element": "luz", "radius": radius})
			for e: Dictionary in _combat.enemies.values():
				if e.state != _combat.State.DEFEATED and _pos(pid).distance_to(e.pos) <= radius and _world().map.has_sight(_pos(pid), e.pos):
					_reply_hit(pid, e)


func _reply_hit(pid: String, e: Dictionary) -> void:
	var w: Dictionary = _combat.weapon(pid)
	_combat.strike(e, pid, {"raw": _combat.raw_damage(pid, w) * float(rules().answer_part), "crit": false, "element": "",
		"push": _pos(pid).direction_to(e.pos) * 8.0, "stun": 0.0, "category": w.category, "weight": 1})


static func problems() -> PackedStringArray:
	var out := PackedStringArray()
	for f in DataRegistry.list_defs("weapon_moves"):
		for step: Dictionary in f.steps + [f.get("charged", {"damage": 1.0, "weight": 0, "name": "-"})]:
			if float(step.get("damage", 0.0)) <= 0.0 or int(step.get("weight", -1)) not in [0, 1, 2] or str(step.get("name", "")) == "":
				out.append("golpe inválido na família %s" % f.id)
		for id: String in f.weapons:
			if not DataRegistry.has_def("weapons", id):
				out.append("família %s cita a arma %s, que não existe" % [f.id, id])
	for w in DataRegistry.list_defs("weapons"):
		if not w.has("summon") and family(w).is_empty():
			out.append("arma %s sem família de golpes" % w.id)
	for feel in DataRegistry.list_defs("weapon_feels"):
		if not DataRegistry.has_def("weapons", feel.id):
			out.append("jeito próprio de uma arma que não existe: %s" % feel.id)
	return out


func _pos(pid: String) -> Vector2:
	return _world().actor(pid).position


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")
