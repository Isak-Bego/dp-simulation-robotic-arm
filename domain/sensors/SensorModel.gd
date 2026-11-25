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
## Sensors are event-driven: a concrete sensor connects to the `changed` signal
## of whatever it watches (a joint, the effector) in its constructor and emits
## `triggered` when its condition starts or stops holding. Nothing has to poll
## them every frame.

## Emitted when the sensor's condition starts or stops holding. `message` is a
## complete human-readable description that names what the event is about.
signal triggered(message: String)
