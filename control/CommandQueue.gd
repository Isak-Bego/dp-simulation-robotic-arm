class_name CommandQueue
extends RefCounted

## Stores commands and runs them one at a time, in order (Command pattern,
## control layer). This is time-sequenced: a command is started, then the queue
## waits until that command reports `is_done()` (its motion has finished) before
## starting the next one. The caller drives it by calling `update()` once per
## frame, BEFORE advancing the domain (`ArmModel.advance`), so a command started
## this frame already moves this frame.
##
## Because commands are target-based, "waiting for motion to finish" needs no
## special machinery here: the joint/effector ease toward their targets during
## advance(), and `is_done()` just checks whether they have arrived.

signal command_started(command: Command)   # a command has just begun executing
signal command_finished(command: Command)  # a command's motion has completed

var _queue: Array[Command] = []
var _current: Command = null


func enqueue(command: Command) -> void:
	_queue.append(command)


## Number of commands still waiting to start (excludes the running one).
func pending() -> int:
	return _queue.size()


## True when nothing is running and nothing is waiting.
func is_idle() -> bool:
	return _current == null and _queue.is_empty()


## True while the running command is driving the given domain model. Lets the
## controller give a queued command priority over manual jogging on that model.
func is_driving(model: Object) -> bool:
	return _current != null and _current.drives(model)


func clear() -> void:
	_queue.clear()
	_current = null


## Drive the sequence one step. Call once per frame BEFORE ArmModel.advance():
## finish the current command if its goal is reached, then start the next.
func update() -> void:
	if _current != null:
		if _current.is_done():
			var finished := _current
			_current = null
			command_finished.emit(finished)
		else:
			return  # still running; do not start the next command yet

	if _current == null and not _queue.is_empty():
		_current = _queue.pop_front()
		_current.execute()
		command_started.emit(_current)
