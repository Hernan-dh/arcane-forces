extends Node3D

const Meshes = preload("res://assets/ruins/stylized_meshes.gd")
const Geometry = preload("res://assets/ruins/geometry.gd")
const StoneShader = preload("res://assets/shaders/weathered_stone.gdshader")
const WaterShader = preload("res://assets/shaders/cascade.gdshader")
const CloudShader = preload("res://assets/shaders/cloud_sea.gdshader")
const SprayShader = preload("res://assets/shaders/fall_spray.gdshader")
const InlayShader = preload("res://assets/shaders/ritual_inlay.gdshader")
const PortalShader = preload("res://assets/shaders/sky_portal.gdshader")
const Violet = preload("res://assets/materials/crystal_violet.tres")
const Aqua = preload("res://assets/materials/crystal_aqua.tres")
const Crystal = preload("res://assets/ruins/crystal.tres")

const PAVING := [Color("#66565e"), Color("#806b65"), Color("#927b6a"), Color("#786773")]
const ROCK := [Color("#304853"), Color("#3f5260"), Color("#525263")]
const MOSS := [Color("#70823e"), Color("#879548"), Color("#556740"), Color("#a6a650")]
const CARDINAL := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

var rng := RandomNumberGenerator.new()

func build(tiles: Dictionary[Vector2i, bool]):
	rng.seed = 24124
	_build_stonework(tiles)
	_build_vegetation(tiles)
	_build_cloudscape()
	_build_magic()
	_add_fall(Vector3(2.02, -0.05, 6.52), 1.15, 11.5, 0.0)
	_add_fall(Vector3(5.51, -0.04, 4.0), 0.85, 10.4, PI / 2.0)
	_add_fall(Vector3(-16.0, -0.06, 5.50), 1.55, 11.2, 0.0)
	_add_fall(Vector3(17.1, -0.06, 4.50), 1.65, 12.8, 0.0)
	_add_fall(Vector3(18.1, -0.05, -11.52), 1.45, 11.7, 0.0)

func _build_stonework(tiles: Dictionary[Vector2i, bool]):
	var slabs := [[], [], [], []]
	var cliffs := [[], [], []]
	for cell: Vector2i in tiles:
		var top := Vector3(cell.x, 0.0, cell.y)
		var tone := rng.randi_range(0, slabs.size() - 1)
		if rng.randf() < 0.22:
			# Mixed courses make the walkway read as masonry rather than a grid.
			var across := rng.randf() < 0.5
			for offset in [-0.246, 0.246]:
				var shift := Vector3(offset, 0, 0) if across else Vector3(0, 0, offset)
				var divider := Vector3(0.477, 0.42, 0.959) if across else Vector3(0.959, 0.42, 0.477)
				slabs[tone].append(Transform3D(Basis.from_scale(divider), top + shift + Vector3.DOWN * 0.21))
		else:
			var size := Vector3(rng.randf_range(0.94, 0.985), 0.42, rng.randf_range(0.94, 0.985))
			var pivot := Basis(Vector3.UP, rng.randf_range(-0.014, 0.014)).scaled(size)
			slabs[tone].append(Transform3D(pivot, top + Vector3.DOWN * 0.21))
		var edges := _open_sides(cell, tiles)
		if edges.is_empty() and (cell.x - cell.y) % 3 != 0:
			continue
		var depth := rng.randf_range(1.6, 4.9)
		if not edges.is_empty():
			depth = rng.randf_range(1.1, 3.9)
		var cliff_size := Vector3(rng.randf_range(0.73, 1.34), depth, rng.randf_range(0.77, 1.30))
		var stone_base := top + Vector3.DOWN * (0.25 + depth * 0.5)
		cliffs[rng.randi_range(0, 2)].append(Transform3D(
			Basis(Vector3.UP, rng.randf() * TAU).scaled(cliff_size), stone_base
		))
		if not edges.is_empty() and rng.randf() < 0.38:
			var exit_dir: Vector2i = edges[0]
			var shoulder := Vector3(exit_dir.x, 0, exit_dir.y) * rng.randf_range(0.36, 0.56)
			var block := Vector3(rng.randf_range(0.33, 0.48), rng.randf_range(0.42, 0.82), rng.randf_range(0.44, 0.78))
			cliffs[2].append(Transform3D(Basis.from_scale(block), top + shoulder + Vector3.DOWN * 0.63))

	for i in range(slabs.size()):
		var transforms: Array[Transform3D] = []
		transforms.assign(slabs[i])
		Meshes.batch(self, "FlagstoneCourse%d" % i, Meshes.flagstone(0.075 + i * 0.016),
			_stone(PAVING[i]), transforms)
	for i in range(cliffs.size()):
		var transforms: Array[Transform3D] = []
		transforms.assign(cliffs[i])
		Meshes.batch(self, "FloatingCrags%d" % i, Meshes.crag(23 + i * 71), _stone(ROCK[i]), transforms)

