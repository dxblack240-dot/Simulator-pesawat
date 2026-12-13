extends Node

## Pengelola bus audio, musik menu, suara mesin adaptif, angin, dan efek suara UI/penerbangan.

var _music_player: AudioStreamPlayer
var _engine_player: AudioStreamPlayer
var _wind_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer
var _ui_player: AudioStreamPlayer

var _stream_prop: AudioStreamWAV
var _stream_jet: AudioStreamWAV
var _stream_wind: AudioStreamWAV
var _stream_click: AudioStreamWAV
var _stream_warning: AudioStreamWAV
var _stream_touchdown: AudioStreamWAV
var _stream_crash: AudioStreamWAV
var _stream_mission_ok: AudioStreamWAV
var _stream_menu_music: AudioStreamWAV

var _warning_cooldown: float = 0.0
var _is_jet_active: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_streams()
	_build_players()


func _process(delta: float) -> void:
	if _warning_cooldown > 0.0:
		_warning_cooldown = maxf(0.0, _warning_cooldown - delta)


func _build_streams() -> void:
	_stream_prop = ProceduralAudio.create_propeller_loop()
	_stream_jet = ProceduralAudio.create_jet_loop()
	_stream_wind = ProceduralAudio.create_wind_loop()
	_stream_click = ProceduralAudio.create_ui_click()
	_stream_warning = ProceduralAudio.create_warning_beep()
	_stream_touchdown = ProceduralAudio.create_touchdown_sfx()
	_stream_crash = ProceduralAudio.create_crash_sfx()
	_stream_mission_ok = ProceduralAudio.create_mission_complete_sfx()
	_stream_menu_music = ProceduralAudio.create_menu_music_loop()


func _build_players() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = &"Music"
	_music_player.stream = _stream_menu_music
	add_child(_music_player)

	_engine_player = AudioStreamPlayer.new()
	_engine_player.bus = &"Engine"
	_engine_player.stream = _stream_prop
	add_child(_engine_player)

	_wind_player = AudioStreamPlayer.new()
	_wind_player.bus = &"SFX"
	_wind_player.stream = _stream_wind
	_wind_player.volume_db = -80.0
	add_child(_wind_player)

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.bus = &"SFX"
	_sfx_player.max_polyphony = 6
	add_child(_sfx_player)

	_ui_player = AudioStreamPlayer.new()
	_ui_player.bus = &"UI"
	_ui_player.max_polyphony = 4
	add_child(_ui_player)


func set_bus_volume(bus_name: StringName, slider01: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var gain := clampf(slider01, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, gain <= 0.001)
	if gain > 0.001:
		AudioServer.set_bus_volume_db(idx, linear_to_db(gain * gain))


func apply_settings(settings: Dictionary) -> void:
	set_bus_volume(&"Master", float(settings.get("master_vol", 0.85)))
	set_bus_volume(&"Music", float(settings.get("music_vol", 0.65)))
	set_bus_volume(&"SFX", float(settings.get("sfx_vol", 0.85)))
	set_bus_volume(&"Engine", float(settings.get("sfx_vol", 0.85)))
	set_bus_volume(&"UI", float(settings.get("sfx_vol", 0.85)))


func play_menu_music(active: bool) -> void:
	if active:
		if not _music_player.playing:
			_music_player.play()
	else:
		if _music_player.playing:
			_music_player.stop()


func set_engine_type(is_jet: bool) -> void:
	_is_jet_active = is_jet
	var target := _stream_jet if is_jet else _stream_prop
	if _engine_player.stream != target:
		var was_playing := _engine_player.playing
		_engine_player.stream = target
		if was_playing:
			_engine_player.play()


func update_flight_audio(engine_on: bool, throttle: float, speed_ratio: float, altitude: float) -> void:
	if engine_on:
		if not _engine_player.playing:
			_engine_player.play()
		var base_pitch := 0.85 if _is_jet_active else 0.72
		var max_pitch := 1.55 if _is_jet_active else 1.48
		_engine_player.pitch_scale = lerpf(base_pitch, max_pitch, clampf(throttle * 0.75 + speed_ratio * 0.25, 0.0, 1.0))
		_engine_player.volume_db = lerpf(-16.0, -3.0, clampf(throttle, 0.0, 1.0))
	else:
		if _engine_player.playing:
			_engine_player.stop()

	var air_factor := clampf(speed_ratio * (0.3 + 0.7 * clampf(altitude / 2000.0, 0.0, 1.0)), 0.0, 1.0)
	if air_factor > 0.05:
		if not _wind_player.playing:
			_wind_player.play()
		_wind_player.volume_db = lerpf(-34.0, -10.0, air_factor)
		_wind_player.pitch_scale = lerpf(0.85, 1.30, air_factor)
	else:
		if _wind_player.playing:
			_wind_player.stop()


func stop_flight_audio() -> void:
	if _engine_player.playing:
		_engine_player.stop()
	if _wind_player.playing:
		_wind_player.stop()


func play_ui_click() -> void:
	_ui_player.stream = _stream_click
	_ui_player.play()


func play_touchdown() -> void:
	_sfx_player.stream = _stream_touchdown
	_sfx_player.play()


func play_crash() -> void:
	_sfx_player.stream = _stream_crash
	_sfx_player.play()


func play_mission_complete() -> void:
	_sfx_player.stream = _stream_mission_ok
	_sfx_player.play()


func play_warning() -> void:
	if _warning_cooldown > 0.0:
		return
	_warning_cooldown = 1.15
	_sfx_player.stream = _stream_warning
	_sfx_player.play()
