extends Node3D

const Geometry = preload("res://assets/ruins/geometry.gd")
const SanctumArt = preload("res://scenes/environment/sanctum_art.gd")
const Maple = preload("res://assets/ruins/red_tree.gd")
const LOWER_STONE = preload("res://assets/materials/stone_0.tres")
const UPPER_STONE = preload("res://assets/materials/stone_2.tres")
const VIOLET = preload("res://assets/materials/crystal_violet.tres")
const CRYSTAL_MESH = preload("res://assets/ruins/crystal.tres")

var tiles: Dictionary[Vector2i, bool] = {}
var crystal: Node3D
var attuned_count := 0
var crystal_time := 0.0

@onready var gate: Node3D = $RuneGate
@onready var gate_barrier: CollisionShape3D = $RuneGate/Barrier
@onready var obelisks: Node3D = $Obelisks
@onready var terrain: StaticBody3D = $Terrain
@onready var art: SanctumArt = $SanctumArt

func _ready():
	_build_sanctum_floor()
	_build_altar()
	_build_outer_islands()
	_build_floor_collision()
	_add_walkable_platform(Vector3.ZERO, 2.35, 0.14, 0.22)
	_add_walkable_platform(Vector3(0, 0.14, 0), 1.9, 0.07, 0.15)
	_add_walkable_platform(Vector3(15, 0, -15), 1.7, 0.12, 0.2)
	_add_crystal_collision(Vector3(0, 1.35, 0), 0.34, 1.8)
	_add_crystal_collision(Vector3(15, 1.5, -15), 0.4, 2.6)
	art.build(tiles)

func _process(delta: float):
	crystal_time += delta
	crystal.position.y = 1.55 + sin(crystal_time * 1.6) * 0.13
	crystal.rotation.y += delta * 0.35

func track_player(target: Node3D):
	for node in find_children("Tree*", "StaticBody3D"):
		var maple := node as Maple
		if maple != null:
			maple.track_player(target)

func _build_sanctum_floor():
	# Tile footprints are shared by the render layer and floor collision.
	for x in range(-7, 8):
		for z in range(-7, 8):
			var distance := Vector2(x, z).length()
			if distance < 6.7 or abs(x) <= 1 or abs(z) <= 1:
				tiles[Vector2i(x, z)] = true
	for i in range(7, 12):
		for j in range(-1, 2):
			for point: Vector2i in [Vector2i(i, j), Vector2i(-i, j), Vector2i(j, i), Vector2i(j, -i)]:
				tiles[point] = true

func _build_altar():
	# Concentric ritual dais inlaid with glowing lines.
	Geometry.cylinder(self, Vector3(0, 0.05, 0), 2.35, 0.18, LOWER_STONE, 32)
	Geometry.cylinder(self, Vector3(0, 0.15, 0), 1.9, 0.12, UPPER_STONE, 32)
	crystal = Node3D.new()
	crystal.name = "AltarCrystal"
	crystal.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(crystal)
	crystal.position = Vector3(0, 1.55, 0)
	_add_shard(crystal, Vector3(0, 0.13, 0), Vector3(1.04, 2.55, 1.04))
	for i in range(5):
		var angle := TAU * i / 5.0
		var shard := _add_shard(crystal, Vector3(cos(angle) * 1.04, (i % 3) * 0.36 - 0.62, sin(angle) * 1.04), Vector3(0.28, 0.48, 0.28))
		shard.rotation = Vector3(0.35, angle, 0.24)
	var light := OmniLight3D.new()
	light.light_color = Color('bb6eff')
	light.light_energy = 1.65
	light.omni_range = 5.4
	crystal.add_child(light)

func _add_shard(parent: Node3D, point: Vector3, size: Vector3) -> MeshInstance3D:
	var shard := MeshInstance3D.new()
	shard.mesh = CRYSTAL_MESH
	shard.material_override = VIOLET
	shard.scale = size
	shard.position = point
	parent.add_child(shard)
	return shard

func _add_island(center: Vector2i, radius: int):
	for x in range(center.x - radius, center.x + radius + 1):
		for z in range(center.y - radius, center.y + radius + 1):
			if Vector2(x - center.x, z - center.y).length() < radius + 0.3:
				tiles[Vector2i(x, z)] = true

func _build_outer_islands():
	_add_island(Vector2i(-15, 0), 5)
	_add_island(Vector2i(15, 0), 5)
	_add_island(Vector2i(0, -15), 5)
	_add_island(Vector2i(15, -15), 4)
	for i in range(16):
		for j in range(-1, 2):
			tiles[Vector2i(i, -15 + j)] = true
			tiles[Vector2i(15 + j, -i)] = true
	Geometry.cylinder(self, Vector3(15, 0.06, -15), 1.7, 0.12, LOWER_STONE, 24)
	_add_shard(self, Vector3(15, 1.5, -15), Vector3(1, 2.6, 1))

func _build_floor_collision():
	# Merge adjacent tiles into solid rectangles. The seams in the flagstone
	# meshes are decorative and should not catch a capsule or a crate.
	var remaining := tiles.duplicate()
	for start: Vector2i in tiles:
		if not remaining.has(start):
			continue
		var width := 1
		while remaining.has(start + Vector2i(width, 0)):
			width += 1
		var depth := 1
		while _has_full_row(remaining, start + Vector2i(0, depth), width):
			depth += 1
		for z in range(depth):
			for x in range(width):
				remaining.erase(start + Vector2i(x, z))
		var shape := BoxShape3D.new()
		shape.size = Vector3(width, 0.45, depth)
		var center := Vector3(start.x + (width - 1) * 0.5, -0.23, start.y + (depth - 1) * 0.5)
		_add_terrain_shape(shape, center)

func _has_full_row(cells: Dictionary[Vector2i, bool], start: Vector2i, width: int) -> bool:
	for x in range(width):
		if not cells.has(start + Vector2i(x, 0)):
			return false
	return true

func _add_walkable_platform(base: Vector3, radius: float, rise: float, bevel: float):
	# Bevel the low steps so an actor can walk up without a step-up teleport.
	var points := PackedVector3Array()
	for segment in range(32):
		var angle := TAU * segment / 32
		var radial := Vector3(cos(angle), 0, sin(angle))
		points.append(radial * (radius + bevel))
		points.append(radial * radius + Vector3.UP * rise)
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	_add_terrain_shape(shape, base)

func _add_crystal_collision(center: Vector3, radius: float, height: float):
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	_add_terrain_shape(shape, center)

func _add_terrain_shape(shape: Shape3D, center: Vector3):
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = center
	terrain.add_child(collider)

func try_attune(world_point: Vector3):
	for obelisk in obelisks.get_children():
		if obelisk.try_attune(world_point):
			attuned_count += 1
			if attuned_count == obelisk_count():
				gate.hide()
				gate_barrier.set_deferred("disabled", true)
			return

func obelisk_count() -> int:
	return obelisks.get_child_count()

func area_name(world_point: Vector3) -> String:
	var point := to_local(world_point)
	if point.distance_to(Vector3(15, 0, -15)) < 2.0:
		return "Sky portal reached — the ruins awaken"
	if point.x < -10.0:
		return "Grove of echoes — E: attune three obelisks"
	if point.z < -10.0:
		return "Ancient crossing"
	if point.x > 10.0:
		return "Construct courtyard — SPACE: arcane pulse"
	return "Central sanctum"
