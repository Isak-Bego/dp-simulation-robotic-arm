extends CanvasLayer

## UI overlay that lists every RobotJoint found in the scene, shows its
## current angle live, and lets you set each angle with a slider.
## It auto-discovers joints, so any joint you add later appears automatically.


# Per-joint UI state, so _process can refresh the labels/sliders.
var _rows: Array = []


func _ready() -> void:
	# Wait one frame so RobotController._ready() has run and configured each
	# joint's limits. Child nodes run _ready() before their parent, so without
	# this the joints would still report their default -90..90 range.
	await get_tree().process_frame

	var joints: Array = []
	_collect_joints(get_tree().current_scene, joints)
	var effector := _find_end_effector(get_tree().current_scene)

	_build_ui(joints, effector)


func _process(_delta: float) -> void:
	# Keep the UI in sync with keyboard-driven rotation (or any other source).
	for row in _rows:
		var joint: RobotJoint = row.joint
		var angle := joint.get_angle()
		row.slider.set_value_no_signal(clampf(angle, row.slider.min_value, row.slider.max_value))
		row.value_label.text = "%.1f°" % angle


func _collect_joints(node: Node, out: Array) -> void:
	if node == null:
		return
	for child in node.get_children():
		if child is RobotJoint:
			out.append(child)
		_collect_joints(child, out)

func _find_end_effector(node: Node) -> EndEffector:
	for child in node.get_children():
		if child is EndEffector:
			return child
		var found := _find_end_effector(child)
		if found != null:
			return found
	return null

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
	
	if effector != null:
		GuiGripper.add_to(vbox, effector)


func _add_joint_row(parent: VBoxContainer, joint: RobotJoint) -> void:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	parent.add_child(row)

	# Header: joint name + current value.
	var header := HBoxContainer.new()
	row.add_child(header)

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
	slider.value_changed.connect(func(new_value: float) -> void:
		joint.set_angle(new_value)
	)
	row.add_child(slider)

	_rows.append({
		"joint": joint,
		"slider": slider,
		"value_label": value_label,
	})
