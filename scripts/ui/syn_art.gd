extends RefCounted
const Fight := preload("res://scripts/combat/syn_ice.gd")
const ROOT := "res://assets/syn/"
static var textures := {}

static func art(path: String) -> Texture2D:
	if not textures.has(path):
		textures[path] = load(ROOT + path + ".png")
	return textures[path]

static func pose(body: Sprite2D, e: Dictionary, time: float, dead: bool) -> void:
	body.visible = not dead or e.attack=="fim"
	if not body.visible:
		return
	body.material = null
	body.get_child(0).visible = false
	body.position = e.pos
	body.scale = Vector2.ONE*0.65
	body.flip_h = false
	var move: String = e.attack
	var age: float = maxf(0.0,e.span-e.timer)
	var flavor: String = e.syn.flavor
	var row := 0
	var path := ""
	var fps := 16
	var pivot := Vector2(96,104)
	var loop := false
	if flavor!="" or (not e.raged and move==""):
		path = "original/"+("limao" if flavor=="" else flavor)
		if flavor=="limao":
			body.scale *= 0.55
		row = 1 if absf(e.dir.y)>0.65 else (2 if e.dir.x>0 else 3)
		if flavor=="" and e.syn.cycle==0:
			row = 0
		pivot = Vector2(48,76)
		fps = 10
		loop = true
	elif move=="invocar":
		path = "original/invocar"
		pivot = Vector2(80,84)
		fps = 10
	elif move in ["explosao","renascer"]:
		path = "virada/"+move
		fps = 10 if move=="explosao" else 16
	elif not e.raged:
		path = "fase1/"+move
		body.flip_h = e.dir.x<0
		fps = 10
	elif move=="poca":
		path = "fx/poca"
		loop = true
	elif move=="":
		path = "fase2/andar_frente" if absf(e.dir.y)>0.65 else ("fase2/andar_direita" if e.dir.x>0 else "fase2/andar_esquerda")
		loop = true
	else:
		path = "fase2/"+("parado" if move=="barra" else move)
		body.flip_h = move in ["braco_de_chiclete","mao_de_pilao"] and e.dir.x<0
		loop = move=="vulneravel"
	var tex := art(path)
	var cols := tex.get_width()/int(pivot.x*2)
	body.frame = 0
	body.texture = tex
	body.hframes = cols
	body.vframes = 8 if pivot.x==48 else 1
	body.offset = Vector2(0,tex.get_height()/float(body.vframes)*0.5-pivot.y+3)
	body.frame = row*cols+(int(time*fps)%cols if loop else mini(cols-1,int(age*fps)))
	body.modulate = Color.WHITE
	if e.syn.has("buffs") and not e.syn.buffs.is_empty():
		body.modulate = Color(1.25,1.0,1.1,1.0)
	if e.attack=="vulneravel":
		body.modulate = Color(0.85,0.9,1.35)

static func fx(node: Node2D, path: String, at: Vector2, time: float) -> void:
	var frame := int(time*10)%8
	node.draw_texture_rect_region(art("fx/"+path),Rect2(at-Vector2(62.4,67.6),Vector2(124.8,83.2)),Rect2(frame*192,0,192,128))

static func floor_fx(node: Node2D, e: Dictionary, time: float) -> void:
	if e.syn.flavor!="":
		return
	if e.syn.has("burst"):
		fx(node,"explosao",e.syn.burst[0],(0.5-e.syn.burst[1])*1.6)
	if e.attack=="gelo_e_limao" and e.span-e.timer<0.4:
		fx(node,"bolha",e.pos.lerp(e.spot,(e.span-e.timer)/0.4)+Vector2(0,-10),time)
	for pool: Array in e.syn.pools:
		fx(node,"poca",pool[0],time)
	var age: float = e.span-e.timer
	var move: String = e.attack
	if move not in Fight.MOVES:
		return
	var delay: float = Fight.MOVES[move][1]
	var warn := Color("ff9e59")
	if move=="abducao" and age>=delay and age<1.125:
		var at: Vector2 = e.pos.lerp(e.spot,(age-delay)/0.685)
		fx(node,"feixe",at,time)
		fx(node,"disco",at,time)
		node.draw_arc(at,54,0,TAU,36,Color.GREEN,1.0)
	if move=="ressaca_cosmica":
		for p: Vector2 in Fight.spikes(e):
			if age<delay:
				node.draw_arc(p,21,0,TAU,24,warn,1.5)
			elif age-delay<0.8:
				fx(node,"espinho",p,age-delay)
	if move=="estourou" and age>=delay:
		fx(node,"onda",e.pos,(age-delay)*2)
	if age>=delay:
		var elapsed := age-delay
		if move in ["braco_de_chiclete","mao_de_pilao"] and elapsed < 0.36:
			var radius := 28.0 if move=="mao_de_pilao" else 14.0
			var color := Color(0.78,1.0,0.13,1.0-elapsed/0.36)
			node.draw_arc(e.spot,radius*(0.4+elapsed*1.65),0,TAU,30,color,2)
			if move=="braco_de_chiclete":
				node.draw_line(e.pos,e.spot,color,4)
		return
	if move=="braco_de_chiclete":
		node.draw_line(e.pos,e.spot,Color(1,0.4,0.2,0.28),26)
		node.draw_line(e.pos,e.spot,warn,2)
	var radii := {"mao_de_pilao":28,"pulinho_gasoso":26,"gelo_e_limao":23,"estourou":54,"ressurgir":36,"abducao":54}
	if radii.has(move):
		var center: Vector2 = e.pos if move in ["estourou","ressurgir"] else e.spot
		node.draw_circle(center,radii[move]*age/delay,Color(1,0.4,0.2,0.24))
		node.draw_arc(center,radii[move],0,TAU,36,warn,1.5)
