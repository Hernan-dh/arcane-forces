extends Node
## A rechargeable resource kept on the actor, independent of spell effects.

signal mana_changed(current: float, maximum: int)

const ROUNDING_TOLERANCE := 0.0001

@export_range(1, 500, 1, "or_greater") var max_mana := 100
@export_range(0.0, 100.0, 0.1, "or_greater") var regeneration_rate := 12.0
@export_range(0.0, 5.0, 0.05, "or_greater") var regeneration_delay := 0.85

var regeneration_wait := 0.0
@onready var current := float(max_mana)

func _ready():
	set_physics_process(false)

func can_spend(amount: int) -> bool:
	return amount >= 0 and current + ROUNDING_TOLERANCE >= amount

func spend(amount: int) -> bool:
	if not can_spend(amount):
		return false
	if amount > 0:
		current = maxf(0.0, current - amount)
		regeneration_wait = regeneration_delay
		set_physics_process(regeneration_rate > 0.0)
		mana_changed.emit(current, max_mana)
	return true

func refill():
	restore(float(max_mana), 0.0)

func restore(amount: float, wait: float):
	current = clampf(amount, 0.0, float(max_mana))
	regeneration_wait = maxf(wait, 0.0) if current < max_mana else 0.0
	set_physics_process(current < max_mana and regeneration_rate > 0.0)
	mana_changed.emit(current, max_mana)

func readable_amount() -> int:
	return floori(current + ROUNDING_TOLERANCE)

func _physics_process(delta: float):
	var remaining_step := maxf(0.0, delta - regeneration_wait)
	regeneration_wait = maxf(0.0, regeneration_wait - delta)
	if remaining_step == 0.0:
		return
	current = minf(float(max_mana), current + remaining_step * regeneration_rate)
	if current >= max_mana:
		set_physics_process(false)
	mana_changed.emit(current, max_mana)
