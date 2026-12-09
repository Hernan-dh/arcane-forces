extends Resource
## A strip of constant radius between two points in the sanctum grid.

@export var start: Vector2
@export var end: Vector2
@export_range(0.1, 30.0, 0.05) var radius := 1.0
@export var end_site: StringName

func endpoint(sites: Dictionary[StringName, Vector2]) -> Vector2:
	return end + sites.get(end_site, Vector2.ZERO)

func contains(point: Vector2, finish: Vector2) -> bool:
	var nearest := Geometry2D.get_closest_point_to_segment(point, start, finish)
	return point.distance_squared_to(nearest) < radius * radius
