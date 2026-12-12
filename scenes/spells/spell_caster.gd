extends Node3D
## Runs one cast at a time. Call from the physics step so spell queries see the current world.

const Spell = preload("res://scenes/spells/spell_definition.gd")
const Aim = preload("res://scenes/spells/spell_aim.gd")
const Context = preload("res://scenes/spells/spell_context.gd")
const Combatant = preload("res://scenes/combat/combatant.gd")
const ManaPool = preload("res://scenes/player/mana_pool.gd")
const Queries = preload("res://scenes/combat/combat_queries.gd")
const Visuals = preload("res://scenes/spells/spell_visuals.gd")
const CastingAttachments = preload("res://scenes/spells/casting_attachments.gd")

signal cast_started(spell: Spell, aim: Aim)
signal payload_released(spell: Spell, direction: Vector3)
signal cast_finished

enum State { READY, CASTING, CHANNELING, COOLDOWN, BUSY, LOW_MANA, HEALTH_FULL, NO_TARGET, OUT_OF_RANGE, BLOCKED, UNAVAILABLE }

var active: Spell
var _caster: Combatant
var _mana: ManaPool
var _projectiles: Node3D
var _visuals: Node3D
var _attachments: CastingAttachments
var _cooldowns: Dictionary[StringName, float] = {}
var _locked_aim: Aim
var _expired_cooldowns: Array[StringName] = []
var _windup_left := 0.0
var _channel_elapsed := 0.0
var _next_tick := 0.0
var _channel_live := false
var _marker: MeshInstance3D
var _marker_material: StandardMaterial3D

func configure(actor: Combatant, mana: ManaPool, projectiles: Node3D, attachments: CastingAttachments = null):
	_caster = actor
	_mana = mana
	_attachments = attachments
	set_payload_parents(projectiles)
	_caster.hit_received.connect(_interrupt_on_hit)
	_marker = MeshInstance3D.new()
	_marker.name = "SpellMarker"
	_marker.mesh = Visuals.ring_mesh()
	_marker_material = Visuals.glow(Color.WHITE)
	_marker.material_override = _marker_material
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.hide()
	add_child(_marker)

func set_payload_parents(projectiles: Node3D, visuals: Node3D = null):
	_projectiles = projectiles
	_visuals = visuals if visuals != null else self

func reset_round():
	cancel()
	_cooldowns.clear()

func cooldown_snapshot() -> Dictionary[StringName, float]:
	return _cooldowns.duplicate()

func restore_cooldowns(saved: Dictionary[StringName, float]):
	cancel()
	_cooldowns = saved.duplicate()

func state_for(spell: Spell, aim: Aim) -> State:
	if active != null and active == spell:
		return State.CHANNELING if _channel_live else State.CASTING
	if spell.id.is_empty() or spell.effects.is_empty() or _caster.health <= 0 or _caster.effects.blocks_actions:
		return State.UNAVAILABLE
	for effect in spell.effects:
		if effect == null or not effect.is_configured():
			return State.UNAVAILABLE
	if cooldown_left(spell) > 0.0:
		return State.COOLDOWN
	if active != null:
		return State.BUSY
	if spell.requires_missing_health and _caster.health >= _caster.max_health:
		return State.HEALTH_FULL
	if not _mana.can_spend(spell.mana_cost):
		return State.LOW_MANA
	return _target_state(spell, aim, false)

func cooldown_left(spell: Spell) -> float:
	return _cooldowns.get(spell.id, 0.0)

func active_remaining() -> float:
	if active == null:
		return 0.0
	return maxf(0.0, active.channel_duration - _channel_elapsed) if _channel_live else _windup_left

func active_progress() -> float:
	if active == null:
		return 0.0
	var duration := active.channel_duration if _channel_live else active.cast_time
	return clampf(1.0 - active_remaining() / maxf(duration, 0.001), 0.0, 1.0)

func try_cast(spell: Spell, aim: Aim) -> State:
	var state := state_for(spell, aim)
	if state != State.READY:
		return state
	active = spell
	_locked_aim = Aim.new()
	_locked_aim.copy_from(aim)
	_windup_left = maxf(0.0, spell.cast_time)
	cast_started.emit(spell, _locked_aim)
	if _windup_left == 0.0:
		_release()
	_update_marker()
	return State.READY

func advance(delta: float):
	for id in _cooldowns:
		var remaining := _cooldowns[id] - delta
		if remaining <= 0.0:
			_expired_cooldowns.append(id)
		else:
			_cooldowns[id] = remaining
	for id in _expired_cooldowns:
		_cooldowns.erase(id)
	_expired_cooldowns.clear()
	if active == null:
		return

	if not _channel_live:
		var windup_step := minf(delta, _windup_left)
		_windup_left = maxf(0.0, _windup_left - windup_step)
		delta -= windup_step
		if _windup_left > 0.0:
			_update_marker()
			return
		_release()

	if _channel_live:
		var duration := active.channel_duration
		_channel_elapsed = minf(duration, _channel_elapsed + delta)
		while _next_tick <= _channel_elapsed + 0.00001 and _next_tick < duration - 0.00001:
			var interval := maxf(0.05, active.channel_interval)
			if not _fire_payload():
				cancel()
				return
			if active == null:
				return
			_next_tick += interval
		if _channel_elapsed >= duration:
			cancel()
	_update_marker()

func cancel():
	if active == null:
		return
	if _channel_live:
		_start_cooldown(active)
	_clear_cast()

