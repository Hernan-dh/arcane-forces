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

var _pointer_ray: PhysicsRayQueryParameters3D
var _ground_ray: PhysicsRayQueryParameters3D
var _cover_ray: PhysicsRayQueryParameters3D
var _excluded_body: RID

func copy_from(aim):
	target = aim.target
	target_visible = aim.target_visible
	direction = aim.direction
	cursor_point = aim.cursor_point
	has_cursor_point = aim.has_cursor_point
	ground = aim.ground
	has_ground = aim.has_ground
	ground_visible = aim.ground_visible

func sample(camera: Camera3D, cursor: Vector2, caster: Combatant):
	target = null
	target_visible = false
	has_cursor_point = false
	has_ground = false
	ground_visible = false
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
	if _pointer_ray == null:
		_pointer_ray = PhysicsRayQueryParameters3D.new()
		_pointer_ray.collision_mask = COVER | Layers.ACTORS
		_ground_ray = PhysicsRayQueryParameters3D.new()
		_ground_ray.collision_mask = Layers.WORLD
		_cover_ray = PhysicsRayQueryParameters3D.new()
		_cover_ray.collision_mask = COVER
		_cover_ray.hit_from_inside = true
	var caster_rid := caster.body.get_rid()
	if caster_rid != _excluded_body:
		_excluded_body = caster_rid
		_pointer_ray.exclude = [caster_rid]
	_pointer_ray.from = eye
	_pointer_ray.to = far_end
	var actor_hit := space.intersect_ray(_pointer_ray)
	if not actor_hit.is_empty():
		cursor_point = actor_hit.position
		has_cursor_point = true
		target = Queries.combatant_of(actor_hit.collider)
		if is_instance_valid(target):
			target_visible = _clear_between(space, caster.hit_center(), target.hit_center())
	else:
		# A click into open air still supplies a point on the projectile's launch plane.
		var plane := Plane(Vector3.UP, caster.hit_center().y)
		var projected: Variant = plane.intersects_ray(eye, ray_normal)
		if projected != null:
			cursor_point = projected
			has_cursor_point = true
	_ground_ray.from = eye
	_ground_ray.to = far_end
	var surface := space.intersect_ray(_ground_ray)
	if not surface.is_empty() and (surface.normal as Vector3).y >= 0.65:
		ground = surface.position
		has_ground = true
		ground_visible = _clear_between(space, caster.hit_center(), ground + Vector3.UP * 0.7)

func _clear_between(space: PhysicsDirectSpaceState3D, start: Vector3, end: Vector3) -> bool:
	if start.is_equal_approx(end):
		return true
	_cover_ray.from = start
	_cover_ray.to = end
	return space.intersect_ray(_cover_ray).is_empty()
