extends Node3D

const WorldDressing = preload("res://scripts/world/world_dressing.gd")
const ROAD_WIDTH := 16.0
const POINTS = [
	Vector3(-60, 0, 60), Vector3(-60, 0, -60),
	Vector3(-30, 0, -100), Vector3(60, 0, -100),
	Vector3(100, 0, -60), Vector3(100, 0, 60),
	Vector3(60, 0, 100), Vector3(-30, 0, 100)
]
var segments: Array = []
var prop_root: Node3D
var structure_root: Node3D
var light_root: Node3D
var asphalt: StandardMaterial3D
var concrete: StandardMaterial3D
var surface_noise: NoiseTexture2D
var line_material: StandardMaterial3D
var metal_material: StandardMaterial3D
var world_dressing
var box_mesh_cache: Dictionary = {}
var cylinder_mesh_cache: Dictionary = {}
var world_environment: WorldEnvironment
var sun: DirectionalLight3D

func _ready() -> void:
	_build_materials()
	_build_environment()
	prop_root = Node3D.new()
	prop_root.name = "TrackProps"
	add_child(prop_root)
	structure_root = Node3D.new()
	structure_root.name = "DistantStructures"
	add_child(structure_root)
	light_root = Node3D.new()
	light_root.name = "TrackLights"
	add_child(light_root)
	for index in POINTS.size():
		_add_segment(POINTS[index], POINTS[(index + 1) % POINTS.size()], index)
	_add_start_finish()
	_add_fences()
	world_dressing = WorldDressing.new()
	world_dressing.name = "WorldDressing"
	add_child(world_dressing)
	world_dressing.build(self)
	_add_track_lights()

func _build_materials() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.045
	noise.fractal_octaves = 3
	surface_noise = NoiseTexture2D.new()
	surface_noise.width = 256
	surface_noise.height = 256
	surface_noise.seamless = true
	surface_noise.noise = noise
	asphalt = _material(Color(0.075, 0.085, 0.105), 0.92, 0.0)
	asphalt.albedo_texture = surface_noise
	asphalt.uv1_scale = Vector3(4, 4, 4)
	concrete = _material(Color(0.42, 0.46, 0.5), 0.88, 0.0)
	concrete.albedo_texture = surface_noise
	concrete.uv1_scale = Vector3(2, 2, 2)
	line_material = _material(Color(0.92, 0.95, 1.0), 0.65, 0.0)
	metal_material = _material(Color(0.22, 0.28, 0.34), 0.35, 0.75)

func _build_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.28, 0.52)
	sky_material.sky_horizon_color = Color(0.72, 0.82, 0.92)
	sky_material.ground_bottom_color = Color(0.12, 0.15, 0.18)
	sky_material.ground_horizon_color = Color(0.55, 0.62, 0.68)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.72
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.05
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.05
	environment.adjustment_saturation = 0.94
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.55, 0.68, 0.82)
	environment.fog_density = 0.006
	environment.fog_aerial_perspective = 0.35
	environment.fog_sun_scatter = 0.15
	world_environment = WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)

func _add_segment(a: Vector3, b: Vector3, index: int) -> void:
	var direction := (b - a).normalized()
	var right := Vector3(-direction.z, 0, direction.x)
	var length := a.distance_to(b)
	var midpoint := (a + b) * 0.5
	var road_basis := Basis.looking_at(direction, Vector3.UP)
	segments.append({"a": a, "b": b, "direction": direction, "right": right, "length": length})
	var body := StaticBody3D.new()
	body.name = "RoadCollision%02d" % index
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	_add_box(body, Vector3(ROAD_WIDTH, 0.5, length + 0.5), midpoint + Vector3(0, -0.25, 0), road_basis, asphalt, true)
	_add_box(null, Vector3(ROAD_WIDTH, 0.12, length + 0.35), midpoint + Vector3(0, -0.06, 0), road_basis, asphalt, false)
	for side in [-1.0, 1.0]:
		var side_factor: float = float(side)
		var edge_center: Vector3 = midpoint + right * side_factor * (ROAD_WIDTH * 0.5 - 0.35) + Vector3(0, 0.025, 0)
		_add_box(null, Vector3(0.16, 0.025, length), edge_center, road_basis, line_material, false)
		var barrier_center: Vector3 = midpoint + right * side_factor * (ROAD_WIDTH * 0.5 + 0.55) + Vector3(0, 0.55, 0)
		_add_box(body, Vector3(0.5, 1.1, length + 0.25), barrier_center, road_basis, concrete, true)
	var dash_count := maxi(1, int(length / 12.0))
	for dash in dash_count:
		var t := (float(dash) + 0.5) / float(dash_count)
		var dash_center := a.lerp(b, t) + Vector3(0, 0.03, 0)
		_add_box(null, Vector3(0.18, 0.025, 2.8), dash_center, road_basis, line_material, false)

func _add_box(body: StaticBody3D, size: Vector3, position: Vector3, orientation: Basis, material: Material, collide: bool) -> void:
	var visual := _make_box(size, material)
	visual.transform = Transform3D(orientation, position)
	if body == null:
		add_child(visual)
	else:
		body.add_child(visual)
	if collide and body != null:
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		collision.transform = Transform3D(orientation, position)
		body.add_child(collision)

