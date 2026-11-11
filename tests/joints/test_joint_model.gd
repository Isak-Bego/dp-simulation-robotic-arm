extends GdUnitTestSuite

## Unit tests for the scene-free JointModel (domain layer).
##
## These run WITHOUT loading any 3D scene, which is the whole point of having
## extracted the joint logic out of the Node3D view: limits, clamping and the
## speed-limited motion can be verified in isolation.


func test_configure_normalises_axis() -> void:
	var model := JointModel.new()
	model.configure(Vector3(0, 5, 0), -90, 90, 120, 0)
	assert_vector(model.rotation_axis).is_equal_approx(Vector3(0, 1, 0), Vector3(0.0001, 0.0001, 0.0001))


func test_configure_clamps_limits_to_minus360_360() -> void:
	var model := JointModel.new()
	model.configure(Vector3(0, 0, 1), -500, 500, 120, 0)
	assert_float(model.min_angle_deg).is_equal(-360.0)
	assert_float(model.max_angle_deg).is_equal(360.0)


func test_configure_applies_initial_angle() -> void:
	var model := JointModel.new()
	model.configure(Vector3(0, 0, 1), -90, 90, 120, 30)
	assert_float(model.get_angle()).is_equal(30.0)


func test_configure_clamps_initial_angle_to_limits() -> void:
	var model := JointModel.new()
	model.configure(Vector3(0, 0, 1), -90, 90, 120, 200)
	assert_float(model.get_angle()).is_equal(90.0)


func test_set_angle_clamps_within_limits() -> void:
	var model := JointModel.new()
	model.configure(Vector3(0, 0, 1), -90, 90, 120, 0)
	model.set_angle(200)
	assert_float(model.get_angle()).is_equal(90.0)
	model.set_angle(-200)
	assert_float(model.get_angle()).is_equal(-90.0)


func test_rotate_by_accumulates() -> void:
	var model := JointModel.new()
	model.configure(Vector3(0, 0, 1), -360, 360, 120, 0)
	model.rotate_by(30)
	model.rotate_by(30)
	assert_float(model.get_angle()).is_equal(60.0)


func test_rotate_by_respects_upper_limit() -> void:
	var model := JointModel.new()
	model.configure(Vector3(0, 0, 1), 0, 45, 120, 0)
	model.rotate_by(100)
	assert_float(model.get_angle()).is_equal(45.0)


func test_rotate_towards_is_limited_by_speed() -> void:
	var model := JointModel.new()
	# speed 90 deg/s, half a second -> can move at most 45 degrees this step.
	model.configure(Vector3(0, 0, 1), -360, 360, 90, 0)
	model.rotate_towards(100, 0.5)
	assert_float(model.get_angle()).is_equal_approx(45.0, 0.0001)


func test_rotate_towards_reaches_target_when_within_step() -> void:
	var model := JointModel.new()
	model.configure(Vector3(0, 0, 1), -360, 360, 90, 0)
	model.rotate_towards(10, 1.0)  # step budget 90 >> 10, so it lands exactly.
	assert_float(model.get_angle()).is_equal_approx(10.0, 0.0001)


func test_rotate_towards_never_exceeds_limit() -> void:
	var model := JointModel.new()
	model.configure(Vector3(0, 0, 1), -30, 30, 1000, 0)
	model.rotate_towards(100, 1.0)  # target clamped to 30 before moving.
	assert_float(model.get_angle()).is_equal(30.0)


func test_set_angle_emits_changed() -> void:
	var model := JointModel.new()
	model.configure(Vector3(0, 0, 1), -90, 90, 120, 0)
	var count := [0]
	model.changed.connect(func() -> void: count[0] += 1)
	model.set_angle(10)
	assert_int(count[0]).is_equal(1)
