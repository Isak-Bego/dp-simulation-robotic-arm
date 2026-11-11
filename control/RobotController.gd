extends Node3D

## Control layer: translates raw keyboard input into joint rotations and
## gripper actions.
##
## It holds no joint configuration (each RobotJoint configures itself from its
## own @export values) and references the joints it drives through exported
## NodePaths, so it no longer depends on the exact scene hierarchy. This narrow
## responsibility is also the natural seam for a future command queue: instead
## of calling the joints directly, _process() would enqueue Command objects.

# Assigned in the scene. The yaw joint rotates left/right, the pitch joint up/down.
@export var yaw_joint_path: NodePath
@export var pitch_joint_path: NodePath

@onready var _yaw_joint: RobotJoint = get_node_or_null(yaw_joint_path) as RobotJoint
@onready var _pitch_joint: RobotJoint = get_node_or_null(pitch_joint_path) as RobotJoint

var _end_effector: EndEffector


func _ready() -> void:
	_end_effector = RobotTree.find_end_effector(self)
	if _end_effector == null:
		push_warning("RobotController: no EndEffector found, gripper input is disabled.")


func _process(delta: float) -> void:
	if _yaw_joint != null:
		if Input.is_action_pressed("rotate_clockwise"):
			_yaw_joint.rotate_by(_yaw_joint.rotation_speed_deg * delta)
		if Input.is_action_pressed("rotate_counter_clockwise"):
			_yaw_joint.rotate_by(-_yaw_joint.rotation_speed_deg * delta)

	if _pitch_joint != null:
		if Input.is_action_pressed("rotate_up"):
			_pitch_joint.rotate_by(_pitch_joint.rotation_speed_deg * delta)
		if Input.is_action_pressed("rotate_down"):
			_pitch_joint.rotate_by(-_pitch_joint.rotation_speed_deg * delta)

	if Input.is_action_just_pressed("toggle_gripper") and _end_effector != null:
		if _end_effector.is_gripping():
			_end_effector.release()
		else:
			_end_effector.grip()
