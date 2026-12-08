extends Node3D

const Meshes = preload("res://scenes/player/mage_meshes.gd")
const Cloth = preload("res://assets/shaders/mage_cloak.gdshader")
const Crystal = preload("res://assets/ruins/crystal.tres")
const CrystalMaterial = preload("res://assets/materials/crystal_aqua.tres")

const HIP_HEIGHT := 0.881
const HIP_WIDTH := 0.131
const THIGH := 0.384
const SHIN := 0.380
const ANKLE_HEIGHT := 0.132
const UPPER_ARM := 0.268
const FOREARM := 0.235
const GOLD := Color("#ce8842")

var seams := _material(Color("#562539"))
var linen := _material(Color("#c5a080"))
var lining := _material(Color("#ac7953"))
var leather := _material(Color("#5e3d34"))
var dark_leather := _material(Color("#433038"))
var trousers := _material(Color("#383546"))
var gold := _material(GOLD, 0.46)
var cloak := ShaderMaterial.new()
var stride_phase := 0.0
var idle_phase := 0.0
var stride := 0.0
var travel := Vector3.BACK

@onready var body: Node3D = $Body
@onready var left_hip: Node3D = $LegLeft
@onready var right_hip: Node3D = $LegRight
@onready var free_arm: Node3D = $Body/FreeArm
@onready var staff_arm: Node3D = $Body/StaffArm
@onready var staff_elbow: Node3D = $Body/StaffArm/Elbow
@onready var staff: Node3D = $Body/StaffArm/Elbow/Hand/Staff
@onready var focus: MeshInstance3D = $Body/StaffArm/Elbow/Hand/Staff/Focus

func _ready():
	_build_torso()
	_build_cloak()
	_build_hood()
	_build_limbs()
	_build_staff()
	reset_pose()

func advance(displacement: Vector3, delta: float):
	displacement.y = 0.0
	var distance := displacement.length()
	if distance > 0.0005:
		travel = travel.lerp(displacement / distance, 1.0 - exp(-16.0 * delta)).normalized()
	stride_phase = fmod(stride_phase + distance * 3.15, TAU)
	idle_phase = fmod(idle_phase + delta * 2.2, TAU)
	var effort := clampf(distance / (maxf(delta, 0.001) * 3.7), 0.0, 1.0)
	stride = lerpf(stride, effort, 1.0 - exp(-15.0 * delta))
	_pose()
	focus.rotate_y(delta * 0.85)

func reset_pose():
	stride_phase = 0.0
	stride = 0.0
	travel = Vector3.BACK
	_pose()

func _pose():
	var sway := sin(stride_phase) * stride
	body.position.y = sin(idle_phase) * 0.007 - stride * (0.021 + 0.013 * cos(stride_phase * 2.0))
	_pose_leg(left_hip, -1.0, stride_phase)
	_pose_leg(right_hip, 1.0, stride_phase + PI)
	free_arm.rotation.x = 0.08 + sway * travel.z * 0.35
	free_arm.rotation.z = -0.14 - absf(sway * travel.x) * 0.14
	staff_arm.rotation.x = -0.12 - sway * travel.z * 0.12
	staff_arm.rotation.z = 0.25 + sway * travel.x * 0.08
	# Counter-rotate at the wrist so the shaft stays upright while the arm swings.
	staff.basis = (staff_arm.basis * staff_elbow.basis).inverse() * Basis.from_euler(Vector3(-0.075, 0.0, -0.12))
	cloak.set_shader_parameter("sway", sway * 0.045 - travel.x * stride * 0.038)
	cloak.set_shader_parameter("trail", stride * (0.055 + maxf(travel.z, 0.0) * 0.10))

