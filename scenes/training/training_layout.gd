extends Node3D
## The arena is permanent. TrainingCourt replaces only the encounter inside it.

const InputLabels = preload("res://scenes/ui/input_labels.gd")
const Target = preload("res://scenes/training/practice_target.gd")
const Meshes = preload("res://assets/ruins/stylized_meshes.gd")
const Geometry = preload("res://assets/ruins/geometry.gd")
const Stone = preload("res://assets/materials/stone_1.tres")
const DarkStone = preload("res://assets/materials/stone_0.tres")
const Encounter = preload("res://scenes/training/training_encounter.gd")
const WarmStone = preload("res://assets/materials/stone_2.tres")
const Gold = preload("res://assets/materials/gold.tres")
const RuneShader = preload("res://assets/shaders/ritual_inlay.gdshader")

@export var court: Rect2i
@export var apron: Rect2i
@export_range(0, 12) var approach_length := 3

@onready var terrain: StaticBody3D = $Terrain

func _ready():
	_build_floor()
	for marker: Marker3D in $Cover.get_children():
		_add_cover(marker.position, marker.scale)

func contains(world_point: Vector3, margin: float) -> bool:
	var point := to_local(world_point)
	return point.x >= court.position.x - 0.5 - margin and point.x <= court.end.x - 0.5 + margin \
		and point.z >= court.position.y - margin and point.z <= court.end.y + margin

func floor_cells(grid: Node3D) -> Dictionary[Vector2i, bool]:
	var cells: Dictionary[Vector2i, bool] = {}
	_project_cells(court, grid, cells)
	_project_cells(apron, grid, cells)
	return cells

func approach_cells(grid: Node3D) -> Dictionary[Vector2i, bool]:
	var cells: Dictionary[Vector2i, bool] = {}
	_project_cells(Rect2i(apron.position - Vector2i(0, approach_length), Vector2i(apron.size.x, approach_length)),
		grid, cells)
	return cells

func _project_cells(section: Rect2i, grid: Node3D, cells: Dictionary[Vector2i, bool]):
	for x in range(section.position.x, section.end.x):
		for z in range(section.position.y, section.end.y):
			var point := grid.to_local(to_global(Vector3(x, 0, z + 0.5)))
			cells[Vector2i(roundi(point.x), roundi(point.z))] = true

func mark_stations(checkpoint_rune: Marker3D, entrance: Node3D, water: Node3D, encounter: Encounter):
	var rune := to_local(checkpoint_rune.global_position)
	_add_rune(rune + Vector3.UP * 0.016)
	_sign("%s / %s   RESET DRILL" % [InputLabels.for_action(&"interact"), InputLabels.for_action(&"reset_training")],
		rune + Vector3(0.12, 0.75, -0.05), 18)
	_sign("SPELL TRAINING", to_local(entrance.global_position) + Vector3.UP * 4.38, 31)
	_sign("SHALLOW WATER", to_local(water.global_position) + Vector3(0, 0.8, -2.11), 17)
	_station_sign("FIXED TARGETS", encounter.targets.get_node_or_null("FixedCenter"), Vector3(0.04, 1.85, -1.27), 19)
	_station_sign("MOVING TARGETS", encounter.targets.get_node_or_null("NearRunner"), Vector3(2.9, 1.85, -1.2), 19)
	_station_sign("MELEE SQUAD", encounter.squads.get_node_or_null("Melee"), Vector3(-0.25, 2.85, -2), 21)
	_station_sign("RANGED SQUAD", encounter.squads.get_node_or_null("Ranged"), Vector3(0.05, 2.85, -2.22), 21)
	for child in encounter.targets.get_children():
		var target := child as Target
		if target != null and not target.travel.is_zero_approx():
			var start := to_local(target.global_position)
			var finish := to_local(encounter.targets.to_global(target.position + target.travel))
			_mark_track(start + Vector3.UP * 0.013, finish - start)

func _station_sign(title: String, anchor: Node3D, offset: Vector3, font_size: int):
	if anchor != null:
		_sign(title, to_local(anchor.global_position) + offset, font_size)

