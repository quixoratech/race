extends Node3D

const Terrain = preload("res://scripts/world/terrain.gd")
const Vegetation = preload("res://scripts/world/vegetation.gd")
const Buildings = preload("res://scripts/world/buildings.gd")
const Water = preload("res://scripts/world/water.gd")
const Weather = preload("res://scripts/world/weather.gd")

var track
var terrain
var vegetation
var buildings
var water
var weather
var wind_strength: float = 0.35
var wind_direction: Vector3 = Vector3(1.0, 0.0, 0.25).normalized()

func build(track_node) -> void:
	track = track_node
	terrain = Terrain.new()
	terrain.name = "Terrain"
	add_child(terrain)
	terrain.build(track)
	vegetation = Vegetation.new()
	vegetation.name = "VegetationAndRocks"
	add_child(vegetation)
	vegetation.build(track, self)
	buildings = Buildings.new()
	buildings.name = "CityScenery"
	add_child(buildings)
	buildings.build(track, self)
	water = Water.new()
	water.name = "Water"
	add_child(water)
	water.build(track, self)
	weather = Weather.new()
	weather.name = "Weather"
	add_child(weather)
	weather.setup(track)
	set_wind(wind_strength, wind_direction)
	set_quality("Medium")

func height_at(point: Vector3) -> float:
	return terrain.height_at(point) if terrain != null else 0.0

func distance_to_track(point: Vector3) -> float:
	return terrain.distance_to_track(point) if terrain != null else 100.0

func surface_at(point: Vector3) -> String:
	if water != null and water.contains_point(point):
		return "water"
	return terrain.surface_at(point) if terrain != null else "dirt"

func set_vegetation_density(value: float) -> void:
	if vegetation != null:
		vegetation.set_density(value)

func set_structure_density(value: float) -> void:
	if buildings != null:
		buildings.set_density(value)

func set_lighting_quality(enabled: bool) -> void:
	if weather != null and weather.cloud_root != null:
		weather.cloud_root.visible = enabled

func set_texture_quality(value: float) -> void:
	if terrain != null:
		terrain.set_texture_quality(value)

func set_lod_distance(value: float) -> void:
	if vegetation != null:
		vegetation.set_lod_distance(value)
	if buildings != null:
		buildings.set_lod_distance(value)

func set_wind(strength: float, direction: Vector3) -> void:
	wind_strength = clampf(strength, 0.0, 1.5)
	if direction.length_squared() > 0.001:
		wind_direction = direction.normalized()
	if vegetation != null:
		vegetation.set_wind(wind_strength, wind_direction)
	if water != null:
		water.set_wind(wind_strength, wind_direction)
	if weather != null:
		weather.set_wind(wind_strength, wind_direction)

func set_weather(mode: String) -> void:
	if weather != null:
		weather.set_weather(mode)

func set_quality(preset: String) -> void:
	if vegetation != null:
		vegetation.set_quality(preset)
	if buildings != null:
		buildings.set_quality(preset)
	if water != null:
		water.set_quality(preset)
	if weather != null:
		weather.set_quality(preset)

func get_configuration() -> Dictionary:
	return {
		"terrain": terrain != null,
		"trees": vegetation.tree_roots.size() if vegetation != null else 0,
		"rocks": vegetation.rock_roots.size() if vegetation != null else 0,
		"buildings": buildings.building_roots.size() if buildings != null else 0,
		"water": water.get_configuration() if water != null else {},
		"weather": weather.get_configuration() if weather != null else {},
	}
