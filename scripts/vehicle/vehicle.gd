extends CharacterBody3D

signal collision(strength: float)
signal drift_changed(active: bool, angle: float)

const InputSetup = preload("res://scripts/core/input_setup.gd")
const VehicleModel = preload("res://scripts/vehicles/vehicle_model.gd")
const DriftMath = preload("res://scripts/vehicle/drift_math.gd")

var config: Dictionary = {}
var touch_input: Dictionary = {}
var active: bool = true
var model: Node3D
var drifting: bool = false
var drift_angle: float = 0.0
var lateral_slip: float = 0.0
var current_throttle: float = 0.0
var current_brake: float = 0.0
var current_handbrake: float = 0.0
var current_steering: float = 0.0
var gravity: float = 9.8
var rolling_resistance: float = 0.055
var handbrake_force: float = 10.0
var steering_response: float = 12.0
var drift_angle_threshold: float = 12.0
var drift_minimum_speed: float = 7.0
var surface_type: String = "asphalt"
var _last_collision_ms: int = 0
var _steer_smooth: float = 0.0
var _last_drifting: bool = false

func configure(vehicle_config: Dictionary) -> void:
	config = vehicle_config.duplicate(true)

func _ready() -> void:
	InputSetup.ensure_actions()
	_load_tuning()
	collision_layer = 2
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 1.25, 4.25)
	shape.shape = box
	shape.position = Vector3(0, 0.68, 0)
	add_child(shape)
	model = VehicleModel.new()
	add_child(model)
	model.build(config)

func _load_tuning() -> void:
	var file := ConfigFile.new()
	if file.load("res://assets/vehicle_tuning.cfg") != OK:
		return
	gravity = float(file.get_value("physics", "gravity", gravity))
	rolling_resistance = float(file.get_value("physics", "rolling_resistance", rolling_resistance))
	handbrake_force = float(file.get_value("physics", "handbrake_force", handbrake_force))
	steering_response = float(file.get_value("physics", "steering_response", steering_response))
	drift_angle_threshold = float(file.get_value("drift", "angle_threshold", drift_angle_threshold))
	drift_minimum_speed = float(file.get_value("drift", "minimum_speed", drift_minimum_speed))

