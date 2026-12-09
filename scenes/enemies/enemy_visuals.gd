extends Node3D
## Low-poly forms with a shared pose interface for the combat telegraphs.

const Meshes = preload("res://assets/ruins/stylized_meshes.gd")
const Crystal = preload("res://assets/ruins/crystal.tres")
const Aqua = preload("res://assets/materials/crystal_aqua.tres")
const Violet = preload("res://assets/materials/crystal_violet.tres")
const Stone = preload("res://assets/materials/stone_2.tres")
const DeepStone = preload("res://assets/materials/stone_0.tres")

enum Form { CONSTRUCT, SHADE, THORN_BEAST, DRONE }

@export var form := Form.CONSTRUCT

static var _bevel := Meshes.flagstone(0.14)
static var _facet := Meshes.crag(48)
var _limbs: Array[Node3D] = []
var _ornaments: Array[Node3D] = []
var _head: Node3D
var _time := 0.0
var _gait := 0.0

func _ready():
	match form:
		Form.CONSTRUCT: _construct()
		Form.SHADE: _shade()
		Form.THORN_BEAST: _beast()
		Form.DRONE: _drone()

func pose(speed: float, warning: bool, delta: float):
	_time += delta
	_gait += speed * delta * 4.8
	var stride := sin(_gait) * minf(speed * 0.20, 0.55)
	match form:
		Form.CONSTRUCT:
			_limbs[0].rotation.x = -1.08 if warning else stride * 0.6
			_limbs[1].rotation.x = -1.08 if warning else -stride * 0.6
			_limbs[2].rotation.x = -stride * 0.68
			_limbs[3].rotation.x = stride * 0.68
			_head.position.y = 1.93 + sin(_time * 4.0) * 0.06
		Form.SHADE:
			position.y = sin(_time * 3.0) * 0.105 + (0.09 if warning else 0.0)
			for i in range(_ornaments.size()):
				_ornaments[i].rotation.x = sin(_time * 4.7 + i * 1.35) * 0.22 - speed * 0.065
		Form.THORN_BEAST:
			for i in range(4):
				_limbs[i].rotation.x = stride if i == 0 or i == 3 else -stride
			_head.rotation.x = 0.28 if warning else sin(_gait * 2.0) * 0.085 * minf(speed, 1.0)
			_ornaments[0].rotation.y = sin(_time * 3.1) * 0.23
		Form.DRONE:
			position.y = sin(_time * 3.15) * 0.10
			_ornaments[0].rotation.z += delta * (3.0 if warning else 0.72)
			_ornaments[1].rotation.y += delta * (2.5 if warning else 1.05)
			_head.rotation.y -= delta * 0.9

func _construct():
	var umber := _material(Color("#52424c"))
	var sand := _material(Color("#c19a72"))
	var cold_joint := _material(Color("#383746"))
	_part(_bevel, Vector3(0, 1.24, 0), Vector3(0.99, 0.67, 0.66), Stone, Vector3(0, 0.13, 0))
	_part(_facet, Vector3(0, 1.53, 0.01), Vector3(0.98, 0.42, 0.69), sand)
	_part(_bevel, Vector3(0, 0.77, 0.04), Vector3(0.55, 0.36, 0.53), umber)
	_part(_bevel, Vector3(0, 1.21, 0.34), Vector3(0.46, 0.49, 0.17), DeepStone, Vector3(0, 0, 0.78))
	_part(Crystal, Vector3(0, 1.23, 0.45), Vector3(0.33, 0.44, 0.23), Aqua)
	_head = _pivot(Vector3(0, 1.93, 0.015))
	_part(Crystal, Vector3.ZERO, Vector3(0.47, 0.72, 0.47), Aqua, Vector3(0, 0.38, 0), _head)
	for side in [-1.0, 1.0]:
		var shoulder := _pivot(Vector3(side * 0.61, 1.43, 0))
		_limbs.append(shoulder)
		_part(_facet, Vector3(side * 0.09, 0.05, 0), Vector3(0.55, 0.59, 0.63), Stone,
			Vector3(0.15, side * 0.65, side * -0.32), shoulder)
		_part(_bevel, Vector3(side * 0.19, -0.24, 0.015), Vector3(0.24, 0.38, 0.28), cold_joint,
			Vector3(0, 0, side * 0.25), shoulder)
		_part(_facet, Vector3(side * 0.23, -0.55, 0.035), Vector3(0.45, 0.51, 0.46), sand,
			Vector3(0.13, side * 0.43, -side * 0.27), shoulder)
		_part(_bevel, Vector3(side * 0.23, -0.68, 0.065), Vector3(0.37, 0.25, 0.39), DeepStone,
			Vector3(0, side * 0.2, -side * 0.17), shoulder)
	for side in [-1.0, 1.0]:
		var leg := _pivot(Vector3(side * 0.23, 0.62, 0.0))
		_limbs.append(leg)
		_part(_facet, Vector3(0, -0.13, 0), Vector3(0.36, 0.42, 0.38), umber, Vector3.ZERO, leg)
		_part(_bevel, Vector3(0, -0.37, 0.015), Vector3(0.39, 0.34, 0.37), Stone,
			Vector3(0, side * 0.16, side * 0.12), leg)
		_part(_bevel, Vector3(0, -0.52, 0.13), Vector3(0.43, 0.19, 0.56), sand,
			Vector3(0, side * 0.1, 0), leg)

