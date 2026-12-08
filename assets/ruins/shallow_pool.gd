extends "res://assets/ruins/reactive_surface.gd"

const Motion = preload("res://physics/character_motion.gd")
const Meshes = preload("res://assets/ruins/stylized_meshes.gd")
const WaterShader = preload("res://assets/shaders/shallow_water.gdshader")
const Stone = preload("res://assets/materials/stone_1.tres")

@export_range(0.5, 12.0, 0.05) var radius := 1.35
@export_range(0.25, 1.0, 0.01) var wading_speed := 0.66

const SURFACE_HEIGHT := 0.09
const STEP_DISTANCE := 0.43

var _steps: Dictionary[Node3D, Vector3] = {}
var _ring := TorusMesh.new()

func _ready():
	super._ready()
	body_exited.connect(_on_exited)
	var volume := CylinderShape3D.new()
	volume.radius = radius * 0.93
	volume.height = 0.38
	$Volume.shape = volume
	_ring.inner_radius = 0.94
	_ring.outer_radius = 1.0
	_ring.rings = 28
	_ring.ring_segments = 5
	_build_surface()
	set_physics_process(false)

func _on_entered(body: Node3D):
	super._on_entered(body)
	if body is Motion:
		body.enter_surface(self, wading_speed)
	_steps[body] = body.global_position
	set_physics_process(true)

func _on_exited(body: Node3D):
	if body is Motion:
		body.leave_surface(self)
	_steps.erase(body)
	set_physics_process(not _steps.is_empty())

func _physics_process(_delta: float):
	for body: Node3D in _steps.keys():
		if not is_instance_valid(body):
			_steps.erase(body)
			continue
		var point := body.global_position
		if Vector2(point.x, point.z).distance_to(Vector2(_steps[body].x, _steps[body].z)) >= STEP_DISTANCE:
			_steps[body] = point
			disturb(point, 0.36)
	if _steps.is_empty():
		set_physics_process(false)

func disturb(point: Vector3, strength: float):
	var local := to_local(point)
	var offset := Vector2(local.x, local.z).limit_length(radius * 0.84)
	var ripple := MeshInstance3D.new()
	ripple.name = "Ripple"
	ripple.mesh = _ring
	ripple.position = Vector3(offset.x, SURFACE_HEIGHT + 0.013, offset.y)
	ripple.scale = Vector3(0.065, 0.16, 0.065)
	ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.66, 0.98, 1.0, 0.72)
	ripple.material_override = material
	$Ripples.add_child(ripple)
	var end_radius := minf(strength * 0.78, radius - offset.length())
	var wave := ripple.create_tween().set_parallel(true)
	wave.tween_property(ripple, "scale", Vector3(end_radius, 0.16, end_radius), 0.57)
	wave.tween_property(material, "albedo_color:a", 0.0, 0.57)
	wave.chain().tween_callback(ripple.queue_free)

func _build_surface():
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	var material := ShaderMaterial.new()
	material.shader = WaterShader
	var surface := $Surface as MeshInstance3D
	surface.mesh = plane
	surface.material_override = material
	surface.position.y = SURFACE_HEIGHT

	var rng := RandomNumberGenerator.new()
	rng.seed = int(radius * 1000)
	var blocks: Array[Transform3D] = []
	var count := maxi(13, ceili(radius * 5.0))
	for i in range(count):
		if i % 5 == 1 or i % 7 == 0:
			continue
		var angle := TAU * i / count
		var point := Vector3(cos(angle), 0.037, sin(angle)) * (radius + 0.015)
		var span := minf(radius * 0.22, 1.05)
		var profile := Vector3(rng.randf_range(0.72, 1.35) * span, rng.randf_range(0.06, 0.15), span * 0.64)
		blocks.append(Transform3D(Basis(Vector3.UP, -angle + PI / 2.0).scaled(profile), point))
	Meshes.batch(self, "BasinStones", Meshes.flagstone(0.21), Stone, blocks)
