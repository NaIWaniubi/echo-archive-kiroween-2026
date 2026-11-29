extends Node3D
const AudioGen = preload("res://scripts/audio_gen.gd")
##
## Room — the source of every clue and the thing that listens back.
##
## Zhou Ying is not a visible NPC. She is a breath source on the World3D bus,
## a position on a 6 x 8 m circle, and a timer. The player's own movements add
## to a noise accumulator; holding breath drains it. Cross the threshold and
## she leaves before the player can identify her — the same tension as a real
## stealth scene, but expressed entirely through sound.

signal player_spotted
signal clue_heard(kind: String)

const ROOM_RADIUS := 2.4
const NOISE_LIMIT := 3.0

@onready var breath_source: AudioStreamPlayer3D = $BreathSource
@onready var cloth_source: AudioStreamPlayer3D = $ClothSource
@onready var creak_source: AudioStreamPlayer3D = $CreakSource

var target_sector: int = 3
var active: bool = true
var noise_level: float = 0.0

var _time: float = 0.0
var _cloth_timer: float = 9.0
var _creak_timer: float = 4.0
var _player_holding_breath: bool = false


func _ready() -> void:
	_configure_source(breath_source, AudioGen.breath(), 1.0)
	_configure_source(cloth_source, AudioGen.cloth(), 1.0)
	_configure_source(creak_source, AudioGen.creak(), 1.0)
	breath_source.play()
	_update_target_position()


func _configure_source(source: AudioStreamPlayer3D, stream: AudioStream, polyphony: int) -> void:
	source.stream = stream
	source.bus = "World3D"
	source.unit_size = 4.0
	source.max_distance = 14.0
	source.attenuation_model = 1  # AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE
	source.panning_strength = 1.0
	source.max_polyphony = polyphony
	# Keep the default 5 kHz distance low-pass: it is a free second distance
	# cue, and turning it off would make near and far sources timbrally
	# identical.


func _process(delta: float) -> void:
	if not active:
		return
	_time += delta

	# A slow drift keeps the breath from feeling like a fixed speaker. The
	# orbit is small enough that the sector answer stays stable.
	breath_source.position = _sector_position(target_sector, sin(_time * 0.35) * 0.18)

	_cloth_timer -= delta
	if _cloth_timer <= 0.0:
		cloth_source.play()
		_cloth_timer = randf_range(8.0, 15.0)
		clue_heard.emit("cloth")

	_creak_timer -= delta
	if _creak_timer <= 0.0:
		creak_source.play()
		_creak_timer = randf_range(4.0, 7.0)
		clue_heard.emit("creak")

	# The room hears the player. Holding breath silences Body and drains the
	# accumulator; standing still without holding breath still leaks breath.
	if _player_holding_breath:
		noise_level = maxf(0.0, noise_level - delta * 0.8)
	else:
		noise_level += delta * 0.22
	if noise_level >= NOISE_LIMIT:
		_spot_player()


func on_player_turned(_sector: int, _angle_degrees: float) -> void:
	# Each head turn is a discrete noise event. The room does not care which
	# way the player turned, only that they moved.
	noise_level += 0.65


func on_player_breath(holding: bool, _stamina: float) -> void:
	_player_holding_breath = holding


func _spot_player() -> void:
	active = false
	breath_source.stop()
	player_spotted.emit()


func _sector_position(sector: int, radius_offset: float = 0.0) -> Vector3:
	var angle := float(sector) * TAU / 8.0
	var radius := ROOM_RADIUS + radius_offset
	# Sector 0 is straight ahead of a listener facing -Z.
	return Vector3(sin(angle) * radius, 1.5, -cos(angle) * radius)


func set_target_sector(value: int) -> void:
	target_sector = posmod(value, 8)
	_update_target_position()


func _update_target_position() -> void:
	if is_instance_valid(breath_source):
		breath_source.position = _sector_position(target_sector)


func get_noise_level() -> float:
	return noise_level


func reset() -> void:
	active = true
	noise_level = 0.0
	_time = 0.0
	_cloth_timer = 9.0
	_creak_timer = 4.0
	if is_instance_valid(breath_source):
		breath_source.play()
		_update_target_position()
