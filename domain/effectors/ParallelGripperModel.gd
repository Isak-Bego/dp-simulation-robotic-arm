class_name ParallelGripperModel
extends EffectorModel

## Scene-free state for a two-finger parallel gripper.
##
## `closure` is normalised: 0.0 = fully open, 1.0 = fully closed. How that maps
## to actual finger positions is a presentation concern and lives in the
## `ParallelGripper` view; this model only knows the closure value, the target
## it is moving toward, and how fast it closes (closure units per second).

var closure: float = 0.0
var target_closure: float = 0.0
var closing_speed: float = 1.5


func configure(speed: float) -> void:
	closing_speed = speed


## Partial closing (for example to hold a smaller object) goes through here.
func set_target_closure(value: float) -> void:
	target_closure = clampf(value, 0.0, 1.0)
	changed.emit()


func grip() -> void:
	set_target_closure(1.0)


func release() -> void:
	set_target_closure(0.0)


func is_gripping() -> bool:
	return not is_zero_approx(target_closure)


func is_moving() -> bool:
	return not is_equal_approx(closure, target_closure)


func advance(delta: float) -> void:
	var previous := closure
	closure = move_toward(closure, target_closure, closing_speed * delta)
	if not is_equal_approx(closure, previous):
		changed.emit()
