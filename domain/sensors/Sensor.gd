@abstract
class_name Sensor
extends RefCounted

## Observer-pattern base: a sensor watches some domain state and emits a signal
## when its condition occurs. Listeners (the UI, the event log) connect to those
## signals and never need to know how the condition is detected, and new sensors
## can be added without modifying the listeners.
##
## Sensors are event-driven: a concrete sensor connects to the `changed` signal
## of whatever it watches (a joint, the effector) in its constructor and re-emits
## higher-level events. Nothing has to poll them every frame.
