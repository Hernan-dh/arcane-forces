extends Node3D

const Combat = preload("res://scenes/combat/pulse_combat.gd")
const Combatant = preload("res://scenes/combat/combatant.gd")
const LooseProp = preload("res://assets/ruins/loose_prop.gd")
const Enemy = preload("res://scenes/enemies/enemy.gd")
const TerrainNavigation = preload("res://physics/terrain_navigation.gd")

const SQUAD_TRIGGER_RANGE := 5.5

var _released_squads: Array[Node3D] = []
var _population := Vector3i(-1, -1, -1)
var _summary := ""

@onready var targets: Node3D = $Targets
@onready var squads: Node3D = $Squads
@onready var breakables: Node3D = $Breakables
@onready var payloads: Node3D = $Payloads

func advance(player: Combatant, delta: float, navigation: TerrainNavigation = null):
	for index in squads.get_child_count():
		var squad := squads.get_child(index) as Node3D
		if not squad in _released_squads and squad.global_position.distance_to(player.body.global_position) < SQUAD_TRIGGER_RANGE:
			_released_squads.append(squad)
		if squad in _released_squads:
			Combat.advance_group(squad, player, delta, payloads, navigation)

func summary() -> String:
	var standing_targets := 0
	for index in targets.get_child_count():
		var target := targets.get_child(index)
		if not target.is_queued_for_deletion():
			standing_targets += 1
	var standing_enemies := 0
	for index in squads.get_child_count():
		var squad := squads.get_child(index)
		for enemy_index in squad.get_child_count():
			var enemy := squad.get_child(enemy_index)
			if enemy is Enemy and not enemy.is_queued_for_deletion():
				standing_enemies += 1
	var intact_props := 0
	for index in breakables.get_child_count():
		var prop := breakables.get_child(index)
		if prop is LooseProp and not prop.is_queued_for_deletion():
			intact_props += 1
	var counts := Vector3i(standing_targets, standing_enemies, intact_props)
	if _population != counts:
		_population = counts
		_summary = "Targets %d  ·  Enemies %d  ·  Breakables %d" % [standing_targets, standing_enemies, intact_props]
	return _summary
