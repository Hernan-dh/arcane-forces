extends "res://scenes/spells/spell_effect.gd"

const Mage = preload("res://scenes/player/player.gd")
const Layers = preload("res://physics/layers.gd")
const Swarm = preload("res://scenes/spells/ashwing_swarm.gd")
@export var distance := 5.0
@export var max_obstruction := 1.5

func can_cast(caster, aim) -> bool:
	return landing(caster.body, aim.direction) != null

func landing(body: Node3D, direction: Vector3) -> Variant:
	if not body is Mage:
		return null
	var heading := Vector3(direction.x, 0, direction.z).normalized()
	if heading.is_zero_approx():
		return null
	var space := body.get_world_3d().direct_space_state
	var floor_ray := PhysicsRayQueryParameters3D.new()
	floor_ray.collision_mask = Layers.WORLD
	var capsule := PhysicsShapeQueryParameters3D.new()
	capsule.shape = body.body_collision.shape
	capsule.collision_mask = body.collision_mask
	capsule.exclude = [body.get_rid()]
	var obstruction := 0.0
	var result: Variant
	for index in range(1, ceili(distance / 0.2) + 1):
		var point := body.global_position + heading * minf(index * 0.2, distance)
		floor_ray.from = point + Vector3.UP * 0.3
		floor_ray.to = point + Vector3.DOWN * 0.45
		var floor_hit := space.intersect_ray(floor_ray)
		# Continuous support prevents crossing the void between floating shelves.
		if floor_hit.is_empty() or (floor_hit.normal as Vector3).y < 0.65:
			break
		point.y = (floor_hit.position as Vector3).y + 0.035
		capsule.transform = Transform3D(body.global_basis, point) * body.body_collision.transform
		if space.intersect_shape(capsule, 1).is_empty():
			obstruction = 0.0
			if index * 0.2 >= 0.8:
				result = point
		else:
			obstruction += 0.2
			if obstruction > max_obstruction:
				break
	return result

func apply(cast: Context):
	var mage := cast.caster.body as Mage
	var destination: Variant = landing(mage, cast.direction)
	if destination == null:
		return
	var start := mage.global_position
	mage.teleport_to(destination)
	var swarm := Swarm.new()
	swarm.name = "AshwingPassage"
	cast.projectiles.add_child(swarm)
	swarm.scatter(start, destination)
