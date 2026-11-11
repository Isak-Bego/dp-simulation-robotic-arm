@abstract
class_name Sensor
extends RefCounted

## Observer-pattern base: a sensor watches some domain state and emits a signal
## when its condition occurs. Listeners (UI, event log) connect to the signal and
## never need to know how the condition is detected, and new sensors can be added
## without modifying the listeners.
##
## poll() is called to re-evaluate the condition (e.g. once per frame by whatever
## owns the sensors). A future refinement could make sensors fully event-driven
## by connecting to model signals instead of polling.

@abstract func poll() -> void
