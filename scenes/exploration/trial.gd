extends Node3D
## Enemies are staged only when the player invokes the console.

signal started(trial: Node3D)
signal completed(trial: Node3D)

const Enemy = preload("res://scenes/enemies/enemy.gd")
const Combat = preload("res://scenes/combat/pulse_combat.gd")
const Combatant = preload("res://scenes/combat/combatant.gd")
const Navigation = preload("res://physics/terrain_navigation.gd")

@export var id: StringName
@export var title := "Sentinel trial"
@export var foes: Array[PackedScene] = []

var remaining := 0
var won := false
@onready var console = $Console
@onready var spawns: Node3D = $Spawns
@onready var enemies: Node3D = $Enemies

func _ready():
	console.use_point.prompt = "Begin %s" % title
	console.use_point.used.connect(begin)

func begin():
	if remaining != 0 or won or foes.size() != spawns.get_child_count() or foes.is_empty():
		return
	for index in foes.size():
		var enemy := foes[index].instantiate() as Enemy
		enemy.position = enemies.to_local(spawns.get_child(index).global_position)
		enemies.add_child(enemy, true)
		enemy.vitals.defeated.connect(_on_defeated)
		remaining += 1
	console.use_point.enabled = false
	console.set_lit(true)
	started.emit(self)

func advance(player: Combatant, delta: float, projectiles: Node3D, navigation: Navigation):
	if remaining > 0:
		Combat.advance_group(enemies, player, delta, projectiles, navigation)

func restore_won():
	won = true
	console.use_point.enabled = false
	console.set_lit(true)

func abandon():
	if remaining == 0 or won:
		return
	for enemy in enemies.get_children():
		enemies.remove_child(enemy)
		enemy.queue_free()
	remaining = 0
	console.use_point.enabled = true
	console.set_lit(false)

func _on_defeated():
	remaining -= 1
	if remaining == 0:
		restore_won()
		completed.emit(self)
