extends Resource
## Override apply() to add a reusable spell payload.

const Context = preload("res://scenes/spells/spell_context.gd")

func is_configured() -> bool:
	return true

func can_cast(_caster, _aim) -> bool:
	return true

func apply(_cast: Context):
	pass
