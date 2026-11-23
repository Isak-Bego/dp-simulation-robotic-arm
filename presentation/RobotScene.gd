class_name RobotScene
extends RefCounted

## Composition helper: walks the robot scene and builds the authoritative domain
## model from it, then binds each view to the model instance the arm now owns.
##
## This is where the dependency is inverted. The scene is treated as a *blueprint*
## (structure, geometry and per-joint configuration authored in the editor); the
## domain `ArmModel` becomes the single source of truth, and the views are pure
## renderers bound to it. After this runs, nothing in the scene "owns" state.

static func collect_joints(root: Node) -> Array[RobotJoint]:
	var joints: Array[RobotJoint] = []
	_collect_joints(root, joints)
	return joints


static func _collect_joints(node: Node, out: Array[RobotJoint]) -> void:
	if node == null:
		return
	for child in node.get_children():
		if child is RobotJoint:
			out.append(child)
		_collect_joints(child, out)


static func find_end_effector(root: Node) -> EndEffector:
	if root == null:
		return null
	for child in root.get_children():
		if child is EndEffector:
			return child
		var found := find_end_effector(child)
		if found != null:
			return found
	return null


## Build the authoritative ArmModel from the scene blueprint. Each joint view's
## editor configuration becomes a domain RevoluteJoint, its local position becomes
## that joint's segment offset, and the view is bound to the created model.
##
## The domain models the arm as ONE serial chain whose links are pure offsets.
## That only matches the scene if every joint is a direct child of the previous
## one (the first a direct child of `root`) and is not rotated at rest. Those
## assumptions are checked here and reported, because breaking them would make
## the kinematics silently disagree with what is drawn.
static func build_arm_model(root: Node) -> ArmModel:
	var arm := ArmModel.new()

	var parent: Node = root
	for view in collect_joints(root):
		_check_link(view, parent)
		var joint := RevoluteJoint.new()
		joint.name = String(view.name)
		joint.configure(
			view.rotation_axis,
			view.min_angle_deg,
			view.max_angle_deg,
			view.rotation_speed_deg,
			view.initial_angle_deg)
		arm.add_joint(joint, view.position)
		view.bind(joint)
		parent = view

	var effector_view := find_end_effector(root)
	if effector_view != null:
		_check_link(effector_view, parent)
		var effector_model := effector_view.create_model()
		arm.set_effector(effector_model)
		arm.tip_offset = effector_view.position
		effector_view.bind(effector_model)

	return arm


## The controller a UI node belongs to: the root of the scene file the node was
## saved in (its `owner`). Unlike `get_tree().current_scene`, this stays correct
## when the robot scene is instanced inside a larger scene.
##
## The UI talks to the controller through three methods only (duck-typed, so the
## presentation layer does not depend on the controller's type). If they are
## missing, that is a wiring mistake and is reported rather than worked around.
static func find_controller(ui_node: Node) -> Node:
	var controller := ui_node.owner
	if controller == null:
		push_error("RobotScene: '%s' has no owner, so it cannot find its controller." % ui_node.name)
		return null
	for method: String in ["submit", "queue", "sensors"]:
		if not controller.has_method(method):
			push_error("RobotScene: '%s' (owner of '%s') has no %s() method; it is not a robot controller." % [controller.name, ui_node.name, method])
			return null
	return controller


static func _check_link(view: Node3D, expected_parent: Node) -> void:
	if view.get_parent() != expected_parent:
		push_error("RobotScene: '%s' must be a direct child of '%s' (the arm is a single serial chain); kinematics will not match the scene." % [view.name, expected_parent.name])
	if not view.basis.is_equal_approx(Basis.IDENTITY):
		push_error("RobotScene: '%s' is rotated or scaled at rest; only its position is used as the link offset, so kinematics will not match the scene." % view.name)
