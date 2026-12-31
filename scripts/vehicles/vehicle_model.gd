extends Node3D

var config: Dictionary = {}
var wheel_spinners: Array[Node3D] = []
var front_pivots: Array[Node3D] = []
var wheel_pivots: Array[Node3D] = []
var body_root: Node3D
var mesh_cache: Dictionary = {}
var suspension_time: float = 0.0

func build(vehicle_config: Dictionary) -> void:
	config = vehicle_config.duplicate(true)
	for child in get_children():
		remove_child(child)
		child.queue_free()
	wheel_spinners.clear()
	front_pivots.clear()
	wheel_pivots.clear()
	mesh_cache.clear()
	body_root = Node3D.new()
	body_root.name = "BodyAndAero"
	add_child(body_root)
	var base_color: Color = config.get("color", Color(1.0, 0.3, 0.1))
	var paint := _material(base_color, 0.20, 0.72)
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var paint_dark := _material(base_color.darkened(0.38), 0.28, 0.62)
	var glass := _material(Color(0.025, 0.09, 0.14, 0.82), 0.08, 0.28)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rubber := _material(Color(0.018, 0.022, 0.028), 0.94, 0.0)
	var rim := _material(Color(0.58, 0.65, 0.72), 0.20, 0.88)
	var trim := _material(Color(0.035, 0.045, 0.06), 0.62, 0.28)
	var headlight := _material(Color(0.85, 0.95, 1.0), 0.12, 0.1)
	headlight.emission_enabled = true
	headlight.emission = Color(0.65, 0.85, 1.0)
	headlight.emission_energy_multiplier = 2.2
	var taillight := _material(Color(0.8, 0.015, 0.025), 0.18, 0.1)
	taillight.emission_enabled = true
	taillight.emission = Color(1.0, 0.01, 0.02)
	taillight.emission_energy_multiplier = 2.0
	_build_body(paint, paint_dark, glass, trim)
	_build_wheels(rubber, rim, trim)
	_build_lights_and_aero(headlight, taillight, paint_dark, trim)

