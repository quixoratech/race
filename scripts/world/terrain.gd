extends Node3D

# A low-cost procedural terrain mesh. The road remains the gameplay collision
# surface; this mesh supplies surrounding soil, sand and distant height variation.
var track
var surface: MeshInstance3D
var material: StandardMaterial3D
var noise: FastNoiseLite
var noise_texture: NoiseTexture2D
var terrain_size: float = 420.0
var terrain_steps: int = 42

func build(track_node) -> void:
	track = track_node
	noise = FastNoiseLite.new()
	noise.seed = 4816
	noise.frequency = 0.035
	noise.fractal_octaves = 3
	noise_texture = NoiseTexture2D.new()
	noise_texture.width = 256
	noise_texture.height = 256
	noise_texture.seamless = true
	noise_texture.noise = noise
	material = StandardMaterial3D.new()
	material.albedo_color = Color(0.42, 0.38, 0.28)
	material.roughness = 0.96
	material.metallic = 0.0
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = noise_texture
	material.uv1_scale = Vector3(22, 22, 22)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := terrain_size * 0.5
	var step := terrain_size / float(terrain_steps)
	for z in terrain_steps:
		for x in terrain_steps:
			var p00 := Vector3(-half + x * step, 0, -half + z * step)
			var p10 := p00 + Vector3(step, 0, 0)
			var p01 := p00 + Vector3(0, 0, step)
			var p11 := p00 + Vector3(step, 0, step)
			_add_vertex(tool, p00)
			_add_vertex(tool, p01)
			_add_vertex(tool, p10)
			_add_vertex(tool, p10)
			_add_vertex(tool, p01)
			_add_vertex(tool, p11)
	tool.generate_normals()
	surface = MeshInstance3D.new()
	surface.name = "TerrainMesh"
	surface.mesh = tool.commit()
	surface.material_override = material
	add_child(surface)

func _add_vertex(tool: SurfaceTool, point: Vector3) -> void:
	var distance := distance_to_track(point)
	var variation := noise.get_noise_2d(point.x + 91.0, point.z - 37.0)
	var sand := clampf(variation * 0.65 + 0.5, 0.0, 1.0)
	var color := Color(0.16, 0.20, 0.12).lerp(Color(0.58, 0.45, 0.27), sand * 0.62)
	if distance < 11.0:
		color = Color(0.16, 0.17, 0.16)
	elif distance < 17.0:
		color = color.lerp(Color(0.34, 0.31, 0.24), 0.45)
	tool.set_color(color)
	tool.add_vertex(Vector3(point.x, height_at(point), point.z))

func height_at(point: Vector3) -> float:
	var distance := distance_to_track(point)
	if distance < 9.0:
		return -0.28
	var broad := noise.get_noise_2d(point.x, point.z) if noise != null else 0.0
	var ridge := sin(point.x * 0.025) + cos(point.z * 0.031)
	var rise := clampf((distance - 9.0) / 105.0, 0.0, 1.0)
	return -0.32 + rise * (broad * 2.1 + ridge * 0.42)

func distance_to_track(point: Vector3) -> float:
	if track == null:
		return 100.0
	var p := Vector2(point.x, point.z)
	var closest := 100000.0
	for segment in track.segments:
		var a := Vector2(segment["a"].x, segment["a"].z)
		var b := Vector2(segment["b"].x, segment["b"].z)
		var ab := b - a
		var denominator := ab.length_squared()
		var t := 0.0 if denominator <= 0.001 else clampf((p - a).dot(ab) / denominator, 0.0, 1.0)
		closest = minf(closest, p.distance_to(a + ab * t))
	return closest

func surface_at(point: Vector3) -> String:
	var distance := distance_to_track(point)
	if distance < 9.0:
		return "asphalt"
	if distance < 14.0:
		return "gravel"
	var variation := noise.get_noise_2d(point.x + 91.0, point.z - 37.0) if noise != null else 0.0
	if variation > 0.18:
		return "sand"
	return "dirt"

func set_texture_quality(quality: float) -> void:
	if noise_texture == null:
		return
	var size := int(lerpf(64.0, 256.0, clampf(quality, 0.0, 1.0)))
	noise_texture.width = size
	noise_texture.height = size
