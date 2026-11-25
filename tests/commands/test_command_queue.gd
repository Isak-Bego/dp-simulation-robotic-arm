extends GdUnitTestSuite

## Unit tests for the CommandModel pattern and the sequenced CommandQueue
## (domain + control).


## A controllable stand-in command, so sequencing can be tested without any real
## joint physics: we decide exactly when it reports "done".
class StubCommand extends CommandModel:
	var was_started := false
	var done := false
	func start() -> void:
		was_started = true
	func is_done() -> bool:
		return done
	func describe() -> String:
		return "stub"


func _joint() -> RevoluteJointModel:
	var joint := RevoluteJointModel.new()
	joint.configure(Vector3(0, 0, 1), -90, 90, 120, 0)
	return joint


func test_rotate_joint_command_sets_target_and_reaches_it() -> void:
	var joint := _joint()
	var command := RotateJointCommandModel.new(joint, 45)
	command.start()
	assert_bool(command.is_done()).is_false()  # target set, not yet moved
	joint.advance(1.0)                          # 120 deg budget >> 45
	assert_float(joint.get_angle()).is_equal(45.0)
	assert_bool(command.is_done()).is_true()


func test_rotate_joint_command_respects_joint_limits() -> void:
	var joint := _joint()
	RotateJointCommandModel.new(joint, 200).start()  # target clamped by the joint to 90.
	joint.advance(10.0)
	assert_float(joint.get_angle()).is_equal(90.0)


func test_rotate_joint_command_beyond_limit_is_done_at_the_limit() -> void:
	var joint := _joint()
	var command := RotateJointCommandModel.new(joint, 200)  # reachable goal is 90
	command.start()
	joint.advance(10.0)
	assert_bool(command.is_done()).is_true()


func test_rotate_joint_command_is_not_done_when_joint_stops_elsewhere() -> void:
	# Regression: "done" used to mean "the joint stopped", so a command was
	# reported finished even after something else had redirected the joint.
	var joint := _joint()
	var command := RotateJointCommandModel.new(joint, 45)
	command.start()
	joint.set_target(-30)  # something else redirects the joint...
	joint.advance(10.0)    # ...and it comes to rest there
	assert_bool(joint.is_moving()).is_false()
	assert_bool(command.is_done()).is_false()


func test_rotate_joint_command_describes_its_joint() -> void:
	var joint := _joint()
	joint.name = "elbow"
	assert_str(RotateJointCommandModel.new(joint, 45).describe()).is_equal("RotateJoint elbow -> 45.0 deg")


func test_set_gripper_command_is_done_only_in_the_requested_state() -> void:
	var gripper := ParallelGripperModel.new()
	gripper.configure(1.0)
	var close := SetGripperCommandModel.new(gripper, true)
	assert_bool(close.is_done()).is_false()  # not even started: gripper is open
	close.start()
	gripper.advance(0.5)
	assert_bool(close.is_done()).is_false()  # half-way
	gripper.advance(1.0)
	assert_bool(close.is_done()).is_true()   # closed and at rest

	gripper.release()
	gripper.advance(10.0)
	assert_bool(close.is_done()).is_false()  # at rest, but open


func test_commands_report_which_model_they_drive() -> void:
	var joint := _joint()
	var other_joint := _joint()
	var gripper := ParallelGripperModel.new()

	var rotate := RotateJointCommandModel.new(joint, 45)
	assert_bool(rotate.drives(joint)).is_true()
	assert_bool(rotate.drives(other_joint)).is_false()
	assert_bool(rotate.drives(gripper)).is_false()

	var grip := SetGripperCommandModel.new(gripper, true)
	assert_bool(grip.drives(gripper)).is_true()
	assert_bool(grip.drives(joint)).is_false()

	assert_bool(StubCommand.new().drives(joint)).is_false()  # default: drives nothing


func test_queue_is_driving_a_model_only_while_its_command_runs() -> void:
	var queue := CommandQueue.new()
	var joint := _joint()
	var other_joint := _joint()
	queue.enqueue(RotateJointCommandModel.new(joint, 45))

	assert_bool(queue.is_driving(joint)).is_false()  # queued, not started

	queue.update()
	assert_bool(queue.is_driving(joint)).is_true()
	assert_bool(queue.is_driving(other_joint)).is_false()

	joint.advance(1.0)
	queue.update()  # goal reached -> command finishes
	assert_bool(queue.is_driving(joint)).is_false()


func test_set_gripper_command_grips_and_releases() -> void:
	var gripper := ParallelGripperModel.new()
	gripper.configure(100.0)
	SetGripperCommandModel.new(gripper, true).start()
	assert_float(gripper.target_closure).is_equal(1.0)
	assert_bool(gripper.is_gripping()).is_true()
	SetGripperCommandModel.new(gripper, false).start()
	assert_float(gripper.target_closure).is_equal(0.0)


func test_queue_runs_commands_in_order_one_at_a_time() -> void:
	var queue := CommandQueue.new()
	var first := StubCommand.new()
	var second := StubCommand.new()

	var started: Array = []
	var finished: Array = []
	queue.command_started.connect(func(c: CommandModel) -> void: started.append(c))
	queue.command_finished.connect(func(c: CommandModel) -> void: finished.append(c))

	queue.enqueue(first)
	queue.enqueue(second)
	assert_int(queue.pending()).is_equal(2)

	queue.update()  # starts the first command only
	assert_bool(first.was_started).is_true()
	assert_bool(second.was_started).is_false()
	assert_int(queue.pending()).is_equal(1)

	queue.update()  # first not done yet -> second must not start
	assert_bool(second.was_started).is_false()

	first.done = true
	queue.update()  # first finishes and the second starts in the same step
	assert_bool(second.was_started).is_true()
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
