extends Node3D

## Control layer: turns input into Command objects and runs them through a
## CommandQueue, which is the single authority that mutates the domain models.
##
## Because the joint/effector *views* now observe their models and re-render on
## change, every action - keyboard here, or the UI's sliders and gripper button
## via submit() - flows through the same queue and the same models. This is the
## Command pattern driving the whole arm.

# Assigned in the scene. The yaw joint rotates left/right, the pitch joint up/down.
@export var yaw_joint_path: NodePath
@export var pitch_joint_path: NodePath

@onready var _yaw_joint: RobotJoint = get_node_or_null(yaw_joint_path) as RobotJoint
@onready var _pitch_joint: RobotJoint = get_node_or_null(pitch_joint_path) as RobotJoint

var _end_effector: EndEffector
var _arm: ArmModel
var _queue: CommandQueue = CommandQueue.new()


func _ready() -> void:
	_end_effector = RobotTree.find_end_effector(self)
	if _end_effector == null:
		push_warning("RobotController: no EndEffector found, gripper input is disabled.")

	# Scene-free aggregate of the arm, with a forward-kinematics strategy. It
	# references the same models the views render and the commands mutate.
	_arm = RobotTree.build_arm_model(self)
	_arm.set_kinematics(ForwardKinematics.new())


## Entry point the UI (and anything else) uses to hand a command to the queue.
func submit(command: Command) -> void:
	_queue.enqueue(command)


func _process(delta: float) -> void:
	_handle_input(delta)
	_queue.execute_all()


func _handle_input(delta: float) -> void:
	if _yaw_joint != null:
		var yaw := _yaw_joint.model()
		if Input.is_action_pressed("rotate_clockwise"):
			submit(RotateJointCommand.new(yaw, yaw.get_angle() + yaw.rotation_speed_deg * delta))
		if Input.is_action_pressed("rotate_counter_clockwise"):
			submit(RotateJointCommand.new(yaw, yaw.get_angle() - yaw.rotation_speed_deg * delta))

	if _pitch_joint != null:
		var pitch := _pitch_joint.model()
		if Input.is_action_pressed("rotate_up"):
			submit(RotateJointCommand.new(pitch, pitch.get_angle() + pitch.rotation_speed_deg * delta))
		if Input.is_action_pressed("rotate_down"):
			submit(RotateJointCommand.new(pitch, pitch.get_angle() - pitch.rotation_speed_deg * delta))

	if Input.is_action_just_pressed("toggle_gripper") and _end_effector != null:
		var gripper := _end_effector.get_model()
		submit(SetGripperCommand.new(gripper, not gripper.is_gripping()))
