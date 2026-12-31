extends Camera3D

var target
var base_fov: float = 68.0
var look_smoothed: Vector3 = Vector3.ZERO
var shake_time: float = 0.0
var has_look_target: bool = false

func setup(vehicle: Node3D) -> void:
	target = vehicle
	current = true
	has_look_target = false

func _ready() -> void:
	current = true
	fov = base_fov

func _physics_process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var forward: Vector3 = -target.global_transform.basis.z
	var right: Vector3 = target.global_transform.basis.x
	var speed: float = float(target.call("get_speed_kmh"))
	var drift: float = float(target.call("get_drift_angle"))
	var speed_factor := clampf(speed / 220.0, 0.0, 1.0)
	var handbrake := 0.0
	if target.get("current_handbrake") != null:
		handbrake = float(target.get("current_handbrake"))
	var desired: Vector3 = target.global_transform * Vector3(0, 3.0 + speed_factor * 0.35, 6.2 + speed_factor * 1.1)
	var from: Vector3 = target.global_position + Vector3(0, 1.0, 0)
	var query := PhysicsRayQueryParameters3D.new()
	query.from = from
	query.to = desired
	query.collision_mask = 1
	query.exclude = [target.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var hit_position: Vector3 = hit["position"]
		desired = hit_position + (from - hit_position).normalized() * 0.35
	var smoothing := 1.0 - exp(-(5.0 + speed_factor * 2.0) * delta)
	global_position = global_position.lerp(desired, smoothing)
	var look_target: Vector3 = target.global_position + Vector3(0, 0.8, 0) + forward * (3.0 + speed_factor * 2.0)
	look_target += right * clampf(drift / 90.0, -1.0, 1.0) * 0.65
	if not has_look_target:
		look_smoothed = look_target
		has_look_target = true
	else:
		look_smoothed = look_smoothed.lerp(look_target, 1.0 - exp(-8.0 * delta))
	shake_time += delta * (10.0 + speed_factor * 8.0)
	var shake := clampf((handbrake * 0.035 + maxf(drift - 25.0, 0.0) / 90.0 * 0.025) * speed_factor, 0.0, 0.055)
	var shake_offset := Vector3(sin(shake_time * 1.7), cos(shake_time * 1.3), sin(shake_time * 0.9)) * shake
	global_position += shake_offset
	if global_position.distance_to(look_smoothed) > 0.1:
		look_at(look_smoothed + shake_offset * 0.18, Vector3.UP)
	fov = lerpf(fov, get_target_fov(speed), 1.0 - exp(-3.0 * delta))

func get_target_fov(speed: float) -> float:
	return base_fov + clampf(speed / 220.0, 0.0, 1.0) * 12.0