func _add_prop_box(parent: Node, size: Vector3, position: Vector3, material: Material, orientation: Basis = Basis.IDENTITY) -> void:
	var visual := _make_box(size, material)
	visual.transform = Transform3D(orientation, position)
	parent.add_child(visual)

func _make_box(size: Vector3, material: Material) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	var key := str(size)
	if not box_mesh_cache.has(key):
		var mesh := BoxMesh.new()
		mesh.size = size
		box_mesh_cache[key] = mesh
	visual.mesh = box_mesh_cache[key]
	visual.material_override = material
	return visual

func _add_cylinder(parent: Node, top: float, bottom: float, height: float, material: Material, position: Vector3, segments_count: int = 12) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	var key := "%s_%s_%s_%s" % [top, bottom, height, segments_count]
	if not cylinder_mesh_cache.has(key):
		var mesh := CylinderMesh.new()
		mesh.top_radius = top
		mesh.bottom_radius = bottom
		mesh.height = height
		mesh.radial_segments = segments_count
		cylinder_mesh_cache[key] = mesh
	visual.mesh = cylinder_mesh_cache[key]
	visual.material_override = material
	visual.position = position
	parent.add_child(visual)
	return visual

func _add_start_finish() -> void:
	var a: Vector3 = POINTS[0]
	var b: Vector3 = POINTS[1]
	var direction := (b - a).normalized()
	var right := Vector3(-direction.z, 0, direction.x)
	var start_basis := Basis.looking_at(direction, Vector3.UP)
	var center := a + direction * 2.0 + Vector3(0, 0.04, 0)
	var black := _material(Color(0.015, 0.02, 0.025), 0.8, 0.0)
	for stripe in 8:
		var offset := (float(stripe) - 3.5) * (ROAD_WIDTH / 8.0)
		var material := line_material if stripe % 2 == 0 else black
		_add_box(null, Vector3(ROAD_WIDTH / 8.0, 0.025, 1.4), center + right * offset, start_basis, material, false)
	for side in [-1.0, 1.0]:
		var side_factor: float = float(side)
		_add_prop_box(self, Vector3(0.35, 5.5, 0.35), a + right * side_factor * 9.0 + Vector3(0, 2.75, 0), metal_material)
	_add_prop_box(self, Vector3(18.5, 0.45, 0.5), a + Vector3(0, 5.4, 0), metal_material, start_basis)

func _add_fences() -> void:
	for index in range(0, segments.size(), 2):
		var segment: Dictionary = segments[index]
		var a: Vector3 = segment["a"]
		var b: Vector3 = segment["b"]
		var direction: Vector3 = segment["direction"]
		var right: Vector3 = segment["right"]
		var length: float = segment["length"]
		var orientation := Basis.looking_at(direction, Vector3.UP)
		for side in [-1.0, 1.0]:
			var side_factor: float = float(side)
			var rail_center := (a + b) * 0.5 + right * side_factor * (ROAD_WIDTH * 0.5 + 1.4) + Vector3(0, 1.55, 0)
			_add_prop_box(self, Vector3(0.08, 0.08, length), rail_center, metal_material, orientation)
		var post_count := maxi(1, int(length / 16.0))
		for post in post_count + 1:
			var t := float(post) / float(post_count)
			var post_position := a.lerp(b, t) + right * (ROAD_WIDTH * 0.5 + 1.4) + Vector3(0, 1.0, 0)
			_add_prop_box(self, Vector3(0.13, 2.0, 0.13), post_position, metal_material)

func _add_trackside_props() -> void:
	var cone_material := _material(Color(1.0, 0.25, 0.04), 0.7, 0.0)
	var tree_material := _material(Color(0.08, 0.25, 0.16), 0.95, 0.0)
	var trunk_material := _material(Color(0.22, 0.13, 0.07), 1.0, 0.0)
	for index in range(0, POINTS.size(), 2):
		var a: Vector3 = POINTS[index]
		var b: Vector3 = POINTS[(index + 1) % POINTS.size()]
		var direction := (b - a).normalized()
		var right := Vector3(-direction.z, 0, direction.x)
		var midpoint := (a + b) * 0.5
		for side in [-1.0, 1.0]:
			var side_factor: float = float(side)
			_add_cylinder(prop_root, 0.08, 0.28, 0.65, cone_material, midpoint + right * side_factor * (ROAD_WIDTH * 0.5 + 2.0) + Vector3(0, 0.33, 0), 10)
			var tree_position := midpoint + right * side_factor * 24.0 + direction * 8.0 + Vector3(0, 4.0, 0)
			_add_cylinder(prop_root, 1.8, 2.4, 5.0, tree_material, tree_position, 10)
			_add_cylinder(prop_root, 0.25, 0.35, 2.5, trunk_material, tree_position - Vector3(0, 3.0, 0), 8)

