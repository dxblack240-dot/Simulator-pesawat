class_name HangarMenu
extends Control

## Hangar & Armada: 10 pesawat terbuka semua, ko-pilot hewan unik, upgrade, dan kustomisasi warna, teks, serta grafiti.

signal closed()

const PRIMARY_PALETTE := [
	{"name": "Putih", "hex": "#f5f7fa"},
	{"name": "Merah", "hex": "#dc3545"},
	{"name": "Biru", "hex": "#2563eb"},
	{"name": "Kuning", "hex": "#f59e0b"},
	{"name": "Hijau", "hex": "#16a34a"},
	{"name": "Hitam", "hex": "#1e293b"}
]

const ACCENT_PALETTE := [
	{"name": "Biru", "hex": "#2b7de9"},
	{"name": "Merah", "hex": "#ef4444"},
	{"name": "Emas", "hex": "#eab308"},
	{"name": "Hijau", "hex": "#22c55e"},
	{"name": "Oranye", "hex": "#f97316"},
	{"name": "Ungu", "hex": "#a855f7"}
]

const GRAFFITI_STYLES := ["None", "Flames", "Lightning", "Racing Stripes", "Garuda Wings", "Starburst"]
const COPILOT_SPECIES := ["Garuda", "Komodo", "Otan", "Rusa"]
const COPILOT_DESCS := {
	"Garuda": "Elang Jawa — Navigator tajam di segala cuaca",
	"Komodo": "Naga Komodo — Spesialis misi kargo & medan ekstrem",
	"Otan": "Orangutan Kalimantan — Ahli rute hutan lebat & SAR",
	"Rusa": "Rusa Timor — Pemandu pendaratan mulus Nusantara"
}

var _viewing_id: String = "cessna_c12"
var _draft_primary: String = "#f5f7fa"
var _draft_accent: String = "#2b7de9"
var _draft_graffiti_idx: int = 0

@onready var money_label: Label = $Panel/VBox/Header/MoneyLabel
@onready var close_btn: Button = $Panel/VBox/Header/CloseBtn
@onready var list_box: VBoxContainer = $Panel/VBox/Body/AircraftList/Scroll/VBox
@onready var preview_tex: TextureRect = $Panel/VBox/Body/DetailScroll/DetailPanel/TopInfo/PreviewTex
@onready var name_label: Label = $Panel/VBox/Body/DetailScroll/DetailPanel/TopInfo/NameVBox/NameLabel
@onready var desc_label: Label = $Panel/VBox/Body/DetailScroll/DetailPanel/TopInfo/NameVBox/DescLabel
@onready var stats_label: Label = $Panel/VBox/Body/DetailScroll/DetailPanel/StatsLabel
@onready var action_btn: Button = $Panel/VBox/Body/DetailScroll/DetailPanel/ActionBtn

@onready var copilot_tex: TextureRect = $Panel/VBox/Body/DetailScroll/DetailPanel/CopilotRow/CopilotTex
@onready var copilot_btn: Button = $Panel/VBox/Body/DetailScroll/DetailPanel/CopilotRow/CopilotBtn
@onready var copilot_desc: Label = $Panel/VBox/Body/DetailScroll/DetailPanel/CopilotRow/CopilotDesc

@onready var primary_colors_box: HBoxContainer = $Panel/VBox/Body/DetailScroll/DetailPanel/PrimaryRow/Colors
@onready var accent_colors_box: HBoxContainer = $Panel/VBox/Body/DetailScroll/DetailPanel/AccentRow/Colors
@onready var livery_text_input: LineEdit = $Panel/VBox/Body/DetailScroll/DetailPanel/DecalRow/LiveryTextInput
@onready var graffiti_btn: Button = $Panel/VBox/Body/DetailScroll/DetailPanel/DecalRow/GraffitiBtn
@onready var apply_livery_btn: Button = $Panel/VBox/Body/DetailScroll/DetailPanel/DecalRow/ApplyLiveryBtn