func _build_body(paint: Material, paint_dark: Material, glass: Material, trim: Material) -> void:
	var body := SurfaceTool.new()
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Lower body and separate hood/trunk planes give a less boxy silhouette.
	var v := [
		Vector3(-0.92, 0.30, -2.12), Vector3(0.92, 0.30, -2.12),
		Vector3(0.98, 0.34, 2.10), Vector3(-0.98, 0.34, 2.10),
		Vector3(-0.86, 0.82, -1.82), Vector3(0.86, 0.82, -1.82),
		Vector3(0.94, 0.86, 1.82), Vector3(-0.94, 0.86, 1.82),
		Vector3(-0.80, 0.98, -0.92), Vector3(0.80, 0.98, -0.92),
		Vector3(0.82, 0.98, 1.10), Vector3(-0.82, 0.98, 1.10),
	]
	_quad(body, v[0], v[3], v[2], v[1])
	_quad(body, v[4], v[5], v[6], v[7])
	_quad(body, v[8], v[9], v[10], v[11])
	_quad(body, v[0], v[1], v[5], v[4])
	_quad(body, v[3], v[7], v[6], v[2])
	_quad(body, v[0], v[4], v[7], v[3])
	_quad(body, v[1], v[2], v[6], v[5])
	_quad(body, v[4], v[8], v[11], v[7])
	_quad(body, v[5], v[6], v[10], v[9])
	var body_mesh := MeshInstance3D.new()
	body_mesh.name = "SculptedBody"
	body.generate_normals()
	body_mesh.mesh = body.commit()
	body_mesh.material_override = paint
	body_root.add_child(body_mesh)
	# Glass cabin with separate windshield, rear glass and side windows.
	var cabin := SurfaceTool.new()
	cabin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := [
		Vector3(-0.72, 0.91, -0.86), Vector3(0.72, 0.91, -0.86),
		Vector3(0.74, 0.91, 1.18), Vector3(-0.74, 0.91, 1.18),
		Vector3(-0.54, 1.43, -0.25), Vector3(0.54, 1.43, -0.25),
		Vector3(0.54, 1.43, 0.68), Vector3(-0.54, 1.43, 0.68),
	]
	_quad(cabin, c[0], c[1], c[5], c[4])
	_quad(cabin, c[3], c[7], c[6], c[2])
	_quad(cabin, c[0], c[4], c[7], c[3])
	_quad(cabin, c[1], c[2], c[6], c[5])
	var cabin_mesh := MeshInstance3D.new()
	cabin_mesh.name = "GlassCabin"
	cabin.generate_normals()
	cabin_mesh.mesh = cabin.commit()
	cabin_mesh.material_override = glass
	body_root.add_child(cabin_mesh)
	_box(Vector3(1.12, 0.07, 0.94), paint_dark, Vector3(0, 1.45, 0.20))
	# Hood/trunk seams, doors, handles and side sills.
	_box(Vector3(1.42, 0.035, 0.055), trim, Vector3(0, 0.90, -1.30))
	_box(Vector3(1.42, 0.035, 0.055), trim, Vector3(0, 0.91, 1.38))
	for x in [-0.91, 0.91]:
		_box(Vector3(0.045, 0.48, 1.18), paint_dark, Vector3(x, 0.63, 0.05))
		_box(Vector3(0.07, 0.055, 0.24), trim, Vector3(x * 1.02, 0.83, 0.30))
		_box(Vector3(0.16, 0.12, 0.28), trim, Vector3(x * 1.08, 1.00, -0.48))
		_box(Vector3(0.055, 0.22, 0.34), paint, Vector3(x * 1.08, 1.00, -0.48))
	_box(Vector3(1.88, 0.16, 0.26), trim, Vector3(0, 0.36, -2.08))
	_box(Vector3(1.88, 0.16, 0.26), trim, Vector3(0, 0.36, 2.08))
	_box(Vector3(1.68, 0.08, 0.18), paint_dark, Vector3(0, 0.25, -2.12))
	_box(Vector3(1.68, 0.08, 0.18), paint_dark, Vector3(0, 0.25, 2.12))

func _build_wheels(rubber: Material, rim: Material, trim: Material) -> void:
	for x in [-1.0, 1.0]:
		for z in [-1.35, 1.35]:
			var pivot := Node3D.new()
			pivot.name = "WheelPivot"
			pivot.position = Vector3(x, 0.42, z)
			add_child(pivot)
			wheel_pivots.append(pivot)
			if z < 0:
				front_pivots.append(pivot)
			var spinner := Node3D.new()
			pivot.add_child(spinner)
			var tire := MeshInstance3D.new()
			var tire_mesh := CylinderMesh.new()
			tire_mesh.top_radius = 0.38
			tire_mesh.bottom_radius = 0.38
			tire_mesh.height = 0.28
			tire_mesh.radial_segments = 24
			tire.mesh = tire_mesh
			tire.material_override = rubber
			tire.rotation.z = PI * 0.5
			spinner.add_child(tire)
			var wheel_rim := MeshInstance3D.new()
			var rim_mesh := CylinderMesh.new()
			rim_mesh.top_radius = 0.235
			rim_mesh.bottom_radius = 0.235
			rim_mesh.height = 0.30
			rim_mesh.radial_segments = 16
			wheel_rim.mesh = rim_mesh
			wheel_rim.material_override = rim
			wheel_rim.rotation.z = PI * 0.5
			spinner.add_child(wheel_rim)
			var hub := MeshInstance3D.new()
			var hub_mesh := CylinderMesh.new()
			hub_mesh.top_radius = 0.085
			hub_mesh.bottom_radius = 0.085
			hub_mesh.height = 0.32
			hub_mesh.radial_segments = 12
			hub.mesh = hub_mesh
			hub.material_override = trim
			hub.rotation.z = PI * 0.5
			spinner.add_child(hub)
			for spoke in 6:
				var angle := float(spoke) * TAU / 6.0
				_box(Vector3(0.31, 0.035, 0.29), rim, Vector3(0, cos(angle) * 0.13, sin(angle) * 0.13), Vector3(angle, 0, 0), spinner)
			for tread in 10:
				var angle := float(tread) * TAU / 10.0
				_box(Vector3(0.29, 0.045, 0.10), rubber, Vector3(0, cos(angle) * 0.365, sin(angle) * 0.365), Vector3(angle, 0, 0), spinner)
			wheel_spinners.append(spinner)

