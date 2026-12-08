extends Node3D

const Combat = preload("res://scenes/combat/pulse_combat.gd")
const Combatant = preload("res://scenes/combat/combatant.gd")
const LooseProp = preload("res://assets/ruins/loose_prop.gd")
const Enemy = preload("res://scenes/enemies/enemy.gd")
const TerrainNavigation = preload("res://physics/terrain_navigation.gd")

const SQUAD_TRIGGER_RANGE := 5.5

var _released_squads: Array[Node3D] = []

@onready var targets: Node3D = $Targets
@onready var squads: Node3D = $Squads
@onready var breakables: Node3D = $Breakables
@onready var payloads: Node3D = $Payloads

func advance(player: Combatant, delta: float, navigation: TerrainNavigation = null):
	for squad: Node3D in squads.get_children():
		if not squad in _released_squads and squad.global_position.distance_to(player.body.global_position) < SQUAD_TRIGGER_RANGE:
			_released_squads.append(squad)
		if squad in _released_squads:
			Combat.advance_group(squad, player, delta, payloads, navigation)

func summary() -> String:
	var standing_targets := 0
	for target in targets.get_children():
		if not target.is_queued_for_deletion():
			standing_targets += 1
	var standing_enemies := 0
	for squad in squads.get_children():
		for enemy in squad.get_children():
			if enemy is Enemy and not enemy.is_queued_for_deletion():
				standing_enemies += 1
	var intact_props := 0
	for prop in breakables.get_children():
		if prop is LooseProp and not prop.is_queued_for_deletion():
			intact_props += 1
	return "Targets %d  ·  Enemies %d  ·  Breakables %d" % [standing_targets, standing_enemies, intact_props]
