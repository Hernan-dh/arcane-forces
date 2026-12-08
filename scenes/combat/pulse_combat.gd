extends Node3D

signal player_defeated

const Construct = preload("res://scenes/enemies/construct.gd")
const Mage = preload("res://scenes/player/player.gd")
const Layers = preload("res://physics/layers.gd")
const CHEST_HEIGHT := Vector3.UP * 0.7

@export var max_health := 5
@export var pulse_radius := 3.0
@export var pulse_cooldown := 0.6
@export var hit_protection := 1.3
@export var prop_impulse := 24.0

var cooldown := 0.0
var invulnerable := 0.0
var attack_flash := 0.0

@onready var health := max_health

func cast_pulse(origin: Vector3):
	if cooldown > 0.0:
		return
	cooldown = pulse_cooldown
	attack_flash = 0.18
	for child in get_children():
		var enemy := child as Construct
		if enemy == null or enemy.is_queued_for_deletion():
			continue
		if origin.distance_to(enemy.global_position) < pulse_radius and _clear_between(
			origin + CHEST_HEIGHT, enemy.global_position + CHEST_HEIGHT, Layers.WORLD
		):
			enemy.take_hit(origin)
	_push_props(origin + CHEST_HEIGHT)

func advance(player: Mage, delta: float):
	cooldown = maxf(0.0, cooldown - delta)
	invulnerable = maxf(0.0, invulnerable - delta)
	attack_flash = maxf(0.0, attack_flash - delta)
	player.show_pulse(attack_flash > 0.0)
	for child in get_children():
		var enemy := child as Construct
		if enemy == null or enemy.is_queued_for_deletion():
			continue
		if enemy.pursue(player.global_position, delta) and invulnerable <= 0.0 and _clear_between(
			player.global_position + CHEST_HEIGHT, enemy.global_position + CHEST_HEIGHT,
			Layers.WORLD | Layers.PROPS
		):
			health -= 1
			invulnerable = hit_protection
			if health <= 0:
				player_defeated.emit()

func restore_health():
	health = max_health

func _clear_between(from: Vector3, to: Vector3, mask: int) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(from, to, mask)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _push_props(center: Vector3):
	var sphere := SphereShape3D.new()
	sphere.radius = pulse_radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform.origin = center
	query.collision_mask = Layers.PROPS
	var pushed: Array[RigidBody3D] = []
	for hit in get_world_3d().direct_space_state.intersect_shape(query):
		var prop := hit.collider as RigidBody3D
		if prop == null or prop in pushed or not _clear_between(center, prop.global_position, Layers.WORLD):
			continue
		pushed.append(prop)
		var away := prop.global_position - center
		var falloff := clampf(1.0 - away.length() / pulse_radius, 0.0, 1.0)
		away.y = 0.0
		var impulse := (away.normalized() + Vector3.UP * 0.12) * prop_impulse * falloff
		# Apply above the center of mass so a hit can turn the crate as well.
		prop.apply_impulse(impulse, Vector3.UP * 0.18)
