class_name PhysicsCollisionChecker
extends CollisionCheckerModel

## Answers the domain's collision question with Godot physics. Each link's
## shapes are tested, at their current pose, against the blocking layers
## (environment + arm). A link's direct neighbours are ignored: they always
## touch at the joint they share. The base (segment 0) never moves and rests on
## the floor, so it is only an obstacle for the others, never tested itself.

var _segments: Array   # Array of Array[CollisionObject3D], in chain order
var _mask: int
var _last_contact: String = ""


func _init(segments: Array, mask: int) -> void:
	_segments = segments
	_mask = mask


func is_blocked() -> bool:
	for i in range(1, _segments.size()):
		var exclude: Array[RID] = []
		for j in [i - 1, i, i + 1]:
			exclude.append_array(_rids(j))
		for body: CollisionObject3D in _segments[i]:
			if _touches(body, exclude):
				return true
	return false


func describe_contact() -> String:
	return _last_contact


func _touches(body: CollisionObject3D, exclude: Array[RID]) -> bool:
	var space := body.get_world_3d().direct_space_state
	for child in body.get_children():
		var shape_node := child as CollisionShape3D
		if shape_node == null or shape_node.disabled or shape_node.shape == null:
			continue
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = shape_node.shape
		query.transform = shape_node.global_transform
		query.collision_mask = _mask
		query.exclude = exclude
		var hits := space.intersect_shape(query, 1)
		if not hits.is_empty():
			var other := hits[0]["collider"] as Node
			_last_contact = "%s hit %s" % [body.get_parent().name, other.name]
			return true
	return false


func _rids(index: int) -> Array[RID]:
	var out: Array[RID] = []
	if index >= 0 and index < _segments.size():
		for body: CollisionObject3D in _segments[index]:
			out.append(body.get_rid())
	return out
