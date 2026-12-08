extends StaticBody3D

const Meshes = preload("res://assets/ruins/stylized_meshes.gd")
const STONE := [
	preload("res://assets/materials/stone_1.tres"),
	preload("res://assets/materials/stone_2.tres"),
	preload("res://assets/materials/stone_3.tres"),
]
const MOSS := [Color("#596936"), Color("#859444"), Color("#a5a34b"), Color("#384f35")]

func _ready():
	var rng := RandomNumberGenerator.new()
	rng.seed = 217
	var ashlar := Meshes.flagstone(0.07)
	for side in [-1.0, 1.0]:
		_block("Plinth", ashlar, Vector3(side * 1.45, 0.11, 0), Vector3(0.88, 0.22, 0.98), STONE[2])
		for course in range(4):
			var offset := rng.randf_range(-0.037, 0.037)
			var point := Vector3(side * 1.45 + offset, 0.46 + course * 0.46, offset * 0.5)
			_block("PierStone", ashlar, point, Vector3(0.69, 0.478, 0.83), STONE[(course + (1 if side > 0 else 0)) % STONE.size()])
		_block("Impost", ashlar, Vector3(side * 1.45, 2.11, 0), Vector3(0.86, 0.20, 0.96), STONE[1])

	var voussoirs := SurfaceTool.new()
	for i in range(11):
		var angle := PI * i / 11.0
		var end := PI * (i + 1) / 11.0
		var is_key := i == 5
		var bevel := 0.055 if is_key else 0.033
		var profile := _arch_stone(angle + 0.009, end - 0.009, bevel, is_key)
		voussoirs.begin(Mesh.PRIMITIVE_TRIANGLES)
		voussoirs.set_smooth_group(-1)
		_front(voussoirs, profile, 0.44 + bevel, false)
		_front(voussoirs, profile, -0.44, true)
		for j in range(profile.size()):
			var next := (j + 1) % profile.size()
			var a := Vector3(profile[j].x, profile[j].y, 0.44 + bevel)
			var b := Vector3(profile[next].x, profile[next].y, 0.44 + bevel)
			var c := Vector3(b.x, b.y, -0.44)
			var d := Vector3(a.x, a.y, -0.44)
			_triangle(voussoirs, a, c, d)
			_triangle(voussoirs, a, b, c)
		voussoirs.generate_normals()
		var stone := MeshInstance3D.new()
		stone.name = "Keystone" if is_key else "ArchStone"
		stone.mesh = voussoirs.commit()
		stone.material_override = STONE[1 if is_key else rng.randi_range(0, STONE.size() - 1)]
		add_child(stone)
	_add_moss(rng)

func _arch_stone(angle: float, end: float, bevel: float, is_key: bool) -> PackedVector2Array:
	var inner := 1.10 - (0.08 if is_key else 0.0)
	var outer := 1.80 + (0.17 if is_key else 0.0)
	var center := Vector2(0.0, 2.13)
	var start := Vector2.from_angle(angle)
	var finish := Vector2.from_angle(end)
	var middle := Vector2.from_angle((angle + end) * 0.5)
	return PackedVector2Array([
		center + start * (inner + bevel), center + start * (outer - bevel),
		center + middle * outer, center + finish * (outer - bevel),
		center + finish * (inner + bevel), center + middle * inner,
	])

func _front(surface: SurfaceTool, profile: PackedVector2Array, z: float, reverse: bool):
	for i in range(1, profile.size() - 1):
		var a := Vector3(profile[0].x, profile[0].y, z)
		var b := Vector3(profile[i].x, profile[i].y, z)
		var c := Vector3(profile[i + 1].x, profile[i + 1].y, z)
		_triangle(surface, a, b if reverse else c, c if reverse else b)

func _block(title: String, mesh: Mesh, point: Vector3, size: Vector3, material: Material):
	var block := MeshInstance3D.new()
	block.name = title
	block.mesh = mesh
	block.material_override = material
	block.transform = Transform3D(Basis.from_scale(size), point)
	add_child(block)

func _add_moss(rng: RandomNumberGenerator):
	var patches: Array[Transform3D] = []
	var tints: Array[Color] = []
	for i in range(27):
		var angle := rng.randf_range(0.48, 2.64)
		var radial := Vector2.from_angle(angle) * 1.78
		var point := Vector3(radial.x, 2.16 + radial.y, rng.randf_range(-0.48, 0.54))
		var size := Vector3(rng.randf_range(0.18, 0.37), rng.randf_range(0.10, 0.19), rng.randf_range(0.14, 0.31))
		patches.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(size), point))
		tints.append(MOSS[i % MOSS.size()])
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.94
	Meshes.batch(self, "ArchMoss", Meshes.crag(87), material, patches, tints)

func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3):
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)
