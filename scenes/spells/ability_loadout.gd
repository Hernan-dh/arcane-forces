extends Node
## The catalog owns spell availability. Slot keys stay fixed when spells move.

signal changed

const Spell = preload("res://scenes/spells/spell_definition.gd")
const InputLabels = preload("res://scenes/ui/input_labels.gd")
const BASIC_ACTION := &"basic_attack"
const ACTIONS := [&"ability_slot_1", &"ability_slot_2", &"ability_slot_3", &"ability_slot_4", &"ability_slot_5"]

@export var basic_attack: Spell
@export var library: Array[Spell] = []
@export var default_slots: PackedStringArray
@export var save_path := "user://spellbook.cfg"

var _catalog: Dictionary[StringName, Spell] = {}
var _slots: Array[Spell] = []

func _ready():
	for spell in library:
		if spell != null and not spell.id.is_empty() and (basic_attack == null or spell.id != basic_attack.id):
			_catalog[spell.id] = spell
	_apply_ids(default_slots)
	if not save_path.is_empty():
		var config := ConfigFile.new()
		if config.load(save_path) == OK:
			var ids: Variant = config.get_value("abilities", "slots", null)
			if ids is PackedStringArray and ids.size() == ACTIONS.size():
				_apply_ids(ids)

func available_spells() -> Array[Spell]:
	return _catalog.values()

func spell_at(index: int) -> Spell:
	return _slots[index] if index >= 0 and index < _slots.size() else null

func slot_for(spell: Spell) -> int:
	return _slots.find(spell) if spell != null else -1

func key_for(index: int) -> String:
	var spell := spell_at(index)
	var key := InputLabels.for_action(ACTIONS[index]).to_upper()
	return "HOLD " + key if spell != null and spell.is_channeled() else key

func assign(index: int, id: StringName) -> bool:
	if index < 0 or index >= _slots.size():
		return false
	var spell: Spell = _catalog.get(id)
	if not id.is_empty() and spell == null:
		return false
	if _slots[index] == spell:
		return false
	var previous := slot_for(spell)
	if previous != -1:
		_slots[previous] = _slots[index]
	_slots[index] = spell
	_save()
	changed.emit()
	return true

func _apply_ids(ids: PackedStringArray):
	_slots.clear()
	_slots.resize(ACTIONS.size())
	for index in mini(ids.size(), ACTIONS.size()):
		var spell: Spell = _catalog.get(StringName(ids[index]))
		if spell != null and spell not in _slots:
			_slots[index] = spell

func _save():
	if save_path.is_empty():
		return
	var ids := PackedStringArray()
	for spell in _slots:
		ids.append(String(spell.id) if spell != null else "")
	var config := ConfigFile.new()
	config.set_value("abilities", "slots", ids)
	var result := config.save(save_path)
	if result != OK:
		push_warning("Could not save the spellbook loadout: %s" % error_string(result))
