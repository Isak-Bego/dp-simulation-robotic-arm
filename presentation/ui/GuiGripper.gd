class_name GuiGripper
extends RefCounted

## Builds the gripper toggle button. When a command sink is provided (the
## controller), the button submits a SetGripperCommand so it flows through the
## same sequenced CommandQueue as every other action; otherwise it falls back to
## driving the effector's model directly.
static func add_to(parent: Container, effector: EndEffector, sink: Object = null) -> void:
	var button := Button.new()
	button.toggle_mode = true
	button.button_pressed = effector.is_gripping()
	button.text = "Open gripper" if effector.is_gripping() else "Close gripper"

	button.toggled.connect(func(pressed: bool) -> void:
		if sink != null and sink.has_method("submit"):
			sink.submit(SetGripperCommand.new(effector.get_model(), pressed))
		elif pressed:
			effector.get_model().grip()
		else:
			effector.get_model().release()
		button.text = "Open gripper" if pressed else "Close gripper"
	)

	parent.add_child(button)
