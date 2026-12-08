extends StaticBody3D
## A carved console with a readable glyph and a light that can be toggled.

const Geometry = preload("res://assets/ruins/geometry.gd")
const Stone = preload("res://assets/materials/stone_0.tres")
const Trim = preload("res://assets/materials/gold.tres")

@export var glyph := ""
@export var accent := Color("#f3b26a")
@export var height := 0.93

@onready var use_point = $UsePoint
var _inlay := StandardMaterial3D.new()
var _glyph_label: Label3D

func _ready():
	Geometry.cylinder(self, Vector3.UP * 0.10, 0.34, 0.20, Stone, 8)
	Geometry.cylinder(self, Vector3.UP * height * 0.43, 0.22, height * 0.72, Stone, 6)
	Geometry.cylinder(self, Vector3.UP * (height - 0.14), 0.305, 0.15, Trim, 8)
	Geometry.cylinder(self, Vector3.UP * (height - 0.06), 0.265, 0.10, _inlay, 8)
	var shape := CylinderShape3D.new()
	shape.radius = 0.29
	shape.height = height
	var hull := CollisionShape3D.new()
	hull.shape = shape
	hull.position.y = height * 0.5
	add_child(hull)
	if not glyph.is_empty():
		_glyph_label = Label3D.new()
		_glyph_label.text = glyph
		_glyph_label.position.y = height + 0.30
		_glyph_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_glyph_label.font_size = 40
		_glyph_label.pixel_size = 0.0041
		_glyph_label.outline_size = 10
		_glyph_label.outline_modulate = Color("#211927")
		add_child(_glyph_label)
	set_lit(false)

func set_lit(value: bool):
	_inlay.albedo_color = accent if value else accent.darkened(0.60)
	_inlay.emission_enabled = value
	_inlay.emission = accent
	_inlay.emission_energy_multiplier = 0.55
	if _glyph_label != null:
		_glyph_label.modulate = accent.lightened(0.24) if value else accent.darkened(0.15)
