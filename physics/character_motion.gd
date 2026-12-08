extends CharacterBody3D

const TerrainLayers = preload("res://physics/layers.gd")
const PUSH_FORCE := 14.0
const PUSH_SPEED_LIMIT := 4.0
var _surfaces: Dictionary[Area3D, float] = {}

func move_with_gravity(planar_velocity: Vector3, delta: float):
	planar_velocity *= terrain_speed_multiplier()
	velocity.x = planar_velocity.x
	velocity.z = planar_velocity.z
	velocity += get_gravity() * delta
	move_and_slide()
	_push_rigid_bodies(planar_velocity)

func enter_surface(surface: Area3D, speed: float):
	_surfaces[surface] = speed

func leave_surface(surface: Area3D):
	_surfaces.erase(surface)

func floor_at(point: Vector3) -> bool:
	var probe := PhysicsRayQueryParameters3D.create(
		point + Vector3.UP * 0.34, point + Vector3.DOWN * 0.54, TerrainLayers.WORLD
	)
	var hit := get_world_3d().direct_space_state.intersect_ray(probe)
	return not hit.is_empty() and (hit.normal as Vector3).y > 0.65

func can_displace_to(point: Vector3) -> bool:
	# Sweep the same body used for movement, including its ledge collision mask.
	return floor_at(point) and not test_move(global_transform, point - global_position)

func terrain_speed_multiplier() -> float:
	var multiplier := 1.0
	for surface in _surfaces.keys():
		if not is_instance_valid(surface):
			_surfaces.erase(surface)
		else:
			multiplier = minf(multiplier, _surfaces[surface])
	return multiplier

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
