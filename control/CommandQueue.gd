class_name CommandQueue
extends RefCounted

## Stores commands and executes them in order (Command pattern, control layer).
##
## For now execute_next()/execute_all() run synchronously. Time-sequenced
## execution that waits for each command's motion to finish (via the effector's
## finished_moving signal or a joint reaching its target) is a later refinement
## that would live here, leaving the command and UI code untouched.

signal command_executed(command: Command)

var _queue: Array[Command] = []


func enqueue(command: Command) -> void:
	_queue.append(command)


func size() -> int:
	return _queue.size()


func is_empty() -> bool:
	return _queue.is_empty()


func clear() -> void:
	_queue.clear()


## Execute and remove the next command. Returns false if the queue was empty.
func execute_next() -> bool:
	if _queue.is_empty():
		return false
	var command: Command = _queue.pop_front()
	command.execute()
	command_executed.emit(command)
	return true


func execute_all() -> void:
	while execute_next():
		pass
