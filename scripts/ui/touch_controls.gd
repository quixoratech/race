extends Control

const SafeArea = preload("res://scripts/ui/safe_area.gd")

signal input_changed(action: String, pressed: bool)
signal steering_changed(value: float)
signal pause_requested

var layout: String = "Buttons"
var steering_slider: HSlider
var hold_buttons: Dictionary = {}

func configure(control_layout: String) -> void:
	layout = control_layout

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_pause_button()
	if layout == "Slider":
		_build_slider()
	else:
		_build_steering_buttons()
	_build_pedal_buttons()
	SafeArea.apply(self)

func _build_pause_button() -> void:
	var button := _button("II", Vector2(58, 58))
	button.anchor_left = 1.0
	button.anchor_right = 1.0
	button.offset_left = -86
	button.offset_right = -24
	button.offset_top = 82
	button.offset_bottom = 140
	button.tooltip_text = "Pause"
	button.pressed.connect(func() -> void: pause_requested.emit())
	add_child(button)

func _build_steering_buttons() -> void:
	var left := _button("<", Vector2(82, 82))
	_anchor_button(left, 0.0, 1.0, 24, -118, 106, -36)
	_bind_hold(left, "steer_left")
	add_child(left)
	hold_buttons["steer_left"] = left
	var right := _button(">", Vector2(82, 82))
	_anchor_button(right, 0.0, 1.0, 118, -118, 200, -36)
	_bind_hold(right, "steer_right")
	add_child(right)
	hold_buttons["steer_right"] = right

func _build_slider() -> void:
	var caption := Label.new()
	caption.text = "STEER"
	caption.add_theme_font_size_override("font_size", 15)
	caption.add_theme_color_override("font_color", Color(0.8, 0.9, 1.0))
	caption.anchor_top = 1.0
	caption.anchor_bottom = 1.0
	caption.offset_left = 28
	caption.offset_top = -154
	caption.offset_right = 120
	caption.offset_bottom = -132
	add_child(caption)
	steering_slider = HSlider.new()
	steering_slider.min_value = -1.0
	steering_slider.max_value = 1.0
	steering_slider.step = 0.05
	steering_slider.value = 0.0
	steering_slider.anchor_top = 1.0
	steering_slider.anchor_bottom = 1.0
	steering_slider.offset_left = 28
	steering_slider.offset_top = -126
	steering_slider.offset_right = 300
	steering_slider.offset_bottom = -54
	steering_slider.value_changed.connect(func(value: float) -> void: steering_changed.emit(value))
	add_child(steering_slider)

func _build_pedal_buttons() -> void:
	var throttle := _button("GAS", Vector2(92, 82))
	_anchor_button(throttle, 1.0, 1.0, -118, -118, -24, -36)
	_bind_hold(throttle, "throttle")
	add_child(throttle)
	hold_buttons["throttle"] = throttle
	var brake := _button("BRAKE", Vector2(92, 70))
	_anchor_button(brake, 1.0, 1.0, -118, -202, -24, -132)
	_bind_hold(brake, "brake")
	add_child(brake)
	hold_buttons["brake"] = brake
	var handbrake := _button("DRIFT", Vector2(92, 70))
	handbrake.anchor_left = 0.5
	handbrake.anchor_right = 0.5
	handbrake.anchor_top = 1.0
	handbrake.anchor_bottom = 1.0
	handbrake.offset_left = -46
	handbrake.offset_right = 46
	handbrake.offset_top = -104
	handbrake.offset_bottom = -34
	_bind_hold(handbrake, "handbrake")
	add_child(handbrake)
	hold_buttons["handbrake"] = handbrake

func _button(text: String, minimum: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = minimum
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 18)
	return button

func _anchor_button(button: Button, anchor_x: float, anchor_y: float, left: float, top: float, right: float, bottom: float) -> void:
	button.anchor_left = anchor_x
	button.anchor_right = anchor_x
	button.anchor_top = anchor_y
	button.anchor_bottom = anchor_y
	button.offset_left = left
	button.offset_top = top
	button.offset_right = right
	button.offset_bottom = bottom

func _bind_hold(button: Button, action: String) -> void:
	button.button_down.connect(func() -> void: input_changed.emit(action, true))
	button.button_up.connect(func() -> void: input_changed.emit(action, false))
	button.mouse_exited.connect(func() -> void: input_changed.emit(action, false))

func reset() -> void:
	for action in hold_buttons.keys():
		var button: Button = hold_buttons[action]
		button.button_pressed = false
		input_changed.emit(String(action), false)
	if steering_slider != null:
		steering_slider.set_value_no_signal(0.0)
		steering_changed.emit(0.0)
