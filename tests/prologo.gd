extends Node
## Joga a abertura inteira, de Nova aventura até andar pela vila, com as teclas e os
## botões de verdade. Precisa de uma pasta de saves separada. Uso:
##   godot --headless --path . res://tests/prologo.tscn -- --papel=ajuda
##   ajuda    resposta 1, luta até vencer, apagões saindo da sinuca e de conversas
##   pular    resposta 2, entra na briga e pula o tutorial, partida completa
##   resgate  resposta 3, pega Júlio e corre, apagões só por conversas
##   retomar  fecha e reabre a campanha em cada passo
##   atalho   Pular abertura, pelo menu
##   briga    só a briga, com eventos de teclado e depois de mouse; com --toque, com os dedos
## Com --fotos=/pasta (sem --headless) salva uma imagem de cada parte.

const LIMIT_MS := 420000
const TOUCH := 0.12
const PATIENCE_MS := 30000
const BAR_FOLK := ["heitor", "anthony", "ze", "henryco", "diego", "nicolau", "rafael"]

var _role := "ajuda"
var _photos := ""
var _problems := PackedStringArray()
var _waiting := ""
var _shots := 0
@onready var _pid: String = GameSession.local_player_id
@onready var _story: GameModule = ModuleRegistry.get_module("prologue")
@onready var _world: GameModule = ModuleRegistry.get_module("world")
@onready var _combat: GameModule = ModuleRegistry.get_module("combat")
@onready var _character: GameModule = ModuleRegistry.get_module("character")
@onready var _save: GameModule = ModuleRegistry.get_module("save")


func _ready() -> void:
	Roster.pretend([], false)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--papel="):
			_role = arg.trim_prefix("--papel=")
		elif arg.begins_with("--fotos="):
			_photos = arg.trim_prefix("--fotos=")
	if get_tree().current_scene == self:
		var driver := Node.new()
		driver.name = "Roteiro"
		driver.set_script(get_script())
		get_tree().root.add_child.call_deferred(driver)
		get_tree().change_scene_to_file.call_deferred(LoadingJobs.LOBBY)
		return
	await _until(func() -> bool: return _scene() != null and _scene().scene_file_path == LoadingJobs.LOBBY, "título")
	await _frames(3)
	await call("_play_" + _role)
	_finish()


func _process(_delta: float) -> void:
	if get_tree().current_scene != self and Time.get_ticks_msec() > LIMIT_MS:
		_problems.append("tempo esgotado esperando: " + _waiting)
		_finish()


func _finish() -> void:
	set_process(false)
	for p in _problems:
		print("PROBLEMA ", p)
	print("ABERTURA %s: %s" % [_role, "OK" if _problems.is_empty() else "FALHOU"])
	get_tree().quit(0 if _problems.is_empty() else 1)


# --- Ferramentas


func _scene() -> Node:
	return get_tree().current_scene


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, text: String) -> void:
	if ok:
		print("  ok   ", text)
	else:
		_problems.append(text)
		print("  FALHA ", text)


func _until(done: Callable, what: String) -> void:
	_waiting = what
	var limit := Time.get_ticks_msec() + PATIENCE_MS
	while not done.call():
		if Time.get_ticks_msec() > limit:
			_problems.append("tempo esgotado esperando: " + what)
			_finish()
			await get_tree().create_timer(60.0).timeout
		await get_tree().process_frame
	print("OK    ", what)


func _photo(title: String) -> void:
	if _photos == "":
		return
	await get_tree().create_timer(0.7 if title.begins_with("apagao") or title.begins_with("uber") or title.begins_with("briga_v") else 0.0).timeout
	await _frames(2)
	await RenderingServer.frame_post_draw
	_shots += 1
	get_viewport().get_texture().get_image().save_png("%s/%s_%02d_%s.png" % [_photos, _role, _shots, title])


## Aperta a tecla de verdade e solta.
func _tap(action: String) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().create_timer(TOUCH).timeout


## Aperta um botão visível pelo texto.
func _press(text: String, under: Node = null) -> bool:
	var root := _scene() if under == null else under
	for b: Button in root.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree() and not b.is_queued_for_deletion():
			_check(not b.disabled, "botão %s ligado" % text)
			b.pressed.emit()
			await _frames(2)
			return true
	_check(false, "botão que falta: " + text)
	return false


func _is_scene(path: String) -> bool:
	return _scene() != null and _scene().scene_file_path == path and not Transitions.busy


