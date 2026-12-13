class_name PauseMenu
extends Control

## Menu Jeda saat penerbangan.

signal resume_pressed()
signal restart_pressed()
signal settings_pressed()
signal main_menu_pressed()

@onready var resume_btn: Button = $Panel/VBox/ResumeBtn
@onready var restart_btn: Button = $Panel/VBox/RestartBtn
@onready var settings_btn: Button = $Panel/VBox/SettingsBtn
@onready var menu_btn: Button = $Panel/VBox/MenuBtn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	resume_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		visible = false
		resume_pressed.emit()
	)
	restart_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		visible = false
		restart_pressed.emit()
	)
	settings_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		settings_pressed.emit()
	)
	menu_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		visible = false
		main_menu_pressed.emit()
	)
