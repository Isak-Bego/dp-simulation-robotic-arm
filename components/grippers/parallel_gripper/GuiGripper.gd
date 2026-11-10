class_name GuiGripper
extends RefCounted

static func add_to(parent: Container, effector: EndEffector) -> void:
	var button := Button.new()
	button.toggle_mode = true
	button.button_pressed = effector.is_gripping()
	button.text = "Open gripper" if effector.is_gripping() else "Close gripper"

	button.toggled.connect(func(pressed: bool) -> void:
		if pressed:
			effector.grip()
		else:
			effector.release()
		button.text = "Open gripper" if pressed else "Close gripper"
	)

	parent.add_child(button)
