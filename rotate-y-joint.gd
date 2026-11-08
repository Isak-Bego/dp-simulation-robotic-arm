extends MeshInstance3D

@export var rotation_angle_deg: float = 2.0
@export var angle_restricted: bool = false
@export var max_angle_deg: float = 360.0
@export var min_angle_deg: float = -360.0

var current_angle: float = 0.0

func set_angle(requested_angle_deg: float) -> void:
	var requested_angle = deg_to_rad(requested_angle_deg)
	
	if angle_restricted: 
		var max_angle = deg_to_rad(max_angle_deg)
		var min_angle = deg_to_rad(min_angle_deg)

		current_angle = clampf(
			requested_angle,
			min_angle,
			max_angle
		)
	else: 
		current_angle = requested_angle
		
	rotation.y = current_angle


func rotate_joint(direction: float) -> void:
	var requested_angle = rad_to_deg(current_angle) + direction * rotation_angle_deg
	set_angle(requested_angle)


func _ready() -> void:
	set_angle(rad_to_deg(rotation.z))


func _process(delta: float) -> void:
	if Input.is_action_pressed("rotate_clockwise"):
		rotate_joint(1.0)

	if Input.is_action_pressed("rotate_counter_clockwise"):
		rotate_joint(-1.0)
