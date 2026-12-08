extends "res://scenes/enemies/enemy.gd"

const AreaDamage = preload("res://scenes/combat/area_damage.gd")

enum Phase { STALK, BLINK, SWIPE }

@export var blink_range := 3.35
@export var swipe_radius := 1.45
@export var blink_windup := 0.36
@export var swipe_windup := 0.30
@export var swipe_recovery := 1.35

var phase := Phase.STALK
var phase_time := 0.0
var blink_goal := Vector3.ZERO
var flank := 1.0

@onready var swipe: AreaDamage = $Swipe

func _behavior(target: Combatant, distance: float, delta: float, _projectile_root: Node3D) -> Vector3:
	if phase != Phase.STALK:
		phase_time = maxf(0.0, phase_time - delta)
		if phase_time == 0.0:
			_resolve_phase(target)
		return Vector3.ZERO
	if not engaged:
		return Vector3.ZERO

	var heading := heading_to(target.body.global_position)
	face(heading)
	if distance <= blink_range and recovery <= 0.0 and can_see(target):
		var target_point := target.body.global_position
		var offset := -heading * 0.48 + Vector3.UP.cross(heading) * flank * 0.94
		blink_goal = target_point + offset
		blink_goal.y = global_position.y
		flank *= -1.0
		phase = Phase.BLINK
		phase_time = blink_windup
		show_warning(Color("#ca70ff"), Vector2.ONE * 0.82)
		return Vector3.ZERO
	return walk(heading, move_speed) if distance > 0.88 else Vector3.ZERO

func _resolve_phase(target: Combatant):
	if phase == Phase.BLINK:
		if _blink_path_clear():
			teleport_safely(blink_goal)
		face(heading_to(target.body.global_position))
		phase = Phase.SWIPE
		phase_time = swipe_windup
		show_warning(Color("#e276ff"), Vector2.ONE * swipe_radius)
		return

	hide_warning()
	swipe.radius = swipe_radius
	swipe.damage = attack_damage
	swipe.strike(vitals.hit_center(), vitals.team)
	phase = Phase.STALK
	recovery = swipe_recovery

func _blink_path_clear() -> bool:
	var displacement := blink_goal - global_position
	if displacement.length() > blink_range or test_move(global_transform, displacement):
		return false
	# Stay on a continuous stretch of floor, including at the destination.
	var samples := maxi(1, ceili(displacement.length() / 0.35))
	for i in range(1, samples + 1):
		if not floor_at(global_position + displacement * (float(i) / samples)):
			return false
	return true

func _reset_attack():
	phase = Phase.STALK
	phase_time = 0.0
