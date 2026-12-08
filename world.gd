extends Node3D

const SPAWN_POINT := Vector3(0, 0, 4.5)
const MOVE_SPEED := 4.0
const CAMERA_OFFSET := Vector3(20, 20, 20)
const CAMERA_RESPONSE := 9.0
const AIM_DEAD_ZONE := 0.18

var hero: Node3D
var walk_phase := 0.0
var return_requested := false
var aim_cursor := Vector2(-1, -1)
var crystal: Node3D
var time := 0.0
var tiles := {}
var foes: Array[Node3D] = []
var switches: Array[Node3D] = []
var activated := 0
var gate_open := false
var health := 5
var cooldown := 0.0
var invulnerable := 0.0
var status: Label
var follow_camera: Camera3D
var gate: Node3D
var attack_flash := 0.0
var stone = []
var moss: StandardMaterial3D
var gold: StandardMaterial3D
var purple: StandardMaterial3D
var cyan: StandardMaterial3D
var dark: StandardMaterial3D
var red: StandardMaterial3D

func mat(color: Color, emission := 0.0) -> StandardMaterial3D:
 var m = StandardMaterial3D.new()
 m.albedo_color = color
 if emission > 0:
  m.emission_enabled = true
  m.emission = color
  m.emission_energy_multiplier = emission
 return m

func box(parent: Node3D, pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
 var n = MeshInstance3D.new()
 var mesh = BoxMesh.new()
 mesh.size = size
 n.mesh = mesh
 n.position = pos
 n.material_override = material
 parent.add_child(n)
 return n

func cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, material: Material, sides := 16) -> MeshInstance3D:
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

func gem(parent: Node3D, pos: Vector3, scale: Vector3, material: Material):
 var n = MeshInstance3D.new()
 var mesh = PrismMesh.new()
 mesh.size = Vector3.ONE
 n.mesh = mesh
 n.position = pos
 n.scale = scale
 n.material_override = material
 parent.add_child(n)
 return n

func _ready():
 stone = [mat(Color('625c70')), mat(Color('777080')), mat(Color('8b7e87')), mat(Color('706a77'))]
 moss = mat(Color('6b8045'))
 gold = mat(Color('ffad42'), 2.0)
 purple = mat(Color('a54dff'), 2.4)
 cyan = mat(Color('55dfff'), 2.0)
 dark = mat(Color('242239'))
 red = mat(Color('813147'))
 var env = WorldEnvironment.new()
 var e = Environment.new()
 e.background_mode = Environment.BG_COLOR
 e.background_color = Color('142d40')
 e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 e.ambient_light_color = Color('a2b6d1')
 e.ambient_light_energy = 0.8
 env.environment = e
 add_child(env)
 var sun = DirectionalLight3D.new()
 sun.rotation_degrees = Vector3(-55, -35, 0)
 sun.light_color = Color('ffe0b4')
 sun.light_energy = 1.2
 add_child(sun)
 build_world()
 expand_ruins()
 build_hero()
 build_camera()
 build_ui()
 Input.set_default_cursor_shape(Input.CURSOR_CROSS)
 aim_cursor = get_viewport().get_mouse_position()
 get_window().mouse_exited.connect(_clear_aim_cursor)

func build_camera():
 follow_camera = Camera3D.new()
 follow_camera.name = "IsometricCamera"
 follow_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
 follow_camera.size = 18
 # Follow the interpolated player position directly in the render loop.
 follow_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
 add_child(follow_camera)
 follow_camera.look_at_from_position(hero.position + CAMERA_OFFSET, hero.position)
 follow_camera.make_current()