@onready var upg_engine_btn: Button = $Panel/VBox/Body/DetailScroll/DetailPanel/UpgradesGrid/EngineBtn
@onready var upg_fuel_btn: Button = $Panel/VBox/Body/DetailScroll/DetailPanel/UpgradesGrid/FuelBtn
@onready var upg_handling_btn: Button = $Panel/VBox/Body/DetailScroll/DetailPanel/UpgradesGrid/HandlingBtn
@onready var upg_armor_btn: Button = $Panel/VBox/Body/DetailScroll/DetailPanel/UpgradesGrid/ArmorBtn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		visible = false
		closed.emit()
	)
	action_btn.pressed.connect(_on_action_pressed)
	copilot_btn.pressed.connect(_on_cycle_copilot)
	graffiti_btn.pressed.connect(_on_cycle_graffiti)
	apply_livery_btn.pressed.connect(_on_apply_livery)
	upg_engine_btn.pressed.connect(func() -> void: _on_upgrade("engine"))
	upg_fuel_btn.pressed.connect(func() -> void: _on_upgrade("fuel"))
	upg_handling_btn.pressed.connect(func() -> void: _on_upgrade("handling"))
	upg_armor_btn.pressed.connect(func() -> void: _on_upgrade("armor"))
	GameManager.money_changed.connect(func(_m: int) -> void: _refresh_view())
	_build_color_swatches()


func _build_color_swatches() -> void:
	for p_item: Dictionary in PRIMARY_PALETTE:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(48, 34)
		btn.text = p_item["name"]
		btn.modulate = Color.from_string(str(p_item["hex"]), Color.WHITE)
		var hex_val: String = str(p_item["hex"])
		btn.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_draft_primary = hex_val
			_on_apply_livery()
		)
		primary_colors_box.add_child(btn)

	for a_item: Dictionary in ACCENT_PALETTE:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(48, 34)
		btn.text = a_item["name"]
		btn.modulate = Color.from_string(str(a_item["hex"]), Color.WHITE)
		var hex_val: String = str(a_item["hex"])
		btn.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_draft_accent = hex_val
			_on_apply_livery()
		)
		accent_colors_box.add_child(btn)


func open_hangar() -> void:
	_viewing_id = GameManager.selected_aircraft_id
	_draft_primary = str(GameManager.livery.get("primary", "#f5f7fa"))
	_draft_accent = str(GameManager.livery.get("accent", "#2b7de9"))
	livery_text_input.text = str(GameManager.livery.get("text", ""))
	var cur_graf := str(GameManager.livery.get("graffiti", "None"))
	_draft_graffiti_idx = maxi(0, GRAFFITI_STYLES.find(cur_graf))
	visible = true
	_rebuild_list()
	_refresh_view()


func _rebuild_list() -> void:
	for c in list_box.get_children():
		c.queue_free()
	for ac in GameManager.aircraft_catalog:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 42)
		var tag := "✓ " if ac.id == GameManager.selected_aircraft_id else ""
		btn.text = "%s%s" % [tag, ac.display_name]
		btn.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_viewing_id = ac.id
			_refresh_view()
		)
		list_box.add_child(btn)


