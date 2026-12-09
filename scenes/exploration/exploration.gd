extends Node3D
## Owns exploration progress, proximity interactions, and the authored site puzzles.

const InputLabels = preload("res://scenes/ui/input_labels.gd")
const Mage = preload("res://scenes/player/player.gd")
const UsePoint = preload("res://scenes/exploration/use_point.gd")
const Passage = preload("res://scenes/exploration/passage_door.gd")
const Chest = preload("res://scenes/exploration/relic_chest.gd")
const Trial = preload("res://scenes/exploration/trial.gd")
const Console = preload("res://scenes/exploration/ruin_console.gd")
const Plate = preload("res://scenes/exploration/weight_plate.gd")
const Navigation = preload("res://physics/terrain_navigation.gd")
const Layers = preload("res://physics/layers.gd")
const Counterweight = preload("res://assets/ruins/metal_reliquary.tscn")
const Site = preload("res://scenes/environment/ruins_site.gd")

const HOLLOW := &"hollow_latch"
const ARCHIVE := &"archive_seal"
const LAKE := &"lake_weight"
const RUNE_ORDER := [&"Moon", &"Sun", &"Star"]

@export var save_path := "user://exploration.cfg"

var collected := 0
var notice := ""
var prompt := ""
var _last_use_prompt := ""
var _interaction_label: String
var _notice_left := 0.0
var _hero: Mage
var _flags: Dictionary[StringName, bool] = {}
var _doors: Array[Passage] = []
var _chests: Array[Chest] = []
var _trials: Array[Trial] = []
var _uses: Array[UsePoint] = []
var _sequence := 0
var _weight: RigidBody3D

@onready var _latch: Console = $RootChapel/Latch
@onready var _inscription: Console = $ArchiveVault/Inscription
@onready var _runes: Node3D = $ArchiveVault/Runes
@onready var _plate: Plate = $VeiledSanctuary/WeightPlate
@onready var _recall: Console = $VeiledSanctuary/CounterweightRecall
@onready var _weight_spawn: Marker3D = $VeiledSanctuary/WeightSpawn

func _ready():
	_interaction_label = InputLabels.for_action(&"interact")
	_load()
	for node in find_children("*", "", true, false):
		if node is Passage:
			_doors.append(node)
			if completed(node.requirement):
				node.open(true)
		elif node is Chest:
			_chests.append(node)
			node.use_point.used.connect(_claim.bind(node))
			if completed(node.id):
				collected += 1
				node.open(true)
		elif node is Trial:
			_trials.append(node)
			node.started.connect(_trial_started)
			node.completed.connect(_trial_completed)
			if completed(node.id):
				node.restore_won()
		elif node is UsePoint:
			_uses.append(node)
	_latch.use_point.prompt = "Examine the split stone"
	_latch.use_point.used.connect(_release_latch)
	_latch.use_point.enabled = not completed(HOLLOW)
	_latch.set_lit(completed(HOLLOW))
	_inscription.use_point.prompt = "Read the archive inscription"
	_inscription.use_point.used.connect(_read_inscription)
	for rune: Console in _runes.get_children():
		rune.use_point.prompt = "Tune the %s seal" % rune.glyph
		rune.use_point.used.connect(_tune.bind(rune))
		rune.use_point.enabled = not completed(ARCHIVE)
		rune.set_lit(completed(ARCHIVE))
	_recall.use_point.prompt = "Inspect the counterweight mechanism"
	_recall.use_point.used.connect(_inspect_counterweight)
	_recall.use_point.enabled = not completed(LAKE)
	_plate.set_lit(completed(LAKE))
	_update_chest_prompts()
	if not completed(LAKE):
		_reset_counterweight()

func configure(hero: Mage):
	if _hero == hero:
		return
	_hero = hero
	for chest in _chests:
		if chest.claimed:
			_grant(chest)

func gate_shapes() -> Array[CollisionShape3D]:
	var shapes: Array[CollisionShape3D] = []
	for door in _doors:
		shapes.append(door.barrier)
	return shapes

func sites() -> Array[Site]:
	var result: Array[Site] = []
	for child in get_children():
		if child is Site:
			result.append(child)
	return result

func treasure_total() -> int:
	return _chests.size()

func completed(id: StringName) -> bool:
	return _flags.has(id)

func advance(delta: float, projectiles: Node3D, navigation: Navigation):
	_notice_left = maxf(0.0, _notice_left - delta)
	if _notice_left == 0.0:
		notice = ""
	if not completed(LAKE) and is_instance_valid(_weight) and _plate.test_weight(_weight, delta):
		_plate.set_lit(true)
		_recall.use_point.enabled = false
		_unlock(LAKE, "The counterweight opens the Veiled Sanctuary.")
	for trial in _trials:
		trial.advance(_hero.vitals, delta, projectiles, navigation)
	var point := _nearest_point()
	if point != null:
		if point.prompt != _last_use_prompt:
			_last_use_prompt = point.prompt
			prompt = "%s · %s" % [_interaction_label, point.prompt]
	else:
		_last_use_prompt = ""
		prompt = ""
		for trial in _trials:
			if trial.remaining > 0 and trial.global_position.distance_to(_hero.global_position) < 13.0:
				prompt = "%s · %d remaining" % [trial.title, trial.remaining]
				break

