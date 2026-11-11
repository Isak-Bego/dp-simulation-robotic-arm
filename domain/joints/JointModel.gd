class_name JointModel
extends RefCounted

## Scene-free description of a single revolute joint (domain layer).
##
## It stores the joint's rotation axis, angular limits, maximum speed and
## current angle, and knows how to clamp and advance that angle. It contains no
## Node3D / scene code, so it can be created and unit-tested without loading the
## 3D scene. The RobotJoint view owns one of these and turns `current_angle_deg`
## into an actual 3D rotation.

## Emitted whenever the joint's angle changes, so the view can observe the model
## and re-render instead of the view driving rendering itself.
signal changed

var rotation_axis: Vector3 = Vector3(0, 0, 1)
var min_angle_deg: float = -360.0
var max_angle_deg: float = 360.0
var rotation_speed_deg: float = 120.0
var initial_angle_deg: float = 0.0
var current_angle_deg: float = 0.0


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


func set_angle(requested_angle_deg: float) -> void:
	current_angle_deg = clampf(requested_angle_deg, min_angle_deg, max_angle_deg)
	changed.emit()


func rotate_by(delta_angle_deg: float) -> void:
	set_angle(current_angle_deg + delta_angle_deg)


func rotate_towards(target_angle_deg: float, delta: float) -> void:
	var target := clampf(target_angle_deg, min_angle_deg, max_angle_deg)
	set_angle(move_toward(
		current_angle_deg,
		target,
		rotation_speed_deg * delta))


func get_angle() -> float:
	return current_angle_deg
