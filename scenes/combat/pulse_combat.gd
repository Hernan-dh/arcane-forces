extends Node3D
## Advances encounters and hosts the spell caster and projectiles.

const Enemy = preload("res://scenes/enemies/enemy.gd")
const Combatant = preload("res://scenes/combat/combatant.gd")
const SpellCaster = preload("res://scenes/spells/spell_caster.gd")
const AbilityLoadout = preload("res://scenes/spells/ability_loadout.gd")
const TerrainNavigation = preload("res://physics/terrain_navigation.gd")

@onready var spells: SpellCaster = $SpellCaster
@onready var abilities: AbilityLoadout = $AbilityLoadout
@onready var projectiles: Node3D = $Projectiles

func advance(target: Combatant, delta: float, navigation: TerrainNavigation = null):
	advance_group(self, target, delta, projectiles, navigation)

func clear_pursuit():
	for index in get_child_count():
		var enemy := get_child(index) as Enemy
		if enemy != null and not enemy.is_queued_for_deletion():
			enemy.clear_pursuit()

static func advance_group(group: Node3D, target: Combatant, delta: float, projectile_root: Node3D,
		navigation: TerrainNavigation = null):
	for index in group.get_child_count():
		var enemy := group.get_child(index) as Enemy
		if enemy == null or enemy.is_queued_for_deletion():
			continue
		enemy.advance(target, delta, projectile_root, navigation)
