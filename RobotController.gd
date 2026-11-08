extends Node3D

@onready var joint_y: RobotJoint = $YJointPivot
@onready var joint_z: RobotJoint = $YJointPivot/ZJointPivot


func _ready() -> void:

	# Configure Y-axis joint
	joint_y.configure(
		Vector3(0, 1, 0),  # Rotation axis
		false,             # Angle restricted?
		-360.0,            # Minimum angle
		360.0,             # Maximum angle
		120.0,             # Rotation speed
		0.0                # Initial angle
	)

	# Configure X-axis joint
	joint_z.configure(
		Vector3(0, 0, 1),  # Rotation axis
		true,              # Angle restricted?
		-130,            # Minimum angle
		130.0,              # Maximum angle
		120.0,             # Rotation speed
		0.0                # Initial angle
	)


func _process(delta: float) -> void:
	
	print(joint_z.get_angle())

	if Input.is_action_pressed("rotate_clockwise"):
		joint_y.rotate_by(joint_y.rotation_speed_deg * delta)

	if Input.is_action_pressed("rotate_counter_clockwise"):
		joint_y.rotate_by(-joint_y.rotation_speed_deg * delta)

	if Input.is_action_pressed("rotate_up"):
		joint_z.rotate_by(joint_z.rotation_speed_deg * delta)

	if Input.is_action_pressed("rotate_down"):
		joint_z.rotate_by(-joint_z.rotation_speed_deg * delta)
