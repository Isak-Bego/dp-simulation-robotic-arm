class_name RobotSceneView
extends Node3D

## Root of the robot scene (presentation layer) and the composition root.
##
## On ready it builds the AUTHORITATIVE ArmModel from the scene, binds every
## view to the model instance the arm now owns, and hands the arm to a
## RobotController. From then on it only does what needs a scene: each frame it
## lets the controller step the simulation. The views re-render from the models'
## `changed` signals.
##
## This is where the dependency is inverted. The scene is treated as a
## *blueprint* (structure, geometry and per-joint configuration authored in the
## editor); the domain `ArmModel` becomes the single source of truth, and the
## views are pure renderers bound to it. After `_ready` runs, nothing in the
## scene "owns" state.


## Physics layers the arm must never move into: the environment and the arm itself.
## Objects (balls) are left out on purpose: the arm is allowed to push them.
@export_flags_3d_physics var blocking_layers: int = 0b011

# Important: This script should be attached to the base of our robotic arm.
var _controller: RobotController
var _startup_checked := false
var _checker: PhysicsCollisionChecker

# Called once when the node enters the scene tree. It constructs the arm and then 
# passes it to the controller which is nice and make sense. 
func _ready() -> void:
	RobotConfig.apply(self)
	var arm := build_arm_model(self)
	arm.set_kinematics(ForwardKinematicsModel.new())
	_checker = PhysicsCollisionChecker.new(collect_link_bodies(self), blocking_layers)
	arm.set_collision_checker(_checker)
	if arm.effector == null:
		push_warning("RobotSceneView: no EndEffectorView found, gripper input is disabled.")
	_controller = RobotController.new(arm)


func _physics_process(delta: float) -> void:
	# Bodies are only registered with the physics space after the first step, so
	# the "touching from the start" check has to wait for it.
	if not _startup_checked:
		_startup_checked = true
		if _checker.is_blocked():
			push_warning("RobotSceneView: the arm touches '%s' in its start pose; collision protection is OFF until it is free." % _checker.describe_contact())
	_controller.update(delta)


## The controller of this robot. The UI hands its commands to it.
func controller() -> RobotController:
	return _controller



# JointModel discovery: the arm is a series of nested joints, and you can add as many
# as you like.
static func collect_joints(root: Node) -> Array[RobotJointView]:
	var joints: Array[RobotJointView] = []
	_collect_joints(root, joints)
	return joints


static func _collect_joints(node: Node, out: Array[RobotJointView]) -> void:
	if node == null:
		return
	for child in node.get_children():
		if child is RobotJointView:
			out.append(child)
		_collect_joints(child, out)


static func find_end_effector(root: Node) -> EndEffectorView:
	if root == null:
		return null
	for child in root.get_children():
		if child is EndEffectorView:
			return child
		var found := find_end_effector(child)
		if found != null:
			return found
	return null


## Build the authoritative ArmModel from the scene blueprint.
##
## Each link in the chain (joint or effector) creates its own domain model via
## `create_model()`, so RobotSceneView never knows about RevoluteJointModel vs gripper
## specifics. The domain models the arm as ONE serial chain whose links are pure
## offsets; that only matches the scene if every joint is a direct child of the
## previous one and is not rotated at rest.
static func build_arm_model(root: Node) -> ArmModel:
	var arm := ArmModel.new()
	var parent: Node = root

	for joint_view in collect_joints(root):
		_check_link(joint_view, parent)
		var joint := joint_view.create_model()
		arm.add_joint(joint, joint_view.position)
		joint_view.bind(joint)
		parent = joint_view

	var effector_view := find_end_effector(root)
	if effector_view != null:
		_check_link(effector_view, parent)
		var effector_model := effector_view.create_model()
		arm.set_effector(effector_model)
		arm.tip_offset = effector_view.position
		effector_view.bind(effector_model)

	return arm


## The controller a UI node belongs to: that of the RobotSceneView the node was
## saved in (its `owner`, the root of that scene file). Unlike
## `get_tree().current_scene`, this stays correct when the robot scene is
## instanced inside a larger scene.
##
## A UI node that is not part of a robot scene is a wiring mistake and is
## reported rather than worked around.
static func find_controller(ui_node: Node) -> RobotController:
	if ui_node.owner == null:
		push_error("RobotSceneView: '%s' has no owner, so it cannot find its controller." % ui_node.name)
		return null
	var robot := ui_node.owner as RobotSceneView
	if robot == null:
		push_error("RobotSceneView: '%s' (owner of '%s') is not a RobotSceneView, so it has no controller." % [ui_node.owner.name, ui_node.name])
		return null
	return robot.controller()


static func _check_link(view: Node3D, expected_parent: Node) -> void:
	if view.get_parent() != expected_parent:
		push_error("RobotSceneView: '%s' must be a direct child of '%s' (the arm is a single serial chain); kinematics will not match the scene." % [view.name, expected_parent.name])
	if not view.basis.is_equal_approx(Basis.IDENTITY):
		push_error("RobotSceneView: '%s' is rotated or scaled at rest; only its position is used as the link offset, so kinematics will not match the scene." % view.name)

## The collision bodies of the arm, grouped per link in chain order:
## [base bodies, joint1 bodies, joint2 bodies, ..., effector bodies].
static func collect_link_bodies(root: Node) -> Array:
	var segments: Array = [_bodies_of(root)]
	for joint in collect_joints(root):
		segments.append(_bodies_of(joint))
	var effector := find_end_effector(root)
	if effector != null:
		segments.append(_bodies_of(effector))
	return segments

static func _bodies_of(node: Node) -> Array[CollisionObject3D]:
	var out: Array[CollisionObject3D] = []
	for child in node.get_children():
		if child is RobotJointView or child is EndEffectorView:
			continue  # the next link in the chain owns those bodies
		if child is StaticBody3D:  # also matches AnimatableBody3D
			out.append(child)
		out.append_array(_bodies_of(child))
	return out
