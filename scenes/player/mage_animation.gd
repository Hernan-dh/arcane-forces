extends Node3D
## Procedural pose for the mage rig. Spell events provide the real cast timing.

const Spell = preload("res://scenes/spells/spell_definition.gd")
const Aim = preload("res://scenes/spells/spell_aim.gd")
const CastingAttachments = preload("res://scenes/spells/casting_attachments.gd")

const HIP_HEIGHT := 0.881
const HIP_WIDTH := 0.131
const THIGH := 0.384
const SHIN := 0.380
const ANKLE_HEIGHT := 0.132
const UPPER_ARM := 0.268
const FOREARM := 0.235
const RECOVERY := 0.23
const WAIST := Vector3(0, 1.03, 0)
const NECK := Vector3(0, 1.59, -0.015)

enum Gesture { AIMED, PULSE, SELF, AREA }

var cloak := ShaderMaterial.new()
var mantle := ShaderMaterial.new()
var scarf_ends := ShaderMaterial.new()
var eyes: Array[MeshInstance3D] = []
var stride_phase := 0.0
var stride := 0.0
var _idle_time := 0.0
var _speed := Vector3.ZERO
var _heading := 0.0
var _cloth := Vector3.ZERO
var _cloth_speed := Vector3.ZERO
var _casting: Spell
var _aim: Aim
var _cast_direction := Vector3.ZERO
var _gesture := Gesture.AIMED
var _channeling := false
var _charge := 0.0
var _release_left := 0.0

@onready var body: Node3D = $Body
@onready var head: Node3D = $Body/Head
@onready var left_hip: Node3D = $LegLeft
@onready var right_hip: Node3D = $LegRight
@onready var left_knee: Node3D = $LegLeft/Knee
@onready var right_knee: Node3D = $LegRight/Knee
@onready var left_foot: Node3D = $LegLeft/Knee/Foot
@onready var right_foot: Node3D = $LegRight/Knee/Foot
@onready var free_arm: Node3D = $Body/FreeArm
@onready var free_elbow: Node3D = $Body/FreeArm/Elbow
@onready var free_hand: Node3D = $Body/FreeArm/Elbow/Hand
@onready var staff_arm: Node3D = $Body/StaffArm
@onready var staff_elbow: Node3D = $Body/StaffArm/Elbow
@onready var staff_hand: Node3D = $Body/StaffArm/Elbow/Hand
@onready var staff: Node3D = $Body/StaffArm/Elbow/Hand/Staff
@onready var focus: MeshInstance3D = $Body/StaffArm/Elbow/Hand/Staff/StaffCrystal/Focus
@onready var casting_attachments: CastingAttachments = $CastingAttachments

func begin_cast(spell: Spell, aim: Aim):
	_casting = spell
	_aim = aim
	_channeling = false
	_release_left = 0.0
	_cast_direction = Vector3.ZERO
	match spell.aim_mode:
		Spell.AimMode.SELF:
			_gesture = Gesture.SELF
		Spell.AimMode.AREA:
			_gesture = Gesture.AREA if spell.area_at_cursor else Gesture.PULSE
		_:
			_gesture = Gesture.AIMED
	_update_cast_direction()

func release_cast(spell: Spell, direction: Vector3):
	_cast_direction = direction
	_channeling = spell.is_channeled()
	_release_left = RECOVERY
	# The caster samples the rig immediately after the release signal.
	_pose(1.0)

func finish_cast():
	_casting = null
	_aim = null
	_channeling = false

func advance(displacement: Vector3, delta: float, cast_progress := 0.0):
	_idle_time += delta
	_update_cast_direction()
	var kick := smoothstep(0.0, RECOVERY, _release_left)
	var charge_target := 0.0
	if _casting != null:
		charge_target = 0.72 if _channeling else 0.24 + 0.76 * smoothstep(0.0, 0.93, cast_progress)
	_charge = lerpf(_charge, charge_target, 1.0 - exp(-22.0 * delta))
	_face_cast(maxf(_charge, kick), delta)

	displacement.y = 0.0
	var local_step := displacement.rotated(Vector3.UP, -rotation.y)
	var step_speed := local_step / maxf(delta, 0.001)
	_speed = _speed.lerp(step_speed, 1.0 - exp(-15.0 * delta))
	var pace := clampf(step_speed.length() / 3.8, 0.0, 1.0)
	stride = lerpf(stride, pace, 1.0 - exp(-12.0 * delta))
	stride_phase = fmod(stride_phase + local_step.length() * 4.55, TAU)
	_pose(kick)
	_update_cloth(delta, kick)
	focus.rotate_y(delta * (0.85 + _charge * 2.0 + kick * 3.0))
	_release_left = maxf(0.0, _release_left - delta)