func _physics_process(delta: float) -> void:
	if not active:
		return
	var throttle := maxf(Input.get_action_strength("throttle"), float(touch_input.get("throttle", 0.0)))
	var brake := maxf(Input.get_action_strength("brake"), float(touch_input.get("brake", 0.0)))
	var handbrake := maxf(Input.get_action_strength("handbrake"), float(touch_input.get("handbrake", 0.0)))
	var keyboard_steer := Input.get_axis("steer_left", "steer_right")
	var touch_steer := float(touch_input.get("steer", 0.0)) + float(touch_input.get("steer_right", 0.0)) - float(touch_input.get("steer_left", 0.0))
	var steering := clampf(keyboard_steer + touch_steer, -1.0, 1.0)
	current_throttle = throttle
	current_brake = brake
	current_handbrake = handbrake
	_steer_smooth = lerpf(_steer_smooth, steering, 1.0 - exp(-steering_response * delta))
	current_steering = _steer_smooth
	var old_forward: Vector3 = -global_transform.basis.z
	var old_right: Vector3 = global_transform.basis.x
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var longitudinal := horizontal.dot(old_forward)
	var lateral := horizontal.dot(old_right)
	var max_speed := float(config.get("max_speed", 54.0))
	var acceleration := float(config.get("acceleration", 17.0))
	var brake_force := float(config.get("brake", 30.0))
	if throttle > 0.01:
		longitudinal += acceleration * throttle * delta
	if brake > 0.01:
		if longitudinal > 0.5:
			longitudinal = move_toward(longitudinal, 0.0, brake_force * brake * delta)
		else:
			longitudinal -= acceleration * 0.55 * brake * delta
	if handbrake > 0.01:
		longitudinal = move_toward(longitudinal, 0.0, handbrake_force * handbrake * delta)
	longitudinal = move_toward(longitudinal, 0.0, rolling_resistance * delta * (1.0 + absf(longitudinal) * 0.04))
	longitudinal = clampf(longitudinal, -max_speed * 0.35, max_speed)
	var speed_factor := clampf(absf(longitudinal) / 6.0, 0.0, 1.0)
	var high_speed_falloff := 1.0 - 0.55 * clampf(absf(longitudinal) / max_speed, 0.0, 1.0)
	var direction := 1.0 if longitudinal >= 0.0 else -1.0
	if speed_factor > 0.01:
		rotate_y(-_steer_smooth * float(config.get("steering", 1.65)) * speed_factor * high_speed_falloff * direction * delta)
	# Preserve world momentum while the body yaws; grip then gradually aligns it.
	var world_horizontal: Vector3 = old_forward * longitudinal + old_right * lateral
	var new_forward: Vector3 = -global_transform.basis.z
	var new_right: Vector3 = global_transform.basis.x
	var new_longitudinal := world_horizontal.dot(new_forward)
	var new_lateral := world_horizontal.dot(new_right)
	var speed_ratio := clampf(absf(new_longitudinal) / max_speed, 0.0, 1.0)
	var counter_steering := absf(new_lateral) > 1.0 and signf(_steer_smooth) == -signf(new_lateral)
	var base_grip := float(config.get("grip", 8.0))
	var surface_grip := 1.0
	match surface_type:
		"sand":
			surface_grip = 0.72
		"dirt":
			surface_grip = 0.82
		"gravel":
			surface_grip = 0.90
		"water":
			surface_grip = 0.58
	base_grip *= surface_grip
	var grip := DriftMath.drift_grip(base_grip, _steer_smooth, throttle, handbrake, speed_ratio, counter_steering)
	var alignment := 1.0 - exp(-grip * delta)
	new_lateral = lerpf(new_lateral, 0.0, alignment)
	var next_horizontal: Vector3 = new_forward * new_longitudinal + new_right * new_lateral
	# A high-angle spin receives stability assistance instead of flipping the car.
	if DriftMath.slip_angle(new_forward, new_right, next_horizontal) > 70.0:
		new_lateral *= 0.82
		next_horizontal = new_forward * new_longitudinal + new_right * new_lateral
	velocity.x = next_horizontal.x
	velocity.z = next_horizontal.z
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif velocity.y < 0.0:
		velocity.y = -0.5
	var pre_collision_speed := Vector2(velocity.x, velocity.z).length()
	move_and_slide()
	var wall_impact := false
	for index in get_slide_collision_count():
		var slide_collision := get_slide_collision(index)
		# A floor contact is normal for CharacterBody3D and must not count as a crash.
		if absf(slide_collision.get_normal().y) < 0.5:
			wall_impact = true
			break
	if wall_impact:
		velocity.x *= 0.72
		velocity.z *= 0.72
		if pre_collision_speed > 2.0:
			var now := Time.get_ticks_msec()
			if now - _last_collision_ms > 250:
				_last_collision_ms = now
				collision.emit(pre_collision_speed)
	var current_horizontal := Vector3(velocity.x, 0.0, velocity.z)
	lateral_slip = current_horizontal.dot(new_right)
	drift_angle = DriftMath.slip_angle(new_forward, new_right, current_horizontal)
	drifting = DriftMath.is_drifting(drift_angle, current_horizontal.length(), lateral_slip, drift_angle_threshold, drift_minimum_speed)
	if drifting != _last_drifting:
		_last_drifting = drifting
		drift_changed.emit(drifting, drift_angle)

func _process(delta: float) -> void:
	if model != null and is_instance_valid(model):
		var forward: Vector3 = -global_transform.basis.z
		model.call("set_wheel_motion", velocity.dot(forward), _steer_smooth, delta)

func set_touch_input(action: String, pressed: bool) -> void:
	touch_input[action] = 1.0 if pressed else 0.0

func set_touch_axis(action: String, value: float) -> void:
	touch_input[action] = clampf(value, -1.0, 1.0)

func reset_state(spawn_transform: Transform3D) -> void:
	global_transform = spawn_transform
	velocity = Vector3.ZERO
	active = true
	drifting = false
	drift_angle = 0.0
	lateral_slip = 0.0
	_steer_smooth = 0.0
	current_steering = 0.0
	current_throttle = 0.0
	current_brake = 0.0
	current_handbrake = 0.0
	_last_drifting = false
	touch_input.clear()

func set_active(value: bool) -> void:
	active = value
	if not value:
		velocity = Vector3.ZERO

func set_surface_type(value: String) -> void:
	surface_type = value if value in ["asphalt", "sand", "dirt", "gravel", "water"] else "asphalt"

func get_wheel_spin() -> float:
	var speed_factor := clampf(get_speed_kmh() / 45.0, 0.0, 1.0)
	return clampf((current_throttle * 0.42 + current_handbrake * 0.75) * (1.0 - speed_factor), 0.0, 1.0)

func get_speed_kmh() -> float:
	return Vector2(velocity.x, velocity.z).length() * 3.6

func get_forward_speed() -> float:
	return velocity.dot(-global_transform.basis.z)

func is_drifting() -> bool:
	return drifting

func get_drift_angle() -> float:
	return drift_angle

func get_lateral_slip() -> float:
	return lateral_slip
