@abstract
class_name Command
extends RefCounted

## Encapsulates one arm operation so it can be created now and executed later,
## independently of the UI that created it (Command pattern). The control layer's
## CommandQueue stores and runs these in order.

@abstract func execute() -> void


## Human-readable description for logging / the future event log.
func describe() -> String:
	return "Command"
