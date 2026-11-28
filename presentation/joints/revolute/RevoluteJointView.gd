class_name RevoluteJointView
extends RobotJointView

## Presentation-layer view for a single revolute joint.
##
## It owns no state. It creates a `RevoluteJointModel` from its editor configuration
## (`create_model`); the ArmModel takes ownership, and this view OBSERVES the
## model's `changed` signal and re-renders - it never decides the angle itself.
##
## The @export fields below are the editor-authored CONFIGURATION for this joint
## instance, which keeps every joint self-describing in the Inspector.

@export var rotation_axis: Vector3 = JointDefaults.ROTATION_AXIS
@export var min_angle_deg: float = JointDefaults.MIN_ANGLE_DEG
@export var max_angle_deg: float = JointDefaults.MAX_ANGLE_DEG
@export var rotation_speed_deg: float = JointDefaults.SPEED_DEG
@export var initial_angle_deg: float = JointDefaults.INITIAL_ANGLE_DEG

var _model: RevoluteJointModel
var rest_basis: Basis


func _ready() -> void:
	# Capture the authored rest orientation before any model drives the rotation.
	rest_basis = basis


func create_model() -> JointModel:
	_model = RevoluteJointModel.new()
	_model.name = String(name)
	_model.configure(
		rotation_axis,
		min_angle_deg,
		max_angle_deg,
		rotation_speed_deg,
		initial_angle_deg)
	return _model


func bind(model: JointModel) -> void:
	_model = model as RevoluteJointModel
	# Here we subscribe to observe the change signal that will cause a view rerender
	_model.changed.connect(_render)
	_render()


func get_model() -> JointModel:
	return _model


## Convenience: the revolute domain model this view renders.
func model() -> RevoluteJointModel:
	return _model


func get_angle() -> float:
	return _model.get_angle() if _model != null else 0.0


func _render() -> void:
	if _model == null:
		return
	basis = rest_basis * _model.local_transform().basis
