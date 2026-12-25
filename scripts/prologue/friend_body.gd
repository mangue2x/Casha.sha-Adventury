class_name FriendBody
extends AnimatedSprite2D
## Módulo 09 — um amigo do salão nas cenas da abertura: o mesmo desenho, ou a roupa
## que a pessoa escolheu para ele no Ateliê. A posição é a dos pés.

const ART := "res://assets/lobby/amigos/%s.png"
const FEET := Vector2(0, -6)
const SPEED := 60.0

var id := ""
var goal := Vector2.INF
var facing := "down"
var fallen := false


static func sheet(friend: String) -> Texture2D:
	var look: Dictionary = ModuleRegistry.get_module("character").friend_look(friend)
	var worn := Casual.sheet(look) if not look.is_empty() else null
	return worn if worn != null else Hd.sheet(ART % friend)


static func create(friend: String, at: Vector2, parent: Node) -> FriendBody:
	var b := FriendBody.new()
	b.id = friend
	b.position = at
	b.offset = FEET
	b.sprite_frames = CharacterSpriteBuilder.build(sheet(friend))
	parent.add_child(b)
	b.play("idle_down")
	b.frame = randi() % 2
	return b


## A roda: os amigos e mais uns curiosos da rua, todos virados para `middle`.
static func ring(corner: Vector2, middle: Vector2, parent: Node) -> Array[FriendBody]:
	var out: Array[FriendBody] = []
	var roda := PrologueModule.def("roda")
	for f: Array in roda.crowd:
		out.append(create(f[0], corner + Vector2(f[1], f[2]), parent))
	for i: int in roda.strangers.size():
		var b := FriendBody.new()
		b.position = corner + Vector2(roda.strangers[i][0], roda.strangers[i][1])
		b.offset = FEET
		b.sprite_frames = CharacterSpriteBuilder.build(Casual.sheet(stranger(i)))
		parent.add_child(b)
		out.append(b)
	for b in out:
		b.look(middle)
		b.pose("idle_" + b.facing)
	return out


## A roupa de um curioso, sempre a mesma para o mesmo número.
static func stranger(number: int) -> Dictionary:
	var luck := RandomNumberGenerator.new()
	luck.seed = 7001 + number * 131
	var worn: Dictionary = Casual.FIRST.duplicate()
	for part: String in ["Pele", "Cabelo", "Camisa", "Pernas", "Calçados"]:
		var options := Casual.pieces(part, "", "Casual")
		if options.is_empty():
			options = Casual.pieces(part)
		worn[part] = options[luck.randi() % options.size()].id
	return worn


func look(at: Vector2) -> void:
	facing = CharacterSpriteBuilder.direction_from_vector(at - position, facing)


## No chão, de lado.
func fall(down := true) -> void:
	fallen = down
	rotation = -PI / 2.0 if down else 0.0
	offset = Vector2(4, 0) if down else FEET
	pose("idle_down")


func pose(anim: String) -> void:
	if animation != anim or not is_playing():
		play(anim)


## Anda até `goal`. Devolve true quando chegou.
func walk(delta: float, speed := SPEED) -> bool:
	if fallen:
		return true
	var there := goal == Vector2.INF or position.distance_to(goal) < 1.0
	if there:
		goal = Vector2.INF
	else:
		look(goal)
		position = position.move_toward(goal, speed * delta)
	pose(("idle_" if there else "walk_") + facing)
	return there
