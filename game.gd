extends Node3D

const FloatingSanctum = preload("res://scenes/environment/floating_sanctum.gd")
const Mage = preload("res://scenes/player/player.gd")
const IsometricCamera = preload("res://scenes/camera/isometric_camera.gd")
const PulseCombat = preload("res://scenes/combat/pulse_combat.gd")
const GameHUD = preload("res://scenes/ui/game_hud.gd")
const Spell = preload("res://scenes/spells/spell_definition.gd")
const Aim = preload("res://scenes/spells/spell_aim.gd")

class CastInput:
	var spell: Spell
	var cursor: Vector2

var return_requested := false
var _cast_inputs: Array[CastInput] = []
var _live_aim := Aim.new()

@onready var ruins: FloatingSanctum = $FloatingSanctum
@onready var hero: Mage = $Spawn/Mage
@onready var camera: IsometricCamera = $IsometricCamera
@onready var combat: PulseCombat = $Combat
@onready var hud: GameHUD = $GameHUD
@onready var spawn: Marker3D = $Spawn

func _ready():
	camera.follow(hero)
	ruins.track_player(hero)
	hero.vitals.defeated.connect(return_to_sanctum)
	combat.spells.configure(hero.vitals, hero.mana, combat.projectiles)
	hud.bind_resources(hero)
	hud.bind_loadout(combat.spells.loadout)
	_live_aim.direction = hero.global_basis.z
	update_hud()

func _physics_process(delta: float):
	if return_requested or hero.global_position.y < spawn.global_position.y - 7.0:
		return_requested = false
		return_to_sanctum()
	else:
		hero.move(delta, camera.global_basis)
	hero.aim_at_cursor(camera)

	var spells := combat.spells
	if spells.active != null and spells.active.is_channeled() and not Input.is_action_pressed(spells.active.action):
		spells.cancel()
	spells.advance(delta)
	_live_aim = Aim.new()
	_live_aim.sample(camera, hero.aim_cursor, hero.vitals)
	for input in _cast_inputs:
		if input.spell.is_channeled() and not Input.is_action_pressed(input.spell.action):
			continue
		var aim := _live_aim
		if input.cursor != hero.aim_cursor:
			aim = Aim.new()
			aim.sample(camera, input.cursor, hero.vitals)
		spells.try_cast(input.spell, aim)
	_cast_inputs.clear()
	combat.advance(hero.vitals, delta)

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
			KEY_E:
				ruins.try_attune(hero.global_position)
				return
	if event is InputEventMouseButton:
		hero.aim_cursor = event.position
	for spell in combat.spells.loadout:
		if not spell.action.is_empty() and event.is_action_pressed(spell.action):
			var input := CastInput.new()
			input.spell = spell
			input.cursor = hero.aim_cursor
			_cast_inputs.append(input)
			return

func return_to_sanctum():
	_cast_inputs.clear()
	combat.spells.cancel()
	hero.teleport_to(spawn.global_position)
	camera.snap_to_target()
	hero.mana.refill()
	hero.vitals.reset()

func update_hud():
	hud.display(ruins.area_name(hero.global_position), ruins.attuned_count, ruins.obelisk_count(),
		hero, combat.spells, _live_aim)
