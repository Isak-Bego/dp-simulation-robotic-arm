@abstract
class_name EndEffectorView
extends Node3D

## Common interface for every tool that can be mounted on the tip of the arm
## (parallel gripper, suction cup, ...). The controller, commands and UI only
## talk to this interface and to the effector's domain model, so a new tool type
## never requires changes outside its own script and scene.
##
## Like the joints, an effector view owns no state: it creates its domain model
## from its editor configuration (`create_model`), hands it to the ArmModel, and
## then only renders it (`bind` + the model's `changed` signal). HUD controls
## for a tool live on the UI panel, not here.

## Create and return the scene-free domain model for this tool, configured from
## this view's editor settings. The ArmModel takes ownership of it.
@abstract func create_model() -> EffectorModel

## Bind this view to the (now arm-owned) model so it re-renders on change.
@abstract func bind(model: EffectorModel) -> void

## The domain model backing this effector.
@abstract func get_model() -> EffectorModel
