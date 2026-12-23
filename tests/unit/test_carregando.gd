extends TestCase
## Tela animada que abre o jogo. Aqui só o andamento: a troca para o título é
## conferida em res://tests/transicoes.tscn, com --papel=abertura.


func _open() -> OpeningScreen:
	var screen: OpeningScreen = (load("res://scenes/menus/carregando.tscn") as PackedScene).instantiate()
	Transitions.add_child(screen)
	screen.set_process(false)
	ResourceLoader.load_threaded_get(OpeningScreen.TITLE)  # sair no meio da carga enche a saída de erros
	return screen


func test_game_opens_on_this_screen() -> void:
	check_eq(ProjectSettings.get_setting("application/run/main_scene"), "res://scenes/menus/carregando.tscn")
	check(OpeningScreen.BOOT_COLOR.is_equal_approx(ProjectSettings.get_setting("application/boot_splash/bg_color")), "cor da imagem parada")
	var still: Texture2D = load(ProjectSettings.get_setting("application/boot_splash/image"))
	check_eq(still.get_size(), OpeningScreen.BOOT_IMAGE)


func test_modules_start_only_once() -> void:
	check_eq(OpeningScreen.TITLE, LoadingJobs.LOBBY)
	check(ModuleRegistry.started, "os módulos não começaram")
	var before: int = ModuleRegistry.report().size()
	ModuleRegistry.start()
	check_eq(ModuleRegistry.report().size(), before)


func test_waits_for_the_title_and_the_animation() -> void:
	var screen := _open()
	screen._loaded = 0.5
	for i in 200:
		screen.advance(0.05)
	check_eq(screen.progress, 0.5)
	check(not screen.can_leave(), "saiu sem o título")
	screen.time = 0.0
	screen._scene = PackedScene.new()
	screen._loaded = 1.0
	check(not screen.can_leave(), "saiu antes da animação")
	screen.advance(OpeningScreen.MIN_TIME)
	check(screen.can_leave(), "não saiu no fim")
	check_eq(screen.progress, 1.0)
	screen.free()


func test_touch_skips_only_after_loading() -> void:
	var screen := _open()
	screen._skip = true
	check(not screen.can_leave(), "o toque não pula o carregamento")
	screen._scene = PackedScene.new()
	check(screen.can_leave(), "o toque pula a animação")
	screen.free()
