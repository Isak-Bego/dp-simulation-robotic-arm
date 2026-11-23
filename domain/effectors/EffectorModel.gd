@abstract
class_name EffectorModel
extends RefCounted

## Scene-free behaviour of a tool mounted on the tip of the arm (parallel
## gripper, suction cup, ...). This is the domain-layer counterpart to the
## presentation-layer `EndEffector` node: it holds the tool's state and advances
## it over time, with no Node/scene dependency, so it can be unit-tested
## headlessly - exactly like `RevoluteJoint` does for a joint.
##
## The matching view (e.g. `ParallelGripper`) owns one of these and only turns
## its state into visible geometry.

## Emitted whenever the effector's state changes, so the view can observe the
## model and re-render instead of the view driving rendering itself.
signal changed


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
