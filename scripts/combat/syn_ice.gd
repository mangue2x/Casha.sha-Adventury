extends RefCounted
## O id publicado continua obelisco. Só o encontro das ruínas usa a troca de barra.
const BOTTLE := ["pulinho_gasoso", "pulinho_gasoso", "pulinho_gasoso", "sacode_e_abre", "gelo_e_limao", "invocar", "estourou"]
const ALIEN := ["braco_de_chiclete", "mao_de_pilao", "derreter", "open_bar", "abducao", "braco_de_chiclete", "ultimo_gole", "ressaca_cosmica"]
# Duração e instante do efeito, em segundos.
const MOVES := {
	"pulinho_gasoso":[0.8,0.6], "sacode_e_abre":[0.8,0.3], "gelo_e_limao":[0.8,0.4],
	"invocar":[0.8,0.79], "estourou":[0.8,0.4], "braco_de_chiclete":[1.5,0.56],
	"mao_de_pilao":[1.625,0.75], "derreter":[1.0,1.0], "poca":[1.1,1.1],
	"ressurgir":[1.25,0.56], "open_bar":[1.32,1.25], "abducao":[1.5,0.44],
	"ultimo_gole":[1.375,1.125], "ressaca_cosmica":[1.5,0.625], "vulneravel":[3.0,3.0],
	"explosao":[2.2,2.2], "renascer":[3.125,3.125], "barra":[1.0,1.0], "fim":[2.25,2.25]
}
const NEXT := {"explosao":"renascer","renascer":"barra","derreter":"poca","poca":"ressurgir","ressaca_cosmica":"vulneravel"}

static func start(e: Dictionary) -> void:
	e.syn = {"flavor":"", "pools":[], "buffs":{}, "cycle":0}
	e.cooldown = 0.85

static func locked(e: Dictionary) -> bool:
	return e.has("syn") and e.attack in ["explosao","renascer","barra","fim","poca"]

static func cast(c: GameModule, e: Dictionary, move: String) -> void:
	e.attack = move
	e.landed = false
	c._set_state(e, c.State.ATTACK, MOVES[move][0])

static func children(c: GameModule, e: Dictionary) -> Array:
	return c.enemies.values().filter(func(k: Dictionary) -> bool:
		return k.get("parent_syn","") == e.id and k.state != c.State.DEFEATED)

static func lethal(c: GameModule, e: Dictionary, pid: String, hit: Dictionary) -> void:
	for k: Dictionary in children(c,e):
		c._set_state(k,c.State.DEFEATED)
	e.syn.pools.clear()
	e.syn.buffs.clear()
	e.wounds.clear()
	e.syn.cycle = 0
	e.syn_kill = [pid,hit.category,hit.get("instance","")]
	for shot: Dictionary in c.shots:
		if shot.get("syn_owner","") == e.id:
			shot.expired_syn = true
			shot.left = 0.0
	cast(c,e,"fim" if e.raged else "explosao")

static func area(c: GameModule, e: Dictionary, at: Vector2, radius: float, power: float, pull := 0.0) -> void:
	var world := c._world() as GameModule
	for pid: String in world.player_ids():
		var a: Dictionary = world.actor(pid)
		if c.player(pid).get("down",true) or at.distance_to(a.position)>radius or world.is_dodging(pid):
			continue
		if pull>0.0:
			a.position = world.slide(a.position, (at-a.position).limit_length(pull), world.BODY, world.obstacles())
		if power>0.0:
			c._hurt_player(pid,e.level,c._enemy_damage(e)*power,e.def.element,e)

static func shoot(c: GameModule, e: Dictionary, count: int) -> void:
	for j in count:
		c._enemy_shot(e,e.dir.rotated((j-(count-1)*0.5)*0.28),0.85)
		c.shots.back().syn_owner = e.get("parent_syn",e.id)

