class_name JointDefaults
extends RefCounted

## Single source of truth for the default settings of a revolute joint. The
## domain model and the editor-facing view both read from here.

## Default values
const ROTATION_AXIS := Vector3(0, 0, 1)
const MIN_ANGLE_DEG := -360.0
const MAX_ANGLE_DEG := 360.0
const SPEED_DEG := 150.0
const INITIAL_ANGLE_DEG := 0.0
