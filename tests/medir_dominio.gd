extends Node
## Mede quanto tempo de luta a barra do domínio leva para encher, com e sem o
## poder de raça. O herói anda até a criatura mais próxima e não para de bater.
##   godot --headless --path . res://tests/medir_dominio.tscn -- [--linhagem=taroba] [--arma=espada] [--nivel=10]
## Cada opção reduz as combinações, para dividir a medição em processos paralelos.

const STEP := 0.05
const SEEDS := [3, 7, 11]
const ROOM_LIMIT := 90.0

var world: GameModule
var combat: GameModule
var character: GameModule
var pid := ""
var seq := 0


func _ready() -> void:
	Roster.pretend(DataRegistry.list_ids("lineages"), true)
	await get_tree().process_frame
	world = ModuleRegistry.get_module("world")
	combat = ModuleRegistry.get_module("combat")
	character = ModuleRegistry.get_module("character")
	print("personagem nivel arma poder | cargas por sala | segundos de luta por carga | % por s normal / transformado")
	for lineage: String in _only("linhagem", ["mendigo", "taroba"]):
		for level: String in _only("nivel", ["10", "25"]):
			for weapon: String in _only("arma", ["punhos", "espada"]):
				for power: bool in [false, true]:
					measure(lineage, int(level), weapon, power)
	get_tree().quit()


func _only(option: String, all: Array) -> Array:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % option):
			return [arg.get_slice("=", 1)]
	return all


func send(action: String, payload := {}) -> Dictionary:
	seq += 1
	return GameSession.receive_remote_intent(Intent.make(action, pid, seq, payload), pid)


func measure(lineage: String, level: int, weapon: String, power: bool) -> void:
	var gained := [0.0, 0.0]
	var time := [0.0, 0.0]
	var rooms := 0
	for number: int in SEEDS:
		seq = 0
		pid = Ids.new_id(Ids.PREFIX_PLAYER)
		character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
		send("character.perform_ritual", {"name": "Zé", "lineage": lineage})
		character.sheet(pid).progression.level = level
		ModuleRegistry.get_module("quests")._quests_of(pid)["feijao_farinha" if lineage == "mendigo" else "inferno_baiano"] = {"step": 2, "done": true}
		world.enter_village(pid, "ardor", 5)
		if weapon != "punhos":
			ModuleRegistry.get_module("forge").add_weapon(pid, weapon, "compra")
			send("combat.equip", {"weapon": weapon, "slot": 0})
		world.start_expedition("ruinas_fumaca", number)
		combat.rng.seed = number
		combat.tick(0.01)
		for room: Dictionary in world.map.rooms:
			if room.kind in DungeonMap.FIGHTS and room.kind not in ["chefe", "subchefe"]:
				rooms += 1
				fight(room, power, gained, time)
		world.leave()
		combat.tick(0.0)
		character.unload_all()
	var total: float = gained[0] + gained[1]
	print("%s %d %s %s | %.2f | %.0f | %.1f / %.1f" % [lineage, level, weapon, "com" if power else "sem", total / 100.0 / rooms,
		(time[0] + time[1]) / maxf(0.01, total / 100.0), gained[0] / maxf(0.01, time[0]), gained[1] / maxf(0.01, time[1])])


func fight(room: Dictionary, power: bool, gained: Array, time: Array) -> void:
	world.actor(pid).position = VillageMap.center_of(room.rect.get_center())
	var spent := 0.0
	var idle := 0.0  # sem acertar nem apanhar: uma parede está no meio
	while not room.cleared and spent < ROOM_LIMIT:
		var p: Dictionary = combat.player(pid)
		p.hp = maxf(p.hp, p.max_hp * 0.5)  # apanha, mas não cai no meio da medição
		p.alcoholism = p.max_alcoholism
		if power and p.power == "" and p.power_rest <= 0.0:
			send("combat.power")
		var foe := closest()
		if not foe.is_empty():
			var me: Vector2 = world.actor(pid).position
			if idle > 1.5:
				world.actor(pid).position = foe.pos + Vector2(12, 0)
				idle = 0.0
			elif me.distance_to(foe.pos) > 18.0:
				world.actor(pid).position = me.move_toward(foe.pos, 80.0 * STEP)
		p.attacking = true
		var before := 1 if p.power != "" else 0
		combat.domain.players[pid].charge = 0.0
		combat.tick(STEP)
		gained[before] += combat.domain.players[pid].charge
		time[before] += STEP
		idle = idle + STEP if combat.domain.players[pid].charge <= 0.0 else 0.0
		spent += STEP


func closest() -> Dictionary:
	var best := {}
	var reach := INF
	for foe: Dictionary in combat.enemies.values():
		var away: float = world.actor(pid).position.distance_to(foe.pos)
		if foe.hp > 0 and foe.state != combat.State.DEFEATED and away < reach:
			best = foe
			reach = away
	return best