static func summon(c: GameModule, e: Dictionary) -> void:
	if not children(c,e).is_empty():
		return
	var flavors := ["rosa","vermelho","tropical"]
	if e.raged:
		flavors.append("limao")
	for j in flavors.size():
		var offset := Vector2((j-1)*30,12) if j<3 else Vector2(0,-22)
		var pos: Vector2 = c._world().slide(e.pos,offset)
		var k: Dictionary = c.enemies[c.spawn_enemy("slime",pos,e.level)]
		k.parent_syn = e.id
		k.def = k.def.duplicate()
		k.def.shot_speed = 95.0
		k.syn = {"flavor":flavors[j]}
		k.hp = maxi(4,roundi(e.max_hp*0.065))
		k.max_hp = k.hp
		k.cooldown = 1.0
		c.join_room(k.id,e.id)

static func child(c: GameModule, k: Dictionary, foe: Dictionary, dt: float) -> void:
	var e: Dictionary = c.enemies.get(k.parent_syn,{})
	if e.is_empty() or e.hp<=0:
		c._set_state(k,c.State.DEFEATED)
		return
	if foe.is_empty() or e.attack=="ultimo_gole":
		return
	var f: String = k.syn.flavor
	var target: Vector2 = e.pos if f=="rosa" else foe.pos
	k.dir = k.pos.direction_to(target)
	var reach := 88 if f=="tropical" else 18
	if k.pos.distance_to(target)>reach:
		k.pos = c._world().slide(k.pos,k.dir*dt*43.0)
	if k.cooldown>0.0:
		return
	k.cooldown = 1.5
	match f:
		"rosa": e.hp = mini(e.max_hp,e.hp+2)
		"tropical": shoot(c,k,1)
		"vermelho":
			if foe.distance<24:
				e.syn["burst"] = [k.pos,0.5]
				area(c,k,k.pos,28,1.2)
				c._set_state(k,c.State.DEFEATED)
			else:
				k.cooldown = 0.1
		"limao": e.syn.pools.append([k.pos,2.0])

static func impact(c: GameModule, e: Dictionary) -> void:
	match e.attack:
		"pulinho_gasoso": area(c,e,e.pos,26,0.8)
		"sacode_e_abre": shoot(c,e,5)
		"gelo_e_limao": e.syn.pools.append([e.spot,4.0])
		"estourou": area(c,e,e.pos,54,1.0)
		"invocar","open_bar": summon(c,e)
		"braco_de_chiclete":
			for pid: String in c._world().player_ids():
				var a: Dictionary = c._world().actor(pid)
				if c.player(pid).get("down",true) or c._world().is_dodging(pid):
					continue
				var near := Geometry2D.get_closest_point_to_segment(a.position,e.pos,e.spot)
				if near.distance_to(a.position)<14:
					c._hurt_player(pid,e.level,c._enemy_damage(e),e.def.element,e)
					a.position = c._world().slide(a.position,(e.pos-a.position).limit_length(34.0))
		"mao_de_pilao":
			area(c,e,e.spot,28,1.5)
			for j in 4:
				c._enemy_shot(e,Vector2.RIGHT.rotated(j*PI/2),0.65)
				c.shots.back().pos = e.spot
				c.shots.back().syn_owner = e.id
		"ressurgir": area(c,e,e.pos,36,1.3)
		"ultimo_gole":
			for k: Dictionary in children(c,e):
				e.syn.buffs[k.syn.flavor] = 8.0
				if k.syn.flavor=="rosa":
					e.hp = mini(e.max_hp,e.hp+roundi(e.max_hp*0.12))
				c._set_state(k,c.State.DEFEATED)
		"ressaca_cosmica":
			for p: Vector2 in spikes(e):
				area(c,e,p,21,1.4)
	if e.attack in ["mao_de_pilao","braco_de_chiclete","ressurgir"]:
		if e.syn.buffs.has("tropical"):
			shoot(c,e,3)
		if e.syn.buffs.has("vermelho"):
			area(c,e,e.pos,48,1.0)

