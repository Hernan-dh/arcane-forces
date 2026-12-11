extends Node

signal changed

const Effect = preload("res://scenes/combat/status_effect.gd")

class ActiveEffect:
	var definition: Effect
	var time_left: float

var _active: Dictionary[StringName, ActiveEffect] = {}
var movement_multiplier := 1.0
var blocks_damage := false
var blocks_actions := false

func _ready():
	set_physics_process(not _active.is_empty())

func apply(effect: Effect):
	if effect == null or effect.key.is_empty() or effect.duration <= 0.0:
		return
	var active := ActiveEffect.new()
	active.definition = effect
	active.time_left = effect.duration
	_active[effect.key] = active
	set_physics_process(true)
	_update_modifiers()

func remaining(key: StringName) -> float:
	var active: ActiveEffect = _active.get(key)
	return active.time_left if active != null else 0.0

func labels() -> PackedStringArray:
	var result := PackedStringArray()
	for active in _active.values():
		if not active.definition.display_name.is_empty():
			result.append("%s %.1fs" % [active.definition.display_name, active.time_left])
	return result

func snapshot() -> Dictionary[StringName, ActiveEffect]:
	var result: Dictionary[StringName, ActiveEffect] = {}
	for key in _active:
		var copy := ActiveEffect.new()
		copy.definition = _active[key].definition
		copy.time_left = _active[key].time_left
		result[key] = copy
	return result

func restore(saved: Dictionary[StringName, ActiveEffect]):
	_active = saved
	set_physics_process(not _active.is_empty())
	_update_modifiers()

func clear():
	if _active.is_empty():
		return
	_active.clear()
	set_physics_process(false)
	_update_modifiers()

func _physics_process(delta: float):
	var expired := false
	for key in _active.keys():
		var active := _active[key]
		active.time_left -= delta
		if active.time_left <= 0.0:
			_active.erase(key)
			expired = true
	if expired:
		set_physics_process(not _active.is_empty())
		_update_modifiers()

func _update_modifiers():
	movement_multiplier = 1.0
	blocks_damage = false
	blocks_actions = false
	for active in _active.values():
		movement_multiplier *= active.definition.movement_multiplier
		blocks_damage = blocks_damage or active.definition.blocks_damage
		blocks_actions = blocks_actions or active.definition.blocks_actions
	changed.emit()
