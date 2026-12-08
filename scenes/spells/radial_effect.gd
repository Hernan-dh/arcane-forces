extends "res://scenes/spells/spell_effect.gd"

const AreaDamage = preload("res://scenes/combat/area_damage.gd")
const Queries = preload("res://scenes/combat/combat_queries.gd")
const Layers = preload("res://physics/layers.gd")
const Status = preload("res://scenes/combat/status_effect.gd")
const Visuals = preload("res://scenes/spells/spell_visuals.gd")
const EnvironmentImpact = preload("res://physics/environment_impact.gd")

@export var damage := 1
@export var effect_on_hit: Status
@export var prop_impulse := 0.0
@export_flags_3d_physics var target_mask := Layers.ACTORS
@export_flags_3d_physics var cover_mask := Layers.WORLD

func apply(cast: Context):
	var space := cast.visuals.get_world_3d().direct_space_state
	var hit_center := cast.center + Vector3.UP * 0.7
	if damage > 0:
		AreaDamage.apply_in_space(space, hit_center, cast.radius, damage, cast.caster.team, effect_on_hit,
			target_mask, cover_mask)
	if prop_impulse > 0.0:
		for body in Queries.bodies_in_radius(space, hit_center, cast.radius, Layers.PROPS):
			var prop := body as RigidBody3D
			if prop == null or not Queries.clear_between(space, hit_center, prop.global_position, cover_mask):
				continue
			var away := prop.global_position - hit_center
			var falloff := clampf(1.0 - away.length() / cast.radius, 0.0, 1.0)
			away.y = 0.0
			var impulse := (away.normalized() + Vector3.UP * 0.12) * prop_impulse * falloff
			EnvironmentImpact.strike_prop(prop, impulse, prop.global_position + Vector3.UP * 0.18, damage)
	EnvironmentImpact.disturb_surface(space, cast.center + Vector3.UP * 0.035, 1.05)
	Visuals.ring(cast.visuals, cast.center, cast.radius, cast.accent)
