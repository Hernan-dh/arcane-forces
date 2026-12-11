extends Node3D
## Configure this scene's payload and launch it from any physics actor.

const Combatant = preload("res://scenes/combat/combatant.gd")
const Effect = preload("res://scenes/combat/status_effect.gd")
const Layers = preload("res://physics/layers.gd")
const Queries = preload("res://scenes/combat/combat_queries.gd")
const EnvironmentImpact = preload("res://physics/environment_impact.gd")

@export_range(0.1, 80.0, 0.1, "or_greater") var speed := 18.0
@export_range(0.05, 10.0, 0.05, "or_greater") var lifetime := 0.85
@export_range(1, 500, 1, "or_greater") var damage := 1
@export var effect_on_hit: Effect
@export_flags_3d_physics var hit_mask := Layers.WORLD | Layers.ACTORS | Layers.PROPS
@export var prop_impact := 8.0

var _direction := Vector3.ZERO
var _team := Combatant.Team.NEUTRAL
var _ray := PhysicsRayQueryParameters3D.new()
var _time_left := 0.0

func _ready():
	set_physics_process(false)

func launch(origin: Vector3, heading: Vector3, source: Combatant = null, check_clearance := false):
	if heading.is_zero_approx():
		queue_free()
		return
	_direction = heading.normalized()
	_team = Combatant.Team.NEUTRAL
	_ray.exclude = []
	if is_instance_valid(source):
		_team = source.team
		_ray.exclude = [source.body.get_rid()]
	_ray.hit_from_inside = true
	_time_left = lifetime
	global_position = origin
	var up := Vector3.UP if absf(_direction.y) < 0.99 else Vector3.RIGHT
	look_at(origin + _direction, up)
	force_update_transform()
	reset_physics_interpolation()
	if check_clearance and is_instance_valid(source):
		var cover_mask := hit_mask & (Layers.WORLD | Layers.PROPS)
		var start := source.hit_center()
		if cover_mask != 0 and not start.is_equal_approx(origin):
			# A staff tip can reach past thin cover even while the caster is still behind it.
			_ray.from = start
			_ray.to = origin
			_ray.collision_mask = cover_mask
			var space := get_world_3d().direct_space_state
			var hit := space.intersect_ray(_ray)
			if not hit.is_empty():
				_impact(hit, space)
				return
	set_physics_process(true)

func _physics_process(delta: float):
	var step := minf(delta, _time_left)
	var next := global_position + _direction * speed * step
	# Sweep the entire step so fast bolts still hit thin walls and small bodies.
	_ray.from = global_position
	_ray.to = next
	_ray.collision_mask = hit_mask
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(_ray)
	var nearest := global_position.distance_squared_to(hit.position) if not hit.is_empty() else INF
	var shield: Node3D
	var shield_point := Vector3.ZERO
	for barrier in get_tree().get_nodes_in_group("solar_domes"):
		var point: Variant = barrier.intercept(global_position, next, _team)
		if point is Vector3 and global_position.distance_squared_to(point) < nearest:
			nearest = global_position.distance_squared_to(point)
			shield = barrier
			shield_point = point
	if shield != null:
		shield.flash(shield_point)
		queue_free()
		return
	if not hit.is_empty():
		_impact(hit, space)
		return
	global_position = next
	_time_left -= step
	if _time_left <= 0.0:
		queue_free()

func _impact(hit: Dictionary, space: PhysicsDirectSpaceState3D):
	var target := Queries.combatant_of(hit.collider)
	if target != null:
		target.receive_damage(damage, _team, global_position - _direction, effect_on_hit)
	var prop := hit.collider as RigidBody3D
	if prop != null:
		EnvironmentImpact.strike_prop(prop, _direction * prop_impact, hit.position, damage)
	EnvironmentImpact.disturb_surface(space, hit.position + Vector3.UP * 0.035, 0.87)
	queue_free()
