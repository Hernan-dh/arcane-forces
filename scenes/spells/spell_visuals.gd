extends RefCounted

static func ring_mesh() -> TorusMesh:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.95
	ring.outer_radius = 1.0
	ring.rings = 48
	ring.ring_segments = 6
	return ring

static func glow(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	return material

static func ring(parent: Node3D, position: Vector3, radius: float, color: Color):
	var material := glow(Color(color, 0.86))
	var node := MeshInstance3D.new()
	node.mesh = ring_mesh()
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.scale = Vector3(0.24, 1.0, 0.24)
	parent.add_child(node)
	node.global_position = position + Vector3.UP * 0.12
	var wave := node.create_tween().set_parallel(true)
	wave.tween_property(node, "scale", Vector3(radius, 1.0, radius), 0.26)
	wave.tween_property(material, "albedo_color:a", 0.0, 0.26)
	wave.chain().tween_callback(node.queue_free)

static func tether(parent: Node3D, start: Vector3, end: Vector3, color: Color):
	var span := end - start
	if span.length_squared() < 0.001:
		return
	var mesh := CylinderMesh.new()
	mesh.height = span.length()
	mesh.top_radius = 0.035
	mesh.bottom_radius = 0.075
	mesh.radial_segments = 6
	var material := glow(Color(color, 0.92))
	var beam := MeshInstance3D.new()
	beam.mesh = mesh
	beam.material_override = material
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(beam)
	beam.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, span.normalized())), (start + end) * 0.5)
	var fade := beam.create_tween()
	fade.tween_property(material, "albedo_color:a", 0.0, 0.22)
	fade.tween_callback(beam.queue_free)
