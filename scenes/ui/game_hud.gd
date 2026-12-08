extends CanvasLayer

signal training_travel_requested

const Mage = preload("res://scenes/player/player.gd")
const Slot = preload("res://scenes/ui/ability_slot.gd")
const SlotScene = preload("res://scenes/ui/ability_slot.tscn")
const ManaPool = preload("res://scenes/player/mana_pool.gd")
const Caster = preload("res://scenes/spells/spell_caster.gd")
const Loadout = preload("res://scenes/spells/ability_loadout.gd")
const Spellbook = preload("res://scenes/ui/spellbook.gd")
const Aim = preload("res://scenes/spells/spell_aim.gd")

@onready var root: Control = $Root
@onready var location_panel: PanelContainer = $Root/LocationPanel
@onready var dock: PanelContainer = %CombatDock
@onready var status: Label = %Area
@onready var obelisks: Label = %Obelisks
@onready var controls: Label = %Controls
@onready var effects: Label = %Effects
@onready var relics: Label = %Relics
@onready var interaction: Label = %Interaction
@onready var discovery: Label = %Discovery
@onready var health_value: Label = %HealthValue
@onready var mana_value: Label = %ManaValue
@onready var mana_regen: Label = %Regen
@onready var health_track: ProgressBar = %HealthTrack
@onready var mana_track: ProgressBar = %ManaTrack
@onready var abilities: GridContainer = %Abilities
@onready var spellbook: Spellbook = $Spellbook
@onready var book_button: Button = %BookButton
@onready var training_button: Button = %TrainingButton

var slots: Array[Slot] = []

func _ready():
	root.resized.connect(_fit_hud)
	get_window().size_changed.connect(_fit_hud)
	dock.resized.connect(_fit_hud)
	location_panel.resized.connect(_fit_hud)
	book_button.pressed.connect(spellbook.toggle)
	training_button.pressed.connect(training_travel_requested.emit)
	_fit_hud()

func bind_resources(player: Mage):
	player.vitals.health_changed.connect(_set_health)
	player.mana.mana_changed.connect(_set_mana.bind(player.mana))
	_set_health(player.vitals.health, player.vitals.max_health)
	_set_mana(player.mana.current, player.mana.max_mana, player.mana)

func bind_loadout(loadout: Loadout):
	for index in Loadout.ACTIONS.size() + 1:
		var slot := SlotScene.instantiate() as Slot
		abilities.add_child(slot)
		slots.append(slot)
	_refresh_slots(loadout)
	loadout.changed.connect(_refresh_slots.bind(loadout))
	spellbook.bind_loadout(loadout)
	_fit_hud()

func _refresh_slots(loadout: Loadout):
	slots[0].configure(loadout.basic_attack, Loadout.BASIC_KEY)
	for index in Loadout.ACTIONS.size():
		slots[index + 1].configure(loadout.spell_at(index), loadout.key_for(index))

func display(area: String, attuned: int, total_obelisks: int, player: Mage, caster: Caster, aim: Aim,
	training_summary := "", return_to_entry := false):
	status.text = area
	if training_summary.is_empty():
		obelisks.text = "Obelisks %d / %d" % [attuned, total_obelisks]
		controls.text = "WASD / arrows: Move  ·  E: Interact  ·  R: Return"
		training_button.text = "Spell Training"
		training_button.tooltip_text = "Travel to the spell training court"
	else:
		obelisks.text = training_summary
		controls.text = "T: Reset drill  ·  R: Return to exploration" if return_to_entry else "T: Reset drill  ·  R: Return to sanctum"
		training_button.text = "Return to Exploration" if return_to_entry else "Return to Sanctum"
		training_button.tooltip_text = "Return to where you entered training" if return_to_entry else "Travel to the central sanctum"
	var active_effects := player.vitals.effects.labels()
	if player.terrain_speed_multiplier() < 1.0:
		active_effects.append("Wading")
	effects.visible = not active_effects.is_empty()
	effects.text = "  ·  ".join(active_effects)

	var regen_label := ""
	if player.mana.current < player.mana.max_mana and player.mana.regeneration_rate > 0.0:
		if player.mana.regeneration_wait > 0.0:
			regen_label = "Regen in %.1fs" % (ceilf(player.mana.regeneration_wait * 10.0) / 10.0)
		else:
			regen_label = "+%s/s" % str(snappedf(player.mana.regeneration_rate, 0.1))
	mana_regen.text = regen_label

	for slot in slots:
		slot.display(caster, aim)

func display_exploration(prompt: String, notice: String, found: int, total: int, in_training: bool):
	relics.visible = not in_training and total > 0
	relics.text = "Relics %d / %d" % [found, total]
	interaction.visible = not in_training and not prompt.is_empty()
	interaction.text = prompt
	discovery.visible = not in_training and not notice.is_empty()
	discovery.text = notice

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
	var window_width := get_window().size.x
	var columns := 5
	if slots.size() == 6:
		columns = 6 if window_width >= 1090 else 3
	if window_width < 780:
		columns = 3
	if window_width < 410:
		columns = 2
	columns = mini(columns, maxi(1, slots.size()))
	if abilities.columns != columns:
		abilities.columns = columns
		var width := 24.0 + 184.0 * columns + 8.0 * (columns - 1)
		dock.offset_left = -width * 0.5
		dock.offset_right = width * 0.5
	dock.pivot_offset = Vector2(dock.size.x * 0.5, dock.size.y)
	# The world keeps its virtual viewport. Offset its downscaling for UI text.
	var pixels_per_unit := maxf(0.01, float(window_width) / root.size.x)
	var desired_scale := maxf(1.0, 1.0 / pixels_per_unit)
	var available_width := maxf(1.0, root.size.x - 26.0 / pixels_per_unit)
	dock.scale = Vector2.ONE * minf(desired_scale, available_width / dock.size.x)
	location_panel.scale = Vector2.ONE * minf(
		desired_scale, available_width / maxf(1.0, location_panel.size.x)
	)
