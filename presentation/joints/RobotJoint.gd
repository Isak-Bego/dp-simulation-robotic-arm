class_name RobotJoint
extends Node3D

## Presentation-layer view for a single revolute joint.
##
## All angle / limit / speed logic lives in the scene-free `JointModel`
## (domain layer). This node is intentionally thin: it exposes the joint's
## configuration as @export fields so every instance is self-describing in the
## Inspector, and it turns the model's current angle into a 3D rotation.
##
## The public API (configure / set_angle / rotate_by / rotate_towards /
## get_angle, plus the min/max/speed fields) simply forwards to the model, so
## the controller and the UI keep working unchanged.

# Inspector-editable configuration. Each joint instance in the scene carries its
# own values, so the controller no longer needs to know any joint specifics.
@export var rotation_axis: Vector3 = Vector3(0, 0, 1)
@export var min_angle_deg: float = -360.0
@export var max_angle_deg: float = 360.0
@export var rotation_speed_deg: float = 120.0
@export var initial_angle_deg: float = 0.0

var _model: JointModel = JointModel.new()
var rest_basis: Basis


func _ready() -> void:
	rest_basis = basis
	# Build the domain model from the Inspector-provided configuration.
	configure(
		rotation_axis,
		min_angle_deg,
		max_angle_deg,
		rotation_speed_deg,
		initial_angle_deg
	)


func configure(
	axis: Vector3,
	min_angle: float = -360.0,
	max_angle: float = 360.0,
	speed: float = 120.0,
	initial_angle: float = 0.0
) -> void:
	_model.configure(axis, min_angle, max_angle, speed, initial_angle)
	# configure() may have sanitised the axis/limits; mirror the effective
	# values back so anything reading these fields (e.g. the UI) sees them.
	rotation_axis = _model.rotation_axis
	min_angle_deg = _model.min_angle_deg
	max_angle_deg = _model.max_angle_deg
	rotation_speed_deg = _model.rotation_speed_deg
	initial_angle_deg = _model.initial_angle_deg
	apply_rotation()


func set_angle(requested_angle_deg: float) -> void:
	_model.set_angle(requested_angle_deg)
	apply_rotation()


func rotate_by(delta_angle_deg: float) -> void:
	_model.rotate_by(delta_angle_deg)
	apply_rotation()


func rotate_towards(target_angle_deg: float, delta: float) -> void:
	_model.rotate_towards(target_angle_deg, delta)
	apply_rotation()


func apply_rotation() -> void:
	var joint_rotation := Basis(Quaternion(
		_model.rotation_axis,
		deg_to_rad(_model.current_angle_deg)))
	basis = rest_basis * joint_rotation


func get_angle() -> float:
	return _model.get_angle()
