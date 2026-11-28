class_name RobotConfig
extends RefCounted

## Reads per-joint settings from a ConfigFile and writes them onto the joint
## views (matched by node name) BEFORE the arm model is built. A key that is
## missing keeps the value authored in the scene.

const DEFAULT_PATH := "res://config/robot.cfg"

static func apply(root: Node, path: String = DEFAULT_PATH) -> void:
	var cfg := ConfigFile.new()
	var err := cfg.load(path)
	if err != OK:
		push_warning("RobotConfig: could not load '%s' (error %d); using the scene values." % [path, err])
		return
	for joint in RobotSceneView.collect_joints(root):
		apply_section(joint, cfg, String(joint.name))


static func apply_section(joint: RobotJointView, cfg: ConfigFile, section: String) -> void:
	joint.position = _value(cfg, section, "offset", joint.position)
	var revolute := joint as RevoluteJointView
	if revolute == null:
		return
	revolute.rotation_axis = _value(cfg, section, "axis", revolute.rotation_axis)
	revolute.min_angle_deg = float(_value(cfg, section, "min", revolute.min_angle_deg))
	revolute.max_angle_deg = float(_value(cfg, section, "max", revolute.max_angle_deg))
	revolute.rotation_speed_deg = float(_value(cfg, section, "speed", revolute.rotation_speed_deg))
	revolute.initial_angle_deg = float(_value(cfg, section, "initial_pos", revolute.initial_angle_deg))


## Joint's own section first, then the value from the scene.
static func _value(cfg: ConfigFile, section: String, key: String, scene_value: Variant) -> Variant:
	return cfg.get_value(section, key, scene_value)
