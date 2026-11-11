@abstract
class_name EndEffector
extends Node3D

## Common interface for every tool that can be mounted on the tip of the arm
## (parallel gripper, suction cup, ...). The controller and the future command
## queue only talk to this interface, so a new tool type never requires changes
## outside its own script and scene.

## Emitted when the effector has finished its current movement.
## It is also emitted immediately if there was nothing to move.
signal finished_moving


## Start gripping (close the fingers, switch on the suction, ...).
@abstract func grip() -> void


## Stop gripping.
@abstract func release() -> void


## True if the effector is gripping or has been told to grip.
@abstract func is_gripping() -> bool


## True while a movement is still in progress.
@abstract func is_moving() -> bool

## The scene-free domain model backing this effector. Exposed so the ArmModel
## aggregate can reference the same instance this view renders.
@abstract func get_model() -> EffectorModel


## A tool that adds its own controls to a GUI container. Does nothing by default.
func build_controls(_parent: Container) -> void:
	pass
