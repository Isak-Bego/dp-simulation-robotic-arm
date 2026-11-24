class_name RobotController
extends RefCounted

## Control layer: turns intent into changes on the ArmModel and runs the frame.
##
## It is scene-free. It is handed a finished ArmModel and from then on:
##   * accepts Commands (`submit`) and runs them through the sequenced
##     CommandQueue,
##   * applies live jogging (`jog`), except on a joint the running command is
##     driving (the queue has priority there), and
##   * steps the simulation once per frame (`update`).
##
## Whoever owns the frame loop and the input devices (the RobotScene, a test)
## calls these; the controller itself knows nothing about nodes or keys.

var _arm: ArmModel
var _queue: CommandQueue = CommandQueue.new()


func _init(arm: ArmModel) -> void:
	_arm = arm


## Hand a command to the queue. Every discrete action comes in through here.
func submit(command: Command) -> void:
	_queue.enqueue(command)


## The authoritative model, for reading (joints, sensors, end-effector transform).
func arm() -> ArmModel:
	return _arm


## Exposed so observers (e.g. the event log) can subscribe to its signals.
func queue() -> CommandQueue:
	return _queue


## Live jogging of one joint, called every frame while a key is held.
##
## A queued command has priority: while the running command is driving this
## joint, jogging it is ignored, so the command always reaches the angle it was
## asked for. Jogging resumes the moment that command finishes.
func jog(joint: RevoluteJoint, direction: float, delta: float) -> void:
	if is_zero_approx(direction) or _queue.is_driving(joint):
		return
	joint.jog(direction, delta)


## Discrete action: flip the gripper through the command queue.
func toggle_gripper() -> void:
	if _arm.effector != null:
		submit(SetGripperCommand.new(_arm.effector, not _arm.effector.is_gripping()))


## One frame. Call after this frame's input has been applied.
func update(delta: float) -> void:
	_queue.update()       # finish/start queued commands (sets targets)
	_arm.advance(delta)   # single domain step: ease everything toward its target
