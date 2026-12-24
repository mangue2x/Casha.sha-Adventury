extends Node
## Transitions (autoload) — trocas de cena e de área com tela de carregamento.
##
## Uma troca é um dicionário entregue a run():
##   owner      nó que pede a troca
##   theme      id em data/loading.json
##   title      nome do destino
##   resources  caminhos carregados em segundo plano
##   scene      cena que substitui a atual (opcional)
##   steps      tarefas, uma por quadro: Callable ou [Callable, aviso]. Uma tarefa
##              que devolve false ainda não acabou e é chamada de novo no próximo
##              quadro.
##   entry      nomes de métodos da cena nova, chamados como tarefas
##   valid      false cancela a troca antes de a cena mudar (opcional)
##   cancel     mostra o botão Cancelar (opcional)
##   cover      TravelView no lugar da tela de carregamento (opcional): a troca só
##              termina quando a animação dela também acabou
##
## A cena pode ter load_valid() -> bool, para interromper a troca, e
## load_failed(), chamado quando ela não termina.
## O progresso é a parte das tarefas já concluída. Nada aqui espera por tempo.

const SCREEN := "res://scenes/menus/LoadingScreen.tscn"
const FADE_OUT := 0.15  # escurece
const FADE_IN := 0.2    # clareia
## Uma tarefa ou um arquivo parado por mais que isto encerra a troca, para
## ninguém ficar preso na tela.
const STUCK_LIMIT := 30.0
const BLINK_ALPHA := 0.75

## true do começo do escurecimento ao fim da entrada. As cenas não aceitam
## comandos nem simulam o mundo enquanto isso.
var busy := false
## true enquanto a cena nova entra na árvore: os métodos de entry montam a cena.
var staging := false
## Parte concluída da troca atual, de 0 a 1.
var progress := 0.0

var _layer := CanvasLayer.new()
var _black := ColorRect.new()
var _screen: LoadingScreen
var _tween: Tween
var _blink: Tween
var _kept: Dictionary = {}  # caminho -> recurso, até a próxima troca
var _cancel := Callable()
var _cover: TravelView = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer.layer = 100
	add_child(_layer)
	_screen = (load(SCREEN) as PackedScene).instantiate()
	_screen.hide()
	_layer.add_child(_screen)
	_black.color = Color("0b0812")
	_black.modulate.a = 0.0
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_black)
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.cancelled.connect(_on_cancelled)


## Barra comandos durante a troca. Só o botão Cancelar continua valendo.
func _input(event: InputEvent) -> void:
	if not busy:
		return
	if _cancel.is_valid():
		if event.is_action_pressed("ui_cancel"):
			_on_cancelled()
		elif event is InputEventMouse or event is InputEventScreenTouch or event.is_action("ui_accept"):
			return
	if _cover != null and event.is_pressed() and not event.is_echo() \
			and (event is InputEventMouseButton or event is InputEventScreenTouch or event.is_action("ui_accept") \
			or event.is_action("ui_cancel") or event.is_action("interact")):
		_cover.skip()
	get_viewport().set_input_as_handled()


## Faz a troca. Retorna true se ela terminou. Uma troca por vez: o segundo
## pedido é recusado, e assim nenhuma cena é criada em dobro.
func run(job: Dictionary) -> bool:
	if busy:
		return false
	if not _is_current(job.owner):
		if job.has("cover"):
			job.cover.free()
		return _run_at_once(job)
	busy = true
	progress = 0.0
	if _blink != null:
		_blink.kill()
	var theme := DataRegistry.get_def("loading", job.theme)
	var art := str(theme.get("art", ""))
	var paths: Array = [job.scene] if job.has("scene") else []
	for path: String in job.get("resources", []):
		if path not in paths:
			paths.append(path)
	var fresh := {}
	for path: String in [art] + paths:
		ResourceLoader.load_threaded_request(path)
	await _fade(1.0)
	_cancel = job.get("cancel", Callable())
	var picture := ResourceLoader.load_threaded_get(art) as Texture2D
	if job.has("cover"):
		_cover = job.cover
		_layer.add_child(_cover)
		_layer.move_child(_cover, _black.get_index())
	else:
		_screen.open(theme, str(job.title), picture, _cancel.is_valid())
	await _fade(0.0)

	var ok := await _load_all(job, paths, fresh)
	_kept = fresh
	if ok:
		ok = await _run_steps(job, paths.size())
	_cancel = Callable()
	if ok and _cover != null:
		_cover.land()
		while not _cover.done:
			await get_tree().process_frame
	if not ok:
		_drop_cover()
		GameLog.warn("transitions", "Troca interrompida: %s" % job.title)
		busy = false
		var scene := get_tree().current_scene
		if scene != null and scene.has_method("load_failed"):
			scene.call("load_failed")
		if busy:
			return false  # outra troca começou e assume a tela
		busy = true
	await get_tree().process_frame  # o lugar novo é desenhado uma vez por baixo
	await _fade(1.0)
	_drop_cover()
	_screen.close()
	await _fade(0.0)
	busy = false
	return ok


