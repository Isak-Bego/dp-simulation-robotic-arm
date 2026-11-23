extends Node3D

## Control layer + composition root.
##
## On ready it builds the AUTHORITATIVE ArmModel from the scene blueprint (via
## RobotScene), binding every view to the model instance the arm now owns, and
## creates one JointLimitSensor per joint. From then on it:
##   * turns discrete actions (slider set-angle, gripper toggle) into Commands
##     that run through the sequenced CommandQueue, and
##   * does live keyboard "jogging" by setting joint targets directly, except on
##     a joint the running command is driving (the queue has priority there).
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


## The authoritative model, for reading (joint angles, end-effector transform).
func arm() -> ArmModel:
	return _arm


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
	_jog(_yaw_joint, Input.get_axis("rotate_counter_clockwise", "rotate_clockwise"), delta)
	_jog(_pitch_joint, Input.get_axis("rotate_down", "rotate_up"), delta)

	# Discrete action: route the gripper toggle through the command queue.
	if Input.is_action_just_pressed("toggle_gripper") and _effector_model != null:
		submit(SetGripperCommand.new(_effector_model, not _effector_model.is_gripping()))


## Live jogging: nudge the joint's target each frame. Because this runs before
## advance(), the joint keeps up in lockstep and stops when the key is released.
##
## A queued command has priority: while the running command is driving this
## joint, jogging it is ignored, so the command always reaches the angle it was
## asked for. Jogging resumes the moment that command finishes.
func _jog(view: RobotJoint, direction: float, delta: float) -> void:
	if view == null or is_zero_approx(direction):
		return
	var joint := view.model()
	if _queue.is_driving(joint):
		return
	joint.set_target(joint.target_angle_deg + direction * joint.rotation_speed_deg * delta)
