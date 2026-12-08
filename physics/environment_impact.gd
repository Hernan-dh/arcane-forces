extends RefCounted

const Prop = preload("res://assets/ruins/loose_prop.gd")
const Surface = preload("res://assets/ruins/reactive_surface.gd")
const Layers = preload("res://physics/layers.gd")

static func strike_prop(body: RigidBody3D, impulse: Vector3, point: Vector3, damage: int):
	if body is Prop:
		body.receive_impact(impulse, point, damage)
	else:
		body.apply_impulse(impulse, point - body.global_position)

static func disturb_surface(space: PhysicsDirectSpaceState3D, point: Vector3, strength: float):
	var query := PhysicsPointQueryParameters3D.new()
	query.position = point
	query.collision_mask = Layers.SURFACES
	query.collide_with_bodies = false
	query.collide_with_areas = true
	for hit in space.intersect_point(query):
		var surface := hit.collider as Surface
		if surface != null:
			surface.disturb(point, strength)