## Anda até um ponto com as teclas, em volta dos móveis e das pessoas.
func _walk_to(goal: Vector2, near := 3.0) -> void:
	var s: PrologueScene = _scene()
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, 160, 90)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in 160:
		for y in 90:
			var spot := Vector2(x, y) * 2.0  # com folga, para o passo não raspar nas quinas
			grid.set_point_solid(Vector2i(x, y), [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)].any(
				func(side: Vector2) -> bool: return not s.is_open(spot + side)))
	var path := grid.get_id_path(_open_cell(grid, s.me), _open_cell(grid, goal))
	_check(not path.is_empty(), "caminho até %s em %s" % [goal, s.place])
	var limit := Time.get_ticks_msec() + 15000
	while not path.is_empty() and s.is_free() and Time.get_ticks_msec() < limit and s.me.distance_to(goal) > near:
		if s.me.distance_to(Vector2(path[0]) * 2.0) < 1.5:
			path.remove_at(0)
			continue
		var gap := Vector2(path[0]) * 2.0 - s.me
		_steer(Vector2(signf(gap.x) if absf(gap.x) > 0.8 else 0.0, signf(gap.y) if absf(gap.y) > 0.8 else 0.0))
		await get_tree().process_frame
	_steer(Vector2.ZERO)
	await _frames(1)
	if s.is_free() and s.me.distance_to(goal) > maxf(near, 12.0):
		print("  parou em %s a caminho de %s, faltavam %s" % [s.me, goal, path])


func _open_cell(grid: AStarGrid2D, at: Vector2) -> Vector2i:
	var best := Vector2i.ZERO
	for x in 160:
		for y in 90:
			var cell := Vector2i(x, y)
			if not grid.is_point_solid(cell) and Vector2(cell * 2).distance_to(at) < Vector2(best * 2).distance_to(at):
				best = cell
	return best


func _steer(way: Vector2) -> void:
	for pair: Array in [["move_right", way.x], ["move_left", -way.x], ["move_down", way.y], ["move_up", -way.y]]:
		if pair[1] > 0.2:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])


func _piece(id: String) -> Dictionary:
	for p: Dictionary in _scene().pieces:
		if p.item.id == id:
			return p.item
	return {}


## Vai até a peça e aperta o botão de usar.
func _use(id: String, press := true) -> void:
	var item := _piece(id)
	await _walk_to(Vector2(item.from[0], item.from[1]))
	await get_tree().create_timer(0.3).timeout
	var near: Dictionary = _scene().near_target()
	_check(near.get("item", {}).get("id", "") == id, "%s ao alcance (%s)" % [id, near.get("label", "nada")])
	if press:
		await _tap("interact")


func _talk_to(friend: String, has_line := true) -> void:
	var s: PrologueScene = _scene()
	var at := s.body_of(friend).position
	var spots := range(16).map(func(i: int) -> Vector2: return at + Vector2(13, 0).rotated(TAU * i / 16.0)).filter(func(v: Vector2) -> bool:
		return s.is_open(v) and s.friends.all(func(f: FriendBody) -> bool: return f.id == friend or f.position.distance_to(v) > 17.0))
	await _walk_to(at if spots.is_empty() else spots[0])  # do lado em que não há outra pessoa mais perto
	await get_tree().create_timer(0.3).timeout
	_check(s.near_target().get("friend", "") == friend, "%s ao alcance (%s)" % [friend, s.near_target().get("label", "nada")])
	await _tap("interact")
	for i in 30:
		if s.child == null:
			await _frames(1)
	_check((s.child is StoryTalk) == has_line, "disponibilidade da conversa com " + friend)


## Fecha a conversa aberta, uma página por vez.
func _end_talk() -> void:
	var s := _scene()
	var guard := 0
	while s.child is StoryTalk and guard < 12:
		guard += 1
		var talk: StoryTalk = s.child
		await get_tree().create_timer(0.25).timeout
		talk._choose(talk._buttons.size() - 1)
		await _frames(2)
		if s != _scene() or s.child != talk:
			break


func _step(expected: String) -> void:
	_check(_story.step(_pid) == expected, "passo %s (está em %s)" % [expected, _story.step(_pid)])


# --- Partes


func _new_adventure(name: String) -> void:
	_scene().create_campaign()
	await _until(func() -> bool: return not Transitions.busy and _scene().root.find_child("Confirmar", true, false) != null, "seleção")
	var s := _scene()
	var order: Array = s.root.get_children().filter(func(n: Node) -> bool: return n is Button and n.position.x == 56 and n.position.y < 300).map(func(n: Node) -> String: return n.name)
	_check(order == ["personalizavel", "crianca", "clt", "mariapolus", "peludinho", "mendigo", "taroba"], "ordem da seleção: %s" % [order])
	await _photo("selecao")
	for id: String in order.slice(1):
		s.show_cast(id)
		await _frames(1)
		_check((s.root.find_child("Confirmar", true, false) as Button).disabled, "%s bloqueado" % id)
	_check(s.root.find_child("Cadeado", true, false) != null, "cadeado à vista")
	await _photo("bloqueado")
	s.show_cast()
	await _frames(1)
	await _press("Confirmar")
	await _press("Começar")
	_check(not _character.has_character(_pid), "sem nome não começa")
	var field: LineEdit = s.root.find_children("*", "LineEdit", true, false)[0]
	field.text = name
	field.text_changed.emit(name)
	await _press("Sortear")
	await _photo("aparencia")
	await _press("Começar")
	await _until(func() -> bool: return _is_scene(LoadingJobs.PROLOGUE), "quarto")
	_step("quarto")
	_check(_character.sheet(_pid).identity.name == name, "nome gravado")


