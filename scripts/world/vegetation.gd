extends Node3D

# Deterministic, reusable procedural vegetation and weathered rocks. Trunks and
# rocks stay planted; only crowns and grass clumps receive a small wind sway.
var track
var world
var tree_roots: Array[Node3D] = []
var swaying: Array[Node3D] = []
var grass_clumps: Array[Node3D] = []
var rock_roots: Array[Node3D] = []
var bark_material: StandardMaterial3D
var leaf_materials: Array = []
var rock_materials: Array = []
var grass_material: StandardMaterial3D
var mesh_cache: Dictionary = {}
var wind_strength: float = 0.35
var wind_direction: Vector3 = Vector3(1.0, 0.0, 0.25).normalized()
var elapsed: float = 0.0
var density: float = 0.65
var rng := RandomNumberGenerator.new()

func build(track_node, world_node) -> void:
	track = track_node
	world = world_node
	rng.seed = 4816
	bark_material = _material(Color(0.20, 0.12, 0.065), 0.96, 0.0)
	leaf_materials = [
		_material(Color(0.055, 0.20, 0.085), 0.9, 0.0),
		_material(Color(0.10, 0.29, 0.11), 0.88, 0.0),
		_material(Color(0.18, 0.34, 0.12), 0.92, 0.0),
	]
	rock_materials = [
		_material(Color(0.25, 0.27, 0.27), 1.0, 0.0),
		_material(Color(0.36, 0.32, 0.26), 0.98, 0.0),
		_material(Color(0.18, 0.21, 0.22), 1.0, 0.0),
	]
	grass_material = _material(Color(0.16, 0.32, 0.10), 0.94, 0.0)
	for index in 30:
		var angle := float(index) * TAU / 30.0 + rng.randf_range(-0.12, 0.12)
		var radius := rng.randf_range(92.0, 185.0)
		var point := Vector3(cos(angle) * radius, 0, sin(angle) * radius)
		if world.distance_to_track(point) < 15.0:
			continue
		_make_tree(point, index)
	for index in 46:
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(18.0, 185.0)
		var point := Vector3(cos(angle) * radius, 0, sin(angle) * radius)
		if world.distance_to_track(point) < 11.0:
			continue
		_make_rock(point, index)
	for index in 72:
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(12.0, 120.0)
		var point := Vector3(cos(angle) * radius, 0, sin(angle) * radius)
		if world.distance_to_track(point) < 10.0:
			continue
		_make_grass(point, index)
	set_density(density)

func _make_tree(point: Vector3, index: int) -> void:
	var tree := Node3D.new()
	tree.name = "Tree%02d" % index
	tree.position = Vector3(point.x, world.height_at(point), point.z)
	add_child(tree)
	var height := rng.randf_range(4.5, 8.5)
	var radius := rng.randf_range(0.16, 0.34)
	var trunk := MeshInstance3D.new()
	trunk.mesh = _cylinder_mesh()
	trunk.material_override = bark_material
	trunk.scale = Vector3(radius, height, radius)
	trunk.position = Vector3(0, height * 0.5, 0)
	tree.add_child(trunk)
	var crown := Node3D.new()
	crown.position = Vector3(0, height * 0.72, 0)
	crown.set_meta("phase", rng.randf_range(0.0, TAU))
	tree.add_child(crown)
	for branch_index in 3:
		var branch := MeshInstance3D.new()
		branch.mesh = _cylinder_mesh()
		branch.material_override = bark_material
		var branch_length := rng.randf_range(1.0, 2.0)
		branch.scale = Vector3(radius * 0.42, branch_length, radius * 0.42)
		branch.position = Vector3(0, branch_index * 0.42, 0)
		branch.rotation = Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(0.0, TAU), rng.randf_range(-0.8, 0.8))
		crown.add_child(branch)
	for foliage_index in 4:
		var foliage := MeshInstance3D.new()
		foliage.mesh = _sphere_mesh()
		foliage.material_override = leaf_materials[(index + foliage_index) % leaf_materials.size()]
		var foliage_radius := rng.randf_range(1.0, 1.8)
		foliage.scale = Vector3(foliage_radius, foliage_radius * 0.72, foliage_radius)
		foliage.position = Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.2, 1.8), rng.randf_range(-1.0, 1.0))
		crown.add_child(foliage)
	tree_roots.append(tree)
	swaying.append(crown)

