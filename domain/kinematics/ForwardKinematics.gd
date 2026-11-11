class_name ForwardKinematics
extends Kinematics

## Computes the end-effector transform by composing the chain from base to tip:
## for each joint, translate by its segment offset, then rotate about its axis by
## its current angle; finally translate by the tip offset to the effector.
func forward(arm: ArmModel) -> Transform3D:
	var t := Transform3D.IDENTITY
	for i in arm.joints.size():
		var joint := arm.joints[i]
		var offset := arm.segment_offsets[i] if i < arm.segment_offsets.size() else Vector3.ZERO
		t = t.translated_local(offset)
		var rotation := Basis(Quaternion(
			joint.rotation_axis,
			deg_to_rad(joint.current_angle_deg)))
		t = t * Transform3D(rotation, Vector3.ZERO)
	return t.translated_local(arm.tip_offset)
