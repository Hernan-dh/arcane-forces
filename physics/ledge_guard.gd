extends StaticBody3D
## Collision only for actors. Build the outside contour of the joined walkable tiles.

const Layers = preload("res://physics/layers.gd")
const WALL_THICKNESS := 0.18
const WALL_HEIGHT := 6.0
const WALL_CENTER_Y := 1.5
const JOIN_OVERLAP := 0.02

func cell_at(world_point: Vector3) -> Vector2i:
	var point := to_local(world_point)
	return Vector2i(roundi(point.x), roundi(point.z))

func build(cells: Dictionary[Vector2i, bool]):
	collision_layer = Layers.LEDGES
	collision_mask = 0
	var horizontal: Dictionary[Vector2i, Array] = {}
	var vertical: Dictionary[Vector2i, Array] = {}
	for cell in cells:
		for sign_value: int in [-1, 1]:
			# Double the fixed coordinate to represent half-tile edges with integers.
			if not cells.has(cell + Vector2i(0, sign_value)):
				_record(horizontal, Vector2i(cell.y * 2 + sign_value, sign_value), cell.x)
			if not cells.has(cell + Vector2i(sign_value, 0)):
				_record(vertical, Vector2i(cell.x * 2 + sign_value, sign_value), cell.y)
	_build_runs(horizontal, true)
	_build_runs(vertical, false)

func _record(edges: Dictionary[Vector2i, Array], line: Vector2i, along: int):
	if not edges.has(line):
		edges[line] = []
	edges[line].append(along)

func _build_runs(edges: Dictionary[Vector2i, Array], horizontal: bool):
	for line in edges:
		var along := edges[line]
		along.sort()
		var first: int = along[0]
		var last := first
		for i in range(1, along.size()):
			if along[i] != last + 1:
				_add_wall(line, first, last, horizontal)
				first = along[i]
			last = along[i]
		_add_wall(line, first, last, horizontal)

func _add_wall(line: Vector2i, first: int, last: int, horizontal: bool):
	var length := float(last - first + 1) + JOIN_OVERLAP
	var midpoint := (first + last) * 0.5
	# Put the thickness over the void so the wall does not take space from the path.
	var edge := line.x * 0.5 + line.y * WALL_THICKNESS * 0.5
	var shape := BoxShape3D.new()
	shape.size = Vector3(length, WALL_HEIGHT, WALL_THICKNESS) if horizontal else Vector3(WALL_THICKNESS, WALL_HEIGHT, length)
	var wall := CollisionShape3D.new()
	wall.position = Vector3(midpoint, WALL_CENTER_Y, edge) if horizontal else Vector3(edge, WALL_CENTER_Y, midpoint)
	wall.shape = shape
	add_child(wall)
