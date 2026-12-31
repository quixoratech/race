extends Node3D

var vehicle: CharacterBody3D
var track
var quality: String = "Medium"
var smoke_left: CPUParticles3D
var smoke_right: CPUParticles3D
var wheel_emitters: Array[CPUParticles3D] = []
var skid_pool: Array[MeshInstance3D] = []
var skid_index: int = 0
var active_skid_count: int = 64
var skid_timer: float = 0.0
var particle_material: StandardMaterial3D
var wind_strength: float = 0.35
var wind_direction: Vector3 = Vector3(1.0, 0.0, 0.25).normalized()
var surface_type: String = "asphalt"
var _base_amounts: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_build_particle_material()
	# Match VehicleModel's wheel order: left/right front, then left/right rear.
	for index in 4:
		var emitter := _make_emitter(index)
		wheel_emitters.append(emitter)
		add_child(emitter)
		if index == 2:
			smoke_left = emitter
		elif index == 3:
			smoke_right = emitter
	_build_skid_pool()
	set_quality(quality)

func _build_particle_material() -> void:
	particle_material = StandardMaterial3D.new()
	particle_material.albedo_color = Color(0.72, 0.78, 0.84, 0.24)
	particle_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	particle_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	particle_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	particle_material.vertex_color_use_as_albedo = true
	particle_material.cull_mode = BaseMaterial3D.CULL_DISABLED

func _make_emitter(index: int) -> CPUParticles3D:
	var emitter := CPUParticles3D.new()
	emitter.name = "WheelEmitter%d" % index
	emitter.amount = 24
	emitter.lifetime = 1.4
	emitter.lifetime_randomness = 0.35
	emitter.emitting = false
	emitter.local_coords = false
	emitter.direction = Vector3(0, 1, 0)
	emitter.spread = 35.0
	emitter.gravity = Vector3(0, 0.35, 0)
	emitter.initial_velocity_min = 0.35
	emitter.initial_velocity_max = 1.2
	emitter.scale_amount_min = 0.35
	emitter.scale_amount_max = 1.1
	emitter.damping_min = 0.1
	emitter.damping_max = 0.4
	emitter.angular_velocity_min = -20.0
	emitter.angular_velocity_max = 20.0
	emitter.angle_min = 0.0
	emitter.angle_max = 360.0
	emitter.randomness = 0.25
	emitter.color = Color.WHITE
	var quad := QuadMesh.new()
	quad.size = Vector2(1.3, 1.3)
	quad.material = particle_material
	emitter.mesh = quad
	var expansion := Curve.new()
	expansion.add_point(Vector2(0.0, 0.25))
	expansion.add_point(Vector2(0.25, 1.0))
	expansion.add_point(Vector2(1.0, 1.8))
	emitter.scale_amount_curve = expansion
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.0))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	fade.add_point(0.18, Color(1, 1, 1, 0.42))
	fade.add_point(0.68, Color(1, 1, 1, 0.20))
	emitter.color_ramp = fade
	return emitter

func _build_skid_pool() -> void:
	var skid_material := StandardMaterial3D.new()
	skid_material.albedo_color = Color(0.008, 0.01, 0.014, 0.72)
	skid_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skid_material.roughness = 1.0
	skid_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mark_mesh := BoxMesh.new()
	mark_mesh.size = Vector3(0.16, 0.012, 0.78)
	mark_mesh.material = skid_material
	for index in 96:
		var mark := MeshInstance3D.new()
		mark.mesh = mark_mesh
		mark.visible = false
		add_child(mark)
		skid_pool.append(mark)

