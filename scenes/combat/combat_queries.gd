extends RefCounted

const Combatant = preload("res://scenes/combat/combatant.gd")

static func combatant_of(collider: Object) -> Combatant:
	var body := collider as PhysicsBody3D
	if body != null:
		for index in body.get_child_count():
			var child := body.get_child(index)
			if child is Combatant:
				return child
	return null

static func clear_between(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, mask: int) -> bool:
	if from.is_equal_approx(to):
		return true
	var ray := PhysicsRayQueryParameters3D.create(from, to, mask)
	ray.hit_from_inside = true
	return space.intersect_ray(ray).is_empty()

static func bodies_in_radius(
	space: PhysicsDirectSpaceState3D, center: Vector3, radius: float, mask: int
) -> Array[PhysicsBody3D]:
	var bodies: Array[PhysicsBody3D] = []
	if radius <= 0.0:
		return bodies
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform.origin = center
	query.collision_mask = mask
	for hit in space.intersect_shape(query, 128):
		var body := hit.collider as PhysicsBody3D
		if body != null and not body in bodies:
			bodies.append(body)
	return bodies
