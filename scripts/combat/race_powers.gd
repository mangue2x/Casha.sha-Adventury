class_name RacePowers
extends RefCounted
## Módulo 06 — Poderes de Raça (docs/design/HABILIDADES.md §4 e §12.2).
## Só o host usa. O estado fica no jogador de combate, nos campos de blank().

const COPY := "mao_leve"

var _combat: GameModule
var _log: Array = []  # [jogador, poder] na ordem de uso, no mapa atual


func _init(combat: GameModule) -> void:
	_combat = combat


static func blank() -> Dictionary:
	return {"power": "", "power_left": 0.0, "power_rest": 0.0, "power_scale": 1.0, "copied": false,
		"after": "", "after_left": 0.0, "zone": Vector2.ZERO, "saved_hp": 0.0, "pulse": 0.0, "risen": false,
		"shape": "", "copied_from": "", "after_ease": 0.0}


static func def(id: String) -> Dictionary:
	return {} if id == "" else DataRegistry.get_def("powers", id)


## Segundos de ligação que ainda faltam. Até ela acabar, o poder não vale e a
## duração dele não corre.
static func calling(p: Dictionary) -> float:
	var d := def(p.get("power", ""))
	return maxf(0.0, p.power_left - float(d.duration)) if d.has("call") else 0.0


## Forma do poder ativo, mesmo durante a montagem: a única dele (Robô de Lixo) ou
## a sorteada (Estouro da Horda). Vazia em poderes sem forma.
static func shape(p: Dictionary) -> Dictionary:
	var d := def(p.get("power", ""))
	return d.forms.get(p.get("shape", ""), {}) if d.has("forms") else d.get("form", {})


## A mesma forma, mas só depois que a montagem termina.
static func form(p: Dictionary) -> Dictionary:
	var f := shape(p)
	if f.is_empty() or float(def(p.power).duration) - p.power_left < float(f.assembly_s):
		return {}
	return f


## Sorteia uma das formas pela chance de cada uma, em porcentagem.
static func roll_shape(forms: Dictionary, roll: float) -> String:
	for id: String in forms:
		roll -= float(forms[id].chance)
		if roll < 0.0:
			return id
	return forms.keys()[-1]


func reset() -> void:
	_log.clear()


## Soma do modificador no poder ativo, com a potência dele, e no que vem depois.
func mod(p: Dictionary, key: String) -> float:
	var out := 0.0
	if p.power != "" and calling(p) <= 0.0:
		out += float(def(p.power).mods.get(key, 0.0)) * p.power_scale
		out += float(form(p).get("mods", {}).get(key, 0.0)) * p.power_scale
	if p.after != "":
		out += float(def(p.after).after.mods.get(key, 0.0)) * (1.0 - p.after_ease)
	return out


func use(pid: String) -> Dictionary:
	var p: Dictionary = _combat.player(pid)
	if p.is_empty():
		return Intent.fail("not_in_world")
	if p.down:
		return Intent.fail("down")
	if p.power != "":
		return Intent.fail("active")
	if p.power_rest > 0.0:
		return Intent.fail("cooldown")
	var id: String = _character().power(pid)
	p.power_scale = _character().stats(pid).power_mult
	p.copied = id == COPY
	p.copied_from = ""
	if p.copied:
		p.power_scale *= float(def(COPY).mods.copy_pct) / 100.0
		var source := _last_of_allies(pid)
		p.copied_from = source[0]
		id = source[1]
		_combat.gain_alcoholism(pid, _character().trait_of(pid, "copy_alcoholism"))
	_log.append([pid, id])
	var d := def(id)
	var pos := _pos(pid)
	p.power = id
	p.shape = roll_shape(d.forms, _combat.rng.randf() * 100.0) if d.has("forms") else ""
	p.power_left = float(d.duration) + (float(d.call.seconds) if d.has("call") else 0.0)
	p.pulse = 0.0
	p.zone = pos
	if d.mods.has("hp_pct"):
		p.saved_hp = p.hp
		p.max_hp = _combat.full_hp(pid)
		p.hp = float(p.max_hp)
	if d.mods.has("burst_px"):
		_repel(pos, float(d.mods.burst_px), float(d.mods.burst_push) * p.power_scale,
			0.0, _character().trait_of(pid, "burst_stun_s"))
		_combat.events.append({"type": "drink", "pos": pos, "amount": 0, "crit": false, "element": "agua",
			"radius": float(d.mods.burst_px)})
	_combat.notice(pos, d.shout)
	return Intent.ok({"player_id": pid, "power": id})


