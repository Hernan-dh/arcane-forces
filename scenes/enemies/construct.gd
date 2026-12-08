extends "res://scenes/enemies/enemy.gd"

const AreaDamage = preload("res://scenes/combat/area_damage.gd")

@export var slam_radius := 1.75
@export var slam_windup := 0.76
@export var slam_recovery := 1.06

var windup_left := 0.0

@onready var slam: AreaDamage = $Slam

func _behavior(target: Combatant, distance: float, delta: float, _projectile_root: Node3D) -> Vector3:
	if windup_left > 0.0:
		windup_left = maxf(0.0, windup_left - delta)
		if windup_left == 0.0:
			hide_warning()
			slam.radius = slam_radius
			slam.damage = attack_damage
			slam.strike(vitals.hit_center(), vitals.team)
			recovery = slam_recovery
		return Vector3.ZERO
	if not engaged:
		return Vector3.ZERO

	var heading := heading_to(target.body.global_position)
	face(heading)
	var visible := can_see(target)
	if distance < slam_radius - 0.16 and recovery <= 0.0 and visible:
		windup_left = slam_windup
		show_warning(Color("#ff9b48"), Vector2.ONE * slam_radius)
		return Vector3.ZERO
	if distance > 0.95 or not visible:
		return pursue(target.body.global_position, move_speed)
	return Vector3.ZERO

func _reset_attack():
	windup_left = 0.0
