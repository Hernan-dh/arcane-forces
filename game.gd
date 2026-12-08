extends Node3D

const FloatingSanctum = preload("res://scenes/environment/floating_sanctum.gd")
const Mage = preload("res://scenes/player/player.gd")
const IsometricCamera = preload("res://scenes/camera/isometric_camera.gd")
const PulseCombat = preload("res://scenes/combat/pulse_combat.gd")
const GameHUD = preload("res://scenes/ui/game_hud.gd")

var return_requested := false
var pulse_requested := false

@onready var ruins: FloatingSanctum = $FloatingSanctum
@onready var hero: Mage = $Spawn/Mage
@onready var camera: IsometricCamera = $IsometricCamera
@onready var combat: PulseCombat = $Combat
@onready var hud: GameHUD = $GameHUD
@onready var spawn: Marker3D = $Spawn

func _ready():
	camera.follow(hero)
	ruins.track_player(hero)
	combat.player_defeated.connect(return_to_sanctum)
	update_hud()

func _physics_process(delta: float):
	if return_requested or hero.global_position.y < spawn.global_position.y - 7.0:
		return_requested = false
		return_to_sanctum()
	else:
		hero.move(delta, camera.global_basis)
	hero.aim_at_cursor(camera)
	if pulse_requested:
		pulse_requested = false
		combat.cast_pulse(hero.global_position)
	combat.advance(hero, delta)
	update_hud()

func _unhandled_key_input(event: InputEvent):
	if not event.is_pressed() or event.is_echo():
		return
	match event.keycode:
		KEY_R:
			return_requested = true
		KEY_SPACE:
			pulse_requested = true
		KEY_E:
			ruins.try_attune(hero.global_position)

func return_to_sanctum():
	hero.teleport_to(spawn.global_position)
	camera.snap_to_target()
	combat.restore_health()

func update_hud():
	hud.display_status(
		ruins.area_name(hero.global_position), combat.health, ruins.attuned_count,
		ruins.obelisk_count()
	)
