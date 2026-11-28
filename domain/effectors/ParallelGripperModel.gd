class_name ParallelGripperModel
extends EffectorModel

## Scene-free state for a two-finger parallel gripper.
##
## `closure` is normalised: 0.0 = fully open, 1.0 = fully closed. How that maps
## to actual finger positions is a presentation concern and lives in the
## `ParallelGripperView` view; this model only knows the closure value, the target
## it is moving toward, and how fast it closes (closure units per second).

const DEFAULT_CLOSING_SPEED := 1.5

var closure: float = 0.0
var target_closure: float = 0.0
var closing_speed: float = DEFAULT_CLOSING_SPEED


## A non-positive speed would leave the gripper unable to reach its target and
## stall the command queue, so it is reported and replaced by the default.
func configure(speed: float) -> void:
	if speed <= 0.0:
		push_error("ParallelGripperModel: closing speed must be positive (got %.2f); using %.2f." % [speed, DEFAULT_CLOSING_SPEED])
		speed = DEFAULT_CLOSING_SPEED
	closing_speed = speed


## Partial closing (for example to hold a smaller object) goes through here.
func set_target_closure(value: float) -> void:
	var clamped := clampf(value, 0.0, 1.0)
	if is_equal_approx(clamped, target_closure):
		return
	target_closure = clamped
	_notify_changed()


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
		_notify_changed()

## Stop where the gripper is now (e.g. the fingers met an object).
func hold() -> void:
	set_target_closure(closure)
