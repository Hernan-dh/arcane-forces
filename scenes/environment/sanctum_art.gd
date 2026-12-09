extends Node3D

const Meshes = preload("res://assets/ruins/stylized_meshes.gd")
const Geometry = preload("res://assets/ruins/geometry.gd")
const Site = preload("res://scenes/environment/ruins_site.gd")
const Layout = preload("res://scenes/environment/ruins_layout.gd")
const StoneShader = preload("res://assets/shaders/weathered_stone.gdshader")
const GroundShader = preload("res://assets/shaders/shelf_ground.gdshader")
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
const CHUNK_SIZE := 16.0

@export var altar: Node3D
@export var portal: Site
@export var gate: Node3D
@export var trial: Node3D
@export var sluice: Node3D

@export_group("Placed scenery")
@export var flower_vines: PackedVector3Array
@export var lake_plantings: PackedVector3Array
@export var distant_islets: PackedVector3Array
@export var altar_seals: PackedVector3Array
@export var path_seals: PackedVector3Array
@export var lanterns: PackedVector3Array

@export_group("Coastal waterfalls")
# Each entry stores anchor X, anchor Z, width and height.
@export var south_waterfalls: PackedVector4Array
@export var east_waterfalls: PackedVector4Array
@export var north_waterfalls: PackedVector4Array

var rng := RandomNumberGenerator.new()

func build(tiles: Dictionary[Vector2i, int], sites: Array[Site]):
	rng.seed = 24124
	_build_stonework(tiles)
	_build_vegetation(tiles)
	_build_cloudscape()
	_build_broken_ring()
	_build_magic(sites)
	_waymark("CRIMSONWOOD", Vector3(-15.5, 2.75, 1.8))
	_waymark("SUNSTONE BASTION", Vector3(16.45, 2.35, -0.15))
	_waymark("BROKEN ARCHIVES", to_local(gate.global_position) + Vector3(0, 3.32, -3.75))
	_waymark("SKYWATER LAKE", Vector3(27, 2.82, 13.25))
	_build_coastal_waterfalls(tiles, south_waterfalls, Vector2i.DOWN)
	_add_fall(to_local(sluice.global_position) + Vector3(0, 2.73, -0.27), 3.15, 4.6, PI)
	_build_coastal_waterfalls(tiles, east_waterfalls, Vector2i.RIGHT)
	_build_coastal_waterfalls(tiles, north_waterfalls, Vector2i.UP)

func _build_stonework(tiles: Dictionary[Vector2i, int]):
	var chunks := {}
	var meshes: Array[Mesh] = []
	var materials: Array[Material] = []
	for tone in range(PAVING.size()):
		meshes.append(Meshes.flagstone(0.065 + tone * 0.016))
		materials.append(_stone(PAVING[tone]))
	var ground := BoxMesh.new()
	ground.size = Vector3(1.0, 0.42, 1.0)
	var ground_start := meshes.size()
	for colors in [
		[Color("#596846"), Color("#869055")],
		[Color("#473e3b"), Color("#695743")],
		[Color("#725344"), Color("#a3805c")],
	]:
		var material := _shader(GroundShader)
		material.set_shader_parameter("ground_tint", colors[0])
		material.set_shader_parameter("patches_tint", colors[1])
		meshes.append(ground)
		materials.append(material)
	var cliff_start := meshes.size()
	for tone in range(ROCK.size()):
		meshes.append(Meshes.crag(23 + tone * 71))
		materials.append(_stone(ROCK[tone]))

	for cell: Vector2i in tiles:
		var top := Vector3(cell.x, 0.0, cell.y)
		var surface := tiles[cell]
		if surface == Layout.Ground.STONE:
			_lay_stone(chunks, cell, top)
		else:
			_queue_shape(chunks, cell, ground_start + surface - Layout.Ground.MEADOW,
				Transform3D(Basis.IDENTITY, top + Vector3.DOWN * 0.21))
		var edges := _open_sides(cell, tiles)
		if edges.is_empty():
			continue
		_lay_cliff(chunks, cell, top, edges[0], cliff_start)
	for key: Vector3i in chunks:
		var transforms: Array[Transform3D] = []
		transforms.assign(chunks[key])
		Meshes.batch(self, "TerrainBatch", meshes[key.z], materials[key.z], transforms)

func _queue_shape(chunks: Dictionary, cell: Vector2i, kind: int, shape: Transform3D):
	var key := Vector3i(floori(cell.x / CHUNK_SIZE), floori(cell.y / CHUNK_SIZE), kind)
	if not chunks.has(key):
		chunks[key] = []
	chunks[key].append(shape)