func _release():
	var spell := active
	_channel_live = spell.is_channeled()
	if _channel_live:
		_channel_elapsed = 0.0
		_next_tick = maxf(0.05, spell.channel_interval)
	if not _fire_payload():
		_clear_cast()
		return
	if not spell.is_channeled():
		_start_cooldown(spell)
		if active == spell:
			_clear_cast()

func _fire_payload() -> bool:
	var spell := active
	if _caster.health <= 0 or _caster.effects.blocks_actions or _target_state(spell, _locked_aim, true) != State.READY:
		return false
	if spell.requires_missing_health and _caster.health >= _caster.max_health:
		return false
	var cast := Context.new()
	cast.caster = _caster
	cast.target = _locked_aim.target if spell.aim_mode == Spell.AimMode.TARGETED else _caster
	cast.origin = _caster.hit_center()
	cast.center = _locked_aim.ground if _uses_cursor_area(spell) else cast.target.body.global_position
	cast.direction = _locked_aim.direction
	if spell.aim_mode == Spell.AimMode.TARGETED:
		cast.aim_point = cast.target.hit_center()
	elif spell.aim_mode == Spell.AimMode.DIRECTIONAL:
		cast.aim_point = _directional_aim_point(spell, cast.origin)
	cast.direction = cast.direction_from(cast.origin)
	cast.radius = spell.radius
	cast.accent = spell.accent
	cast.projectiles = _projectiles
	cast.visuals = _visuals
	cast.attachments = _attachments
	if not _mana.spend(spell.mana_cost):
		return false
	var pose_direction := Vector3.ZERO
	if spell.aim_mode == Spell.AimMode.DIRECTIONAL or spell.aim_mode == Spell.AimMode.TARGETED:
		pose_direction = cast.direction
	elif _uses_cursor_area(spell):
		pose_direction = cast.center - _caster.body.global_position
	payload_released.emit(spell, pose_direction)
	for effect in spell.effects:
		effect.apply(cast)
	return true

func _directional_aim_point(spell: Spell, origin: Vector3) -> Vector3:
	if spell.aim_at_cursor_point:
		return _locked_aim.cursor_point
	# Flat directional spells converge on their original aim line at the pointer's distance.
	var heading := _locked_aim.direction.normalized()
	var distance := spell.reach
	if _locked_aim.has_cursor_point:
		distance = maxf(0.5, (_locked_aim.cursor_point - origin).dot(heading))
	return origin + heading * distance

func _target_state(spell: Spell, aim: Aim, live: bool) -> State:
	for effect in spell.effects:
		if not effect.can_cast(_caster, aim):
			return State.BLOCKED
	if spell.aim_mode == Spell.AimMode.TARGETED:
		var target := aim.target
		if not is_instance_valid(target) or target.health <= 0 or target.body.is_queued_for_deletion():
			return State.NO_TARGET
		var allied := target.team == _caster.team
		if (spell.target_team == Spell.TargetTeam.ENEMY and allied) or (
			spell.target_team == Spell.TargetTeam.ALLY and not allied
		):
			return State.NO_TARGET
		return _range_and_sight(spell, target.hit_center(), aim.target_visible, live)
	if _uses_cursor_area(spell):
		if not aim.has_ground:
			return State.NO_TARGET
		return _range_and_sight(spell, aim.ground + Vector3.UP * 0.7, aim.ground_visible, live)
	if spell.aim_mode == Spell.AimMode.DIRECTIONAL:
		if spell.aim_at_cursor_point:
			if not aim.has_cursor_point or aim.cursor_point.distance_squared_to(_caster.hit_center()) < 0.0001:
				return State.NO_TARGET
		elif aim.direction.is_zero_approx():
			return State.NO_TARGET
	return State.READY

func _range_and_sight(spell: Spell, point: Vector3, visible_when_sampled: bool, live: bool) -> State:
	var origin := _caster.hit_center()
	if origin.distance_to(point) > spell.reach:
		return State.OUT_OF_RANGE
	var clear := visible_when_sampled
	if live:
		clear = Queries.clear_between(get_world_3d().direct_space_state, origin, point, Aim.COVER)
	return State.READY if clear else State.BLOCKED

func _uses_cursor_area(spell: Spell) -> bool:
	return spell.aim_mode == Spell.AimMode.AREA and spell.area_at_cursor

func _start_cooldown(spell: Spell):
	if spell.cooldown > 0.0:
		_cooldowns[spell.id] = spell.cooldown

func _clear_cast():
	active = null
	_locked_aim = null
	_windup_left = 0.0
	_channel_live = false
	_marker.hide()
	cast_finished.emit()

func _interrupt_on_hit(_origin: Vector3):
	if active != null and active.interrupt_on_hit:
		cancel()

func _update_marker():
	if active == null:
		return
	var ground := _caster.body.global_position
	var radius := active.radius if active.aim_mode == Spell.AimMode.AREA else 0.58
	if _uses_cursor_area(active):
		ground = _locked_aim.ground
	elif active.aim_mode == Spell.AimMode.TARGETED:
		if not is_instance_valid(_locked_aim.target):
			_marker.hide()
			return
		ground = _locked_aim.target.body.global_position
	_marker.global_position = ground + Vector3.UP * 0.095
	_marker.scale = Vector3(radius, 1.0, radius)
	_marker_material.albedo_color = Color(active.accent, 0.57 + active_progress() * 0.35)
	_marker.show()
