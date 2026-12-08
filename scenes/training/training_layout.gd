extends Node3D
## The arena is permanent. TrainingCourt replaces only the encounter inside it.

const Meshes = preload("res://assets/ruins/stylized_meshes.gd")
const Geometry = preload("res://assets/ruins/geometry.gd")
const Stone = preload("res://assets/materials/stone_1.tres")
const DarkStone = preload("res://assets/materials/stone_0.tres")
const WarmStone = preload("res://assets/materials/stone_2.tres")
const Gold = preload("res://assets/materials/gold.tres")
const RuneShader = preload("res://assets/shaders/ritual_inlay.gdshader")

const HALF_WIDTH := 9.5
const FRONT := -8.0
const REAR := 8.0
const BRIDGE_START := -11.0
const APRON_HALF_WIDTH := 3

var floor_centers := PackedVector3Array()

@onready var terrain: StaticBody3D = $Terrain

func _ready():
	_build_floor()
	_add_raised_stone(Vector3(-5.45, 0, 2.05), 1.45)
	_add_cover(Vector3(-1.25, 0, 1.4), Vector3(1.34, 1.02, 0.68))
	_add_cover(Vector3(1.24, 0, 3.21), Vector3(1.12, 1.02, 0.75))
	_add_rune(Vector3(1.5, 0.016, -6.35))
	_mark_track(Vector3(2.15, 0.013, -3.85), 4.8)
	_mark_track(Vector3(2.29, 0.013, -1.65), 4.5)
	_sign("SPELL TRAINING", Vector3(0, 4.38, -8.3), 31)
	_sign("E / T   RESET DRILL", Vector3(1.62, 0.75, -6.4), 18)
	_sign("FIXED TARGETS", Vector3(-4.8, 1.85, -6.15), 19)
	_sign("MOVING TARGETS", Vector3(5.05, 1.85, -5.05), 19)
	_sign("SHALLOW WATER", Vector3(5.4, 0.8, -0.36), 17)
	_sign("MELEE SQUAD", Vector3(-5.65, 2.85, 3.1), 21)
	_sign("RANGED SQUAD", Vector3(5.45, 2.85, 3.1), 21)

func _build_floor():
	var groups := [[], [], []]
	for x in range(-9, 10):
		for z in range(-8, 8):
			var color_index := absi(x * 17 + z * 13) % groups.size()
			if x == 0:
				color_index = 2
			var span := Vector3(0.97, 0.40, 0.97)
			var center := Vector3(x, 0, z + 0.5)
			floor_centers.append(center)
			var stone := Transform3D(Basis.from_scale(span), center + Vector3.DOWN * 0.20)
			groups[color_index].append(stone)
	for x in range(-APRON_HALF_WIDTH, APRON_HALF_WIDTH + 1):
		for z in range(int(BRIDGE_START), int(FRONT)):
			var center := Vector3(x, 0, z + 0.5)
			floor_centers.append(center)
			var bridge_stone := Transform3D(Basis.from_scale(Vector3(0.97, 0.40, 0.97)), center + Vector3.DOWN * 0.20)
			groups[1 + absi(x) % 2].append(bridge_stone)
	var paving := Meshes.flagstone(0.095)
	for i in range(groups.size()):
		var transforms: Array[Transform3D] = []
		transforms.assign(groups[i])
		Meshes.batch(self, "Paving%d" % i, paving, [DarkStone, Stone, WarmStone][i], transforms)
	_box_collision(Vector3(0, -0.225, (FRONT + REAR) * 0.5), Vector3(HALF_WIDTH * 2.0, 0.44, REAR - FRONT))
	_box_collision(Vector3(0, -0.225, (BRIDGE_START + FRONT) * 0.5),
		Vector3(2.0 * APRON_HALF_WIDTH + 1.0, 0.44, FRONT - BRIDGE_START))
	_add_crags()

func _add_crags():
	var silhouettes: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 461
	for edge in range(4):
		var span := 17 if edge < 2 else 14
		var direction := -1.0 if edge % 2 == 0 else 1.0
		for i in range(span):
			var fraction := float(i) / (span - 1)
			var point := Vector3(lerpf(-8.9, 8.9, fraction), 0, direction * 7.46)
			if edge >= 2:
				point = Vector3(direction * 8.86, 0, lerpf(-7.3, 7.3, fraction))
			var depth := rng.randf_range(1.7, 5.5)
			var mass := Vector3(rng.randf_range(0.9, 1.7), depth, rng.randf_range(0.84, 1.44))
			silhouettes.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(mass),
				point + Vector3.DOWN * (0.25 + depth * 0.5)))
	Meshes.batch(self, "Undercroft", Meshes.crag(321), DarkStone, silhouettes)

func _add_raised_stone(base: Vector3, radius: float):
	var point := base + Vector3.UP * 0.105
	Geometry.cylinder(self, point, radius, 0.23, WarmStone, 16)
	var points := PackedVector3Array()
	for i in range(16):
		var angle := TAU * i / 16.0
		var radial := Vector3(cos(angle), 0.0, sin(angle))
		points.append(radial * (radius + 0.28))
		points.append(radial * radius + Vector3.UP * 0.22)
	var bevel := ConvexPolygonShape3D.new()
	bevel.points = points
	_add_collision(bevel, base)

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

func _mark_track(start: Vector3, length: float):
	var marks := ceili(length / 0.37)
	for i in range(marks + 1):
		var point := start + Vector3.RIGHT * length * float(i) / marks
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
