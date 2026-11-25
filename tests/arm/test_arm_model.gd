extends GdUnitTestSuite

## Unit tests for the scene-free ArmModel aggregate (domain layer).


func _make_joint(axis: Vector3, angle: float) -> RevoluteJointModel:
	var joint := RevoluteJointModel.new()
	joint.configure(axis, -360, 360, 120, angle)
	return joint


func test_joint_angles_reports_in_order() -> void:
	var arm := ArmModel.new()
	arm.add_joint(_make_joint(Vector3(0, 1, 0), 10))
	arm.add_joint(_make_joint(Vector3(0, 0, 1), 20))
	assert_array(arm.joint_angles()).is_equal([10.0, 20.0])


func test_add_joint_stores_segment_offset_on_joint() -> void:
	var arm := ArmModel.new()
	arm.add_joint(_make_joint(Vector3(0, 0, 1), 0), Vector3(0, 1, 0))
	assert_int(arm.joints.size()).is_equal(1)
	assert_vector(arm.joints[0].segment_offset).is_equal(Vector3(0, 1, 0))


func test_revolute_joint_attaches_its_own_limit_sensor() -> void:
	# Sensors belong on the joint, not the arm: a revolute joint brings its
	# limit sensor with it before it is ever added to an arm.
	var shoulder := _make_joint(Vector3(0, 0, 1), 0)
	shoulder.name = "shoulder"
	assert_int(shoulder.sensors.size()).is_equal(1)

	var messages: Array[String] = []
	shoulder.sensors[0].triggered.connect(func(message: String) -> void: messages.append(message))
	shoulder.set_target(360)
	shoulder.advance(10.0)
	assert_array(messages).is_equal(["shoulder at max limit"])


func test_advance_ticks_moving_joint() -> void:
	var arm := ArmModel.new()
	var joint := _make_joint(Vector3(0, 0, 1), 0)
	joint.rotation_speed_deg = 90
	arm.add_joint(joint)
	joint.set_target(90)       # needs to move
	arm.advance(0.5)           # 90 deg/s * 0.5 s = 45 deg
	assert_float(joint.get_angle()).is_equal_approx(45.0, 0.0001)


func test_advance_ticks_moving_effector() -> void:
	var arm := ArmModel.new()
	var gripper := ParallelGripperModel.new()
	gripper.configure(1.0)
	arm.set_effector(gripper)
	gripper.grip()  # target 1.0, currently 0.0 -> moving
	arm.advance(0.5)
	assert_float(gripper.closure).is_equal_approx(0.5, 0.0001)


func test_is_settled_reflects_motion() -> void:
	var arm := ArmModel.new()
	var joint := _make_joint(Vector3(0, 0, 1), 0)
	arm.add_joint(joint)
	assert_bool(arm.is_settled()).is_true()
	joint.set_target(45)
	assert_bool(arm.is_settled()).is_false()


func test_end_effector_transform_uses_kinematics_strategy() -> void:
	var arm := ArmModel.new()
	arm.set_kinematics(ForwardKinematicsModel.new())
	arm.tip_offset = Vector3(0, 2, 0)
	assert_vector(arm.end_effector_transform().origin).is_equal_approx(Vector3(0, 2, 0), Vector3(0.0001, 0.0001, 0.0001))


func test_set_effector_leaves_tip_offset_alone() -> void:
	# The tip offset is arm geometry; attaching an effector must not reset it.
	var arm := ArmModel.new()
	arm.tip_offset = Vector3(0, 2, 0)
	arm.set_effector(ParallelGripperModel.new())
	assert_vector(arm.tip_offset).is_equal(Vector3(0, 2, 0))


func test_arm_and_its_parts_are_freed_when_released() -> void:
	# Regression: the arm used to relay its parts' signals through lambdas that
	# captured the arm, so arm and joints referenced each other and leaked.
	var arm := ArmModel.new()
	var joint := _make_joint(Vector3(0, 0, 1), 0)
	var gripper := ParallelGripperModel.new()
	arm.add_joint(joint)
	arm.set_effector(gripper)

	var arm_ref: WeakRef = weakref(arm)
	var joint_ref: WeakRef = weakref(joint)
	var gripper_ref: WeakRef = weakref(gripper)
	arm = null
	joint = null
	gripper = null

	assert_object(arm_ref.get_ref()).is_null()
	assert_object(joint_ref.get_ref()).is_null()
	assert_object(gripper_ref.get_ref()).is_null()
