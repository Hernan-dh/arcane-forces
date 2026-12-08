extends CharacterBody3D

const PUSH_FORCE := 14.0
const PUSH_SPEED_LIMIT := 4.0

func move_with_gravity(planar_velocity: Vector3, delta: float):
	velocity.x = planar_velocity.x
	velocity.z = planar_velocity.z
	velocity += get_gravity() * delta
	move_and_slide()
	_push_rigid_bodies(planar_velocity)

func _push_rigid_bodies(planar_velocity: Vector3):
	if planar_velocity.is_zero_approx():
		return
	var pushed: Array[RigidBody3D] = []
	for index in get_slide_collision_count():
		var hit := get_slide_collision(index)
		var body := hit.get_collider() as RigidBody3D
		if body == null or body in pushed:
			continue
		var normal := hit.get_normal()
		if absf(normal.y) > 0.35:
			continue
		var direction := Vector3(-normal.x, 0.0, -normal.z).normalized()
		var speed_into_prop := planar_velocity.dot(direction)
		if speed_into_prop > 0.0 and body.linear_velocity.dot(direction) < PUSH_SPEED_LIMIT:
			body.apply_central_force(direction * speed_into_prop * PUSH_FORCE)
			pushed.append(body)
