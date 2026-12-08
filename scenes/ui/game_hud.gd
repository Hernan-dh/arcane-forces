extends CanvasLayer

@onready var status: Label = $Status
@onready var combat_status: Label = $CombatStatus

func display_status(area: String, vitality: int, max_vitality: int, attuned: int, total_obelisks: int):
	status.text = "%s   |   Vitality: %d/%d   |   Obelisks: %d/%d" % [
		area, vitality, max_vitality, attuned, total_obelisks
	]

func display_combat(mend_time: float, effects: PackedStringArray):
	var info := "Mend %.1fs" % mend_time if mend_time > 0.0 else "Mend ready"
	if not effects.is_empty():
		info += "   |   " + "   |   ".join(effects)
	combat_status.text = info
