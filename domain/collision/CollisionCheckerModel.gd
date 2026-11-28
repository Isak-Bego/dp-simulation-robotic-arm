@abstract
class_name CollisionCheckerModel
extends RefCounted

## Strategy / port: answers "does the arm, in its current pose, touch something
## it must not touch?". The domain only asks; HOW it is answered (Godot physics,
## simple geometry, a fake in tests) is up to the implementation.

@abstract func is_blocked() -> bool


## Human-readable description of the last contact found (for the event log).
func describe_contact() -> String:
	return "collision"
