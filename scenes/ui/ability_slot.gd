extends PanelContainer

const Combat = preload("res://scenes/combat/pulse_combat.gd")
const AbilityIcon = preload("res://scenes/ui/ability_icon.gd")

@export var spell_name := "Frost Bolt"
@export var shortcut := "LMB"
@export var glyph := AbilityIcon.Glyph.FROST
@export var accent := Color("#8ddff5")

var _last_state := -1

@onready var icon: AbilityIcon = %Icon
@onready var title: Label = %SpellName
@onready var hotkey: Label = %Hotkey
@onready var cost_label: Label = %Cost
@onready var state_label: Label = %State
@onready var recharge: ProgressBar = %Recharge

func _ready():
	title.text = spell_name
	hotkey.text = shortcut
	icon.glyph = glyph
	icon.ink = accent
	icon.queue_redraw()

func display(cost: int, state: Combat.CastState, remaining: float, duration: float):
	cost_label.text = "%d mana" % cost
	var label_color := Color("#a5e5bc")
	var message := "Ready"
	match state:
		Combat.CastState.COOLDOWN:
			label_color = Color("#ffd294")
			message = "%.1fs" % (ceilf(remaining * 10.0) / 10.0)
		Combat.CastState.LOW_MANA:
			label_color = Color("#f7b19a")
			message = "Low mana"
		Combat.CastState.HEALTH_FULL:
			label_color = Color("#bbc1d0")
			message = "Health full"
		Combat.CastState.UNAVAILABLE:
			label_color = Color("#bbc1d0")
			message = "Unavailable"
	if state != _last_state:
		_last_state = state
		icon.modulate.a = 1.0 if state == Combat.CastState.READY else 0.62
		title.modulate.a = 1.0 if state == Combat.CastState.READY else 0.78
		state_label.add_theme_color_override("font_color", label_color)
	state_label.text = message
	recharge.value = clampf(remaining / duration, 0.0, 1.0) if duration > 0.0 else 0.0
