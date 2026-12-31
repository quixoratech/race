extends Node3D

# Lightweight weather transitions shared by sky, fog, wet road, rain and sand.
var track
var environment: Environment
var sky_material: ProceduralSkyMaterial
var sun: DirectionalLight3D
var asphalt: StandardMaterial3D
var base_asphalt_color := Color(0.075, 0.085, 0.105)
var rain: CPUParticles3D
var airborne_sand: CPUParticles3D
var cloud_root: Node3D
var clouds: Array[Node3D] = []
var cloud_material: StandardMaterial3D
var weather_mode: String = "Clear"
var wind_strength: float = 0.35
var wind_direction: Vector3 = Vector3(1.0, 0.0, 0.25).normalized()
var weather_blend: float = 0.0
var elapsed: float = 0.0
var quality: String = "Medium"

func setup(track_node) -> void:
	track = track_node
	if track.world_environment != null and track.world_environment.environment != null:
		environment = track.world_environment.environment
		if environment.sky != null:
			sky_material = environment.sky.sky_material as ProceduralSkyMaterial
	sun = track.sun
	asphalt = track.asphalt
	if asphalt != null:
		base_asphalt_color = asphalt.albedo_color
	_build_rain()
	_build_airborne_sand()
	_build_clouds()
	set_weather("Clear")

func _build_rain() -> void:
	rain = CPUParticles3D.new()
	rain.name = "Rain"
	rain.amount = 140
	rain.lifetime = 1.35
	rain.emitting = false
	rain.local_coords = false
	rain.direction = Vector3(0, -1, 0)
	rain.spread = 4.0
	rain.gravity = Vector3(0, -9.8, 0)
	rain.initial_velocity_min = 7.0
	rain.initial_velocity_max = 11.0
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(30, 12, 30)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.025, 0.65, 0.025)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.55, 0.72, 0.88, 0.42)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	rain.mesh = mesh
	add_child(rain)

func _build_airborne_sand() -> void:
	airborne_sand = CPUParticles3D.new()
	airborne_sand.name = "AirborneSand"
	airborne_sand.amount = 48
	airborne_sand.lifetime = 2.8
	airborne_sand.emitting = false
	airborne_sand.local_coords = false
	airborne_sand.direction = wind_direction
	airborne_sand.spread = 18.0
	airborne_sand.gravity = Vector3(0, -0.15, 0)
	airborne_sand.initial_velocity_min = 0.4
	airborne_sand.initial_velocity_max = 1.8
	airborne_sand.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	airborne_sand.emission_box_extents = Vector3(35, 2.0, 35)
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.12, 0.12)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.68, 0.52, 0.28, 0.28)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mesh.material = material
	airborne_sand.mesh = mesh
	add_child(airborne_sand)

func _build_clouds() -> void:
	cloud_root = Node3D.new()
	cloud_root.name = "CloudLayer"
	add_child(cloud_root)
	cloud_material = StandardMaterial3D.new()
	cloud_material.albedo_color = Color(0.72, 0.78, 0.84, 0.24)
	cloud_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloud_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var cloud_mesh := SphereMesh.new()
	cloud_mesh.radius = 1.0
	cloud_mesh.height = 2.0
	cloud_mesh.radial_segments = 12
	cloud_mesh.rings = 6
	cloud_mesh.material = cloud_material
	for index in 8:
		var cloud := MeshInstance3D.new()
		cloud.mesh = cloud_mesh
		cloud.position = Vector3(cos(float(index) * TAU / 8.0) * 145.0, 42.0 + (index % 3) * 5.0, sin(float(index) * TAU / 8.0) * 145.0)
		cloud.scale = Vector3(13.0 + (index % 3) * 4.0, 2.2, 7.0 + (index % 2) * 3.0)
		cloud_root.add_child(cloud)
		clouds.append(cloud)

func _process(delta: float) -> void:
	elapsed += delta
	var target_blend := 1.0 if weather_mode == "Rain" else (0.55 if weather_mode == "Dust" else 0.0)
	weather_blend = move_toward(weather_blend, target_blend, delta * 0.22)
	var vehicle_position := Vector3.ZERO
	if track != null and track.get_parent() != null and track.get_parent().get("vehicle") != null:
		vehicle_position = track.get_parent().vehicle.global_position
	if rain != null:
		rain.global_position = vehicle_position + Vector3(0, 9.0, 0)
		rain.emitting = weather_mode == "Rain" and weather_blend > 0.15
	if airborne_sand != null:
		airborne_sand.global_position = vehicle_position + Vector3(0, 1.0, 0)
		airborne_sand.direction = wind_direction
		airborne_sand.emitting = weather_mode == "Dust" or wind_strength > 0.85
		airborne_sand.initial_velocity_min = 0.3 + wind_strength * 0.8
		airborne_sand.initial_velocity_max = 1.0 + wind_strength * 2.0
	if environment != null:
		environment.fog_density = lerpf(0.006, 0.018 if weather_mode == "Rain" else 0.012, weather_blend)
		environment.fog_light_color = Color(0.55, 0.68, 0.82).lerp(Color(0.32, 0.38, 0.43), weather_blend)
		environment.adjustment_saturation = lerpf(0.94, 0.72, weather_blend)
	if sky_material != null:
		sky_material.sky_top_color = Color(0.12, 0.28, 0.52).lerp(Color(0.12, 0.16, 0.22), weather_blend)
		sky_material.sky_horizon_color = Color(0.72, 0.82, 0.92).lerp(Color(0.38, 0.43, 0.48), weather_blend)
	if sun != null:
		sun.light_energy = lerpf(1.1, 0.48, weather_blend)
	if asphalt != null:
		asphalt.roughness = lerpf(0.92, 0.28, weather_blend)
		asphalt.albedo_color = base_asphalt_color.lerp(base_asphalt_color.darkened(0.32), weather_blend)
	for index in clouds.size():
		var cloud := clouds[index]
		cloud.position += wind_direction * wind_strength * delta * (0.35 + index * 0.025)
		if cloud.position.length() > 210.0:
			cloud.position = -wind_direction * 150.0 + Vector3(0, cloud.position.y, 0)

func set_weather(mode: String) -> void:
	weather_mode = mode if mode in ["Clear", "Dust", "Rain"] else "Clear"

func set_wind(strength: float, direction: Vector3) -> void:
	wind_strength = clampf(strength, 0.0, 1.5)
	if direction.length_squared() > 0.001:
		wind_direction = direction.normalized()
	if airborne_sand != null:
		airborne_sand.direction = wind_direction

func set_quality(preset: String) -> void:
	quality = preset
	if rain != null:
		rain.amount = {"Performance": 40, "Low": 70, "Medium": 140, "High": 190, "Ultra": 240, "Auto": 140}.get(preset, 140)
	if airborne_sand != null:
		airborne_sand.amount = {"Performance": 12, "Low": 24, "Medium": 48, "High": 72, "Ultra": 96, "Auto": 48}.get(preset, 48)
	if cloud_root != null:
		cloud_root.visible = preset != "Performance"

func get_configuration() -> Dictionary:
	return {"weather": weather_mode, "wind_strength": wind_strength, "wind_direction": wind_direction, "rain_amount": rain.amount if rain != null else 0, "sand_amount": airborne_sand.amount if airborne_sand != null else 0}

func _exit_tree() -> void:
	if rain != null:
		rain.emitting = false
	if airborne_sand != null:
		airborne_sand.emitting = false
