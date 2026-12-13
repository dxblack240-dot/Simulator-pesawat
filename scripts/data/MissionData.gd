class_name MissionData
extends Resource

## Data misi penerbangan (12 tipe misi SKYBOUND termasuk SAR, VIP Charter, Bush Drop, dan Wisata Udara).

enum MissionType {
	PASSENGER_TRANSPORT,
	CARGO_DELIVERY,
	INTERCITY_FLIGHT,
	LONG_HAUL_FLIGHT,
	TARGET_AIRPORT_LANDING,
	REGION_EXPLORATION,
	TIMED_DELIVERY,
	SIMPLE_EMERGENCY,
	VIP_CHARTER,
	BUSH_SUPPLY_DROP,
	SEARCH_AND_RESCUE,
	SCENIC_TOUR
}

@export var id: String = ""
@export var title: String = ""
@export var description: String = ""
@export var mission_type: MissionType = MissionType.PASSENGER_TRANSPORT
@export var origin_airport_id: String = ""
@export var target_airport_id: String = ""
@export var waypoints: Array[Vector2] = []
@export var current_waypoint_idx: int = 0
@export var reward_money: int = 500
@export var bonus_money: int = 150
@export var time_limit_sec: float = 0.0
@export var time_remaining_sec: float = 0.0
@export var min_passengers: int = 0
@export var min_cargo: int = 0
@export var is_emergency: bool = false
@export var completed: bool = false


func get_type_label() -> String:
	match mission_type:
		MissionType.PASSENGER_TRANSPORT:
			return "Passenger Transport"
		MissionType.CARGO_DELIVERY:
			return "Cargo Delivery"
		MissionType.INTERCITY_FLIGHT:
			return "Intercity Flight"
		MissionType.LONG_HAUL_FLIGHT:
			return "Long-Haul Flight"
		MissionType.TARGET_AIRPORT_LANDING:
			return "Target Landing"
		MissionType.REGION_EXPLORATION:
			return "Region Exploration"
		MissionType.TIMED_DELIVERY:
			return "Timed Delivery"
		MissionType.SIMPLE_EMERGENCY:
			return "Emergency Supply"
		MissionType.VIP_CHARTER:
			return "VIP Charter"
		MissionType.BUSH_SUPPLY_DROP:
			return "Bush Supply Drop"
		MissionType.SEARCH_AND_RESCUE:
			return "Search & Rescue (SAR)"
		MissionType.SCENIC_TOUR:
			return "Wisata Udara"
	return "Mission"
