extends Resource
## A spell's school, targeting, pacing, and ordered payloads.

const Effect = preload("res://scenes/spells/spell_effect.gd")

enum AimMode { TARGETED, DIRECTIONAL, AREA, SELF }
enum TargetTeam { ENEMY, ALLY, ANY }
enum IconStyle { AUTO, LIGHTNING, SINGULARITY, LOTUS, SOLAR, ASHWING }

@export var id: StringName
@export var display_name: String
@export var school: StringName = &"Arcane"
@export_multiline var description: String
@export var accent := Color("#9cdcf6")
@export var icon_style := IconStyle.AUTO
@export var aim_mode := AimMode.SELF
@export var aim_at_cursor_point := false
@export var target_team := TargetTeam.ENEMY
@export var area_at_cursor := false
@export_range(0.1, 30.0, 0.1, "or_greater") var reach := 8.0
@export_range(0.1, 20.0, 0.1, "or_greater") var radius := 2.0
@export var requires_missing_health := false

@export_group("Timing")
@export_range(0, 100, 1, "or_greater") var mana_cost := 0
@export_range(0.0, 30.0, 0.05, "or_greater") var cooldown := 0.0
@export_range(0.0, 5.0, 0.05, "or_greater") var cast_time := 0.0
@export_range(0.0, 15.0, 0.05, "or_greater") var channel_duration := 0.0
@export_range(0.05, 8.0, 0.05, "or_greater") var channel_interval := 0.4
@export var interrupt_on_hit := true
@export var effects: Array[Effect] = []

func is_channeled() -> bool:
	return channel_duration > 0.0