func _lay_stone(chunks: Dictionary, cell: Vector2i, top: Vector3):
	var tone := rng.randi_range(0, PAVING.size() - 1)
	if rng.randf() < 0.20:
		var across := rng.randf() < 0.5
		for offset in [-0.246, 0.246]:
			var shift := Vector3(offset, 0, 0) if across else Vector3(0, 0, offset)
			var size := Vector3(0.477, 0.42, 0.97) if across else Vector3(0.97, 0.42, 0.477)
			_queue_shape(chunks, cell, tone, Transform3D(Basis.from_scale(size), top + shift + Vector3.DOWN * 0.21))
		return
	var size := Vector3(rng.randf_range(0.955, 0.987), 0.42, rng.randf_range(0.955, 0.987))
	var pivot := Basis(Vector3.UP, rng.randf_range(-0.014, 0.014)).scaled(size)
	_queue_shape(chunks, cell, tone, Transform3D(pivot, top + Vector3.DOWN * 0.21))

func _lay_cliff(chunks: Dictionary, cell: Vector2i, top: Vector3, edge: Vector2i, first_kind: int):
	var depth := rng.randf_range(2.8, 7.1)
	var size := Vector3(rng.randf_range(1.04, 1.56), depth, rng.randf_range(1.02, 1.55))
	var center := top + Vector3.DOWN * (0.24 + depth * 0.5)
	var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(size)
	_queue_shape(chunks, cell, first_kind + rng.randi_range(0, ROCK.size() - 1), Transform3D(basis, center))
	if rng.randf() < 0.42:
		var shoulder := Vector3(edge.x, 0, edge.y) * rng.randf_range(0.46, 0.77)
		var ledge := Vector3(rng.randf_range(0.56, 0.91), rng.randf_range(1.0, 2.2), rng.randf_range(0.60, 1.17))
		_queue_shape(chunks, cell, first_kind + 2,
			Transform3D(Basis.from_scale(ledge), top + shoulder + Vector3.DOWN * (0.44 + ledge.y * 0.5)))

func _open_sides(cell: Vector2i, tiles: Dictionary[Vector2i, int]) -> Array[Vector2i]:
	var sides: Array[Vector2i] = []
	for side: Vector2i in CARDINAL:
		if not tiles.has(cell + side):
			sides.append(side)
	return sides

func _build_vegetation(tiles: Dictionary[Vector2i, int]):
	var shoots: Array[Transform3D] = []
	var shoot_tints: Array[Color] = []
	var beds: Array[Transform3D] = []
	var bed_tints: Array[Color] = []
	for cell: Vector2i in tiles:
		var sides := _open_sides(cell, tiles)
		if sides.is_empty():
			var surface := tiles[cell]
			var chance := 0.18 if surface == Layout.Ground.WOODLAND else 0.09
			if surface in [Layout.Ground.WOODLAND, Layout.Ground.MEADOW] and rng.randf() < chance:
				var tuft := Vector3(cell.x + rng.randf_range(-0.35, 0.35), 0.03, cell.y + rng.randf_range(-0.35, 0.35))
				_plant(tuft, rng.randi_range(4, 8), rng.randf_range(0.18, 0.42), MOSS, shoots, shoot_tints)
			continue
		if rng.randf() > 0.64:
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
		if rng.randf() < 0.46:
			_vine(base + outward * 0.45, outward, rng.randf_range(0.9, 3.1), MOSS, shoots, shoot_tints)

	var blossoms := [Color("#7280be"), Color("#a561c2"), Color("#d09adf")]
	for point: Vector3 in flower_vines:
		_vine(point, Vector3.BACK, rng.randf_range(0.73, 1.24), blossoms, shoots, shoot_tints)
	var blue := [Color("#287f8d"), Color("#49babb"), Color("#8cddd6")]
	for point: Vector3 in lake_plantings:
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
	clouds.size = Vector2(225, 225)
	var sheet := _visual("CloudSea", clouds, _shader(CloudShader), Vector3(0, -13.5, 0))
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var silhouettes: Array[Transform3D] = []
	var ruins: Array[Transform3D] = []
	var rock := Meshes.crag(991)
	for center: Vector3 in distant_islets:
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