func _home(reply: int, everything := false) -> void:
	var s: PrologueScene = _scene()
	_check(s.is_free(), "controle no quarto")
	await _photo("quarto")
	if everything:
		for i in 2:
			await _use("patinho", false)
			s.use(s.near_target())
			_check(s._duck.playing and s._duck.get_playback_position() < 0.05, "patinho grasna do começo")
		for id: String in ["pitu", "blocos", "chupisco"]:
			await _use(id)
			_check(s.child is PicturePanel, "quadro %s de perto" % id)
			await _photo("quadro_" + id)
			await _tap("interact")
			_check(s.child == null, "volta do quadro")
		var before: String = _character.sheet(_pid).identity.appearance.cloth
		await _use("guarda_roupa")
		await _photo("guarda_roupa")
		await _press("Trocar de camisa", s.child)
		_check(_character.sheet(_pid).identity.appearance.cloth != before, "camisa trocada")
		await _press("Ver todas as roupas", s.child)
		_check(s.child is AtelierPanel, "todas as roupas")
		s.child.close()
		await _frames(2)
		await _use("sala")
		await _until(func() -> bool: return s.place == "sala" and s.is_free(), "sala")
		await _use("rua")
		_check(_story.step(_pid) == "quarto" and s.place == "sala", "sem responder não sai")
		await _use("quarto")
		await _until(func() -> bool: return s.place == "quarto" and s.is_free(), "de volta ao quarto")
	await _use("celular")
	_check(s.child is PhonePanel, "grupo aberto")
	var phone: PhonePanel = s.child
	await get_tree().create_timer(1.3).timeout
	await _tap("interact")
	await get_tree().create_timer(0.2).timeout
	await _photo("celular")
	await _press(PrologueModule.def("celular").replies[reply], phone)
	phone.reply((reply + 1) % 3)
	await get_tree().create_timer(1.6).timeout
	_check(int(_story.state(_pid).reply) == reply, "resposta %d gravada uma vez" % (reply + 1))
	await _photo("celular_resposta")
	await _press("Guardar o celular", phone)
	_check(s._alert == null, "alerta apagado")
	if everything:
		await _use("celular")
		_check(s.child is PhonePanel and s.child._thread().size() == 11, "reler não repete a resposta")
		await _press("Guardar o celular", s.child)
	await _use("sala")
	await _until(func() -> bool: return s.place == "sala" and s.is_free(), "sala")
	await _photo("sala")
	if everything:
		await _use("fotos")
		_check(s.child is PicturePanel, "fotos")
		await _photo("fotos")
		s.child.close()
		await _use("tv")
		_check(s._told > 0.0, "TV")
	await _use("rua")
	await _until(func() -> bool: return s.place == "rua", "rua")
	await _until(func() -> bool: return not s.cutting, "a rua aparece")
	await _photo("saiu_de_casa")
	_step("rua")


func _uber() -> void:
	var s: PrologueScene = _scene()
	await _until(func() -> bool: return s.is_free() and s._car_time > 0.6, "carro chegando")
	_check(s.near_target().get("kind", "") != "uber", "não entra com o carro andando")
	await _until(func() -> bool: return s._car_time > PrologueScene.CAR_S, "carro parado")
	await _walk_to(Vector2(156, 114))
	await _photo("uber_chegou")
	_check(s.near_target().get("kind", "") == "uber", "uber ao alcance")
	await _tap("interact")
	await _until(func() -> bool: return s.ride != null and not s.cutting, "dentro do uber")
	var said := PackedStringArray()
	for i in 6:
		said.append(s.ride.talk._pages[s.ride.talk.page].text)
		await get_tree().create_timer(0.5).timeout
		if i in [1, 3]:
			await _photo("uber_%d" % i)
		if i < 5:
			_check(s.ride.speed == UberRide.SPEED, "rua passando")
			await _tap("interact")
			if s.ride.talk.page == i:  # o primeiro toque só completa a fala
				await _tap("interact")
			_check(s.ride.talk.page == i + 1, "fala %d" % (i + 2))
	_check("cavalo" in said[3] and "Heitor" in said[1] and said[5] == "Chegamos.", "falas do uber")
	await get_tree().create_timer(1.6).timeout
	_check(s.ride.speed == 0.0, "rua parada no Chegamos")
	await _photo("uber_chegamos")
	await _press("Descer do carro", s.ride)
	await _until(func() -> bool: return s.place == "estacionamento" and s.is_free(), "estacionamento")
	_step("roda")


