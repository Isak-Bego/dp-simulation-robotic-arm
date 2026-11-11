extends GdUnitTestSuite

## Unit tests for the scene-free ArmModel aggregate (domain layer).


func _make_joint(axis: Vector3, angle: float) -> JointModel:
	var joint := JointModel.new()
	joint.configure(axis, -360, 360, 120, angle)
	return joint


func test_joint_angles_reports_in_order() -> void:
	var arm := ArmModel.new()
	arm.add_joint(_make_joint(Vector3(0, 1, 0), 10))
	arm.add_joint(_make_joint(Vector3(0, 0, 1), 20))
	assert_array(arm.joint_angles()).is_equal([10.0, 20.0])


func test_add_joint_tracks_segment_offsets() -> void:
	var arm := ArmModel.new()
	arm.add_joint(_make_joint(Vector3(0, 0, 1), 0), Vector3(0, 1, 0))
	assert_int(arm.joints.size()).is_equal(1)
	assert_vector(arm.segment_offsets[0]).is_equal(Vector3(0, 1, 0))


func test_advance_ticks_moving_effector() -> void:
	var arm := ArmModel.new()
	var gripper := ParallelGripperModel.new()
	gripper.configure(1.0)
	arm.set_effector(gripper)
	gripper.grip()  # target 1.0, currently 0.0 -> moving
	arm.advance(0.5)
	assert_float(gripper.closure).is_equal_approx(0.5, 0.0001)


func test_end_effector_transform_uses_kinematics_strategy() -> void:
	var arm := ArmModel.new()
	arm.set_kinematics(ForwardKinematics.new())
	arm.tip_offset = Vector3(0, 2, 0)
	assert_vector(arm.end_effector_transform().origin).is_equal_approx(Vector3(0, 2, 0), Vector3(0.0001, 0.0001, 0.0001))
