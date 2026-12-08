extends RefCounted
## Resolved inputs passed to each effect. Effects may use only the fields they need.

const Combatant = preload("res://scenes/combat/combatant.gd")

var caster: Combatant
var target: Combatant
var origin: Vector3
var center: Vector3
var direction: Vector3
var radius: float
var accent: Color
var projectiles: Node3D
var visuals: Node3D
