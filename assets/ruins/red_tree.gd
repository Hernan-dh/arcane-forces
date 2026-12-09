extends StaticBody3D

const Meshes = preload("res://assets/ruins/stylized_meshes.gd")
const CanopyShader = preload("res://assets/shaders/maple_canopy.gdshader")
const BARK := [Color("#352332"), Color("#56303a"), Color("#754338")]
const LEAVES := [Color("#531a36"), Color("#861c39"), Color("#bf3439"), Color("#e45535")]

static var _bark_materials: Dictionary[Color, StandardMaterial3D] = {}

@export var seed_value := 44

var player: Node3D
var canopy_material := ShaderMaterial.new()
var revealing := false

func _ready():
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var canopy: Array[Transform3D] = []
	var colors: Array[Color] = []
	var leaf_sprays: Array[Transform3D] = []
	var leaf_colors: Array[Color] = []
	var elbow := Vector3(-0.32, 0.83, 0.14)
	var fork := Vector3(-0.17, 1.88, 0.04)
	var tip := Vector3(0.40, 3.18, -0.28)
	_branch(Vector3.ZERO, elbow, 0.30, 0.22, BARK[0])
	_branch(elbow, fork, 0.22, 0.17, BARK[1])
	_branch(fork, tip, 0.17, 0.06, BARK[2])
	for i in range(5):
		var angle := TAU * i / 5.0 + rng.randf_range(-0.24, 0.24)
		var radial := Vector3(cos(angle), 0, sin(angle))
		_branch(radial * 0.64 + Vector3.UP * 0.045, Vector3.UP * 0.39, 0.045, 0.17, BARK[0])
		var fork_point := fork + Vector3.UP * (float(i % 3) * 0.19 - 0.42)
		var bend := fork_point + radial * 0.72 + Vector3.UP * 0.31
		var crown := bend + radial * rng.randf_range(0.54, 0.94) + Vector3.UP * 0.53
		_branch(fork_point, bend, 0.12, 0.07, BARK[i % BARK.size()])
		_branch(bend, crown, 0.07, 0.027, BARK[2])
		for split in [-1.0, 1.0]:
			var twig := crown + radial.rotated(Vector3.UP, split * 0.87) * 0.51 + Vector3.UP * 0.18
			_branch(bend.lerp(crown, 0.65), twig, 0.047, 0.016, BARK[1])
			_spray(twig, rng, canopy, colors, leaf_sprays, leaf_colors)
		_spray(crown + Vector3.UP * 0.28, rng, canopy, colors, leaf_sprays, leaf_colors)
	_spray(tip, rng, canopy, colors, leaf_sprays, leaf_colors)
	canopy_material.shader = CanopyShader
	Meshes.batch(self, "AngularCanopy", Meshes.crag(seed_value), canopy_material, canopy, colors)
	var sprays := Meshes.batch(self, "MapleSprays", Meshes.leaf(), canopy_material, leaf_sprays, leaf_colors)
	sprays.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _process(_delta: float):
	var nearby := is_instance_valid(player) and player.global_position.distance_squared_to(global_position) < 64.0
	if nearby != revealing:
		revealing = nearby
		canopy_material.set_shader_parameter("reveal_player", revealing)
	if revealing:
		var center := player.get_global_transform_interpolated().origin + Vector3.UP * 0.95
		canopy_material.set_shader_parameter("player_center", center)

func track_player(target: Node3D):
	player = target

func _spray(
	center: Vector3, rng: RandomNumberGenerator,
	canopy: Array[Transform3D], colors: Array[Color],
	leaf_sprays: Array[Transform3D], leaf_colors: Array[Color]
):
	var size := Vector3(rng.randf_range(0.87, 1.35), rng.randf_range(0.27, 0.53), rng.randf_range(0.86, 1.32))
	canopy.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(size), center))
	colors.append(LEAVES[rng.randi_range(0, 2)])
	for i in range(17):
		var yaw := rng.randf() * TAU
		var edge := Vector3(sin(yaw), 0, cos(yaw))
		var point := center + edge * rng.randf_range(0.18, 0.54) + Vector3.UP * rng.randf_range(-0.06, 0.26)
		var scale_factor := rng.randf_range(0.22, 0.52)
		var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, rng.randf_range(-0.36, 0.26))
		leaf_sprays.append(Transform3D(basis.scaled(Vector3.ONE * scale_factor), point))
		leaf_colors.append(LEAVES[rng.randi_range(1, 3)])

func _branch(start: Vector3, end: Vector3, root_radius: float, tip_radius: float, color: Color):
	var difference := end - start
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = root_radius
	mesh.top_radius = tip_radius
	mesh.height = difference.length()
	mesh.radial_segments = 6
	mesh.rings = 0
	var material: StandardMaterial3D = _bark_materials.get(color)
	if material == null:
		material = StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.98
		_bark_materials[color] = material
	var branch := MeshInstance3D.new()
	branch.mesh = mesh
	branch.material_override = material
	branch.transform = Transform3D(Basis(Quaternion(Vector3.UP, difference.normalized())), (start + end) * 0.5)
	add_child(branch)