func _build_floor():
	var groups := [[], [], []]
	_lay_paving(court, groups, false)
	_lay_paving(apron, groups, true)
	var paving := Meshes.flagstone(0.095)
	for i in range(groups.size()):
		var transforms: Array[Transform3D] = []
		transforms.assign(groups[i])
		Meshes.batch(self, "Paving%d" % i, paving, [DarkStone, Stone, WarmStone][i], transforms)
	_add_crags()

func _lay_paving(section: Rect2i, groups: Array, is_apron: bool):
	if not section.has_area():
		return
	var center := Vector2(section.position) + Vector2(section.size) * 0.5
	_box_collision(Vector3(center.x - 0.5, -0.225, center.y), Vector3(section.size.x, 0.44, section.size.y))
	var base := Basis.from_scale(Vector3(0.97, 0.40, 0.97))
	for x in range(section.position.x, section.end.x):
		for z in range(section.position.y, section.end.y):
			var color_index := absi(x * 17 + z * 13) % groups.size()
			if is_apron:
				color_index = 1 + absi(x) % 2
			elif x == 0:
				color_index = 2
			groups[color_index].append(Transform3D(base, Vector3(x, -0.2, z + 0.5)))

func _add_crags():
	var silhouettes: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 461
	for edge in range(4):
		var span := 17 if edge < 2 else 14
		var direction := -1.0 if edge % 2 == 0 else 1.0
		for i in range(span):
			var fraction := float(i) / (span - 1)
			var point := Vector3(lerpf(court.position.x + 0.1, court.end.x - 1.1, fraction), 0,
				lerpf(court.position.y + 0.54, court.end.y - 0.54, (direction + 1.0) * 0.5))
			if edge >= 2:
				point = Vector3(lerpf(court.position.x + 0.14, court.end.x - 1.14, (direction + 1.0) * 0.5), 0,
					lerpf(court.position.y + 0.7, court.end.y - 0.7, fraction))
			var depth := rng.randf_range(1.7, 5.5)
			var mass := Vector3(rng.randf_range(0.9, 1.7), depth, rng.randf_range(0.84, 1.44))
			silhouettes.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(mass),
				point + Vector3.DOWN * (0.25 + depth * 0.5)))
	Meshes.batch(self, "Undercroft", Meshes.crag(321), DarkStone, silhouettes)

func _add_cover(base: Vector3, size: Vector3):
	var lower := Geometry.box(self, base + Vector3.UP * 0.25, Vector3(size.x, 0.5, size.z), DarkStone)
	lower.name = "CoverStone"
	Geometry.box(self, base + Vector3.UP * 0.74, Vector3(size.x * 0.93, 0.48, size.z * 0.91), Stone)
	_box_collision(base + Vector3.UP * size.y * 0.5, size)

func _box_collision(point: Vector3, size: Vector3):
	var shape := BoxShape3D.new()
	shape.size = size
	_add_collision(shape, point)

func _add_collision(shape: Shape3D, point: Vector3):
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = point
	terrain.add_child(collision)

func _add_rune(point: Vector3):
	var rune := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.7, 1.7)
	var material := ShaderMaterial.new()
	material.shader = RuneShader
	material.set_shader_parameter("seal", true)
	rune.mesh = plane
	rune.material_override = material
	rune.position = point
	rune.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rune)

func _mark_track(start: Vector3, travel: Vector3):
	var marks := ceili(travel.length() / 0.37)
	for i in range(marks + 1):
		var point := start + travel * float(i) / marks
		var width := 0.16 if i == 0 or i == marks else 0.09
		Geometry.box(self, point, Vector3(width, 0.016, 0.045), Gold)

func _sign(message: String, point: Vector3, font_size: int):
	var sign := Label3D.new()
	sign.text = message
	sign.position = point
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.font_size = font_size
	sign.outline_size = 9
	sign.pixel_size = 0.0084
	sign.modulate = Color("#ffd498")
	sign.outline_modulate = Color("#222038")
	add_child(sign)
