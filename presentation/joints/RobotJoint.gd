class_name RobotJoint
extends Node3D

## Presentation-layer view for a single revolute joint.
##
## It no longer owns any state. The composition root (RobotController, via
## RobotScene) creates the authoritative `RevoluteJoint` domain model and calls
## `bind()` on this view. From then on the view only OBSERVES the model's
## `changed` signal and re-renders - it never decides the angle itself.
##
## The @export fields below are the editor-authored CONFIGURATION for this joint
## instance (read once by RobotScene to build the model), which keeps every joint
## self-describing in the Inspector and the controller free of joint specifics.

@export var rotation_axis: Vector3 = Vector3(0, 0, 1)
@export var min_angle_deg: float = -360.0
@export var max_angle_deg: float = 360.0
@export var rotation_speed_deg: float = 120.0
@export var initial_angle_deg: float = 0.0

var _model: RevoluteJoint
var rest_basis: Basis


func _ready() -> void:
	# Capture the authored rest orientation before any model drives the rotation.
	rest_basis = basis


## Bind this view to the domain model it should render. Called by RobotScene once
## the authoritative ArmModel has been assembled.
func bind(model: RevoluteJoint) -> void:
	_model = model
	_model.changed.connect(_render)
	_render()


## The domain model this view renders. Exposed so commands and the UI can target
## the exact instance the ArmModel owns.
func model() -> RevoluteJoint:
	return _model


func get_angle() -> float:
	return _model.get_angle() if _model != null else 0.0


func _render() -> void:
	if _model == null:
		return
	basis = rest_basis * _model.local_transform().basis
