extends Node
## Named markers on an actor rig. Callers can sample them or parent effects to them.

@export var points: Dictionary[StringName, NodePath] = {}

func marker(id: StringName) -> Marker3D:
	var path: NodePath = points.get(id, NodePath())
	if id.is_empty() or path.is_empty():
		return null
	var point := get_node_or_null(path) as Marker3D
	if is_instance_valid(point) and not point.is_queued_for_deletion():
		return point
	return null
