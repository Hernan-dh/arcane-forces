extends Node3D
## Faceted ash birds sweep along the passage and gather at the landing.

const Visuals = preload("res://scenes/spells/spell_visuals.gd")
var _birds: Array[Node3D] = []
var _start: Vector3
var _end: Vector3
var _age := 0.0

func scatter(start: Vector3, destination: Vector3):
	_start = start
	_end = destination
	var ash := Visuals.glow(Color("#34262c"))
	var ember := Visuals.glow(Color("#ffa04b"))
	ash.cull_mode = BaseMaterial3D.CULL_DISABLED
	ember.cull_mode = BaseMaterial3D.CULL_DISABLED
	for index in 18:
		var bird := Node3D.new()
		add_child(bird)
		for side in [-1.0, 1.0]:
			var wing := MeshInstance3D.new()
			var mesh_builder := SurfaceTool.new()
			mesh_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
			for point: Vector3 in [Vector3(0,0,0.13), Vector3(side*0.38,0.05,-0.12), Vector3(side*0.16,0,-0.2)]:
				mesh_builder.add_vertex(point)
			mesh_builder.generate_normals()
			wing.mesh = mesh_builder.commit()
			wing.material_override = ember if index % 4 == 0 else ash
			wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bird.add_child(wing)
		_birds.append(bird)
	Visuals.ring(self, start, 0.8, Color("#ff9c48"))
	Visuals.ring(self, destination, 0.95, Color("#ffc477"))

func _process(delta: float):
	_age += delta
	var progress := clampf(_age / 0.55, 0.0, 1.0)
	var heading := (_end - _start).normalized()
	var side := heading.cross(Vector3.UP)
	for index in _birds.size():
		var bird := _birds[index]
		var phase := index * 2.399
		var spread := sin(progress * PI) * (0.45 + (index % 4) * 0.17)
		bird.global_position = _start.lerp(_end, progress) + Vector3.UP * (0.65 + float(index % 5) * 0.23)
		bird.global_position += side * sin(phase) * spread + Vector3.UP * cos(phase) * spread
		bird.rotation.y = atan2(heading.x, heading.z)
		bird.scale = Vector3.ONE * (1.0 - pow(progress, 8.0))
		for wing_index in 2:
			bird.get_child(wing_index).rotation.z = sin(_age * 32.0 + phase) * 0.7 * (-1.0 if wing_index == 0 else 1.0)
	if _age >= 0.6:
		queue_free()