func build_world():
 # Floating, individually laid flagstones give the platform a hand-built silhouette.
 for x in range(-7, 8):
  for z in range(-7, 8):
   var d = Vector2(x, z).length()
   if d < 6.7 or (abs(x) <= 1 and abs(z) <= 7) or (abs(z) <= 1 and abs(x) <= 7):
    var variant = absi(x * 17 + z * 31) % stone.size()
    box(self, Vector3(x, -0.23, z), Vector3(0.96, 0.45, 0.96), stone[variant])
    if (x * 13 + z * 7) % 11 == 0 and d > 4:
     box(self, Vector3(x + 0.2, 0.008, z + 0.2), Vector3(0.35, 0.025, 0.27), moss)
 # Jagged undersides and four bridges.
 for x in range(-6, 7):
  for z in range(-6, 7):
   if Vector2(x, z).length() < 6.4 and (x + z) % 2 == 0:
    var h = 0.8 + float(absi(x * 7 + z * 3) % 5) * 0.22
    box(self, Vector3(x, -0.45 - h / 2, z), Vector3(0.94, h, 0.94), stone[0])
 for i in range(7, 12):
  for j in range(-1, 2):
   for p in [Vector3(i, 0, j), Vector3(-i, 0, j), Vector3(j, 0, i), Vector3(j, 0, -i)]:
    box(self, p + Vector3(0, -0.23, 0), Vector3(0.96, 0.45, 0.96), stone[absi(i+j)%4])
 # concentric ritual dais, inlaid with warm glowing lines
 cylinder(self, Vector3(0, 0.05, 0), 2.35, 0.18, stone[0], 32)
 cylinder(self, Vector3(0, 0.15, 0), 1.9, 0.12, stone[2], 32)
 ring(2.65, 0.035, gold)
 ring(1.52, 0.23, gold)
 ring(0.95, 0.24, purple)
 for a in range(8):
  var angle = TAU * a / 8.0
  var line = box(self, Vector3(sin(angle)*2.0, 0.245, cos(angle)*2.0), Vector3(0.045, 0.025, 1.25), gold)
  line.rotation.y = angle
 crystal = Node3D.new()
 crystal.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
 add_child(crystal)
 crystal.position = Vector3(0, 1.55, 0)
 gem(crystal, Vector3.ZERO, Vector3(0.85, 2.25, 0.85), purple)
 gem(crystal, Vector3(0.1, 0.05, 0.1), Vector3(0.45, 1.8, 0.45), cyan)
 var light = OmniLight3D.new()
 light.light_color = Color('bb6eff')
 light.light_energy = 2.0
 light.omni_range = 7
 crystal.add_child(light)
 for p in [Vector3(-5,0,-4), Vector3(5,0,-4), Vector3(-5,0,4), Vector3(5,0,4), Vector3(-9,0,-2), Vector3(9,0,2), Vector3(-2,0,-9), Vector3(2,0,9)]:
  pillar(p)
 for p in [Vector3(-5,0,-5), Vector3(5,0,-5), Vector3(-5,0,5), Vector3(5,0,5)]:
  crystals(p)
 arch(Vector3(-8,0,0), false)
 arch(Vector3(0,0,-8), true)
 tree(Vector3(-6,0,-6))
 tree(Vector3(6,0,6))

func ring(radius: float, y: float, material: Material):
 for i in range(48):
  var a = TAU * i / 48.0
  var part = box(self, Vector3(sin(a)*radius,y,cos(a)*radius), Vector3(0.07,0.025, radius*TAU/48.0+0.03), material)
  part.rotation.y = a

func pillar(p: Vector3):
 box(self, p + Vector3(0,0.3,0), Vector3(1.1,0.6,1.1), stone[0])
 for i in range(3):
  box(self, p + Vector3(0,0.85+i*0.65,0), Vector3(0.75,0.62,0.75), stone[(i+1)%4])
 box(self, p + Vector3(0,2.55,0), Vector3(1.05,0.32,1.05), stone[2])
 box(self, p + Vector3(0,2.73,0), Vector3(0.7,0.08,0.7), moss)
 # red hanging banner and bright sigil
 box(self, p + Vector3(0,1.65,0.405), Vector3(0.48,1.15,0.045), red)
 box(self, p + Vector3(0,1.7,0.44), Vector3(0.06,0.65,0.025), gold)

