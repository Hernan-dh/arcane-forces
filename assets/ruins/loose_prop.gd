extends RigidBody3D

@export var durability := 0
@export var debris_color := Color("#d9a16a")
@export var metallic_sparks := false

@onready var integrity := durability
@onready var despawn_height := global_position.y - 12.0

func _ready():
	add_to_group("navigation_props")

func receive_impact(impulse: Vector3, point: Vector3, damage: int):
	if is_queued_for_deletion():
		return
	apply_impulse(impulse, point - global_position)
	if damage <= 0:
		return
	if durability > 0:
		integrity -= damage
	var breaking := durability > 0 and integrity <= 0
	_burst(global_position if breaking else point, impulse, breaking)
	if breaking:
		queue_free()

func _burst(point: Vector3, impulse: Vector3, breaking: bool):
	var debris := CPUParticles3D.new()
	debris.name = "PropDebris"
	debris.amount = 16 if breaking else 6
	debris.one_shot = true
	debris.emitting = false
	debris.lifetime = 0.58 if breaking else 0.34
	debris.explosiveness = 0.95
	debris.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	debris.emission_sphere_radius = 0.22 if breaking else 0.035
	debris.direction = (impulse.normalized() + Vector3.UP).normalized()
	debris.spread = 58.0
	debris.gravity = Vector3.DOWN * 8.0
	debris.initial_velocity_min = 0.8
	debris.initial_velocity_max = 3.2 if breaking or metallic_sparks else 1.65
	debris.scale_amount_min = 0.5
	debris.scale_amount_max = 1.4
	var shard := BoxMesh.new()
	shard.size = Vector3(0.06, 0.045, 0.13) if breaking else Vector3(0.035, 0.035, 0.035)
	var dust := StandardMaterial3D.new()
	dust.albedo_color = debris_color
	if metallic_sparks:
		dust.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dust.emission_enabled = true
		dust.emission = debris_color
	shard.material = dust
	debris.mesh = shard
	get_parent().add_child(debris)
	debris.global_position = point
	debris.finished.connect(debris.queue_free)
	debris.emitting = true

func _physics_process(_delta: float):
	if global_position.y < despawn_height:
		queue_free()