func reset_pose():
	finish_cast()
	_charge = 0.0
	_release_left = 0.0
	_cast_direction = Vector3.ZERO
	rotation.y = 0.0
	_heading = global_rotation.y
	_speed = Vector3.ZERO
	_cloth = Vector3.ZERO
	_cloth_speed = Vector3.ZERO
	stride_phase = 0.0
	stride = 0.0
	_pose(0.0)
	_apply_cloth(0.05)

func _update_cast_direction():
	if _casting == null or _aim == null:
		return
	match _gesture:
		Gesture.AIMED:
			if _casting.aim_mode == Spell.AimMode.TARGETED and is_instance_valid(_aim.target):
				_cast_direction = _aim.target.hit_center() - global_position
			elif _casting.aim_at_cursor_point:
				_cast_direction = _aim.cursor_point - global_position
			else:
				_cast_direction = _aim.direction
		Gesture.AREA:
			_cast_direction = _aim.ground - global_position

func _face_cast(weight: float, delta: float):
	var desired := 0.0
	var heading := _cast_direction
	heading.y = 0.0
	if heading.length_squared() > 0.008:
		var aim_heading := atan2(heading.x, heading.z)
		var actor_heading := global_rotation.y - rotation.y
		desired = wrapf(aim_heading - actor_heading, -PI, PI) * minf(1.0, weight * 2.0)
	rotation.y = lerp_angle(rotation.y, desired, 1.0 - exp(-21.0 * delta))

func _pose(kick: float):
	var side_step := clampf(_speed.x / 4.0, -1.0, 1.0)
	var forward_step := clampf(_speed.z / 4.0, -1.0, 1.0)
	var breathe := sin(_idle_time * 2.65)
	var weight_shift := sin(_idle_time * 1.53) * (1.0 - stride)
	var walk := sin(stride_phase) * stride
	var drop := stride * (0.033 + 0.011 * cos(stride_phase * 2.0))
	var hips := Vector3(weight_shift * 0.021 - walk * 0.011, breathe * 0.013 - drop, 0)
	var chest := Vector3(0.10 * forward_step + breathe * 0.021, walk * forward_step * 0.13,
		-side_step * 0.09 + weight_shift * 0.032 + walk * 0.032)
	var free := Vector3(0.08 + walk * forward_step * 0.48, -0.03, -0.14 - absf(side_step) * 0.18)
	var elbow := Vector3(-0.32 - maxf(walk * forward_step, 0.0) * 0.32, 0.12, 0.03)
	var carry := Vector3(-0.15 - walk * forward_step * 0.17, 0.0, 0.25 + side_step * 0.09)
	var staff_fold := Vector3(-1.24 + walk * forward_step * 0.14, 0.10, 0.24)
	var staff_angle := Vector3(-0.075 + forward_step * 0.22 + breathe * 0.025, walk * 0.06,
		0.06 + side_step * 0.16 - weight_shift * 0.038)
	var head_pitch := -chest.x * 0.66

	match _gesture:
		Gesture.AIMED:
			chest += Vector3(-0.13, 0.29, -0.07) * _charge + Vector3(0.23, -0.29, 0.09) * kick
			carry += Vector3(0.33, -0.22, 0.16) * _charge + Vector3(-0.91, 0.08, -0.09) * kick
			staff_fold += Vector3(-0.27, -0.26, 0.16) * _charge + Vector3(0.60, -0.07, -0.21) * kick
			staff_angle += Vector3(-0.30, -0.10, -0.18) * _charge + Vector3(0.91, 0.08, -0.13) * kick
			free += Vector3(-0.21, 0.01, 0.20) * _charge + Vector3(0.26, -0.11, -0.19) * kick
			elbow.x += -0.56 * _charge - 0.15 * kick
		Gesture.PULSE:
			hips.y -= 0.046 * kick
			chest.x += -0.13 * _charge + 0.26 * kick
			carry.x += -0.34 * _charge - 0.41 * kick
			staff_fold.x += -0.45 * _charge + 0.46 * kick
			staff_angle += Vector3(-0.12, 0.20, -0.20) * _charge + Vector3(0.37, -0.1, 0.33) * kick
			free += Vector3(-0.37, -0.11, -0.42) * (_charge + kick * 0.57)
			elbow.x += -0.72 * _charge + 0.21 * kick
		Gesture.SELF:
			chest += Vector3(0.11, -0.09, 0.04) * (_charge + kick * 0.65)
			free += Vector3(-0.42, 0.08, 0.46) * maxf(_charge, kick)
			elbow += Vector3(-0.96, -0.29, 0.41) * maxf(_charge, kick)
			staff_angle.z -= _charge * 0.13
			head_pitch += 0.21 * maxf(_charge, kick)
		Gesture.AREA:
			chest += Vector3(-0.10, 0.12, 0.04) * _charge + Vector3(0.14, -0.14, -0.05) * kick
			carry += Vector3(-0.37, -0.10, 0.19) * _charge + Vector3(-0.33, 0.10, -0.10) * kick
			staff_fold.x += -0.21 * _charge + 0.35 * kick
			staff_angle += Vector3(0.46, 0.22, -0.27) * _charge + Vector3(0.39, -0.03, 0.04) * kick
			free += Vector3(-0.78, 0.02, -0.22) * _charge + Vector3(-0.23, -0.05, -0.17) * kick
			elbow.x += -0.82 * _charge + 0.25 * kick

	body.basis = Basis.from_euler(chest)
	body.position = WAIST + hips - body.basis * WAIST
	_pose_leg(left_hip, left_knee, left_foot, -1.0, stride_phase, hips)
	_pose_leg(right_hip, right_knee, right_foot, 1.0, stride_phase + PI, hips)
	head.basis = Basis.from_euler(Vector3(head_pitch, -chest.y * 0.57 + weight_shift * 0.048, -chest.z * 0.63))
	head.position = NECK - head.basis * NECK
	var blink := smoothstep(0.0, 0.062, absf(fmod(_idle_time + 1.37, 4.2) - 0.062))
	for eye in eyes:
		eye.scale.y = 0.069 * lerpf(0.13, 1.0, blink)
	free_arm.rotation = free
	free_elbow.rotation = elbow
	free_hand.rotation.z = (_charge * 0.27 - kick * 0.16) * (-1.0 if _gesture == Gesture.SELF else 1.0)
	staff_arm.rotation = carry
	staff_elbow.rotation = staff_fold
	# Rotate the entire glove around the wrist. The shaft stays fixed in its grip.
	staff_hand.basis = (body.basis * staff_arm.basis * staff_elbow.basis).transposed() * Basis.from_euler(staff_angle)

