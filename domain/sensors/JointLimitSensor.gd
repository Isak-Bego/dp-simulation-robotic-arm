class_name JointLimitSensor
extends Sensor

## Emits when a joint reaches one of its angular limits, and again when it
## leaves. Edge-triggered: it only fires on the transition, not continuously.
##
## It subscribes to the joint's `changed` signal, so it reacts automatically to
## any angle change - whether driven by a command, the UI or the keyboard - with
## no polling.

signal limit_reached(at_max: bool)
signal limit_left

var _joint: RevoluteJoint
var _was_at_limit: bool = false


func _init(joint: RevoluteJoint) -> void:
	_joint = joint
	_joint.changed.connect(_evaluate)
	_evaluate()


## The joint this sensor watches, so listeners can say which joint an event is about.
func joint() -> RevoluteJoint:
	return _joint


func _evaluate() -> void:
	var at_max := is_equal_approx(_joint.current_angle_deg, _joint.max_angle_deg)
	var at_min := is_equal_approx(_joint.current_angle_deg, _joint.min_angle_deg)
	var at_limit := at_max or at_min

	if at_limit and not _was_at_limit:
		limit_reached.emit(at_max)
	elif not at_limit and _was_at_limit:
		limit_left.emit()

	_was_at_limit = at_limit
