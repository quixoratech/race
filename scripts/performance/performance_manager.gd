extends Node

const PRESETS = {
	"Performance": {"render_scale": 0.55, "shadow_distance": 35.0, "shadows": false, "particles": 8, "vegetation": 0.0, "structures": 0.25, "lights": false, "reflections": 0, "post": false, "view_distance": 120.0, "fog": 0.012, "texture_quality": 0.25, "lod_distance": 120.0, "particle_density": 0.25},
	"Low": {"render_scale": 0.65, "shadow_distance": 45.0, "shadows": true, "particles": 12, "vegetation": 0.35, "structures": 0.5, "lights": true, "reflections": 0, "post": false, "view_distance": 180.0, "fog": 0.01, "texture_quality": 0.40, "lod_distance": 180.0, "particle_density": 0.50},
	"Medium": {"render_scale": 0.8, "shadow_distance": 65.0, "shadows": true, "particles": 24, "vegetation": 0.65, "structures": 0.75, "lights": true, "reflections": 1, "post": false, "view_distance": 240.0, "fog": 0.008, "texture_quality": 0.65, "lod_distance": 240.0, "particle_density": 0.75},
	"High": {"render_scale": 0.9, "shadow_distance": 90.0, "shadows": true, "particles": 40, "vegetation": 0.85, "structures": 1.0, "lights": true, "reflections": 1, "post": true, "view_distance": 300.0, "fog": 0.006, "texture_quality": 0.85, "lod_distance": 320.0, "particle_density": 1.0},
	"Ultra": {"render_scale": 1.0, "shadow_distance": 120.0, "shadows": true, "particles": 64, "vegetation": 1.0, "structures": 1.0, "lights": true, "reflections": 2, "post": true, "view_distance": 400.0, "fog": 0.004, "texture_quality": 1.0, "lod_distance": 400.0, "particle_density": 1.0}
}
const AUTO_LEVELS = ["Performance", "Low", "Medium", "High", "Ultra"]

var viewport: Viewport
var world_environment: WorldEnvironment
var sun: DirectionalLight3D
var track
var effects
var camera: Camera3D
var auto_mode: bool = false
var current_preset: String = "Medium"
var current_level: int = 2
var _frame_time: float = 0.0
var _frame_count: int = 0
var _low_seconds: float = 0.0
var _high_seconds: float = 0.0
var _cooldown: float = 0.0

func setup(preset: String, target_viewport: Viewport, environment_node: WorldEnvironment, sun_node: DirectionalLight3D, track_node, effects_node, camera_node: Camera3D) -> void:
	viewport = target_viewport
	world_environment = environment_node
	sun = sun_node
	track = track_node
	effects = effects_node
	camera = camera_node
	auto_mode = preset == "Auto"
	if auto_mode:
		current_level = 2
		current_preset = "Medium"
	else:
		current_preset = preset if PRESETS.has(preset) else "Medium"
	_apply_current()

func _apply_current() -> void:
	if not PRESETS.has(current_preset):
		current_preset = "Medium"
	var settings: Dictionary = PRESETS[current_preset]
	if viewport != null:
		viewport.scaling_3d_scale = float(settings["render_scale"])
	if sun != null:
		sun.shadow_enabled = bool(settings["shadows"])
		sun.directional_shadow_max_distance = float(settings["shadow_distance"])
	if world_environment != null and world_environment.environment != null:
		var environment := world_environment.environment
		environment.glow_enabled = bool(settings["post"])
		environment.glow_intensity = 0.22 if bool(settings["post"]) else 0.0
		environment.adjustment_enabled = bool(settings["post"])
		environment.adjustment_saturation = 1.0 if bool(settings["post"]) else 0.94
		environment.fog_density = float(settings["fog"])
		environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if int(settings["reflections"]) == 0 else Environment.REFLECTION_SOURCE_SKY
	if track != null:
		track.set_quality(current_preset)
		track.set_vegetation_density(float(settings["vegetation"]))
		track.set_structure_density(float(settings["structures"]))
		track.set_lighting_quality(bool(settings["lights"]))
		track.set_texture_quality(float(settings["texture_quality"]))
		track.set_lod_distance(float(settings["lod_distance"]))
	if effects != null:
		effects.set_quality(current_preset)
	if camera != null:
		camera.far = float(settings["view_distance"])

func set_preset(preset: String) -> void:
	auto_mode = preset == "Auto"
	if auto_mode:
		current_level = 2
		current_preset = "Medium"
	elif PRESETS.has(preset):
		current_preset = preset
	else:
		current_preset = "Medium"
	_low_seconds = 0.0
	_high_seconds = 0.0
	_cooldown = 0.0
	_apply_current()

func _process(delta: float) -> void:
	if not auto_mode:
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	_frame_time += delta
	_frame_count += 1
	if _frame_time < 1.0:
		return
	var average := _frame_time / float(_frame_count)
	_frame_time = 0.0
	_frame_count = 0
	if average > 0.022:
		_low_seconds += 1.0
		_high_seconds = 0.0
	elif average < 0.014:
		_high_seconds += 1.0
		_low_seconds = 0.0
	else:
		_low_seconds = 0.0
		_high_seconds = 0.0
	if _cooldown <= 0.0 and _low_seconds >= 3.0 and current_level > 0:
		current_level -= 1
		current_preset = AUTO_LEVELS[current_level]
		_low_seconds = 0.0
		_cooldown = 4.0
		_apply_current()
	elif _cooldown <= 0.0 and _high_seconds >= 8.0 and current_level < AUTO_LEVELS.size() - 1:
		current_level += 1
		current_preset = AUTO_LEVELS[current_level]
		_high_seconds = 0.0
		_cooldown = 6.0
		_apply_current()

func get_configuration() -> Dictionary:
	return {"preset": current_preset, "auto": auto_mode, "settings": PRESETS[current_preset].duplicate(true)}
