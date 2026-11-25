class_name SetGripperCommandModel
extends CommandModel

## Open or close the effector. Sets the target and is done once the effector has
## finished moving into the state THIS command asked for.

var _effector: EffectorModel
var _closed: bool


func _init(effector: EffectorModel, closed: bool) -> void:
	_effector = effector
	_closed = closed


func start() -> void:
	if _closed:
		_effector.grip()
	else:
		_effector.release()


func is_done() -> bool:
	return _effector.is_gripping() == _closed and not _effector.is_moving()


func drives(model: Object) -> bool:
	return model == _effector


func describe() -> String:
	return "SetGripper closed=%s" % _closed
