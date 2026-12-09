extends Node3D
## A shared ground graph sized for the largest enemy capsule.

const Layers = preload("res://physics/layers.gd")
const GRID_STEP := 0.5
const GRID_OFFSET := 0.25
const BODY_RADIUS := 0.51
const BODY_HEIGHT := 1.96
const BODY_CENTER := Vector3.UP * (BODY_HEIGHT * 0.5 + 0.065)
const STATIC_MASK := Layers.WORLD | Layers.LEDGES
const ROUTE_MASK := STATIC_MASK | Layers.PROPS
const REFRESH_TIME := 0.20
const NEIGHBORS := [Vector2i.RIGHT, Vector2i.DOWN]

var revision := 0
var _tiles: Dictionary[Vector2i, bool] = {}
var _points: Dictionary[Vector2i, int] = {}
var _blocked: Dictionary[int, bool] = {}
var _graph := AStar3D.new()
var _gates: Array[CollisionShape3D] = []
var _probe := PhysicsShapeQueryParameters3D.new()
var _sweep := PhysicsShapeQueryParameters3D.new()
var _actor_sweep := PhysicsShapeQueryParameters3D.new()
var _floor_ray := PhysicsRayQueryParameters3D.new()
var _cover_ray := PhysicsRayQueryParameters3D.new()
var _space: PhysicsDirectSpaceState3D
var _refresh_left := 0.0
var _built := false

func configure(tiles: Dictionary[Vector2i, bool], gate_shape: CollisionShape3D = null,
		passages: Array[CollisionShape3D] = []):
	_tiles = tiles.duplicate()
	_gates = passages.duplicate()
	if gate_shape != null:
		_gates.append(gate_shape)

func advance(delta: float):
	_space = get_world_3d().direct_space_state
	if not _built:
		_build()
	_refresh_left -= delta
	if _refresh_left <= 0.0:
		_refresh_left = REFRESH_TIME
		_update_obstacles()

func find_path(start: Vector3, goal: Vector3) -> PackedVector3Array:
	if not _built:
		return PackedVector3Array()
	var from := _anchor(start, true)
	var to := _anchor(goal, false)
	if from < 0 or to < 0:
		return PackedVector3Array()
	return _graph.get_point_path(from, to, true)

func segment_clear(start: Vector3, end: Vector3, capsule: CapsuleShape3D = null) -> bool:
	if not _built:
		return false
	if capsule == null:
		return _can_sweep(start, end)
	_actor_sweep.shape = capsule
	_actor_sweep.collision_mask = ROUTE_MASK
	var center := Vector3.UP * (capsule.height * 0.5 + 0.065)
	return _sweep_between(_actor_sweep, start, end, center)

func _build():
	var capsule := CapsuleShape3D.new()
	capsule.radius = BODY_RADIUS
	capsule.height = BODY_HEIGHT
	_probe.shape = capsule
	_probe.collision_mask = STATIC_MASK
	_sweep.shape = capsule
	_sweep.collision_mask = STATIC_MASK
	# Doors are dynamic obstructions. Their open floors belong to the static graph.
	var doors: Array[RID] = []
	for gate in _gates:
		if is_instance_valid(gate):
			doors.append((gate.get_parent() as StaticBody3D).get_rid())
	_probe.exclude = doors
	_sweep.exclude = doors
	_floor_ray.collision_mask = Layers.WORLD
	_floor_ray.exclude = doors
	_cover_ray.collision_mask = ROUTE_MASK
	_graph.reserve_space(_tiles.size() * 4)
	for tile: Vector2i in _tiles:
		for corner: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
			_add_point(tile * 2 + corner)
	for cell: Vector2i in _points:
		var id := _points[cell]
		var from := _graph.get_point_position(id)
		for direction: Vector2i in NEIGHBORS:
			var next := _points.get(cell + direction, -1) as int
			if next >= 0 and _can_sweep(from, _graph.get_point_position(next)):
				_graph.connect_points(id, next)
	_probe.exclude = []
	_sweep.exclude = []
	_probe.collision_mask = ROUTE_MASK
	_sweep.collision_mask = ROUTE_MASK
	_tiles.clear()
	_built = true

