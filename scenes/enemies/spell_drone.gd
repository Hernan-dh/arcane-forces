extends "res://scenes/enemies/enemy.gd"

const Projectile = preload("res://scenes/combat/projectile.gd")

@export var bolt_scene: PackedScene
@export var preferred_range := 4.8
@export var fire_range := 8.2
@export var cast_windup := 0.55
@export var cast_recovery := 1.23

var aim_time := 0.0
var aim_point := Vector3.ZERO
var strafe_side := 1.0

func _behavior(target: Combatant, distance: float, delta: float, projectile_root: Node3D) -> Vector3:
	if aim_time > 0.0:
		aim_time = maxf(0.0, aim_time - delta)
		if aim_time == 0.0:
			hide_warning()
			_fire(projectile_root)
			recovery = cast_recovery
		return Vector3.ZERO
	if not engaged:
		return Vector3.ZERO

	var heading := heading_to(target.body.global_position)
	var retreat := distance < preferred_range - 1.50
	var visible := can_see(target)
	face(heading)
	if retreat and visible:
		var escape := walk(-heading, move_speed)
		if not escape.is_zero_approx():
			return escape
	if distance <= fire_range and recovery <= 0.0 and visible:
		aim_point = target.hit_center()
		aim_time = cast_windup
		show_warning(Color("#55d7ff"), Vector2.ONE * 0.86)
		strafe_side *= -1.0
		return Vector3.ZERO
	if distance > preferred_range + 0.6 or not visible:
		return pursue(target.body.global_position, move_speed)
	return walk(Vector3.UP.cross(heading) * strafe_side, move_speed * 0.70)

func _fire(projectile_root: Node3D):
	if bolt_scene == null:
		return
	var instance := bolt_scene.instantiate()
	if not instance is Projectile:
		instance.free()
		return
	var bolt := instance as Projectile
	bolt.damage = attack_damage
	projectile_root.add_child(bolt)
	var origin := vitals.hit_center()
	bolt.launch(origin, aim_point - origin, vitals)

func _reset_attack():
	aim_time = 0.0
