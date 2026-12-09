extends Node
## Converts input into spell requests and advances the casting rig in physics order.

const Mage = preload("res://scenes/player/player.gd")
const Combat = preload("res://scenes/combat/pulse_combat.gd")
const Spell = preload("res://scenes/spells/spell_definition.gd")
const AbilityLoadout = preload("res://scenes/spells/ability_loadout.gd")
const SpellCaster = preload("res://scenes/spells/spell_caster.gd")
const Aim = preload("res://scenes/spells/spell_aim.gd")

class CastInput:
	var spell: Spell
	var action: StringName
	var cursor: Vector2

var aim := Aim.new()
var _queued_aim := Aim.new()
var _cast_inputs: Array[CastInput] = []
var _channel_action: StringName
var _hero: Mage
var _combat: Combat
var _camera: Camera3D

func configure(hero: Mage, combat: Combat, camera: Camera3D):
	_hero = hero
	_combat = combat
	_camera = camera
	combat.spells.configure(hero.vitals, hero.mana, combat.projectiles, hero.visuals.casting_attachments)
	combat.spells.cast_started.connect(hero.visuals.begin_cast)
	combat.spells.payload_released.connect(hero.visuals.release_cast)
	combat.spells.cast_finished.connect(hero.visuals.finish_cast)
	combat.spells.cast_finished.connect(_clear_channel_input)
	aim.direction = hero.global_basis.z

func advance(delta: float, training_payloads: Node3D = null):
	var spells := _combat.spells
	if training_payloads != null:
		spells.set_payload_parents(training_payloads, training_payloads)
	else:
		spells.set_payload_parents(_combat.projectiles)
	if not _channel_action.is_empty() and not Input.is_action_pressed(_channel_action):
		spells.cancel()
	# Update the pose before a release reads the staff attachment.
	_hero.animate(delta, spells.active_progress())
	spells.advance(delta)
	aim.sample(_camera, _hero.aim_cursor, _hero.vitals)
	for input in _cast_inputs:
		if input.spell.is_channeled() and not Input.is_action_pressed(input.action):
			continue
		var cast_aim := aim
		if input.cursor != _hero.aim_cursor:
			_queued_aim.sample(_camera, input.cursor, _hero.vitals)
			cast_aim = _queued_aim
		var result := spells.try_cast(input.spell, cast_aim)
		if result == SpellCaster.State.READY and input.spell.is_channeled() and spells.active == input.spell:
			_channel_action = input.action
	clear_requests()

func handle_input(event: InputEvent):
	if event is InputEventMouseButton:
		_hero.aim_cursor = event.position
	if event.is_action_pressed(AbilityLoadout.BASIC_ACTION):
		_queue_cast(_combat.abilities.basic_attack, AbilityLoadout.BASIC_ACTION)
		return
	for index in AbilityLoadout.ACTIONS.size():
		var action: StringName = AbilityLoadout.ACTIONS[index]
		if event.is_action_pressed(action):
			_queue_cast(_combat.abilities.spell_at(index), action)
			return

func _queue_cast(spell: Spell, action: StringName):
	if spell == null:
		return
	var input := CastInput.new()
	input.spell = spell
	input.action = action
	input.cursor = _hero.aim_cursor
	_cast_inputs.append(input)

func _clear_channel_input():
	_channel_action = &""

func clear_requests():
	_cast_inputs.clear()

func on_spellbook_opened():
	clear_requests()
	var spell := _combat.spells.active
	if spell != null and spell.is_channeled():
		_combat.spells.cancel()
