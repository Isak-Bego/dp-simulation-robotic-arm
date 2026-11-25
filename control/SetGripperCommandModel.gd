class_name SetGripperClosureCommandModel
extends CommandModel

## Move a parallel gripper to a given closure (0.0 = fully open, 1.0 = fully
## closed). Unlike SetGripperCommandModel, which only knows "open" and "closed",
## this one takes any value in between, so it can drive a slider or a script.
##
## Target-based, like the joint command: start() sets the goal and returns; the
## command is done once the gripper has reached THIS command's closure.

var _gripper: ParallelGripperModel
var _closure: float


func _init(gripper: ParallelGripperModel, closure: float) -> void:
	_gripper = gripper
	_closure = clampf(closure, 0.0, 1.0)


func start() -> void:
	_gripper.set_target_closure(_closure)


func is_done() -> bool:
	return is_equal_approx(_gripper.target_closure, _closure) and not _gripper.is_moving()


func drives(model: Object) -> bool:
	return model == _gripper


func describe() -> String:
	return "SetGripperClosure %.2f" % _closure
