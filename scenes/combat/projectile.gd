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
var _excluded: Array[RID] = []
var _time_left := 0.0

func _ready():
	set_physics_process(false)

func launch(origin: Vector3, heading: Vector3, source: Combatant = null, check_clearance := false):
	if heading.is_zero_approx():
		queue_free()
		return
	_direction = heading.normalized()
	_team = Combatant.Team.NEUTRAL
	_excluded.clear()
	if is_instance_valid(source):
		_team = source.team
		_excluded.append(source.body.get_rid())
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
			var clearance := PhysicsRayQueryParameters3D.create(start, origin, cover_mask, _excluded)
			clearance.hit_from_inside = true
			var space := get_world_3d().direct_space_state
			var hit := space.intersect_ray(clearance)
			if not hit.is_empty():
				_impact(hit, space)
				return
	set_physics_process(true)

func _physics_process(delta: float):
	var step := minf(delta, _time_left)
	var next := global_position + _direction * speed * step
	# Sweep the entire step so fast bolts still hit thin walls and small bodies.
	var ray := PhysicsRayQueryParameters3D.create(global_position, next, hit_mask, _excluded)
	ray.hit_from_inside = true
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(ray)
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
