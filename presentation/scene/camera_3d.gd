extends Camera3D

@export var target := Vector3(0, 5, 0)    # točka oko koje kamera kruži
@export var min_distance := 3.0
@export var max_distance := 40.0
@export var rotate_speed := 0.005
@export var pan_speed := 0.01
@export var zoom_step := 1.0

var _distance := 14.0
var _yaw := 0.0
var _pitch := 0.3


func _ready() -> void:
	var offset := global_position - target
	_distance = offset.length()
	_yaw = atan2(offset.x, offset.z)
	_pitch = asin(clampf(offset.y / _distance, -1.0, 1.0))
	_update_transform()


# _unhandled_input: klikovi na slidere (UI) prvi dođu na red i ne okreću kameru.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			_yaw -= event.relative.x * rotate_speed
			_pitch = clampf(_pitch + event.relative.y * rotate_speed, -1.4, 1.4)
			_update_transform()
		elif event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			target += (-global_transform.basis.x * event.relative.x + global_transform.basis.y * event.relative.y) * pan_speed
			_update_transform()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_distance = maxf(min_distance, _distance - zoom_step)
			_update_transform()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_distance = minf(max_distance, _distance + zoom_step)
			_update_transform()


func _update_transform() -> void:
	var pos := target + _distance * Vector3(cos(_pitch) * sin(_yaw), sin(_pitch), cos(_pitch) * cos(_yaw))
	look_at_from_position(pos, target, Vector3.UP)