func _pose_leg(hip: Node3D, side: float, phase: float):
	var knee_joint := hip.get_node("Knee") as Node3D
	var foot := knee_joint.get_node("Foot") as Node3D
	hip.position = Vector3(side * HIP_WIDTH, HIP_HEIGHT + body.position.y, 0)
	var step_axis := Vector3(travel.x * 0.66, 0, travel.z)
	var ankle := Vector3(side * (HIP_WIDTH + 0.027), ANKLE_HEIGHT, 0.036)
	ankle += step_axis * (cos(phase) * 0.251 * stride)
	ankle.y += maxf(-sin(phase), 0) * 0.115 * stride
	var offset := ankle - hip.position
	var length := minf(offset.length(), THIGH + SHIN - 0.002)
	var axis := offset.normalized()
	var bend := (Vector3.BACK - axis * axis.z).normalized()
	var along := (THIGH * THIGH - SHIN * SHIN + length * length) / (2.0 * length)
	var knee := axis * along + bend * sqrt(maxf(0.0, THIGH * THIGH - along * along))
	var shin := Basis(Quaternion(Vector3.DOWN, (axis * length - knee).normalized()))
	hip.basis = Basis(Quaternion(Vector3.DOWN, knee.normalized()))
	knee_joint.basis = hip.basis.inverse() * shin
	foot.basis = shin.inverse() * Basis(Vector3.UP, side * 0.10)

func _build_torso():
	_loft(body, "FittedTunic", [
		Vector4(0.77, 0.003, 0.003, 0.005), Vector4(0.78, 0.202, 0.141, 0.005),
		Vector4(0.86, 0.211, 0.154, 0.005), Vector4(0.98, 0.177, 0.131, 0),
		Vector4(1.09, 0.187, 0.134, 0), Vector4(1.23, 0.222, 0.166, 0.004),
		Vector4(1.35, 0.259, 0.165, 0), Vector4(1.44, 0.259, 0.141, -0.006),
		Vector4(1.51, 0.213, 0.118, -0.009), Vector4(1.548, 0.121, 0.092, 0),
		Vector4(1.55, 0.003, 0.003, 0),
	], leather)
	var rows: Array[PackedVector3Array] = []
	for band: Vector3 in [
		Vector3(0.786, 0.131, 0.152), Vector3(0.88, 0.121, 0.165), Vector3(0.975, 0.073, 0.144),
		Vector3(1.085, 0.090, 0.149), Vector3(1.22, 0.114, 0.177),
		Vector3(1.37, 0.144, 0.170), Vector3(1.492, 0.107, 0.124),
	]:
		rows.append(PackedVector3Array([
			Vector3(-band.y, band.x, band.z - 0.021), Vector3(0, band.x, band.z + 0.011),
			Vector3(band.y, band.x, band.z - 0.021),
		]))
	_piece(body, "LinenPanel", Meshes.surface(rows), linen)
	_loft(body, "FittedBelt", [
		Vector4(0.938, 0.199, 0.147, 0), Vector4(0.949, 0.202, 0.153, 0),
		Vector4(1.025, 0.191, 0.149, 0), Vector4(1.037, 0.182, 0.142, 0),
	], dark_leather)
	_oval(body, "BuckleBack", Vector3(0, 0.989, 0.162), Vector3(0.131, 0.100, 0.041), leather)
	var buckle := PackedVector3Array([
		Vector3(-0.065, 1.019, 0.188), Vector3(-0.053, 1.033, 0.189),
		Vector3(0.051, 1.033, 0.189), Vector3(0.066, 1.018, 0.188),
		Vector3(0.066, 0.958, 0.188), Vector3(0.05, 0.944, 0.189),
		Vector3(-0.05, 0.944, 0.189), Vector3(-0.066, 0.958, 0.188),
	])
	_piece(body, "BrassBuckle", Meshes.binding(buckle, PackedVector2Array([Vector2(0.009, 0.009)]), true), gold)
	_oval(body, "BuckleTongue", Vector3(0.016, 0.989, 0.198), Vector3(0.057, 0.013, 0.013), gold)
	var pouch := _oval(body, "Satchel", Vector3(-0.154, 0.868, 0.132), Vector3(0.169, 0.198, 0.110), dark_leather)
	pouch.rotation.z = -0.17
	_oval(body, "SatchelFlap", Vector3(-0.159, 0.900, 0.176), Vector3(0.157, 0.093, 0.041), leather)
	_oval(body, "SatchelStud", Vector3(-0.162, 0.873, 0.202), Vector3(0.025, 0.027, 0.012), gold)

