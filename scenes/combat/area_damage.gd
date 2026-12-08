extends Node3D
## Apply one radial hit to each eligible body in physics range and sight.

const Combatant = preload("res://scenes/combat/combatant.gd")
const Effect = preload("res://scenes/combat/status_effect.gd")
const Queries = preload("res://scenes/combat/combat_queries.gd")
const Layers = preload("res://physics/layers.gd")

@export_range(0.1, 20.0, 0.1, "or_greater") var radius := 3.0
@export_range(1, 500, 1, "or_greater") var damage := 1
@export var effect_on_hit: Effect
@export_flags_3d_physics var target_mask := Layers.ACTORS
@export_flags_3d_physics var cover_mask := Layers.WORLD

func strike(center: Vector3, source_team: int = Combatant.Team.NEUTRAL):
	apply_in_space(get_world_3d().direct_space_state, center, radius, damage, source_team,
		effect_on_hit, target_mask, cover_mask)

static func apply_in_space(
	space: PhysicsDirectSpaceState3D, center: Vector3, radius: float, damage: int,
	source_team: int, effect_on_hit: Effect, target_mask: int, cover_mask: int
):
	for body in Queries.bodies_in_radius(space, center, radius, target_mask):
		var target := Queries.combatant_of(body)
		if target == null or body.is_queued_for_deletion():
			continue
		var hit := target.hit_center()
		if center.distance_to(hit) < radius and Queries.clear_between(space, center, hit, cover_mask):
			target.receive_damage(damage, source_team, center, effect_on_hit)
