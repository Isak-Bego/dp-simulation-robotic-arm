class_name RobotTree
extends RefCounted

## Shared read-only helpers for walking the robot scene tree.
##
## Both the control layer (RobotController) and the UI (JointAnglePanel) need to
## discover the joints and the end effector in the scene. Keeping that traversal
## in one place avoids two copies that can drift apart.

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
