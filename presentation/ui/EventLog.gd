extends CanvasLayer

## Presentation-layer event log. It OBSERVES domain and control events and prints
## them, demonstrating the push model end-to-end: it subscribes to each joint's
## JointLimitSensor (Observer) and to the CommandQueue's start/finish signals,
## and never polls anything. New sensors or command types show up here with no
## change to this script, as long as they describe themselves.

const MAX_LINES := 8

var _lines: Array[String] = []
var _label: Label


func _ready() -> void:
	# Wait one frame so the controller has created the queue and the sensors.
	await get_tree().process_frame
	_build_ui()
	_connect_sources(get_tree().current_scene)


func _connect_sources(controller: Object) -> void:
	if controller == null:
		return

	if controller.has_method("queue"):
		var command_queue: CommandQueue = controller.queue()
		command_queue.command_started.connect(func(command: Command) -> void:
			_log("> " + command.describe()))
		command_queue.command_finished.connect(func(command: Command) -> void:
			_log("  done: " + command.describe()))

	if controller.has_method("sensors"):
		for sensor in controller.sensors():
			sensor.limit_reached.connect(func(at_max: bool) -> void:
				_log("! joint at %s limit" % ("max" if at_max else "min")))
			sensor.limit_left.connect(func() -> void:
				_log("  joint left limit"))


func _log(text: String) -> void:
	_lines.append(text)
	while _lines.size() > MAX_LINES:
		_lines.pop_front()
	if _label != null:
		_label.text = "\n".join(_lines)


func _build_ui() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.0
	panel.offset_left = -300.0
	panel.offset_right = -16.0
	panel.offset_top = 16.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "Event Log"
	title.add_theme_font_size_override("font_size", 18)
	vbox.add_child(title)

	_label = Label.new()
	_label.text = "(waiting for events)"
	_label.custom_minimum_size = Vector2(260, 0)
	vbox.add_child(_label)