func _build_broken_ring():
	var ring := StaticBody3D.new()
	ring.name = "BrokenRitualRing"
	ring.position = Vector3(-1.45, 0, -1.45)
	ring.rotation.y = PI / 4.0
	ring.collision_mask = 0
	add_child(ring)
	var ashlar := Meshes.flagstone(0.09)
	var stone := _stone(Color("#6f5a59"))
	var keystone := _stone(Color("#a07a5c"))
	var ember := _emissive(Color("#ff963c"), 1.6)
	var radius := 3.22
	for side: float in [-1.0, 1.0]:
		for course in range(3):
			var p := Vector3(side * radius, 0.27 + course * 0.51, 0)
			var breadth := 1.28 if course == 0 else 0.91
			_ring_stone(ring, ashlar, stone, p, Vector3(breadth, 0.55, 0.89), 0)
			Geometry.box(ring, p + Vector3(-side * 0.21, 0, 0.46), Vector3(0.037, 0.53, 0.024), ember)
		var steps := 5 if side < 0 else 4
		for index in range(steps):
			var angle := (index + 0.13) * 0.215
			var turn := side * angle
			var p := Vector3(side * cos(angle) * radius, 1.71 + sin(angle) * radius, 0)
			var cap := index == steps - 1
			_ring_stone(ring, ashlar, keystone if cap else stone, p, Vector3(0.95, 0.71, 0.91), turn)
			var radial := Vector3.RIGHT.rotated(Vector3.BACK, turn)
			var stripe := Geometry.box(ring, p - radial * side * 0.21 + Vector3.BACK * 0.47,
				Vector3(0.037, 0.69, 0.022), ember)
			stripe.rotation.z = turn

func _ring_stone(parent: StaticBody3D, mesh: Mesh, material: Material, point: Vector3, span: Vector3, angle: float):
	var block := MeshInstance3D.new()
	block.mesh = mesh
	block.material_override = material
	block.position = point
	block.rotation.z = angle
	block.scale = span
	parent.add_child(block)
	var hull := BoxShape3D.new()
	hull.size = span
	var shape := CollisionShape3D.new()
	shape.position = point
	shape.rotation.z = angle
	shape.shape = hull
	parent.add_child(shape)

func _build_magic(sites: Array[Site]):
	var center := to_local(altar.global_position)
	_add_inlay(center + Vector3.UP * 0.017, 6.6, Color("#ff9b42"), false)
	_add_inlay(center + Vector3.UP * 0.216, 3.35, Color("#db8eff"), false)
	for point: Vector3 in altar_seals:
		_add_inlay(center + point, 1.42, Color("#ffad4e"), true)
	for point: Vector3 in path_seals:
		_add_inlay(point, 1.82, Color("#ffaf5d"), true)
	_add_inlay(Vector3(26, 0.016, 0), 6.1, Color("#f2b773"), false)
	_add_inlay(Vector3(-5, 0.017, -29), 4.6, Color("#d08ce8"), false)
	_add_inlay(to_local(trial.global_position) + Vector3.UP * 0.014, 1.52, Color("#f4b875"), true)
	for site in sites:
		var point := to_local(site.global_position)
		if site.inlay_size > 0.0:
			_add_inlay(point + Vector3.UP * site.inlay_height, site.inlay_size, site.inlay_color, false)
		if site.light_energy > 0.0:
			_light(point + site.light_offset, site.light_color, site.light_energy, site.light_range)

	for direction: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var foot := center + direction * 3.82
		var line := Geometry.box(self, foot + Vector3.UP * 0.024, Vector3(0.032, 0.012, 1.82), _emissive(Color("#ffab54"), 0.55))
		line.rotation.y = atan2(direction.x, direction.z)
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for location: Vector3 in lanterns:
		_add_lantern(location)

	var gateway := QuadMesh.new()
	gateway.size = Vector2(2.12, 2.85)
	var magic := _visual("SkyPortal", gateway, _shader(PortalShader), to_local(portal.global_position) + Vector3(0, 1.49, -1.91))
	magic.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light(Vector3(-23, 1.6, 0), Color("#ef975a"), 1.25, 5.4)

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

func _waymark(title: String, point: Vector3):
	var label := Label3D.new()
	label.text = title
	label.position = point
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.012
	label.font_size = 21
	label.outline_size = 8
	label.modulate = Color("#fbd38f")
	label.outline_modulate = Color("#2f2434")
	add_child(label)

func _build_coastal_waterfalls(tiles: Dictionary[Vector2i, int], falls: PackedVector4Array, side: Vector2i):
	for fall in falls:
		_add_coast_fall(tiles, Vector2i(int(fall.x), int(fall.y)), side, fall.z, fall.w)

func _add_coast_fall(tiles: Dictionary[Vector2i, int], anchor: Vector2i, side: Vector2i, width: float, height: float):
	var nearest: Vector2i
	var distance := INF
	for cell: Vector2i in tiles:
		if tiles.has(cell + side) or tiles.has(cell + side * 2):
			continue
		var score := cell.distance_squared_to(anchor)
		if score < distance:
			distance = score
			nearest = cell
	var outward := Vector3(side.x, 0, side.y)
	var lip := Vector3(nearest.x, -0.05, nearest.y) + outward * 0.54
	_add_fall(lip, width, height, atan2(outward.x, outward.z))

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
