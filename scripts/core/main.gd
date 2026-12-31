extends Node

const MenuScene = preload("res://scenes/menus/main_menu.tscn")
const RaceScene = preload("res://scenes/gameplay/race.tscn")
const SaveStore = preload("res://scripts/save/save_store.gd")
const VehicleCatalog = preload("res://scripts/core/vehicle_catalog.gd")
const InputSetup = preload("res://scripts/core/input_setup.gd")
const AudioManager = preload("res://scripts/audio/audio_manager.gd")

var save_store: RefCounted
var current_screen: Node
var audio_manager
var quitting: bool = false

func _ready() -> void:
	InputSetup.ensure_actions()
	get_tree().quit_on_go_back = false
	if OS.has_feature("android"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE)
	save_store = SaveStore.new()
	save_store.load_data()
	audio_manager = AudioManager.new()
	add_child(audio_manager)
	audio_manager.setup(save_store.data)
	show_menu()

func show_menu(results: Dictionary = {}) -> void:
	_clear_screen()
	var menu := MenuScene.instantiate()
	menu.start_requested.connect(_on_start_requested)
	menu.retry_requested.connect(_start_race)
	menu.menu_requested.connect(_on_menu_requested)
	menu.settings_changed.connect(_on_settings_changed)
	menu.quit_requested.connect(_on_quit_requested)
	menu.audio_manager = audio_manager
	menu.configure(save_store.data, save_store.data.get("selected_vehicle", "kitsune"), save_store.data.get("selected_track", "drift_district"), results)
	add_child(menu)
	current_screen = menu

func _start_race() -> void:
	_clear_screen()
	var race := RaceScene.instantiate()
	race.configure(VehicleCatalog.get_vehicle(save_store.data.get("selected_vehicle", "kitsune")), save_store.data.duplicate(true))
	race.session_finished.connect(_on_session_finished)
	race.retry_requested.connect(_start_race)
	race.menu_requested.connect(_on_menu_requested)
	race.audio_manager = audio_manager
	add_child(race)
	current_screen = race

func _on_start_requested(vehicle_id: String, track_id: String) -> void:
	save_store.data["selected_vehicle"] = vehicle_id
	save_store.data["selected_track"] = track_id
	save_store.save_data()
	_start_race()

func _on_session_finished(results: Dictionary) -> void:
	var score := int(results.get("score", 0))
	if score > int(save_store.data.get("best_score", 0)):
		save_store.data["best_score"] = score
	var lap := int(results.get("laps", 0))
	if lap > int(save_store.data.get("best_lap", 0)):
		save_store.data["best_lap"] = lap
	var drift_time := float(results.get("drift_time", 0.0))
	if drift_time > float(save_store.data.get("best_drift_time", 0.0)):
		save_store.data["best_drift_time"] = drift_time
	results["best_score"] = int(save_store.data["best_score"])
	results["best_lap"] = int(save_store.data["best_lap"])
	save_store.save_data()
	show_menu(results)

func _on_settings_changed(settings: Dictionary) -> void:
	for key in settings.keys():
		save_store.data[key] = settings[key]
	save_store.save_data()
	if audio_manager != null:
		audio_manager.apply_settings(save_store.data)

func _on_menu_requested() -> void:
	show_menu()

func _on_quit_requested() -> void:
	if quitting:
		return
	quitting = true
	if audio_manager != null:
		audio_manager.stop_all()
	# Let the audio mix thread release looping playbacks before shutdown.
	await get_tree().create_timer(0.1).timeout
	get_tree().quit()

func _clear_screen() -> void:
	if audio_manager != null:
		audio_manager.stop_vehicle()
		audio_manager.set_paused(false)
	if current_screen != null and is_instance_valid(current_screen):
		if current_screen.get_parent() == self:
			remove_child(current_screen)
		current_screen.queue_free()
	current_screen = null
	if get_tree() != null:
		get_tree().paused = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and save_store != null:
		save_store.save_data()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and current_screen != null and is_instance_valid(current_screen):
		if current_screen.has_method("handle_back"):
			current_screen.handle_back()
