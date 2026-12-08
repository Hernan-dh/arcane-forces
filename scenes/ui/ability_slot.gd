extends PanelContainer

const Caster = preload("res://scenes/spells/spell_caster.gd")
const Spell = preload("res://scenes/spells/spell_definition.gd")
const Aim = preload("res://scenes/spells/spell_aim.gd")
const AbilityIcon = preload("res://scenes/ui/ability_icon.gd")

var spell: Spell
var _last_state := -1

@onready var icon: AbilityIcon = %Icon
@onready var title: Label = %SpellName
@onready var hotkey: Label = %Hotkey
@onready var cost_label: Label = %Cost
@onready var state_label: Label = %State
@onready var recharge: ProgressBar = %Recharge

func configure(definition: Spell):
	spell = definition
	title.text = spell.display_name
	hotkey.text = spell.shortcut
	icon.glyph = _glyph()
	icon.ink = spell.accent
	icon.queue_redraw()
	if spell.mana_cost == 0:
		cost_label.text = "No mana cost"
	else:
		cost_label.text = "%d mana/tick" % spell.mana_cost if spell.is_channeled() else "%d mana" % spell.mana_cost

func display(caster: Caster, aim: Aim):
	var state := caster.state_for(spell, aim)
	var label_color := Color("#a5e5bc")
	var message := "Ready"
	var progress := 0.0
	match state:
		Caster.State.CASTING, Caster.State.CHANNELING:
			label_color = spell.accent
			message = ("%s %.1fs" % [
				"Cast" if state == Caster.State.CASTING else "Channel", _rounded(caster.active_remaining())
			])
			progress = caster.active_progress()
		Caster.State.COOLDOWN:
			label_color = Color("#ffd294")
			var remaining := caster.cooldown_left(spell)
			message = "CD %.1fs" % _rounded(remaining)
			progress = remaining / maxf(spell.cooldown, 0.01)
		Caster.State.LOW_MANA:
			label_color = Color("#f7b19a")
			message = "Low mana"
		Caster.State.HEALTH_FULL:
			label_color = Color("#bbc1d0")
			message = "Health full"
		Caster.State.NO_TARGET:
			label_color = Color("#bbc1d0")
			message = "Aim at ground" if spell.area_at_cursor else "Aim at target"
			if spell.aim_mode == Spell.AimMode.DIRECTIONAL:
				message = "Aim to fire"
		Caster.State.OUT_OF_RANGE:
			label_color = Color("#f7b19a")
			message = "Out of range"
		Caster.State.BLOCKED:
			label_color = Color("#f7b19a")
			message = "Blocked"
		Caster.State.BUSY:
			label_color = Color("#bbc1d0")
			message = "Busy"
		Caster.State.UNAVAILABLE:
			label_color = Color("#bbc1d0")
			message = "Unavailable"
	if state != _last_state:
		_last_state = state
		var lit := state in [Caster.State.READY, Caster.State.CASTING, Caster.State.CHANNELING]
		icon.modulate.a = 1.0 if lit else 0.62
		title.modulate.a = 1.0 if lit else 0.78
		state_label.add_theme_color_override("font_color", label_color)
	state_label.text = message
	recharge.value = progress

func _glyph() -> AbilityIcon.Glyph:
	if spell.is_channeled():
		return AbilityIcon.Glyph.CHANNEL
	if spell.aim_mode == Spell.AimMode.DIRECTIONAL and spell.aim_at_cursor_point:
		return AbilityIcon.Glyph.COMET
	match spell.aim_mode:
		Spell.AimMode.TARGETED: return AbilityIcon.Glyph.TARGET
		Spell.AimMode.DIRECTIONAL: return AbilityIcon.Glyph.FROST
		Spell.AimMode.AREA: return AbilityIcon.Glyph.PULSE
	return AbilityIcon.Glyph.MEND

func _rounded(seconds: float) -> float:
	return ceilf(seconds * 10.0) / 10.0
