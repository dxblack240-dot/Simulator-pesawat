class_name SettingsMenu
extends Control

## Menu Pengaturan Audio, Sensitivitas Sentuh, Target FPS (30/60/90), dan Optimasi Android Low-End.

signal closed()

@onready var master_slider: HSlider = $Panel/VBox/MasterBox/MasterSlider
@onready var music_slider: HSlider = $Panel/VBox/MusicBox/MusicSlider
@onready var sfx_slider: HSlider = $Panel/VBox/SfxBox/SfxSlider
@onready var sens_slider: HSlider = $Panel/VBox/SensBox/SensSlider
@onready var fps_30_btn: Button = $Panel/VBox/FpsBox/Fps30Btn
@onready var fps_60_btn: Button = $Panel/VBox/FpsBox/Fps60Btn
@onready var fps_90_btn: Button = $Panel/VBox/FpsBox/Fps90Btn
@onready var low_end_check: CheckButton = $Panel/VBox/LowEndCheck
@onready var show_fps_check: CheckButton = $Panel/VBox/ShowFpsCheck
@onready var assist_check: CheckButton = $Panel/VBox/AssistCheck
@onready var close_btn: Button = $Panel/VBox/CloseBtn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sync_from_manager()

	master_slider.value_changed.connect(func(v: float) -> void: GameManager.update_setting("master_vol", v))
	music_slider.value_changed.connect(func(v: float) -> void: GameManager.update_setting("music_vol", v))
	sfx_slider.value_changed.connect(func(v: float) -> void: GameManager.update_setting("sfx_vol", v))
	sens_slider.value_changed.connect(func(v: float) -> void: GameManager.update_setting("touch_sensitivity", v))
	fps_30_btn.pressed.connect(func() -> void: _set_target_fps(30))
	fps_60_btn.pressed.connect(func() -> void: _set_target_fps(60))
	fps_90_btn.pressed.connect(func() -> void: _set_target_fps(90))
	low_end_check.toggled.connect(func(t: bool) -> void: GameManager.update_setting("low_end_mode", t))
	show_fps_check.toggled.connect(func(t: bool) -> void: GameManager.update_setting("show_fps", t))
	assist_check.toggled.connect(func(t: bool) -> void: GameManager.update_setting("landing_assist", t))
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		visible = false
		closed.emit()
	)


func open_settings() -> void:
	_sync_from_manager()
	visible = true


func _set_target_fps(fps: int) -> void:
	AudioManager.play_ui_click()
	GameManager.update_setting("target_fps", fps)
	_refresh_fps_buttons(fps)


func _refresh_fps_buttons(fps: int) -> void:
	var active_col := Color(0.35, 0.95, 0.55)
	var normal_col := Color(0.85, 0.88, 0.92)
	fps_30_btn.modulate = active_col if fps == 30 else normal_col
	fps_60_btn.modulate = active_col if fps == 60 else normal_col
	fps_90_btn.modulate = active_col if fps == 90 else normal_col


func _sync_from_manager() -> void:
	var cfg := GameManager.settings
	master_slider.value = float(cfg.get("master_vol", 0.85))
	music_slider.value = float(cfg.get("music_vol", 0.65))
	sfx_slider.value = float(cfg.get("sfx_vol", 0.85))
	sens_slider.value = float(cfg.get("touch_sensitivity", 1.0))
	_refresh_fps_buttons(int(cfg.get("target_fps", 60)))
	low_end_check.button_pressed = bool(cfg.get("low_end_mode", true))
	show_fps_check.button_pressed = bool(cfg.get("show_fps", true))
	assist_check.button_pressed = bool(cfg.get("landing_assist", true))
