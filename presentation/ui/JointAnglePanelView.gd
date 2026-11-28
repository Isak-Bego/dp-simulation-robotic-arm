class_name JointAnglePanelView
extends CanvasLayer

## UI overlay that lists every RobotJointView in the scene, shows its current angle
## live and lets you set each angle with a slider. It auto-discovers joints, so
## any joint added later appears automatically. Below the joints it shows where
## the tool tip is, as computed by the arm's kinematics strategy, and — when the
## tip is a parallel gripper — an open/close button.
##
## It is fully OBSERVER-driven: each row, the tip readout and the gripper button
## subscribe to the models' `changed` signal and refresh only when a model
## actually changes — there is no per-frame polling. Slider edits and the
## gripper button are turned into commands and submitted to the controller, so
## the UI is just another command producer.
##
## A drag produces ONE command, when the handle is released. Submitting on every
## intermediate value would queue dozens of moves that then replay one by one.
##
## The controls take no keyboard focus, so key presses never fight the sliders.

# The controller this panel belongs to. Commands are handed to its submit().
var _controller: RobotController = null


func _ready() -> void:
	# Wait one frame so the robot scene has built the ArmModel and bound every
	# view to its model before we read angles/limits to build the sliders.
	await get_tree().process_frame

	_controller = RobotSceneView.find_controller(self)
	if _controller == null:
		return
	# The views live in the robot scene this panel was saved in (its owner).
	var joints := RobotSceneView.collect_joints(owner)
	var effector := RobotSceneView.find_end_effector(owner)
	_build_ui(joints, effector)


func _build_ui(joints: Array, effector: EndEffectorView) -> void:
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
		empty.text = "No RobotJointView nodes found."
		vbox.add_child(empty)
		return

	for joint in joints:
		if joint is RevoluteJointView:
			_add_joint_row(vbox, joint)

	_add_tip_readout(vbox, joints)

	# Same rule as joint rows: the panel knows the concrete tool kinds it can
	# drive and builds their HUD here. The 3D effector view only renders.
	if effector is ParallelGripperView:
		_add_gripper_controls(vbox, effector.get_model() as ParallelGripperModel)


## Where the tool tip is, in the robot's own space. The panel does not compute
## it: it asks the arm, which delegates to its kinematics strategy. The tip
## moves whenever any joint does, so the readout observes all of them.
func _add_tip_readout(parent: VBoxContainer, joints: Array) -> void:
	var label := Label.new()
	parent.add_child(label)
	for joint: RobotJointView in joints:
		joint.get_model().changed.connect(_refresh_tip.bind(label))
	_refresh_tip(label)


func _refresh_tip(label: Label) -> void:
	var tip := _controller.arm().end_effector_transform().origin
	label.text = "Tip position: (%.2f, %.2f, %.2f)" % [tip.x, tip.y, tip.z]


