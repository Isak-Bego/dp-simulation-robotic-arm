class_name RotateJointCommand
extends Command

## Move a single joint to an absolute target angle.

var _joint: JointModel
var _target_angle_deg: float


func _init(joint: JointModel, target_angle_deg: float) -> void:
	_joint = joint
	_target_angle_deg = target_angle_deg


func execute() -> void:
	_joint.set_angle(_target_angle_deg)


func describe() -> String:
	return "RotateJoint -> %.1f deg" % _target_angle_deg
