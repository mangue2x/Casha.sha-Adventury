extends RefCounted
## O domínio do chefe: quando ele abre, como disputa e o que muda enquanto dura.
## Os poderes ficam em smoke_realm.gd (Renato) e infinite_drop.gd (Mago), e os
## números, em data/boss_domains.json. Sala, duração e disputa são de
## scrap_domain.gd. Só o anfitrião decide; os amigos recebem snapshot().
const REALMS := {"renato": preload("res://scripts/combat/smoke_realm.gd"), "mago": preload("res://scripts/combat/infinite_drop.gd")}
const STUN_REST := 2.0   # depois do atordoamento, ninguém o trava de novo por este tempo

var realm: RefCounted    # o domínio aberto, ou null
var _taps := 0.0
var _domain              # scrap_domain.gd
var _combat: GameModule


func _init(combat: GameModule, domain: RefCounted) -> void:
	_combat = combat
	_domain = weakref(domain)


func _state() -> RefCounted:
	return _domain.get_ref()


static func rules(type: String) -> Dictionary:
	return DataRegistry.get_def("boss_domains", type)


## Chamado quando o chefe entra na sala. Quem não tem domínio fica de fora.
func enroll(e: Dictionary) -> void:
	var domain := _state()
	forget()
	if REALMS.has(e.type) and domain.register_boss(e.id, int(e.level)):
		domain.players[e.id].kind = e.type


func forget() -> void:
	var domain := _state()
	if domain.boss_id != "" and domain.owner == domain.boss_id:
		domain.stop()
	domain.players.erase(domain.boss_id)
	domain.boss_id = ""
	domain.boss_stun = 0.0


func lead() -> Dictionary:
	return _combat.enemies.get(_state().boss_id, {})


func standing() -> bool:
	var e := lead()
	return not e.is_empty() and e.hp > 0 and e.state != _combat.State.DEFEATED


## Com pouca vida ele abre o domínio, e na disputa toca no ritmo da dificuldade.
func watch(dt: float) -> void:
	var domain := _state()
	if domain.boss_id == "":
		return
	if not standing():
		forget()
		return
	var e := lead()
	if domain.clash > 0.0:
		var pace: Dictionary = rules(e.type).taps
		_taps += dt * float(pace.get(_combat.difficulty().id, pace[""]))
		while _taps >= 1.0:
			_taps -= 1.0
			domain.tap(domain.boss_id, domain.round_id)
		return
	_taps = 0.0
	var room: Dictionary = _combat.room_of(e.id)
	if not room.is_empty() and domain.boss_health(e.hp, e.max_hp):
		domain.room = room.rect


func deploy() -> void:
	var e := lead()
	realm = REALMS[e.type].new(_combat)
	realm.start(e, _state().room)


func clear() -> void:
	if realm != null:
		realm.finish()
	realm = null


func simulate(clock: float, dt: float) -> void:
	if realm != null:
		realm.simulate(clock, dt)


## Perdeu a disputa: fica tonto, e bater não encurta isso.
func lost_clash() -> void:
	var e := lead()
	if e.is_empty():
		return
	_combat._set_state(e, _combat.State.STUNNED, _state().BOSS_STUN)
	e.poise = _state().BOSS_STUN + STUN_REST


## O domínio valendo é o deste chefe.
func rules_over(id: String) -> bool:
	return realm != null and realm.lead.get("id", "") == id


## Parte do dano que chega ao chefe.
func taken_mult(id: String) -> float:
	return realm.taken_mult() if rules_over(id) else 1.0


## Quem o domínio está movendo não age por conta própria.
func holds(id: String) -> bool:
	return realm != null and realm.holds(id)


## Fora da sala por um instante: ninguém o acerta.
func away(id: String) -> bool:
	return rules_over(id) and realm.lead.mood == realm.AWAY


## Quanto a fumaça atrasa o grupo, em %.
func slow_pct() -> float:
	return realm.slow_pct() if realm != null else 0.0


func snapshot() -> Dictionary:
	return realm.snapshot() if realm != null else {}


func apply(data: Dictionary) -> void:
	if data.is_empty():
		realm = null
		return
	if realm == null or realm.KIND != data.kind:
		realm = REALMS[data.kind].new(_combat)
	realm.apply(data, _state().room)


static func problems() -> PackedStringArray:
	var errs := PackedStringArray()
	for def in DataRegistry.list_defs("boss_domains"):
		if not REALMS.has(def.id) or DataRegistry.get_def("enemies", def.id).get("behavior", "") != "chefe":
			errs.append("domínio de %s, que não é chefe com domínio" % def.id)
			continue
		var last := 0.0
		for step: Array in def.plan:
			if float(step[0]) < last or not def.has(step[1]):
				errs.append("%s: poder %s fora de ordem ou sem números" % [def.id, step[1]])
			last = float(step[0])
	return errs
