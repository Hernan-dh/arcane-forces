extends StaticBody3D

const Geometry = preload("res://assets/ruins/geometry.gd")
const Meshes = preload("res://assets/ruins/stylized_meshes.gd")
const Stone = preload("res://assets/materials/stone_0.tres")
const OldStone = preload("res://assets/materials/stone_1.tres")
const Moss = preload("res://assets/materials/moss.tres")
const Gold = preload("res://assets/materials/gold.tres")

@export var requirement: StringName
@export var width := 3.5
@export var covered_in_moss := false

var opened := false
@onready var barrier: CollisionShape3D = $Barrier
@onready var slab: Node3D = $Slab

func _ready():
	var hull := BoxShape3D.new()
	hull.size = Vector3(width, 2.55, 0.34)
	barrier.shape = hull
	barrier.position.y = hull.size.y * 0.5
	var masonry := Meshes.flagstone(0.13)
	var count := maxi(3, ceili(width / 0.88))
	var course := width / count
	for row in range(4):
		for column in count:
			var block := MeshInstance3D.new()
			block.mesh = masonry
			block.material_override = OldStone if (row + column * 2) % 4 == 1 else Stone
			block.position = Vector3((column + 0.5) * course - width * 0.5, 0.32 + row * 0.63, 0)
			block.scale = Vector3(course * 1.03, 0.66, 0.37)
			slab.add_child(block)
	for side: float in [-1.0, 1.0]:
		Geometry.box(self, Vector3(width * 0.48 * side, 1.26, 0), Vector3(0.25, 2.53, 0.49), OldStone)
	Geometry.box(self, Vector3(0, 2.61, 0), Vector3(width, 0.23, 0.57), Stone)
	if covered_in_moss:
		for i in count * 2:
			var x := width * (float(i) / (count * 2 - 1) - 0.5)
			Geometry.cylinder(slab, Vector3(x, 2.50 - 0.034 * (i % 3), 0.16), 0.21, 0.10, Moss, 6)
			var fringe := 0.17 + 0.12 * (i % 4)
			Geometry.box(slab, Vector3(x, 2.49 - fringe * 0.5, 0.207), Vector3(0.052, fringe, 0.035), Moss)
	else:
		for x: float in [-width * 0.28, 0.0, width * 0.28]:
			var trim := Geometry.box(slab, Vector3(x, 1.56, 0.196), Vector3(0.14, 0.14, 0.049), Gold)
			trim.rotation.z = PI / 4.0

func open(immediate := false):
	if opened:
		return
	opened = true
	if immediate:
		_finish()
	else:
		var slide := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		slide.tween_property(slab, "position:y", -2.73, 0.55)
		slide.tween_callback(_finish)

func _finish():
	slab.hide()
	barrier.set_deferred("disabled", true)