func _make_rock(point: Vector3, index: int) -> void:
	var rock := Node3D.new()
	rock.name = "Rock%02d" % index
	var horizontal := rng.randf_range(0.45, 1.65)
	var vertical := rng.randf_range(0.25, 0.85)
	rock.position = Vector3(point.x, world.height_at(point) + vertical * 0.65, point.z)
	rock.rotation = Vector3(rng.randf_range(-0.25, 0.25), rng.randf_range(0.0, TAU), rng.randf_range(-0.25, 0.25))
	add_child(rock)
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = _sphere_mesh()
	mesh_instance.material_override = rock_materials[index % rock_materials.size()]
	mesh_instance.scale = Vector3(horizontal, vertical, horizontal * rng.randf_range(0.65, 1.25))
	rock.add_child(mesh_instance)
	var chip := MeshInstance3D.new()
	chip.mesh = _sphere_mesh()
	chip.material_override = rock_materials[(index + 1) % rock_materials.size()]
	chip.scale = Vector3(horizontal * 0.42, vertical * 0.35, horizontal * 0.36)
	chip.position = Vector3(horizontal * 0.65, -vertical * 0.25, horizontal * 0.25)
	rock.add_child(chip)
	rock_roots.append(rock)

func _make_grass(point: Vector3, index: int) -> void:
	var clump := Node3D.new()
	clump.name = "Grass%02d" % index
	clump.position = Vector3(point.x, world.height_at(point), point.z)
	clump.set_meta("phase", rng.randf_range(0.0, TAU))
	add_child(clump)
	for blade in 3:
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.mesh = _box_mesh()
		mesh_instance.material_override = grass_material
		mesh_instance.scale = Vector3(0.045, rng.randf_range(0.22, 0.48), 0.045)
		mesh_instance.position = Vector3((blade - 1) * 0.09, 0.18, (blade % 2) * 0.08)
		mesh_instance.rotation.z = (blade - 1) * 0.18
		clump.add_child(mesh_instance)
	grass_clumps.append(clump)

func _process(delta: float) -> void:
	elapsed += delta
	var phase_time := elapsed * (0.65 + wind_strength * 0.8)
	for crown in swaying:
		if not is_instance_valid(crown):
			continue
		var phase := float(crown.get_meta("phase", 0.0))
		crown.rotation.z = sin(phase_time + phase) * 0.035 * wind_strength
		crown.rotation.x = cos(phase_time * 0.83 + phase) * 0.022 * wind_strength
	for clump in grass_clumps:
		if not is_instance_valid(clump):
			continue
		var phase := float(clump.get_meta("phase", 0.0))
		clump.rotation.z = sin(phase_time * 1.4 + phase) * 0.10 * wind_strength

func set_wind(strength: float, direction: Vector3) -> void:
	wind_strength = clampf(strength, 0.0, 1.5)
	if direction.length_squared() > 0.001:
		wind_direction = direction.normalized()

func set_density(value: float) -> void:
	density = clampf(value, 0.0, 1.0)
	_apply_density(tree_roots, density)
	_apply_density(rock_roots, maxf(density, 0.35))
	_apply_density(grass_clumps, density)

func _apply_density(nodes: Array, value: float) -> void:
	var visible_count := int(ceil(nodes.size() * value))
	for index in nodes.size():
		nodes[index].visible = index < visible_count

func set_quality(preset: String) -> void:
	var densities := {"Performance": 0.12, "Low": 0.35, "Medium": 0.65, "High": 0.85, "Ultra": 1.0, "Auto": 0.65}
	set_density(float(densities.get(preset, 0.65)))

func set_lod_distance(distance: float) -> void:
	for tree in tree_roots:
		_set_range(tree, distance)
	for rock in rock_roots:
		_set_range(rock, distance)

func _set_range(node: Node, distance: float) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).visibility_range_end = distance
	for child in node.get_children():
		_set_range(child, distance)

func get_wind_configuration() -> Dictionary:
	return {"strength": wind_strength, "direction": wind_direction, "swaying_crowns": swaying.size(), "grass_clumps": grass_clumps.size()}

func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

func _cylinder_mesh() -> CylinderMesh:
	var key := "cylinder"
	if not mesh_cache.has(key):
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.65
		mesh.bottom_radius = 1.0
		mesh.height = 1.0
		mesh.radial_segments = 7
		mesh_cache[key] = mesh
	return mesh_cache[key]

func _sphere_mesh() -> SphereMesh:
	var key := "sphere"
	if not mesh_cache.has(key):
		var mesh := SphereMesh.new()
		mesh.radius = 1.0
		mesh.height = 2.0
		mesh.radial_segments = 8
		mesh.rings = 4
		mesh_cache[key] = mesh
	return mesh_cache[key]

func _box_mesh() -> BoxMesh:
	var key := "box"
	if not mesh_cache.has(key):
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE
		mesh_cache[key] = mesh
	return mesh_cache[key]
