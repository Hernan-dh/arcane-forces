extends "res://physics/character_motion.gd"

const Layers = preload("res://physics/layers.gd")

@export var max_health := 3
@export var chase_speed := 1.5
@export var aggro_range := 7.0
@export var knockback_speed := 2.8

var knockback := Vector3.ZERO

@onready var health := max_health
@onready var spawn_point := global_position

func pursue(player_position: Vector3, delta: float) -> bool:
	if global_position.y < spawn_point.y - 7.0:
		global_position = spawn_point
		velocity = Vector3.ZERO
		knockback = Vector3.ZERO
		force_update_transform()
		reset_physics_interpolation()
		return false

	var distance := global_position.distance_to(player_position)
	var lateral_velocity := Vector3.ZERO
	if distance < aggro_range and distance > 0.9:
		var heading := player_position - global_position
		heading.y = 0.0
		heading = heading.normalized()
		if _has_floor_ahead(heading):
			lateral_velocity = heading * chase_speed
	move_with_gravity(lateral_velocity + knockback, delta)
	knockback = knockback.move_toward(Vector3.ZERO, 10.0 * delta)
	# Contact is sampled before movement, matching the start of the physics step.
	return distance < 1.0

func _has_floor_ahead(heading: Vector3) -> bool:
	var ahead := global_position + heading * 0.48
	var probe := PhysicsRayQueryParameters3D.create(
		ahead + Vector3.UP * 0.25, ahead + Vector3.DOWN * 0.5, Layers.WORLD, [get_rid()]
	)
	var floor_hit := get_world_3d().direct_space_state.intersect_ray(probe)
	return not floor_hit.is_empty() and (floor_hit.normal as Vector3).y > 0.65

func take_hit(origin: Vector3):
	health -= 1
	if health <= 0:
		queue_free()
	else:
		var away := global_position - origin
		away.y = 0.0
		knockback = away.normalized() * knockback_speed
