class_name WeaponTricks
extends RefCounted
## Módulo 06 — efeitos próprios das armas, ligados por campos de
## data/weapons.json: tiros que voltam, quicam ou perseguem, choque em cadeia,
## lentidão, prisão, atração e invocações. Roda só no host; a cena lê `allies`.

const BOUNCE_REACH := 90.0
const CHAIN_REACH := 70.0
const CHAIN_STRENGTH := 0.6
const BURST_GAP := 0.07
const HAND_GAP := 4.0
const WEAK_TIME := 2.0
## Brilho da arma acordada pela bebida, conforme o elemento dela.
const AWAKE_GLOW := {"fogo": "efeito_calor", "terra": "efeito_calor", "agua": "efeito_geada", "gelo": "efeito_geada",
	"natureza": "efeito_brisa", "vento": "efeito_brisa", "sombra": "efeito_penumbra", "luz": "efeito_halo",
	"eletricidade": "efeito_estatica", "metal": "efeito_estatica"}
const CATCH := 10.0          # distância em que o dono pega a arma de volta
const FOLLOW := Vector2(-20, -10)

## Invocações das armas: {weapon, owner, pos, left, beat}.
var allies: Array = []

var _combat: GameModule


func _init(combat: GameModule) -> void:
	_combat = combat


func reset() -> void:
	allies.clear()


# --- Disparo


## Dispara a arma: um tiro, um leque, uma rajada ou uma invocação.
func fire(pid: String, w: Dictionary, pos: Vector2, dir: Vector2, element: String, strength: float) -> void:
	if w.has("summon"):
		_summon(pid, w, pos, dir, element, strength)
		return
	var p: Dictionary = _combat.player(pid)
	if w.get("alternate", false):
		p.hand = -p.hand
		pos += dir.orthogonal() * HAND_GAP * p.hand
	var pellets := int(w.pellets)
	var spread := deg_to_rad(float(w.spread))
	for turn in int(w.get("burst", 1)):
		for i in pellets:
			# Um disparo só oscila dentro da abertura; vários formam um leque.
			var angle: float = _combat.rng.randf_range(-0.5, 0.5) * spread if pellets == 1 else (float(i) / (pellets - 1) - 0.5) * spread
			_combat.shoot(pid, w, pos, dir.rotated(angle), element, strength, turn * BURST_GAP)


## Antes de andar: espera da rajada, perseguição e caminho de volta. Retorna
## "voa", "espera" (ainda não saiu) ou "fim" (voltou para a mão).
func steer(s: Dictionary, dt: float) -> String:
	if s.owner == "" or not s.has("wait"):
		return "voa"
	if s.wait > 0.0:
		s.wait -= dt
		return "espera"
	if s.back:
		var home: Vector2 = _world().actor(s.owner).get("position", Vector2.INF)
		if home == Vector2.INF or s.pos.distance_to(home) <= CATCH:
			return "fim"
		s.vel = s.pos.direction_to(home) * float(s.weapon.speed) * 1.2
		s.left = 100.0
		return "voa"
	if s.weapon.has("homing"):
		var target: String = _combat.nearest_enemy(s.pos, BOUNCE_REACH)
		if target != "":
			var turn := deg_to_rad(float(s.weapon.homing)) * dt
			var away: float = s.vel.angle_to(s.pos.direction_to(_combat.enemies[target].pos))
			s.vel = s.vel.rotated(clampf(away, -turn, turn))
	return "voa"


## O tiro acabou o alcance ou bateu na parede. true se ele continua.
func outlive(s: Dictionary, motion: Vector2) -> bool:
	if s.get("back", false):
		return true  # na volta, passa por cima de tudo
	if s.owner == "" or not s.has("wait"):
		return false
	if s.weapon.get("returns", false):
		s.back = true
		s.struck.clear()  # quem já apanhou na ida apanha na volta
		return true
	if s.left <= 0.0 or s.bounces <= 0:
		return false
	s.bounces -= 1
	s.pos -= motion
	var side: bool = _combat._map.has_sight(s.pos + Vector2(motion.x, 0), s.pos + Vector2(motion.x, 0))
	s.vel = Vector2(s.vel.x, -s.vel.y) if side else Vector2(-s.vel.x, s.vel.y)
	return true


