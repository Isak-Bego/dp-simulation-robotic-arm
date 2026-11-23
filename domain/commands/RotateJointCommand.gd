class_name RotateJointCommand
extends Command

## Move a single joint to an absolute target angle. The command only sets the
## target; the joint eases toward it (capped by its speed) during advance(), and
## the command is done once the joint reaches the target.

var _joint: RevoluteJoint
var _target_angle_deg: float


func _init(joint: RevoluteJoint, target_angle_deg: float) -> void:
	_joint = joint
	_target_angle_deg = target_angle_deg


func execute() -> void:
	_joint.set_target(_target_angle_deg)


func is_done() -> bool:
	return not _joint.is_moving()


func describe() -> String:
	return "RotateJoint -> %.1f deg" % _target_angle_deg
