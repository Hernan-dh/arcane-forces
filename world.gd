extends Node3D

var hero: Node3D
var crystal: Node3D
var time := 0.0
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
 var camera = Camera3D.new()
 camera.projection = Camera3D.PROJECTION_ORTHOGONAL
 camera.size = 21
 camera.position = Vector3(17, 20, 22)
 camera.look_at_from_position(camera.position, Vector3(0, 0, 0), Vector3.UP)
 add_child(camera)
 camera.current = true
 build_world()
 build_hero()
 build_ui()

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
 hero.position = Vector3(0,0,4.5)
 add_child(hero)
 var cloth = mat(Color('9a3049'))
 var skin = mat(Color('d6ad83'))
 cylinder(hero, Vector3(0,0.5,0), 0.27, 0.65, cloth, 6)
 cylinder(hero, Vector3(0,1.05,0), 0.3, 0.45, dark, 6)
 var hood = MeshInstance3D.new()
 var cone = CylinderMesh.new()
 cone.top_radius = 0
 cone.bottom_radius = 0.44
 cone.height = 0.65
 cone.radial_segments = 6
 hood.mesh = cone
 hood.position = Vector3(0,1.45,0)
 hood.material_override = cloth
 hero.add_child(hood)
 box(hero, Vector3(0,0.82,0.27), Vector3(0.52,0.14,0.12), skin)
 box(hero, Vector3(-0.12,1.12,0.29), Vector3(0.07,0.12,0.04), gold)
 box(hero, Vector3(0.12,1.12,0.29), Vector3(0.07,0.12,0.04), gold)
 box(hero, Vector3(0.48,0.75,0), Vector3(0.09,1.5,0.09), stone[0])
 gem(hero, Vector3(0.48,1.58,0), Vector3(0.25,0.4,0.25), cyan)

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
 sub.text = 'THE FLOATING SANCTUM  /  WASD or arrow keys to move'
 sub.position = Vector2(30,57)
 sub.add_theme_font_size_override('font_size', 13)
 sub.add_theme_color_override('font_color', Color('d3d8e6'))
 layer.add_child(sub)

func _process(delta):
 time += delta
 crystal.position.y = 1.55 + sin(time*1.6)*0.13
 crystal.rotation.y += delta*0.35
 var input = Input.get_vector('ui_left','ui_right','ui_up','ui_down')
 if Input.is_key_pressed(KEY_A): input.x -= 1
 if Input.is_key_pressed(KEY_D): input.x += 1
 if Input.is_key_pressed(KEY_W): input.y -= 1
 if Input.is_key_pressed(KEY_S): input.y += 1
 if input.length() > 0:
  input = input.normalized()
  var direction = Vector3(input.x-input.y,0,input.x+input.y).normalized()
  var next = hero.position + direction*delta*4.0
  if Vector2(next.x,next.z).length() < 6.2 or (abs(next.x)<1.25 and abs(next.z)<10.7) or (abs(next.z)<1.25 and abs(next.x)<10.7):
   hero.position = next
  hero.rotation.y = atan2(direction.x,direction.z)

