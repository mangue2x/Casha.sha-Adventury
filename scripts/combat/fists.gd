class_name Fists
extends RefCounted
## Módulo 06 — domínio dos punhos (docs/design/ARSENAL.md), níveis 1 a 5.
## Todo personagem tem os punhos para sempre. Eles melhoram com vitórias de
## punhos ou manoplas, com expedições e com as aulas do Mestre de Lutas.
## Na ficha: progression.fists = {points, lessons}. Só o host muda.

const MASTER := "mestre_lutas"

var _combat: GameModule


func _init(combat: GameModule) -> void:
	_combat = combat


static func rules() -> Dictionary:
	return DataRegistry.get_def("balance", "punhos")


func store(pid: String) -> Dictionary:
	var progression: Dictionary = _character().sheet(pid).get("progression", {})
	return progression.get_or_add("fists", {"points": 0, "lessons": 0})


func points(pid: String) -> int:
	return int(store(pid).points)


func level(pid: String) -> int:
	var have := points(pid)
	return rules().levels.filter(func(l: Dictionary) -> bool: return have >= int(l.points)).size()


## Pontos do próximo nível, ou 0 no último.
func goal(pid: String) -> int:
	var now := level(pid)
	return 0 if now >= rules().levels.size() else int(rules().levels[now].points)


## O que os níveis alcançados mudam nos punhos.
func traits(pid: String) -> Dictionary:
	var out := {}
	for l: Dictionary in rules().levels.slice(0, level(pid)):
		out.merge(l.traits, true)
	return out


## Só o host chama.
func gain(pid: String, amount: int) -> void:
	var before := level(pid)
	store(pid).points = points(pid) + amount
	if level(pid) > before and not _combat.player(pid).is_empty():
		_combat.notice(_world().actor(pid).position, rules().levels[level(pid) - 1].name + "!")


func on_defeat(pid: String, e: Dictionary, category: String) -> void:
	if int(e.def.xp) > 0 and category in rules().categories and not _combat.player(pid).is_empty():
		gain(pid, int(rules().win))


func on_expedition(pid: String) -> void:
	if _character().has_character(pid) and _combat.weapon(pid).category in rules().categories:
		gain(pid, int(rules().expedition))


## Aulas que ainda cabem neste nível.
func lessons_left(pid: String) -> int:
	return maxi(0, level(pid) * int(rules().lessons_per_level) - int(store(pid).lessons)) if goal(pid) > 0 else 0


func lesson_price(pid: String) -> int:
	return int(rules().levels[level(pid) - 1].lesson_coins)


func train(pid: String) -> Dictionary:
	if not _character().has_character(pid):
		return Intent.fail("no_character")
	if not _world().is_near_npc(pid, MASTER):
		return Intent.fail("too_far")
	if goal(pid) == 0:
		return Intent.fail("max_level")
	if lessons_left(pid) == 0:
		return Intent.fail("no_lessons")
	if not _character().spend_coins(pid, lesson_price(pid)):
		return Intent.fail("not_enough_coins")
	store(pid).lessons = int(store(pid).lessons) + 1
	gain(pid, int(rules().lesson_points))
	return Intent.ok({"player_id": pid, "level": level(pid), "points": points(pid)})


## Técnica do último nível: a onda sai junto do soco que fecha a sequência.
func on_attack(pid: String, w: Dictionary, pos: Vector2) -> void:
	var p: Dictionary = _combat.player(pid)
	if not w.has("finisher") or p.combo == 0 or p.combo % int(w.finisher) != 0:
		return
	var radius := float(rules().wave_radius)
	_combat.notice(pos, "Punho do Mestre!")
	_combat.events.append({"type": "slam", "pos": pos, "amount": 0, "crit": false, "element": "", "radius": radius})
	var wave := w.merged({"damage": float(rules().wave_damage), "knockback": 16}, true)
	wave.erase("combo")
	_combat.crates.blast(pos, radius)
	for e: Dictionary in _combat.enemies.values():
		if e.state != _combat.State.DEFEATED and pos.distance_to(e.pos) <= radius and _world().map.has_sight(pos, e.pos):
			_combat._hit_enemy(e, pid, wave, pos.direction_to(e.pos))


func _world() -> GameModule:
	return ModuleRegistry.get_module("world")


func _character() -> GameModule:
	return ModuleRegistry.get_module("character")
