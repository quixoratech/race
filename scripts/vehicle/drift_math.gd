extends RefCounted

# Pure functions keep drift behavior testable without a rendering device.
static func slip_angle(forward: Vector3, right: Vector3, horizontal_velocity: Vector3) -> float:
	var longitudinal := horizontal_velocity.dot(forward)
	var lateral := horizontal_velocity.dot(right)
	if absf(longitudinal) < 0.001 and absf(lateral) < 0.001:
		return 0.0
	return rad_to_deg(atan2(absf(lateral), absf(longitudinal)))

static func drift_grip(base_grip: float, steering: float, throttle: float, handbrake: float, speed_ratio: float, counter_steering: bool) -> float:
	var speed_factor := clampf(speed_ratio * 1.5, 0.0, 1.0)
	var request := clampf((absf(steering) * 0.65 + throttle * 0.25 + handbrake * 0.9) * speed_factor, 0.0, 1.0)
	var grip := base_grip * (1.0 - 0.72 * request)
	if handbrake > 0.1:
		grip *= 0.25
	if counter_steering:
		grip *= 1.25
	return maxf(0.55, grip)

static func is_drifting(angle: float, speed: float, lateral_speed: float, threshold: float = 12.0, minimum_speed: float = 7.0) -> bool:
	return speed >= minimum_speed and angle >= threshold and absf(lateral_speed) >= 1.5