func interact() -> bool:
	var point := _nearest_point()
	if point == null:
		return false
	point.used.emit()
	return true

func abandon_trials():
	for trial in _trials:
		trial.abandon()

func _nearest_point() -> UsePoint:
	if _hero == null:
		return null
	var nearest: UsePoint
	var best := INF
	var start := _hero.vitals.hit_center()
	for point in _uses:
		if not point.enabled:
			continue
		var distance := start.distance_squared_to(point.global_position)
		if distance > point.reach * point.reach or distance >= best:
			continue
		var ray := PhysicsRayQueryParameters3D.create(start, point.global_position, Layers.WORLD)
		var body := point.get_parent() as StaticBody3D
		if body != null:
			ray.exclude = [body.get_rid()]
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			best = distance
			nearest = point
	return nearest

func _release_latch():
	_latch.use_point.enabled = false
	_latch.set_lit(true)
	_unlock(HOLLOW, "A latch behind the moss reveals the Root Chapel.")

func _read_inscription():
	if completed(ARCHIVE):
		_announce("The archive seals are in harmony.")
	else:
		_announce("The inscription names Moon first, then Sun, then Star.")

func _tune(rune: Console):
	if completed(ARCHIVE):
		return
	if StringName(rune.glyph) != RUNE_ORDER[_sequence]:
		_sequence = 0
		for other: Console in _runes.get_children():
			other.set_lit(false)
		_announce("The seals fade. The inscription holds their order.")
		return
	rune.set_lit(true)
	_sequence += 1
	if _sequence == RUNE_ORDER.size():
		for other: Console in _runes.get_children():
			other.use_point.enabled = false
		_unlock(ARCHIVE, "The archive vault opens.")
	else:
		_announce("%s seal attuned · %d / %d" % [rune.glyph, _sequence, RUNE_ORDER.size()])

func _inspect_counterweight():
	_reset_counterweight()
	_announce("Push the bronze weight onto the round plate. Use this console to recall it.")

func _reset_counterweight():
	if is_instance_valid(_weight):
		_weight.get_parent().remove_child(_weight)
		_weight.queue_free()
	_weight = Counterweight.instantiate() as RigidBody3D
	_weight.name = "Counterweight"
	_weight.mass = 5.5
	_weight.position = _weight_spawn.get_parent().to_local(_weight_spawn.global_position)
	_weight_spawn.get_parent().add_child(_weight, true)

func _trial_started(trial: Trial):
	_announce("%s · Defeat the guardians." % trial.title)

func _trial_completed(trial: Trial):
	_unlock(trial.id, "%s complete. The chest is unlocked." % trial.title)

func _claim(chest: Chest):
	if chest.claimed:
		return
	if not chest.requirement.is_empty() and not completed(chest.requirement):
		_announce("The chest is sealed until the local challenge is complete.")
		return
	chest.open()
	_grant(chest)
	collected += 1
	var reward := "+%d max health" % chest.health_bonus if chest.health_bonus > 0 else "+%d max mana" % chest.mana_bonus
	_unlock(chest.id, "%s recovered · %s" % [chest.relic_name, reward])

func _grant(chest: Chest):
	if chest.health_bonus > 0:
		_hero.vitals.max_health += chest.health_bonus
		_hero.vitals.heal(chest.health_bonus)
	if chest.mana_bonus > 0:
		_hero.mana.max_mana += chest.mana_bonus
		_hero.mana.refill()

func _unlock(id: StringName, message: String):
	if completed(id):
		return
	_flags[id] = true
	for door in _doors:
		if door.requirement == id:
			door.open()
	_update_chest_prompts()
	_announce(message)
	_save()

func _update_chest_prompts():
	for chest in _chests:
		var locked := not chest.requirement.is_empty() and not completed(chest.requirement)
		chest.use_point.prompt = "Inspect sealed chest" if locked else "Open treasure chest"

func _announce(message: String):
	notice = message
	_notice_left = 5.5

func _load():
	if save_path.is_empty():
		return
	var config := ConfigFile.new()
	if config.load(save_path) != OK:
		return
	var flags: Variant = config.get_value("exploration", "discoveries", null)
	if flags is PackedStringArray:
		for flag: String in flags:
			_flags[StringName(flag)] = true

func _save():
	if save_path.is_empty():
		return
	var flags := PackedStringArray()
	for flag in _flags:
		flags.append(String(flag))
	var config := ConfigFile.new()
	config.set_value("exploration", "discoveries", flags)
	var error := config.save(save_path)
	if error != OK:
		push_warning("Could not save exploration progress: " + error_string(error))
