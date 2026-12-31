extends RefCounted

var score: int = 0
var combo: float = 1.0
var drift_time: float = 0.0
var current_drift_time: float = 0.0
var active: bool = false
var _grace: float = 0.0
var _fraction: float = 0.0

static func points_per_second(angle: float, speed: float, multiplier: float) -> float:
	var angle_factor := clampf((angle - 10.0) / 45.0, 0.1, 1.5)
	var speed_factor := clampf(speed / 120.0, 0.2, 1.5)
	return minf(180.0, (35.0 + angle * angle_factor * speed_factor * 12.0) * multiplier)

func update(delta: float, angle: float, speed: float, lateral_speed: float, on_track: bool, spinning: bool) -> Dictionary:
	var events := {"started": false, "ended": false, "points": 0, "combo_lost": false}
	var valid := on_track and not spinning and speed >= 20.0 and angle <= 85.0
	if not valid:
		var had_combo := active or combo > 1.0
		if active:
			_end_drift(events)
		combo = 1.0
		active = false
		_grace = 0.0
		events["combo_lost"] = had_combo
		return events
	var is_drifting := angle >= 12.0 and speed >= 25.0 and absf(lateral_speed) >= 1.2
	if is_drifting:
		_grace = 0.0
		if not active:
			active = true
			current_drift_time = 0.0
			events["started"] = true
		current_drift_time += delta
		drift_time += delta
		combo = minf(5.0, 1.0 + current_drift_time * 0.4)
		_fraction += points_per_second(angle, speed, combo) * delta
		var whole := int(_fraction)
		_fraction -= float(whole)
		score += whole
		events["points"] = whole
	elif active:
		_grace += delta
		if _grace > 0.4:
			_end_drift(events)
			combo = maxf(1.0, combo - 0.5)
	return events

func _end_drift(events: Dictionary) -> void:
	if not active:
		return
	var bonus := int(current_drift_time * 100.0 * combo)
	score += bonus
	events["ended"] = true
	events["points"] = int(events["points"]) + bonus
	active = false
	current_drift_time = 0.0
	_grace = 0.0

func cancel_drift() -> Dictionary:
	var events := {"started": false, "ended": false, "points": 0, "combo_lost": false}
	events["combo_lost"] = active or combo > 1.0
	active = false
	current_drift_time = 0.0
	_grace = 0.0
	combo = 1.0
	return events

func end_session() -> Dictionary:
	var events := {"started": false, "ended": false, "points": 0, "combo_lost": false}
	_end_drift(events)
	return events

func reset() -> void:
	score = 0
	combo = 1.0
	drift_time = 0.0
	current_drift_time = 0.0
	active = false
	_grace = 0.0
	_fraction = 0.0
