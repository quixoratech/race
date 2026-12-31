extends Control

signal start_requested(vehicle_id: String, track_id: String)
signal retry_requested
signal menu_requested
signal settings_changed(settings: Dictionary)
signal quit_requested

const VehicleCatalog = preload("res://scripts/core/vehicle_catalog.gd")
const VehiclePreviewScene = preload("res://scenes/ui/vehicle_preview.tscn")
const SafeArea = preload("res://scripts/ui/safe_area.gd")
const GRAPHICS_PRESETS = ["Auto", "Performance", "Low", "Medium", "High", "Ultra"]
const CONTROL_LAYOUTS = ["Buttons", "Slider"]

var audio_manager
var app_data: Dictionary = {}
var selected_vehicle: String = "kitsune"
var selected_track: String = "drift_district"
var results: Dictionary = {}
var settings_values: Dictionary = {}
var content: VBoxContainer
var stats_label: Label

func configure(data: Dictionary, vehicle_id: String, track_id: String, result_data: Dictionary) -> void:
	app_data = data.duplicate(true)
	selected_vehicle = vehicle_id
	selected_track = track_id
	results = result_data.duplicate(true)
	settings_values = data.duplicate(true)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_interface()
	SafeArea.apply(self)

func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = Color(0.025, 0.04, 0.075)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	add_child(margin)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 28)
	margin.add_child(columns)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 12)
	columns.add_child(left)
	left.add_child(_label("OVERDRIVE", 48, Color(1.0, 0.35, 0.16)))
	left.add_child(_label("DRIFT DISTRICT", 24, Color(0.35, 0.9, 1.0)))
	left.add_child(_label("OFFLINE  /  ORIGINAL  /  3D", 15, Color(0.65, 0.72, 0.82)))
	if not results.is_empty():
		_build_results(left)
	left.add_child(_button("START DRIFT SESSION", _on_play))
	left.add_child(_button("GARAGE & TRACK", _show_garage))
	left.add_child(_button("SETTINGS", _show_settings))
	left.add_child(_button("QUIT", _on_quit))
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(390, 0)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_child(panel)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	panel.add_child(content)
	_show_garage()

func _build_results(parent: VBoxContainer) -> void:
	parent.add_child(_label("SESSION RESULTS", 22, Color(0.35, 0.9, 1.0)))
	parent.add_child(_label("Score  %d   |   Best  %d" % [int(results.get("score", 0)), int(results.get("best_score", 0))], 18, Color.WHITE))
	parent.add_child(_label("Drift time  %.1fs   |   Laps  %d" % [float(results.get("drift_time", 0.0)), int(results.get("laps", 0))], 16, Color(0.75, 0.82, 0.9)))
	parent.add_child(_button("RETRY", _on_retry))
	parent.add_child(_button("BACK TO MENU", _on_menu))

func _show_garage() -> void:
	_clear_content()
	content.add_child(_label("GARAGE / VEHICLE", 24, Color(0.35, 0.9, 1.0)))
	for vehicle in VehicleCatalog.all():
		var id := String(vehicle["id"])
		var prefix := "✓ " if id == selected_vehicle else ""
		var button := _button(prefix + String(vehicle["name"]), _on_vehicle_selected.bind(id))
		button.toggle_mode = true
		button.button_pressed = id == selected_vehicle
		content.add_child(button)
	var vehicle := VehicleCatalog.get_vehicle(selected_vehicle)
	stats_label = _label("", 16, Color(0.82, 0.88, 0.95))
	stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(stats_label)
	var preview = VehiclePreviewScene.instantiate()
	preview.set_vehicle(vehicle)
	content.add_child(preview)
	_update_stats()
	content.add_child(_label("TRACK", 20, Color(0.35, 0.9, 1.0)))
	var track_option := OptionButton.new()
	track_option.add_item("Drift District — complete circuit")
	track_option.selected = 0
	track_option.item_selected.connect(_on_track_selected)
	content.add_child(track_option)
	content.add_child(_label("One finished track. No fake locked slots.", 14, Color(0.65, 0.72, 0.82)))
	content.add_child(_button("SETTINGS", _show_settings))

