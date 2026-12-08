extends RigidBody3D

@onready var despawn_height := global_position.y - 12.0

func _physics_process(_delta: float):
	if global_position.y < despawn_height:
		queue_free()
