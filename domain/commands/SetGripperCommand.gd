class_name SetGripperCommand
extends Command

## Open or close the effector.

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


func describe() -> String:
	return "SetGripper closed=%s" % _closed
