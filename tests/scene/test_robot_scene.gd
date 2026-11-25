extends GdUnitTestSuite

## Scene-level tests: the REAL robot scene (base.tscn) with its controller, views
## and UI, driven the way a user drives it (mouse on the sliders, key actions).
##
## The domain suites prove the logic in isolation; this suite proves the wiring
## between the layers, which is where the bugs it guards against lived:
##   * the kinematics must agree with what is actually drawn,
##   * a slider drag must produce one command, not one per pixel,
##   * a queued command must reach its angle even while a jog key is held,
##   * the gripper button must follow the model,
##   * the UI must find its controller wherever the robot scene is placed.
##
## Frames run in real time here, so nothing asserts on frame counts: every wait
## is "until this is true, at most N seconds".

const ROBOT_SCENE := "res://base.tscn"
const TOLERANCE := Vector3(0.0001, 0.0001, 0.0001)

var _runner: GdUnitSceneRunner
var _robot: RobotScene


func after_test() -> void:
	# Never leave a key held for the next test.
	for action: String in ["rotate_up", "rotate_down", "rotate_clockwise", "rotate_counter_clockwise", "toggle_gripper"]:
		Input.action_release(action)


# --- Helpers -----------------------------------------------------------------

## Load the robot and wait until the robot scene has built the arm and the
## panels (which wait one frame for it) have built AND laid out their controls,
## so the controls have real on-screen rectangles for the mouse to aim at.
func _start_robot(scene: Variant = ROBOT_SCENE) -> void:
	_runner = scene_runner(scene)
	_runner.set_time_factor(8.0)
	var root := _runner.scene()
	_robot = (root if root is RobotScene else root.get_node("Robot")) as RobotScene
	await _wait_until(
		func() -> bool: return not _sliders().is_empty() and _slider_for(0).size.x > 0.0,
		"the joint panel to be built and laid out")
	await _wait_frames(2)


## Wait until `condition` is true; fail (and return false) after `timeout_s`.
func _wait_until(condition: Callable, what: String, timeout_s: float = 10.0) -> bool:
	var deadline := Time.get_ticks_msec() + int(timeout_s * 1000.0)
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			fail("Timed out after %.0f s waiting for %s." % [timeout_s, what])
			return false
		await get_tree().process_frame
	return true


func _wait_frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _controller() -> RobotController:
	return _robot.controller()


func _queue() -> CommandQueue:
	return _controller().queue()


func _arm() -> ArmModel:
	return _controller().arm()


func _joint_view(path: String) -> RevoluteRobotJoint:
	return _robot.get_node(path) as RevoluteRobotJoint


func _sliders() -> Array[Node]:
	return _robot.get_node("JointAnglePanel").find_children("*", "HSlider", true, false)


func _slider_for(joint_index: int) -> HSlider:
	return _sliders()[joint_index] as HSlider


func _gripper_button() -> Button:
	return _robot.get_node("JointAnglePanel").find_children("*", "Button", true, false)[0] as Button


## The text of the panel's tip-position readout.
func _tip_readout() -> String:
	for label: Label in _robot.get_node("JointAnglePanel").find_children("*", "Label", true, false):
		if label.text.begins_with("Tip position"):
			return label.text
	return ""


func _tip_text(tip: Vector3) -> String:
	return "Tip position: (%.2f, %.2f, %.2f)" % [tip.x, tip.y, tip.z]


func _event_log_text() -> String:
	var lines: Array[String] = []
	for label: Label in _robot.get_node("EventLog").find_children("*", "Label", true, false):
		lines.append(label.text)
	return "\n".join(lines)


## Where the mouse must be to put the slider's handle at `angle_deg`.
func _slider_point(slider: HSlider, angle_deg: float) -> Vector2:
	var rect := slider.get_global_rect()
	var ratio := inverse_lerp(slider.min_value, slider.max_value, angle_deg)
	# The handle travels over the track minus its own width; aim inside that.
	var grabber_width := float(slider.get_theme_icon("grabber").get_width())
	var x := rect.position.x + grabber_width * 0.5 + ratio * (rect.size.x - grabber_width)
	return Vector2(x, rect.get_center().y)