func _circle(help: bool) -> void:
	var s: PrologueScene = _scene()
	await _photo("estacionamento")
	await _walk_to(PrologueScene.CIRCLE)
	await _until(func() -> bool: return s.circle != null, "roda")
	await get_tree().create_timer(0.4).timeout
	await _photo("roda_abrindo")
	await get_tree().create_timer(2.7).timeout
	_check(s.circle._julio.fallen and s.circle._julio.id == "julio", "Júlio no chão")
	await _photo("roda_risos")
	await _until(func() -> bool: return s.circle.talk != null, "escolha")
	await get_tree().create_timer(1.0).timeout
	await _photo("roda_escolha")
	s.circle.talk.close()
	_check(s.circle.talk.answer == -1 and not s.circle.talk._over, "a escolha não se fecha sozinha")
	s.circle.talk._choose(0 if help else 1)


func _fight(win: bool) -> void:
	await _until(func() -> bool: return _is_scene(LoadingJobs.VILLAGE) and _scene()._brawl != null, "briga")
	var s := _scene()
	_step("roda")
	var hp_before: int = int(_character.sheet(_pid).progression.xp)
	await get_tree().create_timer(0.8).timeout
	await _photo("briga")
	_check(_combat.enemies.size() == 1, "um oponente")
	await _tap("inventory")
	_check(s.inventory == null, "bolsa fechada na briga")
	if win:
		var from := Time.get_ticks_msec()
		_steer(Vector2.RIGHT)
		await get_tree().create_timer(0.5).timeout
		_steer(Vector2.ZERO)
		var dodged := false
		while not _combat.training.beaten:
			_waiting = "vencer a briga"
			var foe: Dictionary = _combat.enemies.values()[0] if not _combat.enemies.is_empty() else {}
			if foe.is_empty():
				break
			var me: Vector2 = _world.actor(_pid).position
			_steer(me.direction_to(foe.pos) if me.distance_to(foe.pos) > 14.0 else Vector2.ZERO)
			if me.distance_to(foe.pos) < 24.0:
				Input.action_press("attack")
			if s._brawl.step == 2 and not dodged:
				dodged = true
				await _photo("briga_esquiva")
				await _tap("dodge")
			await get_tree().process_frame
		_steer(Vector2.ZERO)
		Input.action_release("attack")
		print("  luta de %.1f s" % ((Time.get_ticks_msec() - from) / 1000.0))
		_check(s._brawl.step >= 3, "dicas até o fim (%d)" % s._brawl.step)
		await _until(func() -> bool: return s.inventory is StoryTalk, "já deu")
		await _photo("briga_vencida")
		var talk: StoryTalk = s.inventory
		talk._choose(0)
		await _frames(2)
		talk._choose(0)
	else:
		await _press("Pular tutorial", s._brawl)
	await _until(func() -> bool: return _is_scene(LoadingJobs.PROLOGUE), "volta ao bar")
	_check(int(_character.sheet(_pid).progression.xp) == hp_before, "a briga não vale fora")


func _bar(drink := true) -> void:
	var s: PrologueScene = _scene()
	await _until(func() -> bool: return s._entering or s.place == "bar", "entrada")
	await _until(func() -> bool: return not s.cutting, "a imagem aparece")
	await _photo("entrando")
	await _until(func() -> bool: return s.place == "bar" and s.is_free(), "controle no bar")
	_step("bar")
	await _photo("bar")
	if not drink:
		return
	for f: Array in PrologueModule.def("lugar_bar").friends:
		await _talk_to(f[0])
		if f[0] == "ze" and s.child is StoryTalk:
			_check(s.child._buttons[0].text == "Por quê?", "pergunta sobre o copo")
			_check(s.child._pages.size() == 2 and s.child._pages[1].text == PrologueModule.def("amigos").lines.ze[0].reply, "resposta do Zé")
		await _end_talk()
		_check(s._blackouts() == 0 and not s.cutting, "conversa antes da Slovan não conta")
	var lines: Array = PrologueModule.def("amigos").lines.heitor
	for i: int in range(1, lines.size()):
		await _talk_to("heitor")
		_check(s.child._pages.size() == 1 and s.child._pages[0].text == lines[i], "uma fala por vez: a %d de Heitor" % (i + 1))
		await _end_talk()
	await _talk_to("heitor", false)
	_check(s._blackouts() == 0, "insistir não libera uma fala do pós-brinde")
	await _use("sinuca")
	_check(s.pool == null, "sinuca fechada antes da Slovan")
	await _slovan()