func _shade():
	var cloak := _material(Color("#522760"), 0.13)
	cloak.cull_mode = BaseMaterial3D.CULL_DISABLED
	var hem := _material(Color("#9f52bd"), 0.27)
	hem.cull_mode = BaseMaterial3D.CULL_DISABLED
	var face_shadow := _material(Color("#171125"))
	var eyes := _material(Color("#ee8bff"), 0.86)
	_part(_facet, Vector3(0, 1.05, 0), Vector3(0.83, 1.13, 0.55), cloak)
	_part(Crystal, Vector3(0, 1.67, 0), Vector3(0.90, 0.98, 0.76), cloak,
		Vector3(-0.28, 0.10, 0.05))
	_part(_facet, Vector3(0, 1.62, 0.267), Vector3(0.59, 0.54, 0.21), face_shadow,
		Vector3(-0.08, 0.0, 0.02))
	_part(_bevel, Vector3(0, 1.40, 0.25), Vector3(0.52, 0.105, 0.30), hem)
	for side in [-1.0, 1.0]:
		_part(Crystal, Vector3(side * 0.113, 1.64, 0.38), Vector3(0.078, 0.15, 0.10), eyes,
			Vector3(0, 0, side * -0.25))
		var arm := _pivot(Vector3(side * 0.28, 1.25, 0.02))
		_ornaments.append(arm)
		_rag(arm, Vector3.ZERO, Vector3(side * 0.31, -0.16, 0.09),
			Vector3(side * 0.48, -0.52, 0.12), 0.24, hem)
	for i in range(6):
		var angle := TAU * i / 6.0
		var radial := Vector3(cos(angle), 0, sin(angle))
		var rag := _pivot(Vector3(0, 0.93, 0) + radial * 0.26)
		_ornaments.append(rag)
		_rag(rag, Vector3.ZERO, radial * 0.16 + Vector3.DOWN * 0.48,
			radial * 0.35 + Vector3.DOWN * (0.70 + 0.12 * (i % 3)),
			0.33, hem if i % 3 == 0 else cloak)
	_part(Crystal, Vector3(0, 1.20, 0.33), Vector3(0.15, 0.22, 0.11), Violet)

