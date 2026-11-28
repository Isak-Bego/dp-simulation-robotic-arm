extends GdUnitTestSuite

## Stand-in for physics: the arm "touches a wall" past 30 degrees.
class WallAt30 extends CollisionCheckerModel:
	var joint: RevoluteJointModel
	func is_blocked() -> bool:
		return joint.get_angle() > 30.0
	func describe_contact() -> String:
		return "wall at 30 deg"


var _arm: ArmModel
var _joint: RevoluteJointModel


func before_test() -> void:
	_joint = RevoluteJointModel.new()
	_joint.configure(Vector3.UP, -180.0, 180.0, 90.0)
	_arm = ArmModel.new()
	_arm.add_joint(_joint)
	var wall := WallAt30.new()
	wall.joint = _joint
	_arm.set_collision_checker(wall)


func _run(seconds: float) -> void:
	for i in int(seconds * 60.0):
		_arm.advance(1.0 / 60.0)


func test_joint_stops_before_the_wall() -> void:
	_joint.set_target(90.0)
	_run(2.0)
	assert_float(_joint.get_angle()).is_less_equal(30.0)
	assert_bool(_joint.blocked).is_true()
	assert_bool(_joint.is_moving()).is_false()


func test_rotate_command_finishes_when_blocked() -> void:
	var command := RotateJointCommandModel.new(_joint, 90.0)
	command.start()
	_run(2.0)
	assert_bool(command.is_done()).is_true()


func test_joint_is_free_after_moving_away() -> void:
	_joint.set_target(90.0)
	_run(2.0)
	_joint.set_target(0.0)
	_run(0.1)
	assert_bool(_joint.blocked).is_false()