static func spikes(e: Dictionary) -> Array:
	var a := [e.spot]
	for j in 6:
		a.append(e.spot+Vector2.RIGHT.rotated(j*PI/3)*48.0)
	return a

static func tick(c: GameModule, e: Dictionary, dt: float) -> void:
	var foe: Dictionary = c._nearest_player(e.pos)
	if e.syn.flavor!="":
		child(c,e,foe,dt)
		return
	if e.syn.has("burst"):
		e.syn.burst[1] -= dt
		if e.syn.burst[1] <= 0:
			e.syn.erase("burst")
	for key: String in e.syn.buffs.keys():
		e.syn.buffs[key]-=dt
		if e.syn.buffs[key]<=0:
			e.syn.buffs.erase(key)
	for pool: Array in e.syn.pools.duplicate():
		pool[1]-=dt
		if pool[1]<=0:
			e.syn.pools.erase(pool)
			continue
		for pid: String in c._world().player_ids():
			if pool[0].distance_to(c._world().actor(pid).position)<23 and not c._world().is_dodging(pid):
				c.player(pid).snare = 0.3
	if e.attack=="":
		if foe.is_empty():
			return
		e.dir = e.pos.direction_to(foe.pos) if foe.distance > 0.01 else Vector2.DOWN
		if e.cooldown>0:
			e.state = c.State.CHASE
			if foe.distance < 20.0:
				e.pos = c._world().slide(e.pos, -e.dir * minf(20.0 - foe.distance, dt * 45.0))
			elif foe.distance>28:
				e.pos = c._world().slide(e.pos,e.dir*c._speed(e)*dt*(1.65 if e.syn.buffs.has("limao") else 1.0))
			return
		var moves := ALIEN if e.raged else BOTTLE
		var move: String = moves[e.syn.cycle % moves.size()]
		e.syn.cycle+=1
		e.spot = foe.pos
		if move=="pulinho_gasoso":
			e.spot = c._world().slide(e.pos, e.dir * clampf(foe.distance - 14.0, 0.0, 54.0))
		if move in ["mao_de_pilao","braco_de_chiclete"]:
			e.spot = e.pos+e.dir*(32 if move=="mao_de_pilao" else 52)
		cast(c,e,move)
	var age: float = e.span-e.timer
	if e.attack=="pulinho_gasoso" and age<0.61:
		e.pos = e.pos.move_toward(e.spot,dt*100)
	if e.attack=="ultimo_gole" and age<1.125:
		for k: Dictionary in children(c,e):
			k.pos = k.pos.move_toward(e.pos,dt*110.0)
	if e.attack=="poca" and not foe.is_empty():
		e.pos = c._world().slide(e.pos,e.pos.direction_to(foe.pos)*minf(dt*62, maxf(0,foe.distance-14.0)))
	if e.attack=="abducao" and age>=0.44 and age<1.125:
		area(c,e,e.pos.lerp(e.spot,(age-0.44)/0.685),54,0,dt*60)
	if not e.landed and age>=MOVES[e.attack][1]:
		e.landed = true
		impact(c,e)
	if e.timer>0:
		return
	if e.attack=="fim":
		var credit: Array = e.syn_kill
		if c.player(credit[0]).is_empty() and not c._players.is_empty():
			credit = [c._players.keys()[0],credit[1],""]
		c._defeat_enemy(e,credit[0],credit[1])
		if not c.player(credit[0]).is_empty():
			c.skills.on_defeat(credit[0],credit[2])
		return
	if e.attack=="renascer":
		e.raged = true
		e.hp = e.max_hp
		e.wounds.clear()
		c.notice(e.pos,"SYN Ice — A Coisa Que Veio da Ressaca")
	if NEXT.has(e.attack):
		cast(c,e,NEXT[e.attack])
		return
	e.cooldown = 0.08 if e.attack=="pulinho_gasoso" else (0.72 if e.raged else 0.9)
	e.attack = ""
	c._set_state(e,c.State.CHASE)
