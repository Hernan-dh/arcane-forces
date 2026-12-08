extends Camera3D

@export var follow_offset := Vector3(20, 20, 20)
@export var follow_response := 9.0

var target: Node3D

func follow(player: Node3D):
	target = player
	look_at_from_position(target.global_position + follow_offset, target.global_position)

func snap_to_target():
	global_position = target.global_position + follow_offset

func _process(delta: float):
	if not is_instance_valid(target):
		return
	# Smooth the interpolated player position while keeping the camera angle fixed.
	var desired := target.get_global_transform_interpolated().origin + follow_offset
	global_position = global_position.lerp(desired, 1.0 - exp(-follow_response * delta))
