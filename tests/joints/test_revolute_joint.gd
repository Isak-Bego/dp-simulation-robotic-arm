extends GdUnitTestSuite

## Unit tests for the scene-free RevoluteJointModel (domain layer).
##
## These run WITHOUT loading any 3D scene, which is the whole point of keeping
## the joint logic out of the Node3D view: limits, clamping, target-based motion
## and the `changed` signal can all be verified headlessly.


func test_configure_normalises_axis() -> void:
	var joint := RevoluteJointModel.new()
	joint.configure(Vector3(0, 5, 0), -90, 90, 120, 0)
	assert_vector(joint.rotation_axis).is_equal_approx(Vector3(0, 1, 0), Vector3(0.0001, 0.0001, 0.0001))


func test_configure_clamps_limits_to_minus360_360() -> void:
	var joint := RevoluteJointModel.new()
	joint.configure(Vector3(0, 0, 1), -500, 500, 120, 0)
	assert_float(joint.min_angle_deg).is_equal(-360.0)
	assert_float(joint.max_angle_deg).is_equal(360.0)


func test_configure_applies_initial_angle() -> void:
	var joint := RevoluteJointModel.new()
	joint.configure(Vector3(0, 0, 1), -90, 90, 120, 30)
	assert_float(joint.get_angle()).is_equal(30.0)


func test_configure_clamps_initial_angle_to_limits() -> void:
	var joint := RevoluteJointModel.new()
	joint.configure(Vector3(0, 0, 1), -90, 90, 120, 200)
	assert_float(joint.get_angle()).is_equal(90.0)


func test_set_angle_clamps_within_limits() -> void:
	var joint := RevoluteJointModel.new()
	joint.configure(Vector3(0, 0, 1), -90, 90, 120, 0)
	joint.set_angle(200)
	assert_float(joint.get_angle()).is_equal(90.0)
	joint.set_angle(-200)
	assert_float(joint.get_angle()).is_equal(-90.0)


func test_set_angle_resets_target_so_not_moving() -> void:
	var joint := RevoluteJointModel.new()
	joint.configure(Vector3(0, 0, 1), -90, 90, 120, 0)
	joint.set_angle(30)
	assert_bool(joint.is_moving()).is_false()


func test_set_target_clamps_within_limits() -> void:
	var joint := RevoluteJointModel.new()
	joint.configure(Vector3(0, 0, 1), -30, 30, 120, 0)
	joint.set_target(100)
	assert_float(joint.target_angle_deg).is_equal(30.0)


func test_jog_moves_the_target_by_one_step_of_the_joints_speed() -> void:
	var joint := RevoluteJointModel.new()
	joint.configure(Vector3(0, 0, 1), -360, 360, 90, 10)
	joint.jog(1.0, 0.5)   # 90 deg/s * 0.5 s = 45 deg further
	assert_float(joint.target_angle_deg).is_equal_approx(55.0, 0.0001)
	joint.jog(-1.0, 1.0)  # and 90 deg back
	assert_float(joint.target_angle_deg).is_equal_approx(-35.0, 0.0001)
	assert_float(joint.get_angle()).is_equal(10.0)  # only advance() moves it


func test_jog_keeps_the_joint_in_lockstep_and_stops_with_it() -> void:
	# Jog then advance with the same delta, as one frame does: the joint is
	# exactly at its target afterwards, so it stops the frame jogging stops.
	var joint := RevoluteJointModel.new()
	joint.configure(Vector3(0, 0, 1), -360, 360, 90, 0)
	for frame in 10:
		joint.jog(1.0, 0.1)
		joint.advance(0.1)
	assert_float(joint.get_angle()).is_equal_approx(90.0, 0.0001)
	assert_bool(joint.is_moving()).is_false()


func test_jog_stops_at_the_limit() -> void:
	var joint := RevoluteJointModel.new()
	joint.configure(Vector3(0, 0, 1), -30, 30, 90, 0)
	joint.jog(1.0, 10.0)
	assert_float(joint.target_angle_deg).is_equal(30.0)


func test_is_at_compares_with_the_current_angle() -> void:
	var joint := RevoluteJointModel.new()
	joint.configure(Vector3(0, 0, 1), -90, 90, 120, 0)
	joint.set_target(45)
	assert_bool(joint.is_at(45)).is_false()  # target set, not there yet
	joint.advance(1.0)
	assert_bool(joint.is_at(45)).is_true()
	assert_bool(joint.is_at(44)).is_false()


func test_is_at_treats_an_angle_beyond_a_limit_as_the_limit() -> void:
	var joint := RevoluteJointModel.new()
	joint.configure(Vector3(0, 0, 1), -90, 90, 120, 90)
	assert_bool(joint.is_at(200)).is_true()
	assert_bool(joint.is_at(-200)).is_false()


