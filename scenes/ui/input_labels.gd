extends RefCounted

static func for_action(action: StringName) -> String:
	var bindings := InputMap.action_get_events(action)
	if bindings.is_empty():
		return "Unbound"
	return for_event(bindings[0])

static func for_event(binding: InputEvent) -> String:
	if binding is InputEventKey:
		var key: Key = binding.get_keycode_with_modifiers()
		if binding.physical_keycode != 0:
			key = binding.get_physical_keycode_with_modifiers()
		return OS.get_keycode_string(key)
	if binding is InputEventMouseButton:
		match binding.button_index:
			MOUSE_BUTTON_LEFT:
				return "LMB"
			MOUSE_BUTTON_RIGHT:
				return "RMB"
			MOUSE_BUTTON_MIDDLE:
				return "MMB"
	return binding.as_text()