func _open_sides(cell: Vector2i, tiles: Dictionary[Vector2i, bool]) -> Array[Vector2i]:
	var sides: Array[Vector2i] = []
	for side: Vector2i in CARDINAL:
		if not tiles.has(cell + side):
			sides.append(side)
	return sides

func _build_vegetation(tiles: Dictionary[Vector2i, bool]):
	var shoots: Array[Transform3D] = []
	var shoot_tints: Array[Color] = []
	var beds: Array[Transform3D] = []
	var bed_tints: Array[Color] = []
	for cell: Vector2i in tiles:
		var sides := _open_sides(cell, tiles)
		if sides.is_empty() or rng.randf() > 0.64:
			continue
		var side: Vector2i = sides[rng.randi_range(0, sides.size() - 1)]
		var outward := Vector3(side.x, 0, side.y)
		var base := Vector3(cell.x, 0.025, cell.y) + outward * 0.27
		for i in range(rng.randi_range(3, 6)):
			var point := base + Vector3(rng.randf_range(-0.17, 0.17), 0, rng.randf_range(-0.17, 0.17))
			var moss_size := Vector3(rng.randf_range(0.13, 0.29), rng.randf_range(0.02, 0.06), rng.randf_range(0.09, 0.24))
			beds.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(moss_size), point))
			bed_tints.append(MOSS[rng.randi_range(0, MOSS.size() - 1)])
		if rng.randf() < 0.72:
			_plant(base, rng.randi_range(4, 7), 0.29, MOSS, shoots, shoot_tints)
		if rng.randf() < 0.32:
			_vine(base + outward * 0.31, outward, rng.randf_range(0.48, 1.5), MOSS, shoots, shoot_tints)

	var blossoms := [Color("#7280be"), Color("#a561c2"), Color("#d09adf")]
	for point: Vector3 in [Vector3(-17.05, 1.86, -2.5), Vector3(-13.8, 1.95, 3.46), Vector3(-8, 3.34, 0.77), Vector3(15.75, 3.25, -16.59)]:
		_vine(point, Vector3.BACK, rng.randf_range(0.73, 1.24), blossoms, shoots, shoot_tints)
	for point: Vector3 in [Vector3(-4.6, 0.025, 3.8), Vector3(4.75, 0.025, 3.5), Vector3(-17.4, 0.025, 1.8), Vector3(17.4, 0.025, 3.43), Vector3(17.2, 0.025, -16.2)]:
		var blue := [Color("#287f8d"), Color("#49babb"), Color("#8cddd6")]
		_plant(point, 10, 0.49, blue, shoots, shoot_tints)
	Meshes.batch(self, "MossBanks", Meshes.crag(18), _foliage(false), beds, bed_tints)
	var foliage := Meshes.batch(self, "GrassesAndVines", Meshes.leaf(), _foliage(true), shoots, shoot_tints)
	foliage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _plant(point: Vector3, count: int, length: float, palette: Array, leaves: Array[Transform3D], tints: Array[Color]):
	for i in range(count):
		var yaw := TAU * i / count + rng.randf_range(-0.3, 0.3)
		var s := length * rng.randf_range(0.52, 1.12)
		var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, rng.randf_range(-1.38, -0.44))
		leaves.append(Transform3D(basis.scaled(Vector3(s * 0.62, s, s)), point))
		tints.append(palette[i % palette.size()])

