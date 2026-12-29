extends TestCase
## Módulo 04: onde cada morador da Vila Inicial fica em cada hora.

const Clock := preload("res://scripts/scenery/sky_module.gd")
const REGIONS: Array[String] = ["ardor", "sylvan", "aquaris"]


## Relógio parado numa hora, com o clima que o teste quer.
class Still extends Clock:
	var now := 8.0
	var rain := false

	func hour() -> float:
		return now

	func weather() -> String:
		return "chuva" if rain else "sol"


func _residents() -> Array:
	return DataRegistry.list_defs("npcs").filter(func(n: Dictionary) -> bool: return n.has("routine"))


func test_every_place_can_be_reached() -> void:
	check(_residents().size() >= 5, "ninguém tem rotina")
	var sky := Still.new()
	for region in REGIONS:
		for world_seed in 12:
			var map := VillageMap.generate(region, world_seed * 7919 + 3)
			for hour in 48:
				sky.now = hour / 2.0
				Routines.follow(map, sky)
				var cells := {}
				for id: String in map.npcs:
					check_eq(map.npcs[id], Routines.cell_for(id, sky), "%s, %s h, %s" % [id, sky.now, region])
					check(not cells.has(map.npcs[id]), "dois moradores no mesmo lugar às %s h" % sky.now)
					cells[map.npcs[id]] = true
			var walk := map.reachable_from(map.spawn)
			for npc: Dictionary in _residents():
				var from: Vector2i = VillageMap.NPC_CELLS[npc.id]
				for part: Dictionary in npc.routine:
					var to := Vector2i(part.cell[0], part.cell[1])
					check([Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT].any(func(s: Vector2i) -> bool: return walk.has(to + s)),
						"ninguém chega a %s em %s" % [npc.id, to])
					check(not Routines.path(map, from, to).is_empty(), "%s sem caminho até %s" % [npc.id, to])


func test_the_day_and_the_rain() -> void:
	var sky := Still.new()
	var map := VillageMap.generate("ardor", 99)
	Routines.follow(map, sky)
	check_eq(map.npcs, VillageMap.NPC_CELLS, "de manhã, cada um no seu lugar")
	sky.now = 19.0
	Routines.follow(map, sky)
	check(map.npcs.ferreiro != VillageMap.NPC_CELLS.ferreiro and map.plaza.has(map.npcs.ferreiro), "o Ferreiro não foi à praça")
	check(map.is_free(VillageMap.NPC_CELLS.ferreiro) and not map.is_free(map.npcs.ferreiro), "chão errado")
	sky.rain = true
	Routines.follow(map, sky)
	check_eq(map.npcs.ferreiro, VillageMap.NPC_CELLS.ferreiro, "ficou na chuva")


func test_nobody_leaves_in_the_middle_of_a_talk() -> void:
	var sky := Still.new()
	var quests := ModuleRegistry.get_module("quests")
	var world := ModuleRegistry.get_module("world")
	world.enter_village("plr_teste", "ardor", 99)
	var map: VillageMap = world.map
	world.actor("plr_teste").position = VillageMap.center_of(VillageMap.NPC_CELLS.ferreiro + Vector2i.DOWN)
	sky.now = 19.0
	quests._talks["plr_teste"] = {"npc": "ferreiro", "node": "ola"}
	Routines.follow(map, sky)
	check_eq(map.npcs.ferreiro, VillageMap.NPC_CELLS.ferreiro, "saiu no meio da conversa")
	quests._talks.erase("plr_teste")
	Routines.follow(map, sky)
	check(map.npcs.ferreiro != VillageMap.NPC_CELLS.ferreiro, "não saiu depois")
	world.leave()


func test_the_walk_ends_at_the_cell() -> void:
	var sky := Still.new()
	var map := VillageMap.generate("ardor", 99)
	var who := AnimatedSprite2D.new()
	who.sprite_frames = CharacterComposer.npc_frames("ferreiro")
	var people := {"ferreiro": who}
	var walk := ResidentWalk.new()
	walk.arrive(map, people)
	sky.now = 19.0
	Routines.follow(map, sky)
	walk.refresh(0.1, map, people)
	check(walk.walking("ferreiro") and str(who.animation).begins_with("walk_"), "não andou")
	for i in 900:
		walk.refresh(1.0 / 30.0, map, people)
	check_eq(who.position, VillageMap.center_of(map.npcs.ferreiro))
	check(not walk.walking("ferreiro") and who.animation == "idle_down", "não voltou ao repouso original")
	who.free()


## Um quadro curto que quase chega ao destino não deixa o morador fora do lugar.
func test_the_walk_ends_exactly_on_the_cell() -> void:
	var goal := VillageMap.center_of(Vector2i(36, 22))
	var who := AnimatedSprite2D.new()
	who.sprite_frames = CharacterComposer.npc_frames("ferreiro")
	who.position = goal - Vector2(0.004, 0.0)
	var walk := ResidentWalk.new()
	var left: Array[Vector2i] = [Vector2i(36, 22)]
	walk._paths["ferreiro"] = left
	walk._step("ferreiro", who, 0.001)
	check(not walk.walking("ferreiro"), "chegou")
	check_eq(who.position, goal)
	who.free()
