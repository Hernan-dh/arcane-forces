extends Area3D
## Receives footsteps and spell impacts without acting as solid cover.

func _ready():
	body_entered.connect(_on_entered)

func _on_entered(body: Node3D):
	disturb(body.global_position, 0.46)

func disturb(_point: Vector3, _strength: float):
	pass
