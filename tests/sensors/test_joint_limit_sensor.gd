extends GdUnitTestSuite

## Unit tests for the JointLimitSensor (Observer pattern, domain layer).
##
## The sensor is event-driven: it subscribes to the joint's `changed` signal in
## its constructor, so simply moving the joint triggers it - no polling.


func _joint() -> RevoluteJoint:
	var joint := RevoluteJoint.new()
	joint.configure(Vector3(0, 0, 1), -90, 90, 120, 0)
	return joint


func test_emits_limit_reached_at_max() -> void:
	var joint := _joint()
	var sensor := JointLimitSensor.new(joint)
	var events: Array = []
	sensor.limit_reached.connect(func(at_max: bool) -> void: events.append(at_max))

	joint.set_angle(90)

	assert_int(events.size()).is_equal(1)
	assert_bool(events[0]).is_true()


func test_does_not_re_emit_while_staying_at_limit() -> void:
	var joint := _joint()
	var sensor := JointLimitSensor.new(joint)
	var count := [0]
	sensor.limit_reached.connect(func(_at_max: bool) -> void: count[0] += 1)

	joint.set_angle(90)
	joint.set_angle(90)  # still at the limit -> must not fire again.

	assert_int(count[0]).is_equal(1)


func test_emits_limit_left_when_moving_off_limit() -> void:
	var joint := _joint()
	var sensor := JointLimitSensor.new(joint)
	var left := [0]
	sensor.limit_left.connect(func() -> void: left[0] += 1)

	joint.set_angle(90)  # enters the limit
	joint.set_angle(0)   # leaves the limit

	assert_int(left[0]).is_equal(1)


func test_exposes_the_joint_it_watches() -> void:
	var joint := _joint()
	joint.name = "elbow"
	var sensor := JointLimitSensor.new(joint)
	assert_object(sensor.joint()).is_same(joint)
	assert_str(sensor.joint().name).is_equal("elbow")
