extends "res://assets/ruins/reactive_surface.gd"

const Meshes = preload("res://assets/ruins/stylized_meshes.gd")

@export var leaf_color := Color("#4caf8c")

var _settle: Tween

func _ready():
	super._ready()
	var rng := RandomNumberGenerator.new()
	rng.seed = 101
	var transforms: Array[Transform3D] = []
	var tints: Array[Color] = []
	for i in range(17):
		var yaw := TAU * i / 17.0 + rng.randf_range(-0.25, 0.25)
		var length := rng.randf_range(0.25, 0.66)
		var inclination := rng.randf_range(-1.28, -0.48)
		var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, inclination)
		transforms.append(Transform3D(basis.scaled(Vector3(0.71, 1.0, 1.0) * length), Vector3.UP * 0.025))
		tints.append(leaf_color.lerp(Color("#9bdd86"), rng.randf_range(0.05, 0.56)))
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	Meshes.batch($Leaves, "Fronds", Meshes.leaf(), material, transforms, tints)

func disturb(point: Vector3, strength: float):
	var offset := global_position - point
	var lean := Vector2(offset.x, offset.z).normalized()
	if lean.is_zero_approx():
		lean = Vector2.RIGHT
	if _settle != null:
		_settle.kill()
	var angle := clampf(strength, 0.18, 0.70)
	_settle = create_tween()
	_settle.tween_property($Leaves, "rotation", Vector3(lean.y, 0, -lean.x) * angle, 0.09)
	_settle.tween_property($Leaves, "rotation", Vector3.ZERO, 0.58).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
