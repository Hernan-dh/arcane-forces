extends "res://physics/character_motion.gd"
## Shared actor plumbing. Each enemy decides how it moves and attacks.

const Combatant = preload("res://scenes/combat/combatant.gd")
const Queries = preload("res://scenes/combat/combat_queries.gd")
const Layers = preload("res://physics/layers.gd")
const EnemyVisuals = preload("res://scenes/enemies/enemy_visuals.gd")
const TerrainNavigation = preload("res://physics/terrain_navigation.gd")
const COVER := Layers.WORLD | Layers.PROPS
const REPATH_TIME := 0.30
const WAYPOINT_RADIUS := 0.25

@export var enemy_name := "Enemy"
@export var move_speed := 1.7
@export var aggro_range := 7.0
@export var knockback_speed := 2.8
@export var attack_damage := 1

var knockback := Vector3.ZERO
var recovery := 0.0
var engaged := false
var _last_contact := Vector3.ZERO
var _navigation: TerrainNavigation
var _route := PackedVector3Array()
var _waypoint := 0
var _route_goal := Vector3.INF
var _route_revision := -1
var _repath_left := 0.0
var _stalled := 0.0
var _detour_left := 0.0
var _pursuing := false
var _pursuit_direction := Vector3.ZERO

@onready var vitals: Combatant = $Combatant
@onready var spawn_point := global_position
@onready var visuals: EnemyVisuals = $Visuals
@onready var health_label: Label3D = $HealthLabel
@onready var frost_ring: MeshInstance3D = $FrostRing
@onready var telegraph: MeshInstance3D = $Telegraph
@onready var warning_material := StandardMaterial3D.new()
@onready var _capsule := $BodyCollision.shape as CapsuleShape3D

func _ready():
	warning_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	warning_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	telegraph.material_override = warning_material
	vitals.hit_received.connect(_recoil)
	vitals.defeated.connect(queue_free)
	vitals.health_changed.connect(_update_health)
	vitals.effects.changed.connect(_update_effects)
	_update_health(vitals.health, vitals.max_health)
	_update_effects()

func _process(delta: float):
	var movement := get_real_velocity()
	visuals.pose(Vector2(movement.x, movement.z).length(), telegraph.visible, delta)

func advance(target: Combatant, delta: float, projectile_root: Node3D, navigation: TerrainNavigation = null):
	_navigation = navigation
	if vitals.effects.blocks_actions:
		knockback = Vector3.ZERO
		_reset_attack()
		hide_warning()
		move_with_gravity(Vector3.ZERO, delta)
		return
	if global_position.y < spawn_point.y - 7.0:
		teleport_safely(spawn_point)
		clear_pursuit()
		recovery = 0.0
		_reset_attack()
		hide_warning()
		return

	recovery = maxf(0.0, recovery - delta)
	_repath_left = maxf(0.0, _repath_left - delta)
	_detour_left = maxf(0.0, _detour_left - delta)
	var goal := target.body.global_position
	var distance := global_position.distance_to(goal)
	var nearby := distance < aggro_range
	if nearby:
		_last_contact = goal
	# A detour can temporarily take an enemy farther from the player than its initial aggro range.
	var active := nearby or (engaged and navigation != null and _last_contact.distance_to(goal) < aggro_range * 4.0)
	if active != engaged:
		engaged = active
		_update_health(vitals.health, vitals.max_health)
		if not engaged:
			_clear_route()
	_pursuing = false
	var before := global_position
	var planar := _behavior(target, distance, delta, projectile_root)
	move_with_gravity(planar * vitals.effects.movement_multiplier + knockback, delta)
	knockback = knockback.move_toward(Vector3.ZERO, 10.0 * delta)
	_track_progress(before, delta)
	_after_move(target)

func _behavior(_target: Combatant, _distance: float, _delta: float, _projectile_root: Node3D) -> Vector3:
	return Vector3.ZERO

func _after_move(_target: Combatant):
	pass

func _reset_attack():
	pass

func heading_to(point: Vector3) -> Vector3:
	var heading := point - global_position
	heading.y = 0.0
	return heading.normalized()

