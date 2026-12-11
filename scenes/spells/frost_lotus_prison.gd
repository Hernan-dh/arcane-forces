extends Node3D
## The bloom follows the affected actor and dissolves when its status ends.

const Combatant = preload("res://scenes/combat/combatant.gd")
const Visuals = preload("res://scenes/spells/spell_visuals.gd")
const Sigil = preload("res://assets/shaders/ritual_inlay.gdshader")
const COLOR := Color("#83daff")

var target: Combatant
var _petals: Array[Node3D] = []
var _age := 0.0
var _ending := false

func bloom():
	_age = 0.0
	if not _petals.is_empty():
		return
	global_position = target.body.global_position
	var ice := StandardMaterial3D.new()
	ice.albedo_color = Color(0.42, 0.76, 1.0, 0.65)
	ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice.cull_mode = BaseMaterial3D.CULL_DISABLED
	ice.roughness = 0.18
	ice.metallic = 0.25
	ice.emission_enabled = true
	ice.emission = Color("#225d8c")
	var petal := _petal_mesh()
	for index in 10:
		var pivot := Node3D.new()
		pivot.rotation.y = TAU * index / 10.0
		add_child(pivot)
		var shape := MeshInstance3D.new()
		shape.mesh = petal
		shape.material_override = ice
		shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(shape)
		_petals.append(shape)
	var seal := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(3.1, 3.1)
	seal.mesh = plane
	var material := ShaderMaterial.new()
	material.shader = Sigil
	material.set_shader_parameter("rune_color", COLOR)
	seal.material_override = material
	seal.position.y = 0.035
	add_child(seal)
	var snow := CPUParticles3D.new()
	snow.amount = 36
	snow.lifetime = 0.9
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	snow.emission_sphere_radius = 1.2
	snow.position.y = 0.8
	snow.direction = Vector3.UP
	snow.gravity = Vector3(0, -0.5, 0)
	snow.initial_velocity_min = 0.15
	snow.initial_velocity_max = 0.65
	snow.scale_amount_min = 0.025
	snow.scale_amount_max = 0.06
	var shard := SphereMesh.new()
	shard.radial_segments = 4
	shard.rings = 2
	shard.material = Visuals.glow(COLOR)
	snow.mesh = shard
	add_child(snow)

func _physics_process(delta: float):
	if _ending:
		return
	if not is_instance_valid(target) or target.health <= 0 or target.body.is_queued_for_deletion() 			or target.effects.remaining(&"lotus_frozen") <= 0.0:
		_ending = true
		var fade := create_tween()
		fade.tween_property(self, "scale", Vector3.ONE * 0.01, 0.22)
		fade.tween_callback(queue_free)
		return
	global_position = target.body.global_position
	_age += delta
	var rise := clampf(_age / 0.38, 0.0, 1.0)
	var close := clampf((_age - 0.38) / 0.32, 0.0, 1.0)
	for index in _petals.size():
		var petal := _petals[index]
		petal.scale = Vector3.ONE * maxf(0.01, rise)
		petal.rotation.x = lerpf(-0.55, 0.08 if index % 2 == 0 else -0.12, close)

func _petal_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := PackedVector3Array([
		Vector3(0, 0, 0.48), Vector3(-0.48, 0.85, 1.12),
		Vector3(0, 2.35, 0.65), Vector3(0.48, 0.85, 1.12),
		Vector3(0, 0.95, 1.30), Vector3(0, 0.9, 0.85)
	])
	for face in [[0,1,4],[1,2,4],[2,3,4],[3,0,4],[1,0,5],[2,1,5],[3,2,5],[0,3,5]]:
		for index in face:
			surface.add_vertex(points[index])
	surface.generate_normals()
	return surface.commit()