func crystals(p: Vector3):
 for i in range(3):
  gem(self, p + Vector3((i-1)*0.38,0.45+i*0.12,0), Vector3(0.38,0.9+i*0.25,0.38), purple if i != 1 else cyan)

func arch(p: Vector3, turn: bool):
 var root = Node3D.new()
 root.position = p
 if turn: root.rotation.y = PI/2
 add_child(root)
 for side in [-1,1]:
  for i in range(4):
   box(root, Vector3(side*1.45,0.35+i*0.65,0), Vector3(0.65,0.62,0.8), stone[(i+2)%4])
 for i in range(7):
  var a = PI * i / 6.0
  var piece = box(root, Vector3(cos(a)*1.45,2.3+sin(a)*1.45,0), Vector3(0.7,0.65,0.8), stone[i%4])
  piece.rotation.z = a - PI/2
 box(root, Vector3(0,3.8,0), Vector3(0.8,0.12,0.85), moss)

func tree(p: Vector3):
 var trunk = mat(Color('48333e'))
 var leaves = [mat(Color('a83f56')), mat(Color('d35a5c')), mat(Color('753247'))]
 box(self, p+Vector3(0,1.1,0), Vector3(0.45,2.2,0.45), trunk)
 for i in range(7):
  var a = TAU*i/7.0
  var branch = box(self, p+Vector3(sin(a)*0.65,2.15,cos(a)*0.65), Vector3(0.35,1.5,0.35), trunk)
  branch.rotation.z = sin(a)*0.7
  branch.rotation.x = cos(a)*0.7
  var crown = MeshInstance3D.new()
  var mesh = SphereMesh.new()
  mesh.radius = 0.85
  mesh.height = 1.1
  mesh.radial_segments = 7
  mesh.rings = 4
  crown.mesh = mesh
  crown.position = p+Vector3(sin(a)*1.1,2.9+0.2*(i%2),cos(a)*1.1)
  crown.material_override = leaves[i%3]
  add_child(crown)