## Drag a slider with the mouse, like a user: press on the handle, move in
## `steps` small motions to the target angle, release. Returns the greatest
## number of commands that were ever waiting in the queue during the drag.
func _drag_slider(slider: HSlider, to_angle_deg: float, steps: int = 20) -> int:
	var from := _slider_point(slider, slider.value)
	var to := _slider_point(slider, to_angle_deg)
	var most_pending := 0

	_runner.simulate_mouse_move(from)
	await _runner.await_input_processed()
	_runner.simulate_mouse_button_press(MOUSE_BUTTON_LEFT)
	await _runner.await_input_processed()
	for step in range(1, steps + 1):
		_runner.simulate_mouse_move(from.lerp(to, float(step) / steps))
		await _runner.await_input_processed()
		most_pending = maxi(most_pending, _queue().pending())
	_runner.simulate_mouse_button_release(MOUSE_BUTTON_LEFT)
	await _runner.await_input_processed()
	return maxi(most_pending, _queue().pending())


# --- Wiring ------------------------------------------------------------------

func test_views_are_bound_to_the_arm_models() -> void:
	await _start_robot()

	assert_int(_arm().joints.size()).is_equal(3)
	assert_array(_arm().joint_angles()).is_equal([141.0, 48.0, 79.0])
	assert_object(_joint_view("YJointPivot").model()).is_same(_arm().joints[0])
	assert_object(_joint_view("YJointPivot/ZJointPivot1").model()).is_same(_arm().joints[1])
	assert_object(_joint_view("YJointPivot/ZJointPivot1/ZJointPivot2").model()).is_same(_arm().joints[2])
	assert_str(_arm().joints[1].name).is_equal("ZJointPivot1")
	assert_object(_arm().effector).is_not_null()
	assert_int(_arm().sensors.size()).is_equal(3)


func test_kinematics_matches_the_drawn_scene_before_and_after_a_move() -> void:
	await _start_robot()
	var gripper := RobotScene.find_end_effector(_robot)

	# The domain computes the tip in the robot's own space; compare it with
	# where the scene actually puts the gripper node.
	var drawn := func() -> Vector3: return _robot.to_local(gripper.global_position)
	assert_vector(_arm().end_effector_transform().origin).is_equal_approx(drawn.call(), TOLERANCE)

	_controller().submit(RotateJointCommand.new(_arm().joints[0] as RevoluteJoint, 20))
	_controller().submit(RotateJointCommand.new(_arm().joints[1] as RevoluteJoint, -35))
	_controller().submit(RotateJointCommand.new(_arm().joints[2] as RevoluteJoint, 60))
	await _wait_until(func() -> bool: return _queue().is_idle() and _arm().is_settled(), "the arm to finish moving")

	assert_array(_arm().joint_angles()).is_equal([20.0, -35.0, 60.0])
	assert_vector(_arm().end_effector_transform().origin).is_equal_approx(drawn.call(), TOLERANCE)


func test_panel_shows_the_tip_position_from_the_kinematics() -> void:
	await _start_robot()

	# The readout is what the arm's kinematics strategy computes. (That this is
	# also where the gripper is drawn is the test above.)
	var before := _tip_readout()
	assert_str(before).is_equal(_tip_text(_arm().end_effector_transform().origin))

	_controller().submit(RotateJointCommand.new(_arm().joints[1] as RevoluteJoint, -35))
	await _wait_until(func() -> bool: return _queue().is_idle() and _arm().is_settled(), "the arm to finish moving")

	# It follows the arm without being asked: it observes the joints.
	assert_str(_tip_readout()).is_not_equal(before)
	assert_str(_tip_readout()).is_equal(_tip_text(_arm().end_effector_transform().origin))


# --- Sliders -----------------------------------------------------------------

func test_slider_range_comes_from_the_model_limits() -> void:
	await _start_robot()
	var pitch := _arm().joints[1] as RevoluteJoint
	var slider := _slider_for(1)
	assert_float(slider.min_value).is_equal(pitch.min_angle_deg)
	assert_float(slider.max_value).is_equal(pitch.max_angle_deg)
	assert_float(slider.value).is_equal_approx(pitch.get_angle(), 0.05)


func test_slider_drag_submits_one_command_on_release() -> void:
	# Regression: every intermediate slider value used to become its own queued
	# command, so a quick drag left a backlog that replayed long after release.
	await _start_robot()
	var pitch := _arm().joints[1] as RevoluteJoint

	var started: Array[String] = []
	_queue().command_started.connect(func(command: Command) -> void: started.append(command.describe()))

	var most_pending := await _drag_slider(_slider_for(1), -50.0)

	assert_int(most_pending).is_less_equal(1)
	await _wait_until(func() -> bool: return _queue().is_idle() and _arm().is_settled(), "the drag's command to finish")

	assert_int(started.size()).is_equal(1)
	assert_str(started[0]).starts_with("RotateJoint ZJointPivot1 -> ")
	# The mouse lands within a pixel of the target; one pixel is about 1.2 deg here.
	assert_float(pitch.get_angle()).is_equal_approx(-50.0, 2.5)
	# Once released, the handle goes back to showing the joint's real angle.
	assert_float(_slider_for(1).value).is_equal_approx(pitch.get_angle(), 0.05)