func _vine(root: Vector3, outward: Vector3, length: float, palette: Array, leaves: Array[Transform3D], tints: Array[Color]):
	var tangent := outward.cross(Vector3.UP)
	var segments := ceili(length / 0.13)
	for i in range(segments):
		var progress := float(i) / segments
		var point := root + Vector3.DOWN * length * progress + tangent * sin(progress * 5.0) * 0.10
		var side := -1.0 if i % 2 == 0 else 1.0
		var direction := (Vector3.DOWN + tangent * side * 0.65 + outward * 0.2).normalized()
		var twist := Basis(Quaternion(Vector3.BACK, direction))
		var size := lerpf(0.24, 0.12, progress) * rng.randf_range(0.8, 1.15)
		leaves.append(Transform3D(twist.scaled(Vector3.ONE * size), point))
		tints.append(palette[i % palette.size()])

func _build_cloudscape():
	var clouds := PlaneMesh.new()
	clouds.size = Vector2(155, 155)
	var sheet := _visual("CloudSea", clouds, _shader(CloudShader), Vector3(0, -13.5, 0))
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var silhouettes: Array[Transform3D] = []
	var ruins: Array[Transform3D] = []
	var rock := Meshes.crag(991)
	for center: Vector3 in [Vector3(-11, -6.5, -8), Vector3(9, -6.5, -7), Vector3(-2, -7, 11), Vector3(16, -7.5, 12), Vector3(-9, -7.9, 15), Vector3(20, -4.6, -22), Vector3(4, -5.3, -23), Vector3(-18, -6.5, -12)]:
		var summit := rng.randf_range(1.25, 2.6)
		silhouettes.append(Transform3D(Basis.from_scale(Vector3(summit, 4.1, summit)), center))
		for i in range(3):
			var s := rng.randf_range(0.55, 1.25)
			var point := center + Vector3(rng.randf_range(-1.3, 1.3), rng.randf_range(-0.8, 0.3), rng.randf_range(-1.3, 1.3))
			silhouettes.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, 3.2, s)), point))
		if center.z < 0 or center.x > 10:
			var top := center + Vector3.UP * 2.10
			ruins.append(Transform3D(Basis.from_scale(Vector3(summit * 0.78, 0.27, summit * 0.72)), top))
			for side in [-1, 1]:
				var height := rng.randf_range(0.64, 1.3)
				var pillar := top + Vector3(side * summit * 0.22, height * 0.5, 0.0)
				ruins.append(Transform3D(Basis.from_scale(Vector3(0.22, height, 0.26)), pillar))
	var rocks := Meshes.batch(self, "DistantIslands", rock, _stone(Color("#335266")), silhouettes)
	rocks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var remains := Meshes.batch(self, "DistantRuins", Meshes.flagstone(0.08), _stone(Color("#486879")), ruins)
	remains.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_magic():
	_add_inlay(Vector3(0, 0.017, 0), 6.6, Color("#ff9b42"), false)
	_add_inlay(Vector3(0, 0.216, 0), 3.35, Color("#db8eff"), false)
	for point: Vector3 in [Vector3(0, 0.014, 7.9), Vector3(-8.0, 0.014, 0), Vector3(8, 0.014, 0), Vector3(0, 0.014, -7)]:
		_add_inlay(point, 1.42, Color("#ffad4e"), true)
	_add_inlay(Vector3(15, 0.125, -15), 2.65, Color("#d19aff"), false)

	for direction: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var foot := direction * 3.82
		var line := Geometry.box(self, foot + Vector3.UP * 0.024, Vector3(0.032, 0.012, 1.82), _emissive(Color("#ffab54"), 0.55))
		line.rotation.y = atan2(direction.x, direction.z)
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for location: Vector3 in [Vector3(-4.06, 0, -3.66), Vector3(4.12, 0, -3.76), Vector3(-9.22, 0, 1.09), Vector3(9.22, 0, -1.07), Vector3(13.73, 0, -13.05), Vector3(16.27, 0, -13.05), Vector3(13.63, 0, -16.91), Vector3(16.37, 0, -16.91)]:
		_add_lantern(location)

	var gateway := QuadMesh.new()
	gateway.size = Vector2(2.12, 2.85)
	var magic := _visual("SkyPortal", gateway, _shader(PortalShader), Vector3(15, 1.49, -16.91))
	magic.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light(Vector3(15, 2.1, -16.62), Color("#b77bff"), 1.85, 5.4)
	_light(Vector3(-16.2, 1.6, -0.7), Color("#ef975a"), 1.2, 3.8)
	_light(Vector3(5.4, -1.2, 4.0), Color("#38ace6"), 1.5, 4.9)

