class_name MissionBoard
extends Control

## Papan misi bandara menampilkan kontrak penerbangan untuk bandara asal saat ini.

signal closed()
signal mission_selected(mission: MissionData)

@onready var title_label: Label = $Panel/VBox/Header/TitleLabel
@onready var close_btn: Button = $Panel/VBox/Header/CloseBtn
@onready var list_vbox: VBoxContainer = $Panel/VBox/Scroll/ListVBox


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		visible = false
		closed.emit()
	)


func open_board(origin_airport: AirportData) -> void:
	title_label.text = "PAPAN MISI — %s" % origin_airport.display_name
	var missions := MissionManager.generate_missions_for_airport(origin_airport.id)
	for c in list_vbox.get_children():
		c.queue_free()

	for m in missions:
		var card := PanelContainer.new()
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 12)
		card.add_child(hbox)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var t := Label.new()
		t.text = "[%s] %s" % [m.get_type_label(), m.title]
		t.add_theme_font_size_override("font_size", 18)
		var d := Label.new()
		d.text = "%s\nReward: %s (+Bonus %s)" % [m.description, MathUtils.format_money(m.reward_money), MathUtils.format_money(m.bonus_money)]
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(t)
		info.add_child(d)

		var accept_btn := Button.new()
		accept_btn.custom_minimum_size = Vector2(130, 48)
		accept_btn.text = "AMBIL MISI"
		accept_btn.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			MissionManager.accept_mission(m)
			mission_selected.emit(m)
			visible = false
			closed.emit()
		)

		hbox.add_child(info)
		hbox.add_child(accept_btn)
		list_vbox.add_child(card)

	visible = true
