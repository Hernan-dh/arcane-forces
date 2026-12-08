extends StaticBody3D

@export var attune_range := 1.8

@onready var indicator: MeshInstance3D = $AttunedCrystal

func try_attune(player_position: Vector3) -> bool:
	if indicator.visible or global_position.distance_to(player_position) >= attune_range:
		return false
	indicator.show()
	return true
