class_name SafeArea
extends RefCounted
## Módulo 09 — área livre de recortes da tela.


## Margens (esquerda, topo, direita, base) para fugir do recorte da câmera no celular.
static func margins(view: Vector2) -> Vector4:
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	var screen := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if screen.x <= 0.0 or screen.y <= 0.0 or not safe.has_area():
		return Vector4.ZERO
	var k := view / screen
	var left := maxf(safe.position.x, 0.0) * k.x
	var top := maxf(safe.position.y, 0.0) * k.y
	var right := maxf(screen.x - safe.end.x, 0.0) * k.x
	var bottom := maxf(screen.y - safe.end.y, 0.0) * k.y
	return Vector4(left, top, right, bottom)
