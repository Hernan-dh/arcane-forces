extends MeshInstance3D
## One visible link, with thin forks along the bolt and a flare at the impact.

const BoltShader = preload("res://assets/shaders/chain_lightning.gdshader")
const LIFETIME := 0.28

func flash(from: Vector3, to: Vector3, color: Color, first_hit: bool, rng: RandomNumberGenerator):
	global_position = from
	var span := to - from
	var width := 0.16 if first_hit else 0.12
	var geometry := ImmediateMesh.new()
	geometry.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	if span.length_squared() > 0.0001:
		var along := span.normalized()
		var sideways := _side_axis(along)
		var upward := sideways.cross(along)
		var knots := clampi(ceili(span.length() / 0.48), 4, 20)
		var path := PackedVector3Array([Vector3.ZERO])
		for index in range(1, knots):
			var offset := sideways * rng.randf_range(0.09, 0.29)
			offset += upward * rng.randf_range(-0.17, 0.17)
			path.append(span * (float(index) / knots) + offset * (1.0 if index % 2 == 0 else -1.0))
		path.append(span)
		_ribbons(geometry, path, along, width, width * 0.68)
		for index in range(1, knots, 3):
			var root := path[index]
			var fork := sideways * rng.randf_range(0.30, 0.62) * (1.0 if index % 2 == 0 else -1.0)
			var tip := root + along * 0.46 + fork + upward * rng.randf_range(-0.18, 0.33)
			_ribbons(geometry, PackedVector3Array([root, root.lerp(tip, 0.48) - along * 0.19, tip]),
				root.direction_to(tip), width * 0.47, 0.012)

	_impact_flare(geometry, span, rng)
	geometry.surface_end()
	mesh = geometry
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ionized_air := ShaderMaterial.new()
	ionized_air.shader = BoltShader
	ionized_air.set_shader_parameter("bolt_color", color)
	material_override = ionized_air

	var light := OmniLight3D.new()
	light.position = span
	light.light_color = color
	light.light_energy = 1.6 if first_hit else 1.15
	light.omni_range = 2.6
	add_child(light)
	var decay := create_tween().set_parallel()
	decay.tween_method(_set_strength.bind(ionized_air), 1.0, 0.0, LIFETIME - 0.035).set_delay(0.035)
	decay.tween_property(light, "light_energy", 0.0, 0.14)
	decay.chain().tween_callback(queue_free)

func _set_strength(strength: float, material: ShaderMaterial):
	material.set_shader_parameter("strength", strength)

func _impact_flare(mesh_builder: ImmediateMesh, impact: Vector3, rng: RandomNumberGenerator):
	for index in 7:
		var angle := TAU * index / 7.0 + rng.randf_range(-0.23, 0.23)
		var direction := Vector3(cos(angle), rng.randf_range(-0.66, 0.88), sin(angle)).normalized()
		var tip := impact + direction * rng.randf_range(0.38, 0.76)
		var bend := impact.lerp(tip, 0.44) + Vector3.UP * rng.randf_range(-0.14, 0.19)
		_ribbons(mesh_builder, PackedVector3Array([impact, bend, tip]), direction, 0.11, 0.009)
	for axis: Vector3 in [Vector3.UP, Vector3.RIGHT, Vector3.BACK]:
		var star := PackedVector3Array([impact - axis * 0.30, impact, impact + axis * 0.30])
		_ribbons(mesh_builder, star, axis, 0.015, 0.015, 0.20)

func _side_axis(along: Vector3) -> Vector3:
	var axis := Vector3.RIGHT if absf(along.dot(Vector3.UP)) > 0.94 else Vector3.UP
	return along.cross(axis).normalized()

func _ribbons(
	mesh_builder: ImmediateMesh, points: PackedVector3Array, along: Vector3,
	start_width: float, end_width: float, center_width := 0.0
):
	var side := _side_axis(along)
	for ribbon_axis: Vector3 in [side, side.cross(along)]:
		var last := points.size() - 1
		var before := ribbon_axis * start_width
		for index in last:
			var width := lerpf(start_width, end_width, float(index + 1) / last)
			if center_width > 0.0 and index == 0:
				width = center_width
			var after := ribbon_axis * width
			var start := points[index]
			var end := points[index + 1]
			_vertex(mesh_builder, start - before, 0.0)
			_vertex(mesh_builder, start + before, 1.0)
			_vertex(mesh_builder, end + after, 1.0)
			_vertex(mesh_builder, start - before, 0.0)
			_vertex(mesh_builder, end + after, 1.0)
			_vertex(mesh_builder, end - after, 0.0)
			before = after

func _vertex(mesh_builder: ImmediateMesh, point: Vector3, across: float):
	mesh_builder.surface_set_uv(Vector2(across, 0.0))
	mesh_builder.surface_add_vertex(point)