func test_advance_is_limited_by_speed() -> void:
	var joint := RevoluteJointModel.new()
	# speed 90 deg/s, half a second -> can move at most 45 degrees this step.
	joint.configure(Vector3(0, 0, 1), -360, 360, 90, 0)
	joint.set_target(100)
	joint.advance(0.5)
	assert_float(joint.get_angle()).is_equal_approx(45.0, 0.0001)
	assert_bool(joint.is_moving()).is_true()


func test_advance_reaches_target_when_within_step() -> void:
	var joint := RevoluteJointModel.new()
	joint.configure(Vector3(0, 0, 1), -360, 360, 90, 0)
	joint.set_target(10)
	joint.advance(1.0)  # step budget 90 >> 10, so it lands exactly and stops.
	assert_float(joint.get_angle()).is_equal_approx(10.0, 0.0001)
	assert_bool(joint.is_moving()).is_false()


func test_advance_never_exceeds_limit() -> void:
	var joint := RevoluteJointModel.new()
	joint.configure(Vector3(0, 0, 1), -30, 30, 1000, 0)
	joint.set_target(100)   # clamped to 30 before moving.
	joint.advance(1.0)
	assert_float(joint.get_angle()).is_equal(30.0)


func test_advance_does_nothing_when_at_target() -> void:
	var joint := RevoluteJointModel.new()
	joint.configure(Vector3(0, 0, 1), -90, 90, 120, 0)
	var count := [0]
	joint.changed.connect(func() -> void: count[0] += 1)
	joint.advance(1.0)  # target == current == 0 -> no movement, no signal.
	assert_int(count[0]).is_equal(0)


func test_set_angle_emits_changed() -> void:
	var joint := RevoluteJointModel.new()
	joint.configure(Vector3(0, 0, 1), -90, 90, 120, 0)
	var count := [0]
	joint.changed.connect(func() -> void: count[0] += 1)
	joint.set_angle(10)
	assert_int(count[0]).is_equal(1)


func test_set_target_emits_changed_only_when_the_target_changes() -> void:
	var joint := RevoluteJointModel.new()
	joint.configure(Vector3(0, 0, 1), -90, 90, 120, 0)
	var count := [0]
	joint.changed.connect(func() -> void: count[0] += 1)
	joint.set_target(45)
	assert_int(count[0]).is_equal(1)
	joint.set_target(45)   # same target again -> nothing changed
	assert_int(count[0]).is_equal(1)
	joint.set_target(500)  # clamped to 90
	joint.set_target(900)  # clamped to 90 again -> nothing changed
	assert_int(count[0]).is_equal(2)


func test_local_transform_rotates_about_axis() -> void:
	var joint := RevoluteJointModel.new()
	joint.configure(Vector3(0, 0, 1), -360, 360, 120, 90)
	# +90 deg about Z maps local +X onto +Y.
	var rotated := joint.local_transform().basis * Vector3(1, 0, 0)
	assert_vector(rotated).is_equal_approx(Vector3(0, 1, 0), Vector3(0.0001, 0.0001, 0.0001))


# --- Configuration validation ------------------------------------------------
# Bad values are reported with push_error and replaced by safe ones, so a
# mis-set Inspector field can never leave a joint that cannot reach its target.

func test_configure_rejects_zero_axis_and_keeps_previous() -> void:
	var joint := RevoluteJointModel.new()
	joint.configure(Vector3(0, 1, 0), -90, 90, 120, 0)
	await assert_error(func() -> void: joint.configure(Vector3.ZERO, -90, 90, 120, 0)) \
		.is_push_error("RevoluteJointModel 'joint': rotation axis must be non-zero; keeping (0.0, 1.0, 0.0).")
	assert_vector(joint.rotation_axis).is_equal(Vector3(0, 1, 0))


func test_configure_swaps_inverted_limits() -> void:
	var joint := RevoluteJointModel.new()
	await assert_error(func() -> void: joint.configure(Vector3(0, 0, 1), 90, -45, 120, 0)) \
		.is_push_error("RevoluteJointModel 'joint': min angle 90.0 is above max angle -45.0; swapping them.")
	assert_float(joint.min_angle_deg).is_equal(-45.0)
	assert_float(joint.max_angle_deg).is_equal(90.0)


func test_configure_replaces_non_positive_speed() -> void:
	var joint := RevoluteJointModel.new()
	await assert_error(func() -> void: joint.configure(Vector3(0, 0, 1), -90, 90, 0, 0)) \
		.is_push_error("RevoluteJointModel 'joint': speed must be positive (got 0.0); using %.1f." % RevoluteJointModel.DEFAULT_SPEED_DEG)
	assert_float(joint.rotation_speed_deg).is_equal(RevoluteJointModel.DEFAULT_SPEED_DEG)

	# The point of the rule: the joint can still reach a target.
	joint.set_target(45)
	joint.advance(1.0)
	assert_float(joint.get_angle()).is_equal(45.0)


func test_valid_configuration_reports_nothing() -> void:
	var joint := RevoluteJointModel.new()
	await assert_error(func() -> void: joint.configure(Vector3(0, 0, 1), -90, 90, 120, 0)).is_success()
