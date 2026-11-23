extends CanvasLayer

## UI overlay that lists every RobotJoint in the scene, shows its current angle
## live and lets you set each angle with a slider. It auto-discovers joints, so
## any joint added later appears automatically.
##
## It is fully OBSERVER-driven: each row subscribes to its joint model's
## `changed` signal and refreshes only when the model actually changes - there is
## no per-frame polling. Slider edits are turned into RotateJointCommands and
## submitted to the controller, so the UI is just another command producer.

# Where UI-created commands are sent (the controller / scene root). Talked to via
# a minimal submit() method so the UI takes no hard dependency on the controller.
var _sink: Object = null


func _ready() -> void:
	# Wait one frame so the controller has built the ArmModel and bound every
	# view to its model before we read angles/limits to build the sliders.
	await get_tree().process_frame

	_sink = get_tree().current_scene
	var joints := RobotScene.collect_joints(get_tree().current_scene)
	var effector := RobotScene.find_end_effector(get_tree().current_scene)
	_build_ui(joints, effector)


func _build_ui(joints: Array, effector: EndEffector) -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 0.0
	panel.anchor_top = 0.0
	panel.offset_left = 16.0
	panel.offset_top = 16.0
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "Joint Angles"
	title.add_theme_font_size_override("font_size", 18)
	vbox.add_child(title)

	if joints.is_empty():
		var empty := Label.new()
		empty.text = "No RobotJoint nodes found."
		vbox.add_child(empty)
		return

	for joint in joints:
		_add_joint_row(vbox, joint)

	# Extensibility: the effector contributes its own controls, so a new tool
	# type brings its UI with it and this panel needs no change.
	if effector != null:
		effector.build_controls(vbox, _sink)


func _add_joint_row(parent: VBoxContainer, joint: RobotJoint) -> void:
	var row_box := VBoxContainer.new()
	row_box.add_theme_constant_override("separation", 2)
	parent.add_child(row_box)

	# Header: joint name + current value.
	var header := HBoxContainer.new()
	row_box.add_child(header)

	var name_label := Label.new()
	name_label.text = String(joint.name)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(name_label)

	var value_label := Label.new()
	value_label.text = "%.1f°" % joint.get_angle()
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.custom_minimum_size = Vector2(60, 0)
	header.add_child(value_label)

	# Slider to set the angle.
	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(220, 0)
	slider.step = 0.1
	slider.min_value = joint.min_angle_deg
	slider.max_value = joint.max_angle_deg
	slider.set_value_no_signal(clampf(joint.get_angle(), slider.min_value, slider.max_value))
	row_box.add_child(slider)

	# While the user drags, don't let model updates fight the handle position.
	var dragging := [false]
	slider.drag_started.connect(func() -> void: dragging[0] = true)
	slider.drag_ended.connect(func(_value_changed: bool) -> void: dragging[0] = false)

	# Editing the slider produces a command (or, with no controller, a direct
	# target set) - the UI never mutates the angle itself.
	slider.value_changed.connect(func(new_value: float) -> void:
		if _sink != null and _sink.has_method("submit"):
			_sink.submit(RotateJointCommand.new(joint.model(), new_value))
		else:
			joint.model().set_target(new_value)
	)

	# Observer: refresh this row whenever its joint model changes.
	joint.model().changed.connect(func() -> void:
		var angle := joint.get_angle()
		value_label.text = "%.1f°" % angle
		if not dragging[0]:
			slider.set_value_no_signal(clampf(angle, slider.min_value, slider.max_value))
	)
