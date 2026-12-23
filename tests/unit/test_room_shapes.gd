extends TestCase
## Módulos 04 e 09: tamanho e formato das salas, câmera e setas da masmorra.

const SEEDS := 1000
## Área útil média antes da v0.220.0 e o aumento pedido para cada grupo.
const BEFORE := {"pequena": 125.0, "comum": 125.0, "grande": 125.0, "elite": 125.0, "subchefe": 125.0, "chefe": 154.0}
const GROWTH := {"pequena": 1.25, "comum": 1.6, "grande": 1.9, "elite": 2.0, "subchefe": 2.1, "chefe": 2.4}


func _area(room: Dictionary) -> int:
	return room.rect.get_area() - room.holes.size()


func test_shapes_are_valid() -> void:
	var groups := {}
	for s in DataRegistry.list_defs("room_shapes"):
		var extent := VillageMap.to_cell(s.size)
		groups[s.group] = true
		check(GROWTH.has(s.group), "%s em grupo desconhecido" % s.id)
		var middle := Rect2i(Vector2i.ZERO, extent).get_center()
		for cut: Array in s.cut:
			var hole := Rect2i(int(cut[0]), int(cut[1]), int(cut[2]), int(cut[3]))
			check(Rect2i(Vector2i.ZERO, extent).encloses(hole), "%s corta fora da sala" % s.id)
			check(not hole.intersects(Rect2i(middle - Vector2i.ONE, Vector2i(3, 3))), "%s tapa o meio" % s.id)
			if s.group in ["pequena", "chefe"]:
				check(not hole.has_point(Vector2i.ONE) and not hole.has_point(extent - Vector2i(2, 2)), "%s tapa a saída" % s.id)
	check_eq(groups.size(), GROWTH.size())


## Mil andares: tudo se alcança, nada sai do mapa, e o mapa cabe no minimapa.
func test_a_thousand_floors() -> void:
	var total := {}
	var amount := {}
	var used := {}
	var ids := ["ruinas_fumaca", "templo_gosma"]
	for s in SEEDS:
		var number := s % 3 + 1
		var m := DungeonMap.generate_floor("ardor", ids[s % 2], number, s)
		var where := "semente %d" % s
		if m.size.x > VillageMap.SIZE.x * 2 or m.size.y > VillageMap.SIZE.y * 2:
			check(false, "%s: mapa de %s não cabe no minimapa" % [where, m.size])
		var seen := m.reachable_from(m.spawn)
		if seen.size() + m.crates.size() != m.plaza.size():
			check(false, where + ": chão sem caminho")
		for room in m.rooms:
			var group: String = DataRegistry.get_def("room_shapes", room.shape).group
			used[room.shape] = true
			total[group] = float(total.get(group, 0.0)) + _area(room)
			amount[group] = int(amount.get(group, 0)) + 1
			if room.found and not seen.has(room.rect.get_center()):
				check(false, "%s: meio da sala %s tapado" % [where, room.kind])
	for group: String in GROWTH:
		var grew: float = total[group] / amount[group] / BEFORE[group]
		check(absf(grew - GROWTH[group]) <= 0.08, "%s cresceu %.2f vezes; o pedido é %.2f" % [group, grew, GROWTH[group]])
	check_eq(used.size(), DataRegistry.list_ids("room_shapes").size(), "formato que nunca aparece")


func test_enemies_wake_up_in_every_corner() -> void:
	var longest := 0.0
	for s in DataRegistry.list_defs("room_shapes"):
		longest = maxf(longest, Vector2(VillageMap.to_cell(s.size) - Vector2i(2, 2)).length() * VillageMap.TILE)
	check(ModuleRegistry.get_module("combat").ROOM_SIGHT >= longest, "sala de %d px" % longest)


func test_camera_stays_with_the_room() -> void:
	var m := DungeonMap.generate_floor("ardor", "ruinas_fumaca", 3, 4)
	var room: Dictionary = m.rooms.filter(func(r: Dictionary) -> bool: return r.last)[0]
	var cam := RoomCamera.new()
	var me := {"position": VillageMap.center_of(room.rect.position + Vector2i(1, 7)), "facing": "left"}
	for i in 200:
		cam.follow(m, me, {}, 0.05, Vector2(640, 360))
	check(cam.offset.x < 0.0 and absf(cam.zoom - RoomCamera.BASE_ZOOM) < 0.01, "olha para onde o herói vai")
	room.closed = true
	for i in 200:
		cam.follow(m, me, {}, 0.05, Vector2(640, 360))
	check(cam.offset.x > 0.0, "na parede, a tela mostra a sala")
	check(absf(cam.zoom - RoomCamera.BOSS_ZOOM) < 0.01, "chefe pede a câmera mais longe")
	var half := Vector2(640, 360) / cam.zoom / 2.0
	check((cam.offset).abs().x < half.x and cam.offset.abs().y < half.y, "o herói saiu da tela")
	cam.follow(null, me, {}, 0.05, Vector2(640, 360))
	check_eq(cam.offset, Vector2.ZERO, "fora da masmorra, o herói fica no centro")
