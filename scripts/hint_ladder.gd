extends Node
##
## HintLadder — three escalating hints, never the answer.
##
## The design rule is that a hint teaches a listening method, not a solution.
## "Listen to how close it is" changes what the player attends to; "it is in
## sector 3" would remove the game. The third rung points at a time window but
## still leaves the identification to the player.

signal hint_changed(level: int, text: String)
signal failed

const HINTS: Array[String] = [
	"……再听一次。这次别管它在哪，先管它多近。",
	"有个东西一直在响，你把它当成了房间的一部分。",
	"这里。听这两秒。",
]

var wrong_count: int = 0
var max_wrong: int = 3


func _ready() -> void:
	reset()


func reset() -> void:
	wrong_count = 0


func register_wrong() -> int:
	wrong_count += 1
	var level := mini(wrong_count, HINTS.size())
	hint_changed.emit(level, HINTS[level - 1])
	if wrong_count >= max_wrong:
		failed.emit()
	return level


func get_level() -> int:
	return wrong_count
