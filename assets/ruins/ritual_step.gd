extends StaticBody3D
## An editable dais tier with a bevel that actor capsules can walk up.

const Geometry = preload("res://assets/ruins/geometry.gd")

@export var radius := 1.0
@export var rise := 0.12
@export var bevel := 0.2
@export var visual_y := 0.06
@export var visual_depth := 0.12
@export_range(3, 64) var sides := 32
@export_range(3, 64) var bevel_sides := 32
@export var material: Material

func _ready():
	Geometry.cylinder(self, Vector3.UP * visual_y, radius, visual_depth, material, sides)
	var points := PackedVector3Array()
	for index in bevel_sides:
		var angle := TAU * index / bevel_sides
		var radial := Vector3(cos(angle), 0, sin(angle))
		points.append(radial * (radius + bevel))
		points.append(radial * radius + Vector3.UP * rise)
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)
