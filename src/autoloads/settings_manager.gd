## Ajustes persistentes (audio, pantalla) — user://settings.cfg
extends Node

const PATH := "user://settings.cfg"

var music_volume: float = 0.7  # 0–1
var sfx_volume: float = 0.85
var fullscreen: bool = false

const BUS_MASTER := "Master"
const BUS_MUSIC := "Music"
const BUS_SFX := "SFX"


func _ready() -> void:
	_ensure_buses()
	load_settings()
	apply_all()


func _ensure_buses() -> void:
	## Crea buses Music/SFX si no existen (GL / export friendly).
	if AudioServer.get_bus_index(BUS_MUSIC) < 0:
		var idx: int = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, BUS_MUSIC)
		AudioServer.set_bus_send(idx, BUS_MASTER)
	if AudioServer.get_bus_index(BUS_SFX) < 0:
		var idx2: int = AudioServer.bus_count
		AudioServer.add_bus(idx2)
		AudioServer.set_bus_name(idx2, BUS_SFX)
		AudioServer.set_bus_send(idx2, BUS_MASTER)


func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	music_volume = float(cf.get_value("audio", "music", 0.7))
	sfx_volume = float(cf.get_value("audio", "sfx", 0.85))
	fullscreen = bool(cf.get_value("video", "fullscreen", false))


func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("audio", "music", music_volume)
	cf.set_value("audio", "sfx", sfx_volume)
	cf.set_value("video", "fullscreen", fullscreen)
	cf.save(PATH)


func apply_all() -> void:
	set_music_volume(music_volume, false)
	set_sfx_volume(sfx_volume, false)
	set_fullscreen(fullscreen, false)


func set_music_volume(v: float, do_save: bool = true) -> void:
	music_volume = clampf(v, 0.0, 1.0)
	_set_bus_linear(BUS_MUSIC, music_volume)
	if do_save:
		save_settings()


func set_sfx_volume(v: float, do_save: bool = true) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	_set_bus_linear(BUS_SFX, sfx_volume)
	if do_save:
		save_settings()


func set_fullscreen(on: bool, do_save: bool = true) -> void:
	fullscreen = on
	if on:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	if do_save:
		save_settings()


func _set_bus_linear(bus_name: String, linear: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	# 0 → -80 dB, 1 → 0 dB
	var db: float = linear_to_db(maxf(linear, 0.0001))
	if linear <= 0.001:
		db = -80.0
	AudioServer.set_bus_volume_db(idx, db)