## Depois de acertar uma criatura. true se o tiro segue voando.
func after_hit(s: Dictionary, e: Dictionary) -> bool:
	if not s.has("wait"):
		return false
	s.struck[e.id] = true
	if s.weapon.has("pull"):
		pull(e.pos, float(s.weapon.pull), e.id)
	if s.weapon.has("chain"):
		_chain(s, e)
	if s.weapon.get("returns", false):
		return true
	if s.bounces <= 0:
		return false
	var next := _another(e.pos, BOUNCE_REACH, s.struck)
	if next.is_empty():
		return false
	s.bounces -= 1
	s.vel = e.pos.direction_to(next.pos) * float(s.weapon.speed)
	s.left = maxf(s.left, BOUNCE_REACH + 20.0)
	return true


func _chain(s: Dictionary, from: Dictionary) -> void:
	var points: Array = [from.pos]
	for i in int(s.weapon.chain):
		var next := _another(points[-1], CHAIN_REACH, s.struck)
		if next.is_empty():
			break
		s.struck[next.id] = true
		points.append(next.pos)
		_combat._hit_enemy(next, s.owner, s.weapon, Vector2.ZERO, s.strength * CHAIN_STRENGTH)
	if points.size() > 1:
		_combat.events.append({"type": "arc", "pos": from.pos, "amount": 0, "crit": false, "element": s.element, "points": points})


func _another(pos: Vector2, reach: float, struck: Dictionary) -> Dictionary:
	var best := {}
	for e: Dictionary in _combat.enemies.values():
		var distance := pos.distance_to(e.pos)
		if e.state != _combat.State.DEFEATED and not struck.has(e.id) and distance <= reach and _combat._map.has_sight(pos, e.pos):
			best = e
			reach = distance
	return best


# --- Efeitos no alvo


## Arma de uma bebida: com ela fazendo efeito, os traços melhoram e a lâmina brilha.
func wake(pid: String, w: Dictionary) -> Dictionary:
	if not w.has("drink") or not _combat._alchemy().is_under(pid, w.drink):
		return w
	var out: Dictionary = w.merged(w.drink_mods, true)
	out["awake"] = true
	out["look"] = w.get("look", {}).merged({"efeito": AWAKE_GLOW.get(w.element, "efeito_halo")}, true)
	return out


## Um golpe corpo a corpo pegou em alguém: faísca, espuma e os goles da arma.
func landed(pid: String, w: Dictionary, struck: Array, strength: float) -> void:
	var element: String = _combat._weapon_element(pid, w)
	if int(w.get("chain", 0)) > 0:
		var seen := {}
		for e: Dictionary in struck:
			seen[e.id] = true
		_chain({"struck": seen, "owner": pid, "weapon": w, "strength": strength, "element": element}, struck[0])
	var foam: Dictionary = w.get("splash", {})
	if not foam.is_empty():
		var center: Vector2 = struck[0].pos
		var raw: float = _combat.raw_damage(pid, w) * float(foam.power) * strength
		_combat.events.append({"type": "slam", "pos": center, "amount": 0, "crit": false, "element": element, "radius": float(foam.radius)})
		for e: Dictionary in _combat.enemies.values():
			if e.state != _combat.State.DEFEATED and center.distance_to(e.pos) <= float(foam.radius) and _combat._map.has_sight(center, e.pos):
				_combat.strike(e, pid, {"raw": raw, "crit": false, "element": element, "push": center.direction_to(e.pos) * 6.0,
					"stun": 0.0, "category": w.category, "instance": w.get("instance_id", "")})
	var every := int(w.get("heal_every", 0)) + int(w.get("shield_every", 0))  # uma arma só tem um dos dois
	if every < 1:
		return
	var p: Dictionary = _combat.player(pid)
	p.sips += 1
	if p.sips < every:
		return
	p.sips = 0
	if int(w.get("heal_every", 0)) > 0:
		_combat.heal(pid, 1.0)
	else:
		_combat.gain_shield(pid, 1.0)