func _pose_leg(hip: Node3D, knee_joint: Node3D, foot: Node3D, side: float, phase: float, hips: Vector3):
	hip.position = Vector3(side * HIP_WIDTH, HIP_HEIGHT, 0) + hips
	var cycle := fposmod(phase, TAU) / TAU
	var swing := clampf((cycle - 0.51) / 0.49, 0.0, 1.0)
	var reach := lerpf(1.0, -1.0, minf(cycle / 0.51, 1.0))
	reach += 2.0 * smoothstep(0.0, 1.0, swing)
	var push := _speed.limit_length(4.0) / 4.0
	var ankle := Vector3(side * (HIP_WIDTH + 0.031), ANKLE_HEIGHT, 0.047 - side * 0.027)
	ankle += Vector3(push.x * 0.49, 0, push.z) * (reach * 0.27)
	var toe_roll := sin(swing * TAU) * 0.32 * push.z
	ankle.y += sin(swing * PI) * 0.125 * stride + absf(toe_roll) * 0.08

	var offset := ankle - hip.position
	var length := minf(offset.length(), THIGH + SHIN - 0.002)
	var axis := offset.normalized()
	var bend := Vector3(side * 0.14, 0, 1.0).slide(axis).normalized()
	var along := (THIGH * THIGH - SHIN * SHIN + length * length) / (2.0 * length)
	var knee := axis * along + bend * sqrt(maxf(0.0, THIGH * THIGH - along * along))
	var shin := Basis(Quaternion(Vector3.DOWN, (axis * length - knee).normalized()))
	hip.basis = Basis(Quaternion(Vector3.DOWN, knee.normalized()))
	knee_joint.basis = hip.basis.transposed() * shin
	foot.basis = shin.transposed() * Basis.from_euler(Vector3(toe_roll, side * 0.11 + push.x * 0.3, 0))

func _update_cloth(delta: float, kick: float):
	var yaw := global_rotation.y
	var turn := clampf(wrapf(yaw - _heading, -PI, PI) / maxf(delta, 0.001), -6.0, 6.0)
	_heading = yaw
	var target := Vector3(
		clampf(-_speed.x * 0.037 + turn * 0.023, -0.18, 0.18),
		stride * 0.073 + absf(turn) * 0.011 + kick * 0.10,
		clampf(-_speed.z * 0.049, -0.20, 0.045) - kick * 0.092
	)
	# A damped spring gives hems lag at the start of a step and follow-through at a stop.
	var step := minf(delta, 1.0 / 30.0)
	_cloth_speed += ((target - _cloth) * 91.0 - _cloth_speed * 11.0) * step
	_cloth += _cloth_speed * step
	_apply_cloth(0.14 + stride * 0.68 + absf(turn) * 0.056 + kick * 0.53)

func _apply_cloth(flutter: float):
	cloak.set_shader_parameter("drape", _cloth)
	cloak.set_shader_parameter("flutter", flutter)
	mantle.set_shader_parameter("drape", _cloth * 0.12)
	mantle.set_shader_parameter("flutter", flutter * 0.24)
	scarf_ends.set_shader_parameter("drape", _cloth * 0.69)
	scarf_ends.set_shader_parameter("flutter", flutter * 0.95)
