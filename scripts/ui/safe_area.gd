extends RefCounted

# Convert Android's physical safe rectangle into the stretched Control canvas.
# Desktop and non-Android platforms intentionally keep their normal full rect.
static func apply(control: Control) -> void:
	if not OS.has_feature("android"):
		return
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var window_size: Vector2i = DisplayServer.window_get_size()
	var viewport_size: Vector2 = control.get_viewport_rect().size
	if window_size.x <= 0 or window_size.y <= 0 or viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var scale_x := viewport_size.x / float(window_size.x)
	var scale_y := viewport_size.y / float(window_size.y)
	var safe_right := safe.position.x + safe.size.x
	var safe_bottom := safe.position.y + safe.size.y
	var left := clampf(float(safe.position.x) * scale_x, 0.0, viewport_size.x)
	var top := clampf(float(safe.position.y) * scale_y, 0.0, viewport_size.y)
	var right := clampf(viewport_size.x - float(window_size.x - safe_right) * scale_x, left, viewport_size.x)
	var bottom := clampf(viewport_size.y - float(window_size.y - safe_bottom) * scale_y, top, viewport_size.y)
	control.offset_left = left
	control.offset_top = top
	control.offset_right = right
	control.offset_bottom = bottom
