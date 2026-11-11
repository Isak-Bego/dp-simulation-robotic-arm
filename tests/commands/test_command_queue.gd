extends GdUnitTestSuite

## Unit tests for the Command pattern and CommandQueue (domain + control).


func _joint() -> JointModel:
	var joint := JointModel.new()
	joint.configure(Vector3(0, 0, 1), -90, 90, 120, 0)
	return joint


func test_rotate_joint_command_sets_angle() -> void:
	var joint := _joint()
	var command := RotateJointCommand.new(joint, 45)
	command.execute()
	assert_float(joint.get_angle()).is_equal(45.0)


func test_rotate_joint_command_respects_joint_limits() -> void:
	var joint := _joint()
	RotateJointCommand.new(joint, 200).execute()  # clamped by the joint to 90.
	assert_float(joint.get_angle()).is_equal(90.0)


func test_set_gripper_command_grips_and_releases() -> void:
	var gripper := ParallelGripperModel.new()
	SetGripperCommand.new(gripper, true).execute()
	assert_bool(gripper.is_gripping()).is_true()
	SetGripperCommand.new(gripper, false).execute()
	assert_bool(gripper.is_gripping()).is_false()


func test_queue_executes_in_order_and_empties() -> void:
	var joint := _joint()
	var gripper := ParallelGripperModel.new()
	var queue := CommandQueue.new()

	var executed: Array = []
	queue.command_executed.connect(func(command: Command) -> void: executed.append(command.describe()))

	queue.enqueue(RotateJointCommand.new(joint, 30))
	queue.enqueue(SetGripperCommand.new(gripper, true))
	assert_int(queue.size()).is_equal(2)

	queue.execute_all()

	assert_bool(queue.is_empty()).is_true()
	assert_float(joint.get_angle()).is_equal(30.0)
	assert_bool(gripper.is_gripping()).is_true()
	assert_int(executed.size()).is_equal(2)
	assert_str(executed[0]).contains("RotateJoint")
	assert_str(executed[1]).contains("SetGripper")


func test_execute_next_returns_false_when_empty() -> void:
	var queue := CommandQueue.new()
	assert_bool(queue.execute_next()).is_false()
