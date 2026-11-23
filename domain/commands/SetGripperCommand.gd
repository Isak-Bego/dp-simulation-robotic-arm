class_name SetGripperCommand
extends Command

## Open or close the effector. Sets the target closure and is done once the
## effector has finished moving to it.

var _effector: EffectorModel
var _closed: bool


func _init(effector: EffectorModel, closed: bool) -> void:
	_effector = effector
	_closed = closed


func execute() -> void:
	if _closed:
		_effector.grip()
	else:
		_effector.release()


func is_done() -> bool:
	return not _effector.is_moving()


func describe() -> String:
	return "SetGripper closed=%s" % _closed
