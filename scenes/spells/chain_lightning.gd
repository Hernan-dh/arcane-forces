extends Node3D
## A released spell starts here and resolves each new hop against the live physics world.

const Combatant = preload("res://scenes/combat/combatant.gd")
const Queries = preload("res://scenes/combat/combat_queries.gd")
const Layers = preload("res://physics/layers.gd")
const Arc = preload("res://scenes/spells/lightning_arc.gd")
const COVER := Layers.WORLD | Layers.PROPS

var damage: int
var damage_loss: int
var target_limit: int
var jump_radius: float
var jump_delay: float
var tint: Color

var _team: Combatant.Team
var _struck: Dictionary[int, bool] = {}
var _impact: Vector3
var _wait: float
var _rng := RandomNumberGenerator.new()

func strike_first(target: Combatant, team: Combatant.Team, hit_origin: Vector3, flash_origin: Vector3):
	_team = team
	_rng.randomize()
	_strike(target, hit_origin, flash_origin)
	if _struck.size() >= target_limit:
		_finish()

func _physics_process(delta: float):
	_wait -= delta
	if _wait > 0.0:
		return
	var target := _next_target()
	if target == null:
		_finish()
		return
	_strike(target, _impact, _impact)
	if _struck.size() >= target_limit:
		_finish()

func _strike(target: Combatant, hit_origin: Vector3, flash_origin: Vector3):
	var first := _struck.is_empty()
	var amount := maxi(1, damage - damage_loss * _struck.size())
	_impact = target.hit_center()
	_struck[target.get_instance_id()] = true
	target.receive_damage(amount, _team, hit_origin)

	var arc := Arc.new()
	add_child(arc)
	arc.flash(flash_origin, _impact, tint, first, _rng)
	_wait = jump_delay

func _next_target() -> Combatant:
	var space := get_world_3d().direct_space_state
	var closest: Combatant
	var best_distance := jump_radius * jump_radius
	for body in Queries.bodies_in_radius(space, _impact, jump_radius, Layers.ACTORS):
		var candidate := Queries.combatant_of(body)
		if candidate == null or candidate.health <= 0 or candidate.team == _team \
				or body.is_queued_for_deletion() or _struck.has(candidate.get_instance_id()):
			continue
		var center := candidate.hit_center()
		var distance := _impact.distance_squared_to(center)
		if distance > best_distance:
			continue
		if closest != null and is_equal_approx(distance, best_distance) \
				and candidate.get_instance_id() > closest.get_instance_id():
			continue
		if Queries.clear_between(space, _impact, center, COVER):
			closest = candidate
			best_distance = distance
	return closest

func _finish():
	set_physics_process(false)
	# Leave the last flash visible for its full lifetime.
	var cleanup := create_tween()
	cleanup.tween_interval(Arc.LIFETIME)
	cleanup.tween_callback(queue_free)