func _build_cloak():
	cloak.shader = Cloth
	var mantle := ShaderMaterial.new()
	mantle.shader = Cloth
	mantle.set_shader_parameter("garment", 1)
	mantle.set_shader_parameter("cloth_color", Color("#972e43"))
	# Height, width, depth, and rearward shift for each draped section.
	var cape_sections: Array[Vector4] = [
		Vector4(1.539, 0.132, 0.110, -0.027), Vector4(1.372, 0.323, 0.184, -0.047),
		Vector4(1.146, 0.347, 0.213, -0.094), Vector4(0.940, 0.362, 0.243, -0.116),
		Vector4(0.714, 0.395, 0.269, -0.132), Vector4(0.512, 0.428, 0.295, -0.152),
	]
	_piece(body, "Cloak", _draped_surface(cape_sections, 0.66, 1.20, 0.123, 0.034), cloak)
	var mantle_sections: Array[Vector4] = [
		Vector4(1.564, 0.137, 0.123, -0.013), Vector4(1.498, 0.221, 0.149, -0.020),
		Vector4(1.444, 0.297, 0.187, -0.032), Vector4(1.352, 0.347, 0.226, -0.044),
	]
	_piece(body, "ShoulderMantle", _draped_surface(mantle_sections, 0.22, 0.55, 0.032, 0.012), mantle)
	for side in [-1.0, 1.0]:
		_oval(body, "CloakClasp", Vector3(side * 0.099, 1.435, 0.156), Vector3(0.047, 0.046, 0.027), gold)
		_oval(body, "ClaspInset", Vector3(side * 0.099, 1.435, 0.170), Vector3(0.021, 0.022, 0.008), seams)

func _draped_surface(sections: Array[Vector4], start_open: float, hem_open: float, rise: float, folds: float) -> ArrayMesh:
	var rows: Array[PackedVector3Array] = []
	for row_index in sections.size():
		var row := PackedVector3Array()
		var section := sections[row_index]
		var drape := float(row_index) / (sections.size() - 1)
		var opening := lerpf(start_open, hem_open, drape)
		for sample in range(Meshes.SIDES + 1):
			var u := float(sample) / Meshes.SIDES
			var angle := lerpf(opening, TAU - opening, u)
			var ripple := sin(u * TAU * 6.0 + drape) * folds * drape
			var hem := rise * pow(absf(u - 0.5) * 2.0, 1.65) * pow(drape, 3.0)
			row.append(Vector3(
				sin(angle) * (section.y + ripple),
				section.x + hem + cos(u * TAU * 5.0) * folds * drape * drape * 0.37,
				section.w + cos(angle) * (section.z + ripple)
			))
		rows.append(row)
	return Meshes.surface(rows, false, true)

