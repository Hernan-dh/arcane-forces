extends Node3D
## A stationary shelter. Its lifetime follows its payload parent through travel and resets.

const Visuals = preload("res://scenes/spells/spell_visuals.gd")
const DomeShader = preload("res://assets/shaders/solar_dome.gdshader")
const Sigil = preload("res://assets/shaders/ritual_inlay.gdshader")
var radius := 3.0
var duration := 5.0
var team := 1
var _left := 0.0
var _pulse := 0.0
var _material: ShaderMaterial
var _shell: MeshInstance3D

func form():
	_left = duration
	add_to_group("solar_domes")
	_material = ShaderMaterial.new()
	_material.shader = DomeShader
	_shell = MeshInstance3D.new()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 16:
		for column in 48:
			for corner: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE, Vector2i.ZERO, Vector2i.ONE, Vector2i.DOWN]:
				var uv := Vector2(column + corner.x, row + corner.y) / Vector2(48,16)
				var angle := uv.x * TAU
				var elevation := uv.y * PI * 0.5
				var point := Vector3(cos(angle)*cos(elevation), sin(elevation), sin(angle)*cos(elevation))*radius
				surface.set_uv(uv)
				surface.add_vertex(point)
	surface.generate_normals()
	_shell.mesh = surface.commit()
	_shell.material_override = _material
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shell)
	_shell.scale = Vector3.ONE * 0.05
	var expansion := create_tween()
	expansion.tween_property(_shell, "scale", Vector3.ONE, 0.3)
	var seal := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.1
	seal.mesh = plane
	var material := ShaderMaterial.new()
	material.shader = Sigil
	material.set_shader_parameter("rune_color", Color("#ffc354"))
	seal.material_override = material
	seal.position.y = 0.04
	add_child(seal)
	var light := OmniLight3D.new()
	light.position.y = 1.8
	light.light_color = Color("#ffb747")
	light.light_energy = 1.6
	light.omni_range = radius * 2.0
	add_child(light)

func _physics_process(delta: float):
	_left -= delta
	_pulse = maxf(0.0, _pulse - delta * 3.0)
	_material.set_shader_parameter("glow", _pulse)
	if _left <= 0.0:
		queue_free()

func protects(ally_team: int, point: Vector3) -> bool:
	return can_process() and not is_queued_for_deletion() and _left > 0.0 and ally_team == team 		and point.y >= global_position.y - 0.1 and global_position.distance_squared_to(point) <= radius * radius

func intercept(start: Vector3, end: Vector3, source_team: int) -> Variant:
	if source_team == team or not can_process() or is_queued_for_deletion() or _left <= 0.0:
		return null
	var offset := start - global_position
	var motion := end - start
	var a := motion.length_squared()
	if a < 0.000001 or offset.length_squared() < radius * radius:
		return null
	var b := offset.dot(motion)
	var c := offset.length_squared() - radius * radius
	var discriminant := b*b - a*c
	if discriminant < 0.0:
		return null
	var fraction := (-b - sqrt(discriminant)) / a
	if fraction < 0.0 or fraction > 1.0:
		return null
	var point := start + motion * fraction
	return point if point.y >= global_position.y else null

func flash(origin: Vector3):
	if _material == null:
		return
	_pulse = 1.0
	var toward := origin - global_position
	var point := toward.normalized() * radius if not toward.is_zero_approx() else Vector3.UP * radius
	point.y = maxf(0.0, point.y)
	_material.set_shader_parameter("impact", point)
	_material.set_shader_parameter("glow", 1.0)
