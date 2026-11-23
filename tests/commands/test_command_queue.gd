extends GdUnitTestSuite

## Unit tests for the Command pattern and the sequenced CommandQueue
## (domain + control).


## A controllable stand-in command, so sequencing can be tested without any real
## joint physics: we decide exactly when it reports "done".
class StubCommand extends Command:
	var executed := false
	var done := false
	func execute() -> void:
		executed = true
	func is_done() -> bool:
		return done
	func describe() -> String:
		return "stub"


func _joint() -> RevoluteJoint:
	var joint := RevoluteJoint.new()
	joint.configure(Vector3(0, 0, 1), -90, 90, 120, 0)
	return joint


func test_rotate_joint_command_sets_target_and_reaches_it() -> void:
	var joint := _joint()
	var command := RotateJointCommand.new(joint, 45)
	command.execute()
	assert_bool(command.is_done()).is_false()  # target set, not yet moved
	joint.advance(1.0)                          # 120 deg budget >> 45
	assert_float(joint.get_angle()).is_equal(45.0)
	assert_bool(command.is_done()).is_true()


func test_rotate_joint_command_respects_joint_limits() -> void:
	var joint := _joint()
	RotateJointCommand.new(joint, 200).execute()  # target clamped by the joint to 90.
	joint.advance(10.0)
	assert_float(joint.get_angle()).is_equal(90.0)


func test_set_gripper_command_grips_and_releases() -> void:
	var gripper := ParallelGripperModel.new()
	gripper.configure(100.0)
	SetGripperCommand.new(gripper, true).execute()
	assert_float(gripper.target_closure).is_equal(1.0)
	assert_bool(gripper.is_gripping()).is_true()
	SetGripperCommand.new(gripper, false).execute()
	assert_float(gripper.target_closure).is_equal(0.0)


func test_queue_runs_commands_in_order_one_at_a_time() -> void:
	var queue := CommandQueue.new()
	var first := StubCommand.new()
	var second := StubCommand.new()

	var started: Array = []
	var finished: Array = []
	queue.command_started.connect(func(c: Command) -> void: started.append(c))
	queue.command_finished.connect(func(c: Command) -> void: finished.append(c))

	queue.enqueue(first)
	queue.enqueue(second)
	assert_int(queue.pending()).is_equal(2)

	queue.update()  # starts the first command only
	assert_bool(first.executed).is_true()
	assert_bool(second.executed).is_false()
	assert_int(queue.pending()).is_equal(1)

	queue.update()  # first not done yet -> second must not start
	assert_bool(second.executed).is_false()

	first.done = true
	queue.update()  # first finishes and the second starts in the same step
	assert_bool(second.executed).is_true()
	assert_int(finished.size()).is_equal(1)

	second.done = true
	queue.update()  # second finishes, queue becomes idle
	assert_int(finished.size()).is_equal(2)
	assert_bool(queue.is_idle()).is_true()
	assert_array(started).is_equal([first, second])


func test_update_on_empty_queue_is_a_noop() -> void:
	var queue := CommandQueue.new()
	queue.update()
	assert_bool(queue.is_idle()).is_true()