func _add_lantern(point: Vector3):
	var bronze := _emissive(Color("#995a37"), 0.05)
	var basalt := _stone(Color("#685363"))
	Geometry.cylinder(self, point + Vector3.UP * 0.21, 0.225, 0.38, basalt, 6)
	Geometry.cylinder(self, point + Vector3.UP * 0.435, 0.128, 0.11, bronze, 6)
	var color := Violet if point.z < -11.0 else Aqua
	_gem("LanternShard", point + Vector3.UP * 0.68, Vector3(0.23, 0.5, 0.23), color)

func _add_inlay(point: Vector3, span: float, color: Color, seal: bool):
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * span
	var glow := _shader(InlayShader)
	glow.set_shader_parameter("rune_color", color)
	glow.set_shader_parameter("seal", seal)
	var mark := _visual("RuneInlay", plane, glow, point)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _add_fall(point: Vector3, width: float, height: float, yaw: float):
	var waterfall := Node3D.new()
	waterfall.name = "Waterfall"
	waterfall.position = point
	waterfall.rotation.y = yaw
	add_child(waterfall)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lanes := 12
	var rows := 15
	for row in range(rows):
		for lane in range(lanes):
			var a := Vector2(float(lane) / lanes, float(row) / rows)
			var b := a + Vector2(1.0 / lanes, 0.0)
			var d := a + Vector2(0.0, 1.0 / rows)
			var c := b + Vector2(0.0, 1.0 / rows)
			for uv: Vector2 in [a, b, c, a, c, d]:
				var front := 0.24 * smoothstep(0.0, 0.18, uv.y) + 0.14 * uv.y + 0.07 * sin(uv.x * TAU * 2.0)
				surface.set_uv(uv)
				surface.add_vertex(Vector3((uv.x - 0.5) * width * (1.0 + uv.y * 0.21), -height * uv.y, front))
	surface.generate_normals()
	var cascade := MeshInstance3D.new()
	cascade.mesh = surface.commit()
	cascade.material_override = _shader(WaterShader)
	cascade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	waterfall.add_child(cascade)

	var foam_mesh := PlaneMesh.new()
	foam_mesh.size = Vector2(width * 1.35, 0.54)
	var foam := MeshInstance3D.new()
	foam.mesh = foam_mesh
	foam.material_override = _shader(SprayShader)
	foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	foam.position = Vector3(0, 0.063, -0.10)
	waterfall.add_child(foam)

	var mist_quad := QuadMesh.new()
	mist_quad.size = Vector2(width * 2.9, height * 0.29)
	var mist_material := _shader(SprayShader)
	mist_material.set_shader_parameter("pool", true)
	var spray := _visual("CascadeMist", mist_quad, mist_material, point + Vector3.DOWN * height * 0.80)
	spray.rotation = Vector3(-0.61, PI / 4.0, 0)
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _gem(title: String, point: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var gem := _visual(title, Crystal, material, point)
	gem.scale = size
	return gem

func _visual(title: String, mesh: Mesh, material: Material, point: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = mesh
	node.material_override = material
	node.position = point
	add_child(node)
	return node

func _light(point: Vector3, color: Color, energy: float, reach: float):
	var lamp := OmniLight3D.new()
	lamp.position = point
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = reach
	add_child(lamp)

func _foliage(double_sided: bool) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.96
	if double_sided:
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material

func _stone(color: Color) -> ShaderMaterial:
	var material := _shader(StoneShader)
	material.set_shader_parameter("stone_color", color)
	return material

func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material

func _shader(source: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = source
	return material
