extends Node

## Singleton pengelola 12 tipe misi penerbangan SKYBOUND (SAR, VIP Charter, Bush Drop, Wisata Udara, Kargo, Penumpang, dll.).

signal mission_accepted(mission: MissionData)
signal mission_updated(mission: MissionData)
signal mission_completed(mission: MissionData, total_reward: int)
signal mission_failed(mission: MissionData, reason: String)
signal waypoint_cleared(idx: int, total: int)

var active_mission: MissionData = null
var available_missions: Array[MissionData] = []


func _process(delta: float) -> void:
	if active_mission == null or active_mission.completed:
		return
	if GameManager.current_state != GameManager.GameState.FLIGHT:
		return
	if active_mission.time_limit_sec > 0.0:
		active_mission.time_remaining_sec -= delta
		mission_updated.emit(active_mission)
		if active_mission.time_remaining_sec <= 0.0:
			fail_active_mission("Waktu misi habis!")


func generate_missions_for_airport(origin_id: String) -> Array[MissionData]:
	available_missions.clear()
	var airports := GameManager.airport_catalog
	if airports.size() < 2:
		return available_missions

	var origin: AirportData = airports[0]
	for ap in airports:
		if ap.id == origin_id:
			origin = ap
			break

	var others: Array[AirportData] = []
	for ap in airports:
		if ap.id != origin.id:
			others.append(ap)

	others.sort_custom(func(a: AirportData, b: AirportData) -> bool:
		return origin.world_position.distance_to(a.world_position) < origin.world_position.distance_to(b.world_position)
	)

	var rng := RandomNumberGenerator.new()
	rng.randomize()

	var types := [
		MissionData.MissionType.PASSENGER_TRANSPORT,
		MissionData.MissionType.CARGO_DELIVERY,
		MissionData.MissionType.INTERCITY_FLIGHT,
		MissionData.MissionType.LONG_HAUL_FLIGHT,
		MissionData.MissionType.TARGET_AIRPORT_LANDING,
		MissionData.MissionType.REGION_EXPLORATION,
		MissionData.MissionType.TIMED_DELIVERY,
		MissionData.MissionType.SIMPLE_EMERGENCY,
		MissionData.MissionType.VIP_CHARTER,
		MissionData.MissionType.BUSH_SUPPLY_DROP,
		MissionData.MissionType.SEARCH_AND_RESCUE,
		MissionData.MissionType.SCENIC_TOUR
	]

	for i in range(6):
		var m_type: MissionData.MissionType = types[(i * 2 + rng.randi_range(0, 3)) % types.size()]
		var target: AirportData = others[mini(i + 1, others.size() - 1)]
		if m_type == MissionData.MissionType.LONG_HAUL_FLIGHT:
			target = others[others.size() - 1]
		elif m_type == MissionData.MissionType.INTERCITY_FLIGHT or m_type == MissionData.MissionType.SCENIC_TOUR:
			target = others[0]
		elif m_type == MissionData.MissionType.TARGET_AIRPORT_LANDING:
			for ap in others:
				if ap.airport_class == AirportData.AirportClass.AIRSTRIP:
					target = ap
					break

		var dist_km := MathUtils.pixels_to_km(origin.world_position.distance_to(target.world_position))
		var m := MissionData.new()
		m.id = "msn_%d_%d" % [Time.get_ticks_msec(), i]
		m.mission_type = m_type
		m.origin_airport_id = origin.id
		m.target_airport_id = target.id
		m.reward_money = maxi(400, int(round(dist_km * 48.0)))
		m.bonus_money = maxi(120, int(round(m.reward_money * 0.30)))

		match m_type:
			MissionData.MissionType.PASSENGER_TRANSPORT:
				m.title = "Penumpang ke %s" % target.code
				m.description = "Terbangkan penumpang dari %s menuju %s (%.1f km). Bonus untuk pendaratan mulus!" % [origin.display_name, target.display_name, dist_km]
			MissionData.MissionType.CARGO_DELIVERY:
				m.title = "Kargo ke %s" % target.code
				m.description = "Kirim muatan logistik ke %s (%.1f km)." % [target.display_name, dist_km]
				m.reward_money = int(m.reward_money * 1.15)
			MissionData.MissionType.INTERCITY_FLIGHT:
				m.title = "Rute Antarkota %s" % target.code
				m.description = "Penerbangan komuter cepat menuju %s (%.1f km)." % [target.display_name, dist_km]
			MissionData.MissionType.LONG_HAUL_FLIGHT:
				m.title = "Lintas Nusantara %s" % target.code
				m.description = "Penerbangan jarak jauh ke %s (%.1f km). Pantau bahan bakar!" % [target.display_name, dist_km]
				m.reward_money = int(m.reward_money * 1.35)
			MissionData.MissionType.TARGET_AIRPORT_LANDING:
				m.title = "Mendarat di %s" % target.code
				m.description = "Uji ketepatan mendarat di landasan pendek %s (%.1f km)." % [target.display_name, dist_km]
			MissionData.MissionType.REGION_EXPLORATION:
				m.title = "Survei Wilayah %s" % target.code
				var mid := origin.world_position.lerp(target.world_position, 0.5) + Vector2(rng.randf_range(-1600, 1600), rng.randf_range(-1600, 1600))
				m.waypoints = [mid, target.world_position]
				m.description = "Lewati titik survei udara lalu mendarat di %s (%.1f km)." % [target.display_name, dist_km]
				m.reward_money = int(m.reward_money * 1.25)
			MissionData.MissionType.TIMED_DELIVERY:
				m.title = "Ekspres ke %s" % target.code
				m.time_limit_sec = maxf(80.0, dist_km * 4.5 + 35.0)
				m.time_remaining_sec = m.time_limit_sec
				m.description = "Antar paket ekspres ke %s sebelum waktu habis (%ds)!" % [target.display_name, int(m.time_limit_sec)]
				m.reward_money = int(m.reward_money * 1.4)
			MissionData.MissionType.SIMPLE_EMERGENCY:
				m.title = "Darurat Medis %s" % target.code
				m.is_emergency = true
				m.time_limit_sec = maxf(90.0, dist_km * 4.8 + 40.0)
				m.time_remaining_sec = m.time_limit_sec
				m.description = "Kirim suplai medis darurat ke %s (%.1f km)!" % [target.display_name, dist_km]
				m.reward_money = int(m.reward_money * 1.65)
			MissionData.MissionType.VIP_CHARTER:
				m.title = "Charter VIP ke %s" % target.code
				m.description = "Antar tamu VIP dari %s ke %s (%.1f km). Wajib mendarat sangat mulus untuk bonus besar!" % [origin.display_name, target.display_name, dist_km]
				m.reward_money = int(m.reward_money * 1.45)
				m.bonus_money = int(m.reward_money * 0.45)
			MissionData.MissionType.BUSH_SUPPLY_DROP:
				m.title = "Drop Logistik %s" % target.code
				var drop_pt := origin.world_position.lerp(target.world_position, 0.48) + Vector2(rng.randf_range(-1200, 1200), rng.randf_range(-1200, 1200))
				m.waypoints = [drop_pt, target.world_position]
				m.description = "Terbang rendah di atas zona drop pedalaman lalu mendarat di %s (%.1f km)." % [target.display_name, dist_km]
				m.reward_money = int(m.reward_money * 1.5)
			MissionData.MissionType.SEARCH_AND_RESCUE:
				m.title = "Misi SAR %s" % target.code
				m.is_emergency = true
				var sar_pt := origin.world_position.lerp(target.world_position, 0.55) + Vector2(rng.randf_range(-1800, 1800), rng.randf_range(-1800, 1800))
				m.waypoints = [sar_pt, target.world_position]
				m.time_limit_sec = maxf(105.0, dist_km * 5.2 + 45.0)
				m.time_remaining_sec = m.time_limit_sec
				m.description = "Temukan suar darurat SAR di perairan/hutan, lalu evakuasi ke %s (%ds)!" % [target.display_name, int(m.time_limit_sec)]
				m.reward_money = int(m.reward_money * 1.75)
			MissionData.MissionType.SCENIC_TOUR:
				m.title = "Wisata Udara %s" % target.code
				var s1 := origin.world_position.lerp(target.world_position, 0.35) + Vector2(rng.randf_range(-900, 900), rng.randf_range(-900, 900))
				var s2 := origin.world_position.lerp(target.world_position, 0.70) + Vector2(rng.randf_range(-900, 900), rng.randf_range(-900, 900))
				m.waypoints = [s1, s2, target.world_position]
				m.description = "Ajak wisatawan melewati 2 titik panorama indah sebelum mendarat di %s." % target.display_name
				m.reward_money = int(m.reward_money * 1.35)

		available_missions.append(m)

	return available_missions


