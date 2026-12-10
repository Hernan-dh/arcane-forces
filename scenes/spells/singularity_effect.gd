extends "res://scenes/spells/spell_effect.gd"

const Singularity = preload("res://scenes/spells/arcane_singularity.gd")

@export var duration := 3.0
@export var pull_speed := 3.4
@export var collapse_damage := 3

func apply(cast: Context):
	var vortex := Singularity.new()
	vortex.name = "ArcaneSingularity"
	vortex.radius = cast.radius
	vortex.duration = duration
	vortex.pull_speed = pull_speed
	vortex.damage = collapse_damage
	vortex.team = cast.caster.team
	vortex.tint = cast.accent
	cast.projectiles.add_child(vortex)
	vortex.global_position = cast.center
	vortex.form()
