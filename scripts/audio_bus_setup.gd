extends Node
##
## AudioBusSetup — autoload
##
## Creates the eight buses the game's sound design depends on, and registers
## every input action in code. Doing both here (rather than in a hand-written
## `.tres`) means a missing bus or key is a loud error at startup instead of a
## silent mix problem halfway through a level.
##
## Bus order is part of the design: the test suite asserts it, and scripts use
## AudioServer.get_bus_index() by name so they do not depend on the numeric
## index. The one hard rule is the UI high-pass at 3 kHz: interface sounds live
## above the clues and can never mask them.

const BUS_NAMES: Array[String] = [
	"Master",       # 0 — final limiter
	"Ambience",     # 1 — rain, room tone (non-positional)
	"World3D",      # 2 — positional clue sources
	"Evidence",     # 3 — tape playback, band-pass "focus"
	"Reference",    # 4 — clean comparison recording
	"UI",           # 5 — earcons (high-passed above 3 kHz)
	"Body",         # 6 — player's own breath and heartbeat
	"Calibration",  # 7 — teaching samples
]

const KEY_ACTIONS: Dictionary = {
	"turn_left": KEY_Q,
	"turn_right": KEY_E,
	"breath_hold": KEY_SPACE,
	"replay": KEY_R,
	"help": KEY_H,
	"confirm": KEY_ENTER,
	"sector_left": KEY_LEFT,
	"sector_right": KEY_RIGHT,
	"sector_up": KEY_UP,
	"sector_down": KEY_DOWN,
	"focus": KEY_TAB,
	"toggle_visual": KEY_V,
	"accessibility_menu": KEY_C,
	"undo": KEY_BACKSPACE,
	"scrub_shift": KEY_SHIFT,
	"material_1": KEY_1,
	"material_2": KEY_2,
	"material_3": KEY_3,
	"material_4": KEY_4,
	"answer_1": KEY_1,
	"answer_2": KEY_2,
	"answer_3": KEY_3,
	"answer_4": KEY_4,
	"reference": KEY_3,
}

func _ready() -> void:
	_setup_buses()
	_setup_input()


func _setup_buses() -> void:
	# Master always exists at index 0. Add the remaining seven in order and
	# route each one to Master; a flat routing tree is intentional because the
	# clue/UI separation is enforced by frequency, not by sidechain ducking.
	for i in range(1, BUS_NAMES.size()):
		var bus_name: String = BUS_NAMES[i]
		if AudioServer.get_bus_index(bus_name) == -1:
			var new_index := AudioServer.get_bus_count()
			AudioServer.add_bus()
			AudioServer.set_bus_name(new_index, bus_name)
			AudioServer.set_bus_send(new_index, "Master")

	# UI high-pass. Check for an existing instance so a hot reload does not
	# stack a second filter and attenuate the earcons twice.
	var ui_index := AudioServer.get_bus_index("UI")
	for effect_index in AudioServer.get_bus_effect_count(ui_index):
		var effect := AudioServer.get_bus_effect(ui_index, effect_index)
		if effect is AudioEffectHighPassFilter:
			return
	var high_pass := AudioEffectHighPassFilter.new()
	high_pass.cutoff_hz = 3000.0
	AudioServer.add_bus_effect(ui_index, high_pass)


func _setup_input() -> void:
	for action_name in KEY_ACTIONS:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		var keycode: int = KEY_ACTIONS[action_name]
		var already_bound := false
		for event in InputMap.action_get_events(action_name):
			if event is InputEventKey and event.keycode == keycode:
				already_bound = true
				break
		if not already_bound:
			var event := InputEventKey.new()
			event.keycode = keycode
			InputMap.action_add_event(action_name, event)


## Convenience for scripts and tests.
static func bus_index(bus_name: String) -> int:
	return AudioServer.get_bus_index(bus_name)
