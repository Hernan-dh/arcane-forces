extends "res://scenes/spells/spell_effect.gd"

const Chain = preload("res://scenes/spells/chain_lightning.gd")
const Queries = preload("res://scenes/combat/combat_queries.gd")

@export_range(1, 500, 1) var damage := 3
@export_range(0, 500, 1) var damage_loss := 1
@export_range(1, 12, 1) var target_limit := 3
@export_range(0.1, 20.0, 0.1) var jump_radius := 5.0
@export_range(0.03, 0.5, 0.01) var jump_delay := 0.07

func apply(cast: Context):
	if not is_instance_valid(cast.target) or cast.target.health <= 0 or cast.target.team == cast.caster.team:
		return
	var origin := cast.origin
	var crystal := cast.attachment(&"staff_crystal")
	if crystal != null:
		var tip := crystal.global_position
		var space := cast.projectiles.get_world_3d().direct_space_state
		# The caster already checked cover. Keep the visual link on the open side if the tip clips a wall.
		if Queries.clear_between(space, origin, tip, Chain.COVER) \
				and Queries.clear_between(space, tip, cast.target.hit_center(), Chain.COVER):
			origin = tip

	var chain := Chain.new()
	chain.name = "ChainLightning"
	chain.damage = damage
	chain.damage_loss = damage_loss
	chain.target_limit = target_limit
	chain.jump_radius = jump_radius
	chain.jump_delay = jump_delay
	chain.tint = cast.accent
	cast.projectiles.add_child(chain)
	chain.strike_first(cast.target, cast.caster.team, cast.origin, origin)
