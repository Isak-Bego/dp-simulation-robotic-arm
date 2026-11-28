class_name RotateJointCommandModel
extends CommandModel

## Move a single joint to an absolute target angle. The command only sets the
## target; the joint eases toward it (capped by its speed) during advance(), and
## the command is done once the joint has arrived at THIS command's angle.

var _joint: RevoluteJointModel
var _target_angle_deg: float


func _init(joint: RevoluteJointModel, target_angle_deg: float) -> void:
	_joint = joint
	_target_angle_deg = target_angle_deg


func start() -> void:
	_joint.set_target(_target_angle_deg)


## Done when the joint sits at the angle this command asked for - not merely
## when it stops. The joint answers that itself, so an angle beyond a limit
## counts as reached at the limit, the same way the joint clamps the target.
func is_done() -> bool:
	# Done when the joint arrived, or when a collision stopped it short of the target.
	return _joint.is_at(_target_angle_deg) or (_joint.blocked and not _joint.is_moving())


func drives(model: Object) -> bool:
	return model == _joint


func describe() -> String:
	return "RotateJoint %s -> %.1f deg" % [_joint.name, _target_angle_deg]