func accept_mission(mission: MissionData) -> void:
	active_mission = mission
	active_mission.current_waypoint_idx = 0
	active_mission.completed = false
	if active_mission.time_limit_sec > 0.0:
		active_mission.time_remaining_sec = active_mission.time_limit_sec
	GameManager.gps_target_airport_id = mission.target_airport_id
	mission_accepted.emit(active_mission)


func update_exploration_progress(plane_pos: Vector2) -> void:
	if active_mission == null or active_mission.waypoints.is_empty():
		return
	if active_mission.current_waypoint_idx >= active_mission.waypoints.size():
		return
	var wp := active_mission.waypoints[active_mission.current_waypoint_idx]
	if plane_pos.distance_to(wp) <= 580.0:
		active_mission.current_waypoint_idx += 1
		AudioManager.play_ui_click()
		waypoint_cleared.emit(active_mission.current_waypoint_idx, active_mission.waypoints.size())
		mission_updated.emit(active_mission)


func on_aircraft_landed(airport_id: String, smooth_landing: bool) -> void:
	if active_mission == null or active_mission.completed:
		return
	if airport_id == active_mission.target_airport_id:
		complete_active_mission(smooth_landing)


func complete_active_mission(smooth_landing: bool = false) -> void:
	if active_mission == null or active_mission.completed:
		return
	active_mission.completed = true
	var total_reward := active_mission.reward_money
	if smooth_landing:
		total_reward += active_mission.bonus_money
	GameManager.add_money(total_reward)
	GameManager.stats["missions_completed"] = int(GameManager.stats.get("missions_completed", 0)) + 1
	GameManager.stats_changed.emit()
	GameManager.save_game()
	AudioManager.play_mission_complete()
	var finished := active_mission
	active_mission = null
	mission_completed.emit(finished, total_reward)


func fail_active_mission(reason: String) -> void:
	if active_mission == null:
		return
	var failed := active_mission
	active_mission = null
	AudioManager.play_warning()
	mission_failed.emit(failed, reason)
