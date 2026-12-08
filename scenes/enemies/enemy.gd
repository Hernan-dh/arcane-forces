extends "res://physics/character_motion.gd"
## Shared actor plumbing. Each enemy decides how it moves and attacks.

const Combatant = preload("res://scenes/combat/combatant.gd")
const Queries = preload("res://scenes/combat/combat_queries.gd")
const Layers = preload("res://physics/layers.gd")
const EnemyVisuals = preload("res://scenes/enemies/enemy_visuals.gd")
const COVER := Layers.WORLD | Layers.PROPS

@export var enemy_name := "Enemy"
@export var move_speed := 1.7
@export var aggro_range := 7.0
@export var knockback_speed := 2.8
@export var attack_damage := 1

var knockback := Vector3.ZERO
var recovery := 0.0
var engaged := false

@onready var vitals: Combatant = $Combatant
@onready var spawn_point := global_position
@onready var visuals: EnemyVisuals = $Visuals
@onready var health_label: Label3D = $HealthLabel
@onready var frost_ring: MeshInstance3D = $FrostRing
@onready var telegraph: MeshInstance3D = $Telegraph
@onready var warning_material := StandardMaterial3D.new()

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

func advance(target: Combatant, delta: float, projectile_root: Node3D):
	if global_position.y < spawn_point.y - 7.0:
		teleport_safely(spawn_point)
		recovery = 0.0
		_reset_attack()
		hide_warning()
		return

	recovery = maxf(0.0, recovery - delta)
	var distance := global_position.distance_to(target.body.global_position)
	var active := distance < aggro_range
	if active != engaged:
		engaged = active
		_update_health(vitals.health, vitals.max_health)
	var planar := _behavior(target, distance, delta, projectile_root)
	move_with_gravity(planar * vitals.effects.movement_multiplier + knockback, delta)
	knockback = knockback.move_toward(Vector3.ZERO, 10.0 * delta)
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

func floor_at(point: Vector3) -> bool:
	var probe := PhysicsRayQueryParameters3D.create(
		point + Vector3.UP * 0.34, point + Vector3.DOWN * 0.54, Layers.WORLD
	)
	var hit := get_world_3d().direct_space_state.intersect_ray(probe)
	return not hit.is_empty() and (hit.normal as Vector3).y > 0.65

func teleport_safely(point: Vector3):
	global_position = point
	velocity = Vector3.ZERO
	knockback = Vector3.ZERO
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
