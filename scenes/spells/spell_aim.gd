extends RefCounted
## One snapshot of the pointer aim. The caster locks it at the beginning of a cast.

const Combatant = preload("res://scenes/combat/combatant.gd")
const Queries = preload("res://scenes/combat/combat_queries.gd")
const Layers = preload("res://physics/layers.gd")
const COVER := Layers.WORLD | Layers.PROPS

var target: Combatant
var target_visible := false
var direction := Vector3.ZERO
var cursor_point := Vector3.ZERO
var has_cursor_point := false
var ground := Vector3.ZERO
var has_ground := false
var ground_visible := false

func sample(camera: Camera3D, cursor: Vector2, caster: Combatant):
	var origin := caster.body.global_position
	direction = caster.body.global_basis.z
	if not camera.get_viewport().get_visible_rect().has_point(cursor):
		return
	var eye := camera.project_ray_origin(cursor)
	var ray_normal := camera.project_ray_normal(cursor)
	var ground_plane := Plane(Vector3.UP, origin.y)
	var aim_point: Variant = ground_plane.intersects_ray(eye, ray_normal)
	if aim_point != null:
		var heading: Vector3 = aim_point - origin
		if heading.length_squared() > 0.0324:
			direction = heading.normalized()
	var far_end := eye + ray_normal * camera.far
	var space := caster.body.get_world_3d().direct_space_state
	var target_ray := PhysicsRayQueryParameters3D.create(eye, far_end, COVER | Layers.ACTORS, [caster.body.get_rid()])
	var actor_hit := space.intersect_ray(target_ray)
	if not actor_hit.is_empty():
		cursor_point = actor_hit.position
		has_cursor_point = true
		target = Queries.combatant_of(actor_hit.collider)
		if is_instance_valid(target):
			target_visible = Queries.clear_between(space, caster.hit_center(), target.hit_center(), COVER)
	else:
		# A click into open air still supplies a point on the projectile's launch plane.
		var plane := Plane(Vector3.UP, caster.hit_center().y)
		var projected: Variant = plane.intersects_ray(eye, ray_normal)
		if projected != null:
			cursor_point = projected
			has_cursor_point = true
	var terrain_ray := PhysicsRayQueryParameters3D.create(eye, far_end, Layers.WORLD)
	var surface := space.intersect_ray(terrain_ray)
	if not surface.is_empty() and (surface.normal as Vector3).y >= 0.65:
		ground = surface.position
		has_ground = true
		ground_visible = Queries.clear_between(space, caster.hit_center(), ground + Vector3.UP * 0.7, COVER)
