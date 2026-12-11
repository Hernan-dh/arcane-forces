extends Resource
## A timed modifier. Effects with the same key refresh instead of stacking.

@export var key: StringName
@export var display_name: String
@export_range(0.05, 60.0, 0.05, "or_greater") var duration := 2.0
@export_range(0.0, 3.0, 0.05, "or_greater") var movement_multiplier := 1.0
@export var blocks_damage := false
@export var blocks_actions := false
