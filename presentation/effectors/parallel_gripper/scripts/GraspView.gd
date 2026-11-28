class_name GraspView
extends Node3D

## Holds a rigid body once ALL finger zones touch it, and lets go when the
## gripper opens. Squeezing a rigid body between script-driven fingers is
## unstable in game physics engines, so the held body is frozen and carried.
##
## Place as a direct child of a ParallelGripperView. The finger zones are found
## automatically: every Area3D named "Zone" below the gripper.

const ZONE_NAME := "Zone"

var _gripper: ParallelGripperView
var _zones: Array[Area3D] = []
var _held: RigidBody3D
var _held_parent: Node
var _last_closure: float = 0.0


func _ready() -> void:
	_gripper = get_parent() as ParallelGripperView
	if _gripper == null:
		push_error("GraspView: must be a direct child of a ParallelGripperView.")
		return
	_collect_zones(_gripper)
	if _zones.size() < 2:
		push_warning("GraspView: found %d finger zones named '%s', expected 2." % [_zones.size(), ZONE_NAME])


func _physics_process(_delta: float) -> void:
	if _gripper == null:
		return
	var model := _gripper.get_model() as ParallelGripperModel
	if model == null:
		return  # the robot has not built its model yet
	var closing := model.closure > _last_closure
	var opening := model.closure < _last_closure
	_last_closure = model.closure

	if _held == null and closing:
		var body := _body_touched_by_all_fingers()
		if body != null:
			_attach(body, model)
	elif _held != null and closing:
		model.hold()  # already holding: do not squeeze into the body
	elif _held != null and opening:
		_release()


func _collect_zones(node: Node) -> void:
	for child in node.get_children():
		if child is Area3D and child.name == ZONE_NAME:
			_zones.append(child)
		_collect_zones(child)


func _body_touched_by_all_fingers() -> RigidBody3D:
	if _zones.is_empty():
		return null
	for body in _zones[0].get_overlapping_bodies():
		var rigid := body as RigidBody3D
		if rigid == null:
			continue
		var touched_by_all := true
		for zone in _zones:
			if not zone.overlaps_body(rigid):
				touched_by_all = false
				break
		if touched_by_all:
			return rigid
	return null


func _attach(body: RigidBody3D, model: ParallelGripperModel) -> void:
	model.hold()  # stop closing at the contact
	_held = body
	_held_parent = body.get_parent()
	body.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	body.freeze = true
	body.reparent(self)  # keeps its global transform


func _release() -> void:
	_held.reparent(_held_parent)
	_held.freeze = false
	_held = null