func test_joint_does_not_move_until_the_slider_is_released() -> void:
	await _start_robot()
	var pitch := _arm().joints[1] as RevoluteJoint
	var slider := _slider_for(1)
	var from := _slider_point(slider, slider.value)

	_runner.simulate_mouse_move(from)
	await _runner.await_input_processed()
	_runner.simulate_mouse_button_press(MOUSE_BUTTON_LEFT)
	await _runner.await_input_processed()
	_runner.simulate_mouse_move(_slider_point(slider, -50.0))
	await _runner.await_input_processed()
	await _wait_frames(10)

	assert_float(pitch.get_angle()).is_equal(48.0)        # still where it was
	assert_bool(_queue().is_idle()).is_true()
	assert_float(slider.value).is_less(0.0)               # the handle did move

	_runner.simulate_mouse_button_release(MOUSE_BUTTON_LEFT)
	await _runner.await_input_processed()
	await _wait_until(func() -> bool: return _queue().is_idle() and _arm().is_settled(), "the released drag to finish")
	assert_float(pitch.get_angle()).is_less(0.0)


# --- Commands versus jogging -------------------------------------------------

func test_jog_key_moves_the_joint_when_no_command_is_running() -> void:
	await _start_robot()
	var pitch := _arm().joints[1] as RevoluteJoint

	_runner.simulate_action_press("rotate_up")
	await _wait_until(func() -> bool: return pitch.get_angle() > 60.0, "the jog to move the pitch joint")
	_runner.simulate_action_release("rotate_up")
	await _wait_until(func() -> bool: return _arm().is_settled(), "the joint to stop after release")

	assert_float(pitch.get_angle()).is_greater(60.0)


func test_held_jog_key_does_not_hijack_a_running_command() -> void:
	# Regression: jogging wrote the same target the command had set, and the
	# command counted as done when the joint stopped. Holding "up" during a
	# move to -50 ended at +120 with the command logged as done.
	await _start_robot()
	var pitch := _arm().joints[1] as RevoluteJoint

	# The angle at the moment the command is reported done is what matters.
	var finished: Array[String] = []
	var angle_when_done := [NAN]
	_queue().command_finished.connect(func(command: Command) -> void:
		finished.append(command.describe())
		angle_when_done[0] = pitch.get_angle())

	_runner.simulate_action_press("rotate_up")
	await _runner.await_input_processed()
	_controller().submit(RotateJointCommand.new(pitch, -50))
	await _wait_until(func() -> bool: return not finished.is_empty(), "the command to finish")

	assert_float(angle_when_done[0]).is_equal(-50.0)
	assert_str(finished[0]).is_equal("RotateJoint ZJointPivot1 -> -50.0 deg")

	# With the command finished the still-held key takes over again.
	await _wait_until(func() -> bool: return pitch.get_angle() > -40.0, "jogging to resume after the command")
	_runner.simulate_action_release("rotate_up")


func test_jogging_another_joint_is_allowed_during_a_command() -> void:
	await _start_robot()
	var yaw := _arm().joints[0] as RevoluteJoint
	var pitch := _arm().joints[1] as RevoluteJoint

	_controller().submit(RotateJointCommand.new(pitch, -50))
	_runner.simulate_action_press("rotate_clockwise")
	await _wait_until(func() -> bool: return _queue().is_idle() and pitch.get_angle() == -50.0, "the pitch command to finish")
	_runner.simulate_action_release("rotate_clockwise")

	assert_float(yaw.get_angle()).is_greater(141.0)


# --- Gripper -----------------------------------------------------------------

func test_gripper_button_follows_a_toggle_from_the_keyboard() -> void:
	# Regression: the button only changed when it was clicked itself.
	await _start_robot()
	var button := _gripper_button()
	assert_bool(button.button_pressed).is_false()
	assert_str(button.text).is_equal("Close gripper")

	_runner.simulate_action_press("toggle_gripper")
	await _runner.await_input_processed()
	_runner.simulate_action_release("toggle_gripper")
	await _wait_until(func() -> bool: return _arm().effector.is_gripping(), "the gripper to be told to close")
	await _wait_frames(1)

	assert_bool(button.button_pressed).is_true()
	assert_str(button.text).is_equal("Open gripper")


