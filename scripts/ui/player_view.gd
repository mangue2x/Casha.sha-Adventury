class_name PlayerView
extends AnimatedSprite2D
## Módulo 09 — desenha um jogador: corpo, arma na mão e efeitos visuais dos
## elixires. Serve para o jogador local e para os amigos da sala. Só lê estado.

const FONT := preload("res://assets/ui/fonte_pixel.fnt")
const FACING := {"down": Vector2.DOWN, "up": Vector2.UP, "left": Vector2.LEFT, "right": Vector2.RIGHT}
const WEAPON_FRAMES := 12
const WEAPON_FPS := 16.0
const COPIES := 3
const OFFSET := Vector2(0, -6)
const FORM_OFFSET := Vector2(0, -22)  # quadro de 48, com os pés no mesmo ponto

var pid := ""
var held := Sprite2D.new()
var twin: Sprite2D  # a segunda arma da Hora Extra
var cry := Sprite2D.new()  # onda do Choro, atrás do corpo
var copies: Array[AnimatedSprite2D] = []

var _world: GameModule = ModuleRegistry.get_module("world")
var _combat: GameModule = ModuleRegistry.get_module("combat")
var _alchemy: GameModule = ModuleRegistry.get_module("alchemy")


## Cria o jogador dentro de um nó com ordenação por profundidade.
static func create(player_id: String, parent: Node2D) -> PlayerView:
	var view := PlayerView.new()
	view.pid = player_id
	var identity: Dictionary = ModuleRegistry.get_module("character").sheet(player_id).identity
	view.sprite_frames = CharacterSpriteBuilder.build(CharacterComposer.base_sheet(identity))
	CharacterSpriteBuilder.merge(view.sprite_frames,
		CharacterSpriteBuilder.build_actions(CharacterComposer.action_sheet(identity)))
	var own := CharacterComposer.own_sheet(identity)
	if own != null:
		CharacterSpriteBuilder.add_dodge(view.sprite_frames, CharacterComposer.pick_columns(own, CharacterComposer.OWN_DODGE))
	# Todos levam as formas: a Mão Leve copia o poder dos outros.
	for d in DataRegistry.list_defs("powers"):
		if d.has("form"):
			CharacterSpriteBuilder.add_form(view.sprite_frames, d.id, d.form)
	view.offset = OFFSET
	parent.add_child(view)
	for i in COPIES:
		var copy := AnimatedSprite2D.new()
		copy.sprite_frames = view.sprite_frames
		copy.offset = view.offset
		copy.modulate.a = 0.6
		parent.add_child(copy)
		view.copies.append(copy)
	view.cry.texture = load("res://assets/effects/choro.png")
	view.cry.hframes = 4
	view.cry.scale = Vector2(2, 2)
	view.cry.position = Vector2(0, -10)
	view.cry.show_behind_parent = true
	view.add_child(view.cry)
	view.held.texture = load("res://assets/weapons/ataque/espada.png")
	view.held.hframes = WEAPON_FRAMES
	view.held.centered = false
	view.held.offset = Vector2(-10, -16)  # o cabo fica na mão
	view.held.position = Vector2(0, -5)
	view.add_child(view.held)
	view.twin = view.held.duplicate()
	view.add_child(view.twin)
	if player_id != GameSession.local_player_id:
		view._add_name(str(identity.name))
	return view


func _add_name(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", Color("9ce6d1"))
	l.add_theme_color_override("font_shadow_color", Color("1b1424"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size.x = 100
	l.position = Vector2(-50, -28)
	add_child(l)


## Tira do mapa o jogador e as cópias dele.
func remove() -> void:
	for copy in copies:
		copy.queue_free()
	queue_free()


func refresh(time: float) -> void:
	var a: Dictionary = _world.actor(pid)
	if a.is_empty():
		return
	position = a.position
	var dodging: bool = a.dodge_left > 0.0
	var moving: bool = dodging or a.dir != Vector2.ZERO
	var p: Dictionary = _combat.player(pid)
	var attacking: bool = p.get("attack_left", 0.0) > 0.0
	var facing: String = a.facing
	if attacking:
		facing = CharacterSpriteBuilder.direction_from_vector(p.attack_dir, facing)
	var formed: bool = RacePowers.def(p.get("power", "")).has("form")
	offset = FORM_OFFSET if formed else OFFSET
	if formed:
		if RacePowers.form(p).is_empty():
			play(p.power + "_montagem")
		else:
			play("%s_%s_%s" % [p.power, "atacar" if attacking and not dodging else ("walk" if moving else "idle"), facing])
	elif p.get("down", false):
		play("queda_down")
	elif attacking and not dodging:
		play("atacar_" + facing)
	elif dodging and sprite_frames.has_animation("esquiva_" + facing):
		play("esquiva_" + facing)
	else:
		play(("walk_" if moving else "idle_") + facing)
	_draw_weapon(p, facing, dodging)
	speed_scale = 2.0 if dodging else (1.4 if a.run else 1.0)
	cry.visible = p.get("power", "") == "choro"
	cry.frame = int(time * 7.0) % 4
	var power := RacePowers.def(p.get("power", ""))
	modulate = Color(str(power.get("tint", "ffffff")))
	modulate.a = 0.6 if dodging else (0.35 if _alchemy.has_visual(pid, "fantasma") or p.get("mist_left", 0.0) > 0.0 else 1.0)
	var size: Array = power.get("scale", [1, 1])
	scale = Vector2(size[0], size[1]) * (1.7 if _alchemy.has_visual(pid, "gigante") else 1.0)
	var show_copies: bool = _alchemy.has_visual(pid, "copias")
	for i in copies.size():
		copies[i].visible = show_copies
		copies[i].offset = offset
		if show_copies:
			copies[i].position = a.position + Vector2.from_angle(time * 1.5 + TAU * i / copies.size()) * 26.0
			copies[i].play(animation)


## Arma na mão fora da vila. No ataque, a animação começa no quadro do golpe,
## porque o dano já foi aplicado pelo host.
func _draw_weapon(p: Dictionary, facing: String, dodging: bool) -> void:
	held.visible = _world.map.area != "vila" and not dodging and not p.get("down", false) \
		and not RacePowers.def(p.get("power", "")).has("form")
	twin.visible = held.visible and p.get("power", "") == "hora_extra"
	if not held.visible:
		return
	var weapon: Dictionary = _combat.weapon(pid)
	var pose := int(weapon.strike_frame) + int(p.get("since_attack", 10.0) * WEAPON_FPS)
	var dir: Vector2 = FACING[facing]
	if pose < WEAPON_FRAMES:
		dir = p.attack_dir
	else:
		pose = 0
	held.texture = load("res://assets/weapons/ataque/%s.png" % weapon.sprite)
	held.frame = pose
	held.rotation = dir.angle()
	# O desenho aponta para a direita; à esquerda ele é virado para não ficar de ponta-cabeça.
	held.flip_v = dir.x < 0.0
	held.show_behind_parent = dir.y < -0.5
	if twin.visible:
		twin.texture = held.texture
		twin.frame = held.frame
		twin.rotation = held.rotation
		twin.flip_v = held.flip_v
		twin.show_behind_parent = held.show_behind_parent
		twin.position = held.position + dir.orthogonal() * 7.0
