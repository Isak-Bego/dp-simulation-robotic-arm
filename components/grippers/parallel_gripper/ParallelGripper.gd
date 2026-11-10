class_name ParallelGripper
extends EndEffector

## Two flat fingers that slide towards each other along the local X axis.
## closure: 0.0 = fully open, 1.0 = fully closed.

@export var open_offset: float = 0.16     # finger distance from the centre when open
@export var closed_offset: float = 0.03   # finger distance from the centre when closed
@export var closing_speed: float = 1.5    # closure units per second (1.5 -> about 0.7 s)

var closure: float = 0.0
var target_closure: float = 0.0

@onready var _finger_left: Node3D = $FingerLeft
@onready var _finger_right: Node3D = $FingerRight


func _ready() -> void:
	_apply_closure()
	set_process(false)  # only runs while the fingers are moving


func grip() -> void:
	set_target_closure(1.0)


func release() -> void:
	set_target_closure(0.0)


func is_gripping() -> bool:
	return not is_zero_approx(target_closure)


func is_moving() -> bool:
	return not is_equal_approx(closure, target_closure)


## Partial closing (for example to hold a smaller object) goes through here.
func set_target_closure(value: float) -> void:
	target_closure = clampf(value, 0.0, 1.0)

	if is_moving():
		set_process(true)
	else:
		finished_moving.emit()


func _process(delta: float) -> void:
	
	closure = move_toward(closure, target_closure, closing_speed * delta)
	_apply_closure()

	if not is_moving():
		set_process(false)
		finished_moving.emit()
		print("Gripper closed = ", is_gripping())


func _apply_closure() -> void:
	var offset := lerpf(open_offset, closed_offset, closure)
	_finger_left.position.x = -offset
	_finger_right.position.x = offset
