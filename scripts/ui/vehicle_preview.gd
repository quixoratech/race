extends SubViewportContainer

const VehicleModel = preload("res://scripts/vehicles/vehicle_model.gd")
var pending_config: Dictionary = {}
var model: Node3D
var viewport: SubViewport

func _ready() -> void:
	stretch = true
	custom_minimum_size = Vector2(360, 210)
	viewport = SubViewport.new()
	viewport.size = Vector2i(480, 280)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.035, 0.055, 0.09)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.65, 0.75, 0.9)
	environment.ambient_light_energy = 0.8
	var world := WorldEnvironment.new()
	world.environment = environment
	viewport.add_child(world)
	var camera := Camera3D.new()
	camera.position = Vector3(4.2, 2.3, -5.2)
	camera.fov = 48.0
	viewport.add_child(camera)
	camera.look_at(Vector3(0, 0.75, 0))
	camera.current = true
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45, -30, 0)
	light.shadow_enabled = true
	viewport.add_child(light)
	model = VehicleModel.new()
	viewport.add_child(model)
	model.build(pending_config)

func set_vehicle(config: Dictionary) -> void:
	pending_config = config.duplicate(true)
	if model != null and is_instance_valid(model):
		model.build(pending_config)
