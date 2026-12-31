extends SceneTree

const DriftMath = preload("res://scripts/vehicle/drift_math.gd")
const DriftScorer = preload("res://scripts/gameplay/drift_scorer.gd")
const SaveStore = preload("res://scripts/save/save_store.gd")
const VehicleCatalog = preload("res://scripts/core/vehicle_catalog.gd")
const PerformanceManager = preload("res://scripts/performance/performance_manager.gd")
const AudioManager = preload("res://scripts/audio/audio_manager.gd")

var passed: int = 0
var failed: int = 0

func _initialize() -> void:
	for test_name in ["test_drift_math", "test_scoring", "test_save_recovery", "test_catalog", "test_tuning_config", "test_performance_presets", "test_resource_loading", "test_audio_assets"]:
		if call(test_name) != true:
			failed += 1
			push_error("FAIL %s: test did not finish" % test_name)
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		push_error("FAIL " + label)

func test_drift_math() -> bool:
	var forward := Vector3.FORWARD
	var right := Vector3.RIGHT
	var velocity := Vector3(5, 0, -10)
	var angle := DriftMath.slip_angle(forward, right, velocity)
	check(angle > 0.0, "slip angle is nonzero")
	var normal_grip := DriftMath.drift_grip(8.0, 0.8, 0.5, 0.0, 0.8, false)
	var handbrake_grip := DriftMath.drift_grip(8.0, 0.8, 0.5, 1.0, 0.8, false)
	var counter_grip := DriftMath.drift_grip(8.0, 0.8, 0.5, 1.0, 0.8, true)
	check(handbrake_grip < normal_grip, "handbrake reduces grip")
	check(counter_grip > handbrake_grip, "counter-steering restores grip")
	check(DriftMath.is_drifting(20.0, 40.0, 3.0), "valid drift is detected")
	check(not DriftMath.is_drifting(20.0, 5.0, 3.0), "low speed is not a drift")
	check(DriftMath.is_drifting(20.0, 8.0, 3.0, 18.0, 7.0), "configured drift threshold is honored")
	check(not DriftMath.is_drifting(20.0, 8.0, 3.0, 22.0, 7.0), "configured drift threshold rejects shallow slip")
	return true

func test_scoring() -> bool:
	var scorer := DriftScorer.new()
	var events: Dictionary = scorer.update(0.1, 30.0, 80.0, 4.0, true, false)
	check(scorer.score > 0, "drift awards points")
	check(scorer.combo > 1.0, "drift builds combo")
	check(bool(events["started"]), "drift start event")
	var before := scorer.score
	scorer.update(0.1, 30.0, 80.0, 4.0, false, false)
	check(scorer.combo == 1.0, "off-track ends combo")
	check(scorer.score >= before, "off-track cannot reduce earned score")
	var stationary_score := scorer.score
	scorer.update(1.0, 0.0, 0.0, 0.0, true, false)
	check(scorer.score == stationary_score, "stationary car cannot farm score")
	var collision_scorer := DriftScorer.new()
	collision_scorer.update(0.1, 30.0, 80.0, 4.0, true, false)
	var collision_score := collision_scorer.score
	var collision_events: Dictionary = collision_scorer.cancel_drift()
	check(collision_scorer.score == collision_score, "collision cancellation does not award a drift bonus")
	check(collision_scorer.combo == 1.0 and not collision_scorer.active, "collision cancels the active combo")
	check(bool(collision_events["combo_lost"]), "collision reports combo loss")
	return true

func test_save_recovery() -> bool:
	var store := SaveStore.new()
	store.storage_path = "user://overdrive_test_save.json"
	store.data["best_score"] = 123
	check(store.save_data(), "save file writes")
	store.data = {}
	store.load_data()
	check(int(store.data["best_score"]) == 123, "saved score reloads")
	var file := FileAccess.open(store.storage_path, FileAccess.WRITE)
	if file != null:
		file.store_string("{not valid json")
		file.close()
	store.load_data()
	check(int(store.data["best_score"]) == 0, "malformed save recovers to defaults")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.storage_path))
	return true

func test_catalog() -> bool:
	check(VehicleCatalog.all().size() == 3, "three vehicle configurations")
	check(VehicleCatalog.get_vehicle("ronin")["id"] == "ronin", "vehicle selection resolves")
	check(VehicleCatalog.get_vehicle("unknown")["id"] == "kitsune", "unknown vehicle falls back safely")
	return true

func test_performance_presets() -> bool:
	check(PerformanceManager.PRESETS.size() == 5, "five graphics presets")
	var previous_scale := 0.0
	for preset in PerformanceManager.AUTO_LEVELS:
		var settings: Dictionary = PerformanceManager.PRESETS[preset]
		check(float(settings["render_scale"]) > previous_scale, "render scale increases: " + preset)
		previous_scale = float(settings["render_scale"])
	var manager := PerformanceManager.new()
	manager.set_preset("Ultra")
	check(manager.current_preset == "Ultra" and not manager.auto_mode, "manual preset stays manual")
	manager.set_preset("Auto")
	check(manager.auto_mode and manager.current_preset == "Medium", "Auto starts at Medium")
	manager.set_preset("Low")
	check(not manager.auto_mode and manager.current_preset == "Low", "manual selection disables Auto")
	manager.free()
	return true

func test_resource_loading() -> bool:
	var scenes := [
		"res://scenes/main/main.tscn",
		"res://scenes/menus/main_menu.tscn",
		"res://scenes/gameplay/race.tscn",
		"res://scenes/tracks/drift_district.tscn",
		"res://scenes/vehicles/vehicle.tscn",
		"res://scenes/ui/hud.tscn",
		"res://scenes/ui/touch_controls.tscn",
		"res://scenes/ui/vehicle_preview.tscn",
	]
	for path in scenes:
		var scene := load(path) as PackedScene
		check(scene != null and scene.can_instantiate(), "scene loads: " + path)
	check(load("res://assets/audio/default_bus_layout.tres") != null, "audio bus layout loads")
	var icon_image := Image.new()
	check(icon_image.load_svg_from_string(FileAccess.get_file_as_string("res://icon.svg")) == OK, "application icon SVG decodes")
	return true

func test_audio_assets() -> bool:
	var manager := AudioManager.new()
	root.add_child(manager)
	manager.setup({"master_volume": 0.0, "engine_volume": 0.0, "effects_volume": 0.0})
	check(manager.players.size() == 6, "six audio players are created")
	for key in ["engine", "tire", "ambient", "wind", "collision", "ui"]:
		var player: AudioStreamPlayer = manager.players.get(key)
		check(player != null and player.stream != null, "audio stream loads: " + key)
	manager.free()
	return true

func test_tuning_config() -> bool:
	var file := ConfigFile.new()
	check(file.load("res://assets/vehicle_tuning.cfg") == OK, "tuning config loads")
	check(float(file.get_value("physics", "gravity", 0.0)) > 0.0, "gravity is positive")
	check(float(file.get_value("drift", "angle_threshold", 0.0)) > 0.0, "drift threshold is positive")
	return true