func _slovan() -> void:
	var s: PrologueScene = _scene()
	await _walk_to(Vector2(160, 101))
	await _photo("slovan")
	await _use("slovan")
	await _until(func() -> bool: return s.toast != null, "o brinde")
	_check(s.toast._drinkers.size() == s.friends.size() + 1, "todo mundo com copo")
	for moment: Array in [["ergue", 1.0], ["vira", 2.0], ["efeito", 3.6]]:
		await _until(func() -> bool: return s.toast.time >= moment[1], "brinde: " + moment[0])
		await _photo("brinde_" + moment[0])
	_check(s._veil.modulate.a == 0.0, "ainda não escureceu")
	await _darkens()
	await _until(func() -> bool: return s._blackouts() == 1 and s.child is StoryTalk, "primeiro apagão")
	await _until(func() -> bool: return not s.cutting, "acordou")
	_check(s.child._pages[0].text == "Tu tá bem? Bora jogar uma?" and s.child._pages[0].name == "Nicolas Sousa", "Nicolas pergunta")
	_check(s.me.distance_to(PrologueScene.BESIDE_POOL) < 20.0, "perto da sinuca")
	_check(_piece("slovan").is_empty(), "a Slovan já foi")
	await _photo("apagao_1")
	await _end_talk()
	await get_tree().create_timer(0.6).timeout
	_check(s._blackouts() == 1 and s.pool == null, "a partida espera a mesa")


## Escurece devagar, fica um segundo no escuro e volta.
func _darkens() -> void:
	var s: PrologueScene = _scene()
	await _until(func() -> bool: return s._veil.modulate.a > 0.05, "começa a escurecer")
	var from := Time.get_ticks_msec()
	await _until(func() -> bool: return s._veil.modulate.a > 0.4, "escurecendo")
	await _photo("escurecendo")
	await _until(func() -> bool: return s._veil.modulate.a >= 1.0, "tudo escuro")
	var dark := Time.get_ticks_msec()
	_check(dark - from > 900, "escurece devagar (%d ms)" % (dark - from))
	await _until(func() -> bool: return s._veil.modulate.a < 1.0, "a vista volta")
	_check(Time.get_ticks_msec() - dark > 850, "um segundo no escuro (%d ms)" % (Time.get_ticks_msec() - dark))


func _next_bar_friend() -> String:
	var s: PrologueScene = _scene()
	var lines: Dictionary = PrologueModule.def("amigos").after_blackout
	for friend: String in BAR_FOLK:
		if friend not in s._met and s._after_says.get(friend, 0) < lines[friend].size():
			return friend
	return ""


## Fala com alguém que ainda não está na conta e tem assunto.
func _meet_one() -> void:
	var who := _next_bar_friend()
	await _talk_to(who)
	await _end_talk()


## Sai da mesa no meio, ou joga até o fim.
func _pool(whole: bool) -> void:
	var s: PrologueScene = _scene()
	await _use("sinuca")
	_check(s.pool != null, "mesa aberta")
	await _photo("sinuca")
	var table := s.pool
	if whole:
		# O toque de verdade: puxar para trás e soltar. Depois, tacadas certeiras.
		var at := s._page.position + table.balls[0].pos * 2.0
		for e: Array in [[true, Vector2.ZERO], [null, Vector2(-30, 30)], [false, Vector2(-30, 30)]]:
			var event: InputEvent
			if e[0] == null:
				event = InputEventScreenDrag.new()
			else:
				event = InputEventScreenTouch.new()
				event.pressed = e[0]
			event.position = at + e[1]
			table._input(event)
			if e[0] == null:
				await _photo("sinuca_mira")
		_check(table.rolling, "tacada pelo toque")
		Engine.time_scale = 6.0
		var guard := 0
		while not table.over and guard < 60000:
			guard += 1
			_waiting = "fim da partida"
			if not table.rolling and table.turn == 0 and not table.over:
				_shoot(table)
			await get_tree().process_frame
		Engine.time_scale = 1.0
		_check(table.over and table.points[0] + table.points[1] == 6, "partida completa: %s" % [table.points])
		await _photo("sinuca_fim")
	table.leave()
	table.leave()
	await _until(func() -> bool: return s.is_free(), "de volta ao bar")
	_check(s._blackouts() == 1 and s._met == [PrologueModule.POOL_FRIEND], "a sinuca vale uma pessoa")
	await _meet_one()
	await _next()


## A bola mais perto de uma caçapa, para a partida terminar.
func _shoot(table: PoolTable) -> void:
	var best := Vector2.RIGHT
	var cost := INF
	for i in range(1, table.balls.size()):
		var b: PoolTable.Ball = table.balls[i]
		if b.gone:
			continue
		for p: Vector2 in PoolTable.POCKETS:
			var behind := b.pos - b.pos.direction_to(p) * 6.0
			var way := table.balls[0].pos.direction_to(behind)
			var bend := absf(way.angle_to(b.pos.direction_to(p)))
			if bend < 1.2 and bend * 100.0 + b.pos.distance_to(p) < cost:
				cost = bend * 100.0 + b.pos.distance_to(p)
				best = way
	table.strike(best.rotated(randf_range(-0.02, 0.02)), 210.0)


