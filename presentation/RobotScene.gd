class_name RobotScene
extends Node3D

## Root of the robot scene (presentation layer) and the composition root.
##
## On ready it builds the AUTHORITATIVE ArmModel from the scene, binds every
## view to the model instance the arm now owns, and hands the arm to a
## RobotController. From then on it only does what needs a scene: each frame it
## reads the keyboard, passes that intent to the controller and lets the
## controller step the simulation. The views re-render from the models'
## `changed` signals.
##
## This is where the dependency is inverted. The scene is treated as a
## *blueprint* (structure, geometry and per-joint configuration authored in the
## editor); the domain `ArmModel` becomes the single source of truth, and the
## views are pure renderers bound to it. After `_ready` runs, nothing in the
## scene "owns" state.

# Assigned in the scene. The yaw joint jogs left/right, the pitch joint up/down.
@export var yaw_joint_path: NodePath
@export var pitch_joint_path: NodePath

@onready var _yaw_joint: RobotJoint = get_node_or_null(yaw_joint_path) as RobotJoint
@onready var _pitch_joint: RobotJoint = get_node_or_null(pitch_joint_path) as RobotJoint

var _controller: RobotController


func _ready() -> void:
	var arm := build_arm_model(self)
	arm.set_kinematics(ForwardKinematics.new())
	if arm.effector == null:
		push_warning("RobotScene: no EndEffector found, gripper input is disabled.")
	_controller = RobotController.new(arm)


## The controller of this robot. The UI hands its commands to it.
func controller() -> RobotController:
	return _controller


func _process(delta: float) -> void:
	_jog(_yaw_joint, Input.get_axis("rotate_counter_clockwise", "rotate_clockwise"), delta)
	_jog(_pitch_joint, Input.get_axis("rotate_down", "rotate_up"), delta)
	if Input.is_action_just_pressed("toggle_gripper"):
		_controller.toggle_gripper()
	_controller.update(delta)


func _jog(view: RobotJoint, direction: float, delta: float) -> void:
	if view != null:
		_controller.jog(view.model(), direction, delta)


static func collect_joints(root: Node) -> Array[RobotJoint]:
	var joints: Array[RobotJoint] = []
	_collect_joints(root, joints)
	return joints


static func _collect_joints(node: Node, out: Array[RobotJoint]) -> void:
	if node == null:
		return
	for child in node.get_children():
		if child is RobotJoint:
			out.append(child)
		_collect_joints(child, out)


static func find_end_effector(root: Node) -> EndEffector:
	if root == null:
		return null
	for child in root.get_children():
		if child is EndEffector:
			return child
		var found := find_end_effector(child)
		if found != null:
			return found
	return null


## Build the authoritative ArmModel from the scene blueprint. Each joint view's
## editor configuration becomes a domain RevoluteJoint, its local position becomes
## that joint's segment offset, and the view is bound to the created model.
##
## The domain models the arm as ONE serial chain whose links are pure offsets.
## That only matches the scene if every joint is a direct child of the previous
## one (the first a direct child of `root`) and is not rotated at rest. Those
## assumptions are checked here and reported, because breaking them would make
## the kinematics silently disagree with what is drawn.
static func build_arm_model(root: Node) -> ArmModel:
	var arm := ArmModel.new()

	var parent: Node = root
	for view in collect_joints(root):
		_check_link(view, parent)
		var joint := RevoluteJoint.new()
		joint.name = String(view.name)
		joint.configure(
			view.rotation_axis,
			view.min_angle_deg,
			view.max_angle_deg,
			view.rotation_speed_deg,
			view.initial_angle_deg)
		arm.add_joint(joint, view.position)
		view.bind(joint)
		parent = view

	var effector_view := find_end_effector(root)
	if effector_view != null:
		_check_link(effector_view, parent)
		var effector_model := effector_view.create_model()
		arm.set_effector(effector_model)
		arm.tip_offset = effector_view.position
		effector_view.bind(effector_model)

	return arm


## The controller a UI node belongs to: that of the RobotScene the node was
## saved in (its `owner`, the root of that scene file). Unlike
## `get_tree().current_scene`, this stays correct when the robot scene is
## instanced inside a larger scene.
##
## A UI node that is not part of a robot scene is a wiring mistake and is
## reported rather than worked around.
static func find_controller(ui_node: Node) -> RobotController:
	if ui_node.owner == null:
		push_error("RobotScene: '%s' has no owner, so it cannot find its controller." % ui_node.name)
		return null
	var robot := ui_node.owner as RobotScene
	if robot == null:
		push_error("RobotScene: '%s' (owner of '%s') is not a RobotScene, so it has no controller." % [ui_node.owner.name, ui_node.name])
		return null
	return robot.controller()


static func _check_link(view: Node3D, expected_parent: Node) -> void:
	if view.get_parent() != expected_parent:
		push_error("RobotScene: '%s' must be a direct child of '%s' (the arm is a single serial chain); kinematics will not match the scene." % [view.name, expected_parent.name])
	if not view.basis.is_equal_approx(Basis.IDENTITY):
		push_error("RobotScene: '%s' is rotated or scaled at rest; only its position is used as the link offset, so kinematics will not match the scene." % view.name)
