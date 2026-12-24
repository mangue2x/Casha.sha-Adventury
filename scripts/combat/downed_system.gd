class_name DownedSystem
extends RefCounted
## Módulo 06 — queda, reanimação, espectador e derrota coletiva no cooperativo.
## Só o host decide; o estado fica no jogador de combate, nos campos de blank(), e
## segue para o amigo em CombatModule.net_state(). Os números estão em data/revive.json.
##
## De pé -> caído (rasteja e espera resgate) -> espectador (`out`: só volta num altar).
## Sozinho não há resgate: vale a tela de derrota de sempre.

var tally := PartyTally.new()
## Fatos de pedidos, que chegam entre dois quadros: o combate limpa a lista ao começar.
var _later: Array = []

var _combat: GameModule
var _gone: Dictionary = {}  # quem saiu da sala caído volta caído
var _lost_for := 0.0        # há quanto tempo o grupo todo está no chão


func _init(combat: GameModule) -> void:
	_combat = combat


static func blank() -> Dictionary:
	return {"out": false, "rescue_left": 0.0, "helped": "", "help_from": Vector2.ZERO, "call_left": 0.0,
		"signal_rest": 0.0, "ward_left": 0.0, "pet_time": 0.0, "watch": ""}


static func rules() -> Dictionary:
	return DataRegistry.get_def("revive", "regras")


## Vida em pontos (dois por coração) ao voltar: corações arredondados para cima, um no mínimo.
static func hp_after(max_hp: float, pct: float) -> float:
	return minf(max_hp, maxf(2.0, ceilf(max_hp * pct / 200.0 - 0.001) * 2.0))


func reset() -> void:
	_later.clear()
	tally.reset()
	_gone.clear()
	_lost_for = 0.0


## true quando há com quem contar. Sem isso, a queda é a do jogo de um jogador.
func party() -> bool:
	return _combat._players.size() > 1


## Linhagem que cura ou classe que cura: uma basta, e as duas não somam.
func is_healer(pid: String) -> bool:
	return _character().sheet(pid).get("identity", {}).get("lineage", "") in rules().healer_lineages \
		or CombatClasses.def(_combat.classes.current(pid)).get("healer", false)


func _gift(healer: bool) -> Dictionary:
	return DataRegistry.get_def("revive", "curandeiro" if healer else "comum")


## Segundos que este jogador leva para levantar alguém.
func help_time(pid: String) -> float:
	return _combat.perks.help_time(pid, float(_gift(is_healer(pid)).seconds))


## Quem está levantando este jogador, ou "".
func helper_of(pid: String) -> String:
	for other: String in _combat._players:
		var o: Dictionary = _combat._players[other]
		if o.helping and o.helped == pid:
			return other
	return ""


## Aliado de pé que o espectador acompanha, ou "": o que ele escolheu, senão o primeiro.
func watched(pid: String) -> String:
	var options := standing_allies(pid)
	var chosen: String = _combat.player(pid).get("watch", "")
	return chosen if chosen in options else ("" if options.is_empty() else options[0])


func standing_allies(pid: String) -> Array:
	return _combat._players.keys().filter(func(other: String) -> bool: return other != pid and not _combat._players[other].down)


## O espectador passa para o próximo aliado de pé.
func watch_next(pid: String) -> Dictionary:
	var p: Dictionary = _combat.player(pid)
	if not p.get("out", false):
		return Intent.fail("not_watching")
	var options := standing_allies(pid)
	if options.is_empty():
		return Intent.fail("nobody")
	p.watch = options[(options.find(watched(pid)) + 1) % options.size()]
	return Intent.ok({"watch": p.watch})


## Aliado caído mais perto, ao alcance deste jogador, ou "".
func ally_near(pid: String) -> String:
	var me: Dictionary = _combat.player(pid)
	if me.is_empty() or me.down:
		return ""
	var best := ""
	for other: String in _combat._players:
		var o: Dictionary = _combat._players[other]
		var apart := _pos(pid).distance_to(_pos(other))
		if other != pid and o.down and not o.out and apart <= float(rules().range_px) \
				and (best == "" or apart < _pos(pid).distance_to(_pos(best))):
			best = other
	return best


# --- Queda e volta


func fall(pid: String) -> void:
	var p: Dictionary = _combat.player(pid)
	interrupt(pid)
	p.merge({"down": true, "out": false, "down_time": 0.0, "rescue_left": float(rules().rescue_s), "attacking": false,
		"charge": -1.0, "tap_left": 0.0, "attack_left": 0.0, "call_left": 0.0, "ward_left": 0.0, "pet_time": 0.0}, true)
	tally.fell(pid)
	freeze(pid)
	_fact("fell", pid)


