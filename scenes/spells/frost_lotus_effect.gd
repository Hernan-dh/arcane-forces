extends "res://scenes/spells/spell_effect.gd"

const Prison = preload("res://scenes/spells/frost_lotus_prison.gd")
const Frozen = preload("res://scenes/combat/lotus_frozen.tres")

func apply(cast: Context):
	if not is_instance_valid(cast.target) or cast.target.health <= 0:
		return
	if not cast.target.receive_damage(1, cast.caster.team, cast.origin, Frozen):
		return
	if cast.target.health <= 0:
		return
	# Refresh an existing bloom when the same status is reapplied.
	for child in cast.projectiles.get_children():
		if child is Prison and child.target == cast.target:
			child.bloom()
			return
	var prison := Prison.new()
	prison.name = "FrostLotusPrison"
	prison.target = cast.target
	cast.projectiles.add_child(prison)
	prison.bloom()
