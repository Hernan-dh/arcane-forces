extends RefCounted
## Resolved inputs passed to each effect. Effects may use only the fields they need.

const Combatant = preload("res://scenes/combat/combatant.gd")
const CastingAttachments = preload("res://scenes/spells/casting_attachments.gd")

var caster: Combatant
var target: Combatant
var origin: Vector3
var center: Vector3
var direction: Vector3
var aim_point: Variant
var radius: float
var accent: Color
var projectiles: Node3D
var visuals: Node3D
var attachments: CastingAttachments

func attachment(id: StringName) -> Marker3D:
	return attachments.marker(id) if is_instance_valid(attachments) else null

func direction_from(point: Vector3) -> Vector3:
	if aim_point is Vector3:
		var heading: Vector3 = aim_point - point
		if not heading.is_zero_approx():
			return heading.normalized()
	return direction
