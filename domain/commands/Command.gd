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


## True once the command's motion has completed. Instantaneous commands are done
## the moment they execute; motion commands override this to track their target.
func is_done() -> bool:
	return true


## Human-readable description for logging / the event log.
func describe() -> String:
	return "Command"
