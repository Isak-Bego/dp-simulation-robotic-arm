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
static func build_arm_model(root: Node) -> ArmModel:
	var arm := ArmModel.new()

	for view in collect_joints(root):
		var joint := RevoluteJoint.new()
		joint.configure(
			view.rotation_axis,
			view.min_angle_deg,
			view.max_angle_deg,
			view.rotation_speed_deg,
			view.initial_angle_deg)
		arm.add_joint(joint, view.position)
		view.bind(joint)

	var effector_view := find_end_effector(root)
	if effector_view != null:
		var effector_model := effector_view.create_model()
		arm.set_effector(effector_model, effector_view.position)
		effector_view.bind(effector_model)

	return arm
