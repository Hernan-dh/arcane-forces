extends Node3D

const FloatingSanctum = preload("res://scenes/environment/floating_sanctum.gd")
const Mage = preload("res://scenes/player/player.gd")
const IsometricCamera = preload("res://scenes/camera/isometric_camera.gd")
const PulseCombat = preload("res://scenes/combat/pulse_combat.gd")
const GameHUD = preload("res://scenes/ui/game_hud.gd")
const Spell = preload("res://scenes/spells/spell_definition.gd")
const AbilityLoadout = preload("res://scenes/spells/ability_loadout.gd")
const SpellCaster = preload("res://scenes/spells/spell_caster.gd")
const Aim = preload("res://scenes/spells/spell_aim.gd")
const TrainingCourt = preload("res://scenes/training/training_court.gd")
const LedgeGuard = preload("res://physics/ledge_guard.gd")
const TerrainNavigation = preload("res://physics/terrain_navigation.gd")
const Effects = preload("res://scenes/combat/status_effects.gd")
const Layers = preload("res://physics/layers.gd")

class CastInput:
	var spell: Spell
	var action: StringName
	var cursor: Vector2

class TrainingVisit:
	var entry: Vector3
	var health: int
	var mana: float
	var mana_wait: float
	var effects: Dictionary[StringName, Effects.ActiveEffect]
	var cooldowns: Dictionary[StringName, float]
	var projectile_mode: Node.ProcessMode

var return_requested := false
var _training_reset_requested := false
var _training_travel_requested := false
var _recovery_requested := false
var _interact_requested := false
var _last_floor_was_training := false
var _cast_inputs: Array[CastInput] = []
var _channel_action: StringName
var _live_aim := Aim.new()
var _training_visit: TrainingVisit

@onready var ruins: FloatingSanctum = $FloatingSanctum
@onready var hero: Mage = $Spawn/Mage
@onready var camera: IsometricCamera = $IsometricCamera
@onready var combat: PulseCombat = $Combat
@onready var hud: GameHUD = $GameHUD
@onready var spawn: Marker3D = $Spawn
@onready var training: TrainingCourt = $TrainingCourt
@onready var ledges: LedgeGuard = $LedgeGuards
@onready var navigation: TerrainNavigation = $TerrainNavigation

func _ready():
	_build_terrain_routes()
	camera.follow(hero)
	ruins.track_player(hero)
	hero.vitals.defeated.connect(_request_recovery)
	combat.spells.configure(hero.vitals, hero.mana, combat.projectiles, hero.visuals.casting_attachments)
	combat.spells.cast_started.connect(hero.visuals.begin_cast)
	combat.spells.payload_released.connect(hero.visuals.release_cast)
	combat.spells.cast_finished.connect(hero.visuals.finish_cast)
	combat.spells.cast_finished.connect(_clear_channel_input)
	ruins.exploration.configure(hero)
	hud.bind_resources(hero)
	hud.bind_loadout(combat.abilities)
	hud.spellbook.opened.connect(_on_spellbook_opened)
	hud.training_travel_requested.connect(func(): _training_travel_requested = true)
	_live_aim.direction = hero.global_basis.z
	update_hud()

func _build_terrain_routes():
	var cells: Dictionary[Vector2i, bool] = {}
	for tile in ruins.tiles:
		var world_center := ruins.to_global(Vector3(tile.x, 0, tile.y))
		cells[ledges.cell_at(world_center)] = true
	for center in training.layout.floor_centers:
		cells[ledges.cell_at(training.layout.to_global(center))] = true
	# Join the bridge and court before outlining so the shared seam stays open.
	ledges.build(cells)
	navigation.configure(cells, ruins.gate_barrier, ruins.exploration.gate_shapes())

func _physics_process(delta: float):
	navigation.advance(delta)
	var leaving := return_requested or (_training_travel_requested and training.contains(hero.global_position))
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

	var spells := combat.spells
	var in_training := training.contains(hero.global_position)
	if not in_training and _training_visit != null:
		# Taking either bridge out of the drill resumes exploration at the crossing.
		_leave_training(false)
	if hero.is_on_floor():
		# The capsule can still touch the court briefly after its center crosses the edge.
		_last_floor_was_training = training.contains(hero.global_position, 0.5)
	if in_training:
		spells.set_payload_parents(training.encounter.payloads, training.encounter.payloads)
	else:
		spells.set_payload_parents(combat.projectiles)
	if not _channel_action.is_empty() and not Input.is_action_pressed(_channel_action):
		spells.cancel()
	# Advance the rig before spells can release. The release pose then supplies the launch marker.
	hero.animate(delta, spells.active_progress())
	spells.advance(delta)
	_live_aim = Aim.new()
	_live_aim.sample(camera, hero.aim_cursor, hero.vitals)
	for input in _cast_inputs:
		if input.spell.is_channeled() and not Input.is_action_pressed(input.action):
			continue
		var aim := _live_aim
		if input.cursor != hero.aim_cursor:
			aim = Aim.new()
			aim.sample(camera, input.cursor, hero.vitals)
		var result := spells.try_cast(input.spell, aim)
		if result == SpellCaster.State.READY and input.spell.is_channeled() and spells.active == input.spell:
			_channel_action = input.action
	_cast_inputs.clear()
	if _training_visit == null:
		combat.advance(hero.vitals, delta, navigation)
		ruins.exploration.advance(delta, combat.projectiles, navigation)
	if in_training:
		training.encounter.advance(hero.vitals, delta, navigation)

func _process(_delta: float):
	update_hud()

func _unhandled_input(event: InputEvent):
	if not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey:
		match event.keycode:
			KEY_R:
				return_requested = true
				return
			KEY_T:
				_training_reset_requested = training.contains(hero.global_position)
				return
			KEY_E:
				_interact_requested = true
				return
	if event is InputEventMouseButton:
		hero.aim_cursor = event.position
	if event.is_action_pressed(AbilityLoadout.BASIC_ACTION):
		_queue_cast(combat.abilities.basic_attack, AbilityLoadout.BASIC_ACTION)
		return
	for index in AbilityLoadout.ACTIONS.size():
		var action: StringName = AbilityLoadout.ACTIONS[index]
		if event.is_action_pressed(action):
			_queue_cast(combat.abilities.spell_at(index), action)
			return

func _queue_cast(spell: Spell, action: StringName):
	if spell == null:
		return
	var input := CastInput.new()
	input.spell = spell
	input.action = action
	input.cursor = hero.aim_cursor
	_cast_inputs.append(input)

func _clear_channel_input():
	_channel_action = &""

func _on_spellbook_opened():
	_cast_inputs.clear()
	_interact_requested = false
	_training_travel_requested = false
	var spell := combat.spells.active
	if spell != null and spell.is_channeled():
		combat.spells.cancel()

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
	var space := get_world_3d().direct_space_state
	var collider := hero.get_node("BodyCollision") as CollisionShape3D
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
	return_requested = false
	_training_reset_requested = false
	_training_travel_requested = false
	_recovery_requested = false
	_interact_requested = false
	_cast_inputs.clear()

func update_hud():
	var in_training := training.contains(hero.global_position)
	var area := "Spell training court" if in_training else ruins.area_name(hero.global_position)
	var summary := training.encounter.summary() if in_training else ""
	hud.display(area, ruins.attuned_count, ruins.obelisk_count(), hero, combat.spells, _live_aim, summary,
		_training_visit != null)
	var explore := ruins.exploration
	hud.display_exploration(explore.prompt, explore.notice, explore.collected, explore.treasure_total(), in_training)