func _build_hood():
	var opening := PackedVector3Array()
	for i in Meshes.SIDES:
		var angle := TAU * i / Meshes.SIDES
		var brow := cos(angle)
		var width := sin(angle)
		opening.append(Vector3(
			0.180 * width * (1.0 - maxf(brow, 0) * 0.39),
			1.781 + brow * 0.167,
			0.186 + absf(width) * 0.039 - maxf(brow, 0) * 0.020
		))
	var shell: Array[PackedVector3Array] = []
	var recess: Array[PackedVector3Array] = []
	# Cross-sections run from the hood opening to the bend in its pointed tail.
	shell.append(_hood_ring(opening, Vector3(0, 1.781, 0.006), Vector2(1.015, 1.025), 1.0))
	shell.append(_hood_ring(opening, Vector3(0, 1.806, -0.054), Vector2(1.27, 1.14), 0.82))
	shell.append(_hood_ring(opening, Vector3(-0.011, 1.818, -0.069), Vector2(1.34, 1.23), 0.36))
	shell.append(_hood_ring(opening, Vector3(-0.016, 1.817, -0.169), Vector2(1.13, 1.10), 0.10))
	shell.append(_hood_ring(opening, Vector3(0.023, 1.823, -0.233), Vector2(0.72, 0.75), 0.0))
	shell.append(_hood_ring(opening, Vector3(0.048, 1.830, -0.276), Vector2(0.39, 0.43), 0.0))
	shell.append(_hood_ring(opening, Vector3(0.082, 1.792, -0.305), Vector2(0.15, 0.19), 0.0))
	shell.append(_hood_ring(opening, Vector3(0.092, 1.766, -0.315), Vector2(0.012, 0.013), 0.0))
	var hood := ShaderMaterial.new()
	hood.shader = Cloth
	hood.set_shader_parameter("garment", 2)
	hood.set_shader_parameter("cloth_color", Color("#801f35"))
	_piece(body, "SculptedHood", Meshes.surface(shell, true), hood)
	_loft(body, "HoodCollar", [
		Vector4(1.552, 0.108, 0.103, -0.029), Vector4(1.588, 0.125, 0.113, -0.035),
		Vector4(1.640, 0.122, 0.114, -0.042), Vector4(1.701, 0.136, 0.119, -0.034),
		Vector4(1.742, 0.101, 0.087, -0.021),
	], seams)
	recess.append(_hood_ring(opening, Vector3(0, 1.781, 0.006), Vector2.ONE, 1.0))
	recess.append(_hood_ring(opening, Vector3(0, 1.776, -0.027), Vector2(0.89, 0.93), 1.0))
	_piece(body, "HoodLining", Meshes.surface(recess, true), seams)
	recess[0] = recess[1]
	recess[1] = _hood_ring(opening, Vector3(0, 1.773, 0.103), Vector2(0.012, 0.014), 0.0)
	var shadow := _material(Color("#160f21"))
	shadow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_piece(body, "ShadowedFace", Meshes.surface(recess, true, true), shadow)
	_piece(body, "HoodBinding", Meshes.binding(opening, PackedVector2Array([Vector2(0.013, 0.012)]), true), gold)
	var glow := _material(Color("#ffd447"))
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.emission_enabled = true
	glow.emission = Color("#ffad24")
	glow.emission_energy_multiplier = 0.33
	for side in [-1.0, 1.0]:
		var eye := _oval(body, "LanternEye", Vector3(side * 0.059, 1.784, 0.166),
			Vector3(0.037, 0.069, 0.025), glow)
		eye.rotation.z = side * -0.09
	var scarf := _loft(body, "WrappedScarf", [
		Vector4(1.466, 0.116, 0.104, 0.030), Vector4(1.491, 0.146, 0.130, 0.028),
		Vector4(1.515, 0.167, 0.153, 0.032), Vector4(1.546, 0.173, 0.154, 0.018),
		Vector4(1.578, 0.169, 0.140, 0.024), Vector4(1.605, 0.153, 0.124, 0.005),
		Vector4(1.626, 0.137, 0.128, -0.003), Vector4(1.641, 0.122, 0.113, -0.004),
	], linen)
	scarf.rotation.z = -0.042
	scarf.position.x = -0.065
	var fold := _oval(body, "ScarfFold", Vector3(0.003, 1.543, 0.159),
		Vector3(0.290, 0.057, 0.112), lining)
	fold.rotation.z = -0.15
	fold = _oval(body, "ScarfOverlap", Vector3(0.008, 1.563, 0.171),
		Vector3(0.312, 0.057, 0.105), linen)
	fold.rotation.z = 0.13

