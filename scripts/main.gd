extends Node3D
const AudioGen = preload("res://scripts/audio_gen.gd")
const AccessibilityMenu = preload("res://scripts/accessibility_menu.gd")
##
## Main — the three-level narrative spine.
##
## Level 1 is a live room, level 2 a recorded corridor, level 3 a damaged tape.
## Each level teaches the listener one verb and then uses it as evidence in the
## next. The scripts are independent state machines; this file only decides
## which one owns input and when the next begins.

signal game_won
signal game_lost

@onready var player: Node3D = $Player
@onready var room: Node3D = $Room
@onready var sector_pad: Node = $SectorPad
@onready var hint_ladder: Node = $HintLadder
@onready var level2: Node = $Level2
@onready var level3: Node = $Level3
@onready var status_label: Label = $UI/StatusLabel
@onready var sector_label: Label = $UI/SectorLabel
@onready var detail_label: Label = $UI/DetailLabel
@onready var ending_label: Label = $UI/EndingLabel
@onready var spectrum: Control = $UI/SpectrumVisualizer
var accessibility: CanvasLayer

var ambience: AudioStreamPlayer
var body_breath: AudioStreamPlayer
var body_heartbeat: AudioStreamPlayer
var ui_accept: AudioStreamPlayer
var ui_reject: AudioStreamPlayer
var ui_clue: AudioStreamPlayer

var current_level: int = 1
var game_active: bool = true
var awaiting_restart: bool = false
var awaiting_ending: bool = false
var evidence_complete: bool = false
var heartbeat_timer: float = 8.0
var _transitioning: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_audio_players()
	_connect_signals()
	level2.setup_labels(status_label, sector_label)
	level3.setup_labels(status_label, detail_label)
	spectrum.visible = false
	accessibility = AccessibilityMenu.new()
	add_child(accessibility)
	accessibility.settings_changed.connect(_on_accessibility_changed)
	accessibility.restart_requested.connect(restart)
	_on_accessibility_changed(accessibility.settings)
	_start_level(1)


func _build_audio_players() -> void:
	ambience = _make_player("Ambience", AudioGen.rain(), 0.0)
	body_breath = _make_player("Body", AudioGen.breath(), -8.0)
	body_heartbeat = _make_player("Body", AudioGen.heartbeat(), -38.0)
	ui_accept = _make_player("UI", AudioGen.earcon("accept"), 0.0)
	ui_reject = _make_player("UI", AudioGen.earcon("reject"), 0.0)
	ui_clue = _make_player("UI", AudioGen.earcon("clue"), -6.0)
	ambience.play()
	body_breath.play()


