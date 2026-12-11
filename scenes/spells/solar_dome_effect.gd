extends "res://scenes/spells/spell_effect.gd"
const Dome = preload("res://scenes/spells/solar_dome.gd")
@export var duration := 5.0
func apply(cast: Context):
	var dome := Dome.new()
	dome.name = "SolarDome"
	dome.team = cast.caster.team
	dome.radius = cast.radius
	dome.duration = duration
	cast.projectiles.add_child(dome)
	dome.global_position = cast.caster.body.global_position
	dome.form()