func face(heading: Vector3):
	if not heading.is_zero_approx():
		visuals.rotation.y = atan2(heading.x, heading.z)

func can_see(target: Combatant) -> bool:
	return Queries.clear_between(get_world_3d().direct_space_state, vitals.hit_center(), target.hit_center(), COVER)

func walk(heading: Vector3, speed: float) -> Vector3:
	if heading.is_zero_approx():
		return Vector3.ZERO
	for turn: float in [0.0, 0.65, -0.65, 1.12, -1.12]:
		var path := heading.rotated(Vector3.UP, turn)
		if floor_at(global_position + path * 0.50) and not test_move(global_transform, path * 0.21):
			return path * speed
	return Vector3.ZERO

func pursue(goal: Vector3, speed: float) -> Vector3:
	var heading := heading_to(goal)
	if _navigation == null:
		return _steer_pursuit(heading, speed)
	if _detour_left == 0.0 and _navigation.segment_clear(global_position, goal, _capsule):
		if not _route.is_empty():
			_clear_route()
		_pursuing = not heading.is_zero_approx()
		_pursuit_direction = heading
		return _steer_pursuit(heading, speed)

	var route_changed := _route_revision != _navigation.revision or _route_goal.distance_squared_to(goal) > 0.64
	if _repath_left == 0.0 and (route_changed or _route.is_empty() or _stalled > 0.20):
		_route = _navigation.find_path(global_position, goal)
		_route_goal = goal
		_route_revision = _navigation.revision
		_repath_left = REPATH_TIME
		_waypoint = 0
	if _route.is_empty():
		return Vector3.ZERO
	while _waypoint < _route.size() - 1 and _near_waypoint(_route[_waypoint]):
		_waypoint += 1
	for index in range(mini(_waypoint + 5, _route.size() - 1), _waypoint, -1):
		if _navigation.segment_clear(global_position, _route[index], _capsule):
			_waypoint = index
			break
	_pursuing = not _near_waypoint(_route[_waypoint])
	_pursuit_direction = heading_to(_route[_waypoint])
	return _steer_pursuit(_pursuit_direction, speed) if _pursuing else Vector3.ZERO

func _steer_pursuit(heading: Vector3, speed: float) -> Vector3:
	var movement := walk(heading, speed)
	face(movement)
	return movement

func _near_waypoint(point: Vector3) -> bool:
	var offset := point - global_position
	return Vector2(offset.x, offset.z).length_squared() < WAYPOINT_RADIUS * WAYPOINT_RADIUS

func _track_progress(before: Vector3, delta: float):
	var progress := (global_position - before).dot(_pursuit_direction)
	if not _pursuing or progress > move_speed * delta * 0.16:
		_stalled = 0.0
		return
	_stalled += delta
	if _stalled > 0.24 and _detour_left == 0.0:
		_detour_left = 0.72
		_repath_left = 0.0

func _clear_route():
	_route.clear()
	_route_goal = Vector3.INF
	_route_revision = -1
	_repath_left = 0.0

func clear_pursuit():
	engaged = false
	_stalled = 0.0
	_detour_left = 0.0
	_clear_route()
	_update_health(vitals.health, vitals.max_health)

func teleport_safely(point: Vector3):
	global_position = point
	velocity = Vector3.ZERO
	knockback = Vector3.ZERO
	_stalled = 0.0
	_detour_left = 0.0
	_clear_route()
	force_update_transform()
	reset_physics_interpolation()

func show_warning(color: Color, size: Vector2, direction := Vector3.BACK, length := 0.0):
	warning_material.albedo_color = color
	telegraph.scale = Vector3(size.x, 1.0, size.y)
	telegraph.rotation.y = atan2(direction.x, direction.z)
	telegraph.position = direction * length + Vector3.UP * 0.085
	telegraph.show()

func hide_warning():
	telegraph.hide()

func _recoil(origin: Vector3):
	knockback = -heading_to(origin) * knockback_speed

func _update_health(current: int, maximum: int):
	health_label.visible = current > 0 and (engaged or current < maximum)
	health_label.text = "%s  %d/%d" % [enemy_name, current, maximum]

func _update_effects():
	frost_ring.visible = vitals.effects.remaining(&"frost") > 0.0
