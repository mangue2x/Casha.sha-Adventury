class_name PlazaBand
extends Node
## Módulo 09 — a banda da praça da Vila Inicial. O forró chega baixo de longe e
## inteiro ao lado do Mestre Sanfona. Toca pelo MusicManager, então a música de
## base espera e volta de onde parou. Até a pessoa achar o fole, só a zabumba e o
## triângulo tocam. De noite e na chuva, a banda descansa.

const LEADER := "mestre_sanfona"
const MEMBERS: Array[String] = [LEADER, "ze_zabumba", "chico_triangulo"]
const QUEST := "fole_perdido"
const FULL := "bom_dia_patrao"
const HALF := "bom_dia_sem_fole"
const NEAR := 116.0  # distância em que a música começa a chegar
const FAR := 146.0   # e em que some; a folga evita trocar na beirada
const CLOSE := 32.0  # até aqui ela toca inteira
const FIRST_HOUR := 7.0
const LAST_HOUR := 22.0
const RAIN: Array[String] = ["chuva", "tempestade"]
const EVERY := 0.1

var _scene: Node
var _wait := 0.0
var _on := false


static func create(scene: Node) -> PlazaBand:
	var b := PlazaBand.new()
	b._scene = scene
	return b


## A banda está tocando agora?
static func playing() -> bool:
	var sky := ModuleRegistry.get_module("sky")
	return sky.between(FIRST_HOUR, LAST_HOUR) and sky.weather() not in RAIN


static func has_bellows(player_id: String) -> bool:
	return ModuleRegistry.get_module("quests").is_done(player_id, QUEST)


static func from_leader(distance: float, on := false) -> float:
	return -1.0 if distance > (FAR if on else NEAR) else clampf(inverse_lerp(FAR, CLOSE, distance), 0.0, 1.0)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or Transitions.busy:
		return
	_wait = EVERY
	var open := openness()
	if open >= 0.0:
		MusicManager.claim(self, FULL if has_bellows(GameSession.local_player_id) else HALF, open)
	elif _on:
		MusicManager.release(self)
	_on = open >= 0.0
	_dance()


## De 0 (longe) a 1 (ao lado), ou -1 quando não se ouve a banda.
func openness() -> float:
	var world := ModuleRegistry.get_module("world")
	if world.map == null or not world.map.npcs.has(LEADER) or _scene.inventory is RoomPanel or MusicManager.fighting() or not playing():
		return -1.0
	var me: Vector2 = world.actor(GameSession.local_player_id).get("position", Vector2.INF)
	return from_leader(me.distance_to(VillageMap.center_of(world.map.npcs[LEADER])), _on) if me.is_finite() else -1.0


## Quem está tocando mexe no instrumento.
func _dance() -> void:
	for id in MEMBERS:
		var who: AnimatedSprite2D = _scene.people.get(id)
		if not is_instance_valid(who):
			continue
		var step := "gesto_down" if playing() and (id != LEADER or has_bellows(GameSession.local_player_id)) else "idle_down"
		if who.animation != step:
			who.play(step)