func _make_player(bus_name: String, stream: AudioStream, volume_db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus_name
	p.stream = stream
	p.volume_db = volume_db
	add_child(p)
	return p


func _connect_signals() -> void:
	player.head_turned.connect(room.on_player_turned)
	player.breath_changed.connect(room.on_player_breath)
	sector_pad.sector_changed.connect(_on_sector_changed)
	sector_pad.sector_submitted.connect(_on_level1_submitted)
	hint_ladder.hint_changed.connect(_on_hint_changed)
	hint_ladder.failed.connect(_on_level1_failed)
	room.player_spotted.connect(_on_level1_spotted)
	room.clue_heard.connect(_on_clue_heard)
	level2.completed.connect(_on_level2_completed)
	level2.failed.connect(_on_level2_failed)
	level3.completed.connect(_on_level3_completed)
	level3.failed.connect(_on_level3_failed)


func _process(delta: float) -> void:
	# The heartbeat is the blind player's progress indicator through all three
	# levels. It is quiet enough to disappear under the clues.
	heartbeat_timer -= delta
	if heartbeat_timer <= 0.0:
		body_heartbeat.play()
		heartbeat_timer = 8.0

	if Input.is_action_just_pressed("toggle_visual"):
		spectrum.visible = not spectrum.visible

	if awaiting_restart and Input.is_action_just_pressed("confirm"):
		awaiting_restart = false
		_start_level(current_level)
	if awaiting_ending and Input.is_action_just_pressed("confirm"):
		# The ending choice uses 1/2, not Enter.
		pass
	if awaiting_ending:
		if Input.is_action_just_pressed("answer_1"):
			_show_ending(1)
		elif Input.is_action_just_pressed("answer_2"):
			_show_ending(2)


func _on_accessibility_changed(settings: Dictionary) -> void:
	if is_instance_valid(spectrum):
		spectrum.set_process(not bool(settings.get("reduce_motion", false)))


func _start_level(level: int) -> void:
	current_level = level
	game_active = true
	awaiting_restart = false
	awaiting_ending = false
	_transitioning = false
	ending_label.visible = false
	detail_label.visible = false
	spectrum.visible = false

	# Disable every level first, then enable exactly one owner of input.
	player.set_process(false)
	room.set_process(false)
	sector_pad.set_process(false)
	hint_ladder.set_process(false)
	level2.set_process(false)
	level3.set_process(false)

	match level:
		1:
			sector_label.visible = true
			status_label.visible = true
			player.set_process(true)
			room.set_process(true)
			sector_pad.set_process(true)
			hint_ladder.set_process(true)
			room.reset()
			hint_ladder.reset()
			sector_pad.reset()
			player.stamina = player.MAX_STAMINA
			_set_status("雨夜档案室。用 Q 和 E 转头，找到她。")
			_say("戴上耳机，如果你有的话。房间里还有一个人。用 Q 和 E 转头，找到她。", "enter")
		2:
			sector_label.visible = true
			status_label.visible = true
			level2.set_process(true)
			level2.start()
			_set_status("四十七秒。听脚步，重建他走过的路。")
			_say("四十七秒。听脚步，重建他走过的路。", "enter")
		3:
			sector_label.visible = false
			detail_label.visible = true
			status_label.visible = true
			level3.set_process(true)
			level3.start()
			_set_status("最后一盘带子。被抹掉的，不只一段声音。")
			_say("最后一盘带子。被抹掉的，不只一段声音。", "enter")
		4:
			sector_label.visible = false
			detail_label.visible = false
			status_label.visible = true
			_set_status("1 作证    2 留白")
			_say("选择。一，作证。二，留白。", "enter")
			awaiting_ending = true


func _on_sector_changed(sector: int) -> void:
	sector_label.text = "扇区 %d / 8" % (sector + 1)


func _on_level1_submitted(sector: int) -> void:
	if not game_active:
		return
	if sector == room.target_sector:
		game_active = false
		room.active = false
		ui_accept.play()
		_set_status("正确。她说：……你怎么知道我在那儿。")
		_say("正确。她说，你怎么知道我在那儿。", "accept")
		game_won.emit()
		_schedule_next(2, 2)
	else:
		var level: int = hint_ladder.register_wrong()
		ui_reject.play()
		_set_status("不对。提示 %d：%s" % [level, hint_ladder.HINTS[level - 1]])
		if level < hint_ladder.max_wrong:
			sector_pad.enabled = true


func _on_hint_changed(level: int, text: String) -> void:
	_say(text, "reject")
	if level == 3:
		ui_clue.play()


func _on_clue_heard(kind: String) -> void:
	if kind == "cloth":
		ui_clue.play()


func _on_level1_failed() -> void:
	game_active = false
	ui_reject.play()
	_set_status("她听见你了。门开了。按 Enter 再听一次。")
	_say("她听见你了。门开了。", "reject")
	awaiting_restart = true
	game_lost.emit()


func _on_level1_spotted() -> void:
	game_active = false
	ui_reject.play()
	_set_status("她先听见了你。按 Enter 再听一次。")
	_say("她先听见了你。", "reject")
	awaiting_restart = true
	game_lost.emit()


func _on_level2_completed() -> void:
	game_active = false
	ui_accept.play()
	_say("顺序正确。他在第三区段停了两秒，然后原路退回。", "accept")
	_schedule_next(2, 3)


func _on_level2_failed() -> void:
	game_active = false
	ui_reject.play()
	_set_status("顺序不对。注意地毯区步频更快，瓷砖区回声更亮。按 Enter 重听。")
	_say("顺序不对。注意地毯区步频更快，瓷砖区回声更亮。", "reject")
	awaiting_restart = true


func _on_level3_completed(complete: bool) -> void:
	game_active = false
	evidence_complete = complete
	ui_accept.play()
	_say("你听出来了。有人用她的声音，把她放进了那个房间。", "accept")
	_schedule_next(2, 4)


func _on_level3_failed() -> void:
	game_active = false
	ui_reject.play()
	_set_status("结论不对。比较 0.35 秒的干尾巴和走廊 0.9 秒的亮尾巴。按 Enter 重听。")
	_say("结论不对。比较那声杖响的混响尾巴。", "reject")
	awaiting_restart = true


func _schedule_next(seconds: float, level: int) -> void:
	if _transitioning:
		return
	_transitioning = true
	await get_tree().create_timer(seconds).timeout
	_start_level(level)


func _show_ending(choice: int) -> void:
	awaiting_ending = false
	ending_label.visible = true
	status_label.visible = false
	detail_label.visible = false
	sector_label.visible = false
	if not evidence_complete:
		ending_label.text = "差一点\n\n你说出了名字，但混响那段推理链缺了一环。\n案子没立住。\n街对面，陈迟点了一根烟。\n那根火柴，和录音里是同一盒。"
		_say("差一点。你说出了名字，但世界没有接住。", "reject")
		return
	if choice == 1:
		ending_label.text = "作证\n\n档案局第一次把一段非视觉证词编入正卷。\n林砚成为第一个以听觉为证据的证人。\n最后一声，是归档的咔哒。"
		_say("作证。档案局第一次把一段非视觉证词编入正卷。", "accept")
	else:
		ending_label.text = "留白\n\n她把那盘带子留下，把那枚 442 赫兹的音叉放进抽屉。\n案子以证据不足结案。\n最后一声，是雨。"
		_say("留白。她把那盘带子留下。最后一声，是雨。", "accept")


func _set_status(text: String) -> void:
	status_label.text = text


func _say(text: String, fallback_kind: String) -> void:
	var voices := DisplayServer.tts_get_voices()
	if not voices.is_empty():
		DisplayServer.tts_speak(text, "")
		return
	var p := _make_player("UI", AudioGen.earcon(fallback_kind), 0.0)
	p.play()


func restart() -> void:
	_start_level(1)
