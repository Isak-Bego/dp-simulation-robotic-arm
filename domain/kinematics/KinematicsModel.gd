@abstract
class_name KinematicsModel
extends RefCounted

## Strategy interface for computing the arm's geometry from its joint state.
##
## ForwardKinematicsModel is provided now; an InverseKinematics solver can be added
## later and swapped in without changing ArmModel or any view (Strategy pattern).

@abstract func forward(arm: ArmModel) -> Transform3D
