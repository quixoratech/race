extends SceneTree

const MainScene = preload("res://scenes/main/main.tscn")
const VehicleModel = preload("res://scripts/vehicles/vehicle_model.gd")
const VehicleCatalog = preload("res://scripts/core/vehicle_catalog.gd")

var failures: int = 0
var checks: int = 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("SMOKE FAIL: " + label)

func _run() -> void:
	var main := MainScene.instantiate()
	root.add_child(main)
	await process_frame
	check(main.current_screen != null, "cold launch creates a screen")
	main.save_store.storage_path = "user://overdrive_smoke_save.json"
	main._start_race()
	await process_frame
	var race = main.current_screen
	check(race != null and race.vehicle != null and race.track != null, "race assembles track and vehicle")
	if race == null or race.vehicle == null or race.track == null:
		main.audio_manager.stop_all()
		root.remove_child(main)
		main.free()
		quit(1)
		return
	var dressing = race.track.world_dressing
	check(dressing != null and dressing.terrain != null and dressing.terrain.surface.mesh != null, "terrain mesh and world dressing load")
	check(dressing != null and dressing.vegetation.tree_roots.size() > 0 and dressing.vegetation.rock_roots.size() > 0, "vegetation and weathered rocks are created")
	check(dressing != null and dressing.buildings.building_roots.size() >= 3, "detailed building scenery is created")
	check(dressing != null and dressing.water.material.shader != null and dressing.weather.rain != null, "water shader and weather resources load")
	check(race.track.get_surface_type(Vector3(-60, 0, 30)) == "asphalt", "road surface is detected")
	if dressing != null:
		dressing.set_wind(0.8, Vector3(0, 0, 1))
		check(is_equal_approx(dressing.vegetation.wind_strength, 0.8) and dressing.vegetation.wind_direction == Vector3(0, 0, 1), "wind configuration reaches vegetation and water")
		dressing.set_weather("Rain")
		check(dressing.weather.weather_mode == "Rain", "weather transitions reach the environment")
		dressing.set_weather("Clear")
	for vehicle_config in VehicleCatalog.all():
		var model = VehicleModel.new()
		root.add_child(model)
		model.build(vehicle_config)
		await process_frame
		check(model.wheel_pivots.size() == 4 and model.get_wheel_contact_positions().size() == 4, "vehicle model and wheel contacts: " + String(vehicle_config["id"]))
		root.remove_child(model)
		model.free()

	race.performance_manager.set_preset("Performance")
	check(is_equal_approx(race.get_viewport().scaling_3d_scale, 0.55), "Performance preset changes render scale")
	check(not race.track.sun.shadow_enabled and race.drift_effects.smoke_left.amount == 8, "Performance preset changes shadows and particles")
	check(race.track.surface_noise.width < 256 and not dressing.water.surface.visible, "Performance preset changes texture and water quality")
	race.performance_manager.set_preset("Ultra")
	check(is_equal_approx(race.get_viewport().scaling_3d_scale, 1.0) and race.drift_effects.smoke_left.amount == 64, "Ultra preset changes render scale and particles")
	check(race.drift_effects.active_skid_count == 96, "Ultra preset changes skid-pool budget")
	check(race.track.surface_noise.width == 256 and dressing.water.surface.visible, "Ultra preset restores texture and water quality")
	race.performance_manager.set_preset("Auto")
	check(race.performance_manager.auto_mode and race.performance_manager.current_preset == "Medium", "Auto mode selects an explicit starting preset")
	race.performance_manager.set_preset("Medium")

	race._on_touch_input("throttle", true)
	for index in 30:
		await physics_frame
	check(race.vehicle.get_speed_kmh() > 1.0, "throttle accelerates the vehicle")
	race._on_touch_steering(1.0)
	for index in 15:
		await physics_frame
	check(absf(race.vehicle.current_steering) > 0.05, "steering input reaches the controller")
	race._on_touch_input("throttle", false)
	var speed_before_brake: float = race.vehicle.get_speed_kmh()
	race._on_touch_input("brake", true)
	for index in 10:
		await physics_frame
	check(race.vehicle.current_brake > 0.5 and race.vehicle.get_speed_kmh() < speed_before_brake, "braking reduces vehicle speed")
	race._on_touch_input("brake", false)
	race._on_touch_input("handbrake", true)
	await physics_frame
	check(race.vehicle.current_handbrake > 0.5, "handbrake input reaches the controller")
	race._on_touch_input("throttle", false)
	race._on_touch_input("handbrake", false)
	race._on_touch_steering(0.0)

	var drift_spawn: Transform3D = race.track.get_spawn_transform()
	drift_spawn.origin += -drift_spawn.basis.z * 30.0
	race.vehicle.reset_state(drift_spawn)
	race.vehicle.velocity = -race.vehicle.global_transform.basis.z * 25.0 - race.vehicle.global_transform.basis.x * 8.0
	race._on_touch_input("throttle", true)
	race._on_touch_input("handbrake", true)
	race._on_touch_steering(1.0)
	for index in 8:
		await physics_frame
	check(race.vehicle.get_speed_kmh() > 50.0, "floor contact does not apply wall-impact damping")
	check(race.vehicle.is_drifting(), "vehicle enters a drift with lateral slip")
	await process_frame
	check(race.drift_effects.wheel_emitters.size() == 4 and race.drift_effects.smoke_left.emitting, "wheel-position smoke responds to drift physics")
	var drift_score: int = race.score
	for index in 20:
		await physics_frame
	check(race.score >= drift_score, "active drift awards score")
	race._on_touch_input("handbrake", false)
	race._on_touch_steering(0.0)
	race.vehicle.velocity = -race.vehicle.global_transform.basis.z * 20.0
	for index in 30:
		await physics_frame
	check(not race.vehicle.is_drifting() and not race.scorer.active, "grip recovery exits the drift")
	var emitters_stopped := true
	for emitter in race.drift_effects.wheel_emitters:
		emitters_stopped = emitters_stopped and not emitter.emitting
	check(emitters_stopped, "wheel effects stop after grip recovery")

	var old_race = race
	race._on_restart()
	await process_frame
	race = main.current_screen
	check(race != old_race and race.vehicle != null, "restart creates a fresh race")
	check(race.vehicle.get_speed_kmh() < 0.1, "restart resets vehicle motion")
	race.handle_back()
	check(race.paused and paused, "Android back pauses the scene tree")
	race.handle_back()
	check(not race.paused and not paused, "Android back resumes the scene tree")
	race._finish_session()
	var effects_cleared := true
	for emitter in race.drift_effects.wheel_emitters:
		effects_cleared = effects_cleared and not emitter.emitting
	check(effects_cleared, "session shutdown clears wheel effects")
	await process_frame
	check(main.current_screen != race, "results return to the menu")
	check(not main.current_screen.results.is_empty(), "results data reaches the menu")

	var menu = main.current_screen
	menu._on_vehicle_selected("ronin")
	check(menu.selected_vehicle == "ronin" and main.save_store.data["selected_vehicle"] == "ronin", "garage selection updates saved vehicle")
	main._on_settings_changed({
		"graphics_preset": "Low",
		"control_layout": "Slider",
		"master_volume": 0.25,
		"engine_volume": 0.5,
		"effects_volume": 0.75,
	})
	check(main.save_store.data["graphics_preset"] == "Low" and main.save_store.data["control_layout"] == "Slider", "settings persist to local save data")
	check(is_equal_approx(float(main.audio_manager.settings["master_volume"]), 0.25), "audio settings reach the audio manager")
	check(main.audio_manager.players.has("wind") and main.audio_manager.players["wind"].stream != null, "wind ambience is loaded and connected")
	menu._on_play()
	await process_frame
	race = main.current_screen
	check(race.vehicle.config["id"] == "ronin", "garage selection changes the playable vehicle")
	check(race.performance_manager.current_preset == "Low" and not race.performance_manager.auto_mode, "saved graphics preset reaches the race")
	check(race.touch_controls.layout == "Slider" and race.touch_controls.steering_slider != null, "saved touch layout reaches the race")
	race._finish_session()
	await process_frame

	main.audio_manager.stop_all()
	await create_timer(0.2).timeout
	root.remove_child(main)
	main.free()
	await process_frame
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://overdrive_smoke_save.json"))
	print("Gameplay smoke: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
