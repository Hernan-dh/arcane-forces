extends Node3D
## Named landmark. Child scenes and generated terrain use this same origin.

@export var area_title: String
@export var area_radius_squared := 0.0
@export var shelf_radii := Vector2.ZERO
@export var paved_radius := 0.0
@export var paving_offset := Vector2.ZERO
@export var inlay_height := 0.016
@export var inlay_size := 0.0
@export var inlay_color := Color.WHITE
@export var light_offset := Vector3(0, 1.65, 0)
@export var light_color := Color.WHITE
@export var light_energy := 0.0
@export var light_range := 5.1
