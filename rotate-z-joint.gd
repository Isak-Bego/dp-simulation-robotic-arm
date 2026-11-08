extends MeshInstance3D 

@export var rotation_angle: float = 0.025
var current_rotation = 0.0
var allowed_rotation = 0.0

func _process(delta): 
	
	if Input.is_action_pressed("rotate_up"): 
		current_rotation = rotation_angle
		if (allowed_rotation == 0.0 or allowed_rotation == current_rotation): 
			rotate_z(current_rotation)
	if Input.is_action_pressed("rotate_down"): 
		current_rotation = -rotation_angle
		if (allowed_rotation == 0.0 or allowed_rotation == current_rotation):
			rotate_z(current_rotation)


func _on_area_3d_area_entered(area: Area3D) -> void:
	allowed_rotation = -current_rotation


func _on_area_3d_area_exited(area: Area3D) -> void:
	allowed_rotation = 0.0
