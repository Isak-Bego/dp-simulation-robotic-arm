class_name ParallelGripper
extends EndEffector

## Presentation-layer view for a two-finger parallel gripper.
##
## All closure logic lives in the scene-free `ParallelGripperModel` (domain
## layer). This node is a pure view: it OBSERVES the model's `changed` signal
## and maps `closure` onto the two finger transforms. Whether the target is set
## by a command, the UI button or the keyboard, the view reacts the same way.
## It still ticks the model's animation forward in _process while it is moving.

@export var open_offset: float = 0.16     # finger distance from the centre when open
@export var closed_offset: float = 0.03   # finger distance from the centre when closed
@export var closing_speed: float = 1.5    # closure units per second (1.5 -> about 0.7 s)

var _model: ParallelGripperModel = ParallelGripperModel.new()

@onready var _finger_left: Node3D = $FingerLeft
@onready var _finger_right: Node3D = $FingerRight


func _ready() -> void:
	_model.configure(closing_speed)
	_model.changed.connect(_on_model_changed)
	_apply_closure()
	set_process(false)  # only runs while the fingers are moving


func grip() -> void:
	_model.grip()


func release() -> void:
	_model.release()


func is_gripping() -> bool:
	return _model.is_gripping()


func is_moving() -> bool:
	return _model.is_moving()


func get_model() -> EffectorModel:
	return _model


## Partial closing (for example to hold a smaller object) goes through here.
func set_target_closure(value: float) -> void:
	_model.set_target_closure(value)


# Re-render on any model change, and (re)start the animation loop if the model
# has been given a new target to move toward.
func _on_model_changed() -> void:
	_apply_closure()
	if _model.is_moving():
		set_process(true)


func _process(delta: float) -> void:
	_model.advance(delta)  # emits `changed` -> _on_model_changed -> _apply_closure

	if not _model.is_moving():
		set_process(false)
		finished_moving.emit()


func _apply_closure() -> void:
	var offset := lerpf(open_offset, closed_offset, _model.closure)
	_finger_left.position.x = -offset
	_finger_right.position.x = offset
