class_name ParallelGripper
extends EndEffector

## Presentation-layer view for a two-finger parallel gripper.
##
## All closure logic lives in the scene-free `ParallelGripperModel` (domain
## layer). This node owns no state: it creates the model from its editor config,
## the ArmModel takes ownership, and this view OBSERVES the model's `changed`
## signal and maps `closure` onto the two finger transforms. The model is ticked
## by the single domain advance() step, so this view has no per-frame logic.

@export var open_offset: float = 0.16     # finger distance from the centre when open
@export var closed_offset: float = 0.03   # finger distance from the centre when closed
@export var closing_speed: float = 1.5    # closure units per second (1.5 -> about 0.7 s)

var _model: ParallelGripperModel

@onready var _finger_left: Node3D = $FingerLeft
@onready var _finger_right: Node3D = $FingerRight


func create_model() -> EffectorModel:
	_model = ParallelGripperModel.new()
	_model.configure(closing_speed)
	return _model


func bind(model: EffectorModel) -> void:
	_model = model as ParallelGripperModel
	_model.changed.connect(_apply_closure)
	_apply_closure()


func get_model() -> EffectorModel:
	return _model


## Contribute the gripper's open/close button to the shared UI panel.
func build_controls(parent: Container, controller: Node) -> void:
	GuiGripper.add_to(parent, self, controller)


func _apply_closure() -> void:
	if _model == null:
		return
	var offset := lerpf(open_offset, closed_offset, _model.closure)
	_finger_left.position.x = -offset
	_finger_right.position.x = offset
