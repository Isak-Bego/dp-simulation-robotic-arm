extends GdUnitTestSuite

## End-to-end integration test for the whole arm, driven exactly like the running
## app but WITHOUT any 3D scene. It assembles a multi-joint ArmModel plus a
## gripper, feeds commands through the sequenced CommandQueue, and runs the same
## `queue.update()` + `arm.advance()` loop the controller runs each frame. This
## is only possible because the domain is the authoritative source of truth.

const DT := 1.0 / 60.0


## A two-link planar arm (both joints about +Z) with a gripper at the tip.
## At rest the tip is at (2, 0, 0): base pivot -> 1 unit link -> 1 unit tip.
func _build_arm() -> ArmModel:
	var arm := ArmModel.new()

	var base_joint := RevoluteJoint.new()
	base_joint.configure(Vector3(0, 0, 1), -180, 180, 90, 0)
	arm.add_joint(base_joint, Vector3.ZERO)

	var elbow_joint := RevoluteJoint.new()
	elbow_joint.configure(Vector3(0, 0, 1), -180, 180, 90, 0)
	arm.add_joint(elbow_joint, Vector3(1, 0, 0))

	arm.tip_offset = Vector3(1, 0, 0)

	var gripper := ParallelGripperModel.new()
	gripper.configure(2.0)
	arm.set_effector(gripper, Vector3.ZERO)

	arm.set_kinematics(ForwardKinematics.new())
	return arm


## Run the controller's per-frame loop until the queue is idle and the arm has
## settled (bounded so a bug can't hang the test).
func _run_until_settled(arm: ArmModel, queue: CommandQueue, max_steps: int = 2000) -> void:
	var step := 0
	while step < max_steps and (not queue.is_idle() or not arm.is_settled()):
		queue.update()
		arm.advance(DT)
		step += 1


func test_queued_commands_drive_arm_to_expected_pose() -> void:
	var arm := _build_arm()
	var queue := CommandQueue.new()

	var finished: Array = []
	queue.command_finished.connect(func(c: Command) -> void: finished.append(c.describe()))

	# A sequence: swing the base to +90, the elbow to -90, then close the gripper.
	queue.enqueue(RotateJointCommand.new(arm.joints[0], 90))
	queue.enqueue(RotateJointCommand.new(arm.joints[1], -90))
	queue.enqueue(SetGripperCommand.new(arm.effector, true))

	_run_until_settled(arm, queue)

	# Joints reached their targets, in order.
	assert_array(arm.joint_angles()).is_equal([90.0, -90.0])
	assert_int(finished.size()).is_equal(3)
	assert_str(finished[0]).contains("RotateJoint")
	assert_str(finished[2]).contains("SetGripper")

	# Forward kinematics agrees with the hand-computed tip position.
	assert_vector(arm.end_effector_transform().origin) \
		.is_equal_approx(Vector3(1, 1, 0), Vector3(0.001, 0.001, 0.001))

	# Gripper ended up closed.
	assert_bool(arm.effector.is_gripping()).is_true()
	assert_float((arm.effector as ParallelGripperModel).closure).is_equal_approx(1.0, 0.0001)


func test_commands_do_not_run_out_of_order() -> void:
	# The elbow command must not even start until the base command has finished.
	var arm := _build_arm()
	var queue := CommandQueue.new()

	queue.enqueue(RotateJointCommand.new(arm.joints[0], 90))
	queue.enqueue(RotateJointCommand.new(arm.joints[1], 45))

	# Advance a single frame: only the first command has started.
	queue.update()
	arm.advance(DT)

	assert_bool(arm.joints[0].get_angle() > 0.0).is_true()  # base is moving
	assert_float(arm.joints[1].get_angle()).is_equal(0.0)   # elbow hasn't started

	_run_until_settled(arm, queue)
	assert_array(arm.joint_angles()).is_equal([90.0, 45.0])
