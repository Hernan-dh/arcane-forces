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

func contains(world_point: Vector3, margin := 0.0) -> bool:
	var point := to_local(world_point)
	return absf(point.x) <= Layout.HALF_WIDTH + margin and point.z >= Layout.FRONT - margin and point.z <= Layout.REAR + margin

func near_reset_rune(world_point: Vector3) -> bool:
	return reset_rune.global_position.distance_to(world_point) < 1.65

func reset_encounter():
	if is_instance_valid(encounter):
		remove_child(encounter)
		encounter.queue_free()
	encounter = encounter_scene.instantiate() as Encounter
	add_child(encounter)
