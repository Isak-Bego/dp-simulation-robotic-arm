class_name RevoluteRobotJoint
extends RobotJoint

## Presentation-layer view for a single revolute joint.
##
## It owns no state. It creates a `RevoluteJoint` from its editor configuration
## (`create_model`); the ArmModel takes ownership, and this view OBSERVES the
## model's `changed` signal and re-renders - it never decides the angle itself.
##
## The @export fields below are the editor-authored CONFIGURATION for this joint
## instance, which keeps every joint self-describing in the Inspector.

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


func create_model() -> Joint:
	_model = RevoluteJoint.new()
	_model.name = String(name)
	_model.configure(
		rotation_axis,
		min_angle_deg,
		max_angle_deg,
		rotation_speed_deg,
		initial_angle_deg)
	return _model


func bind(model: Joint) -> void:
	_model = model as RevoluteJoint
	_model.changed.connect(_render)
	_render()


func get_model() -> Joint:
	return _model


## Convenience: the revolute domain model this view renders.
func model() -> RevoluteJoint:
	return _model


func get_angle() -> float:
	return _model.get_angle() if _model != null else 0.0


func _render() -> void:
	if _model == null:
		return
	basis = rest_basis * _model.local_transform().basis
