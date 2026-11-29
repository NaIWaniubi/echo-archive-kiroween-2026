extends Node
##
## Level 2 — material recognition in a 47-second corridor recording.
##
## The player hears six floor segments and rebuilds the route. Keys 1-4 both
## audition a calibration sample and append that material to the answer, so the
## interaction is one decision per segment rather than a separate menu. The
## recording can be replayed, and Backspace undoes the last choice.

signal completed
signal failed

const AudioGen = preload("res://scripts/audio_gen.gd")

const MATERIALS: Array[String] = ["wood", "carpet", "tile", "grating"]
const MATERIAL_NAMES: Array[String] = ["木地板", "地毯", "瓷砖", "铁格栅"]
const ANSWER: Array[String] = ["wood", "carpet", "tile", "grating", "carpet", "tile"]

var recording: AudioStreamWAV
var sequence: Array[String] = []
var active: bool = false
var submitted: bool = false

var recording_player: AudioStreamPlayer
var calibration_player: AudioStreamPlayer
var status_label: Label
var sequence_label: Label


func _ready() -> void:
	recording = AudioGen.corridor_recording()
	recording_player = AudioStreamPlayer.new()
	recording_player.bus = "Evidence"
	recording_player.stream = recording
	add_child(recording_player)
	calibration_player = AudioStreamPlayer.new()
	calibration_player.bus = "Calibration"
	add_child(calibration_player)


func setup_labels(status: Label, sequence_label_in: Label) -> void:
	status_label = status
	sequence_label = sequence_label_in


func start() -> void:
	active = true
	submitted = false
	sequence.clear()
	recording_player.stop()
	recording_player.play()
	_update_labels()


func _process(_delta: float) -> void:
	if not active or submitted:
		return
	for i in MATERIALS.size():
		if Input.is_action_just_pressed("material_%d" % (i + 1)):
			_append(i)
	if Input.is_action_just_pressed("undo"):
		_undo()
	if Input.is_action_just_pressed("confirm"):
		_submit()
	if Input.is_action_just_pressed("replay"):
		recording_player.stop()
		recording_player.play()
	_update_labels()


func _append(index: int) -> void:
	if sequence.size() >= ANSWER.size():
		return
	var material: String = MATERIALS[index]
	sequence.append(material)
	calibration_player.stream = AudioGen.footstep(material, sequence.size() % 3)
	calibration_player.play()


func _undo() -> void:
	if not sequence.is_empty():
		sequence.pop_back()


func _submit() -> void:
	if sequence.size() != ANSWER.size():
		status_label.text = "还差 %d 段。用 1-4 选择，Backspace 撤销。" % (ANSWER.size() - sequence.size())
		return
	submitted = true
	active = false
	var correct := true
	for i in ANSWER.size():
		if sequence[i] != ANSWER[i]:
			correct = false
			break
	if correct:
		status_label.text = "顺序正确。他在第三区段停了两秒，然后原路退回。"
		completed.emit()
	else:
		status_label.text = "顺序不对。注意地毯区步频更快，瓷砖区回声更亮。"
		failed.emit()


func _update_labels() -> void:
	if status_label == null or sequence_label == null:
		return
	var names: Array[String] = []
	for m in sequence:
		names.append(MATERIAL_NAMES[MATERIALS.find(m)])
	sequence_label.text = "路径：" + " → ".join(names)
	var pos := recording_player.get_playback_position()
	var total := recording.get_length()
	status_label.text = "走廊录音 %02d:%02d / 00:47    1木 2地毯 3瓷砖 4铁格栅    Backspace撤销    Enter提交" % [int(pos) / 60, int(pos) % 60]


func get_sequence() -> Array[String]:
	return sequence