func _add_structures() -> void:
	var building_material := _material(Color(0.12, 0.17, 0.23), 0.82, 0.15)
	var window_material := _material(Color(0.18, 0.42, 0.55), 0.25, 0.35)
	window_material.emission_enabled = true
	window_material.emission = Color(0.12, 0.32, 0.45)
	window_material.emission_energy_multiplier = 0.5
	for index in 12:
		var angle := float(index) * TAU / 12.0
		var building_position := Vector3(cos(angle) * 175.0, 7.0 + float(index % 3) * 3.0, sin(angle) * 175.0)
		var size := Vector3(18.0 + float(index % 4) * 5.0, 14.0 + float(index % 3) * 5.0, 16.0)
		_add_prop_box(structure_root, size, building_position, building_material)
		_add_prop_box(structure_root, Vector3(size.x * 0.7, 1.0, 0.3), building_position + Vector3(0, 2.0, -size.z * 0.51), window_material)

func _add_track_lights() -> void:
	var lamp_material := _material(Color(0.8, 0.9, 1.0), 0.2, 0.1)
	lamp_material.emission_enabled = true
	lamp_material.emission = Color(0.65, 0.8, 1.0)
	lamp_material.emission_energy_multiplier = 1.5
	for index in range(0, POINTS.size(), 2):
		var light_position: Vector3 = POINTS[index] + Vector3(12, 0, 12)
		_add_cylinder(light_root, 0.12, 0.18, 5.0, metal_material, light_position + Vector3(0, 2.5, 0), 8)
		_add_prop_box(light_root, Vector3(0.7, 0.18, 0.35), light_position + Vector3(0, 5.0, 0), lamp_material)
		var lamp := OmniLight3D.new()
		lamp.position = light_position + Vector3(0, 4.8, 0)
		lamp.omni_range = 18.0
		lamp.light_energy = 0.45
		lamp.shadow_enabled = false
		light_root.add_child(lamp)

func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

func get_spawn_transform() -> Transform3D:
	var first: Vector3 = POINTS[0]
	var second: Vector3 = POINTS[1]
	var direction: Vector3 = (second - first).normalized()
	var spawn_basis := Basis.looking_at(direction, Vector3.UP)
	return Transform3D(spawn_basis, first + Vector3(0, 0.15, 0))

func get_checkpoint_position(index: int) -> Vector3:
	return POINTS[posmod(index, POINTS.size())] + Vector3(0, 0.2, 0)

func get_checkpoint_transform(index: int) -> Transform3D:
	var first: Vector3 = POINTS[posmod(index, POINTS.size())]
	var second: Vector3 = POINTS[posmod(index + 1, POINTS.size())]
	var direction: Vector3 = (second - first).normalized()
	var checkpoint_basis := Basis.looking_at(direction, Vector3.UP)
	return Transform3D(checkpoint_basis, first + Vector3(0, 0.15, 0))

func checkpoint_count() -> int:
	return POINTS.size()

func is_on_track(point: Vector3) -> bool:
	var p := Vector2(point.x, point.z)
	for segment in segments:
		var a := Vector2(segment["a"].x, segment["a"].z)
		var b := Vector2(segment["b"].x, segment["b"].z)
		var ab := b - a
		var denominator := ab.length_squared()
		var t := 0.0 if denominator <= 0.001 else clampf((p - a).dot(ab) / denominator, 0.0, 1.0)
		if p.distance_to(a + ab * t) <= ROAD_WIDTH * 0.5 + 1.0:
			return true
	return false

func set_quality(preset: String) -> void:
	if world_dressing != null:
		world_dressing.set_quality(preset)

func get_surface_type(point: Vector3) -> String:
	if world_dressing != null:
		return world_dressing.surface_at(point)
	return "asphalt" if is_on_track(point) else "dirt"

func set_texture_quality(quality: float) -> void:
	if surface_noise != null:
		var size := int(lerpf(64.0, 256.0, clampf(quality, 0.0, 1.0)))
		surface_noise.width = size
		surface_noise.height = size
	if world_dressing != null:
		world_dressing.set_texture_quality(quality)

func set_lod_distance(distance: float) -> void:
	if world_dressing != null:
		world_dressing.set_lod_distance(distance)

func set_wind(strength: float, direction: Vector3) -> void:
	if world_dressing != null:
		world_dressing.set_wind(strength, direction)

func set_weather(mode: String) -> void:
	if world_dressing != null:
		world_dressing.set_weather(mode)

func get_world_configuration() -> Dictionary:
	return world_dressing.get_configuration() if world_dressing != null else {}

func set_vegetation_density(density: float) -> void:
	if prop_root != null:
		prop_root.visible = density > 0.15
	if world_dressing != null:
		world_dressing.set_vegetation_density(density)

func set_structure_density(density: float) -> void:
	if structure_root != null:
		structure_root.visible = density > 0.25
	if world_dressing != null:
		world_dressing.set_structure_density(density)

func set_lighting_quality(enabled: bool) -> void:
	if light_root != null:
		light_root.visible = enabled
	if sun != null:
		sun.shadow_enabled = enabled
	if world_dressing != null:
		world_dressing.set_lighting_quality(enabled)
