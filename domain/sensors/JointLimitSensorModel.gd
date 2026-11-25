class_name JointLimitSensorModel
extends SensorModel

## Reports when a joint reaches one of its angular limits, and again when it
## leaves. Edge-triggered: it only fires on the transition, not continuously.
##
## It subscribes to the joint's `changed` signal, so it reacts automatically to
## any angle change - whether driven by a command or the UI - with no polling.

var _joint: RevoluteJointModel
var _was_at_limit: bool = false


func _init(joint: RevoluteJointModel) -> void:
	_joint = joint
	_joint.changed.connect(_evaluate)
	_evaluate()


func _evaluate() -> void:
	var at_max := is_equal_approx(_joint.current_angle_deg, _joint.max_angle_deg)
	var at_min := is_equal_approx(_joint.current_angle_deg, _joint.min_angle_deg)
	var at_limit := at_max or at_min

	if at_limit and not _was_at_limit:
		triggered.emit("%s at %s limit" % [_joint.name, "max" if at_max else "min"])
	elif not at_limit and _was_at_limit:
		triggered.emit("%s left limit" % _joint.name)

	_was_at_limit = at_limit
