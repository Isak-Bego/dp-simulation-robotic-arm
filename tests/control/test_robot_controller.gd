extends GdUnitTestSuite

## Unit tests for the RobotController (control layer).
##
## The controller is scene-free: it is handed an ArmModel and is told what the
## user wants (submit, jog, toggle_gripper) and when a frame passes (update).
## So everything the running app does each frame can be tested here with no
## scene, no nodes and no keyboard.

const DT := 1.0 / 60.0


## One joint (limits -90..90, 120 deg/s, at 0) with a gripper at the tip.
func _controller() -> RobotController:
	var arm := ArmModel.new()
	var joint := RevoluteJointModel.new()
	joint.configure(Vector3(0, 0, 1), -90, 90, 120, 0)
	arm.add_joint(joint)
	var gripper := ParallelGripperModel.new()
	gripper.configure(2.0)
	arm.set_effector(gripper)
	return RobotController.new(arm)


func _run_until_settled(controller: RobotController, max_steps: int = 2000) -> void:
	var step := 0
	while step < max_steps and (not controller.queue().is_idle() or not controller.arm().is_settled()):
		controller.update(DT)
		step += 1


func test_submitted_command_starts_on_the_next_update_and_moves_that_frame() -> void:
	var controller := _controller()
	var joint := controller.arm().joints[0] as RevoluteJointModel

	controller.submit(RotateJointCommandModel.new(joint, 45))
	assert_float(joint.target_angle_deg).is_equal(0.0)  # queued, not started

	controller.update(DT)
	assert_float(joint.target_angle_deg).is_equal(45.0)
	assert_float(joint.get_angle()).is_greater(0.0)     # already moving

	_run_until_settled(controller)
	assert_float(joint.get_angle()).is_equal(45.0)
	assert_bool(controller.queue().is_idle()).is_true()


func test_jog_moves_the_joint_while_it_is_called_and_stops_when_it_is_not() -> void:
	var controller := _controller()
	var joint := controller.arm().joints[0] as RevoluteJointModel

	for frame in 30:  # key held for half a second at 120 deg/s
		controller.jog(joint, 1.0, DT)
		controller.update(DT)
	assert_float(joint.get_angle()).is_equal_approx(60.0, 0.001)

	controller.update(DT)  # key released: nothing left to travel
	assert_float(joint.get_angle()).is_equal_approx(60.0, 0.001)
	assert_bool(controller.arm().is_settled()).is_true()


func test_jog_with_no_direction_does_nothing() -> void:
	var controller := _controller()
	var joint := controller.arm().joints[0] as RevoluteJointModel
	controller.jog(joint, 0.0, DT)
	assert_float(joint.target_angle_deg).is_equal(0.0)


func test_jog_is_ignored_on_a_joint_the_running_command_drives() -> void:
	# Regression: jogging wrote the same target the command had set, so holding
	# a key during a move sent the joint somewhere else.
	var controller := _controller()
	var joint := controller.arm().joints[0] as RevoluteJointModel
	controller.submit(RotateJointCommandModel.new(joint, -50))

	var step := 0
	while step < 2000 and not controller.queue().is_idle():
		controller.jog(joint, 1.0, DT)  # key held the whole time
		controller.update(DT)
		step += 1

	assert_float(joint.get_angle()).is_equal(-50.0)

	# With the command finished the still-held key takes over again.
	controller.jog(joint, 1.0, DT)
	controller.update(DT)
	assert_float(joint.get_angle()).is_greater(-50.0)


func test_toggle_gripper_goes_through_the_queue_and_flips_each_time() -> void:
	var controller := _controller()
	var gripper := controller.arm().effector

	var finished: Array[String] = []
	controller.queue().command_finished.connect(func(command: CommandModel) -> void: finished.append(command.describe()))

	controller.toggle_gripper()
	assert_bool(gripper.is_gripping()).is_false()  # queued, not started
	_run_until_settled(controller)
	assert_bool(gripper.is_gripping()).is_true()

	controller.toggle_gripper()
	_run_until_settled(controller)
	assert_bool(gripper.is_gripping()).is_false()

	assert_array(finished).is_equal(["SetGripper closed=true", "SetGripper closed=false"])


func test_toggle_gripper_without_an_effector_does_nothing() -> void:
	var controller := RobotController.new(ArmModel.new())
	controller.toggle_gripper()
	assert_bool(controller.queue().is_idle()).is_true()
