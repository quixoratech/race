extends Node3D

signal session_finished(results: Dictionary)
signal retry_requested
signal menu_requested

const TrackScene = preload("res://scenes/tracks/drift_district.tscn")
const VehicleScene = preload("res://scenes/vehicles/vehicle.tscn")
const HudScene = preload("res://scenes/ui/hud.tscn")
const TouchScene = preload("res://scenes/ui/touch_controls.tscn")
const InputSetup = preload("res://scripts/core/input_setup.gd")
const ChaseCamera = preload("res://scripts/camera/chase_camera.gd")
const DriftEffects = preload("res://scripts/effects/drift_effects.gd")
const DriftScorer = preload("res://scripts/gameplay/drift_scorer.gd")
const PerformanceManager = preload("res://scripts/performance/performance_manager.gd")

var vehicle_config: Dictionary = {}
var app_settings: Dictionary = {}
var audio_manager
var scorer
var track
var vehicle: CharacterBody3D
var chase_camera
var drift_effects
var performance_manager
var hud
var touch_controls
var paused: bool = false
var finished: bool = false
var session_time: float = 90.0
var score: int = 0
var combo: float = 1.0
var drift_time: float = 0.0
var top_speed: float = 0.0
var laps: int = 0
var next_checkpoint: int = 1
var off_track_time: float = 0.0
var pause_layer: CanvasLayer

func configure(config: Dictionary, settings: Dictionary) -> void:
	vehicle_config = config.duplicate(true)
	app_settings = settings.duplicate(true)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	InputSetup.ensure_actions()
	scorer = DriftScorer.new()
	_build_world()
	_build_hud()
	_build_pause_menu()

func _build_world() -> void:
	track = TrackScene.instantiate()
	track.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(track)
	vehicle = VehicleScene.instantiate()
	vehicle.process_mode = Node.PROCESS_MODE_PAUSABLE
	vehicle.configure(vehicle_config)
	add_child(vehicle)
	vehicle.global_transform = track.get_spawn_transform()
	vehicle.collision.connect(_on_vehicle_collision)
	chase_camera = ChaseCamera.new()
	chase_camera.name = "ChaseCamera"
	chase_camera.process_mode = Node.PROCESS_MODE_PAUSABLE
	chase_camera.far = 300.0
	add_child(chase_camera)
	chase_camera.setup(vehicle)
	var spawn: Transform3D = track.get_spawn_transform()
	chase_camera.global_transform = Transform3D(spawn.basis, spawn.origin + spawn.basis * Vector3(0, 3.2, 6.5))
	drift_effects = DriftEffects.new()
	drift_effects.name = "DriftEffects"
	drift_effects.vehicle = vehicle
	drift_effects.track = track
	drift_effects.quality = String(app_settings.get("graphics_preset", "Medium"))
	add_child(drift_effects)
	drift_effects.set_quality(drift_effects.quality)
	performance_manager = PerformanceManager.new()
	performance_manager.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(performance_manager)
	performance_manager.setup(String(app_settings.get("graphics_preset", "Medium")), get_viewport(), track.world_environment, track.sun, track, drift_effects, chase_camera)
	if track.world_dressing != null:
		drift_effects.set_wind(track.world_dressing.wind_strength, track.world_dressing.wind_direction)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)
	hud = HudScene.instantiate()
	layer.add_child(hud)
	touch_controls = TouchScene.instantiate()
	touch_controls.configure(String(app_settings.get("control_layout", "Buttons")))
	touch_controls.input_changed.connect(_on_touch_input)
	touch_controls.steering_changed.connect(_on_touch_steering)
	touch_controls.pause_requested.connect(_pause)
	layer.add_child(touch_controls)

