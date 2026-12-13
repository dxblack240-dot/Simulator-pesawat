class_name AirportData
extends Resource

## Data definisi bandara atau airstrip di dunia terbuka SKYBOUND.

enum AirportClass {
	INTERNATIONAL,
	REGIONAL,
	AIRSTRIP
}

@export var id: String = "cgk_soetta"
@export var display_name: String = "SkyHaven International"
@export var code: String = "SKY"
@export var airport_class: AirportClass = AirportClass.INTERNATIONAL
@export var biome: String = "Coastal City"
@export var world_position: Vector2 = Vector2.ZERO
@export var runway_angle_deg: float = 0.0
@export var runway_length: float = 1300.0
@export var runway_width: float = 140.0
@export var has_hangar: bool = true
@export var has_repair: bool = true
@export var unlocked_by_default: bool = true
@export var unlock_reward: int = 350


func get_class_label() -> String:
	match airport_class:
		AirportClass.INTERNATIONAL:
			return "International Airport"
		AirportClass.REGIONAL:
			return "Regional Airport"
		AirportClass.AIRSTRIP:
			return "Small Airstrip"
	return "Airport"