## Duas conversas, com gente diferente. Repetir a pessoa não conta.
func _two_talks() -> void:
	var s: PrologueScene = _scene()
	var n := s._blackouts()
	await _end_talk()
	_check(s._blackouts() == n and s._met.is_empty(), "a conversa de quem acorda não conta")
	var who := _next_bar_friend()
	var lines: Array = PrologueModule.def("amigos").after_blackout[who]
	for i in 2:
		var line_index: int = s._after_says.get(who, 0)
		var has_line := line_index < lines.size()
		await _talk_to(who, has_line)
		if has_line and s.child is StoryTalk:
			_check(s.child._pages[0].text == lines[line_index], "fala inédita do pós-brinde")
		await _end_talk()
		_check(s._blackouts() == n and s._met == [who] and s.is_free(), "só uma pessoa até aqui")
	await _meet_one()


## O apagão que vem depois da segunda pessoa: outro amigo, já conversando.
func _next() -> void:
	var s: PrologueScene = _scene()
	var n := s._blackouts()
	var met := s._met.duplicate()
	_check(met.size() == 2 and s.cutting, "apagão %d começou depois de %s" % [n, met])
	s.black_out(met)
	_check(s._blackouts() == n, "um toque a mais não conta")
	await _until(func() -> bool: return s.child is StoryTalk and not s.cutting, "apagão %d" % n)
	var last: String = _story.state(_pid).last
	_check(last not in met, "outra pessoa: %s depois de %s" % [last, met])
	_check(s.child._pages[0].name == DataRegistry.get_def("friends", last).name, "conversa já aberta com " + last)
	_check(s.child._pages[0].text == PrologueModule.def("amigos").wake_lines[n - 2], "fala própria do apagão %d" % n)
	_check(s.me.distance_to(s.body_of(last).position) < 24.0 and s.is_open(s.me), "ao lado de " + last)
	_check(s._blackouts() == n, "voltar conversando não conta")
	await _photo("apagao_%d" % n)


func _wake() -> void:
	DarkCover.heard.clear()
	await _two_talks()
	_check(_story.step(_pid) == "casa", "quarto apagão depois de duas pessoas")
	await _until(func() -> bool: return _is_scene(LoadingJobs.VILLAGE), "vila carregada")
	await _awake(true)


func _awake(first: bool) -> void:
	var s := _scene()
	await _frames(2)
	var knocks := DarkCover.heard
	if first:
		_check(knocks.size() == 3, "três batidas (%d)" % knocks.size())
		if knocks.size() == 3:
			print("  batidas em 0, %d e %d ms" % [knocks[1] - knocks[0], knocks[2] - knocks[0]])
	var room: RoomPanel = s.inventory as RoomPanel
	_check(room != null and room.place_id == "casa_zefinha" and room.lying, "acordou na cama")
	if room == null:
		return
	_check(room.child is StoryTalk == first, "Tia Branca ao lado")
	if first:
		_check(room.child._pages[0].name == "Tia Branca" and room.child._pages[0].text == "Tu tá bem? Te acharam desacordado.", "fala da Tia Branca")
		await get_tree().create_timer(0.8).timeout
		await _photo("tia_branca")
		for i in 3:
			room.child._choose(i)
			await _frames(2)
			_check(room.child is StoryTalk, "resposta %d" % (i + 1))
			if i == 0:
				await get_tree().create_timer(0.8).timeout
				await _photo("tia_branca_quem")
		room.child._choose(3)
		await _frames(2)
	_check(room.child == null, "livre na casa")


func _leave_home(pick: String) -> void:
	var s := _scene()
	var room: RoomPanel = s.inventory
	_check(not _combat.classes.asked(_pid), "classe ainda não pedida")
	_steer(Vector2.RIGHT)
	await get_tree().create_timer(0.6).timeout
	_steer(Vector2.ZERO)
	_check(not room.lying, "levantou")
	for p in room._pieces:
		if p.item.kind in ["livro", "trancada", "fala"]:
			room.use(p)
			_check(room._told > 0.0, "examina " + p.item.label)
	for p in room._pieces:
		if p.item.get("npc", "") == "dona_zefinha":
			room.use(p)
			_check(room.child is StoryTalk, "conversa de novo com a Tia Branca")
			room.child._choose(3)
			await _frames(2)
	await _photo("casa")
	room.go("cozinha_zefinha", [228, 76])
	await _frames(3)
	_check(s.inventory == room, "a cozinha não pede classe")
	room.go("casa_zefinha", [152, 120])
	await _frames(3)
	for p in room._pieces:
		if p.item.kind == "saida":
			room.use(p)
			break
	await _frames(2)
	_check(s.inventory is StoryClassPanel, "a classe abre na saída")
	await _press("Voltar para dentro", s.inventory)
	await _frames(2)
	_check(s.inventory is RoomPanel and not s.inventory.lying, "dá para voltar e pensar")
	s.inventory.close()
	await _frames(2)
	var panel: StoryClassPanel = s.inventory
	_check(panel.find_child("Confirmar", true, false).disabled, "confirmar espera a escolha")
	GameSession.request("combat.set_class", {"id": ""}, func(r: Dictionary) -> void: _check(not r.ok, "sem classe não sai"))
	panel.pick(pick)
	await _frames(1)
	await _photo("classe")
	panel.ask()
	await _frames(2)
	await _photo("classe_confirma")
	_check(_combat.classes.current(_pid) == "", "nada muda antes de confirmar")
	panel._box.confirm()
	await _frames(3)
	_check(_combat.classes.current(_pid) == pick, "classe " + pick)
	_step("done")
	_check(s.inventory == null, "vila livre")
	await _until(func() -> bool: return _combat.training.stage.on() and not Transitions.busy, "gosmas na praça")
	await _photo("praca")
	GameSession.request("combat.train_leave")
	await _until(func() -> bool: return _world.map.area == "vila" and not Transitions.busy, "de volta à vila")


