extends RefCounted

static func box(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var n = MeshInstance3D.new()
	var mesh = BoxMesh.new()
	mesh.size = size
	n.mesh = mesh
	n.position = pos
	n.material_override = material
	parent.add_child(n)
	return n

static func cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, material: Material, sides := 16) -> MeshInstance3D:
	var n = MeshInstance3D.new()
	var mesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	n.mesh = mesh
	n.position = pos
	n.material_override = material
	parent.add_child(n)
	return n

static func gem(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var n = MeshInstance3D.new()
	var mesh = PrismMesh.new()
	mesh.size = Vector3.ONE
	n.mesh = mesh
	n.position = pos
	n.scale = size
	n.material_override = material
	parent.add_child(n)
	return n
