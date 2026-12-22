class_name MapProjection
extends RefCounted
## Módulo 09 — conversão entre o mundo (pixels), as células de 16 x 16 e o mapa
## desenhado. A escala é inteira, para a pixel art não borrar, e o mapa fica no
## centro da área dada.

var scale := 1.0  # pixels do mapa por célula
var origin := Vector2.ZERO
var cells := Vector2i.ZERO


func _init(map_cells: Vector2i, area: Rect2) -> void:
	cells = map_cells
	var fit := area.size / Vector2(cells)
	scale = maxf(1.0, floorf(minf(fit.x, fit.y)))
	origin = (area.position + (area.size - Vector2(cells) * scale) / 2.0).floor()


func from_world(point: Vector2) -> Vector2:
	return origin + point / VillageMap.TILE * scale


func to_world(point: Vector2) -> Vector2:
	return (point - origin) / scale * VillageMap.TILE


func from_cell(cell: Vector2i) -> Rect2:
	return from_rect(Rect2i(cell, Vector2i.ONE))


func from_rect(rect: Rect2i) -> Rect2:
	return Rect2(origin + Vector2(rect.position) * scale, Vector2(rect.size) * scale)


## Área ocupada pelo mapa inteiro.
func bounds() -> Rect2:
	return from_rect(Rect2i(Vector2i.ZERO, cells))
