extends RefCounted

# Keyboard actions are installed at runtime so touch controls and tests use the
# same InputMap without requiring a hand-edited, error-prone input section.
static func ensure_actions() -> void:
	_key("throttle", KEY_W)
	_key("throttle", KEY_UP)
	_key("brake", KEY_S)
	_key("brake", KEY_DOWN)
	_key("steer_left", KEY_A)
	_key("steer_left", KEY_LEFT)
	_key("steer_right", KEY_D)
	_key("steer_right", KEY_RIGHT)
	_key("handbrake", KEY_SPACE)
	_key("pause", KEY_ESCAPE)
	_key("pause", KEY_P)
	_key("restart", KEY_R)

static func _key(action: StringName, key: int) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = key as Key
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)
