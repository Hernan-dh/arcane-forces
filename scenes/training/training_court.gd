extends Node3D

const Encounter = preload("res://scenes/training/training_encounter.gd")
const Layout = preload("res://scenes/training/training_layout.gd")

@export var encounter_scene: PackedScene = preload("res://scenes/training/training_encounter.tscn")

var encounter: Encounter
@onready var checkpoint: Marker3D = $Checkpoint
@onready var reset_rune: Marker3D = $ResetRune
@onready var layout: Layout = $Layout

func _ready():
	reset_encounter()
	layout.mark_stations(reset_rune, $Entrance, $WaterLane, encounter)

func contains(world_point: Vector3, margin := 0.0) -> bool:
	return layout.contains(world_point, margin)

func near_reset_rune(world_point: Vector3) -> bool:
	return reset_rune.global_position.distance_to(world_point) < 1.65

func reset_encounter():
	if is_instance_valid(encounter):
		remove_child(encounter)
		encounter.queue_free()
	encounter = encounter_scene.instantiate() as Encounter
	add_child(encounter)
