extends Node
const AudioGen = preload("res://scripts/audio_gen.gd")
##
## SectorPad — the eight-way answer selector.
##
## The pad is deliberately separate from head orientation. The player turns
## their head to *listen*, then moves a cursor on an imagined eight-sector dial
## to answer. Every cursor movement has an earcon, and the selected sector has a
## continuous marker tone, so neither action requires seeing the screen.

signal sector_changed(sector: int)
signal sector_submitted(sector: int)

const SECTOR_COUNT := 8

var current_sector: int = 0
var enabled: bool = true

@onready var move_player: AudioStreamPlayer = $MoveEarcon
@onready var marker_player: AudioStreamPlayer = $MarkerTone


func _ready() -> void:
	move_player.stream = AudioGen.earcon("move")
	move_player.bus = "UI"
	marker_player.stream = AudioGen.marker()
	marker_player.volume_db = -26.0
	marker_player.bus = "UI"
	_play_marker()
	sector_changed.emit(current_sector)


func _process(_delta: float) -> void:
	if not enabled:
		return
	var direction := 0
	if Input.is_action_just_pressed("sector_left"):
		direction -= 1
	if Input.is_action_just_pressed("sector_right"):
		direction += 1
	if direction != 0:
		set_sector(posmod(current_sector + direction, SECTOR_COUNT))
	if Input.is_action_just_pressed("confirm"):
		enabled = false
		sector_submitted.emit(current_sector)


func set_sector(value: int) -> void:
	current_sector = posmod(value, SECTOR_COUNT)
	# Higher sector -> higher tick pitch. The mapping is fixed and learned once,
	# so a player can judge the cursor's position without counting clicks.
	move_player.pitch_scale = 1.0 + current_sector * 0.055
	move_player.play()
	_play_marker()
	sector_changed.emit(current_sector)


func _play_marker() -> void:
	if not marker_player.playing:
		marker_player.play()


func reset() -> void:
	enabled = true
	set_sector(0)
