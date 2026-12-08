extends "res://scenes/enemies/enemy.gd"

enum Phase { STALK, WINDUP, CHARGE }

@export var charge_range := 4.25
@export var charge_windup := 0.56
@export var charge_speed := 8.2
@export var charge_duration := 0.46
@export var charge_recovery := 1.24
@export var impact_reach := 1.04

var phase := Phase.STALK
var phase_time := 0.0
var charge_heading := Vector3.ZERO

func _behavior(target: Combatant, distance: float, delta: float, _projectile_root: Node3D) -> Vector3:
	match phase:
		Phase.WINDUP:
			phase_time = maxf(0.0, phase_time - delta)
			if phase_time == 0.0:
				phase = Phase.CHARGE
				phase_time = charge_duration
				hide_warning()
			else:
				return Vector3.ZERO
		Phase.CHARGE:
			phase_time = maxf(0.0, phase_time - delta)

	if phase == Phase.CHARGE:
		if phase_time == 0.0 or not floor_at(global_position + charge_heading * 0.53):
			_finish_charge()
			return Vector3.ZERO
		return charge_heading * charge_speed

	if not engaged:
		return Vector3.ZERO
	var heading := heading_to(target.body.global_position)
	face(heading)
	var visible := can_see(target)
	if distance <= charge_range and recovery <= 0.0 and visible:
		charge_heading = heading
		phase = Phase.WINDUP
		phase_time = charge_windup
		var length := charge_speed * charge_duration
		show_warning(Color("#ff654a79"), Vector2(0.58, length * 0.5), charge_heading, length * 0.5)
		return Vector3.ZERO
	return pursue(target.body.global_position, move_speed) if distance > 0.96 or not visible else Vector3.ZERO

func _after_move(target: Combatant):
	if phase != Phase.CHARGE:
		return
	if global_position.distance_to(target.body.global_position) <= impact_reach and can_see(target):
		target.receive_damage(attack_damage, vitals.team, global_position)
		_finish_charge()
	elif is_on_wall():
		_finish_charge()

func _finish_charge():
	phase = Phase.STALK
	recovery = charge_recovery
	hide_warning()

func _reset_attack():
	phase = Phase.STALK
	phase_time = 0.0
