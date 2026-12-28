class_name RacePowers
extends RefCounted
## Módulo 06 — Poderes de Raça (docs/design/HABILIDADES.md §4 e §12.2).
## Só o host usa. O estado fica no jogador de combate, nos campos de blank().

## O que a missão de melhoria de cada um acrescenta fica em PowerUpgrades.

const COPY := "mao_leve"
const TOGETHER_S := 1.0  # diferença entre dois poderes que ainda vale como "ao mesmo tempo"

var upgrades: PowerUpgrades
var _combat: GameModule
var _clock := 0.0
var _log: Array = []  # [jogador, poder, hora] na ordem de uso, no mapa atual


func _init(combat: GameModule) -> void:
	_combat = combat
	upgrades = PowerUpgrades.new(combat, self)


static func blank() -> Dictionary:
	return {"power": "", "power_left": 0.0, "power_rest": 0.0, "power_scale": 1.0, "gift_scale": 1.0,
		"power_time": 0.0, "zone_px": 0.0, "copied": false,
		"after": "", "after_left": 0.0, "zone": Vector2.ZERO, "saved_hp": 0.0, "pulse": 0.0, "risen": false,
		"shape": "", "copied_from": "", "after_ease": 0.0,
		"power_age": 0.0,  # segundos desde que apertou, para "ao mesmo tempo"
		"cry": "",  # crítico do Choro: "pronto" até acertar, "agora" no quadro do acerto
	}.merged(PowerUpgrades.blank())


static func def(id: String) -> Dictionary:
	return {} if id == "" else DataRegistry.get_def("powers", id)


## Duração desta ativação, já com o que a mudou.
static func time_of(p: Dictionary) -> float:
	return p.power_time if p.get("power_time", 0.0) > 0.0 else float(def(p.power).duration)


## Lado da área da Invocação nesta ativação.
static func zone_of(p: Dictionary) -> float:
	return p.zone_px if p.get("zone_px", 0.0) > 0.0 else float(def(p.power).mods.zone_px)


## Segundos de ligação que ainda faltam. Até ela acabar, o poder não vale e a
## duração dele não corre.
static func calling(p: Dictionary) -> float:
	var d := def(p.get("power", ""))
	return maxf(0.0, p.power_left - time_of(p)) if d.has("call") else 0.0


## Forma do poder ativo, mesmo durante a montagem: a única dele (Robô de Lixo) ou
## a sorteada (Estouro da Horda). Vazia em poderes sem forma.
static func shape(p: Dictionary) -> Dictionary:
	var d := def(p.get("power", ""))
	return d.forms.get(p.get("shape", ""), {}) if d.has("forms") else d.get("form", {})


## A mesma forma, mas só depois que a montagem termina.
static func form(p: Dictionary) -> Dictionary:
	var f := shape(p)
	if f.is_empty() or time_of(p) - p.power_left < float(f.assembly_s):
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


## O que vem depois do último poder, já na versão de quem o melhorou.
static func aftermath(p: Dictionary) -> Dictionary:
	var d := def(p.after)
	return d.get("upgrade", {}).get("after", d.after) if p.after_better else d.after


## O relógio de todos. Uma vez por quadro, antes dos jogadores.
func advance(dt: float) -> void:
	_clock += dt


## Soma do modificador no poder ativo, com a potência dele, e no que vem depois.
func mod(p: Dictionary, key: String) -> float:
	var out := 0.0
	var wild: bool = _combat.domain.owner != "" and is_same(p, _combat.player(_combat.domain.owner)) and _combat.domain.feral(_combat.domain.owner)
	if wild:  # a forma do domínio toma o lugar da forma do poder
		out += float(_combat.domain.wild.form_mods().get(key, 0.0))
	if p.power != "" and calling(p) <= 0.0:
		for value: float in [float(def(p.power).mods.get(key, 0.0)), 0.0 if wild else float(form(p).get("mods", {}).get(key, 0.0))]:
			# A potência extra das perks não piora o que já é ruim, como o Sapo.
			var harmful := value > 0.0 if key == "taken_pct" else value < 0.0
			out += value * p.power_scale / (p.gift_scale if harmful else 1.0)
	out += Jokenpo.stance_mod(p, key)
	if p.after != "":
		out += float(aftermath(p).mods.get(key, 0.0)) * (1.0 - p.after_ease)
	return out


