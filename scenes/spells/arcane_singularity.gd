extends Node3D
## Gravity resolves on the physics step and shares actor collision and ledge protection.

const Queries = preload("res://scenes/combat/combat_queries.gd")
const Layers = preload("res://physics/layers.gd")
const Motion = preload("res://physics/character_motion.gd")
const AreaDamage = preload("res://scenes/combat/area_damage.gd")
const Visuals = preload("res://scenes/spells/spell_visuals.gd")
const Impact = preload("res://physics/environment_impact.gd")
const VortexShader = preload("res://assets/shaders/arcane_singularity.gdshader")

var radius := 4.0
var duration := 3.0
var pull_speed := 3.4
var damage := 3
var team := 1
var tint := Color("#b25bff")
var _elapsed := 0.0
var _orb: MeshInstance3D
var _orbits: Node3D
var _material: ShaderMaterial

func form():
	_material = ShaderMaterial.new()
	_material.shader = VortexShader
	_material.set_shader_parameter("tint", tint)
	var disc := QuadMesh.new()
	disc.size = Vector2(3.4, 3.4)
	_orb = MeshInstance3D.new()
	_orb.mesh = disc
	_orb.material_override = _material
	_orb.position.y = 1.3
	_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_orb)
	_orbits = Node3D.new()
	_orbits.position.y = 1.3
	_orbits.rotation = Vector3(0.32, 0, 0.24)
	add_child(_orbits)
	var glow := Visuals.glow(tint)
	for ring_index in 2:
		var ring := MeshInstance3D.new()
		ring.mesh = Visuals.ring_mesh()
		ring.material_override = glow
		ring.scale = Vector3.ONE * (1.1 + ring_index * 0.5)
		ring.rotation.x = ring_index * 0.85
		_orbits.add_child(ring)
	for index in 12:
		var angle := TAU * index / 12.0
		var rune := Label3D.new()
		rune.text = ["◇", "Ψ", "ϟ", "Λ"][index % 4]
		rune.position = Vector3(cos(angle) * 1.6, sin(angle * 3.0) * 0.24, sin(angle) * 1.6)
		rune.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		rune.modulate = tint.lightened(0.4)
		rune.font_size = 30
		rune.pixel_size = 0.008
		_orbits.add_child(rune)
	Visuals.ring(self, global_position, radius, tint)
	var light := OmniLight3D.new()
	light.position.y = 1.7
	light.light_color = tint
	light.light_energy = 2.2
	light.omni_range = radius + 1.0
	add_child(light)
	Impact.disturb_surface(get_world_3d().direct_space_state, global_position + Vector3.UP * 0.035, 1.2)

func _physics_process(delta: float):
	_elapsed += delta
	var growth := minf(1.0, _elapsed / 0.35)
	_orb.scale = Vector3.ONE * growth
	_orbits.scale = Vector3.ONE * growth
	_orbits.rotation.y += delta * 1.8
	_material.set_shader_parameter("phase", _elapsed)
	var space := get_world_3d().direct_space_state
	var center := global_position + Vector3.UP * 0.7
	for body in Queries.bodies_in_radius(space, center, radius, Layers.ACTORS | Layers.PROPS):
		var actor := Queries.combatant_of(body)
		if actor != null and (actor.team == team or actor.health <= 0):
			continue
		if body.is_queued_for_deletion():
			continue
		var point := actor.hit_center() if actor != null else body.global_position
		var cover := Layers.WORLD if body is RigidBody3D else Layers.WORLD | Layers.PROPS
		if not Queries.clear_between(space, center, point, cover):
			continue
		var toward := global_position - body.global_position
		toward.y = 0.0
		var distance := toward.length()
		if distance <= 0.55 or distance > radius:
			continue
		var speed := pull_speed * growth * clampf(1.0 - distance / (radius * 1.5), 0.2, 1.0)
		var movement := toward.normalized() * minf(speed * delta, distance - 0.55)
		if body is Motion and body.can_displace_to(body.global_position + movement):
			body.move_and_collide(movement)
		elif body is RigidBody3D:
			body.apply_central_force(toward.normalized() * speed * body.mass * 8.0)
	if _elapsed >= duration:
		AreaDamage.apply_in_space(space, center, radius, damage, team, null, Layers.ACTORS, Layers.WORLD | Layers.PROPS)
		Visuals.ring(get_parent(), global_position, radius, tint.lightened(0.4))
		queue_free()
