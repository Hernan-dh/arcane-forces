extends Area3D
## A physical counterweight must react with the plate continuously before it latches.

const Geometry = preload("res://assets/ruins/geometry.gd")
const Stone = preload("res://assets/materials/stone_0.tres")
const Gold = preload("res://assets/materials/gold.tres")

var _pressed_for := 0.0
var _inlay := StandardMaterial3D.new()
var _disc: MeshInstance3D

func _ready():
	Geometry.cylinder(self, Vector3.UP * 0.024, 0.90, 0.057, Stone, 12)
	Geometry.cylinder(self, Vector3.UP * 0.057, 0.77, 0.049, Gold, 12)
	_disc = Geometry.cylinder(self, Vector3.UP * 0.092, 0.66, 0.036, _inlay, 12)
	for turn in range(6):
		var angle := TAU * turn / 6.0
		var notch := Geometry.box(self, Vector3(cos(angle) * 0.62, 0.109, sin(angle) * 0.62),
			Vector3(0.22, 0.025, 0.06), Gold)
		notch.rotation.y = -angle
	set_lit(false)

func test_weight(weight: RigidBody3D, delta: float) -> bool:
	if is_instance_valid(weight) and overlaps_body(weight):
		var offset := weight.global_position - global_position
		if Vector2(offset.x, offset.z).length_squared() < 0.55 * 0.55 and absf(weight.linear_velocity.y) < 0.8:
			_pressed_for += delta
			return _pressed_for >= 0.09
	_pressed_for = 0.0
	return false

func set_lit(value: bool):
	_inlay.albedo_color = Color("#4bd0c9") if value else Color("#27494c")
	_inlay.emission_enabled = value
	_inlay.emission = Color("#61e1d5")
	_inlay.emission_energy_multiplier = 0.8
	_disc.position.y = 0.073 if value else 0.092
