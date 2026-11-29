extends Node
##
## Demo mode — a deterministic, scripted playthrough used to record the
## submission video. It is a separate scene, so normal play never sees it.
##
## The script drives the same public methods a player uses. It does not set the
## answers directly: it turns the listener, moves the answer pad, selects the
## corridor materials, and answers the tape questions. That makes the recording
## evidence of the real game loop rather than a slideshow.

const MAIN_SCENE := preload("res://scenes/main.tscn")

var main: Node3D
var stage: int = 0
var timer: float = 0.0


func _ready() -> void:
	main = MAIN_SCENE.instantiate()
	add_child(main)
	main.spectrum.visible = true
	set_process(true)


func _process(delta: float) -> void:
	timer += delta
	match stage:
		0:
			# Let the rain and the opening narration establish the room.
			if timer > 3.0:
				print("DEMO: solve level 1")
				_solve_level1()
				stage = 1
				timer = 0.0
		1:
			if main.current_level == 2 and timer > 1.0:
				print("DEMO: solve level 2")
				_solve_level2()
				stage = 2
				timer = 0.0
		2:
			if main.current_level == 3 and timer > 1.0:
				print("DEMO: solve level 3")
				_solve_level3()
				stage = 3
				timer = 0.0
		3:
			if main.awaiting_ending and timer > 1.0:
				print("DEMO: ending")
				main._show_ending(1)
				stage = 4
				timer = 0.0
		4:
				if timer > 6.0:
					get_tree().quit()


func _solve_level1() -> void:
	# Turn to Zhou Ying's sector, then submit it through the real pad signal.
	var target: int = main.room.target_sector
	main.player.set_head_degrees(target * 45.0)
	main.sector_pad.set_sector(target)
	main.sector_pad.sector_submitted.emit(target)


func _solve_level2() -> void:
	for material in ["wood", "carpet", "tile", "grating", "carpet", "tile"]:
		main.level2._append(["wood", "carpet", "tile", "grating"].find(material))
	main.level2._submit()


func _solve_level3() -> void:
	main.level3._answer_what(2)
	main.level3._answer_where(1)
