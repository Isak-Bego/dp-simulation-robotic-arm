class_name CollisionSensorModel
extends SensorModel

## Reports when a joint is stopped by a collision, and again when it is free.
## Edge-triggered, like JointLimitSensorModel.

var _joint: WeakRef
var _was_blocked: bool = false


func _init(joint: RevoluteJointModel) -> void:
	_joint = weakref(joint)


func evaluate() -> void:
	var joint := _joint.get_ref() as RevoluteJointModel
	if joint == null:
		return
	if joint.blocked and not _was_blocked:
		triggered.emit("%s stopped: %s" % [joint.name, joint.blocked_reason])
	elif not joint.blocked and _was_blocked:
		triggered.emit("%s free again" % joint.name)
	_was_blocked = joint.blocked
