@abstract
class_name JointModel
extends RefCounted

## Scene-free behaviour of one link in the arm (revolute, prismatic, ...).
## Domain-layer counterpart to the presentation-layer `RobotJointView` node: it holds
## the joint's state and advances it over time, with no Node/scene dependency.
##
## KinematicsModel never reads a concrete joint's fields: it asks for
## `local_transform()`, so a new joint kind only has to provide that.

## Emitted whenever the joint's state changes, so the view and sensors can react
## instead of polling.
signal changed

## Human-readable label used in command descriptions and the event log.
var name: String = "joint"

## Offset from the previous joint (chain geometry).
var segment_offset: Vector3 = Vector3.ZERO

## Sensors attached to this joint. Each concrete joint kind adds its own
## (e.g. `RevoluteJointModel` attaches a limit sensor); the arm never does.
var sensors: Array[SensorModel] = []


## Attach a sensor that watches this joint and sync it to the current state.
func add_sensor(sensor: SensorModel) -> void:
	sensors.append(sensor)
	sensor.evaluate()


## Emit `changed` for external observers, then let attached sensors re-check.
## Sensors are notified here (not via a reverse signal connection) so the
## joint can own them without a RefCounted cycle.
func _notify_changed() -> void:
	changed.emit()
	for sensor in sensors:
		sensor.evaluate()


## How this joint transforms the chain at its current state.
@abstract func local_transform() -> Transform3D


## True while the joint is still moving toward its commanded state.
@abstract func is_moving() -> bool


## Advance the joint's state by `delta` seconds.
@abstract func advance(delta: float) -> void