func _build_lights_and_aero(headlight: Material, taillight: Material, paint_dark: Material, trim: Material) -> void:
	for x in [-0.58, 0.58]:
		_box(Vector3(0.42, 0.16, 0.08), headlight, Vector3(x, 0.72, -2.16))
		_box(Vector3(0.42, 0.14, 0.08), taillight, Vector3(x, 0.72, 2.16))
	_box(Vector3(0.82, 0.18, 0.06), trim, Vector3(0, 0.48, -2.19))
	for x in [-0.28, 0.0, 0.28]:
		_box(Vector3(0.12, 0.10, 0.04), trim, Vector3(x, 0.48, -2.23))
	_box(Vector3(1.65, 0.08, 0.38), paint_dark, Vector3(0, 1.25, 1.76))
	for x in [-0.65, 0.65]:
		_box(Vector3(0.08, 0.45, 0.08), trim, Vector3(x, 1.0, 1.76))
	for x in [-0.55, 0.55]:
		var exhaust := MeshInstance3D.new()
		var exhaust_mesh := CylinderMesh.new()
		exhaust_mesh.top_radius = 0.09
		exhaust_mesh.bottom_radius = 0.09
		exhaust_mesh.height = 0.18
		exhaust_mesh.radial_segments = 12
		exhaust.mesh = exhaust_mesh
		exhaust.material_override = trim
		exhaust.rotation.x = PI * 0.5
		exhaust.position = Vector3(x, 0.34, 2.20)
		body_root.add_child(exhaust)

func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	tool.add_vertex(a)
	tool.add_vertex(b)
	tool.add_vertex(c)
	tool.add_vertex(a)
	tool.add_vertex(c)
	tool.add_vertex(d)

func _box(size: Vector3, material: Material, position: Vector3, rotation: Vector3 = Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = _box_mesh()
	instance.material_override = material
	instance.scale = size
	instance.position = position
	instance.rotation = rotation
	if parent == null:
		parent = body_root if body_root != null else self
	parent.add_child(instance)
	return instance

func _box_mesh() -> BoxMesh:
	if not mesh_cache.has("box"):
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE
		mesh_cache["box"] = mesh
	return mesh_cache["box"]

func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

func set_wheel_motion(speed: float, steering: float, delta: float) -> void:
	suspension_time += delta * (2.0 + absf(speed) * 0.08)
	for pivot in front_pivots:
		pivot.rotation.y = steering * 0.42
	for spinner in wheel_spinners:
		spinner.rotation.x += speed * delta / 0.38
	if body_root != null:
		body_root.rotation.z = lerpf(body_root.rotation.z, -steering * clampf(absf(speed) / 45.0, 0.0, 1.0) * 0.025, 1.0 - exp(-5.0 * delta))
		body_root.position.y = sin(suspension_time) * clampf(absf(speed) / 100.0, 0.0, 1.0) * 0.012

func get_wheel_contact_positions() -> Array[Vector3]:
	var positions: Array[Vector3] = []
	for pivot in wheel_pivots:
		if is_instance_valid(pivot):
			positions.append(pivot.global_transform * Vector3(0, -0.34, 0))
	return positions
