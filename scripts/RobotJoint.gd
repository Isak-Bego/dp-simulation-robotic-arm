class_name RobotJoint
extends Node3D

# Atributes
var rotation_axis: Vector3 = Vector3(0, 0, 1)

var min_angle_deg: float
var max_angle_deg: float

var rotation_speed_deg: float
var initial_angle_deg: float

var current_angle_deg: float
var rest_basis: Basis


func configure(
	axis: Vector3,
	min_angle: float = -360.0,
	max_angle: float = 360.0,
	speed: float = 120.0,
	initial_angle: float = 0.0
) -> void:
	rotation_axis = axis.normalized()
	min_angle_deg = maxf(-360.0, min_angle)
	max_angle_deg = minf(360.0, max_angle)
	rotation_speed_deg = speed
	initial_angle_deg = initial_angle
	set_angle(initial_angle)


func _ready() -> void:
	rest_basis = basis
	set_angle(initial_angle_deg)


func set_angle(requested_angle_deg: float) -> void:
	current_angle_deg = clampf(requested_angle_deg, min_angle_deg, max_angle_deg)
	apply_rotation()


func rotate_by(delta_angle_deg: float) -> void:
	set_angle(current_angle_deg + delta_angle_deg)


func rotate_towards(target_angle_deg: float, delta: float) -> void:
	var target := clampf(target_angle_deg, min_angle_deg, max_angle_deg)
	set_angle(move_toward(
		current_angle_deg, 
		target,
		rotation_speed_deg * delta))


func apply_rotation() -> void:
	var joint_rotation := Basis(Quaternion(
		rotation_axis, 
		deg_to_rad(current_angle_deg)))
	basis = rest_basis * joint_rotation


func get_angle() -> float:
	return current_angle_deg
