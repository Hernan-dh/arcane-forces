extends CanvasLayer

const Mage = preload("res://scenes/player/player.gd")
const Combat = preload("res://scenes/combat/pulse_combat.gd")
const Slot = preload("res://scenes/ui/ability_slot.gd")
const ManaPool = preload("res://scenes/player/mana_pool.gd")

@onready var root: Control = $Root
@onready var location_panel: PanelContainer = $Root/LocationPanel
@onready var dock: PanelContainer = %CombatDock
@onready var status: Label = %Area
@onready var obelisks: Label = %Obelisks
@onready var effects: Label = %Effects
@onready var health_value: Label = %HealthValue
@onready var mana_value: Label = %ManaValue
@onready var mana_regen: Label = %Regen
@onready var health_track: ProgressBar = %HealthTrack
@onready var mana_track: ProgressBar = %ManaTrack
@onready var slots: Array[Slot] = [%FrostBolt, %Pulse, %Mend]

func _ready():
	root.resized.connect(_fit_hud)
	get_window().size_changed.connect(_fit_hud)
	dock.resized.connect(_fit_hud)
	location_panel.resized.connect(_fit_hud)
	_fit_hud()

func bind_resources(player: Mage):
	player.vitals.health_changed.connect(_set_health)
	player.mana.mana_changed.connect(_set_mana.bind(player.mana))
	_set_health(player.vitals.health, player.vitals.max_health)
	_set_mana(player.mana.current, player.mana.max_mana, player.mana)

func display(area: String, attuned: int, total_obelisks: int, player: Mage, combat: Combat):
	status.text = area
	obelisks.text = "Obelisks %d / %d" % [attuned, total_obelisks]
	var active_effects := player.vitals.effects.labels()
	effects.visible = not active_effects.is_empty()
	effects.text = "  ·  ".join(active_effects)

	var regen_label := ""
	if player.mana.current < player.mana.max_mana and player.mana.regeneration_rate > 0.0:
		if player.mana.regeneration_wait > 0.0:
			regen_label = "Regen in %.1fs" % (ceilf(player.mana.regeneration_wait * 10.0) / 10.0)
		else:
			regen_label = "+%s/s" % str(snappedf(player.mana.regeneration_rate, 0.1))
	mana_regen.text = regen_label

	for i in slots.size():
		var spell := i as Combat.Spell
		slots[i].display(combat.mana_cost(spell), combat.cast_state(player, spell),
			combat.cooldown_left(spell), combat.cooldown_duration(spell))

func _set_health(current: int, maximum: int):
	health_track.max_value = maximum
	health_track.value = current
	health_value.text = "%d / %d" % [current, maximum]

func _set_mana(current: float, maximum: int, pool: ManaPool):
	mana_track.max_value = maximum
	mana_track.value = current
	mana_value.text = "%d / %d" % [pool.readable_amount(), maximum]

func _fit_hud():
	if dock.size.x <= 0.0 or root.size.x <= 0.0:
		return
	dock.pivot_offset = Vector2(dock.size.x * 0.5, dock.size.y)
	# The world keeps its virtual viewport. Offset its downscaling for UI text.
	var pixels_per_unit := maxf(0.01, float(get_window().size.x) / root.size.x)
	var desired_scale := maxf(1.0, 1.0 / pixels_per_unit)
	var available_width := maxf(1.0, root.size.x - 26.0 / pixels_per_unit)
	dock.scale = Vector2.ONE * minf(desired_scale, available_width / dock.size.x)
	location_panel.scale = Vector2.ONE * minf(
		desired_scale, available_width / maxf(1.0, location_panel.size.x)
	)