func _build_pause_menu() -> void:
	pause_layer = CanvasLayer.new()
	pause_layer.name = "PauseMenu"
	pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_layer.visible = false
	add_child(pause_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_layer.add_child(root)
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.02, 0.04, 0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(320, 0)
	center.add_child(panel)
	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	panel.add_child(buttons)
	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	buttons.add_child(title)
	buttons.add_child(_pause_button("RESUME", _resume))
	buttons.add_child(_pause_button("RESTART", _on_restart))
	buttons.add_child(_pause_button("END SESSION", _on_end_session))
	buttons.add_child(_pause_button("MAIN MENU", _on_menu))

func _pause_button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(280, 48)
	button.pressed.connect(callback)
	return button

func _process(delta: float) -> void:
	if paused or finished or vehicle == null:
		return
	session_time = maxf(0.0, session_time - delta)
	top_speed = maxf(top_speed, vehicle.get_speed_kmh())
	var speed: float = vehicle.get_speed_kmh()
	var angle: float = vehicle.get_drift_angle()
	vehicle.set_surface_type(track.get_surface_type(vehicle.global_position))
	if track.world_dressing != null:
		drift_effects.set_wind(track.world_dressing.wind_strength, track.world_dressing.wind_direction)
		if audio_manager != null:
			audio_manager.set_wind_intensity(track.world_dressing.wind_strength)
	var on_track: bool = track.is_on_track(vehicle.global_position)
	var needs_recovery: bool = not on_track or vehicle.global_position.y < -2.0
	var spinning: bool = angle > 75.0 and speed < 60.0
	if not needs_recovery:
		off_track_time = 0.0
	else:
		off_track_time += delta
	var events: Dictionary = scorer.update(delta, angle, speed, vehicle.get_lateral_slip(), on_track and not needs_recovery, spinning)
	score = scorer.score
	combo = scorer.combo
	drift_time = scorer.drift_time
	if hud != null:
		hud.set_state(speed, score, combo, session_time, laps, angle, vehicle.is_drifting())
		if events["started"]:
			hud.show_feedback("DRIFT START")
		elif events["ended"] and int(events["points"]) > 0:
			hud.show_feedback("+%d  DRIFT BONUS" % int(events["points"]))
		elif events["combo_lost"]:
			hud.show_feedback("COMBO LOST", 0.8)
	if audio_manager != null:
		audio_manager.update_vehicle(speed, vehicle.current_throttle, vehicle.is_drifting(), absf(vehicle.get_lateral_slip()))
	if off_track_time > 2.5:
		var recovery_index := posmod(next_checkpoint - 1, track.checkpoint_count())
		vehicle.reset_state(track.get_checkpoint_transform(recovery_index))
		off_track_time = 0.0
		if hud != null:
			hud.show_feedback("RECOVERED TO TRACK", 1.0)
	_check_checkpoints()
	if session_time <= 0.0:
		_finish_session()

func _on_vehicle_collision(strength: float) -> void:
	if audio_manager != null:
		audio_manager.play_collision(strength)
	if scorer != null and vehicle != null:
		var events: Dictionary = scorer.cancel_drift()
		score = scorer.score
		combo = scorer.combo
		drift_time = scorer.drift_time
		if hud != null and bool(events["combo_lost"]):
			hud.show_feedback("COMBO LOST", 0.8)

func _check_checkpoints() -> void:
	if track == null or vehicle == null:
		return
	var target: Vector3 = track.get_checkpoint_position(next_checkpoint)
	if vehicle.global_position.distance_to(target) < 11.0:
		if next_checkpoint == 0:
			# The start/finish line is checkpoint zero. It is armed only
			# after the player has visited every other checkpoint.
			laps += 1
			next_checkpoint = 1
		else:
			next_checkpoint += 1
			if next_checkpoint >= track.checkpoint_count():
				next_checkpoint = 0

func _on_touch_input(action: String, pressed: bool) -> void:
	if vehicle != null:
		vehicle.set_touch_input(action, pressed)

func _on_touch_steering(value: float) -> void:
	if vehicle != null:
		vehicle.set_touch_axis("steer", value)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if paused:
			_resume()
		else:
			_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("restart") and not paused:
		_on_restart()
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if pause_layer == null:
		return
	if (what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT) and not paused and not finished:
		_pause()

func handle_back() -> void:
	if finished:
		return
	if paused:
		_resume()
	else:
		_pause()

func _pause() -> void:
	if finished or paused:
		return
	paused = true
	if touch_controls != null:
		touch_controls.reset()
	get_tree().paused = true
	if audio_manager != null:
		audio_manager.set_paused(true)
	pause_layer.visible = true

func _resume() -> void:
	paused = false
	get_tree().paused = false
	if audio_manager != null:
		audio_manager.set_paused(false)
	pause_layer.visible = false

func _on_restart() -> void:
	get_tree().paused = false
	if audio_manager != null:
		audio_manager.set_paused(false)
	retry_requested.emit()

func _on_end_session() -> void:
	get_tree().paused = false
	if audio_manager != null:
		audio_manager.set_paused(false)
	pause_layer.visible = false
	_finish_session()

func _on_menu() -> void:
	get_tree().paused = false
	if audio_manager != null:
		audio_manager.set_paused(false)
	menu_requested.emit()

func _finish_session() -> void:
	if finished:
		return
	finished = true
	paused = false
	get_tree().paused = false
	if pause_layer != null:
		pause_layer.visible = false
	if vehicle != null:
		vehicle.set_active(false)
	if scorer != null:
		scorer.end_session()
		score = scorer.score
		drift_time = scorer.drift_time
	if audio_manager != null:
		audio_manager.stop_vehicle()
	if touch_controls != null:
		touch_controls.reset()
	if drift_effects != null:
		drift_effects.clear()
	session_finished.emit({
		"score": score,
		"drift_time": drift_time,
		"laps": laps,
		"top_speed": top_speed,
		"duration": 90.0 - session_time
	})
