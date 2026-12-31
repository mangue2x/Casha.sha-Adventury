class_name MusicDirector
extends RefCounted
## Módulo 09 — lê o jogo e diz o que a música deve fazer. Só lê: cada aparelho
## decide sozinho, com o estado que já tem, e nada de áudio passa pela rede.


## Situações que acontecem agora. A de maior prioridade em music_states.json vence.
static func happening(scene: Node, world: GameModule, scenery: GameModule) -> Array[String]:
	var out: Array[String] = []
	if world.map == null:
		if not scene is OpeningScreen:
			out.append("salao" if scene != null and scene.get("lobby") == true else "titulo")
		return out
	if mood(scene) == "resultado":
		out.append("resultado")
	var dungeon := world.map as DungeonMap
	if dungeon == null:
		out.append("vila" if world.map.area == "vila" else "exploracao")
		if scenery.inside.has(GameSession.local_player_id):
			out.append("interior")
		return out
	out.append("masmorra")
	for room in dungeon.rooms:
		if room.kind == "chefe" and room.closed:
			out.append("chefe")
			if Olorff.at_rematch():
				out.append(_rematch(ModuleRegistry.get_module("combat")))
		elif room.kind == "chefe" and room.cleared:
			out.append("chefe_vencido")
	return out


## Silêncio enquanto ele nasce e enquanto batem na porta; a festa traz o xote.
static func _rematch(combat: GameModule) -> String:
	for e: Dictionary in combat.enemies.values():
		if Olorff.is_one(e) and e.state != combat.State.DEFEATED:
			if e.pose in ["festa", "minha", "sai"]:
				return "festa"
			return "suspense" if Olorff.theft(e) != "" or e.pose in Olorff.COMEBACK or not e.has("ol") and e.state == combat.State.IDLE else "chefe"
	return "festa"


static func pick(states: Array[String]) -> String:
	var best := ""
	for id in states:
		if best == "" or priority(id) > priority(best):
			best = id
	return best


static func priority(id: String) -> int:
	return int(DataRegistry.get_def("music_states", id).priority)


## A cena diz o que cobre a tela: "resultado", "menu", "conversa" ou "".
static func mood(scene: Node) -> String:
	return scene.music_mood() if scene != null and scene.has_method("music_mood") else ""


## Intensidade da luta em volta deste jogador, de 0 a 100.
static func intensity(world: GameModule, combat: GameModule, pid: String) -> float:
	if world.map == null or world.map.area == "vila":
		return 0.0
	var rules := DataRegistry.get_def("music_rules", "intensidade")
	var here: Vector2 = world.actor(pid).get("position", Vector2.ZERO)
	var crowd := 0.0
	var total := 0.0
	for e: Dictionary in combat.enemies.values():
		var away := here.distance_to(e.pos)
		if e.state in [combat.State.DEFEATED, combat.State.IDLE, combat.State.PATROL] or away > float(rules.range) or float(e.get("fades", 0.0)) > 0.0:
			continue
		if e.def.behavior == "chefe":
			total += float(rules.boss) + (float(rules.enraged) if e.raged else 0.0)
		else:
			crowd += float(rules.enemy) + (float(rules.elite) if not e.get("elite", "").is_empty() else 0.0)
		if away < float(rules.near):
			crowd += float(rules.near_bonus)
	if not combat.waves.view.is_empty():
		crowd += float(rules.enemy)  # entre duas ondas a luta continua
	total += minf(crowd, float(rules.enemies_max))
	if combat.domain.owner != "":
		total += float(rules.domain)
	if total <= 0.0:
		return 0.0  # sem luta por perto, pouca vida não é batalha
	total += minf(combat.shots.size() * float(rules.shot), float(rules.shots_max))
	var me: Dictionary = combat.player(pid)
	if not me.is_empty():
		if float(me.hp) <= float(me.max_hp) * float(rules.low_life):
			total += float(rules.low_life_bonus)
		if me.power != "":
			total += float(rules.power)
	for other: String in world.player_ids():
		if other != pid and combat.player(other).get("down", false):
			total += float(rules.friend_down)
			break
	return clampf(total, 0.0, 100.0)