func use(pid: String) -> Dictionary:
	var p: Dictionary = _combat.player(pid)
	if p.is_empty():
		return Intent.fail("not_in_world")
	if p.down:
		return Intent.fail("down")
	if p.power != "":
		return upgrades.again(pid, p)
	if not p.pick.is_empty():
		return Intent.fail("choosing")
	if p.power_rest > 0.0:
		return Intent.fail("cooldown")
	var id: String = _character().power(pid)
	if id == "":
		return Intent.fail("power_locked")  # o Personalizável ainda não liberou nenhum
	if id != COPY:
		return _begin(pid, id, "", false)
	_combat.gain_alcoholism(pid, _character().trait_of(pid, "copy_alcoholism"))
	var twin := _together(pid)
	if twin.is_empty() and upgrades.has(pid, COPY):
		var fixed: Array = _combat.training.stage.offer()
		return upgrades.offer(pid, p, fixed if not fixed.is_empty() else _draw_powers(int(def(COPY).upgrade.choices)))
	return _begin(pid, twin[1], twin[0], true) if not twin.is_empty() else _begin(pid, _draw_powers(1)[0], "", true)


## Liga o poder `id`. `source` é o aliado de quem ele foi copiado, ou "".
func _begin(pid: String, id: String, source: String, copied: bool, chosen_copy := false) -> Dictionary:
	var p: Dictionary = _combat.player(pid)
	p.gift_scale = _combat.perks.power_scale(pid)
	p.power_scale = _character().stats(pid).power_mult * p.gift_scale
	p.copied = copied
	p.copied_from = source
	if copied:
		p.power_scale *= maxf(_combat.perks.copy_pct(pid, float(def(COPY).mods.copy_pct)),
			float(def(COPY).upgrade.copy_pct) if chosen_copy or upgrades.has(pid, COPY) else 0.0) / 100.0
	upgrades.begin(pid, p, id)
	var d := def(id)
	var pos := _pos(pid)
	p.power = id
	p.power_age = 0.0
	p.shape = _combat.jokenpo.begin(p) if id == Jokenpo.POWER else (roll_shape(d.forms, _combat.rng.randf() * 100.0) if d.has("forms") else "")
	p.power_time = _combat.perks.power_time(pid, id, float(d.upgrade.duration if p.better and d.upgrade.has("duration") else d.duration) + (_character().trait_of(pid, "hand_s") if id == Jokenpo.POWER else 0.0))
	p.zone_px = _combat.perks.power_range(pid, id, float(d.mods.get("zone_px", 0.0)))
	p.power_left = p.power_time + (float(d.call.seconds) if d.has("call") else 0.0)
	p.pulse = 0.0
	p.zone = pos
	if d.mods.has("hp_pct"):
		p.saved_hp = p.hp
		p.max_hp = _combat.full_hp(pid)
		p.hp = float(p.max_hp)
	if d.mods.has("sure_crit"):
		weep(pid)
	_combat.notice(pos, d.shout)
	if not copied:
		_log.append([pid, id, _clock])
		_echo(pid, id)
	return Intent.ok({"player_id": pid, "power": id})


## O berro do Choro: empurra quem está em volta e promete um crítico.
func weep(pid: String) -> void:
	var p: Dictionary = _combat.player(pid)
	var mods: Dictionary = def(p.power).mods
	var pos := _pos(pid)
	var reach: float = _combat.perks.power_range(pid, p.power, float(mods.burst_px))
	p.cry = "pronto"
	_repel(pos, reach, float(mods.burst_push) * p.power_scale, 0.0, _character().trait_of(pid, "burst_stun_s"))
	_combat.events.append({"type": "drink", "pos": pos, "amount": 0, "crit": false, "element": "agua", "radius": reach})
	if p.better:
		upgrades.wave(pid, pos, reach)


## [aliado, poder] de quem ativou o dele agora há pouco, ou vazio.
func _together(pid: String) -> Array:
	for i in range(_log.size() - 1, -1, -1):
		if _clock - float(_log[i][2]) > TOGETHER_S:
			break
		if _log[i][0] != pid:
			return _log[i]
	return []


## Poderes diferentes dos outros personagens, na sorte.
func _draw_powers(amount: int) -> Array:
	var ids := Array(DataRegistry.list_ids("powers"))
	ids.erase(COPY)
	ids = ids.filter(func(id: String) -> bool: return not Unlocks.is_prize(Unlocks.owner_of("power", id)))  # só copiado de quem o tem
	var out: Array = []
	for i in amount:
		out.append(ids.pop_at(_combat.rng.randi_range(0, ids.size() - 1)))
	return out


## Um aliado ligou o poder dele logo depois da Mão Leve: ela larga o que sorteou e
## repete o dele. Quem já repetiu alguém fica com o que tem.
func _echo(ally: String, id: String) -> void:
	for pid: String in _combat._players:
		var p: Dictionary = _combat._players[pid]
		if pid == ally or p.down:
			continue
		if not p.pick.is_empty():
			if p.power_age <= TOGETHER_S:
				p.pick = []
				_begin(pid, id, ally, true)
		elif p.copied and p.power != "" and p.copied_from == "" and p.power_age <= TOGETHER_S:
			var worn: bool = def(p.power).mods.has("hp_pct")
			p.power = ""
			p.cry = ""
			if worn:
				p.max_hp = _combat.full_hp(pid)
				p.hp = minf(p.max_hp, p.saved_hp)
			_begin(pid, id, ally, true)


