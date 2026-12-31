extends Control

const SafeArea = preload("res://scripts/ui/safe_area.gd")

var speed_label: Label
var score_label: Label
var combo_label: Label
var timer_label: Label
var lap_label: Label
var drift_label: Label
var feedback_label: Label
var feedback_time: float = 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	speed_label = _label("0 km/h", 34, Color.WHITE)
	_anchor(speed_label, 1.0, 1.0, 1.0, 1.0, -270, -58, -104, -22, HORIZONTAL_ALIGNMENT_RIGHT)
	score_label = _label("DRIFT 000000", 25, Color(1.0, 0.65, 0.25))
	_anchor(score_label, 0.5, 0.5, 0.0, 0.0, -210, 20, 210, 58, HORIZONTAL_ALIGNMENT_CENTER)
	combo_label = _label("x1.0", 20, Color(0.35, 0.9, 1.0))
	_anchor(combo_label, 0.5, 0.5, 0.0, 0.0, -100, 62, 100, 90, HORIZONTAL_ALIGNMENT_CENTER)
	timer_label = _label("01:30", 25, Color.WHITE)
	_anchor(timer_label, 1.0, 1.0, 0.0, 0.0, -180, 20, -24, 58, HORIZONTAL_ALIGNMENT_RIGHT)
	lap_label = _label("LAP 0", 20, Color(0.8, 0.88, 1.0))
	_anchor(lap_label, 0.0, 0.0, 0.0, 0.0, 24, 20, 220, 52, HORIZONTAL_ALIGNMENT_LEFT)
	drift_label = _label("", 19, Color(0.35, 0.9, 1.0))
	_anchor(drift_label, 0.5, 0.5, 1.0, 1.0, -220, -142, 220, -108, HORIZONTAL_ALIGNMENT_CENTER)
	feedback_label = _label("", 24, Color(1.0, 0.75, 0.3))
	_anchor(feedback_label, 0.5, 0.5, 0.35, 0.35, -300, -30, 300, 20, HORIZONTAL_ALIGNMENT_CENTER)
	SafeArea.apply(self)

func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(label)
	return label

func _anchor(label: Label, left: float, right: float, top: float, bottom: float, offset_left: float, offset_top: float, offset_right: float, offset_bottom: float, alignment: HorizontalAlignment) -> void:
	label.anchor_left = left
	label.anchor_right = right
	label.anchor_top = top
	label.anchor_bottom = bottom
	label.offset_left = offset_left
	label.offset_top = offset_top
	label.offset_right = offset_right
	label.offset_bottom = offset_bottom
	label.horizontal_alignment = alignment

func set_state(speed: float, drift_score: int, multiplier: float, time_left: float, lap: int, angle: float, is_drifting: bool) -> void:
	speed_label.text = "%d km/h" % int(speed)
	score_label.text = "DRIFT %06d" % drift_score
	combo_label.text = "x%.1f" % multiplier
	var seconds := maxi(0, int(ceil(time_left)))
	timer_label.text = "%02d:%02d" % [int(seconds / 60.0), seconds % 60]
	lap_label.text = "LAP %d" % lap
	if is_drifting:
		drift_label.text = "DRIFT  %d°" % int(angle)
		drift_label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.2))
	else:
		drift_label.text = "GRIP"
		drift_label.add_theme_color_override("font_color", Color(0.35, 0.9, 1.0))

func show_feedback(text: String, seconds: float = 1.4) -> void:
	feedback_label.text = text
	feedback_time = seconds

func _process(delta: float) -> void:
	if feedback_time > 0.0:
		feedback_time = maxf(0.0, feedback_time - delta)
		if feedback_time == 0.0:
			feedback_label.text = ""
