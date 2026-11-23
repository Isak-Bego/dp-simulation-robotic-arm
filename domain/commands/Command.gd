@abstract
class_name Command
extends RefCounted

## Encapsulates one arm operation so it can be created now and executed later,
## independently of the UI that created it (Command pattern). The control layer's
## CommandQueue stores and runs these in order.
##
## Commands are target-based: execute() sets a goal (a joint target angle, a
## gripper open/closed target) and returns immediately. The motion itself plays
## out over several frames via the domain `advance()` step. `is_done()` lets the
## queue tell when the motion has finished so it can start the next command.

@abstract func execute() -> void


## True once the command's own goal has been reached. Instantaneous commands are
## done the moment they execute; motion commands override this and compare the
## model against the goal THEY set, so "done" never means merely "stopped".
func is_done() -> bool:
	return true


## Whether this command is driving the given domain model (a joint, the
## effector). While a command is running, it owns the models it drives: the
## controller uses this to keep manual jogging from overwriting its target.
func drives(_model: Object) -> bool:
	return false


## Human-readable description for logging / the event log.
func describe() -> String:
	return "Command"
