extends "res://physics/character_motion.gd"

const Combatant = preload("res://scenes/combat/combatant.gd")
const ManaPool = preload("res://scenes/player/mana_pool.gd")

@export var move_speed := 4.0
@export var aim_dead_zone := 0.18

var walk_phase := 0.0
var aim_cursor := Vector2(-1, -1)

@onready var visuals: Node3D = $Visuals
@onready var left_leg: Node3D = $Visuals/LegLeft
@onready var right_leg: Node3D = $Visuals/LegRight
@onready var vitals: Combatant = $Combatant
@onready var mana: ManaPool = $ManaPool

func _ready():
	Input.set_default_cursor_shape(Input.CURSOR_CROSS)
	aim_cursor = get_viewport().get_mouse_position()
	get_window().mouse_exited.connect(_clear_aim_cursor)

func _input(event: InputEvent):
	if event is InputEventMouseMotion:
		aim_cursor = event.position

func _clear_aim_cursor():
	aim_cursor = Vector2(-1, -1)

func move(delta: float, view_basis: Basis):
	var movement := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var right := Vector3(view_basis.x.x, 0, view_basis.x.z).normalized()
	var down := Vector3(view_basis.z.x, 0, view_basis.z.z).normalized()
	var start := global_position
	var speed := move_speed * vitals.effects.movement_multiplier
	move_with_gravity((right * movement.x + down * movement.y) * speed, delta)
	var displacement := global_position - start
	var moved := Vector2(displacement.x, displacement.z).length()
	walk_phase += moved * 3.0
	var stride := sin(walk_phase) * 0.4 if moved > 0.0 else 0.0
	left_leg.rotation.x = stride
	right_leg.rotation.x = -stride

func aim_at_cursor(camera: Camera3D):
	if not get_viewport().get_visible_rect().has_point(aim_cursor):
		return
	var origin := camera.project_ray_origin(aim_cursor)
	var direction := camera.project_ray_normal(aim_cursor)
	var ground := Plane(Vector3.UP, global_position.y)
	var hit: Variant = ground.intersects_ray(origin, direction)
	if hit == null:
		return
	var aim: Vector3 = hit - global_position
	if aim.length_squared() > aim_dead_zone * aim_dead_zone:
		# The mage mesh faces its local +Z axis.
		global_rotation.y = atan2(aim.x, aim.z)

func teleport_to(point: Vector3):
	velocity = Vector3.ZERO
	global_position = point
	force_update_transform()
	reset_physics_interpolation()

func show_pulse(active: bool):
	visuals.scale = Vector3.ONE * (1.08 if active else 1.0)
