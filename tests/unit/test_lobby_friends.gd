extends TestCase
## Módulo 09: os 13 amigos do Salão da Casha (data/friends.json).

const NAMES := ["pedro", "nicolau", "ze", "tavares", "diego", "henryco", "heitor", "rafael", "nicolas_sousa", "romulo", "julio", "augusto", "anthony"]


func test_all_thirteen_with_art_and_lines() -> void:
	check_eq(Array(LobbyFriends.self_test()), [])
	for id: String in NAMES:
		check(DataRegistry.has_def("friends", id), "falta " + id)
		var image: Image = (load(LobbyFriends.ART % id) as Texture2D).get_image()
		if image.is_compressed():
			image.decompress()
		var size := image.get_region(Rect2i(0, 0, 16, 16)).get_used_rect().size
		check(size.x >= 10 and size.y >= 13, "%s mede %s" % [id, size])


## Ninguém tapa estação, portal, porta nem o lugar onde se chega, nem no passeio.
func test_friends_leave_the_way_free() -> void:
	var hub: Dictionary = (load("res://scripts/ui/abertura.gd") as GDScript).get_script_constant_map()
	var free: Array = [["portal", hub.PORTAL_POS + Vector2(0, 30)], ["chegada", Vector2(320, 280)]]
	for at: Vector2 in hub.GUEST_SPOTS:
		free.append(["visita", at])
	check_eq(hub.GUEST_SPOTS.size(), ModuleRegistry.get_module("network").MAX_PLAYERS - 1, "um lugar para cada amigo")
	for s: Dictionary in hub.STATIONS:
		free.append([s.id, s.pos])
	for d in DataRegistry.list_defs("lobby_wings"):
		free.append([d.id, LobbyWing.door_of(d) + Vector2(0, 16)])
	var hall := LobbyFriends.new()
	for f: Dictionary in hall.all:
		var home := LobbyFriends.home(f)
		var roam := Vector2(f.def.roam[0], f.def.roam[1])
		var area := Rect2(home - roam, roam * 2.0)
		for spot: Array in free:
			check(spot[1].distance_to(spot[1].clamp(area.position, area.end)) > 26.0, "%s tapa %s" % [f.def.id, spot[0]])
		for g: Dictionary in hall.all:
			if g != f:
				check(home.distance_to(LobbyFriends.home(g)) > 40.0, "%s em cima de %s" % [f.def.id, g.def.id])


func test_friends_walk_gesture_and_greet() -> void:
	var hall := LobbyFriends.new()
	var states := {}
	for i in 1200:
		hall.tick(0.05, Vector2(-500, -500))
		for f: Dictionary in hall.all:
			states[f.state] = true
			check((f.at - LobbyFriends.home(f)).abs() <= Vector2(f.def.roam[0], f.def.roam[1]) + Vector2.ONE, "%s fugiu do lugar" % f.def.id)
	check_eq(states.size(), 3, "faltou andar, parar ou fazer o gesto: %s" % [states])
	var pal: Dictionary = hall.all[0]
	var spot: Vector2 = pal.at + Vector2(0, 28)
	var before: int = pal.line
	hall.tick(0.05, spot)
	check_eq(hall.near(spot), pal)
	check(pal.state == "gesto" and pal.line != before, "não cumprimentou")
	for i in 100:
		hall.tick(0.05, spot)
	check_eq(pal.facing, 0, "não olhou para quem chegou")
