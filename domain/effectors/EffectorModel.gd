@abstract
class_name EffectorModel
extends RefCounted

## Scene-free behaviour of a tool mounted on the tip of the arm (parallel
## gripper, suction cup, ...). This is the domain-layer counterpart to the
## presentation-layer `EndEffectorView` node: it holds the tool's state and advances
## it over time, with no Node/scene dependency, so it can be unit-tested
## headlessly - exactly like `RevoluteJointModel` does for a joint.
##
## The matching view (e.g. `ParallelGripperView`) creates one of these, the ArmModel
## owns it, and the view only turns its state into visible geometry.

## Emitted whenever the effector's state or its target changes, so observers
## (the view, its controls) can react instead of polling. The joints use the
## same rule.
signal changed

## Sensors attached to this effector. Concrete kinds add their own; the arm
## never does.
var sensors: Array[SensorModel] = []


## Attach a sensor that watches this effector and sync it to the current state.
func add_sensor(sensor: SensorModel) -> void:
	sensors.append(sensor)
	sensor.evaluate()


## Emit `changed` for external observers, then let attached sensors re-check.
func _notify_changed() -> void:
	changed.emit()
	for sensor in sensors:
		sensor.evaluate()


## Begin engaging the tool (close fingers, switch on suction, ...).
@abstract func grip() -> void


## Stop engaging the tool.
@abstract func release() -> void


## True if the tool is engaged or has been told to engage.
@abstract func is_gripping() -> bool


## True while the tool is still moving toward its commanded state.
@abstract func is_moving() -> bool


## Advance the tool's state by `delta` seconds. No-op for instantaneous tools.
@abstract func advance(delta: float) -> void
