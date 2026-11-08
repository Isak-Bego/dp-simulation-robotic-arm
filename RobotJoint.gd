class_name RobotJoint
extends Node3D

var rotation_axis: Vector3 = Vector3(0, 0, 1)

var use_limits: bool = true
var min_angle_deg: float = -90.0
var max_angle_deg: float = 90.0

var rotation_speed_deg: float = 120.0
var initial_angle_deg: float = 0.0

var current_angle_deg: float = 0.0
var rest_basis: Basis


func configure(
	axis: Vector3,
	restricted: bool,
	min_angle: float,
	max_angle: float,
	speed: float,
	initial_angle: float = 0.0
) -> void:

	rotation_axis = axis.normalized()
	use_limits = restricted
	min_angle_deg = min_angle
	max_angle_deg = max_angle
	rotation_speed_deg = speed
	initial_angle_deg = initial_angle


func _ready() -> void:
	rest_basis = basis
	set_angle(initial_angle_deg)


func set_angle(requested_angle_deg: float) -> void:
	if use_limits:
		current_angle_deg = clampf(
			requested_angle_deg,
			min_angle_deg,
			max_angle_deg
		)
	else:
		current_angle_deg = requested_angle_deg

	apply_rotation()


func rotate_by(delta_angle_deg: float) -> void:
	set_angle(current_angle_deg + delta_angle_deg)


func rotate_towards(target_angle_deg: float, delta: float) -> void:
	var target = target_angle_deg

	if use_limits:
		target = clampf(target, min_angle_deg, max_angle_deg)

	var next_angle = move_toward(
		current_angle_deg,
		target,
		rotation_speed_deg * delta
	)

	set_angle(next_angle)


func apply_rotation() -> void:
	var joint_rotation = Basis(
		Quaternion(
			rotation_axis,
			deg_to_rad(current_angle_deg)
		)
	)

	basis = rest_basis * joint_rotation


func get_angle() -> float:
	return current_angle_deg
