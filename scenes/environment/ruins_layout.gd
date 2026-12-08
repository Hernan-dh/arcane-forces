extends RefCounted
## The same footprint drives terrain, collision, ledge protection, and trail dressing.

enum Ground { STONE, MEADOW, WOODLAND, PATH }

const PORTAL := Vector3(30, 0, -29)
const GATE := Vector3(0, 0, -13)
const HOLLOW := Vector3(-44, 0, -11)
const VAULT := Vector3(10, 0, -44)
const VEIL := Vector3(35, 0, 44)

# Each entry defines the center and radii of one shelf, before shoreline erosion.
const SHELVES := [
	[Vector2(0, 0), Vector2(12.6, 11.45)],
	[Vector2(-26, 2), Vector2(15.5, 14.7)],
	[Vector2(-29, 10), Vector2(11.0, 9.7)],
	[Vector2(27, 0), Vector2(15.8, 13.6)],
	[Vector2(31, -5), Vector2(10.7, 10.0)],
	[Vector2(-1, -28), Vector2(14.4, 11.9)],
	[Vector2(-7, -29), Vector2(11.1, 8.9)],
	[Vector2(28, -27), Vector2(12.4, 11.7)],
	[Vector2(27, 24), Vector2(14.95, 11.5)],
	[Vector2(33, 26), Vector2(10.2, 8.0)],
	[Vector2(29, 32), Vector2(10.8, 5.25)],
	[Vector2(-44, -11), Vector2(5.5, 5.7)],
	[Vector2(10, -44), Vector2(6.6, 5.4)],
	[Vector2(35, 44), Vector2(6.1, 5.4)],
]
# Broad stone approaches and loops. Widths are radii, in world units.
const CAUSEWAYS := [
	[Vector2(-9, 1), Vector2(-17, 2), 4.25],
	[Vector2(9, 0), Vector2(17, 0), 4.15],
	[Vector2(0, -9), Vector2(0, -19), 4.45],
	[Vector2(9, -27), Vector2(19, -27), 4.0],
	[Vector2(28, -10), Vector2(28, -19), 4.25],
	[Vector2(27, 10), Vector2(27, 17), 4.05],
	[Vector2(10, 24), Vector2(18, 24), 3.6],
	[Vector2(-25, -9), Vector2(-17, -16), 3.9],
	[Vector2(-17, -16), Vector2(-10, -22), 3.65],
	[Vector2(-36, -4), Vector2(-41, -8), 1.9],
	[Vector2(5, -36), Vector2(8, -41), 1.9],
	[Vector2(31, 35), Vector2(34, 42), 1.78],
]
# Footpaths cross the ground shelves and branch away from the paved routes.
const TRAILS := [
	[Vector2(-13, 2), Vector2(-21, 3), 1.75],
	[Vector2(-21, 3), Vector2(-29, 1), 1.9],
	[Vector2(-29, 1), Vector2(-34, -3), 1.65],
	[Vector2(-34, -3), Vector2(-36, -4), 1.5],
	[Vector2(-29, 1), Vector2(-32, 11), 1.6],
	[Vector2(-32, 11), Vector2(-25, 13), 1.6],
	[Vector2(-25, 13), Vector2(-20, 5), 1.75],
	[Vector2(-24, -12), Vector2(-24, -5), 1.7],
	[Vector2(-24, -5), Vector2(-21, 3), 1.7],
	[Vector2(16, 24), Vector2(20, 17), 1.65],
	[Vector2(20, 17), Vector2(27, 16), 1.65],
	[Vector2(16, 24), Vector2(21, 30), 1.8],
	[Vector2(21, 30), Vector2(27, 34), 1.75],
	[Vector2(27, 34), Vector2(33, 33), 1.8],
	[Vector2(33, 33), Vector2(36, 24), 1.7],
	[Vector2(36, 24), Vector2(31, 17), 1.6],
	[Vector2(31, 17), Vector2(27, 16), 1.65],
]

static func generate() -> Dictionary[Vector2i, bool]:
	var tiles: Dictionary[Vector2i, bool] = {}
	for shelf in SHELVES:
		_add_shelf(tiles, shelf[0], shelf[1])
	for route in CAUSEWAYS:
		_add_route(tiles, route[0], route[1], route[2])
	# The training scene owns its paving. Meet its apron and east exit without
	# laying another render surface or floor collider over either entrance.
	for x in range(-9, 10):
		for z in range(15, 31):
			tiles.erase(Vector2i(x, z))
	for x in range(-3, 4):
		for z in range(9, 12):
			tiles[Vector2i(x, z)] = true
		for z in range(12, 15):
			tiles.erase(Vector2i(x, z))
	return tiles

static func surface_at(cell: Vector2i) -> Ground:
	var point := Vector2(cell)
	if point.length() < 8.4 or (absi(cell.x) <= 3 and cell.y >= 4 and cell.y <= 11):
		return Ground.STONE
	if Vector2(27, 0).distance_to(point) < 11.5 or Vector2(-2, -27).distance_to(point) < 10.9:
		return Ground.STONE
	if Vector2(29, -27).distance_to(point) < 8.9 or Vector2(10, -44).distance_to(point) < 4.2:
		return Ground.STONE
	if Vector2(VEIL.x, VEIL.z).distance_to(point) < 4.9 or Vector2(HOLLOW.x, HOLLOW.z).distance_to(point) < 3.5:
		return Ground.STONE
	if on_route(point, CAUSEWAYS):
		return Ground.STONE
	if on_route(point, TRAILS):
		return Ground.PATH
	if point.x < -14.0 and point.y > -19.0:
		return Ground.WOODLAND
	return Ground.MEADOW

static func on_route(point: Vector2, routes: Array) -> bool:
	for route in routes:
		var nearest := Geometry2D.get_closest_point_to_segment(point, route[0], route[1])
		if point.distance_squared_to(nearest) < float(route[2]) ** 2:
			return true
	return false

static func _add_shelf(tiles: Dictionary[Vector2i, bool], center: Vector2, radii: Vector2):
	for x in range(floori(center.x - radii.x - 1), ceili(center.x + radii.x + 1)):
		for z in range(floori(center.y - radii.y - 1), ceili(center.y + radii.y + 1)):
			var vector := (Vector2(x, z) - center) / radii
			var angle := vector.angle()
			var edge := 1.0 + sin(angle * 5.0 + center.x * 0.14) * 0.065 + sin(angle * 9.0 + center.y * 0.15) * 0.032
			if vector.length_squared() < edge * edge:
				tiles[Vector2i(x, z)] = true

static func _add_route(tiles: Dictionary[Vector2i, bool], start: Vector2, end: Vector2, radius: float):
	for x in range(floori(minf(start.x, end.x) - radius), ceili(maxf(start.x, end.x) + radius) + 1):
		for z in range(floori(minf(start.y, end.y) - radius), ceili(maxf(start.y, end.y) + radius) + 1):
			var point := Vector2(x, z)
			if point.distance_squared_to(Geometry2D.get_closest_point_to_segment(point, start, end)) < radius * radius:
				tiles[Vector2i(x, z)] = true
