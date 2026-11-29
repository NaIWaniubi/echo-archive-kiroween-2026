extends Control
##
## SpectrumVisualizer — a read-only translation of the Master audio bus.
##
## The one rule: this control never reads game state. It cannot show where Zhou
## Ying is, which sector is correct, or what the hidden sound is. Every pixel is
## a function of the audio the player is already hearing. That makes it a second
## accessibility channel for deaf players rather than a cheat sheet for sighted
## ones.

const BARS := 32
const MIN_FREQ := 60.0
const MAX_FREQ := 16000.0

var analyzer: AudioEffectSpectrumAnalyzerInstance
var visible_bars: Array[float] = []
var left_level: float = 0.0
var right_level: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible_bars.resize(BARS)
	for i in BARS:
		visible_bars[i] = 0.0
	var master := AudioServer.get_bus_index("Master")
	for i in AudioServer.get_bus_effect_count(master):
		var effect := AudioServer.get_bus_effect(master, i)
		if effect is AudioEffectSpectrumAnalyzer:
			analyzer = AudioServer.get_bus_effect_instance(master, i)
			break
	if analyzer == null:
		var effect := AudioEffectSpectrumAnalyzer.new()
		AudioServer.add_bus_effect(master, effect)
		analyzer = AudioServer.get_bus_effect_instance(master, AudioServer.get_bus_effect_count(master) - 1)
	queue_redraw()


func _process(_delta: float) -> void:
	if analyzer == null:
		return
	# Logarithmic bars: each bar covers the same musical interval, which is how
	# a listener perceives frequency rather than how a linear FFT bins it.
	for i in BARS:
		var f0 := MIN_FREQ * pow(MAX_FREQ / MIN_FREQ, float(i) / BARS)
		var f1 := MIN_FREQ * pow(MAX_FREQ / MIN_FREQ, float(i + 1) / BARS)
		var magnitude: Vector2 = analyzer.get_magnitude_for_frequency_range(f0, f1)
		var energy := maxf(magnitude.x, magnitude.y)
		# Perceptual compression: a quiet clue should still be visible without
		# letting rain flatten every bar at full scale.
		var display := pow(clampf(energy * 8.0, 0.0, 1.0), 0.55)
		visible_bars[i] = lerpf(visible_bars[i], display, 0.35)
	var levels: Vector2 = analyzer.get_magnitude_for_frequency_range(20.0, 20000.0)
	left_level = levels.x
	right_level = levels.y
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	# Background
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.025, 0.035, 0.82))
	# Bars
	var gap := 3.0
	var bar_w := (w - gap * (BARS - 1)) / BARS
	for i in BARS:
		var bh := visible_bars[i] * (h - 20.0)
		var color := Color(0.36, 0.62, 1.0, 0.9)
		if i > 22:
			color = Color(0.62, 0.42, 1.0, 0.9)
		draw_rect(Rect2(i * (bar_w + gap), h - bh, bar_w, bh), color)
	# L/R level meters
	var meter_y := h - 8.0
	draw_rect(Rect2(0, meter_y, w * clampf(left_level * 4.0, 0.0, 1.0), 3), Color(0.2, 0.9, 0.5, 0.9))
	draw_rect(Rect2(0, meter_y + 4, w * clampf(right_level * 4.0, 0.0, 1.0), 3), Color(0.9, 0.4, 0.5, 0.9))
