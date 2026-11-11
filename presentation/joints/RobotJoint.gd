class_name RobotJoint
extends Node3D

## Presentation-layer view for a single revolute joint.
##
## All angle / limit / speed logic lives in the scene-free `JointModel`
## (domain layer). This node is a pure view: it OBSERVES its model and
## re-renders when the model's `changed` signal fires. It never decides the
## angle itself - commands, the UI or the keyboard mutate the model, and this
## node just reflects the result. It also exposes the joint's configuration as
## @export fields so every instance is self-describing in the Inspector.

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
	# Observe the model: any angle change (from a command, the UI or the
	# keyboard) re-renders this node. The view no longer drives rendering.
	_model.changed.connect(apply_rotation)
	configure(
		rotation_axis,
		min_angle_deg,
		max_angle_deg,
		rotation_speed_deg,
		initial_angle_deg
	)
	apply_rotation()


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


# These remain as a convenience/fallback API; each just mutates the model, which
# emits `changed` and thereby triggers apply_rotation() above.
func set_angle(requested_angle_deg: float) -> void:
	_model.set_angle(requested_angle_deg)


func rotate_by(delta_angle_deg: float) -> void:
	_model.rotate_by(delta_angle_deg)


func rotate_towards(target_angle_deg: float, delta: float) -> void:
	_model.rotate_towards(target_angle_deg, delta)


func apply_rotation() -> void:
	var joint_rotation := Basis(Quaternion(
		_model.rotation_axis,
		deg_to_rad(_model.current_angle_deg)))
	basis = rest_basis * joint_rotation


func get_angle() -> float:
	return _model.get_angle()


## The scene-free domain model backing this view. Exposed so the ArmModel
## aggregate (and sensors) can reference the same instance this view renders.
func model() -> JointModel:
	return _model