func _roam() -> void:
	var s := _scene()
	var from: Vector2 = _world.actor(_pid).position
	# A saída da casa tem parede de um lado ou de outro, conforme a região.
	for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN]:
		_steer(way)
		await get_tree().create_timer(0.7).timeout
		_steer(Vector2.ZERO)
		if _world.actor(_pid).position.distance_to(from) > 10.0:
			break
	_check(_world.actor(_pid).position.distance_to(from) > 10.0, "anda pela vila")
	await _photo("vila")
	for npc: String in ["dona_zefinha", "seu_tonho", "ferreiro"]:
		_world.actor(_pid).position = VillageMap.center_of(VillageMap.NPC_CELLS[npc] + Vector2i.DOWN)
		await get_tree().create_timer(0.5).timeout
		await _tap("interact")
		await get_tree().create_timer(0.3).timeout
		_check(s.dialogue != null or s.inventory != null, "conversa com " + npc)
		await _photo("vila_" + npc)
		s._close_dialogue()
		if s.inventory != null:
			s.inventory.close()
		await _frames(3)
	_check(not s._is_busy(), "nada mais aberto")


## Fecha a campanha, volta ao título e abre de novo.
func _reopen(what: String) -> void:
	var id: String = _save.campaign.campaign_id
	_save.checkpoint()
	Transitions.run(LoadingJobs.to_title(_scene()))
	await _until(func() -> bool: return _is_scene(LoadingJobs.LOBBY), "título antes de reabrir em " + what)
	await _frames(3)
	_check(CampaignStore.list(_pid)[0].opening == ("" if what == "vila" else _campaign_step(id)), "a lista sabe do passo")
	_scene().open_campaign(id)
	await _until(func() -> bool: return not Transitions.busy and (not _scene().scene_file_path == LoadingJobs.LOBBY or _scene().lobby or _scene().record != null), "reaberta em " + what)
	await _frames(3)


func _campaign_step(id: String) -> String:
	return str(CampaignStore.open(id, _pid, false).player.journal.prologue.step)


# --- Papéis


func _play_ajuda() -> void:
	await _new_adventure("Zito")
	await _home(0, true)
	await _uber()
	await _circle(true)
	await _fight(true)
	await _bar()
	await _pool(false)
	await _two_talks()
	await _next()
	await _wake()
	await _leave_home("lutador")
	await _roam()
	await _reopen("vila")
	_check(_combat.classes.current(_pid) == "lutador" and _story.step(_pid) == "done", "classe continua salva")
	_check(_character.ritual_pending(_pid) or _scene().record != null, "a ficha do ritual espera no salão")


func _play_pular() -> void:
	await _new_adventure("Nega")
	await _home(1)
	await _uber()
	await _circle(true)
	await _fight(false)
	await _bar()
	await _pool(true)
	await _two_talks()
	await _next()
	await _wake()
	await _leave_home("mago")
	await _roam()


func _play_resgate() -> void:
	await _new_adventure("Bila")
	await _home(2)
	await _uber()
	await _circle(false)
	await _bar()
	await _two_talks()
	await _next()
	await _two_talks()
	await _next()
	await _wake()
	await _leave_home("engenheiro")
	await _roam()


func _play_retomar() -> void:
	await _new_adventure("Volta")
	await _reopen("quarto")
	_check(_scene().place == "quarto", "volta ao quarto")
	await _home(0)
	await _reopen("rua")
	_check(_scene().place == "rua", "volta à rua")
	await _uber()
	await _reopen("roda")
	_check(_scene().place == "estacionamento", "volta ao estacionamento")
	await _circle(true)
	await _until(func() -> bool: return _is_scene(LoadingJobs.VILLAGE) and _scene()._brawl != null, "briga")
	await _reopen("briga")
	_check(_is_scene(LoadingJobs.PROLOGUE) and _scene().place == "estacionamento", "quem sai da briga volta à roda")
	await _circle(false)
	await _bar(false)
	await _reopen("bar")
	_check(_scene().place == "bar" and _scene()._blackouts() == 0 and _scene().is_free(), "volta ao bar")
	await _slovan()
	await _reopen("apagão 1")
	_check(_scene()._blackouts() == 1 and _scene().child._pages[0].text == "Tu tá bem? Bora jogar uma?", "Nicolas de novo")
	await _end_talk()
	await _pool(false)
	var last: String = _story.state(_pid).last
	await _reopen("apagão 2")
	_check(_scene()._blackouts() == 2 and _story.state(_pid).last == last and _scene().child is StoryTalk, "mesma conversa, sem contar")
	await _two_talks()
	await _next()
	last = _story.state(_pid).last
	await _reopen("apagão 3")
	_check(_scene()._blackouts() == 3 and _story.state(_pid).last == last, "terceiro guardado")
	await _wake()
	DarkCover.heard.clear()
	await _reopen("casa")
	_check(DarkCover.heard.is_empty(), "as batidas não se repetem")
	await _awake(false)
	await _leave_home("arqueiro")


