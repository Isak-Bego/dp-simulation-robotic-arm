@abstract
class_name SensorModel
extends RefCounted

## Observer-pattern base: a sensor watches some domain state and reports when
## its condition occurs.
##
## The contract is the single `triggered` signal below. Listeners (the event
## log) connect to it on every sensor alike and never need to know which kind
## of sensor it is or how the condition is detected, so a new sensor needs no
## change in any listener.
##
## Sensors are attached to the part they watch (`JointModel.add_sensor` /
## `EffectorModel.add_sensor`). That part calls `evaluate()` whenever its
## state changes, so the sensor never has to connect back to the part — which
## would create a RefCounted cycle and leak both.

## Emitted when the sensor's condition starts or stops holding. `message` is a
## complete human-readable description that names what the event is about.
signal triggered(message: String)


## Re-check the condition against the watched part's current state. Called by
## the owning joint/effector whenever that state changes.
@abstract func evaluate() -> void
