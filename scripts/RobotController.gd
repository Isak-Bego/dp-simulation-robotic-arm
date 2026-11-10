extends Node3D

@onready var joint_y: RobotJoint = $YJointPivot
@onready var joint_z1: RobotJoint = $YJointPivot/ZJointPivot1
@onready var joint_z2: RobotJoint = $YJointPivot/ZJointPivot1/ZJointPivot2

var end_effector: EndEffector

func _ready() -> void:
	
	# Configure Y-axis joint
	joint_y.configure(
		Vector3(0, 1, 0),  # Rotation axis
	 	-360,            # Minimum angle
		360.0,             # Maximum angle
		120.0,             # Rotation speed
		141.0                # Initial angle
	)
	# Configure X-axis joint
	joint_z1.configure(
		Vector3(0, 0, 1),  # Rotation axis
		-120,            # Minimum angle
		120.0,              # Maximum angle
		120.0,             # Rotation speed
		48.0                # Initial angle
	)
	joint_z2.configure(
		Vector3(0, 0, 1),  # Rotation axis
		-90,            # Minimum angle
		90,              # Maximum angle
		120.0,             # Rotation speed
		79.0                # Initial angle
	)
	end_effector = _find_end_effector()   


func _process(delta: float) -> void:
	
	print(joint_z1.get_angle())

	if Input.is_action_pressed("rotate_clockwise"):
		joint_y.rotate_by(joint_y.rotation_speed_deg * delta)

	if Input.is_action_pressed("rotate_counter_clockwise"):
		joint_y.rotate_by(-joint_y.rotation_speed_deg * delta)

	if Input.is_action_pressed("rotate_up"):
		joint_z1.rotate_by(joint_z1.rotation_speed_deg * delta)

	if Input.is_action_pressed("rotate_down"):
		joint_z1.rotate_by(-joint_z1.rotation_speed_deg * delta)
	
	if Input.is_action_just_pressed("toggle_gripper"):
		if end_effector.is_gripping():
			end_effector.release()
		else:
			end_effector.grip()
			
			
func _find_end_effector() -> EndEffector:
	var found := find_children("*", "EndEffector", true, false)
	if found.is_empty():
		push_warning("RobotController: no EndEffector found, gripper input is disabled.")
		return null
	if found.size() > 1:
		push_warning("RobotController: %d end effectors found, using '%s'." % [found.size(), found[0].name])
	return found[0] as EndEffector