## [aliado, poder] do último poder usado por um aliado neste mapa. Sem nenhum,
## sorteia entre os seis poderes dos outros personagens, e o aliado fica vazio.
func _last_of_allies(pid: String) -> Array:
	for i in range(_log.size() - 1, -1, -1):
		if _log[i][0] != pid:
			return _log[i]
	var ids := Array(DataRegistry.list_ids("powers"))
	ids.erase(COPY)
	return ["", ids[_combat.rng.randi_range(0, ids.size() - 1)]]


func tick(pid: String, dt: float) -> void:
	var p: Dictionary = _combat.player(pid)
	if p.power == "":
		p.power_rest = maxf(0.0, p.power_rest - dt)
		p.after_left -= dt
		if p.after_left <= 0.0:
			p.after = ""
		return
	var mods: Dictionary = def(p.power).mods
	if mods.has("trample_px"):
		_repel(_pos(pid), float(mods.trample_px), float(mods.trample_push) * p.power_scale * dt,
			_character().trait_of(pid, "trample_slow_s"))
	if mods.has("zone_px"):
		_bless(pid, p, mods, dt)
	var waiting := form(p).is_empty()
	p.power_left -= dt
	if waiting and form(p).has("name"):
		_combat.notice(_pos(pid), form(p).name + "!")
	if p.power_left <= 0.001:
		finish(pid)


## A recarga é sempre a do poder do próprio personagem; o que vem depois é a
## do poder usado, mesmo copiado.
func finish(pid: String) -> void:
	var p: Dictionary = _combat.player(pid)
	var used := def(p.power)
	p.power = ""
	p.copied = false
	p.power_rest = float(def(_character().power(pid)).recharge)
	if used.mods.has("hp_pct"):
		p.max_hp = _combat.full_hp(pid)
		p.hp = minf(p.max_hp, p.saved_hp)
		_combat.gain_shield(pid, _character().trait_of(pid, "scrap_shield"))
	if not used.after.is_empty():
		p.after = used.id
		var time := float(used.after.duration)
		p.after_left = maxf(0.0, time + _character().trait_of(pid, "after_s")) if time > 0.0 else p.power_rest  # 0 = até recarregar
		p.after_ease = _character().trait_of(pid, "after_ease_pct") / 100.0


## Chamado quando a vida acaba. Retorna true se o poder evita a queda.
func survives(pid: String) -> bool:
	var p: Dictionary = _combat.player(pid)
	if p.power == "":
		return false
	var mods: Dictionary = def(p.power).mods
	if mods.has("hp_pct"):
		p.saved_hp = 2.0
		finish(pid)
		return true
	if mods.has("zone_px") and not p.risen and _inside(p, _pos(pid)):
		p.risen = true
		p.hp = minf(p.max_hp, float(mods.rise_points))
		_combat.notice(_pos(pid), "Ainda não!")
		return true
	finish(pid)
	return false


## Área quadrada da Invocação: levanta aliados e cura todos a cada intervalo.
func _bless(pid: String, p: Dictionary, mods: Dictionary, dt: float) -> void:
	p.pulse += dt
	var beat: bool = p.pulse >= float(mods.heal_every_s) - 0.001
	if beat:
		p.pulse -= float(mods.heal_every_s)
	var amount: float = float(mods.heal_points) * p.power_scale * (1.0 + _character().trait_of(pid, "heal_given_pct") / 100.0)
	var given := 0.0
	for other: String in _world().player_ids():
		var o: Dictionary = _combat.player(other)
		if o.is_empty() or not _inside(p, _pos(other)):
			continue
		if o.down:
			_combat.rise(other)
		elif beat:
			var before: float = o.hp
			_combat.heal(other, amount)
			_combat.gain_shield(other, _character().trait_of(pid, "zone_shield"))
			if other != pid:
				given += o.hp - before
	p.hp = minf(p.max_hp, p.hp + given * _character().trait_of(pid, "heal_echo_pct") / 100.0)


func _inside(p: Dictionary, point: Vector2) -> bool:
	var half := float(def(p.power).mods.zone_px) / 2.0
	var away: Vector2 = (point - p.zone).abs()
	return away.x <= half and away.y <= half


## Empurra quem está em volta e, com aprimoramento, também deixa lento ou atordoa.
func _repel(pos: Vector2, radius: float, push: float, slow := 0.0, stun := 0.0) -> void:
	for e: Dictionary in _combat.enemies.values():
		if e.state != _combat.State.DEFEATED and pos.distance_to(e.pos) <= radius:
			var away := pos.direction_to(e.pos) if pos != e.pos else Vector2.LEFT
			e.pos = _world().slide(e.pos, away * push * float(e.def.get("push_pct", 100)) / 100.0)
			e.slow = maxf(e.slow, slow)
			if stun > 0.0:
				_combat.daze(e, stun)


func _pos(pid: String) -> Vector2:
	return _world().actor(pid).position


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")
