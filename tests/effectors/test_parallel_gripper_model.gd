extends GdUnitTestSuite

## Unit tests for the scene-free ParallelGripperModel (domain layer).
##
## These run WITHOUT loading the gripper scene - the point of Step A was to make
## the gripper as headlessly testable as the joint already was.


func test_starts_open_and_not_gripping() -> void:
	var model := ParallelGripperModel.new()
	assert_float(model.closure).is_equal(0.0)
	assert_bool(model.is_gripping()).is_false()
	assert_bool(model.is_moving()).is_false()


func test_grip_sets_target_closed_and_marks_gripping() -> void:
	var model := ParallelGripperModel.new()
	model.grip()
	assert_float(model.target_closure).is_equal(1.0)
	assert_bool(model.is_gripping()).is_true()
	# Target set but not yet reached -> still moving.
	assert_bool(model.is_moving()).is_true()


func test_release_sets_target_open() -> void:
	var model := ParallelGripperModel.new()
	model.grip()
	model.release()
	assert_float(model.target_closure).is_equal(0.0)
	assert_bool(model.is_gripping()).is_false()


func test_set_target_closure_clamps_to_unit_range() -> void:
	var model := ParallelGripperModel.new()
	model.set_target_closure(5.0)
	assert_float(model.target_closure).is_equal(1.0)
	model.set_target_closure(-5.0)
	assert_float(model.target_closure).is_equal(0.0)


func test_advance_moves_closure_toward_target_by_speed() -> void:
	var model := ParallelGripperModel.new()
	model.configure(2.0)  # 2 closure units per second
	model.grip()
	model.advance(0.25)   # 2 * 0.25 = 0.5 of a step toward 1.0
	assert_float(model.closure).is_equal_approx(0.5, 0.0001)
	assert_bool(model.is_moving()).is_true()


func test_advance_reaches_and_stops_at_target() -> void:
	var model := ParallelGripperModel.new()
	model.configure(1.0)
	model.grip()
	model.advance(2.0)    # budget 2.0 >> remaining 1.0, so it lands exactly.
	assert_float(model.closure).is_equal(1.0)
	assert_bool(model.is_moving()).is_false()


func test_advance_never_overshoots() -> void:
	var model := ParallelGripperModel.new()
	model.configure(100.0)
	model.set_target_closure(0.3)
	model.advance(1.0)
	assert_float(model.closure).is_equal_approx(0.3, 0.0001)


func test_set_target_closure_emits_changed() -> void:
	var model := ParallelGripperModel.new()
	var count := [0]
	model.changed.connect(func() -> void: count[0] += 1)
	model.set_target_closure(0.5)
	assert_int(count[0]).is_equal(1)


func test_setting_the_same_target_again_does_not_emit_changed() -> void:
	var model := ParallelGripperModel.new()
	model.grip()
	var count := [0]
	model.changed.connect(func() -> void: count[0] += 1)
	model.grip()                   # already told to grip
	model.set_target_closure(5.0)  # clamped to 1.0, the target it already has
	assert_int(count[0]).is_equal(0)


func test_advance_does_not_emit_when_already_at_target() -> void:
	var model := ParallelGripperModel.new()
	model.configure(1.0)  # target defaults to 0.0, closure is 0.0 -> at target
	var count := [0]
	model.changed.connect(func() -> void: count[0] += 1)
	model.advance(1.0)
	assert_int(count[0]).is_equal(0)


func test_configure_replaces_non_positive_speed() -> void:
	var model := ParallelGripperModel.new()
	await assert_error(func() -> void: model.configure(0.0)) \
		.is_push_error("ParallelGripperModel: closing speed must be positive (got 0.00); using 1.50.")
	assert_float(model.closing_speed).is_equal(ParallelGripperModel.DEFAULT_CLOSING_SPEED)

	# The point of the rule: the gripper can still finish closing.
	model.grip()
	model.advance(10.0)
	assert_bool(model.is_moving()).is_false()
	assert_float(model.closure).is_equal(1.0)
