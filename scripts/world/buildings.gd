extends Node3D

# Original low-poly city scenery with facade depth, windows, roofs and balconies.
var track
var world
var building_roots: Array[Node3D] = []
var materials: Dictionary = {}
var unit_box: BoxMesh
var rng := RandomNumberGenerator.new()

func build(track_node, world_node) -> void:
	track = track_node
	world = world_node
	rng.seed = 9121
	unit_box = BoxMesh.new()
	unit_box.size = Vector3.ONE
	materials["concrete"] = _material(Color(0.38, 0.40, 0.42), 0.88, 0.0)
	materials["warm"] = _material(Color(0.48, 0.34, 0.25), 0.9, 0.0)
	materials["cool"] = _material(Color(0.25, 0.34, 0.40), 0.82, 0.08)
	materials["roof"] = _material(Color(0.12, 0.15, 0.18), 0.82, 0.15)
	materials["trim"] = _material(Color(0.16, 0.19, 0.21), 0.72, 0.25)
	materials["window"] = _material(Color(0.10, 0.28, 0.38), 0.18, 0.35)
	materials["window"].emission_enabled = true
	materials["window"].emission = Color(0.16, 0.42, 0.58)
	materials["window"].emission_energy_multiplier = 0.65
	for index in 12:
		var angle := float(index) * TAU / 12.0 + 0.08
		var radius := rng.randf_range(150.0, 190.0)
		var point := Vector3(cos(angle) * radius, 0, sin(angle) * radius)
		_make_building(point, index)

func _make_building(point: Vector3, index: int) -> void:
	var root := Node3D.new()
	root.name = "Building%02d" % index
	root.position = Vector3(point.x, world.height_at(point), point.z)
	root.rotation.y = rng.randf_range(-PI, PI)
	add_child(root)
	var width := rng.randf_range(11.0, 20.0)
	var depth := rng.randf_range(10.0, 17.0)
	var height := rng.randf_range(10.0, 27.0)
	var facade_key: String = ["concrete", "warm", "cool"][index % 3]
	_box(root, Vector3(width, height, depth), materials[facade_key], Vector3(0, height * 0.5, 0))
	_box(root, Vector3(width + 0.6, 0.45, depth + 0.6), materials["roof"], Vector3(0, height + 0.2, 0))
	_box(root, Vector3(width * 0.35, 1.2, depth * 0.35), materials["trim"], Vector3(0, height + 0.9, 0))
	for x in [-width * 0.5, width * 0.5]:
		for z in [-depth * 0.5, depth * 0.5]:
			_box(root, Vector3(0.42, height, 0.42), materials["trim"], Vector3(x, height * 0.5, z))
	var floors := maxi(2, int(height / 4.0))
	var columns := maxi(2, int(width / 3.5))
	for floor_index in floors:
		var y := 2.0 + floor_index * 3.4
		if y > height - 1.0:
			continue
		for column in columns:
			var x := (float(column) - (columns - 1) * 0.5) * (width / columns)
			_box(root, Vector3(1.25, 1.45, 0.12), materials["window"], Vector3(x, y, -depth * 0.5 - 0.07))
			_box(root, Vector3(1.25, 1.45, 0.12), materials["window"], Vector3(x, y, depth * 0.5 + 0.07))
		if index % 3 == 0 and floor_index > 0:
			_box(root, Vector3(width * 0.72, 0.18, 1.1), materials["trim"], Vector3(0, y - 0.9, -depth * 0.5 - 0.55))
			for rail in 5:
				_box(root, Vector3(0.08, 0.75, 0.08), materials["trim"], Vector3((float(rail) - 2.0) * width * 0.15, y - 0.45, -depth * 0.5 - 1.0))
	_box(root, Vector3(1.8, 2.5, 0.18), materials["trim"], Vector3(0, 1.25, -depth * 0.5 - 0.1))
	_box(root, Vector3(width * 0.8, 0.12, 0.18), materials["roof"], Vector3(0, 3.0, -depth * 0.5 - 0.12))
	building_roots.append(root)

func _box(parent: Node3D, size: Vector3, material: Material, position: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = unit_box
	instance.material_override = material
	instance.scale = size
	instance.position = position
	parent.add_child(instance)
	return instance

func set_density(value: float) -> void:
	var visible_count := int(ceil(building_roots.size() * clampf(value, 0.0, 1.0)))
	for index in building_roots.size():
		building_roots[index].visible = index < visible_count

func set_quality(preset: String) -> void:
	var densities := {"Performance": 0.25, "Low": 0.5, "Medium": 0.75, "High": 1.0, "Ultra": 1.0, "Auto": 0.75}
	set_density(float(densities.get(preset, 0.75)))

func set_lod_distance(distance: float) -> void:
	for building in building_roots:
		_set_range(building, distance)

func _set_range(node: Node, distance: float) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).visibility_range_end = distance
	for child in node.get_children():
		_set_range(child, distance)

func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material
