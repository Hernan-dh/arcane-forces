extends Control

signal opened

const InputLabels = preload("res://scenes/ui/input_labels.gd")
const Loadout = preload("res://scenes/spells/ability_loadout.gd")
const Spell = preload("res://scenes/spells/spell_definition.gd")
const AbilityIcon = preload("res://scenes/ui/ability_icon.gd")

class SlotRow:
	var button: Button
	var clear: Button
	var icon: AbilityIcon
	var title: Label
	var key: Label

@onready var book: PanelContainer = %Book
@onready var scroll: ScrollContainer = %Scroll
@onready var columns: GridContainer = %Columns
@onready var catalogue: VBoxContainer = %Catalogue
@onready var active_slots: VBoxContainer = %ActiveSlots
@onready var fixed_attack: PanelContainer = %FixedAttack
@onready var feedback: Label = %Feedback
@onready var close_button: Button = %CloseBook

var _loadout: Loadout
var _selected: Spell
var _paused_before_open := false
var _cards: Dictionary[StringName, Button] = {}
var _equipped: Dictionary[StringName, Label] = {}
var _rows: Array[SlotRow] = []

func _ready():
	resized.connect(_fit)
	get_window().size_changed.connect(_fit)
	close_button.pressed.connect(close)
	close_button.text = "Close  [%s]" % InputLabels.for_action(&"spellbook")

func bind_loadout(loadout: Loadout):
	_loadout = loadout
	_build_catalogue()
	for index in Loadout.ACTIONS.size():
		_build_slot(index)
	_build_basic_attack()
	_loadout.changed.connect(_refresh)
	_refresh()
	_fit()

