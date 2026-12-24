extends Node
## Mede o dano por segundo de cada personagem com a mesma arma, contra uma
## criatura parada. Serve para comparar personagens depois de mexer nos números.
##   godot --headless --path . res://tests/medir_dano.tscn -- --arma=espada --nivel=10
## O jogador bate sem parar ou solta cada carga no meio da janela do Tapa da Mulesta,
## com um erro de tempo sorteado: bom (0,06 s), médio (0,15 s) ou ruim (0,30 s).
## O Alcoolismo fica cheio, os atributos do Ritual são iguais, e o Poder de Raça
## sai assim que recarrega.

const DT := 1.0 / 30.0
const STYLES := {"só golpes": -1.0, "bom": 0.06, "médio": 0.15, "ruim": 0.3}

var weapon := "espada"
var level := 10
var seconds := 60.0
var rounds := 4
var only: PackedStringArray = []
var plain := false  # sem as vantagens de crítico da Criança
var _seq := 0
@onready var _combat: GameModule = ModuleRegistry.get_module("combat")
@onready var _character: GameModule = ModuleRegistry.get_module("character")
@onready var _world: GameModule = ModuleRegistry.get_module("world")


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		if arg.begins_with("--arma="):
			weapon = value
		elif arg.begins_with("--nivel="):
			level = int(value)
		elif arg.begins_with("--rodadas="):
			rounds = int(value)
		elif arg.begins_with("--so="):
			only = value.split(",")
		elif arg == "--antes":
			plain = true
	if plain:
		var mods: Dictionary = DataRegistry.get_def("lineages", "crianca").mods
		mods.erase("flash_window_pct")
		mods.erase("crit_rest_s")
	print("DANO por segundo, em meios corações. Arma %s, nível %d" % [weapon, level])
	for lineage: String in DataRegistry.list_ids("lineages"):
		if not only.is_empty() and lineage not in only:
			continue
		var line := lineage.rpad(12)
		for style: String in STYLES:
			var sum := {"dano": 0.0, "flash": 0, "cargas": 0, "poder": 0.0}
			for i in rounds:
				var got := _fight(lineage, float(STYLES[style]), i)
				for key: String in sum:
					sum[key] += got[key]
			line += "%s %5.1f" % [style, sum.dano / rounds / seconds]
			if sum.cargas > 0:
				line += " (flash %d%%)" % roundi(100.0 * sum.flash / sum.cargas)
			line += " poder %d%%   " % roundi(100.0 * sum.poder / rounds / seconds)
		print(line)
	get_tree().quit()


func _send(pid: String, type: String, payload := {}) -> Dictionary:
	_seq += 1
	return GameSession.receive_remote_intent(Intent.make(type, pid, _seq, payload), pid)


func _enter(lineage: String) -> String:
	var pid := Ids.new_id(Ids.PREFIX_PLAYER)
	_character.load_sheet(Schema.new_player_save("cmp_0000000000000001", pid))
	_send(pid, "character.perform_ritual", {"name": "Tonho", "lineage": lineage})
	var sheet: Dictionary = _character.sheet(pid)
	var def := DataRegistry.get_def("lineages", lineage)
	for id: String in DataRegistry.list_ids("attributes"):
		sheet.progression.attributes[id] = 6 + (2 if id == def.primary else 1 if id == def.secondary else 0)
	for at in range(2, level + 1):
		CharacterRules._grow(sheet.progression.attributes, def, at)
	sheet.progression.level = level
	sheet.identity.weapon_specialty = ""
	if level >= 20:  # a missão da Vó Mulesta começa no nível 20
		sheet.journal["quests"] = {"tapa_mulesta": {"step": 1, "done": true}}
	_world.enter_village(pid, "ardor", 99)
	_world.travel_to("arredores")
	_combat.tick(0.0)
	_combat.enemies.clear()
	ModuleRegistry.get_module("forge").add_weapon(pid, weapon, "compra")
	_send(pid, "combat.equip", {"weapon": weapon, "slot": 0})
	return pid


func _fight(lineage: String, error: float, round_seed: int) -> Dictionary:
	var pid := _enter(lineage)
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + round_seed
	_combat.rng.seed = 7 + round_seed
	var p: Dictionary = _combat.player(pid)
	var spot: Vector2 = _world.actor(pid).position
	var foe: Dictionary = _combat.enemies[_combat.spawn_enemy("slime", spot + Vector2(16, 0))]
	foe.max_hp = 100000000
	foe.hp = foe.max_hp - 1
	var out := {"dano": 0.0, "flash": 0, "cargas": 0, "poder": 0.0}
	var aim := 0.0
	var time := 0.0
	while time < seconds:
		for id: String in _combat.enemies.keys():
			if id != foe.id:
				_combat.enemies.erase(id)
		_world.actor(pid).position = spot
		foe.pos = spot + Vector2(16, 0)
		_combat._set_state(foe, _combat.State.STUNNED, 9.0)
		p.alcoholism = p.max_alcoholism
		p.hp = p.max_hp
		if p.power == "" and p.power_rest <= 0.0:
			_send(pid, "combat.power")
		if error < 0.0:
			_send(pid, "combat.attack", {"hold": true})
		elif p.charge < 0.0:
			if p.cooldown <= 0.0 and _send(pid, "combat.charge", {"hold": true}).ok:
				var window := WeaponMoves.flash_window(pid)
				aim = maxf(0.05, rng.randfn((window[0] + window[1]) / 2.0, error))
		elif p.charge >= aim:
			var done := _send(pid, "combat.charge", {"hold": false})
			out.cargas += 1
			out.flash += int(done.changes.get("flash", false))
		if p.power != "":
			out.poder += DT
		_combat.tick(DT)
		time += DT
	out.dano = float(foe.max_hp - 1 - foe.hp)
	_world.leave()
	_combat.tick(0.0)
	_character.unload_all()
	return out
