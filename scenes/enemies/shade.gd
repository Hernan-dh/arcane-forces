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
	var visible := can_see(target)
	if distance <= blink_range and recovery <= 0.0 and visible:
		var target_point := target.body.global_position
		var offset := -heading * 0.48 + Vector3.UP.cross(heading) * flank * 0.94
		blink_goal = target_point + offset
		blink_goal.y = global_position.y
		flank *= -1.0
		phase = Phase.BLINK
		phase_time = blink_windup
		show_warning(Color("#ca70ff"), Vector2.ONE * 0.82)
		return Vector3.ZERO
	return pursue(target.body.global_position, move_speed) if distance > 0.88 or not visible else Vector3.ZERO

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
	return global_position.distance_to(blink_goal) <= blink_range and can_displace_to(blink_goal)

func _reset_attack():
	phase = Phase.STALK
	phase_time = 0.0