func _add_joint_row(parent: VBoxContainer, joint: RevoluteJointView) -> void:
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

	var value_edit := LineEdit.new()
	value_edit.text = "%.1f" % joint.get_angle()
	value_edit.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_edit.custom_minimum_size = Vector2(90, 0)
	value_edit.select_all_on_focus = true
	header.add_child(value_edit)

	var degree_label := Label.new()
	degree_label.text = "°"
	header.add_child(degree_label)

	# Slider to set the angle. Its range comes from the MODEL, which holds the
	# limits actually enforced (the view's exported values are only the request).
	var model := joint.model()
	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(500, 0)
	slider.step = 0.1
	slider.min_value = model.min_angle_deg
	slider.max_value = model.max_angle_deg
	slider.focus_mode = Control.FOCUS_NONE
	slider.scrollable = false
	slider.set_value_no_signal(model.get_angle())
	row_box.add_child(slider)

	# While the user drags, the handle and label show the angle being chosen and
	# model updates must not fight them. `dragging` is a one-element array so the
	# closures below share one mutable flag.
	var dragging := [false]
	slider.drag_started.connect(func() -> void: dragging[0] = true)

	slider.value_changed.connect(func(new_value: float) -> void:
		if dragging[0]:
			value_edit.text = "-> %.1f°" % new_value
		else:
			_controller.submit(RotateJointCommandModel.new(model, new_value))
	)

	# Releasing the handle commits the drag as a single command. The row then
	# goes back to showing the joint's real angle as it moves to the target.
	slider.drag_ended.connect(func(value_changed: bool) -> void:
		dragging[0] = false
		if value_changed:
			_controller.submit(RotateJointCommandModel.new(model, slider.value))
		_refresh_row(joint, value_edit, slider, dragging)
	)
	
	# Typing an angle and pressing Enter submits the same command as the slider.
	value_edit.text_submitted.connect(func(text: String) -> void:
		var cleaned := text.replace("°", "").strip_edges()
		if cleaned.is_valid_float():
			_controller.submit(RotateJointCommandModel.new(model, cleaned.to_float()))
		value_edit.release_focus()
		_refresh_row(joint, value_edit, slider, dragging)
	)
	value_edit.focus_exited.connect(func() -> void:
		_refresh_row(joint, value_edit, slider, dragging)
	)

	# Observer: refresh this row whenever its joint model changes. Connected as
	# a method of this panel (not a lambda) so Godot drops the connection when
	# the panel is freed, even though the model lives on. Only nodes are bound,
	# never the model itself, so the model's signal holds no reference back to it.
	model.changed.connect(_refresh_row.bind(joint, value_edit, slider, dragging))


func _refresh_row(joint: RevoluteJointView, value_edit: LineEdit, slider: HSlider, dragging: Array) -> void:
	if dragging[0] or value_edit.has_focus():
		return
	value_edit.text = "%.1f" % joint.get_angle()
	slider.set_value_no_signal(joint.get_angle())


## Open/close toggle for a parallel gripper. Pressing it submits a
## SetGripperCommandModel so it flows through the same CommandQueue as every
## other action. The button OBSERVES the model, so it also follows a toggle that
## came from somewhere else (keyboard, a scripted command).
##
## Below the button, a slider sets any closure between open (0) and closed (1)
## through SetGripperClosureCommandModel.
func _add_gripper_controls(parent: Container, model: ParallelGripperModel) -> void:
	var button := Button.new()
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	parent.add_child(button)

	button.toggled.connect(func(pressed: bool) -> void:
		_controller.submit(SetGripperCommandModel.new(model, pressed))
	)

	# Connected as a method of this panel (not a lambda that captures the model),
	# so Godot drops the connection when the panel is freed.
	model.changed.connect(_sync_gripper_button.bind(button))
	_sync_gripper_button(button)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.custom_minimum_size = Vector2(220, 0)
	slider.focus_mode = Control.FOCUS_NONE
	slider.scrollable = false
	slider.set_value_no_signal(model.closure)
	parent.add_child(slider)

	var dragging := [false]
	slider.drag_started.connect(func() -> void: dragging[0] = true)
	slider.drag_ended.connect(func(value_changed: bool) -> void:
		dragging[0] = false
		if value_changed:
			_controller.submit(SetGripperClosureCommandModel.new(model, slider.value))
	)
	model.changed.connect(_sync_gripper_slider.bind(slider, dragging))


func _sync_gripper_button(button: Button) -> void:
	var gripping := _controller.arm().effector != null and _controller.arm().effector.is_gripping()
	button.set_pressed_no_signal(gripping)
	button.text = "Open gripper" if gripping else "Close gripper"


func _sync_gripper_slider(slider: HSlider, dragging: Array) -> void:
	if dragging[0]:
		return
	var gripper := _controller.arm().effector as ParallelGripperModel
	if gripper != null:
		slider.set_value_no_signal(gripper.closure)