func _add_point(cell: Vector2i):
	var flat := to_global(Vector3(cell.x * GRID_STEP - GRID_OFFSET, 0, cell.y * GRID_STEP - GRID_OFFSET))
	_floor_ray.from = flat + Vector3.UP * 0.35
	_floor_ray.to = flat + Vector3.DOWN * 0.42
	var floor_hit := _space.intersect_ray(_floor_ray)
	if floor_hit.is_empty() or (floor_hit.normal as Vector3).y < 0.64:
		return
	var point: Vector3 = floor_hit.position
	_probe.transform.origin = point + BODY_CENTER
	if not _space.intersect_shape(_probe, 1).is_empty():
		return
	var id := _graph.get_available_point_id()
	_graph.add_point(id, point)
	_points[cell] = id

func _can_sweep(start: Vector3, end: Vector3) -> bool:
	return _sweep_between(_sweep, start, end, BODY_CENTER)

func _sweep_between(query: PhysicsShapeQueryParameters3D, start: Vector3, end: Vector3, center: Vector3) -> bool:
	query.transform.origin = start + center
	query.motion = end - start
	if query.motion.is_zero_approx():
		return true
	return _space.cast_motion(query)[0] >= 0.999

func _anchor(point: Vector3, start: bool) -> int:
	var cell := _nearest_cell(to_local(point))
	var best := -1
	var best_distance := INF
	var fallback := -1
	var fallback_distance := INF
	for x in range(-4, 5):
		for z in range(-4, 5):
			var id := _points.get(cell + Vector2i(x, z), -1) as int
			if id < 0 or _graph.is_point_disabled(id):
				continue
			var candidate := _graph.get_point_position(id)
			var distance := point.distance_squared_to(candidate)
			if distance < fallback_distance:
				fallback = id
				fallback_distance = distance
			if distance >= best_distance:
				continue
			var reachable := _can_sweep(point, candidate) if start else _same_side_of_cover(point, candidate)
			if reachable:
				best_distance = distance
				best = id
	return best if best >= 0 else fallback

func _same_side_of_cover(goal: Vector3, candidate: Vector3) -> bool:
	var height := Vector3.UP * 0.53
	if goal.distance_squared_to(candidate) < 0.0025:
		return true
	_cover_ray.from = goal + height
	_cover_ray.to = candidate + height
	return _space.intersect_ray(_cover_ray).is_empty()

func _nearest_cell(local_point: Vector3) -> Vector2i:
	return Vector2i(roundi((local_point.x + GRID_OFFSET) / GRID_STEP),
		roundi((local_point.z + GRID_OFFSET) / GRID_STEP))

func _update_obstacles():
	var blocked: Dictionary[int, bool] = {}
	for gate in _gates:
		if is_instance_valid(gate):
			_sample_obstacle(gate, blocked)
	for node in get_tree().get_nodes_in_group("navigation_props"):
		var prop := node as RigidBody3D
		if prop == null or prop.is_queued_for_deletion() or prop.get_world_3d() != get_world_3d():
			continue
		for child in prop.get_children():
			var shape_node := child as CollisionShape3D
			if shape_node != null:
				_sample_obstacle(shape_node, blocked)
	if blocked == _blocked:
		return
	for id in _blocked:
		if not blocked.has(id):
			_graph.set_point_disabled(id, false)
	for id in blocked:
		_graph.set_point_disabled(id)
	_blocked = blocked
	revision += 1

func _sample_obstacle(collider: CollisionShape3D, blocked: Dictionary[int, bool]):
	if collider.disabled or collider.shape == null:
		return
	var bounds := collider.global_transform * collider.shape.get_debug_mesh().get_aabb()
	var local_bounds := (global_transform.affine_inverse() * bounds).grow(BODY_RADIUS)
	var first := _nearest_cell(local_bounds.position)
	var last := _nearest_cell(local_bounds.end)
	for x in range(first.x, last.x + 1):
		for z in range(first.y, last.y + 1):
			var id := _points.get(Vector2i(x, z), -1) as int
			if id < 0 or blocked.has(id):
				continue
			_probe.transform.origin = _graph.get_point_position(id) + BODY_CENTER
			if not _space.intersect_shape(_probe, 1).is_empty():
				blocked[id] = true
