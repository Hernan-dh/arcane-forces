extends Node3D
## Advances encounters and hosts the spell caster and projectiles.

const Enemy = preload("res://scenes/enemies/enemy.gd")
const Combatant = preload("res://scenes/combat/combatant.gd")
const SpellCaster = preload("res://scenes/spells/spell_caster.gd")

@onready var spells: SpellCaster = $SpellCaster
@onready var projectiles: Node3D = $Projectiles

func advance(target: Combatant, delta: float):
	for child in get_children():
		var enemy := child as Enemy
		if enemy == null or enemy.is_queued_for_deletion():
			continue
		enemy.advance(target, delta, projectiles)
