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

class CastInput:
	var spell: Spell
	var action: StringName
	var cursor: Vector2

var return_requested := false
var _training_reset_requested := false
var _recovery_requested := false
var _interact_requested := false
var _last_floor_was_training := false
var _cast_inputs: Array[CastInput] = []
var _channel_action: StringName
var _live_aim := Aim.new()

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
	if return_requested:
		return_to_sanctum()
	elif _training_reset_requested:
		_reset_training()
	elif _recovery_requested or hero.global_position.y < spawn.global_position.y - 7.0:
		_recover_player()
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
	var spell := combat.spells.active
	if spell != null and spell.is_channeled():
		combat.spells.cancel()

func return_to_sanctum():
	_last_floor_was_training = false
	combat.spells.cancel()
	combat.clear_pursuit()
	ruins.exploration.abandon_trials()
	_restore_player(spawn.global_position)

func _reset_training():
	combat.spells.reset_round()
	training.reset_encounter()
	_last_floor_was_training = true
	_restore_player(training.checkpoint.global_position)

func _recover_player():
	if _last_floor_was_training or training.contains(hero.global_position):
		_reset_training()
	else:
		return_to_sanctum()

func _request_recovery():
	# Finish the combat step before replacing the encounter that produced the hit.
	_recovery_requested = true

func _restore_player(point: Vector3):
	return_requested = false
	_training_reset_requested = false
	_recovery_requested = false
	_interact_requested = false
	_cast_inputs.clear()
	hero.teleport_to(point)
	camera.snap_to_target()
	hero.mana.refill()
	hero.vitals.reset()

func update_hud():
	var in_training := training.contains(hero.global_position)
	var area := "Spell training court" if in_training else ruins.area_name(hero.global_position)
	var summary := training.encounter.summary() if in_training else ""
	hud.display(area, ruins.attuned_count, ruins.obelisk_count(), hero, combat.spells, _live_aim, summary)
	var explore := ruins.exploration
	hud.display_exploration(explore.prompt, explore.notice, explore.collected, explore.treasure_total(), in_training)
