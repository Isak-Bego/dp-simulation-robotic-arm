class_name RevoluteJointModel
extends JointModel

## Scene-free description of a single revolute (rotating) joint (domain layer).
##
## It owns the revolute-specific state (axis, limits, speed, current and target
## angle). Placement in the chain (`segment_offset`) and the common joint
## contract live on `JointModel`. The matching view (`RevoluteJointView`) creates
## one of these and only renders it.
##
## Motion is target-based: callers set a target angle and the joint eases its
## current angle toward it, capped by `rotation_speed_deg`, whenever `advance()`
## is ticked. This is what lets a queued command simply set a target and be
## considered "done" once the joint stops moving.

const DEFAULT_SPEED_DEG := JointDefaults.SPEED_DEG   

var rotation_axis: Vector3 = JointDefaults.ROTATION_AXIS
var min_angle_deg: float = JointDefaults.MIN_ANGLE_DEG
var max_angle_deg: float = JointDefaults.MAX_ANGLE_DEG
var rotation_speed_deg: float = JointDefaults.SPEED_DEG
var initial_angle_deg: float = JointDefaults.INITIAL_ANGLE_DEG

var current_angle_deg: float = 0.0
var target_angle_deg: float = 0.0
## True after a step was refused because it would cause a collision; cleared by
## the next step that succeeds.
var blocked: bool = false
var blocked_reason: String = ""

func _init() -> void:
	add_sensor(JointLimitSensorModel.new(self))
	add_sensor(CollisionSensorModel.new(self))


## Apply a configuration. Invalid values are reported with push_error and
## replaced by safe ones, so a mis-set Inspector field is loud but can never
## leave a joint that is unable to reach its target (which would stall the
## command queue forever).
func configure(
	axis: Vector3,
	min_angle: float = JointDefaults.MIN_ANGLE_DEG,
	max_angle: float = JointDefaults.MAX_ANGLE_DEG,
	speed: float = JointDefaults.SPEED_DEG,
	initial_angle: float = JointDefaults.INITIAL_ANGLE_DEG
) -> void:
	if axis.is_zero_approx():
		push_error("RevoluteJointModel '%s': rotation axis must be non-zero; keeping %s." % [name, rotation_axis])
	else:
		rotation_axis = axis.normalized()

	if min_angle > max_angle:
		push_error("RevoluteJointModel '%s': min angle %.1f is above max angle %.1f; swapping them." % [name, min_angle, max_angle])
		var swapped := min_angle
		min_angle = max_angle
		max_angle = swapped

	min_angle_deg = maxf(-360.0, min_angle)
	max_angle_deg = minf(360.0, max_angle)

	if speed <= 0.0:
		push_error("RevoluteJointModel '%s': speed must be positive (got %.1f); using %.1f." % [name, speed, DEFAULT_SPEED_DEG])
		speed = DEFAULT_SPEED_DEG
		
	rotation_speed_deg = speed

	initial_angle_deg = initial_angle
	set_angle(initial_angle)


## Snap instantly to an absolute angle (also resets the target so the joint is
## not considered "moving"). Used for setup and for instantaneous changes.
func set_angle(requested_angle_deg: float) -> void:
	current_angle_deg = _clamp(requested_angle_deg)
	target_angle_deg = current_angle_deg
	_notify_changed()


## Ask the joint to ease toward an absolute angle over time (see `advance`).
func set_target(requested_angle_deg: float) -> void:
	var clamped := _clamp(requested_angle_deg)
	if is_equal_approx(clamped, target_angle_deg):
		return
	target_angle_deg = clamped
	_notify_changed()


## Live jogging: push the target one step further in `direction` (-1..1), by as
## much as the joint can travel in `delta` seconds. Called every frame while a
## key is held, the joint keeps up in lockstep and stops when the key is
## released.
func jog(direction: float, delta: float) -> void:
	set_target(target_angle_deg + direction * rotation_speed_deg * delta)


## True when the joint sits at `angle_deg`, clamped to the limits exactly as a
## target is. Asking for an angle beyond a limit is therefore answered at the
## limit, which is as far as the joint can ever get.
func is_at(angle_deg: float) -> bool:
	return is_equal_approx(current_angle_deg, _clamp(angle_deg))


func advance(delta: float) -> void:
	if not is_moving():
		return
	current_angle_deg = move_toward(
		current_angle_deg,
		target_angle_deg,
		rotation_speed_deg * delta)
	_notify_changed()


func is_moving() -> bool:
	return not is_equal_approx(current_angle_deg, target_angle_deg)


func get_angle() -> float:
	return current_angle_deg


## How this joint transforms the chain at its current angle. KinematicsModel composes
## the arm purely from `segment_offset` + this transform, so it never needs to
## know a joint is revolute.
func local_transform() -> Transform3D:
	return Transform3D(
		Basis(Quaternion(rotation_axis, deg_to_rad(current_angle_deg))),
		Vector3.ZERO)


func _clamp(angle_deg: float) -> float:
	return clampf(angle_deg, min_angle_deg, max_angle_deg)
	
## Stop at `angle_deg` because moving on would cause a collision.
func halt_at(angle_deg: float, reason: String) -> void:
	current_angle_deg = _clamp(angle_deg)
	target_angle_deg = current_angle_deg
	blocked = true
	blocked_reason = reason
	_notify_changed()

func clear_blocked() -> void:
	if not blocked:
		return
	blocked = false
	blocked_reason = ""
	_notify_changed()
