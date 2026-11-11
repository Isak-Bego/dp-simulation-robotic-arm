extends GdUnitTestSuite

## Unit tests for the JointLimitSensor (Observer pattern, domain layer).


func _joint() -> JointModel:
	var joint := JointModel.new()
	joint.configure(Vector3(0, 0, 1), -90, 90, 120, 0)
	return joint


func test_emits_limit_reached_at_max() -> void:
	var joint := _joint()
	var sensor := JointLimitSensor.new(joint)
	var events: Array = []
	sensor.limit_reached.connect(func(at_max: bool) -> void: events.append(at_max))

	joint.set_angle(90)
	sensor.poll()

	assert_int(events.size()).is_equal(1)
	assert_bool(events[0]).is_true()


func test_does_not_re_emit_while_staying_at_limit() -> void:
	var joint := _joint()
	var sensor := JointLimitSensor.new(joint)
	var count := [0]
	sensor.limit_reached.connect(func(_at_max: bool) -> void: count[0] += 1)

	joint.set_angle(90)
	sensor.poll()
	sensor.poll()  # still at the limit -> must not fire again.

	assert_int(count[0]).is_equal(1)


func test_emits_limit_left_when_moving_off_limit() -> void:
	var joint := _joint()
	var sensor := JointLimitSensor.new(joint)
	var left := [0]
	sensor.limit_left.connect(func() -> void: left[0] += 1)

	joint.set_angle(90)
	sensor.poll()      # enters limit
	joint.set_angle(0)
	sensor.poll()      # leaves limit

	assert_int(left[0]).is_equal(1)
