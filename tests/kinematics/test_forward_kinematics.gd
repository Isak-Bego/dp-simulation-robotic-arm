extends GdUnitTestSuite

## Unit tests for the ForwardKinematicsModel strategy (domain layer).

const EPS := Vector3(0.0001, 0.0001, 0.0001)


func _joint(axis: Vector3, angle: float) -> RevoluteJointModel:
	var joint := RevoluteJointModel.new()
	joint.configure(axis, -360, 360, 120, angle)
	return joint


func test_tip_offset_only() -> void:
	var arm := ArmModel.new()
	arm.set_kinematics(ForwardKinematicsModel.new())
	arm.tip_offset = Vector3(0, 1, 0)
	assert_vector(arm.end_effector_transform().origin).is_equal_approx(Vector3(0, 1, 0), EPS)


func test_single_joint_rotates_tip() -> void:
	# One joint rotating +90 deg about Z, with the effector 1 unit along local X.
	# After the rotation local +X maps to +Y, so the tip ends at (0, 1, 0).
	var arm := ArmModel.new()
	arm.set_kinematics(ForwardKinematicsModel.new())
	arm.add_joint(_joint(Vector3(0, 0, 1), 90), Vector3.ZERO)
	arm.tip_offset = Vector3(1, 0, 0)
	assert_vector(arm.end_effector_transform().origin).is_equal_approx(Vector3(0, 1, 0), EPS)


func test_segment_offset_before_rotation() -> void:
	# JointModel sits 1 unit up the Y axis, then rotates 90 deg about Z; tip 1 along X.
	var arm := ArmModel.new()
	arm.set_kinematics(ForwardKinematicsModel.new())
	arm.add_joint(_joint(Vector3(0, 0, 1), 90), Vector3(0, 1, 0))
	arm.tip_offset = Vector3(1, 0, 0)
	assert_vector(arm.end_effector_transform().origin).is_equal_approx(Vector3(0, 2, 0), EPS)