func _refresh_view() -> void:
	money_label.text = "Saldo: %s" % MathUtils.format_money(GameManager.money)
	var ac := GameManager.get_aircraft_data(_viewing_id)
	var unlocked := GameManager.is_aircraft_unlocked(ac.id)
	var is_selected := (ac.id == GameManager.selected_aircraft_id)
	var lvls := GameManager.get_upgrade_levels(ac.id)

	var p_col := Color.from_string(_draft_primary, ac.primary_color)
	var a_col := Color.from_string(_draft_accent, ac.accent_color)
	preview_tex.texture = ProceduralTextures.get_aircraft_texture(ac.category, p_col, a_col)
	name_label.text = "%s (%s)" % [ac.display_name, ac.category]
	desc_label.text = ac.description

	var eff_spd := ac.get_effective_max_speed(int(lvls.get("engine", 0)))
	var eff_fuel := ac.get_effective_fuel_capacity(int(lvls.get("fuel", 0)))
	var eff_turn := ac.get_effective_turn_rate(int(lvls.get("handling", 0)))
	var eff_hull := ac.get_effective_max_hull(int(lvls.get("armor", 0)))

	stats_label.text = "Max Speed: %d kt  |  Takeoff/Stall: %d/%d kt\nTurn Rate: %d°/s  |  Fuel: %d L  |  Hull: %d\nKapasitas: %d Penumpang / %d kg Kargo" % [
		int(eff_spd), int(ac.takeoff_speed), int(ac.stall_speed),
		int(eff_turn), int(eff_fuel), int(eff_hull),
		ac.passenger_capacity, ac.cargo_capacity
	]

	var cp := GameManager.copilot_animal
	copilot_tex.texture = ProceduralTextures.get_animal_mascot_texture(cp)
	copilot_btn.text = "Ko-Pilot: %s" % cp
	copilot_desc.text = str(COPILOT_DESCS.get(cp, "Ko-Pilot Hewan Nusantara"))

	graffiti_btn.text = "Grafiti: %s" % GRAFFITI_STYLES[_draft_graffiti_idx]

	if is_selected:
		action_btn.text = "SEDANG DIPAKAI"
		action_btn.disabled = true
	else:
		action_btn.text = "PILIH PESAWAT INI"
		action_btn.disabled = false

	_update_upgrade_btn(upg_engine_btn, "Engine", ac.id, "engine", unlocked)
	_update_upgrade_btn(upg_fuel_btn, "Fuel", ac.id, "fuel", unlocked)
	_update_upgrade_btn(upg_handling_btn, "Handling", ac.id, "handling", unlocked)
	_update_upgrade_btn(upg_armor_btn, "Armor", ac.id, "armor", unlocked)


func _update_upgrade_btn(btn: Button, label: String, ac_id: String, key: String, unlocked: bool) -> void:
	var lvls := GameManager.get_upgrade_levels(ac_id)
	var lvl := int(lvls.get(key, 0))
	var cost := GameManager.get_upgrade_cost(ac_id, key)
	if not unlocked:
		btn.text = "%s (Terkunci)" % label
		btn.disabled = true
	elif cost < 0:
		btn.text = "%s Lv.%d (MAX)" % [label, lvl]
		btn.disabled = true
	else:
		btn.text = "%s Lv.%d -> %s" % [label, lvl, MathUtils.format_money(cost)]
		btn.disabled = GameManager.money < cost


func _on_cycle_copilot() -> void:
	AudioManager.play_ui_click()
	var idx := COPILOT_SPECIES.find(GameManager.copilot_animal)
	var next_idx := (idx + 1) % COPILOT_SPECIES.size()
	GameManager.set_copilot_animal(COPILOT_SPECIES[next_idx])
	_refresh_view()


func _on_cycle_graffiti() -> void:
	AudioManager.play_ui_click()
	_draft_graffiti_idx = (_draft_graffiti_idx + 1) % GRAFFITI_STYLES.size()
	_on_apply_livery()


func _on_apply_livery() -> void:
	AudioManager.play_ui_click()
	var graf: String = GRAFFITI_STYLES[_draft_graffiti_idx]
	GameManager.update_livery(_draft_primary, _draft_accent, livery_text_input.text.strip_edges(), graf)
	_refresh_view()


func _on_action_pressed() -> void:
	AudioManager.play_ui_click()
	GameManager.select_aircraft(_viewing_id)
	_rebuild_list()
	_refresh_view()


func _on_upgrade(key: String) -> void:
	if GameManager.upgrade_aircraft(_viewing_id, key):
		AudioManager.play_mission_complete()
	else:
		AudioManager.play_warning()
	_refresh_view()
