class_name Crates
extends RefCounted
## Módulo 06 — caixas das masmorras. O mapa guarda onde elas estão e quantos
## golpes ainda aguentam; aqui, no host, os ataques as encontram e quebram.

var _combat: GameModule


func _init(combat: GameModule) -> void:
	_combat = combat


## Golpe corpo a corpo: as caixas dentro do arco e do alcance.
func swing(pos: Vector2, dir: Vector2, reach: float, arc: float) -> void:
	_strike(pos, reach, func(near: Vector2) -> bool:
		return rad_to_deg(absf(dir.angle_to(pos.direction_to(near)))) <= arc / 2.0)


## Explosão ou onda em volta de um ponto.
func blast(pos: Vector2, radius: float) -> void:
	_strike(pos, radius, func(_near: Vector2) -> bool: return true)


## Tiro que bateu numa célula. Sem caixa ali, nada acontece.
func shot(pos: Vector2) -> void:
	_hit(VillageMap.cell_of(pos))


## Uma caixa atrás de outra ou de uma parede fica protegida.
func _strike(pos: Vector2, reach: float, accepts: Callable) -> void:
	var dungeon := _combat._map as DungeonMap
	if dungeon == null:
		return
	var struck: Array = dungeon.crates.keys().filter(func(cell: Vector2i) -> bool:
		var box := Rect2(cell * VillageMap.TILE, Vector2.ONE * VillageMap.TILE).grow(1.0)
		var near := pos.clamp(box.position, box.end - Vector2.ONE * 0.01)
		return pos.distance_to(near) <= reach and accepts.call(VillageMap.center_of(cell)) and dungeon.has_sight(pos, near))
	for cell: Vector2i in struck:
		_hit(cell)


func _hit(cell: Vector2i) -> void:
	var dungeon := _combat._map as DungeonMap
	if dungeon == null or not dungeon.crates.has(cell):
		return
	dungeon.hit_crate(cell)
	var dice: RandomNumberGenerator = ModuleRegistry.get_module("forge").rng  # não mexe nos sorteios da luta
	if not dungeon.crates.has(cell) and dice.randf() * 100.0 < float(Armor.rules().crate_scrap_pct):
		_combat._world().scatter(cell, [{"kind": "item", "item": ArmorSmith.SCRAP, "amount": 1}])
	_combat.events.append({"type": "spark", "pos": VillageMap.center_of(cell), "amount": 0, "crit": false, "element": ""})
