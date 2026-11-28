class_name ParallelGripperView
extends EndEffectorView

## Presentation-layer view for a two-finger parallel gripper.
##
## All closure logic lives in the scene-free `ParallelGripperModel` (domain
## layer). This node owns no state: it creates the model from its editor config,
## the ArmModel takes ownership, and this view OBSERVES the model's `changed`
## signal and turns `closure` (0 = open, 1 = closed) into geometry.
##
## The geometry is a middle bar (a CylinderMesh) with a ball and a finger at
## each end. Closing SHORTENS the bar, and the parts sitting at its ends move
## with it, so the fingers come together. Gripper controls (button, slider)
## live on `JointAnglePanelView`.
##
## Scene setup (Inspector):
##   * `bar`: the MeshInstance3D whose mesh is the middle CylinderMesh. The
##     balls and fingers must be CHILDREN of this node, so they share its axis.
##   * `positive_end_parts`: children at the +Y end of the bar (e.g. ball_r, finger_r).
##   * `negative_end_parts`: children at the -Y end (e.g. ball_l, finger_l).
##   The bar length the mesh has in the editor is the OPEN length.

@export var closing_speed: float = 1.5     # closure units per second (1.5 -> about 0.7 s)
@export var closed_length: float = 0.2     # bar length when fully closed
@export var bar: MeshInstance3D
@export var positive_end_parts: Array[Node3D] = []
@export var negative_end_parts: Array[Node3D] = []

var _model: ParallelGripperModel
var _bar_mesh: CylinderMesh
var _open_length: float = 0.0
# Each part's rest position along the bar, measured from the end it sits on, so
# any offset you gave it in the editor (a finger set back from the ball) is kept.
var _offset_from_end: Dictionary = {}


func _ready() -> void:
	if bar == null or not (bar.mesh is CylinderMesh):
		push_error("ParallelGripperView: 'bar' must be a MeshInstance3D with a CylinderMesh.")
		return
	# Work on a private copy so shortening the bar never edits the saved resource
	# (or any other node that shares it).
	_bar_mesh = (bar.mesh as CylinderMesh).duplicate() as CylinderMesh
	bar.mesh = _bar_mesh
	_open_length = _bar_mesh.height
	for part in positive_end_parts:
		_offset_from_end[part] = part.position.y - _open_length / 2.0
	for part in negative_end_parts:
		_offset_from_end[part] = part.position.y + _open_length / 2.0


func create_model() -> EffectorModel:
	_model = ParallelGripperModel.new()
	_model.configure(closing_speed)
	return _model


func bind(model: EffectorModel) -> void:
	_model = model as ParallelGripperModel
	_model.changed.connect(_apply_closure)
	_apply_closure()


func get_model() -> EffectorModel:
	return _model


func _apply_closure() -> void:
	if _model == null or _bar_mesh == null:
		return
	var length := lerpf(_open_length, closed_length, _model.closure)
	_bar_mesh.height = length
	for part in positive_end_parts:
		part.position.y = length / 2.0 + _offset_from_end[part]
	for part in negative_end_parts:
		part.position.y = -length / 2.0 + _offset_from_end[part]
