class_name ArmModel
extends RefCounted

## Scene-free aggregate of the whole arm (domain layer).
##
## Holds the ordered joint models (base -> tip), the per-joint segment offsets
## needed for kinematics, and the effector model. This is intended to become the
## single object the control layer (commands/queue) and the sensors talk to.
##
## STEP B SCAFFOLDING NOTE:
## Right now the presentation views still OWN and RENDER their own models. This
## aggregate references those same model instances, so reading angles, running
## kinematics and observing state through it is already live and correct.
## Driving the arm *through* this model (so a command mutates it and the views
## just re-render) is the remaining step: it only requires the views to observe
## their model instead of owning it. The seams below are built for that.

signal joints_changed

var joints: Array[JointModel] = []
var segment_offsets: Array[Vector3] = []  # offset of joint i relative to its parent
var effector: EffectorModel
var tip_offset: Vector3 = Vector3.ZERO    # offset of the effector relative to the last joint

var _kinematics: Kinematics


func add_joint(joint: JointModel, segment_offset: Vector3 = Vector3.ZERO) -> void:
	joints.append(joint)
	segment_offsets.append(segment_offset)
	joints_changed.emit()


func set_effector(value: EffectorModel, offset: Vector3 = Vector3.ZERO) -> void:
	effector = value
	tip_offset = offset


func set_kinematics(value: Kinematics) -> void:
	_kinematics = value


func joint_angles() -> Array[float]:
	var angles: Array[float] = []
	for joint in joints:
		angles.append(joint.get_angle())
	return angles


## Position/orientation of the end effector, delegated to the current kinematics
## strategy (forward kinematics today, an inverse solver could be added later).
func end_effector_transform() -> Transform3D:
	assert(_kinematics != null, "ArmModel: no kinematics strategy set")
	return _kinematics.forward(self)


## Advance time-based domain state (currently just the effector animation).
func advance(delta: float) -> void:
	if effector != null and effector.is_moving():
		effector.advance(delta)
