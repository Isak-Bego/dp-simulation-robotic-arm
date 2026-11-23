extends Node3D

## Control layer + composition root.
##
## On ready it builds the AUTHORITATIVE ArmModel from the scene blueprint (via
## RobotScene), binding every view to the model instance the arm now owns, and
## creates one JointLimitSensor per joint. From then on it:
##   * turns discrete actions (slider set-angle, gripper toggle) into Commands
##     that run through the sequenced CommandQueue, and
##   * does live keyboard "jogging" by setting joint targets directly.
## Every frame it ticks the queue and then advances the domain once; the views
## re-render from the models' `changed` signals.

# Assigned in the scene. The yaw joint jogs left/right, the pitch joint up/down.
@export var yaw_joint_path: NodePath
@export var pitch_joint_path: NodePath

@onready var _yaw_joint: RobotJoint = get_node_or_null(yaw_joint_path) as RobotJoint
@onready var _pitch_joint: RobotJoint = get_node_or_null(pitch_joint_path) as RobotJoint

var _arm: ArmModel
var _effector_model: EffectorModel
var _queue: CommandQueue = CommandQueue.new()
var _sensors: Array[JointLimitSensor] = []


func _ready() -> void:
	# Build the authoritative arm from the scene and bind the views to it.
	_arm = RobotScene.build_arm_model(self)
	_arm.set_kinematics(ForwardKinematics.new())
	_effector_model = _arm.effector
	if _effector_model == null:
		push_warning("RobotController: no EndEffector found, gripper input is disabled.")

	# Observer: one limit sensor per joint. Listeners (the event log) subscribe
	# to these; the controller itself does not need to know who is listening.
	for joint in _arm.joints:
		_sensors.append(JointLimitSensor.new(joint))


## Entry point the UI uses to hand a command to the queue.
func submit(command: Command) -> void:
	_queue.enqueue(command)


## Exposed so presentation-layer observers (e.g. the event log) can subscribe.
func queue() -> CommandQueue:
	return _queue


func sensors() -> Array[JointLimitSensor]:
	return _sensors


func _process(delta: float) -> void:
	_handle_input(delta)
	_queue.update()       # start/finish queued commands (sets targets)
	_arm.advance(delta)   # single domain step: ease everything toward its target


func _handle_input(delta: float) -> void:
	# Live jogging: nudge the joint's target each frame. Because this runs before
	# advance(), the joint keeps up in lockstep and stops when the key is released.
	if _yaw_joint != null:
		var yaw := _yaw_joint.model()
		if Input.is_action_pressed("rotate_clockwise"):
			yaw.set_target(yaw.target_angle_deg + yaw.rotation_speed_deg * delta)
		if Input.is_action_pressed("rotate_counter_clockwise"):
			yaw.set_target(yaw.target_angle_deg - yaw.rotation_speed_deg * delta)

	if _pitch_joint != null:
		var pitch := _pitch_joint.model()
		if Input.is_action_pressed("rotate_up"):
			pitch.set_target(pitch.target_angle_deg + pitch.rotation_speed_deg * delta)
		if Input.is_action_pressed("rotate_down"):
			pitch.set_target(pitch.target_angle_deg - pitch.rotation_speed_deg * delta)

	# Discrete action: route the gripper toggle through the command queue.
	if Input.is_action_just_pressed("toggle_gripper") and _effector_model != null:
		submit(SetGripperCommand.new(_effector_model, not _effector_model.is_gripping()))
