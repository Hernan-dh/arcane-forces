extends Node
## Applies travel and recovery requests on the physics step.

signal moved

const Mage = preload("res://scenes/player/player.gd")
const Camera = preload("res://scenes/camera/isometric_camera.gd")
const Combat = preload("res://scenes/combat/pulse_combat.gd")
const TrainingCourt = preload("res://scenes/training/training_court.gd")
const FloatingSanctum = preload("res://scenes/environment/floating_sanctum.gd")
const Effects = preload("res://scenes/combat/status_effects.gd")
const Layers = preload("res://physics/layers.gd")

class TrainingVisit:
	var entry: Vector3
	var health: int
	var mana: float
	var mana_wait: float
	var effects: Dictionary[StringName, Effects.ActiveEffect]
	var cooldowns: Dictionary[StringName, float]
	var projectile_mode: Node.ProcessMode

var hero: Mage
var camera: Camera
var combat: Combat
var training: TrainingCourt
var ruins: FloatingSanctum
var spawn: Marker3D

var _return_requested := false
var _training_reset_requested := false
var _training_travel_requested := false
var _recovery_requested := false
var _interact_requested := false
var _last_floor_was_training := false
var _training_visit: TrainingVisit

func configure(player: Mage, view: Camera, encounters: Combat, court: TrainingCourt,
		sanctum: FloatingSanctum, checkpoint: Marker3D):
	hero = player
	camera = view
	combat = encounters
	training = court
	ruins = sanctum
	spawn = checkpoint
	hero.vitals.defeated.connect(_request_recovery)

func has_training_visit() -> bool:
	return _training_visit != null

func request_training_travel():
	_training_travel_requested = true

func handle_input(event: InputEvent) -> bool:
	if event.is_action_pressed(&"return_to_sanctum"):
		_return_requested = true
	elif event.is_action_pressed(&"reset_training"):
		_training_reset_requested = training.contains(hero.global_position)
	elif event.is_action_pressed(&"interact"):
		_interact_requested = true
	else:
		return false
	return true

func step_player(delta: float):
	var leaving := _return_requested or (_training_travel_requested and training.contains(hero.global_position))
	if leaving:
		if _training_visit != null:
			_leave_training(true)
		else:
			return_to_sanctum()
	elif _training_reset_requested:
		_reset_training()
	elif _recovery_requested or hero.global_position.y < spawn.global_position.y - 7.0:
		_recover_player()
	elif _training_travel_requested:
		_enter_training()
	else:
		hero.move(delta, camera.global_basis)
	hero.aim_at_cursor(camera)
	if _interact_requested:
		_interact_requested = false
		if training.near_reset_rune(hero.global_position):
			_reset_training()
		elif not ruins.exploration.interact():
			ruins.try_attune(hero.global_position)

func update_location() -> bool:
	var in_training := training.contains(hero.global_position)
	if not in_training and _training_visit != null:
		# Taking either bridge out of the drill resumes exploration at the crossing.
		_leave_training(false)
	if hero.is_on_floor():
		# The capsule can still touch the court briefly after its center crosses the edge.
		_last_floor_was_training = training.contains(hero.global_position, 0.5)
	return in_training

func cancel_menu_requests():
	_interact_requested = false
	_training_travel_requested = false

func return_to_sanctum():
	if _training_visit != null:
		_leave_training(false)
	_last_floor_was_training = false
	combat.spells.cancel()
	combat.clear_pursuit()
	ruins.exploration.abandon_trials()
	_restore_player(spawn.global_position)

func _enter_training():
	combat.spells.cancel()
	var visit := TrainingVisit.new()
	visit.entry = hero.global_position
	visit.health = hero.vitals.health
	visit.mana = hero.mana.current
	visit.mana_wait = hero.mana.regeneration_wait
	visit.effects = hero.vitals.effects.snapshot()
	visit.cooldowns = combat.spells.cooldown_snapshot()
	visit.projectile_mode = combat.projectiles.process_mode
	_training_visit = visit
	combat.projectiles.process_mode = Node.PROCESS_MODE_DISABLED
	_reset_training()

func _leave_training(teleport: bool):
	var visit := _training_visit
	_training_visit = null
	_last_floor_was_training = false
	combat.spells.restore_cooldowns(visit.cooldowns)
	combat.projectiles.process_mode = visit.projectile_mode
	var payloads := training.encounter.payloads
	for payload in payloads.get_children():
		payloads.remove_child(payload)
		payload.queue_free()
	hero.vitals.restore_health(visit.health)
	hero.vitals.effects.restore(visit.effects)
	hero.mana.restore(visit.mana, visit.mana_wait)
	if teleport:
		_teleport_player(_return_landing(visit.entry))
	else:
		_clear_player_requests()

func _return_landing(entry: Vector3) -> Vector3:
	var candidates := PackedVector3Array([entry])
	for radius: float in [0.6, 1.2, 1.8]:
		for index in range(8):
			var angle := TAU * index / 8.0
			candidates.append(entry + Vector3(cos(angle), 0, sin(angle)) * radius)
	var space := hero.get_world_3d().direct_space_state
	var collider := hero.body_collision
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = collider.shape
	query.collision_mask = hero.collision_mask
	query.exclude = [hero.get_rid()]
	for candidate in candidates:
		if training.contains(candidate):
			continue
		var floor_ray := PhysicsRayQueryParameters3D.create(candidate + Vector3.UP * 0.45,
			candidate + Vector3.DOWN * 0.55, Layers.WORLD)
		var hit := space.intersect_ray(floor_ray)
		if hit.is_empty() or (hit.normal as Vector3).y < 0.65:
			continue
		var landing: Vector3 = hit.position + Vector3.UP * 0.02
		query.transform = Transform3D(hero.global_basis, landing + Vector3.UP * 0.035) * collider.transform
		if space.intersect_shape(query, 1).is_empty():
			return landing
	return spawn.global_position

func _reset_training():
	combat.spells.reset_round()
	training.reset_encounter()
	_last_floor_was_training = true
	_restore_player(training.checkpoint.global_position)

func _recover_player():
	if _training_visit != null or _last_floor_was_training or training.contains(hero.global_position):
		_reset_training()
	else:
		return_to_sanctum()

func _request_recovery():
	# Finish the combat step before replacing the encounter that produced the hit.
	_recovery_requested = true

func _restore_player(point: Vector3):
	_teleport_player(point)
	hero.mana.refill()
	hero.vitals.reset()

func _teleport_player(point: Vector3):
	_clear_player_requests()
	hero.teleport_to(point)
	camera.snap_to_target()

func _clear_player_requests():
	_return_requested = false
	_training_reset_requested = false
	_training_travel_requested = false
	_recovery_requested = false
	_interact_requested = false
	moved.emit()
