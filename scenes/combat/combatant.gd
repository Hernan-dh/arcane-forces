extends Node
## Place under a physics body to give it health, a team, and timed effects.

signal health_changed(current: int, maximum: int)
signal hit_received(origin: Vector3)
signal defeated

const Effect = preload("res://scenes/combat/status_effect.gd")
const Effects = preload("res://scenes/combat/status_effects.gd")

enum Team { NEUTRAL, MAGE, ENEMY }

@export_range(1, 500, 1, "or_greater") var max_health := 5
@export var team := Team.NEUTRAL
@export var protection_on_hit: Effect
@export var hit_center_offset := Vector3.UP * 0.7

@onready var body := get_parent() as PhysicsBody3D
@onready var effects: Effects = $Effects
@onready var health := maxi(1, max_health)

func hit_center() -> Vector3:
	return body.global_position + hit_center_offset

func receive_damage(amount: int, source_team: int, origin: Vector3, effect: Effect = null) -> bool:
	if health <= 0 or amount <= 0 or effects.blocks_damage:
		return false
	if source_team != Team.NEUTRAL and source_team == team:
		return false
	for barrier in get_tree().get_nodes_in_group("solar_domes"):
		if barrier.protects(team, hit_center()):
			barrier.flash(origin)
			return false

	health = maxi(0, health - amount)
	var was_defeated := health == 0
	if not was_defeated:
		effects.apply(effect)
		effects.apply(protection_on_hit)
	hit_received.emit(origin)
	health_changed.emit(health, max_health)
	if was_defeated:
		defeated.emit()
	return true

func heal(amount: int) -> int:
	if health <= 0 or amount <= 0:
		return 0
	var restored := mini(amount, maxi(0, max_health - health))
	if restored > 0:
		health += restored
		health_changed.emit(health, max_health)
	return restored

func reset():
	effects.clear()
	restore_health(max_health)

func restore_health(amount: int):
	health = clampi(amount, 1, maxi(1, max_health))
	health_changed.emit(health, max_health)
