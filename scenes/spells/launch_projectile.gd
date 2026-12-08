extends "res://scenes/spells/spell_effect.gd"

const Projectile = preload("res://scenes/combat/projectile.gd")

@export var projectile_scene: PackedScene

func is_configured() -> bool:
	return projectile_scene != null and projectile_scene.can_instantiate()

func apply(cast: Context):
	var instance := projectile_scene.instantiate()
	if not instance is Projectile:
		instance.free()
		push_error("A projectile spell needs a scene using projectile.gd.")
		return
	var bolt := instance as Projectile
	cast.projectiles.add_child(bolt)
	bolt.launch(cast.origin, cast.direction, cast.caster)