func _input(event: InputEvent):
	if event.is_echo():
		return
	if event.is_action_pressed("spellbook") or (visible and event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		toggle()

func toggle():
	if visible:
		close()
	elif _loadout != null:
		_paused_before_open = get_tree().paused
		get_tree().paused = true
		opened.emit()
		feedback.text = ""
		show()
		_fit()
		_refresh()
		if _selected != null:
			_cards[_selected.id].grab_focus()
		else:
			close_button.grab_focus()

func close():
	if visible:
		hide()
		get_tree().paused = _paused_before_open

func _exit_tree():
	if visible:
		get_tree().paused = _paused_before_open

func _fit():
	if size.x <= 0.0:
		return
	var pixels_per_unit := maxf(0.01, float(get_window().size.x) / size.x)
	var available := size - (Vector2(42, 36) / pixels_per_unit).min(size * 0.12)
	var ui_scale := minf(maxf(1.0, 1.0 / pixels_per_unit), minf(available.x / 294.0, available.y / 216.0))
	var bounds := available / maxf(ui_scale, 0.01)
	columns.columns = 2 if bounds.x >= 720.0 else 1
	book.scale = Vector2.ONE * ui_scale
	book.size = bounds.min(Vector2(965, 570))
	book.position = (size - book.size * ui_scale) * 0.5

func _build_catalogue():
	var schools: Dictionary[StringName, Array] = {}
	for spell in _loadout.available_spells():
		if not schools.has(spell.school):
			schools[spell.school] = []
		schools[spell.school].append(spell)
	var groups := PackedStringArray()
	for school in schools:
		groups.append(String(school))
	groups.sort()
	for school in groups:
		var heading := _label(school.to_upper(), &"BookSection")
		catalogue.add_child(heading)
		for spell: Spell in schools[StringName(school)]:
			_build_card(spell)

func _build_card(spell: Spell):
	var button := _button("", &"BookCard")
	button.name = String(spell.id)
	button.custom_minimum_size.y = 53.0
	button.toggle_mode = true
	button.tooltip_text = spell.description
	catalogue.add_child(button)
	var row := _button_contents(button)
	row.add_child(_icon(spell))
	var details := VBoxContainer.new()
	details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 1)
	row.add_child(details)
	var heading := HBoxContainer.new()
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details.add_child(heading)
	var title := _label(spell.display_name, &"SpellTitle", true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	var cost := "%d mana%s" % [spell.mana_cost, "/tick" if spell.is_channeled() else ""]
	heading.add_child(_label(cost, &"ManaCost"))
	var description := _label(spell.description, &"Small", true)
	details.add_child(description)
	var equipped := _label("", &"BookAssignment")
	equipped.custom_minimum_size.x = 66.0
	equipped.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(equipped)
	button.pressed.connect(_select.bind(spell))
	_cards[spell.id] = button
	_equipped[spell.id] = equipped

func _build_slot(index: int):
	var data := SlotRow.new()
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	active_slots.add_child(line)
	data.button = _button("", &"BookCard")
	data.button.name = "Slot%d" % (index + 1)
	data.button.custom_minimum_size.y = 47.0
	data.button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(data.button)
	var row := _button_contents(data.button)
	data.icon = _icon(null)
	row.add_child(data.icon)
	data.title = _label("", &"SpellTitle", true)
	data.title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(data.title)
	data.key = _key_label(row)
	data.clear = _button("×")
	data.clear.name = "Clear%d" % (index + 1)
	data.clear.tooltip_text = "Clear %s slot" % InputLabels.for_action(Loadout.ACTIONS[index])
	data.clear.custom_minimum_size.x = 35.0
	line.add_child(data.clear)
	data.button.pressed.connect(_assign.bind(index))
	data.clear.pressed.connect(_clear.bind(index))
	_rows.append(data)

func _build_basic_attack():
	var spell := _loadout.basic_attack
	if spell == null:
		fixed_attack.hide()
		return
	var row := HBoxContainer.new()
	fixed_attack.add_child(row)
	row.add_child(_icon(spell))
	var labels := VBoxContainer.new()
	labels.add_theme_constant_override("separation", 1)
	labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(labels)
	labels.add_child(_label("Fixed basic attack", &"Small"))
	labels.add_child(_label(spell.display_name, &"SpellTitle"))
	_key_label(row).text = InputLabels.for_action(Loadout.BASIC_ACTION)

func _select(spell: Spell):
	_selected = spell
	_refresh()
	feedback.text = "Choose a slot for %s." % spell.display_name
	if columns.columns == 1:
		scroll.ensure_control_visible(_rows[0].button)

func _assign(index: int):
	if _selected == null:
		feedback.text = "Select a spell from the book first."
		return
	var current := _loadout.spell_at(index)
	var previous := _loadout.slot_for(_selected)
	if _loadout.assign(index, _selected.id):
		feedback.text = "%s assigned to %s." % [_selected.display_name, InputLabels.for_action(Loadout.ACTIONS[index])]
		if previous != -1 and current != null:
			feedback.text = "%s and %s swapped slots." % [_selected.display_name, current.display_name]
	elif current == _selected:
		feedback.text = "%s is already assigned to %s." % [_selected.display_name, InputLabels.for_action(Loadout.ACTIONS[index])]

func _clear(index: int):
	if _loadout.assign(index, &""):
		feedback.text = "%s slot cleared." % InputLabels.for_action(Loadout.ACTIONS[index])

func _refresh():
	for spell in _loadout.available_spells():
		var position := _loadout.slot_for(spell)
		_equipped[spell.id].text = InputLabels.for_action(Loadout.ACTIONS[position]) if position >= 0 else ""
		_cards[spell.id].set_pressed_no_signal(spell == _selected)
	for index in _rows.size():
		var slot := _rows[index]
		var spell := _loadout.spell_at(index)
		slot.icon.set_spell(spell)
		slot.title.text = spell.display_name if spell != null else "Empty slot"
		slot.key.text = _loadout.key_for(index)
		slot.clear.disabled = spell == null

func _button(title: String, variation: StringName = &"BookButton") -> Button:
	var button := Button.new()
	button.text = title
	button.theme_type_variation = variation
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return button

func _button_contents(button: Button) -> HBoxContainer:
	var margins := MarginContainer.new()
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margins.add_theme_constant_override("margin_left", 9)
	margins.add_theme_constant_override("margin_right", 11)
	button.add_child(margins)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margins.add_child(row)
	return row

func _key_label(row: HBoxContainer) -> Label:
	var cap := PanelContainer.new()
	cap.theme_type_variation = &"KeyCap"
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(cap)
	var label := _label("", &"Binding")
	cap.add_child(label)
	return label

func _label(title: String, variation: StringName, truncate := false) -> Label:
	var label := Label.new()
	label.text = title
	label.theme_type_variation = variation
	if truncate:
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _icon(spell: Spell) -> AbilityIcon:
	var icon := AbilityIcon.new()
	icon.custom_minimum_size = Vector2(38, 40)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_spell(spell)
	return icon
