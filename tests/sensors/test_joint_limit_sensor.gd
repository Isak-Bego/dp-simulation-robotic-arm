extends GdUnitTestSuite

## Unit tests for the JointLimitSensorModel (Observer pattern, domain layer).
##
## The sensor is event-driven: it subscribes to the joint's `changed` signal in
## its constructor, so simply moving the joint triggers it - no polling. It
## reports through the one signal every SensorModel has, `triggered(message)`.


func _joint() -> RevoluteJointModel:
	var joint := RevoluteJointModel.new()
	joint.name = "elbow"
	joint.configure(Vector3(0, 0, 1), -90, 90, 120, 0)
	return joint


## Collect everything a sensor reports. Listens through the base type on
## purpose: this is all a listener ever needs to know about a sensor.
##
## The caller must keep the sensor in a variable: a signal connection does not
## keep a sensor alive, so one that nobody holds is freed at once.
func _messages_of(sensor: SensorModel) -> Array[String]:
	var messages: Array[String] = []
	sensor.triggered.connect(func(message: String) -> void: messages.append(message))
	return messages


func test_reports_reaching_the_max_limit() -> void:
	var joint := _joint()
	var sensor := JointLimitSensorModel.new(joint)
	var messages := _messages_of(sensor)

	joint.set_angle(90)

	assert_array(messages).is_equal(["elbow at max limit"])


func test_reports_reaching_the_min_limit() -> void:
	var joint := _joint()
	var sensor := JointLimitSensorModel.new(joint)
	var messages := _messages_of(sensor)

	joint.set_angle(-90)

	assert_array(messages).is_equal(["elbow at min limit"])


func test_does_not_report_again_while_staying_at_limit() -> void:
	var joint := _joint()
	var sensor := JointLimitSensorModel.new(joint)
	var messages := _messages_of(sensor)

	joint.set_angle(90)
	joint.set_angle(90)  # still at the limit -> must not fire again.

	assert_int(messages.size()).is_equal(1)


func test_reports_leaving_the_limit() -> void:
	var joint := _joint()
	var sensor := JointLimitSensorModel.new(joint)
	var messages := _messages_of(sensor)

	joint.set_angle(90)  # enters the limit
	joint.set_angle(0)   # leaves the limit

	assert_array(messages).is_equal(["elbow at max limit", "elbow left limit"])


func test_reports_a_limit_reached_by_easing_toward_a_target() -> void:
	# The way it happens in the running app: a target is set and the joint
	# arrives over several steps. Only the arrival is an event.
	var joint := _joint()
	var sensor := JointLimitSensorModel.new(joint)
	var messages := _messages_of(sensor)

	joint.set_target(500)  # clamped to 90
	joint.advance(0.5)     # 60 deg: on the way
	assert_array(messages).is_empty()
	joint.advance(0.5)     # arrives at 90

	assert_array(messages).is_equal(["elbow at max limit"])
