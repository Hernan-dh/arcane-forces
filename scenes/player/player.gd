extends Node3D

@export var move_speed := 4.0
@export var aim_dead_zone := 0.18

var walk_phase := 0.0
var aim_cursor := Vector2(-1, -1)

@onready var left_leg: Node3D = $LegLeft
@onready var right_leg: Node3D = $LegRight

func _ready():
	Input.set_default_cursor_shape(Input.CURSOR_CROSS)
	aim_cursor = get_viewport().get_mouse_position()
	get_window().mouse_exited.connect(_clear_aim_cursor)

func _input(event: InputEvent):
	if event is InputEventMouseMotion:
		aim_cursor = event.position

func _clear_aim_cursor():
	aim_cursor = Vector2(-1, -1)

func move(delta: float, view_basis: Basis, can_move: Callable):
	var movement := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var right := Vector3(view_basis.x.x, 0, view_basis.x.z).normalized()
	var down := Vector3(view_basis.z.x, 0, view_basis.z.z).normalized()
	var step := (right * movement.x + down * movement.y) * move_speed * delta

	var start := global_position
	if can_move.call(start + step):
		global_position += step
	else:
		# Keep the valid component when moving diagonally into a bridge edge.
		var x_step := Vector3(step.x, 0, 0)
		var z_step := Vector3(0, 0, step.z)
		if can_move.call(global_position + x_step):
			global_position += x_step
		if can_move.call(global_position + z_step):
			global_position += z_step

	var moved := global_position.distance_to(start)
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
	global_position = point
	force_update_transform()
	reset_physics_interpolation()

func show_pulse(active: bool):
	scale = Vector3.ONE * (1.08 if active else 1.0)