func build_hero():
 hero = Node3D.new()
 hero.name = "Mage"
 hero.position = SPAWN_POINT
 add_child(hero)
 var cloth = mat(Color('8d243d'))
 var trim = mat(Color('e4a13c'))
 var scarf = mat(Color('e6c79b'))
 var leather = mat(Color('734a39'))
 var pants = mat(Color('302c40'))
 # Separate limbs support a small procedural walk cycle.
 for side in [-1,1]:
  var leg = Node3D.new()
  leg.name = 'LegLeft' if side < 0 else 'LegRight'
  leg.position = Vector3(side*0.16,0.53,0)
  hero.add_child(leg)
  box(leg, Vector3(0,-0.15,0), Vector3(0.22,0.38,0.24), pants)
  box(leg, Vector3(0,-0.37,0.07), Vector3(0.26,0.24,0.4), leather)
  box(leg, Vector3(0,-0.27,0.16), Vector3(0.24,0.045,0.06), trim)
 cylinder(hero, Vector3(0,0.79,0), 0.3, 0.58, leather, 6)
 box(hero, Vector3(0,0.72,0.04), Vector3(0.64,0.12,0.53), dark)
 box(hero, Vector3(0,0.72,0.32), Vector3(0.19,0.16,0.04), trim)
 box(hero, Vector3(0,0.72,0.35), Vector3(0.11,0.08,0.02), leather)
 box(hero, Vector3(-0.24,0.6,0.3), Vector3(0.17,0.23,0.13), leather)
 # Broad tapered cape, hanging behind the body.
 var cape = box(hero, Vector3(0,0.73,-0.28), Vector3(0.74,0.92,0.12), cloth)
 cape.rotation.x = -0.14
 box(hero, Vector3(0,0.28,-0.35), Vector3(0.76,0.055,0.13), trim)
 for side in [-1,1]:
  box(hero, Vector3(side*0.36,0.72,-0.29), Vector3(0.045,0.88,0.14), trim)
  box(hero, Vector3(side*0.36,1.02,0), Vector3(0.22,0.24,0.34), cloth)
  box(hero, Vector3(side*0.4,0.85,0.13), Vector3(0.18,0.28,0.2), leather)
 # Faceted hood surrounding a completely dark face.
 cylinder(hero, Vector3(0,1.42,0), 0.4, 0.52, cloth, 6)
 var peak = MeshInstance3D.new()
 var cone = CylinderMesh.new()
 cone.top_radius = 0.04
 cone.bottom_radius = 0.4
 cone.height = 0.42
 cone.radial_segments = 6
 peak.mesh = cone
 peak.position = Vector3(-0.04,1.85,-0.04)
 peak.rotation.z = 0.17
 peak.material_override = cloth
 hero.add_child(peak)
 box(hero, Vector3(0,1.42,0.355), Vector3(0.51,0.39,0.045), dark)
 for side in [-1,1]:
  var edge = box(hero, Vector3(side*0.28,1.44,0.37), Vector3(0.045,0.48,0.06), trim)
  edge.rotation.z = -side*0.25
  box(hero, Vector3(side*0.115,1.44,0.39), Vector3(0.055,0.13,0.025), gold)
 box(hero, Vector3(0,1.14,0.11), Vector3(0.69,0.22,0.59), scarf)
 var tail = box(hero, Vector3(-0.17,1.02,0.34), Vector3(0.3,0.25,0.08), scarf)
 tail.rotation.z = -0.3
 # Crooked staff with a gold crescent surrounding its floating crystal.
 box(hero, Vector3(0.56,0.88,0.17), Vector3(0.08,1.73,0.08), leather)
 for i in range(8):
  var angle = deg_to_rad(45+i*38)
  var part = box(hero, Vector3(0.56+cos(angle)*0.26,1.93+sin(angle)*0.26,0.17), Vector3(0.16,0.09,0.1), trim)
  part.rotation.z = angle+PI/2
 gem(hero, Vector3(0.56,1.93,0.17), Vector3(0.2,0.43,0.2), cyan)
 box(hero, Vector3(0.56,0.95,0.17), Vector3(0.15,0.12,0.16), leather)

func build_ui():
 var layer = CanvasLayer.new()
 add_child(layer)
 var title = Label.new()
 title.text = 'ARCANE FORCES'
 title.position = Vector2(28,22)
 title.add_theme_font_size_override('font_size', 27)
 title.add_theme_color_override('font_color', Color('ffd18a'))
 layer.add_child(title)
 var sub = Label.new()
 status = sub
 sub.position = Vector2(30,57)
 sub.add_theme_font_size_override('font_size', 13)
 sub.add_theme_color_override('font_color', Color('d3d8e6'))
 layer.add_child(sub)
 var controls = Label.new()
 controls.position = Vector2(30, 78)
 controls.text = 'WASD / arrows to move   |   Mouse to aim   |   Space to pulse   |   E to attune   |   R to return'
 controls.add_theme_font_size_override('font_size', 13)
 controls.add_theme_color_override('font_color', Color('d3d8e6'))
 layer.add_child(controls)

func _process(delta: float):
 time += delta
 crystal.position.y = 1.55 + sin(time*1.6)*0.13
 crystal.rotation.y += delta*0.35
 var target := hero.get_global_transform_interpolated().origin + CAMERA_OFFSET
 follow_camera.global_position = follow_camera.global_position.lerp(
  target, 1.0 - exp(-CAMERA_RESPONSE * delta)
 )

func _physics_process(delta: float):
 if return_requested:
  return_requested = false
  return_to_sanctum()
 else:
  move_hero(delta)
 aim_hero(aim_cursor)
 update_exploration(delta)

