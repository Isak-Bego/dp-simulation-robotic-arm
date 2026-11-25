extends GdUnitTestSuite

## Unit tests for SetGripperClosureCommandModel. Scene-free: only the domain
## ParallelGripperModel is needed.


func test_start_sets_the_target_closure() -> void:
	var gripper := ParallelGripperModel.new()
	var command := SetGripperClosureCommandModel.new(gripper, 0.4)
	command.start()
	assert_float(gripper.target_closure).is_equal(0.4)


func test_is_not_done_until_the_gripper_has_arrived() -> void:
	var gripper := ParallelGripperModel.new()
	var command := SetGripperClosureCommandModel.new(gripper, 0.4)
	command.start()
	assert_bool(command.is_done()).is_false()
	gripper.advance(10.0)
	assert_bool(command.is_done()).is_true()


func test_closure_is_clamped_to_the_unit_range() -> void:
	var gripper := ParallelGripperModel.new()
	var command := SetGripperClosureCommandModel.new(gripper, 3.0)
	command.start()
	assert_float(gripper.target_closure).is_equal(1.0)


func test_drives_only_its_own_gripper() -> void:
	var gripper := ParallelGripperModel.new()
	var other := ParallelGripperModel.new()
	var command := SetGripperClosureCommandModel.new(gripper, 0.5)
	assert_bool(command.drives(gripper)).is_true()
	assert_bool(command.drives(other)).is_false()
