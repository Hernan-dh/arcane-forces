extends Node3D
## Coordinates the mage's spells and the sanctum's enemy encounters.

const Enemy = preload("res://scenes/enemies/enemy.gd")
const Mage = preload("res://scenes/player/player.gd")
const AreaDamage = preload("res://scenes/combat/area_damage.gd")
const Projectile = preload("res://scenes/combat/projectile.gd")
const Queries = preload("res://scenes/combat/combat_queries.gd")
const Layers = preload("res://physics/layers.gd")

enum Spell { FROST_BOLT, PULSE, MEND }
enum CastState { READY, COOLDOWN, LOW_MANA, HEALTH_FULL, UNAVAILABLE }

@export var bolt_scene: PackedScene = preload("res://scenes/combat/frost_bolt.tscn")
@export var pulse_cooldown := 0.6
@export var bolt_cooldown := 0.4
@export var mend_cooldown := 5.0
@export_range(0, 100, 1, "or_greater") var bolt_mana_cost := 12
@export_range(0, 100, 1, "or_greater") var pulse_mana_cost := 24
@export_range(0, 100, 1, "or_greater") var mend_mana_cost := 30
@export var mend_amount := 2
@export var prop_impulse := 24.0

var pulse_time_left := 0.0
var bolt_time_left := 0.0
var mend_time_left := 0.0
var attack_flash := 0.0

@onready var pulse: AreaDamage = $Pulse
@onready var projectiles: Node3D = $Projectiles

func mana_cost(spell: Spell) -> int:
	match spell:
		Spell.FROST_BOLT: return bolt_mana_cost
		Spell.PULSE: return pulse_mana_cost
		Spell.MEND: return mend_mana_cost
	return 0

func cooldown_duration(spell: Spell) -> float:
	match spell:
		Spell.FROST_BOLT: return bolt_cooldown
		Spell.PULSE: return pulse_cooldown
		Spell.MEND: return mend_cooldown
	return 0.0

func cooldown_left(spell: Spell) -> float:
	match spell:
		Spell.FROST_BOLT: return bolt_time_left
		Spell.PULSE: return pulse_time_left
		Spell.MEND: return mend_time_left
	return 0.0

func cast_state(player: Mage, spell: Spell) -> CastState:
	if player.vitals.health <= 0 or (spell == Spell.FROST_BOLT and bolt_scene == null):
		return CastState.UNAVAILABLE
	if spell == Spell.MEND and mend_amount <= 0:
		return CastState.UNAVAILABLE
	if cooldown_left(spell) > 0.0:
		return CastState.COOLDOWN
	if spell == Spell.MEND and player.vitals.health >= player.vitals.max_health:
		return CastState.HEALTH_FULL
	if not player.mana.can_spend(mana_cost(spell)):
		return CastState.LOW_MANA
	return CastState.READY

func cast_pulse(player: Mage):
	if cast_state(player, Spell.PULSE) != CastState.READY or not player.mana.spend(pulse_mana_cost):
		return
	pulse_time_left = pulse_cooldown
	attack_flash = 0.18
	var center := player.vitals.hit_center()
	pulse.strike(center, player.vitals.team)
	_push_props(center)
	_show_ring(player.global_position, pulse.radius, Color(0.84, 0.50, 1.0, 0.85))

func cast_bolt(player: Mage):
	if cast_state(player, Spell.FROST_BOLT) != CastState.READY:
		return
	var instance := bolt_scene.instantiate()
	if not instance is Projectile:
		instance.free()
		push_error("The bolt scene needs a projectile.gd root.")
		return
	if not player.mana.spend(bolt_mana_cost):
		instance.free()
		return
	var bolt := instance as Projectile
	bolt_time_left = bolt_cooldown
	projectiles.add_child(bolt)
	# The mage's model faces its local +Z, which is updated by mouse aiming.
	bolt.launch(player.vitals.hit_center(), player.global_basis.z, player.vitals)

func cast_mend(player: Mage):
	if cast_state(player, Spell.MEND) != CastState.READY or not player.mana.spend(mend_mana_cost):
		return
	player.vitals.heal(mend_amount)
	mend_time_left = mend_cooldown
	_show_ring(player.global_position, 1.12, Color(0.38, 0.95, 0.55, 0.9))

func advance(player: Mage, delta: float):
	pulse_time_left = maxf(0.0, pulse_time_left - delta)
	bolt_time_left = maxf(0.0, bolt_time_left - delta)
	mend_time_left = maxf(0.0, mend_time_left - delta)
	attack_flash = maxf(0.0, attack_flash - delta)
	player.show_pulse(attack_flash > 0.0)
	for child in get_children():
		var enemy := child as Enemy
		if enemy == null or enemy.is_queued_for_deletion():
			continue
		enemy.advance(player.vitals, delta, projectiles)

func _push_props(center: Vector3):
	var space := get_world_3d().direct_space_state
	for body in Queries.bodies_in_radius(space, center, pulse.radius, Layers.PROPS):
		var prop := body as RigidBody3D
		if prop == null or not Queries.clear_between(space, center, prop.global_position, Layers.WORLD):
			continue
		var away := prop.global_position - center
		var falloff := clampf(1.0 - away.length() / pulse.radius, 0.0, 1.0)
		away.y = 0.0
		var impulse := (away.normalized() + Vector3.UP * 0.12) * prop_impulse * falloff
		prop.apply_impulse(impulse, Vector3.UP * 0.18)

func _show_ring(point: Vector3, radius: float, color: Color):
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.955
	torus.outer_radius = 1.0
	torus.rings = 48
	torus.ring_segments = 6
	ring.mesh = torus
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	ring.material_override = material
	add_child(ring)
	ring.global_position = point + Vector3.UP * 0.18
	ring.scale = Vector3(0.24, 1.0, 0.24)
	var wave := ring.create_tween().set_parallel(true)
	wave.tween_property(ring, "scale", Vector3(radius, 1.0, radius), 0.24)
	wave.tween_property(material, "albedo_color:a", 0.0, 0.24)
	wave.chain().tween_callback(ring.queue_free)
