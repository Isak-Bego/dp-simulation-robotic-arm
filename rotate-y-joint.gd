extends MeshInstance3D 
		
@export var rotation_angle: float = 0.025

func _process(delta): 
	if Input.is_action_pressed("rotate_clockwise"): 
		rotate_y(rotation_angle)
	if Input.is_action_pressed("rotate_counter_clockwise"): 
		rotate_y(-rotation_angle)
