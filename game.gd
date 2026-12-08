extends Node3D

const FloatingSanctum = preload("res://scenes/environment/floating_sanctum.gd")
const Mage = preload("res://scenes/player/player.gd")
const IsometricCamera = preload("res://scenes/camera/isometric_camera.gd")
const PulseCombat = preload("res://scenes/combat/pulse_combat.gd")
const GameHUD = preload("res://scenes/ui/game_hud.gd")

var return_requested := false
var pulse_requested := false
var bolt_requested := false
var mend_requested := false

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
	hud.bind_resources(hero)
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
		combat.cast_pulse(hero)
	if bolt_requested:
		bolt_requested = false
		combat.cast_bolt(hero)
	if mend_requested:
		mend_requested = false
		combat.cast_mend(hero)
	combat.advance(hero, delta)

func _process(_delta: float):
	update_hud()

func _unhandled_key_input(event: InputEvent):
	if not event.is_pressed() or event.is_echo():
		return
	match event.keycode:
		KEY_R:
			return_requested = true
		KEY_SPACE:
			pulse_requested = true
		KEY_Q:
			mend_requested = true
		KEY_E:
			ruins.try_attune(hero.global_position)

func _unhandled_input(event: InputEvent):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		hero.aim_cursor = event.position
		bolt_requested = true

func return_to_sanctum():
	pulse_requested = false
	bolt_requested = false
	mend_requested = false
	hero.teleport_to(spawn.global_position)
	camera.snap_to_target()
	hero.mana.refill()
	hero.vitals.reset()

func update_hud():
	hud.display(ruins.area_name(hero.global_position), ruins.attuned_count, ruins.obelisk_count(), hero, combat)
