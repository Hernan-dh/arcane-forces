extends StaticBody3D

const Geometry = preload("res://assets/ruins/geometry.gd")
const Meshes = preload("res://assets/ruins/stylized_meshes.gd")
const Stone := [
	preload("res://assets/materials/stone_0.tres"),
	preload("res://assets/materials/stone_1.tres"),
	preload("res://assets/materials/stone_2.tres"),
]

@export var courses := PackedInt32Array([3, 4, 3, 2, 1])
@export var weather_seed := 41

func _ready():
	var rng := RandomNumberGenerator.new()
	rng.seed = weather_seed
	var ashlar := Meshes.flagstone(0.16)
	for i in courses.size():
		var x := (float(i) - (courses.size() - 1.0) * 0.5) * 0.94
		var height := float(courses[i]) * 0.44
		if height <= 0.0:
			continue
		for row in range(courses[i]):
			var block := MeshInstance3D.new()
			block.mesh = ashlar
			block.material_override = Stone[rng.randi_range(0, 2)]
			block.position = Vector3(x + rng.randf_range(-0.045, 0.045), (float(row) + 0.5) * 0.44,
				rng.randf_range(-0.055, 0.055))
			block.rotation.y = rng.randf_range(-0.068, 0.068)
			block.scale = Vector3(0.946, 0.454, rng.randf_range(0.53, 0.78))
			add_child(block)
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.94, height, 0.64)
		var collider := CollisionShape3D.new()
		collider.position = Vector3(x, height * 0.5, 0)
		collider.shape = shape
		add_child(collider)
		if i % 2 == 0:
			Geometry.box(self, Vector3(x + 0.12, height + 0.016, 0.18), Vector3(0.38, 0.056, 0.29),
				preload("res://assets/materials/moss.tres"))
