extends SceneTree

const AudioGen = preload("res://scripts/audio_gen.gd")
##
## Headless test suite for Echo Archive.
##
## Run with:
##   Godot_v4.5-stable_win64_console.exe --headless --path <project> \
##       --script res://test/run_tests.gd
##
## The tests exercise the things that can silently break a blind-first game:
## bus routing, frequency separation, input response, the answer state
## machine, the hint ladder, and the replay buffer. None of them need a visible
## window, and none of them read the debug label.

var failures: int = 0
var checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene := load("res://scenes/main.tscn") as PackedScene
	if scene == null:
		_fail("main scene could not be loaded")
		quit(1)
		return
	var game := scene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	_test_buses()
	_test_accessibility(game)
	_test_audio_synthesis()
	await _test_player_input(game)
	_test_sector_pad(game)
	_test_hint_ladder(game)
	_test_new_audio()
	_test_level2(game)
	_test_level3(game)
	await _test_replay(game)
	_test_level_switching(game)

	# Let the deferred level transition finish before freeing the scene so the
	# headless run does not report a live SceneTreeTimer or audio playback leak.
	await create_timer(2.1).timeout
	for player in game.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
		player.stream = null
	for player in game.find_children("*", "AudioStreamPlayer3D", true, false):
		player.stop()
		player.stream = null
	# Give the audio server a few mixer frames to release playback instances
	# before the scene and its generated PCM streams are destroyed.
	await create_timer(0.25).timeout
	game.free()
	await process_frame
	await process_frame

	print("\nEcho Archive tests: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	checks += 1
	if condition:
		print("  PASS  %s" % message)
	else:
		failures += 1
		print("  FAIL  %s" % message)


func _fail(message: String) -> void:
	checks += 1
	failures += 1
	print("  FAIL  %s" % message)


func _test_buses() -> void:
	print("\n[buses]")
	var expected := ["Master", "Ambience", "World3D", "Evidence", "Reference", "UI", "Body", "Calibration"]
	for i in expected.size():
		var idx := AudioServer.get_bus_index(expected[i])
		_check(idx == i, "bus %d is %s" % [i, expected[i]])

	var ui := AudioServer.get_bus_index("UI")
	var found_highpass := false
	for i in AudioServer.get_bus_effect_count(ui):
		var effect := AudioServer.get_bus_effect(ui, i)
		if effect is AudioEffectHighPassFilter and effect.cutoff_hz >= 3000.0:
			found_highpass = true
	_check(found_highpass, "UI bus has a high-pass at or above 3 kHz")


func _test_accessibility(game: Node) -> void:
	print("\n[accessibility]")
	_check(InputMap.has_action("accessibility_menu"), "accessibility menu action is registered")
	_check(not game.accessibility.visible, "accessibility menu starts hidden")
	game.accessibility.open()
	_check(game.accessibility.visible and game.get_tree().paused, "menu opens and pauses the investigation")
	game.accessibility.close()
	_check(not game.accessibility.visible and not game.get_tree().paused, "menu closes and resumes the investigation")
	game.accessibility.reduce_motion.button_pressed = true
	_check(not game.spectrum.is_processing(), "reduced motion stops spectrum animation")
	game.accessibility.reduce_motion.button_pressed = false
	game.accessibility.master_slider.value = -12.0
	_check(absf(AudioServer.get_bus_volume_db(0) + 12.0) < 0.1, "master volume setting is applied")
	game.accessibility.master_slider.value = 0.0


func _test_audio_synthesis() -> void:
	print("\n[audio synthesis]")
	var streams := {
		"rain": AudioGen.rain(),
		"breath": AudioGen.breath(),
		"cloth": AudioGen.cloth(),
		"creak": AudioGen.creak(),
		"heartbeat": AudioGen.heartbeat(),
		"earcon": AudioGen.earcon("move"),
		"marker": AudioGen.marker(),
	}
	for name in streams:
		var wav := streams[name] as AudioStreamWAV
		_check(wav != null, "%s is an AudioStreamWAV" % name)
		if wav == null:
			continue
		_check(wav.data.size() > 0, "%s has samples" % name)
		var duration := float(wav.data.size()) / 2.0 / float(wav.mix_rate)
		_check(duration > 0.05, "%s duration %.3fs is non-trivial" % [name, duration])
	_check((streams["rain"] as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD, "rain loops")
	_check((streams["breath"] as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD, "breath loops")


func _test_player_input(game: Node) -> void:
	print("\n[player input]")
	var player := game.get_node("Player")
	var initial_sector: int = player.sector
	var start_angle: float = player.rotation.y
	Input.action_press("turn_right")
	await process_frame
	Input.action_release("turn_right")
	await process_frame
	var delta := rad_to_deg(player.rotation.y - start_angle)
	_check(absf(delta - 45.0) < 0.01, "E turns exactly 45 degrees (got %.2f)" % delta)

	Input.action_press("turn_left")
	await process_frame
	Input.action_release("turn_left")
	await process_frame
	_check(player.sector == initial_sector, "Q returns to the orientation before E")

	var body := AudioServer.get_bus_index("Body")
	var normal_db := AudioServer.get_bus_volume_db(body)
	Input.action_press("breath_hold")
	await process_frame
	await process_frame
	var held_db := AudioServer.get_bus_volume_db(body)
	Input.action_release("breath_hold")
	await process_frame
	_check(held_db < normal_db - 20.0, "holding breath lowers Body by >20 dB (%.1f -> %.1f)" % [normal_db, held_db])
	_check(player.stamina < player.MAX_STAMINA, "holding breath consumes stamina")


func _test_sector_pad(game: Node) -> void:
	print("\n[sector pad]")
	var pad := game.get_node("SectorPad")
	_check(pad.current_sector == 0, "pad starts at sector 0")
	pad.set_sector(7)
	_check(pad.current_sector == 7, "set_sector reaches 7")
	pad.set_sector(8)
	_check(pad.current_sector == 0, "set_sector wraps 8 to 0")
	pad.set_sector(-1)
	_check(pad.current_sector == 7, "set_sector wraps -1 to 7")


func _test_hint_ladder(game: Node) -> void:
	print("\n[hint ladder]")
	var ladder := game.get_node("HintLadder")
	ladder.reset()
	_check(ladder.get_level() == 0, "ladder resets to 0")
	var l1: int = ladder.register_wrong()
	var l2: int = ladder.register_wrong()
	var l3: int = ladder.register_wrong()
	_check(l1 == 1 and l2 == 2 and l3 == 3, "three wrong answers climb 1 -> 2 -> 3")
	_check(ladder.HINTS[0].contains("多近"), "hint 1 teaches distance, not the answer")
	_check(ladder.HINTS[2].length() < 20, "hint 3 points without explaining")


func _test_replay(game: Node) -> void:
	print("\n[replay]")
	var player := game.get_node("Player")
	# Let the recorder collect about a second of frames.
	for i in 120:
		await process_frame
	_check(player.get_replay_buffer_size() > 10, "replay buffer records head state")
	_check(player.get_replay_duration() <= 3.1, "replay buffer is capped at three seconds")

func _test_new_audio() -> void:
	print("\n[new audio]")
	var materials := ["wood", "carpet", "tile", "grating"]
	var first_data := ""
	for material in materials:
		var wav := AudioGen.footstep(material, 0) as AudioStreamWAV
		_check(wav != null and wav.data.size() > 0, "%s footstep has samples" % material)
		if material == materials[0]:
			first_data = wav.data.hex_encode()
		else:
			_check(wav.data.hex_encode() != first_data, "%s footstep differs from wood" % material)
	var corridor := AudioGen.corridor_recording() as AudioStreamWAV
	_check(corridor != null, "corridor recording exists")
	var corridor_seconds := float(corridor.data.size()) / 2.0 / float(corridor.mix_rate)
	_check(absf(corridor_seconds - 47.0) < 0.01, "corridor is 47 seconds (got %.3f)" % corridor_seconds)
	var tape_hidden := AudioGen.tape(30.0, true) as AudioStreamWAV
	var tape_clean := AudioGen.tape(30.0, false) as AudioStreamWAV
	_check(tape_hidden.data != tape_clean.data, "hidden and clean tape differ")
	var cane := AudioGen.cane_tap() as AudioStreamWAV
	_check(cane != null and cane.data.size() > 0, "cane tap exists")


func _test_level2(game: Node) -> void:
	print("\n[level 2]")
	var l2 := game.get_node("Level2")
	var completed := [false]
	l2.completed.connect(func(): completed[0] = true)
	l2.start()
	for material in ["wood", "carpet", "tile", "grating", "carpet", "tile"]:
		l2._append(["wood", "carpet", "tile", "grating"].find(material))
	_check(l2.get_sequence().size() == 6, "six materials selected")
	l2._submit()
	_check(completed[0], "correct corridor order completes the level")


func _test_level3(game: Node) -> void:
	print("\n[level 3]")
	var l3 := game.get_node("Level3")
	var result := [false, false]
	l3.completed.connect(func(v: bool): result[0] = true; result[1] = v)
	l3.start()
	_check(l3.bandpass != null, "evidence band-pass exists")
	l3._answer_what(2)
	_check(l3.question_stage == 2, "correct sound opens the second question")
	l3._answer_where(1)
	_check(result[0] and result[1], "correct reverb conclusion completes the level")


func _test_level_switching(game: Node) -> void:
	print("\n[level switching]")
	game._start_level(2)
	_check(game.current_level == 2, "main switches to level 2")
	_check(game.level2.is_processing(), "level 2 owns input")
	_check(not game.player.is_processing(), "level 1 player is disabled")
	game._start_level(3)
	_check(game.current_level == 3, "main switches to level 3")
	_check(game.level3.is_processing(), "level 3 owns input")
	_check(game.detail_label.visible, "level 3 detail label is visible")
	game._show_ending(1)
	_check(game.ending_label.visible, "ending label is visible")
	_check(game.ending_label.text.contains("作证"), "testify ending is shown")