func _input(event: InputEvent):
 if event is InputEventMouseMotion:
  aim_cursor = event.position

func _clear_aim_cursor():
 aim_cursor = Vector2(-1, -1)

func move_hero(delta: float):
 var movement := Input.get_vector("move_left", "move_right", "move_up", "move_down")
 var camera_basis := follow_camera.global_transform.basis
 var right := Vector3(camera_basis.x.x, 0, camera_basis.x.z).normalized()
 var down := Vector3(camera_basis.z.x, 0, camera_basis.z.z).normalized()
 var step := (right * movement.x + down * movement.y) * MOVE_SPEED * delta

 var start := hero.position
 if walkable(start + step):
  hero.position += step
 else:
  # Keep the valid component when moving diagonally into a bridge edge.
  var x_step := Vector3(step.x, 0, 0)
  var z_step := Vector3(0, 0, step.z)
  if walkable(hero.position + x_step):
   hero.position += x_step
  if walkable(hero.position + z_step):
   hero.position += z_step

 var moved := hero.position.distance_to(start)
 walk_phase += moved * 3.0
 var stride := sin(walk_phase) * 0.4 if moved > 0.0 else 0.0
 hero.get_node('LegLeft').rotation.x = stride
 hero.get_node('LegRight').rotation.x = -stride

func aim_hero(cursor: Vector2):
 if not get_viewport().get_visible_rect().has_point(cursor):
  return
 var origin := follow_camera.project_ray_origin(cursor)
 var direction := follow_camera.project_ray_normal(cursor)
 var ground := Plane(Vector3.UP, hero.global_position.y)
 var hit: Variant = ground.intersects_ray(origin, direction)
 if hit == null:
  return
 var aim: Vector3 = hit - hero.global_position
 if aim.length_squared() > AIM_DEAD_ZONE * AIM_DEAD_ZONE:
  # The mage mesh faces its local +Z axis.
  hero.rotation.y = atan2(aim.x, aim.z)

func return_to_sanctum():
 hero.position = SPAWN_POINT
 hero.force_update_transform()
 hero.reset_physics_interpolation()
 follow_camera.global_position = hero.global_position + CAMERA_OFFSET
 health = 5

func floor_tile(x: int, z: int):
 var key = Vector2i(x,z)
 if tiles.has(key): return
 tiles[key] = true
 box(self, Vector3(x,-0.23,z), Vector3(0.96,0.45,0.96), stone[absi(x*13+z*7)%4])
 if (x+z)%3 == 0:
  box(self, Vector3(x,-1.15,z), Vector3(0.92,1.5,0.92), stone[0])

func island(center: Vector2i, radius: int):
 for x in range(center.x-radius,center.x+radius+1):
  for z in range(center.y-radius,center.y+radius+1):
   if Vector2(x-center.x,z-center.y).length() < radius+0.3:
    floor_tile(x,z)
 for offset in [Vector3(-radius+1,0,-2),Vector3(radius-1,0,2)]:
  pillar(Vector3(center.x,0,center.y)+offset)