func _hood_ring(opening: PackedVector3Array, center: Vector3, scale_xy: Vector2, depth: float) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for point in opening:
		ring.append(center + Vector3(point.x * scale_xy.x, (point.y - 1.781) * scale_xy.y, point.z * depth))
	ring.append(ring[0])
	return ring

func _build_limbs():
	var thigh_mesh := Meshes.loft([
		Vector4(-THIGH - 0.039, 0.019, 0.021, 0), Vector4(-THIGH - 0.027, 0.067, 0.075, 0),
		Vector4(-0.292, 0.083, 0.085, 0), Vector4(-0.167, 0.104, 0.106, 0.002),
		Vector4(-0.039, 0.112, 0.107, 0), Vector4(0.062, 0.093, 0.091, 0),
		Vector4(0.077, 0.007, 0.008, 0),
	])
	var calf_mesh := Meshes.loft([
		Vector4(-SHIN + 0.037, 0.054, 0.056, 0), Vector4(-0.239, 0.064, 0.069, -0.014),
		Vector4(-0.152, 0.079, 0.077, -0.020), Vector4(-0.058, 0.077, 0.073, -0.001),
		Vector4(0.022, 0.066, 0.066, 0.002), Vector4(0.038, 0.010, 0.012, 0),
	])
	var boot_mesh := Meshes.loft([
		Vector4(-0.132, 0.003, 0.003, 0.045), Vector4(-0.128, 0.082, 0.139, 0.052),
		Vector4(-0.091, 0.087, 0.146, 0.054), Vector4(-0.054, 0.079, 0.125, 0.048),
		Vector4(-0.009, 0.066, 0.103, 0.024), Vector4(0.066, 0.065, 0.074, 0.005),
		Vector4(0.119, 0.072, 0.073, 0.004), Vector4(0.136, 0.064, 0.068, 0.001),
	])
	var sole_mesh := Meshes.loft([
		Vector4(-0.131, 0.080, 0.140, 0.052), Vector4(-0.123, 0.086, 0.147, 0.052),
		Vector4(-0.105, 0.087, 0.147, 0.054), Vector4(-0.099, 0.086, 0.143, 0.053),
	])
	for hip in [left_hip, right_hip]:
		var knee := hip.get_node("Knee") as Node3D
		var foot := knee.get_node("Foot") as Node3D
		knee.position.y = -THIGH
		foot.position.y = -SHIN
		_piece(hip, "TaperedThigh", thigh_mesh, trousers)
		_piece(knee, "TaperedCalf", calf_mesh, trousers)
		_piece(foot, "RoundedBoot", boot_mesh, leather)
		_piece(foot, "BootSole", sole_mesh, dark_leather)
		_loft(foot, "BootCuff", [
			Vector4(0.087, 0.069, 0.074, 0.003), Vector4(0.097, 0.074, 0.077, 0.003),
			Vector4(0.126, 0.075, 0.078, 0.003), Vector4(0.140, 0.065, 0.069, 0.002),
		], dark_leather)
		_oval(foot, "CuffBuckle", Vector3(0, 0.105, 0.071), Vector3(0.062, 0.025, 0.025), gold)

	var sleeve_mesh := Meshes.loft([
		Vector4(-UPPER_ARM - 0.023, 0.052, 0.060, 0), Vector4(-0.204, 0.065, 0.071, 0),
		Vector4(-0.112, 0.077, 0.077, 0), Vector4(-0.040, 0.087, 0.083, 0),
		Vector4(0.021, 0.072, 0.072, 0), Vector4(0.041, 0.006, 0.006, 0),
	])
	var forearm_mesh := Meshes.loft([
		Vector4(-FOREARM, 0.046, 0.050, 0), Vector4(-0.195, 0.051, 0.054, 0),
		Vector4(-0.130, 0.057, 0.060, 0), Vector4(-0.057, 0.066, 0.064, 0),
		Vector4(0.020, 0.054, 0.060, 0), Vector4(0.033, 0.009, 0.009, 0),
	])
	for arm in [free_arm, staff_arm]:
		var elbow := arm.get_node("Elbow") as Node3D
		var hand := elbow.get_node("Hand") as Node3D
		elbow.position.y = -UPPER_ARM
		hand.position.y = -FOREARM
		_piece(arm, "RoundedSleeve", sleeve_mesh, seams)
		_piece(elbow, "TaperedGauntlet", forearm_mesh, leather)
		_loft(elbow, "LinenCuff", [
			Vector4(-0.079, 0.065, 0.066, 0), Vector4(-0.059, 0.075, 0.073, 0),
			Vector4(-0.024, 0.074, 0.073, 0), Vector4(-0.012, 0.063, 0.065, 0),
		], linen)
		_oval(hand, "Palm", Vector3(0.003, -0.027, 0.001), Vector3(0.105, 0.143, 0.101), dark_leather)
		_oval(hand, "Thumb", Vector3(-0.034, -0.026, 0.039), Vector3(0.045, 0.074, 0.039), leather)
		for i in range(3):
			_oval(hand, "FoldedFinger", Vector3(0.010, -0.014 - i * 0.024, 0.043),
				Vector3(0.073, 0.029, 0.037), leather)

