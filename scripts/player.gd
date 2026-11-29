extends Node3D
##
## Player — head orientation, breath and the three-second replay buffer.
##
## Godot 4's AudioStreamPlayer3D has panning and distance attenuation but no
## HRTF. A source directly behind the listener therefore sounds identical to
## one directly ahead. Turning the listener is not a convenience feature: it is
## the mechanic that resolves the ambiguity, exactly as a blind listener would
## turn their head in a real room.

signal head_turned(sector: int, angle_degrees: float)
signal breath_changed(holding: bool, stamina: float)
signal replay_started
signal replay_finished

const TURN_STEP := PI / 4.0
const MAX_STAMINA := 6.0
const REPLAY_SECONDS := 3.0

@onready var listener: AudioListener3D = $AudioListener3D

var stamina: float = MAX_STAMINA
var holding_breath: bool = false
var replaying: bool = false
var sector: int = 0

var _elapsed: float = 0.0
var _record_clock: float = 0.0
var _replay_buffer: Array[Dictionary] = []
var _replay_cursor: int = 0
var _noise_accumulator: float = 0.0


func _ready() -> void:
	listener.make_current()
	_update_sector()


func _process(delta: float) -> void:
	_elapsed += delta

	if replaying:
		_process_replay(delta)
		return

	# --- turn -------------------------------------------------------------
	var turn := 0
	if Input.is_action_just_pressed("turn_left"):
		turn -= 1
	if Input.is_action_just_pressed("turn_right"):
		turn += 1
	if turn != 0:
		rotation.y += turn * TURN_STEP
		_update_sector()
		# Turning is loud: the room hears fabric and foot movement. The noise
		# accumulator is what the room uses to decide whether the player has
		# given themselves away.
		_noise_accumulator += 0.65
		head_turned.emit(sector, rad_to_deg(rotation.y))

	# --- breath -----------------------------------------------------------
	var want_hold := Input.is_action_pressed("breath_hold") and stamina > 0.0
	if want_hold:
		stamina = maxf(0.0, stamina - delta)
	else:
		stamina = minf(MAX_STAMINA, stamina + delta * 0.55)
	if want_hold != holding_breath:
		holding_breath = want_hold
		_apply_breath()
		breath_changed.emit(holding_breath, stamina)
	# A quiet exhaustion warning, so running out is never a surprise.
	if holding_breath and stamina <= 0.0:
		holding_breath = false
		_apply_breath()
		breath_changed.emit(false, 0.0)

	# --- replay recording ------------------------------------------------
	_record_clock += delta
	if _record_clock >= 1.0 / 30.0:
		_record_clock = 0.0
		_replay_buffer.append({
			"t": _elapsed,
			"rotation": rotation.y,
			"breath": holding_breath,
		})
		# Keep only the last three seconds. The buffer is small (90 entries),
		# so popping the front is fine; a ring buffer would be faster and much
		# harder to read for no perceptible benefit at 30 Hz.
		while not _replay_buffer.is_empty() and _elapsed - float(_replay_buffer[0]["t"]) > REPLAY_SECONDS:
			_replay_buffer.pop_front()

	if Input.is_action_just_pressed("replay"):
		_start_replay()


func _update_sector() -> void:
	# The listener faces -Z at rotation 0. Sector 0 is straight ahead, and
	# sectors increase counter-clockwise, matching ←/→ on the answer pad.
	var raw := int(round(-rotation.y / TURN_STEP)) % 8
	sector = posmod(raw, 8)


func _apply_breath() -> void:
	var body_index := AudioServer.get_bus_index("Body")
	if body_index == -1:
		return
	# Holding breath silences the player's own body noise. -40 dB rather than
	# -80 leaves a trace: total silence would be ambiguous between "holding
	# breath" and "the audio engine stopped".
	AudioServer.set_bus_volume_db(body_index, -40.0 if holding_breath else 0.0)


func _start_replay() -> void:
	if _replay_buffer.is_empty():
		return
	replaying = true
	_replay_cursor = 0
	replay_started.emit()


func _process_replay(_delta: float) -> void:
	if _replay_cursor >= _replay_buffer.size():
		replaying = false
		replay_finished.emit()
		return
	var frame: Dictionary = _replay_buffer[_replay_cursor]
	rotation.y = float(frame["rotation"])
	var recorded_breath: bool = frame["breath"]
	if recorded_breath != holding_breath:
		holding_breath = recorded_breath
		_apply_breath()
		breath_changed.emit(holding_breath, stamina)
	_update_sector()
	_replay_cursor += 1


## Test and debug hooks.
func set_head_degrees(degrees: float) -> void:
	rotation.y = deg_to_rad(degrees)
	_update_sector()


func get_replay_buffer_size() -> int:
	return _replay_buffer.size()


func get_replay_duration() -> float:
	if _replay_buffer.is_empty():
		return 0.0
	return _elapsed - float(_replay_buffer[0]["t"])
