extends Node
## Quanto uma expedição rende em moedas, para acertar preços e prêmios em
## balance.json. Abre as masmorras de verdade, soma o que cada criatura deixaria
## e o prêmio do fim, sem baús nem perks. Só imprime a tabela, não é um teste.
##   godot --headless --path . res://tests/medir_moedas.tscn -- --voltas=12

const LEVELS := [1, 10, 20]

var _turns := 12


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--voltas="):
			_turns = maxi(1, int(arg.trim_prefix("--voltas=")))
	var pid := GameSession.local_player_id
	var character := ModuleRegistry.get_module("character")
	var world := ModuleRegistry.get_module("world")
	character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	GameSession.receive_remote_intent(Intent.make("character.perform_ritual", pid, 1, {"name": "Zefa", "lineage": "crianca"}), pid)
	world.enter_village(pid, "ardor", 5)
	print("expedição;dificuldade;nível;criaturas;moedas das criaturas;prêmio do fim;total;ferro bruto vendido")
	for def in DataRegistry.list_defs("expeditions"):
		if def.get("arena", false):
			continue
		for mode: String in DungeonDifficulty.ORDER:
			for level: int in LEVELS:
				character.sheet(pid).progression.level = level
				_measure(def, mode, level, pid)
	world.leave()
	get_tree().quit()


func _measure(def: Dictionary, mode: String, level: int, pid: String) -> void:
	var world := ModuleRegistry.get_module("world")
	var combat := ModuleRegistry.get_module("combat")
	var purse := DataRegistry.get_def("balance", "moedas")
	var iron := DataRegistry.get_def("materials", "ferro_bruto")
	var foes := 0
	var coins := 0.0
	var ore := 0.0
	var prize := 0.0
	for turn in _turns:
		if def.get("classic", false):
			world.travel_to("masmorra", mode)
		else:
			world.start_expedition(def.id, turn * 977 + 1, mode)
		for number in range(1, int(def.floors) + 1):
			if number > 1:
				world._open_floor(def.id, number)
			combat.tick(0.0)
			for room: Dictionary in world.map.rooms:
				if room.kind not in DungeonMap.FIGHTS:
					continue
				world.place(pid, VillageMap.center_of(room.rect.get_center()))
				combat._start_room(world.map, room, pid)
				while combat.waves.pending():  # chama todas as ondas da sala
					for eid: String in room.enemies:
						combat.enemies[eid].state = combat.State.DEFEATED
					combat.waves.tick(1.0)
				for eid: String in room.enemies:
					var e: Dictionary = combat.enemies[eid]
					var elite: bool = e.def.get("elite", false)
					foes += 1
					coins += float(e.def.xp) * int(e.level) * float(purse.per_xp) * (float(purse.elite_mult) if elite else 1.0) * combat.difficulty().coins
					ore += float(iron.price) * (2.0 if elite else float(iron.drop_pct) * float(e.share) / 100.0)
		prize += float(DungeonRun._rules().prize.B) * float(DungeonRun._rules().coins) * int(def.floors) * combat.difficulty().coins
		world.travel_to("vila")
		combat.tick(0.0)
	var n := float(_turns)
	print("%s;%s;%d;%.0f;%.0f;%.0f;%.0f;%.0f" % [def.id, mode, level, foes / n, coins / n, prize / n, (coins + prize) / n, ore / n])
