extends Node3D

var track
var world
var surface: MeshInstance3D
var material: ShaderMaterial
var center := Vector3(-158.0, -0.18, 10.0)
var size := Vector2(88.0, 118.0)
var wind_strength: float = 0.35
var wind_direction: Vector3 = Vector3(1.0, 0.0, 0.25).normalized()

func build(track_node, world_node) -> void:
	track = track_node
	world = world_node
	var plane := PlaneMesh.new()
	plane.size = size
	plane.subdivide_width = 24
	plane.subdivide_depth = 24
	surface = MeshInstance3D.new()
	surface.name = "AnimatedWater"
	surface.mesh = plane
	surface.position = center
	material = ShaderMaterial.new()
	material.shader = load("res://assets/shaders/water.gdshader")
	surface.material_override = material
	add_child(surface)
	set_wind(wind_strength, wind_direction)

func contains_point(point: Vector3) -> bool:
	return absf(point.x - center.x) <= size.x * 0.5 and absf(point.z - center.z) <= size.y * 0.5

func set_wind(strength: float, direction: Vector3) -> void:
	wind_strength = clampf(strength, 0.0, 1.5)
	if direction.length_squared() > 0.001:
		wind_direction = direction.normalized()
	if material != null:
		material.set_shader_parameter("wind_strength", wind_strength)
		material.set_shader_parameter("wind_direction", wind_direction)
		material.set_shader_parameter("wave_strength", 0.10 + wind_strength * 0.10)

func set_quality(preset: String) -> void:
	if surface == null:
		return
	surface.visible = preset != "Performance"
	if material != null:
		material.set_shader_parameter("wave_strength", 0.08 if preset == "Low" else 0.16)

func get_configuration() -> Dictionary:
	return {"center": center, "size": size, "wind_strength": wind_strength, "visible": surface != null and surface.visible}
