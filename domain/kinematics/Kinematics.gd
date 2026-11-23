@abstract
class_name Kinematics
extends RefCounted

## Strategy interface for computing the arm's geometry from its joint state.
##
## ForwardKinematics is provided now; an InverseKinematics solver can be added
## later and swapped in without changing ArmModel or any view (Strategy pattern).

@abstract func forward(arm: ArmModel) -> Transform3D
