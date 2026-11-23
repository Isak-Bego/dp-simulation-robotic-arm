class_name GuiGripper
extends RefCounted

## Builds the gripper toggle button.
##
## Pressing it submits a SetGripperCommand to the controller, so it flows through
## the same sequenced CommandQueue as every other action. The button's state is
## not its own: it OBSERVES the effector model, so it also follows a toggle that
## came from somewhere else (the Space key, a scripted command).
static func add_to(parent: Container, effector: EndEffector, controller: Node) -> void:
	var button := Button.new()
	button.toggle_mode = true
	# No keyboard focus: Space already toggles the gripper through the
	# controller, and a focused button would toggle it a second time.
	button.focus_mode = Control.FOCUS_NONE
	parent.add_child(button)

	button.toggled.connect(func(pressed: bool) -> void:
		controller.submit(SetGripperCommand.new(effector.get_model(), pressed))
	)

	# Only nodes are captured here (the view, not its model), so the model's
	# signal holds no reference back to the model.
	var sync := func() -> void:
		button.set_pressed_no_signal(effector.is_gripping())
		button.text = "Open gripper" if effector.is_gripping() else "Close gripper"
	sync.call()

	# A lambda is not disconnected automatically when the nodes it captured are
	# freed, and the model outlives the button, so disconnect explicitly.
	var model := effector.get_model()
	model.changed.connect(sync)
	button.tree_exiting.connect(func() -> void:
		if model.changed.is_connected(sync):
			model.changed.disconnect(sync)
	)
