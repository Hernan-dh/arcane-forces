extends AnimatableBody3D
## A target takes normal spell hits. A nonzero travel vector makes it patrol.

const Combatant = preload("res://scenes/combat/combatant.gd")

@export var travel := Vector3.ZERO
@export var travel_speed := 2.0

var _home: Vector3
var _distance := 0.0

@onready var vitals: Combatant = $Combatant
@onready var label: Label3D = $Vitality

func _ready():
	_home = position
	vitals.health_changed.connect(_update_label)
	vitals.defeated.connect(queue_free)
	_update_label(vitals.health, vitals.max_health)
	set_physics_process(not travel.is_zero_approx())

func _physics_process(delta: float):
	var track := travel.length()
	_distance = fposmod(_distance + travel_speed * vitals.effects.movement_multiplier * delta, track * 2.0)
	var progress := 1.0 - absf(1.0 - _distance / track)
	position = _home + travel * progress

func _update_label(current: int, maximum: int):
	label.text = "%s   %d/%d" % ["Moving" if not travel.is_zero_approx() else "Fixed", current, maximum]