func _process(delta: float) -> void:
	if vehicle == null or not is_instance_valid(vehicle):
		_stop_emitters()
		return
	if track != null:
		surface_type = track.get_surface_type(vehicle.global_position)
	var speed: float = vehicle.get_speed_kmh()
	var slip := absf(vehicle.get_lateral_slip())
	var handbrake := float(vehicle.current_handbrake)
	var brake := float(vehicle.current_brake)
	var throttle := float(vehicle.current_throttle)
	var wheel_spin := float(vehicle.call("get_wheel_spin")) if vehicle.has_method("get_wheel_spin") else 0.0
	var loose_surface := surface_type in ["sand", "dirt", "gravel"]
	var intensity := clampf(slip / 9.0 + handbrake * 0.65 + wheel_spin * 0.45, 0.0, 1.0)
	var should_emit := speed > 3.0 and (slip > 1.2 or handbrake > 0.2 or wheel_spin > 0.25)
	if brake > 0.55 and speed > 18.0:
		should_emit = true
		intensity = maxf(intensity, 0.45)
	if loose_surface and speed > 10.0 and (throttle > 0.15 or slip > 0.8):
		should_emit = true
		intensity = maxf(intensity, 0.30)
	if surface_type == "water" and speed > 8.0:
		should_emit = true
		intensity = maxf(intensity, 0.55)
	_update_particle_look(intensity)
	var positions: Array[Vector3] = []
	if vehicle.model != null and vehicle.model.has_method("get_wheel_contact_positions"):
		positions = vehicle.model.get_wheel_contact_positions()
	for index in wheel_emitters.size():
		var emitter := wheel_emitters[index]
		if index < positions.size():
			emitter.global_position = positions[index]
		emitter.emitting = should_emit and intensity > 0.08
		emitter.speed_scale = clampf(0.65 + intensity * 0.8, 0.65, 1.45)
		emitter.direction = (Vector3(0, 1, 0) + wind_direction * wind_strength * 0.16).normalized()
	if not should_emit or surface_type != "asphalt" or not vehicle.is_drifting():
		skid_timer = 0.0
		return
	skid_timer -= delta
	if skid_timer <= 0.0 and positions.size() >= 4:
		_add_skid_mark_at(positions[2], vehicle.global_transform.basis)
		_add_skid_mark_at(positions[3], vehicle.global_transform.basis)
		skid_timer = 0.075

func _update_particle_look(intensity: float) -> void:
	if particle_material == null:
		return
	var color := Color(0.72, 0.78, 0.84, 0.24)
	if surface_type in ["sand", "dirt", "gravel"]:
		color = Color(0.68, 0.52, 0.28, 0.34)
	elif surface_type == "water":
		color = Color(0.55, 0.75, 0.85, 0.42)
	color.a *= clampf(0.55 + intensity * 0.65, 0.55, 1.0)
	particle_material.albedo_color = color

func _add_skid_mark_at(position: Vector3, basis: Basis) -> void:
	if skid_pool.is_empty() or active_skid_count <= 0:
		return
	if skid_index >= active_skid_count:
		skid_index = 0
	var mark := skid_pool[skid_index]
	skid_index = (skid_index + 1) % active_skid_count
	mark.visible = true
	mark.global_transform = Transform3D(basis, position + Vector3(0, 0.035, 0))

# Kept for compatibility with the original effect controller.
func _add_skid_mark(local_x: float) -> void:
	if vehicle == null:
		return
	_add_skid_mark_at(vehicle.global_transform * Vector3(local_x, 0.035, 1.35), vehicle.global_transform.basis)

func set_track(track_node) -> void:
	track = track_node

func set_wind(strength: float, direction: Vector3) -> void:
	wind_strength = clampf(strength, 0.0, 1.5)
	if direction.length_squared() > 0.001:
		wind_direction = direction.normalized()

func set_quality(preset: String) -> void:
	quality = preset
	var amounts := {"Performance": 8, "Low": 12, "Medium": 24, "High": 40, "Ultra": 64, "Auto": 24}
	var marks := {"Performance": 24, "Low": 36, "Medium": 64, "High": 80, "Ultra": 96, "Auto": 64}
	_base_amounts = amounts.duplicate()
	for emitter in wheel_emitters:
		emitter.amount = int(amounts.get(preset, 24))
	if smoke_left != null:
		smoke_left.amount = int(amounts.get(preset, 24))
	if smoke_right != null:
		smoke_right.amount = int(amounts.get(preset, 24))
	active_skid_count = int(marks.get(preset, 64))
	if active_skid_count > 0:
		skid_index %= active_skid_count
	for index in skid_pool.size():
		if index >= active_skid_count:
			skid_pool[index].visible = false

func _stop_emitters() -> void:
	for emitter in wheel_emitters:
		if is_instance_valid(emitter):
			emitter.emitting = false

func clear() -> void:
	_stop_emitters()
	for mark in skid_pool:
		mark.visible = false
	skid_index = 0

func _exit_tree() -> void:
	clear()
