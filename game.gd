extends Node3D

const FloatingSanctum = preload("res://scenes/environment/floating_sanctum.gd")
const Mage = preload("res://scenes/player/player.gd")
const IsometricCamera = preload("res://scenes/camera/isometric_camera.gd")
const PulseCombat = preload("res://scenes/combat/pulse_combat.gd")
const GameHUD = preload("res://scenes/ui/game_hud.gd")
const TrainingCourt = preload("res://scenes/training/training_court.gd")
const LedgeGuard = preload("res://physics/ledge_guard.gd")
const TerrainNavigation = preload("res://physics/terrain_navigation.gd")
const PlayerTravel = preload("res://scenes/player/player_travel.gd")
const PlayerCasting = preload("res://scenes/player/player_casting.gd")

@onready var ruins: FloatingSanctum = $FloatingSanctum
@onready var hero: Mage = $Spawn/Mage
@onready var camera: IsometricCamera = $IsometricCamera
@onready var combat: PulseCombat = $Combat
@onready var hud: GameHUD = $GameHUD
@onready var training: TrainingCourt = $TrainingCourt
@onready var ledges: LedgeGuard = $LedgeGuards
@onready var navigation: TerrainNavigation = $TerrainNavigation
@onready var travel: PlayerTravel = $PlayerTravel
@onready var casting: PlayerCasting = $PlayerCasting

func _ready():
	var cells := ruins.walkable_cells(ledges)
	ledges.build(cells)
	navigation.configure(cells, ruins.gate_barrier, ruins.exploration.gate_shapes())
	camera.follow(hero)
	ruins.track_player(hero)
	ruins.exploration.configure(hero)
	casting.configure(hero, combat, camera)
	travel.configure(hero, camera, combat, training, ruins, $Spawn)
	travel.moved.connect(casting.clear_requests)
	hud.bind_resources(hero)
	hud.bind_loadout(combat.abilities)
	hud.spellbook.opened.connect(casting.on_spellbook_opened)
	hud.spellbook.opened.connect(travel.cancel_menu_requests)
	hud.training_travel_requested.connect(travel.request_training_travel)
	_update_hud()

func _physics_process(delta: float):
	navigation.advance(delta)
	travel.step_player(delta)
	var in_training := travel.update_location()
	casting.advance(delta, training.encounter.payloads if in_training else null)
	if not travel.has_training_visit():
		combat.advance(hero.vitals, delta, navigation)
		ruins.exploration.advance(delta, combat.projectiles, navigation)
	if in_training:
		training.encounter.advance(hero.vitals, delta, navigation)

func _process(_delta: float):
	_update_hud()

func _update_hud():
	var in_training := training.contains(hero.global_position)
	var area := "Spell training court" if in_training else ruins.area_name(hero.global_position)
	var summary := training.encounter.summary() if in_training else ""
	hud.display(area, ruins.attuned_count, ruins.obelisk_count(), hero, combat.spells, casting.aim, summary,
		travel.has_training_visit())
	var explore := ruins.exploration
	hud.display_exploration(explore.prompt, explore.notice, explore.collected, explore.treasure_total(), in_training)

func _unhandled_input(event: InputEvent):
	if event.is_pressed() and not event.is_echo() and not travel.handle_input(event):
		casting.handle_input(event)
