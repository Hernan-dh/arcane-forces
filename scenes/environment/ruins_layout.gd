extends Resource
## Rasterizes the authored shelves, stone routes and trails on the shared unit grid.

const Route = preload("res://scenes/environment/terrain_route.gd")
const Site = preload("res://scenes/environment/ruins_site.gd")

enum Ground { STONE, MEADOW, WOODLAND, PATH }

# Rect2.position is the shelf center. Rect2.size stores the two shoreline radii.
@export var shelves: Array[Rect2]
@export var causeways: Array[Route]
@export var trails: Array[Route]
# Each vector stores center X, center Z and radius.
@export var stone_circles: PackedVector3Array
@export var stone_approach: Rect2i
@export var woodland_bounds: Rect2i
# Test in insertion order so the lake can take precedence over the wider bastion bounds.
@export var regions: Dictionary[String, Rect2]
@export var default_region := "Central Sanctum"

func region_at(point: Vector2) -> String:
	for title in regions:
		var bounds := regions[title]
		if point.x > bounds.position.x and point.x < bounds.end.x \
				and point.y > bounds.position.y and point.y < bounds.end.y:
			return title
	return default_region

func generate(grid: Node3D, sites: Array[Site], occupied: Dictionary[Vector2i, bool],
		approach: Dictionary[Vector2i, bool]) -> Dictionary[Vector2i, int]:
	var cells: Dictionary[Vector2i, int] = {}
	var origins: Dictionary[StringName, Vector2] = {}
	for shelf in shelves:
		_add_shelf(cells, shelf.position, shelf.size)
	for site in sites:
		var point := grid.to_local(site.global_position)
		origins[site.name] = Vector2(point.x, point.z)
		if site.shelf_radii != Vector2.ZERO:
			_add_shelf(cells, origins[site.name], site.shelf_radii)
	# Keep insertion order so the existing seeded terrain dressing stays stable.
	for route in causeways:
		_add_route(cells, route, route.endpoint(origins))
	for cell in occupied:
		cells.erase(cell)
	for cell in approach:
		cells[cell] = Ground.STONE

	var paved := stone_circles.duplicate()
	for site in sites:
		var point := origins[site.name] + site.paving_offset
		if site.paved_radius > 0.0:
			paved.append(Vector3(point.x, point.y, site.paved_radius))
	for cell in cells:
		cells[cell] = _ground_at(cell, paved, origins)
	return cells

func _ground_at(cell: Vector2i, paved: PackedVector3Array, origins: Dictionary[StringName, Vector2]) -> Ground:
	if stone_approach.has_point(cell):
		return Ground.STONE
	var point := Vector2(cell)
	for circle in paved:
		if Vector2(circle.x, circle.y).distance_to(point) < circle.z:
			return Ground.STONE
	for route in causeways:
		if route.contains(point, route.endpoint(origins)):
			return Ground.STONE
	for route in trails:
		if route.contains(point, route.endpoint(origins)):
			return Ground.PATH
	return Ground.WOODLAND if woodland_bounds.has_point(cell) else Ground.MEADOW

static func _add_shelf(tiles: Dictionary[Vector2i, int], center: Vector2, radii: Vector2):
	for x in range(floori(center.x - radii.x - 1), ceili(center.x + radii.x + 1)):
		for z in range(floori(center.y - radii.y - 1), ceili(center.y + radii.y + 1)):
			var vector := (Vector2(x, z) - center) / radii
			var angle := vector.angle()
			var edge := 1.0 + sin(angle * 5.0 + center.x * 0.14) * 0.065 + sin(angle * 9.0 + center.y * 0.15) * 0.032
			if vector.length_squared() < edge * edge:
				tiles[Vector2i(x, z)] = Ground.MEADOW

static func _add_route(tiles: Dictionary[Vector2i, int], route: Route, finish: Vector2):
	var start := route.start
	var radius := route.radius
	for x in range(floori(minf(start.x, finish.x) - radius), ceili(maxf(start.x, finish.x) + radius) + 1):
		for z in range(floori(minf(start.y, finish.y) - radius), ceili(maxf(start.y, finish.y) + radius) + 1):
			var point := Vector2(x, z)
			if route.contains(point, finish):
				tiles[Vector2i(x, z)] = Ground.STONE