func _update_stats() -> void:
	if stats_label == null:
		return
	var vehicle := VehicleCatalog.get_vehicle(selected_vehicle)
	stats_label.text = "%s\nTop speed: %.0f km/h\nAcceleration: %.1f m/s²\nGrip tuning: %.1f\n%s" % [
		vehicle["name"], float(vehicle["max_speed"]) * 3.6,
		float(vehicle["acceleration"]), float(vehicle["grip"]), vehicle["description"]
	]

func _show_settings() -> void:
	_clear_content()
	content.add_child(_label("SETTINGS", 24, Color(0.35, 0.9, 1.0)))
	content.add_child(_label("Graphics preset", 16, Color.WHITE))
	var graphics := OptionButton.new()
	for preset in GRAPHICS_PRESETS:
		graphics.add_item(preset)
	graphics.selected = maxi(0, GRAPHICS_PRESETS.find(String(settings_values.get("graphics_preset", "Medium"))))
	graphics.item_selected.connect(_on_graphics_selected)
	content.add_child(graphics)
	content.add_child(_label("Master volume", 16, Color.WHITE))
	content.add_child(_slider(float(settings_values.get("master_volume", 0.8)), _on_volume_changed.bind("master_volume")))
	content.add_child(_label("Engine volume", 16, Color.WHITE))
	content.add_child(_slider(float(settings_values.get("engine_volume", 0.75)), _on_volume_changed.bind("engine_volume")))
	content.add_child(_label("Effects volume", 16, Color.WHITE))
	content.add_child(_slider(float(settings_values.get("effects_volume", 0.8)), _on_volume_changed.bind("effects_volume")))
	content.add_child(_label("Touch layout", 16, Color.WHITE))
	var controls := OptionButton.new()
	for layout in CONTROL_LAYOUTS:
		controls.add_item(layout)
	controls.selected = maxi(0, CONTROL_LAYOUTS.find(String(settings_values.get("control_layout", "Buttons"))))
	controls.item_selected.connect(_on_control_selected)
	content.add_child(controls)
	content.add_child(_button("BACK TO GARAGE", _show_garage))

func _clear_content() -> void:
	if content == null:
		return
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()

func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(250, 48)
	button.pressed.connect(_play_ui)
	button.pressed.connect(callback)
	return button

func _slider(value: float, callback: Callable) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.value = value
	slider.custom_minimum_size = Vector2(260, 32)
	slider.value_changed.connect(callback)
	return slider

func _on_vehicle_selected(id: String) -> void:
	selected_vehicle = id
	app_data["selected_vehicle"] = id
	settings_values["selected_vehicle"] = id
	settings_changed.emit(settings_values.duplicate(true))
	_show_garage()

func _on_track_selected(_index: int) -> void:
	selected_track = "drift_district"
	app_data["selected_track"] = selected_track
	settings_values["selected_track"] = selected_track
	settings_changed.emit(settings_values.duplicate(true))

func _on_graphics_selected(index: int) -> void:
	settings_values["graphics_preset"] = GRAPHICS_PRESETS[index]
	settings_changed.emit(settings_values.duplicate(true))

func _on_control_selected(index: int) -> void:
	settings_values["control_layout"] = CONTROL_LAYOUTS[index]
	settings_changed.emit(settings_values.duplicate(true))

func _on_volume_changed(value: float, key: String) -> void:
	settings_values[key] = value
	settings_changed.emit(settings_values.duplicate(true))

func _on_play() -> void:
	start_requested.emit(selected_vehicle, selected_track)

func _on_retry() -> void:
	retry_requested.emit()

func _on_menu() -> void:
	menu_requested.emit()

func handle_back() -> void:
	quit_requested.emit()

func _play_ui() -> void:
	if audio_manager != null:
		audio_manager.play_ui()

func _on_quit() -> void:
	quit_requested.emit()
