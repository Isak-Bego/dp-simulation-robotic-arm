class_name RotateJointCommand
extends Command

## Move a single joint to an absolute target angle. The command only sets the
## target; the joint eases toward it (capped by its speed) during advance(), and
## the command is done once the joint has arrived at THIS command's angle.

var _joint: RevoluteJoint
var _target_angle_deg: float


func _init(joint: RevoluteJoint, target_angle_deg: float) -> void:
	_joint = joint
	_target_angle_deg = target_angle_deg


func execute() -> void:
	_joint.set_target(_target_angle_deg)


## Done when the joint sits at the angle this command asked for (clamped to the
## joint's limits, exactly as the joint clamps it) - not merely when it stops.
func is_done() -> bool:
	var goal := clampf(_target_angle_deg, _joint.min_angle_deg, _joint.max_angle_deg)
	return is_equal_approx(_joint.current_angle_deg, goal)


func drives(model: Object) -> bool:
	return model == _joint


func describe() -> String:
	return "RotateJoint %s -> %.1f deg" % [_joint.name, _target_angle_deg]