## Prende no mundo quem está no chão. Também vale ao chegar a um andar novo.
func freeze(pid: String) -> void:
	var p: Dictionary = _combat.player(pid)
	var crawls: bool = party() and p.down and not p.out and helper_of(pid) == ""
	_world().set_frozen(pid, p.down, float(rules().crawl_pct) / 100.0 if crawls else 0.0, p.out)


## Levanta quem está caído, uma vez só. `by` é quem ajudou, e `healer` força a
## recuperação de curandeiro, como na Invocação. Retorna false se já estava de pé.
func rise(pid: String, by := "", healer := false) -> bool:
	var p: Dictionary = _combat.player(pid)
	if p.is_empty() or not p.down:
		return false
	var gift := _gift(healer or (by != "" and is_healer(by)))
	p.hp = hp_after(p.max_hp, float(gift.hp_pct))
	p.shield = ceilf(p.max_shield * float(gift.shield_pct) / 100.0)
	p.grace = float(gift.grace_s)
	p.merge({"down": false, "out": false, "ward_left": p.grace, "call_left": 0.0, "rescue_left": 0.0, "calm": 0.0}, true)
	for other: String in _combat._players:
		if _combat._players[other].helped == pid:
			interrupt(other)
	freeze(pid)
	if by != "":
		tally.revived(by, p.hp)
		_combat.chronicle.add(by, "revived")
	_fact("revived", pid)
	_combat.notice(_pos(pid), "De pé!")
	_combat.perks.revived(pid)
	return true


## O altar chama de volta um aliado, de preferência um espectador.
func use_altar(pid: String) -> bool:
	var fallen: Array = _combat._players.keys().filter(func(o: String) -> bool: return o != pid and _combat._players[o].down)
	fallen.sort_custom(func(a: String, b: String) -> bool: return _combat._players[a].out and not _combat._players[b].out)
	if fallen.is_empty():
		return false
	_world().place(fallen[0], _pos(pid))
	rise(fallen[0])
	_combat.events.pop_back()
	_later.append(["revived", fallen[0], {}])
	return true


## Quem sai da sala caído não volta de pé só por reconectar.
func leave(pid: String) -> void:
	var p: Dictionary = _combat.player(pid)
	if p.down:
		_gone[pid] = {"down": true, "out": p.out, "rescue_left": p.rescue_left, "hp": 0.0, "shield": 0.0}


func back(pid: String) -> void:
	if _gone.has(pid):
		_combat.player(pid).merge(_gone[pid], true)
		_gone.erase(pid)


# --- Reanimação


## Segurar o botão começa; soltar desfaz.
func hold(pid: String, held: bool) -> Dictionary:
	var p: Dictionary = _combat.player(pid)
	if p.is_empty():
		return Intent.fail("not_in_world")
	if not held:
		interrupt(pid)
		return Intent.ok({"player_id": pid})
	if p.helping:
		return Intent.ok({"player_id": pid})
	var ally := ally_near(pid)
	if ally == "":
		return Intent.fail("too_far")
	if helper_of(ally) != "":
		return Intent.fail("busy")
	p.merge({"helping": true, "help_time": 0.0, "helped": ally, "help_from": _pos(pid), "attacking": false, "tap_left": 0.0}, true)
	return Intent.ok({"player_id": pid})


## Dano, ataque, esquiva, distância ou queda: o progresso volta ao zero.
func interrupt(pid: String) -> void:
	var p: Dictionary = _combat.player(pid)
	if p.is_empty() or not p.helping:
		return
	p.merge({"helping": false, "help_time": 0.0, "helped": ""}, true)


func _tick_help(pid: String, p: Dictionary, dt: float) -> void:
	var ally: Dictionary = _combat.player(p.helped)
	if p.down or ally.is_empty() or not ally.down or ally.out or _world().is_dodging(pid) \
			or _pos(pid).distance_to(p.help_from) > float(rules().leave_px) \
			or _pos(pid).distance_to(_pos(p.helped)) > float(rules().range_px):
		interrupt(pid)
		return
	p.help_time += dt
	if p.help_time >= help_time(pid) - 0.001:
		var saved: String = p.helped
		rise(saved, pid)
		_combat.perks.helped(pid, saved)


# --- Tempo


func tick(dt: float) -> void:
	for fact: Array in _later:
		_fact(fact[0], fact[1], fact[2])
	_later.clear()
	tally.time += dt
	var players: Dictionary = _combat._players
	for pid: String in players:
		var p: Dictionary = players[pid]
		for key: String in ["call_left", "signal_rest", "ward_left"]:
			p[key] = maxf(0.0, p[key] - dt)
		if p.helping:
			_tick_help(pid, p, dt)
	if not party():
		return
	for pid: String in players:
		var p: Dictionary = players[pid]
		if p.down:
			freeze(pid)
			if p.out:
				_follow(pid)
			else:
				_tick_rescue(pid, p, dt)
	_tick_defeat(dt)


