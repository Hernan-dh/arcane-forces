extends StaticBody3D
## The owner grants the reward. This scene owns the chest silhouette and lid animation.

const Geometry = preload("res://assets/ruins/geometry.gd")
const Meshes = preload("res://assets/ruins/stylized_meshes.gd")
const Bronze = preload("res://assets/materials/gold.tres")
const Dark = preload("res://assets/materials/dark.tres")
const Crystal = preload("res://assets/ruins/crystal.tres")
const Violet = preload("res://assets/materials/crystal_violet.tres")
const Aqua = preload("res://assets/materials/crystal_aqua.tres")

@export var id: StringName
@export var requirement: StringName
@export var relic_name := "Ruin relic"
@export var health_bonus := 0
@export var mana_bonus := 0

var claimed := false
var _relic: MeshInstance3D
@onready var lid: Node3D = $Lid
@onready var use_point = $UsePoint
@onready var gleam: OmniLight3D = $Gleam

func _ready():
	var oak := StandardMaterial3D.new()
	oak.albedo_color = Color("#76503a")
	oak.roughness = 0.91
	var wood := Meshes.flagstone(0.11)
	_panel(self, wood, oak, Vector3(0, 0.23, 0), Vector3(1.01, 0.45, 0.66))
	_panel(self, wood, Dark, Vector3(0, 0.088, 0), Vector3(1.10, 0.16, 0.73))
	Geometry.box(self, Vector3(0, 0.37, 0), Vector3(1.08, 0.078, 0.72), Bronze)
	for side: float in [-1.0, 1.0]:
		Geometry.box(self, Vector3(side * 0.39, 0.22, 0.334), Vector3(0.09, 0.32, 0.047), Bronze)
		Geometry.box(self, Vector3(side * 0.39, 0.22, -0.334), Vector3(0.09, 0.32, 0.047), Bronze)
	for step in range(5):
		var center := Vector3(0, 0.055 + sin(step * PI / 4.0) * 0.105, 0.05 + step * 0.145)
		_panel(lid, wood, oak, center, Vector3(1.04, 0.17, 0.167))
		for side: float in [-1.0, 1.0]:
			_panel(lid, wood, Bronze, center + Vector3(side * 0.38, 0.067, 0), Vector3(0.094, 0.075, 0.162))
	var clasp := Geometry.box(lid, Vector3(0, 0.015, 0.682), Vector3(0.19, 0.24, 0.075), Bronze)
	clasp.rotation.z = 0.045
	Geometry.cylinder(lid, Vector3(0, 0.013, 0.723), 0.027, 0.015, Dark, 8).rotation.x = PI / 2.0
	_relic = MeshInstance3D.new()
	_relic.mesh = Crystal
	_relic.material_override = Violet if mana_bonus > 0 else Aqua
	_relic.position = Vector3(0.02, 0.464, 0)
	_relic.rotation.z = -0.42
	_relic.scale = Vector3(0.24, 0.32, 0.22)
	# The relic leaves with the player; the opened chest remains in the world.
	add_child(_relic)
	_relic.hide()
	gleam.light_color = Color("#d3a4ff") if mana_bonus > 0 else Color("#9ee1ec")
	gleam.hide()

func open(immediate := false):
	if claimed:
		return
	claimed = true
	use_point.enabled = false
	if immediate:
		lid.rotation.x = -1.62
		return
	gleam.show()
	_relic.show()
	var reveal := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	reveal.tween_property(lid, "rotation:x", -1.62, 0.53)
	reveal.parallel().tween_property(gleam, "light_energy", 0.0, 1.18)
	reveal.parallel().tween_property(_relic, "position:y", 1.11, 0.85)
	reveal.parallel().tween_property(_relic, "rotation:y", TAU, 0.93)
	reveal.tween_property(_relic, "scale", Vector3.ZERO, 0.20)
	reveal.tween_callback(_relic.hide)
	reveal.tween_callback(gleam.hide)

func _panel(parent: Node3D, mesh: Mesh, material: Material, point: Vector3, span: Vector3):
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = point
	node.scale = span
	parent.add_child(node)
