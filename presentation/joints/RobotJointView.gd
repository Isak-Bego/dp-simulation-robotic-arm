@abstract
class_name RobotJointView
extends Node3D

## Common interface for every joint that can sit in the arm chain (revolute,
## prismatic, ...). The controller, commands and UI only talk to this interface
## and to the joint's domain model, so a new joint type never requires changes
## outside its own script and scene.
##
## Like the end effectors, a joint view owns no state: it creates its domain
## model from its editor configuration (`create_model`), hands it to the
## ArmModel, and then only renders it (`bind` + the model's `changed` signal).

## Create and return the scene-free domain model for this joint, configured from
## this view's editor settings. The ArmModel takes ownership of it.
@abstract func create_model() -> JointModel

## Bind this view to the (now arm-owned) model so it re-renders on change.
@abstract func bind(model: JointModel) -> void

## The domain model backing this joint.
@abstract func get_model() -> JointModel