func test_gripper_button_click_goes_through_the_queue() -> void:
	await _start_robot()
	var button := _gripper_button()

	_runner.simulate_mouse_move(button.get_global_rect().get_center())
	await _runner.await_input_processed()
	_runner.simulate_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	await _runner.await_input_processed()

	await _wait_until(func() -> bool: return _arm().effector.is_gripping() and _queue().is_idle(), "the gripper to close")
	assert_str(_event_log_text()).contains("done: SetGripper closed=true")
	assert_str(button.text).is_equal("Open gripper")


# --- Event log ---------------------------------------------------------------

func test_event_log_names_the_joint_that_hit_its_limit() -> void:
	await _start_robot()
	_controller().submit(RotateJointCommand.new(_arm().joints[1] as RevoluteJoint, 500))  # limit is 120
	await _wait_until(func() -> bool: return _queue().is_idle() and _arm().is_settled(), "the joint to reach its limit")
	await _wait_frames(1)

	var text := _event_log_text()
	assert_str(text).contains("> RotateJoint ZJointPivot1 -> 500.0 deg")
	assert_str(text).contains("! ZJointPivot1 at max limit")
	assert_str(text).contains("done: RotateJoint ZJointPivot1 -> 500.0 deg")


# --- Placement ---------------------------------------------------------------

func test_ui_reaches_its_controller_when_the_robot_is_nested_in_another_scene() -> void:
	# Regression: the panels looked the controller up through the tree's current
	# scene. With the robot placed inside a larger scene they silently bypassed
	# the queue and the event log stayed empty.
	# The runner only frees scenes it loaded itself, so this one is auto-freed.
	var world: Node3D = auto_free(Node3D.new())
	world.name = "World"
	var robot := (load(ROBOT_SCENE) as PackedScene).instantiate()
	robot.name = "Robot"
	world.add_child(robot)
	await _start_robot(world)

	var started: Array[String] = []
	_queue().command_started.connect(func(command: Command) -> void: started.append(command.describe()))

	await _drag_slider(_slider_for(2), 10.0)
	await _wait_until(func() -> bool: return _queue().is_idle() and _arm().is_settled(), "the nested robot to finish moving")

	assert_int(started.size()).is_equal(1)
	assert_str(_event_log_text()).contains("done: RotateJoint ZJointPivot2 -> ")
	assert_float((_arm().joints[2] as RevoluteJoint).get_angle()).is_equal_approx(10.0, 2.0)


# --- Scene layout checks -----------------------------------------------------

func test_joints_that_do_not_form_one_chain_are_reported() -> void:
	# Two joints side by side under the root instead of one inside the other.
	var root: Node3D = auto_free(Node3D.new())
	root.name = "Root"
	var first := RevoluteRobotJoint.new()
	first.name = "First"
	var second := RevoluteRobotJoint.new()
	second.name = "Second"
	root.add_child(first)
	root.add_child(second)

	await assert_error(func() -> void: RobotScene.build_arm_model(root)).is_push_error(
		"RobotScene: 'Second' must be a direct child of 'First' (the arm is a single serial chain); kinematics will not match the scene.")


func test_joint_rotated_at_rest_is_reported() -> void:
	var root: Node3D = auto_free(Node3D.new())
	root.name = "Root"
	var joint := RevoluteRobotJoint.new()
	joint.name = "Tilted"
	joint.rotation_degrees = Vector3(0, 0, 30)
	root.add_child(joint)

	await assert_error(func() -> void: RobotScene.build_arm_model(root)).is_push_error(
		"RobotScene: 'Tilted' is rotated or scaled at rest; only its position is used as the link offset, so kinematics will not match the scene.")


func test_ui_node_outside_a_robot_scene_is_reported() -> void:
	var not_a_robot: Node = auto_free(Node.new())
	not_a_robot.name = "Plain"
	var panel := Node.new()
	panel.name = "Panel"
	not_a_robot.add_child(panel)
	panel.owner = not_a_robot

	var found: Array = [panel]
	await assert_error(func() -> void: found[0] = RobotScene.find_controller(panel)).is_push_error(
		"RobotScene: 'Plain' (owner of 'Panel') is not a RobotScene, so it has no controller.")
	assert_object(found[0]).is_null()


func test_ui_node_without_an_owner_is_reported() -> void:
	var panel: Node = auto_free(Node.new())
	panel.name = "Panel"

	var found: Array = [panel]
	await assert_error(func() -> void: found[0] = RobotScene.find_controller(panel)).is_push_error(
		"RobotScene: 'Panel' has no owner, so it cannot find its controller.")
	assert_object(found[0]).is_null()
