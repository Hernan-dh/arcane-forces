extends RefCounted

static var _leaf: ArrayMesh

static func flagstone(chip: float) -> ArrayMesh:
	var edge := PackedVector2Array([
		Vector2(-0.5 + chip, -0.5), Vector2(0.5 - chip * 0.7, -0.5),
		Vector2(0.5, -0.5 + chip * 0.7), Vector2(0.5, 0.5 - chip),
		Vector2(0.5 - chip, 0.5), Vector2(-0.5 + chip * 0.8, 0.5),
		Vector2(-0.5, 0.5 - chip * 0.8), Vector2(-0.5, -0.5 + chip),
	])
	var rings: Array[PackedVector3Array] = []
	for profile: Vector2 in [Vector2(-0.5, 0.91), Vector2(-0.37, 1), Vector2(0.30, 1), Vector2(0.5, 0.91)]:
		var ring := PackedVector3Array()
		for point in edge:
			ring.append(Vector3(point.x * profile.y, profile.x, point.y * profile.y))
		rings.append(ring)
	return _ring_mesh(rings)

static func crag(seed_value: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var radii := PackedFloat32Array()
	for i in range(7):
		radii.append(rng.randf_range(0.40, 0.56))
	var drift := Vector2(rng.randf_range(-0.18, 0.18), rng.randf_range(-0.18, 0.18))
	var rings: Array[PackedVector3Array] = []
	for profile: Vector2 in [Vector2(-0.5, 0.14), Vector2(-0.24, 0.55), Vector2(0.22, 1), Vector2(0.5, 0.87)]:
		var ring := PackedVector3Array()
		for i in range(7):
			var angle := TAU * i / 7.0
			var center := drift * (0.5 - profile.x)
			var point := center + Vector2(cos(angle), sin(angle)) * radii[i] * profile.y
			ring.append(Vector3(point.x, profile.x, point.y))
		rings.append(ring)
	return _ring_mesh(rings, true)

static func crystal() -> ArrayMesh:
	var rings: Array[PackedVector3Array] = []
	for profile: Vector2 in [Vector2(-0.5, 0.012), Vector2(-0.16, 0.34), Vector2(0.14, 0.50), Vector2(0.5, 0.01)]:
		var ring := PackedVector3Array()
		for i in range(6):
			var angle := TAU * i / 6.0
			ring.append(Vector3(cos(angle) * profile.y, profile.x, sin(angle) * profile.y))
		rings.append(ring)
	return _ring_mesh(rings)

static func leaf() -> ArrayMesh:
	if _leaf != null:
		return _leaf
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var base := Vector3.ZERO
	var left := Vector3(-0.27, 0.10, 0.46)
	var right := Vector3(0.27, 0.10, 0.49)
	var crest := Vector3(0.0, 0.18, 0.52)
	var tip := Vector3(0.035, 0.04, 1.0)
	_triangle(surface, base, left, crest)
	_triangle(surface, base, crest, right)
	_triangle(surface, left, tip, crest)
	_triangle(surface, crest, tip, right)
	surface.generate_normals()
	_leaf = surface.commit()
	return _leaf

static func batch(
	parent: Node3D, title: String, mesh: Mesh, material: Material,
	transforms: Array[Transform3D], colors: Array[Color] = []
) -> MultiMeshInstance3D:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = not colors.is_empty()
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for i in transforms.size():
		multimesh.set_instance_transform(i, transforms[i])
		if multimesh.use_colors:
			multimesh.set_instance_color(i, colors[i])
	var node := MultiMeshInstance3D.new()
	node.name = title
	node.multimesh = multimesh
	node.material_override = material
	parent.add_child(node)
	return node

static func _ring_mesh(rings: Array[PackedVector3Array], fractured := false) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var sides := rings[0].size()
	for band in range(rings.size() - 1):
		var bottom := rings[band]
		var top := rings[band + 1]
		for i in range(sides):
			var next := (i + 1) % sides
			var a := bottom[i]
			var b := bottom[next]
			var c := top[next]
			var d := top[i]
			if fractured and (i + band) % 2 != 0:
				_triangle(surface, a, b, d)
				_triangle(surface, b, c, d)
			else:
				_triangle(surface, a, b, c)
				_triangle(surface, a, c, d)
	var bottom_ring := rings[0]
	var top_ring := rings[rings.size() - 1]
	for i in range(1, sides - 1):
		_triangle(surface, top_ring[0], top_ring[i], top_ring[i + 1])
		_triangle(surface, bottom_ring[0], bottom_ring[i + 1], bottom_ring[i])
	surface.generate_normals()
	return surface.commit()

static func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3):
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)
