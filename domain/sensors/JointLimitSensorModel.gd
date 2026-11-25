class_name JointLimitSensorModel
extends SensorModel

## Reports when a joint reaches one of its angular limits, and again when it
## leaves. Edge-triggered: it only fires on the transition, not continuously.
##
## Attached by `RevoluteJointModel` itself; the joint calls `evaluate()` on
## every state change. The joint is held via WeakRef so the joint can own this
## sensor without a RefCounted cycle.

var _joint: WeakRef
var _was_at_limit: bool = false


func _init(joint: RevoluteJointModel) -> void:
	_joint = weakref(joint)


func evaluate() -> void:
	var joint := _joint.get_ref() as RevoluteJointModel
	if joint == null:
		return

	var at_max := is_equal_approx(joint.current_angle_deg, joint.max_angle_deg)
	var at_min := is_equal_approx(joint.current_angle_deg, joint.min_angle_deg)
	var at_limit := at_max or at_min

	if at_limit and not _was_at_limit:
		triggered.emit("%s at %s limit" % [joint.name, "max" if at_max else "min"])
	elif not at_limit and _was_at_limit:
		triggered.emit("%s left limit" % joint.name)

	_was_at_limit = at_limit