func _build_staff():
	_loft(staff, "TaperedShaft", [
		Vector4(-1.03, 0.013, 0.012, 0), Vector4(-1.018, 0.034, 0.032, 0),
		Vector4(-0.964, 0.031, 0.029, 0), Vector4(-0.554, 0.024, 0.025, 0),
		Vector4(-0.116, 0.032, 0.030, 0), Vector4(0.153, 0.031, 0.032, 0),
		Vector4(0.500, 0.026, 0.029, 0), Vector4(0.644, 0.042, 0.040, 0),
	], leather)
	for height in [-0.93, -0.134, 0.110, 0.52, 0.59, 0.636]:
		var band := _loft(staff, "Ferrule", [
			Vector4(-0.016, 0.030, 0.031, 0), Vector4(-0.009, 0.042, 0.040, 0),
			Vector4(0.010, 0.043, 0.041, 0), Vector4(0.020, 0.033, 0.033, 0),
		], gold)
		band.position.y = height
	var sweep := PackedVector3Array()
	var bevel := PackedVector2Array()
	for i in range(33):
		var t := float(i) / 32.0
		var angle := deg_to_rad(33.0 + t * 303.0)
		var point := Vector3(cos(angle) * 0.198 + 0.004, 0.792 + sin(angle) * 0.215, 0.0)
		sweep.append(point)
		var taper := sqrt(maxf(0.0, sin(t * PI)))
		bevel.append(Vector2(0.012 + taper * 0.027, 0.013 + taper * 0.014))
	_piece(staff, "SculptedCrescent", Meshes.binding(sweep, bevel), gold)
	var inner_rim := PackedVector3Array()
	for point in sweep:
		inner_rim.append(Vector3(point.x * 0.91, lerpf(0.792, point.y, 0.91), 0.024))
	_piece(staff, "CrescentInlay",
		Meshes.binding(inner_rim, PackedVector2Array([Vector2(0.007, 0.005)])), _material(Color("#fcc883"), 0.38))
	focus.mesh = Crystal
	focus.material_override = CrystalMaterial

func _loft(parent: Node3D, title: String, profile: Array[Vector4], material: Material) -> MeshInstance3D:
	return _piece(parent, title, Meshes.loft(profile), material)

func _oval(parent: Node3D, title: String, point: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var oval := SphereMesh.new()
	oval.radius = 0.5
	oval.height = 1.0
	oval.radial_segments = 16
	oval.rings = 10
	var part := _piece(parent, title, oval, material)
	part.position = point
	part.scale = size
	return part

func _piece(parent: Node3D, title: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = title
	part.mesh = mesh
	part.material_override = material
	parent.add_child(part, true)
	return part

func _material(tint: Color, roughness := 0.88) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = roughness
	return material
