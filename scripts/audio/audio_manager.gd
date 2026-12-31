extends Node

var players: Dictionary = {}
var settings: Dictionary = {}
var built: bool = false
var wind_intensity: float = 0.35

func _ready() -> void:
	if built:
		for key in ["ambient", "wind"]:
			var ambient_player: AudioStreamPlayer = players.get(key)
			if ambient_player != null and ambient_player.stream != null and not ambient_player.playing:
				ambient_player.play()

func _exit_tree() -> void:
	stop_all()

func setup(app_settings: Dictionary) -> void:
	settings = app_settings.duplicate(true)
	_ensure_buses()
	if built:
		apply_settings(settings)
		return
	built = true
	_make_player("engine", "res://assets/audio/engine.wav", "Engine", true)
	_make_player("tire", "res://assets/audio/tire.wav", "Effects", true)
	_make_player("ambient", "res://assets/audio/ambient.wav", "Effects", true)
	_make_player("wind", "res://assets/audio/wind.wav", "Effects", true)
	_make_player("collision", "res://assets/audio/collision.wav", "Effects", false)
	_make_player("ui", "res://assets/audio/ui.wav", "UI", false)
	apply_settings(settings)

func _ensure_buses() -> void:
	for bus_name in ["Engine", "Effects", "UI"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			var index := AudioServer.bus_count
			AudioServer.add_bus(index)
			AudioServer.set_bus_name(index, bus_name)
			AudioServer.set_bus_send(index, "Master")

func _make_player(key: String, path: String, bus: String, looping: bool) -> void:
	var player := AudioStreamPlayer.new()
	player.name = key.capitalize()
	player.bus = bus
	var stream: AudioStream = null
	if path.ends_with(".wav") and FileAccess.file_exists(path):
		# Direct loading also works from a clean source checkout before the
		# editor has generated its import cache.
		stream = AudioStreamWAV.load_from_file(path)
	if stream == null:
		stream = load(path)
	if looping and stream is AudioStreamWAV:
		var wav := (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream = wav
	player.stream = stream
	add_child(player)
	players[key] = player
	# Only the ambient bed starts in the menu. Engine and tire loops are
	# started by gameplay when their actual load/slip requires them.
	if looping and stream != null and key in ["ambient", "wind"] and is_inside_tree():
		player.play()

func apply_settings(app_settings: Dictionary) -> void:
	_ensure_buses()
	settings = app_settings.duplicate(true)
	_set_bus_volume("Master", float(settings.get("master_volume", 0.8)))
	_set_bus_volume("Engine", float(settings.get("engine_volume", 0.75)))
	_set_bus_volume("Effects", float(settings.get("effects_volume", 0.8)))
	_set_bus_volume("UI", float(settings.get("effects_volume", 0.8)))

func _set_bus_volume(bus_name: String, value: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	var volume := clampf(value, 0.0, 1.0)
	AudioServer.set_bus_mute(index, volume <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.001)))

func update_vehicle(speed: float, throttle: float, drifting: bool, slip: float) -> void:
	if not built or not is_inside_tree():
		return
	var engine_player: AudioStreamPlayer = players.get("engine")
	if engine_player != null and engine_player.stream != null:
		if not engine_player.playing:
			engine_player.play()
		engine_player.pitch_scale = 0.72 + clampf(speed / 180.0, 0.0, 1.0) * 1.65 + throttle * 0.12
		engine_player.volume_db = linear_to_db(clampf(0.12 + throttle * 0.88, 0.01, 1.0))
	var tire_player: AudioStreamPlayer = players.get("tire")
	if tire_player != null and tire_player.stream != null:
		var tire_amount := clampf(slip / 10.0, 0.0, 1.0) if drifting else 0.0
		if tire_amount > 0.02:
			if not tire_player.playing:
				tire_player.play()
			tire_player.volume_db = linear_to_db(maxf(tire_amount, 0.01))
			tire_player.pitch_scale = 0.85 + clampf(speed / 180.0, 0.0, 1.0) * 0.5
		else:
			tire_player.stop()
	var wind_player: AudioStreamPlayer = players.get("wind")
	if wind_player != null and wind_player.stream != null:
		if not wind_player.playing:
			wind_player.play()
		var wind_amount := clampf(0.025 + speed / 180.0 * 0.10 + wind_intensity * 0.07, 0.01, 0.28)
		wind_player.volume_db = linear_to_db(wind_amount)
		wind_player.pitch_scale = 0.78 + clampf(speed / 180.0, 0.0, 1.0) * 0.35 + wind_intensity * 0.12

func set_wind_intensity(value: float) -> void:
	wind_intensity = clampf(value, 0.0, 1.5)

func play_collision(strength: float) -> void:
	if not is_inside_tree():
		return
	var player: AudioStreamPlayer = players.get("collision")
	if player == null or player.stream == null:
		return
	player.pitch_scale = clampf(1.25 - strength / 150.0, 0.55, 1.25)
	player.volume_db = linear_to_db(clampf(strength / 70.0, 0.08, 1.0))
	player.play()

func play_ui() -> void:
	if not is_inside_tree():
		return
	var player: AudioStreamPlayer = players.get("ui")
	if player != null and player.stream != null:
		player.play()

func set_paused(value: bool) -> void:
	for key in ["engine", "tire", "ambient"]:
		var player: AudioStreamPlayer = players.get(key)
		if player != null:
			player.stream_paused = value

func stop_vehicle() -> void:
	for key in ["engine", "tire"]:
		var player: AudioStreamPlayer = players.get(key)
		if player != null:
			player.stop()

func stop_all() -> void:
	for key in players.keys():
		var player: AudioStreamPlayer = players.get(key)
		if player != null and is_instance_valid(player):
			player.stream_paused = false
			player.stop()