func _drop_cover() -> void:
	if _cover != null:
		_cover.queue_free()
		_cover = null


## Escurecimento breve, sem parar o jogo: passagem entre salas da masmorra.
func blink() -> void:
	if busy:
		return
	if _blink != null:
		_blink.kill()
	_blink = create_tween()
	_blink.tween_property(_black, "modulate:a", BLINK_ALPHA, 0.08)
	_blink.tween_property(_black, "modulate:a", 0.0, 0.2)


## Escurece e fecha o jogo. ready() diz quando já dá para fechar.
func quit(ready: Callable, last: Callable) -> void:
	if busy:
		return
	busy = true
	await _fade(1.0)
	while not ready.call():
		await get_tree().process_frame
	last.call()
	get_tree().quit()


## O botão Voltar do Android funciona como a tecla Esc.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if busy:
		_on_cancelled()
		return
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = "menu"
		event.pressed = pressed
		Input.parse_input_event(event)


func _is_current(node: Node) -> bool:
	return node.is_inside_tree() and get_tree().current_scene == node


## Cenas montadas dentro de outra, como nos testes, trocam na hora e sem tela.
func _run_at_once(job: Dictionary) -> bool:
	for step: Variant in job.get("steps", []):
		(step[0] if step is Array else step).call()
	if job.has("scene"):
		get_tree().change_scene_to_file(job.scene)
	else:
		for method: Variant in job.get("entry", []):
			job.owner.call(method[0] if method is Array else method)
	return true


func _load_all(job: Dictionary, paths: Array, fresh: Dictionary) -> bool:
	var total := _total(job, paths.size())
	var stuck := 0.0
	var before := -1.0
	while fresh.size() < paths.size():
		if not _is_valid(job):
			return false
		var done := 0.0
		for path: String in paths:
			if fresh.has(path):
				done += 1.0
				continue
			var part: Array = []
			match ResourceLoader.load_threaded_get_status(path, part):
				ResourceLoader.THREAD_LOAD_LOADED:
					fresh[path] = ResourceLoader.load_threaded_get(path)
					done += 1.0
				ResourceLoader.THREAD_LOAD_IN_PROGRESS:
					done += float(part[0])
				_:
					if path == job.get("scene", ""):
						GameLog.error("transitions", "Cena não carregou: %s" % path)
						return false
					# A cena tenta de novo ao usar; uma arte a menos não prende ninguém.
					GameLog.warn("transitions", "Arquivo não carregou: %s" % path)
					fresh[path] = null
					done += 1.0
		_show_progress(done / total)
		stuck = 0.0 if done > before else stuck + get_process_delta_time()
		before = done
		if stuck > STUCK_LIMIT:
			return false
		if fresh.size() < paths.size():
			await get_tree().process_frame
	return _is_valid(job)


func _run_steps(job: Dictionary, loaded: int) -> bool:
	var total := _total(job, loaded)
	var done := loaded
	if job.has("scene"):
		if not await _swap(_kept[job.scene]):
			return false
		done += 1
		_show_progress(done / total)
	var steps: Array = job.get("steps", []).duplicate()
	for method: Variant in job.get("entry", []):
		var scene := get_tree().current_scene
		steps.append([Callable(scene, method[0]), method[1]] if method is Array else Callable(scene, method))
	for step: Variant in steps:
		var action: Callable = step[0] if step is Array else step
		var waited := 0.0
		while true:
			await get_tree().process_frame
			if not _is_valid(job):
				return false
			var result: Variant = action.call()
			if not (result is bool and result == false):
				break
			waited += get_process_delta_time()
			if step is Array:
				_screen.set_status(step[1])
			if waited > STUCK_LIMIT and not _cancel.is_valid():
				return false
		_screen.set_status("")
		done += 1
		_show_progress(done / total)
	return _is_valid(job)


func _total(job: Dictionary, loaded: int) -> float:
	return maxf(1.0, loaded + job.get("steps", []).size() + job.get("entry", []).size() + int(job.has("scene")))


func _swap(scene: PackedScene) -> bool:
	staging = true
	var ok := scene != null and get_tree().change_scene_to_packed(scene) == OK
	while ok and get_tree().current_scene == null:
		await get_tree().process_frame
	staging = false
	return ok


func _is_valid(job: Dictionary) -> bool:
	var scene := get_tree().current_scene
	if is_instance_valid(job.owner) and scene == job.owner and job.has("valid"):
		return job.valid.call()
	return scene != null and (not scene.has_method("load_valid") or scene.call("load_valid"))


func _show_progress(value: float) -> void:
	progress = clampf(value, 0.0, 1.0)
	_screen.set_progress(progress)


func _fade(alpha: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_black, "modulate:a", alpha, FADE_OUT if alpha > 0.5 else FADE_IN)
	await _tween.finished


func _on_cancelled() -> void:
	if _cancel.is_valid():
		var action := _cancel
		_cancel = Callable()
		action.call()