func on_hit(w: Dictionary, e: Dictionary) -> void:
	var weight := float(e.def.get("stun_pct", 100)) / 100.0  # chefes resistem
	e.slow = maxf(e.slow, float(w.get("slow", 0.0)))
	e.held = maxf(e.held, float(w.get("hold", 0.0)) * weight)
	var weaker := float(w.get("weak_pct", 0))
	if weaker > 0.0:
		e.weak_pct = maxf(weaker, e.weak_pct if e.weak > 0.0 else 0.0)
		e.weak = maxf(e.weak, WEAK_TIME)


## Puxa para um ponto quem está em volta dele.
func pull(center: Vector2, reach: float, except := "") -> void:
	for e: Dictionary in _combat.enemies.values():
		if e.id == except or e.state == _combat.State.DEFEATED or center.distance_to(e.pos) > reach:
			continue
		var step := maxf(0.0, center.distance_to(e.pos) - 14.0) * float(e.def.get("push_pct", 100)) / 100.0  # pesados vêm menos
		e.pos = _world().slide(e.pos, e.pos.direction_to(center) * step)


## Devolve um tiro inimigo como se fosse desta arma.
func reflect(s: Dictionary, pid: String, w: Dictionary) -> void:
	s.merge({"owner": pid, "weapon": w, "vel": -s.vel * 1.3, "left": 180.0, "flown": float(w.muzzle),
		"element": _combat._weapon_element(pid, w), "strength": 1.0}, true)


# --- Invocações


## A invocação atira com a própria arma. Chamar de novo troca a mais antiga.
func _summon(pid: String, w: Dictionary, pos: Vector2, dir: Vector2, element: String, strength: float) -> void:
	var mine := allies.filter(func(a: Dictionary) -> bool: return a.owner == pid and a.weapon.id == w.id)
	if mine.size() >= int(w.summon.limit):
		allies.erase(mine[0])
	var bonus: float = _combat.classes.mod(pid, "summon_pct", w) + _combat.classes.mod(pid, "device_pct", w)
	var shot := w.duplicate()
	shot.erase("summon")
	allies.append({"weapon": shot, "owner": pid, "pos": _world().slide(pos, dir * 16.0), "left": float(w.summon.duration),
		"beat": 0.0, "every": float(w.summon.every), "follow": w.summon.follow, "element": element, "strength": strength * (1.0 + bonus / 100.0)})


func tick(dt: float) -> void:
	for a: Dictionary in allies:
		a.left -= dt
		a.beat -= dt
		var owner: Dictionary = _world().actor(a.owner)
		if owner.is_empty() or _combat.player(a.owner).is_empty():
			a.left = 0.0
			continue
		if a.follow:
			a.pos = a.pos.lerp(owner.position + FOLLOW, minf(1.0, dt * 5.0))
		if a.beat > 0.0:
			continue
		var target: String = _combat.nearest_enemy(a.pos, float(a.weapon.range))
		if target != "":
			a.beat = a.every
			fire(a.owner, a.weapon, a.pos, a.pos.direction_to(_combat.enemies[target].pos), a.element, a.strength)
	allies = allies.filter(func(a: Dictionary) -> bool: return a.left > 0.0)


func net_state() -> Array:
	return allies.map(func(a: Dictionary) -> Array: return [a.weapon.id, a.pos, a.left])


func net_apply(data: Array) -> void:
	allies = data.map(func(a: Array) -> Dictionary: return {"weapon": DataRegistry.get_def("weapons", a[0]), "pos": a[1], "left": a[2]})


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")
