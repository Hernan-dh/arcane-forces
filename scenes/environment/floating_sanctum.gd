extends Node3D

const InputLabels = preload("res://scenes/ui/input_labels.gd")
const TrainingLayout = preload("res://scenes/training/training_layout.gd")
const Site = preload("res://scenes/environment/ruins_site.gd")
const LedgeGuard = preload("res://physics/ledge_guard.gd")
const Layout = preload("res://scenes/environment/ruins_layout.gd")
const SanctumArt = preload("res://scenes/environment/sanctum_art.gd")
const Exploration = preload("res://scenes/exploration/exploration.gd")
const Maple = preload("res://assets/ruins/red_tree.gd")
const VIOLET = preload("res://assets/materials/crystal_violet.tres")
const CRYSTAL_MESH = preload("res://assets/ruins/crystal.tres")

@export var layout: Layout
@export var training_layout: TrainingLayout

var tiles: Dictionary[Vector2i, int] = {}
var _sites: Array[Site] = []
var _attune_hint: String
var crystal: Node3D
var attuned_count := 0
var crystal_time := 0.0

@onready var gate: Node3D = $RuneGate
@onready var gate_barrier: CollisionShape3D = $RuneGate/Barrier
@onready var obelisks: Node3D = $Obelisks
@onready var terrain: StaticBody3D = $Terrain
@onready var art: SanctumArt = $SanctumArt
@onready var exploration: Exploration = $Exploration

func _ready():
	_sites = exploration.sites()
	_sites.append(art.portal)
	var occupied: Dictionary[Vector2i, bool] = {}
	var approach: Dictionary[Vector2i, bool] = {}
	if training_layout != null:
		occupied = training_layout.floor_cells(self)
		approach = training_layout.approach_cells(self)
	tiles = layout.generate(self, _sites, occupied, approach)
	_attune_hint = "Crimsonwood · %s to attune the obelisks" % InputLabels.for_action(&"interact")
	_build_altar($Altar)
	_build_floor_collision()
	art.build(tiles, _sites)

func walkable_cells(grid: LedgeGuard) -> Dictionary[Vector2i, bool]:
	# Outline the joined footprint so the seam between the court and its approaches stays open.
	var cells: Dictionary[Vector2i, bool] = {}
	for tile in tiles:
		cells[grid.cell_at(to_global(Vector3(tile.x, 0, tile.y)))] = true
	if training_layout != null:
		cells.merge(training_layout.floor_cells(grid))
	return cells

func _process(delta: float):
	crystal_time += delta
	crystal.position.y = 1.55 + sin(crystal_time * 1.6) * 0.13
	crystal.rotation.y += delta * 0.35

func track_player(target: Node3D):
	for node in find_children("Tree*", "StaticBody3D"):
		var maple := node as Maple
		if maple != null:
			maple.track_player(target)

func _build_altar(altar: Node3D):
	crystal = Node3D.new()
	crystal.name = "AltarCrystal"
	crystal.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	altar.add_child(crystal)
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

func _has_full_row(cells: Dictionary[Vector2i, int], start: Vector2i, width: int) -> bool:
	for x in range(width):
		if not cells.has(start + Vector2i(x, 0)):
			return false
	return true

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
	for site in _sites:
		if world_point.distance_squared_to(site.global_position) < site.area_radius_squared:
			return site.area_title
	var point := to_local(world_point)
	var region := layout.region_at(Vector2(point.x, point.z))
	return _attune_hint if region == "Crimsonwood" and attuned_count < obelisk_count() else region