func _beast():
	var hide := _material(Color("#6c526e"))
	var dark := _material(Color("#3c2b51"))
	var bone := _material(Color("#c1a08d"))
	var eyes := _material(Color("#ed9f4e"), 0.77)
	_part(_facet, Vector3(0, 0.74, -0.07), Vector3(0.82, 0.67, 1.39), hide,
		Vector3(0.04, -0.25, -0.02))
	_part(_facet, Vector3(0, 0.89, 0.46), Vector3(0.74, 0.62, 0.75), dark)
	_head = _pivot(Vector3(0, 0.83, 0.72))
	_part(_facet, Vector3(0, 0, 0.05), Vector3(0.56, 0.42, 0.62), bone, Vector3(-0.20, 0, 0), _head)
	_part(_bevel, Vector3(0, -0.13, 0.32), Vector3(0.33, 0.22, 0.51), bone, Vector3(0.26, 0, 0), _head)
	_part(_bevel, Vector3(0, -0.22, 0.33), Vector3(0.31, 0.12, 0.39), dark, Vector3.ZERO, _head)
	for side in [-1.0, 1.0]:
		_part(Crystal, Vector3(side * 0.19, 0.03, 0.26), Vector3(0.078, 0.083, 0.15), eyes,
			Vector3(0, 0, side * 0.42), _head)
		_part(Crystal, Vector3(side * 0.24, 0.22, -0.05), Vector3(0.14, 0.36, 0.14), Violet,
			Vector3(-0.41, 0, -side * 0.37), _head)
	for fore in [-1.0, 1.0]:
		for side in [-1.0, 1.0]:
			var hip := _pivot(Vector3(side * 0.28, 0.65, fore * 0.43))
			_limbs.append(hip)
			_part(_facet, Vector3(side * 0.045, -0.16, -fore * 0.09), Vector3(0.34, 0.49, 0.37), hide,
				Vector3(fore * -0.34, side * 0.2, 0), hip)
			_part(_bevel, Vector3(side * 0.065, -0.42, 0.01), Vector3(0.20, 0.38, 0.21), dark,
				Vector3(fore * 0.31, 0, 0), hip)
			_part(_bevel, Vector3(side * 0.07, -0.58, 0.10), Vector3(0.25, 0.13, 0.37), bone,
				Vector3.ZERO, hip)
	for i in range(5):
		var lean := -0.32 - i * 0.065
		var side := -1.0 if i % 2 == 0 else 1.0
		_part(Crystal, Vector3(0.13 * side, 1.16 + (4 - i) * 0.027, 0.49 - i * 0.25),
			Vector3(0.25, 0.63 - i * 0.065, 0.28), Violet, Vector3(lean, 0, side * 0.25))
	var tail := _pivot(Vector3(0, 0.71, -0.62))
	_ornaments.append(tail)
	_part(_facet, Vector3(0.075, -0.04, -0.32), Vector3(0.29, 0.34, 0.74), dark,
		Vector3(-0.22, 0.25, 0), tail)
	_part(Crystal, Vector3(0.135, -0.17, -0.64), Vector3(0.19, 0.42, 0.19), Violet,
		Vector3(-1.27, 0, 0.25), tail)

func _drone():
	var brass := _material(Color("#c38540"), 0.09)
	var bronze := _material(Color("#744939"))
	var bright := _material(Color("#f5bb55"), 0.28)
	_head = _pivot(Vector3(0, 1.29, 0))
	_part(Crystal, Vector3.ZERO, Vector3(0.49, 0.91, 0.49), Aqua, Vector3.ZERO, _head)
	_part(Crystal, Vector3(0, -0.91, 0), Vector3(0.19, 0.48, 0.19), Aqua, Vector3(0.1, 0.1, 0), _head)
	var outer := _pivot(Vector3(0, 1.32, 0))
	var collar := _pivot(Vector3(0, 1.10, 0))
	_ornaments.append(outer)
	_ornaments.append(collar)
	for i in range(12):
		if i == 2 or i == 8:
			continue
		var angle := TAU * i / 12.0 + 0.12
		var point := Vector3(cos(angle) * 0.67, sin(angle) * 0.67, 0.02)
		var rotation := Vector3(0, 0, angle + PI / 2.0)
		_part(_bevel, point, Vector3(0.34, 0.145, 0.23), brass if i % 2 == 0 else bronze, rotation, outer)
		if i % 2 == 0:
			_part(_bevel, point + Vector3.BACK * 0.12, Vector3(0.13, 0.072, 0.07), bright, rotation, outer)
	for i in range(8):
		var angle := TAU * i / 8.0
		_part(_bevel, Vector3(sin(angle) * 0.46, -0.21, cos(angle) * 0.46),
			Vector3(0.33, 0.18, 0.14), brass, Vector3(0, angle, 0), collar)

func _rag(parent: Node3D, root: Vector3, bend: Vector3, end: Vector3, width: float, material: Material):
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge := Vector3.RIGHT * width
	var points := [
		root - edge * 0.5, root + edge * 0.5, bend + edge * 0.35,
		bend - edge * 0.35, end,
	]
	for index: int in [0, 1, 2, 0, 2, 3, 3, 2, 4]:
		surface.add_vertex(points[index])
	surface.generate_normals()
	_part(surface.commit(), Vector3.ZERO, Vector3.ONE, material, Vector3.ZERO, parent)

func _pivot(point: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = point
	add_child(pivot)
	return pivot

func _part(
	mesh: Mesh, point: Vector3, size: Vector3, material: Material,
	rotation_offset := Vector3.ZERO, parent: Node3D = null
):
	var shape := MeshInstance3D.new()
	shape.mesh = mesh
	shape.material_override = material
	shape.position = point
	shape.rotation = rotation_offset
	shape.scale = size
	if parent == null:
		add_child(shape)
	else:
		parent.add_child(shape)

func _material(color: Color, emission := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.86
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	return material
