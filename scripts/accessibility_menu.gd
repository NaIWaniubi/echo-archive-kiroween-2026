extends CanvasLayer
##
## AccessibilityMenu — persistent audio and motion preferences.
##
## The game is audio-first, but listeners still need control over the mix and
## optional visual motion. Settings are stored locally and applied immediately.

signal settings_changed(settings: Dictionary)
signal restart_requested

var panel: PanelContainer
var master_slider: HSlider
var evidence_slider: HSlider
var ui_slider: HSlider
var reduce_motion: CheckButton
var settings: Dictionary = {
	"master_db": 0.0,
	"evidence_db": 0.0,
	"ui_db": 0.0,
	"reduce_motion": false,
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_settings()
	_build_ui()
	_apply_settings()
	hide()


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.02, 0.03, 0.04, 0.82)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 0)
	center.add_child(panel)

	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	panel.add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	margin.add_child(column)

	var title := Label.new()
	title.text = "无障碍与声音设置"
	title.add_theme_font_size_override("font_size", 24)
	column.add_child(title)

	var hint := Label.new()
	hint.text = "按 C 随时打开或关闭。设置自动保存在本机。"
	hint.add_theme_color_override("font_color", Color(0.65, 0.72, 0.78))
	column.add_child(hint)

	master_slider = _add_slider(column, "主音量", -40.0, 6.0, float(settings.master_db))
	evidence_slider = _add_slider(column, "线索与证据", -40.0, 12.0, float(settings.evidence_db))
	ui_slider = _add_slider(column, "界面提示音", -40.0, 6.0, float(settings.ui_db))
	for slider in [master_slider, evidence_slider, ui_slider]:
		slider.value_changed.connect(_on_slider_changed)

	reduce_motion = CheckButton.new()
	reduce_motion.text = "减少动态视觉（关闭声谱动画）"
	reduce_motion.button_pressed = bool(settings.reduce_motion)
	reduce_motion.toggled.connect(_on_reduce_motion_changed)
	column.add_child(reduce_motion)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(actions)

	var restart := Button.new()
	restart.text = "从第一关重新开始"
	restart.pressed.connect(_on_restart)
	actions.add_child(restart)

	var resume := Button.new()
	resume.text = "继续调查"
	resume.pressed.connect(close)
	actions.add_child(resume)
	resume.grab_focus()


func _add_slider(parent: VBoxContainer, label_text: String, minimum: float, maximum: float, value: float) -> HSlider:
	var label := Label.new()
	label.text = label_text
	parent.add_child(label)
	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = 1.0
	slider.value = value
	slider.custom_minimum_size = Vector2(0, 28)
	parent.add_child(slider)
	return slider


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("accessibility_menu"):
		if visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()


func open() -> void:
	show()
	get_tree().paused = true
	resume_grab_focus()
	_say("无障碍与声音设置。主音量、线索与证据、界面提示音。按 C 返回。")


func close() -> void:
	hide()
	get_tree().paused = false


func resume_grab_focus() -> void:
	for child in panel.find_children("*", "Button", true, false):
		if child.text == "继续调查":
			child.grab_focus()
			return


func _on_slider_changed(_value: float) -> void:
	settings.master_db = master_slider.value
	settings.evidence_db = evidence_slider.value
	settings.ui_db = ui_slider.value
	_apply_settings()
	_save_settings()


func _on_reduce_motion_changed(value: bool) -> void:
	settings.reduce_motion = value
	_apply_settings()
	_save_settings()


func _apply_settings() -> void:
	_set_bus_db("Master", float(settings.master_db))
	_set_bus_db("Evidence", float(settings.evidence_db))
	_set_bus_db("UI", float(settings.ui_db))
	settings_changed.emit(settings.duplicate())


func _set_bus_db(bus_name: String, value: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index >= 0:
		AudioServer.set_bus_volume_db(index, value)


func _on_restart() -> void:
	close()
	restart_requested.emit()


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load("user://echo-archive-settings.cfg") != OK:
		return
	for key in settings:
		if config.has_section_key("accessibility", key):
			settings[key] = config.get_value("accessibility", key)


func _save_settings() -> void:
	var config := ConfigFile.new()
	for key in settings:
		config.set_value("accessibility", key, settings[key])
	config.save("user://echo-archive-settings.cfg")


func _say(text: String) -> void:
	var voices := DisplayServer.tts_get_voices()
	if not voices.is_empty():
		DisplayServer.tts_speak(text, "")