## A contagem para enquanto alguém levanta o caído, e também sem perigo por perto:
## com a sala vencida, dá para reanimar sem pressa.
func _tick_rescue(pid: String, p: Dictionary, dt: float) -> void:
	if helper_of(pid) != "":
		return
	if _pets().can_revive(pid):
		p.pet_time += dt
		if p.pet_time >= float(_gift(false).seconds):
			_pets().spend_special(pid)
			rise(pid)
		return
	if not _in_danger(pid):
		return
	p.rescue_left = maxf(0.0, p.rescue_left - dt)
	if p.rescue_left <= 0.0:
		p.out = true
		p.call_left = 0.0
		freeze(pid)
		_fact("eliminated", pid)


func _in_danger(pid: String) -> bool:
	return float(rules().calm_px) <= 0.0 or _combat.enemies.values().any(func(e: Dictionary) -> bool:
		return e.state != _combat.State.DEFEATED and e.pos.distance_to(_pos(pid)) <= float(rules().calm_px))


## O espectador vai com o aliado: a câmera, a rede e os andares seguem juntos.
func _follow(pid: String) -> void:
	var ally := watched(pid)
	_combat.player(pid).watch = ally  # quem cai perde o espectador, e levantar não o puxa de volta
	if ally != "":
		_world().place(pid, _pos(ally))


## Todos no chão e ninguém que possa voltar sozinho: a expedição acaba.
func _tick_defeat(dt: float) -> void:
	for pid: String in _combat._players:
		var p: Dictionary = _combat._players[pid]
		if not p.down or (not p.out and _pets().can_revive(pid)):
			_lost_for = 0.0
			return
	_lost_for += dt
	if _lost_for >= float(rules().defeat_delay_s):
		_lose()


## O grupo volta para a vila. O resumo segue com o mapa, também para o amigo.
func _lose() -> void:
	var world := _world()
	var trip: Dictionary = world.trip()
	if trip.is_empty():
		trip = {"name": "Arredores", "floor": 0, "floors": 0, "rooms": 0, "difficulty": ""}
	trip["defeat"] = tally.summary(_combat._players.keys(), int(trip.rooms))
	world.travel_to(world.SAFE_CHECKPOINT)
	world.interrupted = trip
	_combat._players.clear()  # refeitos já de pé
	reset()


# --- Sinais


## Pedido de ajuda e sinais rápidos, de caídos, espectadores ou de quem está de pé.
func send_signal(pid: String, kind: String) -> Dictionary:
	var p: Dictionary = _combat.player(pid)
	if p.is_empty():
		return Intent.fail("not_in_world")
	if not rules().signals.has(kind):
		return Intent.fail("unknown_signal")
	if p.signal_rest > 0.0:
		return Intent.fail("cooldown")
	p.signal_rest = float(rules().signal_rest_s)
	if kind == "socorro" and p.down and not p.out:
		p.call_left = float(rules().call_s)
	_later.append(["signal", pid, {"kind": kind}])
	return Intent.ok({"kind": kind})


# --- Rede


const NET_FIELDS := ["out", "rescue_left", "helped", "call_left", "ward_left", "watch"]


static func net_state(p: Dictionary) -> Array:
	return NET_FIELDS.map(func(key: String) -> Variant: return p[key])


static func net_apply(p: Dictionary, state: Array) -> void:
	for i in NET_FIELDS.size():
		p[NET_FIELDS[i]] = state[i]


## No cliente, os relógios correm entre dois estados do host, sem decidir nada.
func net_advance(delta: float) -> void:
	for pid: String in _combat._players:
		var p: Dictionary = _combat._players[pid]
		p.call_left = maxf(0.0, p.call_left - delta)
		p.ward_left = maxf(0.0, p.ward_left - delta)
		if p.helping:
			p.help_time = minf(p.help_time + delta, help_time(pid))
		if p.down and not p.out and helper_of(pid) == "" and _in_danger(pid):
			p.rescue_left = maxf(0.0, p.rescue_left - delta)


func _fact(type: String, pid: String, more := {}) -> void:
	_combat.events.append({"type": type, "player": pid, "pos": _pos(pid), "amount": 0, "crit": false, "element": ""}.merged(more))


func _pos(pid: String) -> Vector2:
	return _world().actor(pid).get("position", Vector2.INF)


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _pets() -> GameModule:
	return ModuleRegistry.get_module("pets")


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")
