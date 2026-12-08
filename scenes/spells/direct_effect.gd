extends "res://scenes/spells/spell_effect.gd"

const Visuals = preload("res://scenes/spells/spell_visuals.gd")
const Status = preload("res://scenes/combat/status_effect.gd")

@export var damage := 0
@export var healing := 0
@export var status: Status

func is_configured() -> bool:
	return damage > 0 or healing > 0 or status != null

func apply(cast: Context):
	if not is_instance_valid(cast.target):
		return
	if damage > 0:
		var hit_end := cast.target.hit_center()
		cast.target.receive_damage(damage, cast.caster.team, cast.origin, status)
		Visuals.tether(cast.visuals, cast.origin, hit_end, cast.accent)
	else:
		if healing > 0:
			cast.target.heal(healing)
		cast.target.effects.apply(status)
		Visuals.ring(cast.visuals, cast.target.body.global_position, cast.radius, cast.accent)
