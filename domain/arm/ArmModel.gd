class_name ArmModel
extends RefCounted

## Scene-free, AUTHORITATIVE aggregate of the whole arm (domain layer).
##
## It owns the ordered joints (base -> tip) and the effector, and is the single
## source of truth for the arm's state. The presentation views (`RobotJointView`,
## `ParallelGripperView`) do NOT own their models anymore: they bind to the model
## instances held here and simply render whatever these say. Control-layer
## commands mutate these same models. Because of that, the entire arm can be
## assembled and simulated without any scene (see tests/arm/test_arm_integration).
##
## Each joint carries its own `segment_offset`, so there is a single cohesive
## list instead of two index-aligned arrays that could drift apart.
##
## Sensors live on each joint and effector, not here — attaching them is the
## part's responsibility (`RevoluteJointModel` brings its own limit sensor).
## Observers walk `joint.sensors` / `effector.sensors`. The arm deliberately
## has no aggregate signal: relaying the parts' signals through lambdas would
## make the arm and its joints reference each other and never be freed.

var joints: Array[JointModel] = []
var effector: EffectorModel

## Offset of the tool tip from the last joint. It is a property of the arm's
## geometry, independent of whether an effector model is attached, so it is set
## on its own and `set_effector` never touches it.
var tip_offset: Vector3 = Vector3.ZERO

var _kinematics: KinematicsModel
var _collision_checker: CollisionCheckerModel

func add_joint(joint: JointModel, segment_offset: Vector3 = Vector3.ZERO) -> void:
	joint.segment_offset = segment_offset
	joints.append(joint)


func set_effector(value: EffectorModel) -> void:
	effector = value


func set_kinematics(value: KinematicsModel) -> void:
	_kinematics = value
	
func set_collision_checker(value: CollisionCheckerModel) -> void:
	_collision_checker = value


func joint_angles() -> Array[float]:
	var angles: Array[float] = []
	for joint in joints:
		if joint is RevoluteJointModel:
			angles.append((joint as RevoluteJointModel).get_angle())
	return angles


## Position/orientation of the end effector, delegated to the current kinematics
## strategy (forward kinematics today; another solver could be swapped in).
func end_effector_transform() -> Transform3D:
	assert(_kinematics != null, "ArmModel: no kinematics strategy set")
	return _kinematics.forward(self)


## Single domain step: ease every moving joint toward its target and advance the
## effector. One call per frame drives the whole simulation; the views re-render
## from the `changed` signals this produces.
func advance(delta: float) -> void:
	for joint in joints:
		if joint.is_moving():
			_advance_joint(joint, delta)
	if effector != null and effector.is_moving():
		effector.advance(delta)
		
## Move one joint one step, but take the step back if it makes the arm touch
## something. A pose that already touches may still move, so it can get free.
func _advance_joint(joint: JointModel, delta: float) -> void:
	var revolute := joint as RevoluteJointModel
	if _collision_checker == null or revolute == null:
		joint.advance(delta)
		return
	var already_touching := _collision_checker.is_blocked()
	var previous := revolute.get_angle()
	revolute.advance(delta)
	if not already_touching and _collision_checker.is_blocked():
		revolute.halt_at(previous, _collision_checker.describe_contact())
	else:
		revolute.clear_blocked()


## True when nothing is still moving (all joints and the effector are at target).
func is_settled() -> bool:
	for joint in joints:
		if joint.is_moving():
			return false
	return effector == null or not effector.is_moving()
