extends RefCounted

# Handling values are the actual tuning inputs used by the vehicle controller.
# They are not decorative performance claims.
const VEHICLES = [
	{
		"id": "kitsune",
		"name": "KITSUNE GT",
		"color": Color(1.0, 0.28, 0.12),
		"max_speed": 54.0,
		"acceleration": 17.0,
		"brake": 30.0,
		"grip": 8.0,
		"steering": 1.65,
		"description": "Balanced all-round drift machine"
	},
	{
		"id": "ronin",
		"name": "RONIN V8",
		"color": Color(0.85, 0.08, 0.16),
		"max_speed": 60.0,
		"acceleration": 21.0,
		"brake": 26.0,
		"grip": 6.2,
		"steering": 1.45,
		"description": "High power, loose rear grip"
	},
	{
		"id": "motegi",
		"name": "MOTEGI R",
		"color": Color(0.12, 0.82, 0.95),
		"max_speed": 49.0,
		"acceleration": 15.0,
		"brake": 32.0,
		"grip": 9.5,
		"steering": 1.9,
		"description": "Light, precise and high grip"
	}
]

static func all() -> Array:
	return VEHICLES.duplicate(true)

static func get_vehicle(id: String) -> Dictionary:
	for vehicle in VEHICLES:
		if vehicle["id"] == id:
			return vehicle.duplicate(true)
	return VEHICLES[0].duplicate(true)
