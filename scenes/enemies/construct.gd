extends Node3D

@export var max_health := 3
@export var chase_speed := 1.5
@export var aggro_range := 7.0

@onready var health := max_health

func pursue(player_position: Vector3, delta: float, can_move: Callable) -> bool:
	var distance := global_position.distance_to(player_position)
	if distance < aggro_range and distance > 0.9:
		var next := global_position.move_toward(player_position, delta * chase_speed)
		if can_move.call(next):
			global_position = next
	# Contact is sampled before movement, matching the start of the physics step.
	return distance < 1.0

func take_hit():
	health -= 1
	if health <= 0:
		queue_free()
