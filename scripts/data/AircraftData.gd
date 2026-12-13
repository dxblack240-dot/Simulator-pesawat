class_name AircraftData
extends Resource

## Data spesifikasi untuk satu tipe pesawat di SKYBOUND.

@export var id: String = "cessna_c12"
@export var display_name: String = "SkyHopper C-12"
@export var category: String = "Small Cessna"
@export_multiline var description: String = "Pesawat latih ringan yang lincah dan hemat bahan bakar."
@export var price: int = 0

@export_group("Flight Performance")
@export var max_speed: float = 320.0
@export var min_cruise_speed: float = 130.0
@export var takeoff_speed: float = 95.0
@export var stall_speed: float = 70.0
@export var acceleration: float = 85.0
@export var deceleration: float = 42.0
@export var brake_power: float = 140.0
@export var turn_rate_deg: float = 82.0
@export var rudder_ground_turn_deg: float = 95.0
@export var climb_rate: float = 420.0
@export var max_altitude: float = 14000.0
@export var min_runway_length: float = 550.0

@export_group("Fuel & Efficiency")
@export var fuel_capacity: float = 100.0
@export var fuel_consumption_per_sec: float = 0.65
@export var engine_efficiency: float = 1.15
@export var is_jet: bool = false

@export_group("Capacity & Hull")
@export var passenger_capacity: int = 2
@export var cargo_capacity: int = 150
@export var max_hull: float = 100.0

@export_group("Visuals")
@export var primary_color: Color = Color(0.95, 0.96, 0.98, 1.0)
@export var accent_color: Color = Color(0.14, 0.45, 0.85, 1.0)
@export var sprite_scale: float = 1.0


func get_effective_max_speed(engine_lvl: int) -> float:
	return max_speed * (1.0 + 0.08 * float(clampi(engine_lvl, 0, 3)))


func get_effective_acceleration(engine_lvl: int) -> float:
	return acceleration * (1.0 + 0.10 * float(clampi(engine_lvl, 0, 3)))


func get_effective_fuel_capacity(fuel_lvl: int) -> float:
	return fuel_capacity * (1.0 + 0.15 * float(clampi(fuel_lvl, 0, 3)))


func get_effective_efficiency(fuel_lvl: int) -> float:
	return engine_efficiency * (1.0 + 0.08 * float(clampi(fuel_lvl, 0, 3)))


func get_effective_turn_rate(handling_lvl: int) -> float:
	return turn_rate_deg * (1.0 + 0.08 * float(clampi(handling_lvl, 0, 3)))


func get_effective_max_hull(armor_lvl: int) -> float:
	return max_hull * (1.0 + 0.20 * float(clampi(armor_lvl, 0, 3)))