func tick(pid: String, dt: float) -> void:
	var p: Dictionary = _combat.player(pid)
	p.power_age += dt
	upgrades.tick_player(pid, p, dt)
	if p.cry == "agora":
		p.cry = ""
		if p.wept:
			weep(pid)
			p.wept = false
	if p.power == "":
		p.power_rest = maxf(0.0, p.power_rest - dt)
		p.after_left -= dt
		if p.after_left <= 0.0:
			p.after = ""
			p.after_better = false
		return
	var mods: Dictionary = def(p.power).mods
	if mods.has("trample_px"):
		_repel(_pos(pid), float(mods.trample_px), float(mods.trample_push) * p.power_scale * dt,
			_character().trait_of(pid, "trample_slow_s"))
	if mods.has("zone_px"):
		if p.better:
			p.zone = _pos(pid)  # Procissão: as runas vão junto
		_bless(pid, p, mods, dt)
	var waiting := form(p).is_empty()
	p.power_left -= dt
	if waiting and form(p).has("name"):
		_combat.notice(_pos(pid), form(p).name + "!")
		if p.power == Jokenpo.POWER:
			_combat.jokenpo.transformed(pid, p)
	if p.power_left <= 0.001:
		finish(pid)


## A recarga é sempre a do poder do próprio personagem; o que vem depois é a
## do poder usado, mesmo copiado.
func finish(pid: String) -> void:
	var p: Dictionary = _combat.player(pid)
	var used := def(p.power)
	var was_copied: bool = p.copied
	upgrades.finish(pid, p)
	p.power = ""
	p.cry = ""
	p.copied = false
	p.power_rest = float(def(_character().power(pid)).get("recharge", used.recharge)) * _combat.perks.recharge_mult(pid)
	p.power_time = 0.0
	p.zone_px = 0.0
	if used.id == Jokenpo.POWER:
		_combat.jokenpo.finish(pid, p, was_copied)
	if used.mods.has("hp_pct"):
		p.max_hp = _combat.full_hp(pid)
		p.hp = minf(p.max_hp, p.saved_hp)
		_combat.gain_shield(pid, _character().trait_of(pid, "scrap_shield"))
	if not used.after.is_empty():
		p.after = used.id
		p.after_better = p.better
		var time := float(used.after.duration)
		p.after_left = maxf(0.0, time + _character().trait_of(pid, "after_s")) if time > 0.0 else p.power_rest  # 0 = até recarregar
		p.after_ease = _character().trait_of(pid, "after_ease_pct") / 100.0


## Vitória com o poder ativo: conta para a missão de melhoria dele e, depois da
## missão, vale a melhoria (`upgrade` em data/powers.json). Um poder copiado não conta.
func felled(pid: String) -> void:
	var p: Dictionary = _combat.player(pid)
	if p.is_empty() or p.power == "" or p.copied or p.down or calling(p) > 0.0:
		return
	var quests := ModuleRegistry.get_module("quests")
	quests.won_with_power(pid, p.power)
	var better: Dictionary = def(p.power).get("upgrade", {})
	if not better.has("kill_s") or not p.better:
		return
	var more := minf(float(better.kill_s), float(better.max_s) - time_of(p))
	if more > 0.0:
		p.power_time = time_of(p) + more
		p.power_left += more
		_combat.notice(_pos(pid), "Banco de Horas!" if time_of(p) >= float(better.max_s) else "+1 s")


## Encurta a recarga. O que dura "até recarregar", como a Fadiga, acaba junto.
func shorten_rest(p: Dictionary, seconds: float) -> void:
	p.power_rest = maxf(0.0, p.power_rest - seconds)
	if p.after != "" and float(def(p.after).after.duration) <= 0.0:
		p.after_left = minf(p.after_left, p.power_rest)


## Chamado quando a vida acaba. Retorna true se o poder evita a queda. Quem cai
## mesmo assim perde o poder, em finish().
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
		_combat.perks.revived(pid)
		return true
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
			if not o.out:  # o espectador só volta num altar
				_combat.downed.rise(other, pid, true)
		elif beat:
			var before: float = o.hp
			_combat.heal(other, amount, pid)
			_combat.gain_shield(other, _character().trait_of(pid, "zone_shield"))
			if other != pid:
				given += o.hp - before
	p.hp = minf(p.max_hp, p.hp + given * _character().trait_of(pid, "heal_echo_pct") / 100.0)
	_combat.training.healed(pid, given * _character().trait_of(pid, "heal_echo_pct") / 100.0)


static func _inside(p: Dictionary, point: Vector2) -> bool:
	var half := zone_of(p) / 2.0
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
