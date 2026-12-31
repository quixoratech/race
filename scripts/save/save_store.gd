extends RefCounted

const DEFAULT_DATA = {
	"selected_vehicle": "kitsune",
	"selected_track": "drift_district",
	"graphics_preset": "Medium",
	"master_volume": 0.8,
	"engine_volume": 0.75,
	"effects_volume": 0.8,
	"control_layout": "Buttons",
	"best_score": 0,
	"best_lap": 0,
	"best_drift_time": 0.0
}
const VEHICLE_IDS = ["kitsune", "ronin", "motegi"]
const GRAPHICS_PRESETS = ["Auto", "Performance", "Low", "Medium", "High", "Ultra"]
const CONTROL_LAYOUTS = ["Buttons", "Slider"]

var storage_path: String = "user://overdrive_save.json"
var data: Dictionary = DEFAULT_DATA.duplicate(true)

func _init() -> void:
	data = DEFAULT_DATA.duplicate(true)

func load_data() -> Dictionary:
	data = DEFAULT_DATA.duplicate(true)
	if not FileAccess.file_exists(storage_path):
		return data
	var file := FileAccess.open(storage_path, FileAccess.READ)
	if file == null:
		return data
	var json_text := file.get_as_text()
	file.close()
	var parser := JSON.new()
	if parser.parse(json_text) != OK:
		return data
	var parsed: Variant = parser.data
	if typeof(parsed) != TYPE_DICTIONARY:
		return data
	_merge_valid(parsed)
	return data

func save_data() -> bool:
	var file := FileAccess.open(storage_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return true

func _merge_valid(incoming: Dictionary) -> void:
	for key in DEFAULT_DATA.keys():
		if not incoming.has(key):
			continue
		var value: Variant = incoming[key]
		match key:
			"selected_vehicle":
				if value in VEHICLE_IDS:
					data[key] = value
			"selected_track":
				if value == "drift_district":
					data[key] = value
			"graphics_preset":
				if value in GRAPHICS_PRESETS:
					data[key] = value
			"control_layout":
				if value in CONTROL_LAYOUTS:
					data[key] = value
			"master_volume", "engine_volume", "effects_volume":
				if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
					data[key] = clampf(float(value), 0.0, 1.0)
			"best_score", "best_lap":
				if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
					data[key] = maxi(0, int(value))
			"best_drift_time":
				if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
					data[key] = maxf(0.0, float(value))