func expand_ruins():
 for x in range(-11,12):
  for z in range(-11,12):
   if Vector2(x,z).length()<6.7 or (abs(x)<=1 and abs(z)<=11) or (abs(z)<=1 and abs(x)<=11):
    tiles[Vector2i(x,z)] = true
 island(Vector2i(-15,0),5)
 island(Vector2i(15,0),5)
 island(Vector2i(0,-15),5)
 island(Vector2i(15,-15),4)
 for i in range(0,16):
  for j in range(-1,2):
   floor_tile(i,-15+j)
   floor_tile(15+j,-i)
 tree(Vector3(-17,0,-3))
 tree(Vector3(-14,0,3))
 tree(Vector3(18,0,-17))
 arch(Vector3(15,0,-12),true)
 for p in [Vector3(-17,0,1),Vector3(-14,0,-3),Vector3(17,0,3)]: crystals(p)
 for p in [Vector3(-17,0,0),Vector3(-14,0,-3),Vector3(-13,0,3)]:
  var obelisk = Node3D.new()
  obelisk.position = p
  add_child(obelisk)
  cylinder(obelisk,Vector3(0,0.2,0),0.65,0.4,stone[0],6)
  gem(obelisk,Vector3(0,1,0),Vector3(0.5,1.3,0.5),purple)
  switches.append(obelisk)
 gate = Node3D.new()
 gate.position = Vector3(0,0,-10)
 add_child(gate)
 box(gate,Vector3(0,1.3,0),Vector3(3,2.6,0.2),purple)
 for p in [Vector3(14,0,-2),Vector3(17,0,1),Vector3(15,0,-3),Vector3(0,0,-16)]:
  var foe = Node3D.new()
  foe.position = p
  add_child(foe)
  cylinder(foe,Vector3(0,0.65,0),0.5,1.1,stone[1],5)
  box(foe,Vector3(0,1.35,0),Vector3(0.65,0.55,0.6),stone[0])
  gem(foe,Vector3(0,0.85,0.48),Vector3(0.3,0.5,0.2),cyan)
  foe.set_meta('hp',3)
  foes.append(foe)
 # Remote portal is the destination reached by either connected route.
 arch(Vector3(15,0,-17),true)
 cylinder(self,Vector3(15,0.06,-15),1.7,0.12,gold,16)
 gem(self,Vector3(15,1.5,-15),Vector3(1,2.6,1),cyan)

func walkable(p: Vector3) -> bool:
 if not tiles.has(Vector2i(roundi(p.x),roundi(p.z))): return false
 if not gate_open and abs(p.x)<1.6 and abs(p.z+10)<0.5: return false
 return true

func _unhandled_key_input(event: InputEvent):
 if not event.is_pressed() or event.is_echo(): return
 if event.keycode == KEY_R:
  return_requested = true
 if event.keycode == KEY_SPACE and cooldown<=0:
  cooldown = 0.6
  attack_flash = 0.18
  for foe in foes.duplicate():
   if hero.position.distance_to(foe.position)<3.0:
    foe.set_meta('hp',int(foe.get_meta('hp'))-1)
    if int(foe.get_meta('hp'))<=0:
     foes.erase(foe)
     foe.queue_free()
 if event.keycode == KEY_E:
  for obelisk in switches:
   if not obelisk.has_meta('lit') and hero.position.distance_to(obelisk.position)<1.8:
    obelisk.set_meta('lit',true)
    gem(obelisk,Vector3(0,1.8,0),Vector3(0.3,0.5,0.3),gold)
    activated += 1
    if activated == 3:
     gate_open = true
     gate.hide()
    break

func update_exploration(delta: float):
 cooldown = maxf(0,cooldown-delta)
 invulnerable = maxf(0,invulnerable-delta)
 attack_flash = maxf(0,attack_flash-delta)
 hero.scale = Vector3.ONE * (1.08 if attack_flash>0 else 1.0)
 for foe in foes:
  var distance = hero.position.distance_to(foe.position)
  if distance<7 and distance>0.9:
   var next = foe.position.move_toward(hero.position,delta*1.5)
   if walkable(next): foe.position = next
  if distance<1 and invulnerable<=0:
   health -= 1
   invulnerable = 1.3
   if health<=0:
    return_to_sanctum()
 var area = 'Central sanctum'
 if hero.position.x < -10: area = 'Grove of echoes — E: attune three obelisks'
 elif hero.position.z < -10: area = 'Ancient crossing'
 elif hero.position.x > 10: area = 'Construct courtyard — SPACE: arcane pulse'
 if hero.position.distance_to(Vector3(15,0,-15))<2: area = 'Sky portal reached — the ruins awaken'
 status.text = area + '   |   Vitality: '+str(health)+'   |   Obelisks: '+str(activated)+'/3'
