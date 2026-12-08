extends Node3D

const Geometry = preload("res://assets/ruins/geometry.gd")
const STONE := [
	preload("res://assets/materials/stone_0.tres"),
	preload("res://assets/materials/stone_1.tres"),
	preload("res://assets/materials/stone_2.tres"),
	preload("res://assets/materials/stone_3.tres"),
]
const MOSS = preload("res://assets/materials/moss.tres")
const GOLD = preload("res://assets/materials/gold.tres")
const PURPLE = preload("res://assets/materials/purple.tres")
const CYAN = preload("res://assets/materials/cyan.tres")

var tiles: Dictionary[Vector2i, bool] = {}
var crystal: Node3D
var attuned_count := 0
var crystal_time := 0.0

@onready var gate: Node3D = $RuneGate
@onready var gate_barrier: CollisionShape3D = $RuneGate/Barrier
@onready var obelisks: Node3D = $Obelisks
@onready var terrain: StaticBody3D = $Terrain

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

func _process(delta: float):
	crystal_time += delta
	crystal.position.y = 1.55 + sin(crystal_time * 1.6) * 0.13
	crystal.rotation.y += delta * 0.35

func _build_sanctum_floor():
	# Floating, individually laid flagstones give the platform a hand-built silhouette.
	for x in range(-7, 8):
		for z in range(-7, 8):
			var distance := Vector2(x, z).length()
			if distance < 6.7 or abs(x) <= 1 or abs(z) <= 1:
				tiles[Vector2i(x, z)] = true
				var variant := absi(x * 17 + z * 31) % STONE.size()
				Geometry.box(self, Vector3(x, -0.23, z), Vector3(0.96, 0.45, 0.96), STONE[variant])
				if (x * 13 + z * 7) % 11 == 0 and distance > 4:
					Geometry.box(self, Vector3(x + 0.2, 0.008, z + 0.2), Vector3(0.35, 0.025, 0.27), MOSS)
	# Jagged undersides and four bridges.
	for x in range(-6, 7):
		for z in range(-6, 7):
			if Vector2(x, z).length() < 6.4 and (x + z) % 2 == 0:
				var depth := 0.8 + float(absi(x * 7 + z * 3) % 5) * 0.22
				Geometry.box(self, Vector3(x, -0.45 - depth / 2, z), Vector3(0.94, depth, 0.94), STONE[0])
	for i in range(7, 12):
		for j in range(-1, 2):
			for point: Vector3 in [Vector3(i, 0, j), Vector3(-i, 0, j), Vector3(j, 0, i), Vector3(j, 0, -i)]:
				tiles[Vector2i(int(point.x), int(point.z))] = true
				Geometry.box(self, point + Vector3(0, -0.23, 0), Vector3(0.96, 0.45, 0.96), STONE[absi(i + j) % 4])

func _build_altar():
	# Concentric ritual dais inlaid with glowing lines.
	Geometry.cylinder(self, Vector3(0, 0.05, 0), 2.35, 0.18, STONE[0], 32)
	Geometry.cylinder(self, Vector3(0, 0.15, 0), 1.9, 0.12, STONE[2], 32)
	_add_rune_ring(2.65, 0.035, GOLD)
	_add_rune_ring(1.52, 0.23, GOLD)
	_add_rune_ring(0.95, 0.24, PURPLE)
	for i in range(8):
		var angle := TAU * i / 8.0
		var line := Geometry.box(self, Vector3(sin(angle) * 2.0, 0.245, cos(angle) * 2.0), Vector3(0.045, 0.025, 1.25), GOLD)
		line.rotation.y = angle
	crystal = Node3D.new()
	crystal.name = "AltarCrystal"
	crystal.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(crystal)
	crystal.position = Vector3(0, 1.55, 0)
	Geometry.gem(crystal, Vector3.ZERO, Vector3(0.85, 2.25, 0.85), PURPLE)
	Geometry.gem(crystal, Vector3(0.1, 0.05, 0.1), Vector3(0.45, 1.8, 0.45), CYAN)
	var light := OmniLight3D.new()
	light.light_color = Color('bb6eff')
	light.light_energy = 2.0
	light.omni_range = 7
	crystal.add_child(light)

func _add_rune_ring(radius: float, y: float, material: Material):
	for i in range(48):
		var angle := TAU * i / 48.0
		var point := Vector3(sin(angle) * radius, y, cos(angle) * radius)
		var size := Vector3(0.07, 0.025, radius * TAU / 48.0 + 0.03)
		Geometry.box(self, point, size, material).rotation.y = angle

func _add_floor_tile(x: int, z: int):
	var key := Vector2i(x, z)
	if tiles.has(key):
		return
	tiles[key] = true
	Geometry.box(self, Vector3(x, -0.23, z), Vector3(0.96, 0.45, 0.96), STONE[absi(x * 13 + z * 7) % 4])
	if (x + z) % 3 == 0:
		Geometry.box(self, Vector3(x, -1.15, z), Vector3(0.92, 1.5, 0.92), STONE[0])

func _add_island(center: Vector2i, radius: int):
	for x in range(center.x - radius, center.x + radius + 1):
		for z in range(center.y - radius, center.y + radius + 1):
			if Vector2(x - center.x, z - center.y).length() < radius + 0.3:
				_add_floor_tile(x, z)

func _build_outer_islands():
	_add_island(Vector2i(-15, 0), 5)
	_add_island(Vector2i(15, 0), 5)
	_add_island(Vector2i(0, -15), 5)
	_add_island(Vector2i(15, -15), 4)
	for i in range(16):
		for j in range(-1, 2):
			_add_floor_tile(i, -15 + j)
			_add_floor_tile(15 + j, -i)
	Geometry.cylinder(self, Vector3(15, 0.06, -15), 1.7, 0.12, GOLD, 16)
	Geometry.gem(self, Vector3(15, 1.5, -15), Vector3(1, 2.6, 1), CYAN)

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
