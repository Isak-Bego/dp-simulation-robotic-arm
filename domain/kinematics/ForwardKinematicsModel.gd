class_name ForwardKinematicsModel
extends KinematicsModel

## Computes the end-effector transform by composing the chain from base to tip:
## for each joint, translate by its segment offset, then apply the joint's own
## local transform; finally translate by the tip offset to reach the effector.
##
## It asks each joint for `local_transform()` rather than reading an axis/angle,
## so a new joint kind (e.g. prismatic) needs no change here (Strategy depends on
## the joint's interface, not its concrete type).
func forward(arm: ArmModel) -> Transform3D:
	var t := Transform3D.IDENTITY
	for joint in arm.joints:
		t = t.translated_local(joint.segment_offset)
		t = t * joint.local_transform()
	return t.translated_local(arm.tip_offset)