func _play_atalho() -> void:
	await _new_adventure("Pressa")
	await _tap("menu")
	var s := _scene()
	_check(s.menu != null, "menu da abertura")
	await get_tree().create_timer(0.4).timeout
	await _photo("menu")
	s.menu.ask(ExitRules.SKIP_OPENING)
	await _frames(2)
	await _photo("menu_pular")
	s.menu.page.queue_free()
	s.menu._go(ExitRules.SKIP_OPENING)
	await _until(func() -> bool: return _is_scene(LoadingJobs.VILLAGE), "casa da Tia Branca")
	await _awake(true)
	await _leave_home("guardiao")



# --- A briga pelos controles de verdade


func _play_briga() -> void:
	await _new_adventure("Zito")
	var ways: Array = ["teclado", "mouse"] if Shortcuts.visible() else ["toque"]
	for way: String in ways:
		_story.state(_pid).merge({"step": "roda", "reply": 0}, true)
		await _reopen("roda")
		await _circle(true)
		await _until(func() -> bool: return _is_scene(LoadingJobs.VILLAGE) and _scene()._brawl != null, "briga por " + way)
		await _brawl_by(way)


func _brawl_by(way: String) -> void:
	var s := _scene()
	await get_tree().create_timer(0.5).timeout
	var from: Vector2 = _world.actor(_pid).position
	_push(way, Vector2.RIGHT)
	await get_tree().create_timer(0.4).timeout
	_push(way, Vector2.ZERO)
	_check(_world.actor(_pid).position.x > from.x + 12.0, "anda por %s (%.0f)" % [way, _world.actor(_pid).position.x - from.x])
	var start := Time.get_ticks_msec()
	var next_hit := 0
	while not _combat.training.beaten and Time.get_ticks_msec() - start < 40000 and not _combat.enemies.is_empty():
		var foe: Dictionary = _combat.enemies.values()[0]
		var me: Vector2 = _world.actor(_pid).position
		_push(way, me.direction_to(foe.pos) if me.distance_to(foe.pos) > 14.0 else Vector2.ZERO)
		if me.distance_to(foe.pos) < 24.0 and Time.get_ticks_msec() > next_hit:
			next_hit = Time.get_ticks_msec() + 350
			await _strike(way, foe.pos)
		await get_tree().process_frame
	_push(way, Vector2.ZERO)
	_check(_combat.training.beaten, "o mendigo cai por %s: %d golpes certos em %.1f s, travas %s" % [way, _combat.training.row(_pid).hits, (Time.get_ticks_msec() - start) / 1000.0, s.blocks()])


var _held := {}


## Segura a direção com teclas ou com o dedo no analógico.
func _push(way: String, dir: Vector2) -> void:
	if way == "toque":
		var home := Vector2(110, 250)
		if dir == Vector2.ZERO:
			if _held.has("dedo"):
				_finger(0, home, false)
				_held.erase("dedo")
			return
		if not _held.has("dedo"):
			_finger(0, home, true)
			_held["dedo"] = true
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = _on_window(home + dir * 44.0)
		Input.parse_input_event(drag)
		return
	for pair: Array in [[KEY_D, dir.x], [KEY_A, -dir.x], [KEY_S, dir.y], [KEY_W, -dir.y]]:
		var down: bool = pair[1] > 0.2
		if down != _held.get(pair[0], false):
			_held[pair[0]] = down
			_key(pair[0], down)


func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)


func _finger(index: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = _on_window(at)
	e.pressed = down
	Input.parse_input_event(e)


## Um ponto da tela do jogo, em pixels da janela.
func _on_window(at: Vector2) -> Vector2:
	return get_viewport().get_screen_transform() * at


## Um golpe: a tecla J, o clique no mendigo ou o dedo no botão Atacar.
func _strike(way: String, foe: Vector2) -> void:
	var s := _scene()
	for down: bool in [true, false]:
		match way:
			"teclado":
				_key(KEY_J, down)
			"mouse":
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.pressed = down
				e.position = _on_window(s.get_canvas_transform() * (foe + Vector2(0, -5)))
				Input.parse_input_event(e)
			"toque":
				_finger(1, s._action.global_position + s._action.texture_normal.get_size() * s._action.scale / 2.0, down)
		await get_tree().create_timer(0.08).timeout
