extends RefCounted

const SIDES := 24

## Each horizontal profile is height, x radius, z radius, and z offset.
static func loft(profiles: Array[Vector4]) -> ArrayMesh:
	var rows: Array[PackedVector3Array] = []
	for profile in profiles:
		var row := PackedVector3Array()
		for i in range(SIDES + 1):
			var angle := TAU * i / SIDES
			row.append(Vector3(sin(angle) * profile.y, profile.x, profile.w + cos(angle) * profile.z))
		rows.append(row)
	return surface(rows, true)

## A round or oval binding that follows a curved edge.
static func binding(path: PackedVector3Array, radii: PackedVector2Array, loop := false) -> ArrayMesh:
	var rows: Array[PackedVector3Array] = []
	var last := path.size() - 1
	for i in path.size():
		var before := (i - 1 + path.size()) % path.size() if loop else maxi(i - 1, 0)
		var after := (i + 1) % path.size() if loop else mini(i + 1, last)
		var tangent := (path[after] - path[before]).normalized()
		var across := tangent.cross(Vector3.BACK).normalized()
		var front := across.cross(tangent)
		var radius := radii[i] if radii.size() > 1 else radii[0]
		var row := PackedVector3Array()
		for side in range(9):
			var angle := TAU * side / 8.0
			row.append(path[i] + across * (sin(angle) * radius.x) + front * (cos(angle) * radius.y))
		rows.append(row)
	if loop:
		rows.append(rows[0])
	return surface(rows, true, false, loop)

static func surface(rows: Array[PackedVector3Array], wrap_columns := false, reverse := false, wrap_rows := false) -> ArrayMesh:
	var surface_tool := SurfaceTool.new()
	surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last_row := rows.size() - 1
	var last_column := rows[0].size() - 1
	for row in rows.size():
		var before := _previous(row, last_row, wrap_rows)
		var after := _next(row, last_row, wrap_rows)
		for column in rows[row].size():
			var across := rows[row][_next(column, last_column, wrap_columns)] \
				- rows[row][_previous(column, last_column, wrap_columns)]
			var along := rows[after][column] - rows[before][column]
			var normal := across.cross(along).normalized()
			surface_tool.set_normal(-normal if reverse else normal)
			surface_tool.set_uv(Vector2(float(column) / last_column, float(row) / last_row))
			surface_tool.add_vertex(rows[row][column])
	var columns := last_column + 1
	for row in last_row:
		for column in last_column:
			var corner := row * columns + column
			var a := corner
			var b := corner + columns
			var c := corner + 1
			var d := b + 1
			for index: int in ([a, c, b, b, c, d] if reverse else [a, b, c, b, d, c]):
				surface_tool.add_index(index)
	return surface_tool.commit()

static func _previous(index: int, last: int, wrap: bool) -> int:
	return last - 1 if index == 0 and wrap else maxi(index - 1, 0)

static func _next(index: int, last: int, wrap: bool) -> int:
	return 1 if index == last and wrap else mini(index + 1, last)
