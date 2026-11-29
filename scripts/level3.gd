extends Node
##
## Level 3 — recover a 0.4-second cane tap hidden in tape hiss.
##
## Three tools, unlocked in sequence: scrub to find the rough moment, focus a
## band-pass to pull the tap out of the noise, and A/B against a clean reference
## recorded by the same machine. The final question is not "what sound?" but
## "was it recorded in this room?" — the reverb tail is the evidence.

signal completed(evidence_complete: bool)
signal failed

const AudioGen = preload("res://scripts/audio_gen.gd")

const WHAT_OPTIONS: Array[String] = ["门轴", "玻璃碎", "盲杖点地", "电话铃"]
const WHERE_OPTIONS: Array[String] = ["是", "不是", "无法判断"]
const CORRECT_WHAT := 2
const CORRECT_WHERE := 1
const HIDDEN_TIME := 12.0

var evidence_player: AudioStreamPlayer
var reference_player: AudioStreamPlayer
var bandpass: AudioEffectBandPassFilter
var status_label: Label
var detail_label: Label

var active: bool = false
var playing: bool = false
var scrubbing: bool = false
var question_stage: int = 0
var cutoff_hz: float = 1200.0
var evidence_complete: bool = false
var _reference_was_playing: bool = false


func _ready() -> void:
	evidence_player = AudioStreamPlayer.new()
	evidence_player.bus = "Evidence"
	evidence_player.stream = AudioGen.tape(30.0, true)
	add_child(evidence_player)

	reference_player = AudioStreamPlayer.new()
	reference_player.bus = "Reference"
	reference_player.stream = AudioGen.tape(30.0, false)
	add_child(reference_player)

	# Add one band-pass to the Evidence bus. If the level is reloaded, reuse the
	# existing effect instead of stacking a second filter.
	var evidence_bus := AudioServer.get_bus_index("Evidence")
	for i in AudioServer.get_bus_effect_count(evidence_bus):
		var effect := AudioServer.get_bus_effect(evidence_bus, i)
		if effect is AudioEffectBandPassFilter:
			bandpass = effect
			break
	if bandpass == null:
		bandpass = AudioEffectBandPassFilter.new()
		bandpass.cutoff_hz = cutoff_hz
		bandpass.resonance = 2.0
		AudioServer.add_bus_effect(evidence_bus, bandpass)


func setup_labels(status: Label, detail: Label) -> void:
	status_label = status
	detail_label = detail


func start() -> void:
	active = true
	playing = true
	scrubbing = false
	question_stage = 0
	evidence_complete = false
	cutoff_hz = 1200.0
	bandpass.cutoff_hz = cutoff_hz
	evidence_player.volume_db = 0.0
	evidence_player.stop()
	reference_player.stop()
	evidence_player.play()
	_update_labels()


func _process(_delta: float) -> void:
	if not active:
		return

	# --- scrub -------------------------------------------------------------
	var scrub := 0.0
	if Input.is_action_just_pressed("sector_left"):
		scrub = -1.0 if Input.is_action_pressed("scrub_shift") else -0.1
	if Input.is_action_just_pressed("sector_right"):
		scrub = 1.0 if Input.is_action_pressed("scrub_shift") else 0.1
	if scrub != 0.0:
		playing = false
		evidence_player.stop()
		reference_player.stop()
		scrubbing = true
		var pos := clampf(evidence_player.get_playback_position() + scrub, 0.0, 29.9)
		# `stop()` resets the playback position on some backends, so keep our
		# own cursor rather than relying on the player after stopping.
		pos = clampf(_cursor + scrub, 0.0, 29.9)
		_cursor = pos
		evidence_player.seek(pos)
		evidence_player.play()
		playing = true
		scrubbing = false

	# --- focus -------------------------------------------------------------
	if Input.is_action_pressed("focus"):
		var focus_dir := 0
		if Input.is_action_just_pressed("sector_up"):
			focus_dir += 1
		if Input.is_action_just_pressed("sector_down"):
			focus_dir -= 1
		if focus_dir != 0:
			# Logarithmic sweep: each step multiplies by 2^(1/6), so six steps
			# double the frequency. This matches how listeners search by ear.
			cutoff_hz = clampf(cutoff_hz * pow(2.0, focus_dir / 6.0), 200.0, 6000.0)
			bandpass.cutoff_hz = cutoff_hz

	# --- A/B reference -----------------------------------------------------
	if Input.is_action_just_pressed("reference") and not _reference_was_playing:
		_reference_was_playing = true
		reference_player.seek(evidence_player.get_playback_position())
		reference_player.play()
		evidence_player.volume_db = -12.0
	if Input.is_action_just_released("reference") and _reference_was_playing:
		_reference_was_playing = false
		reference_player.stop()
		evidence_player.volume_db = 0.0

	# --- replay ------------------------------------------------------------
	if Input.is_action_just_pressed("replay"):
		evidence_player.stop()
		reference_player.stop()
		_cursor = 0.0
		evidence_player.play()
		playing = true

	# Keep our own cursor in sync while playing.
	if playing:
		_cursor = evidence_player.get_playback_position()

	# --- questions ---------------------------------------------------------
	if Input.is_action_just_pressed("confirm"):
		_advance_question()
	if question_stage == 1:
		for i in WHAT_OPTIONS.size():
			if Input.is_action_just_pressed("answer_%d" % (i + 1)):
				_answer_what(i)
	if question_stage == 2:
		for i in WHERE_OPTIONS.size():
			if Input.is_action_just_pressed("answer_%d" % (i + 1)):
				_answer_where(i)

	_update_labels()


var _cursor: float = 0.0


func _advance_question() -> void:
	if question_stage == 0:
		question_stage = 1
		status_label.text = "那 0.4 秒是什么？1门轴 2玻璃 3盲杖 4电话"
	elif question_stage == 1:
		return
	elif question_stage == 2:
		return


func _answer_what(index: int) -> void:
	if index == CORRECT_WHAT:
		question_stage = 2
		status_label.text = "对。第二个问题：这根盲杖，是在这个房间里点的吗？1是 2不是 3无法判断"
	else:
		status_label.text = "不对。把带通扫到 2 kHz 附近，再听那两声双击。"


func _answer_where(index: int) -> void:
	question_stage = 3
	active = false
	evidence_player.stop()
	reference_player.stop()
	if index == CORRECT_WHERE:
		evidence_complete = true
		status_label.text = "正确。混响尾巴是干的，这根杖声是被放进这个房间的。"
		completed.emit(true)
	else:
		status_label.text = "结论不对。比较 0.35 秒的干尾巴和走廊 0.9 秒的亮尾巴。"
		failed.emit()


func _update_labels() -> void:
	if status_label == null or detail_label == null:
		return
	detail_label.text = "磁带 %05.1fs / 30.0s    聚焦 %4.0f Hz    Tab+↑↓扫频    3按住A/B    ←→擦洗    Shift加速" % [_cursor, cutoff_hz]
