extends CanvasLayer

@onready var status: Label = $Status

func display_status(area: String, vitality: int, attuned: int, total_obelisks: int):
	status.text = "%s   |   Vitality: %d   |   Obelisks: %d/%d" % [area, vitality, attuned, total_obelisks]
