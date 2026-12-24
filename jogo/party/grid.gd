class_name Grid
extends RefCounted
## Por onde dá para andar. Quadradinhos de 8 px, montados a partir dos objetos da fase.

const CELL := 8.0
## Folga em volta dos móveis, do tamanho de meio pé.
const MARGIN := Vector2(5, 3)

var area: Rect2
var _astar := AStarGrid2D.new()


func build(bodies: Array[Node], floor_area: Rect2) -> void:
	area = floor_area
	_astar.region = Rect2i(0, 0, 80, 46)
	_astar.cell_size = Vector2(CELL, CELL)
	_astar.offset = Vector2(CELL, CELL) / 2.0
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.update()
	var blocks: Array[Rect2] = []
	for body in bodies:
		for child in body.get_children():
			if child is CollisionShape2D and child.shape is RectangleShape2D:
				var size: Vector2 = child.shape.size
				blocks.append(Rect2(child.global_position - size / 2.0, size).grow_individual(MARGIN.x, MARGIN.y, MARGIN.x, MARGIN.y))
	for y in _astar.region.size.y:
		for x in _astar.region.size.x:
			var center := (Vector2(x, y) + Vector2(0.5, 0.5)) * CELL
			var solid := not area.has_point(center)
			for block in blocks:
				if block.has_point(center):
					solid = true
					break
			_astar.set_point_solid(Vector2i(x, y), solid)


func is_free(point: Vector2) -> bool:
	var cell := _cell(point)
	return _astar.is_in_boundsv(cell) and not _astar.is_point_solid(cell)


## O ponto livre mais perto, para quem está encostado num móvel.
func nearest_free(point: Vector2) -> Vector2:
	if is_free(point):
		return point
	var origin := _cell(point)
	for ring in range(1, 12):
		var best := Vector2.INF
		for y in range(-ring, ring + 1):
			for x in range(-ring, ring + 1):
				if maxi(absi(x), absi(y)) != ring:
					continue
				var cell := origin + Vector2i(x, y)
				if _astar.is_in_boundsv(cell) and not _astar.is_point_solid(cell):
					var place := _astar.get_point_position(cell)
					if place.distance_squared_to(point) < best.distance_squared_to(point):
						best = place
		if best != Vector2.INF:
			return best
	return area.get_center()


func path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var start := nearest_free(from)
	var finish := nearest_free(to)
	if line_clear(start, finish):
		return PackedVector2Array([to])
	var points := _astar.get_point_path(_cell(start), _cell(finish), true)
	var result := PackedVector2Array()
	# Quem estava sentado sai primeiro de trás do móvel.
	if start != from:
		result.append(start)
	var anchor := start
	# Corta caminho enquanto der para ir em linha reta.
	for i in range(1, points.size()):
		if not line_clear(anchor, points[i]):
			anchor = points[i - 1]
			result.append(anchor)
	result.append(to)
	return result


func line_clear(a: Vector2, b: Vector2) -> bool:
	var steps := int(a.distance_to(b) / 4.0) + 1
	for i in steps + 1:
		if not is_free(a.lerp(b, float(i) / float(steps))):
			return false
	return true


func random_free(rng: RandomNumberGenerator, inside: Rect2 = Rect2()) -> Vector2:
	var zone := inside if inside.has_area() else area
	for i in 40:
		var point := Vector2(rng.randf_range(zone.position.x, zone.end.x), rng.randf_range(zone.position.y, zone.end.y))
		if is_free(point):
			return point
	return nearest_free(zone.get_center())


func _cell(point: Vector2) -> Vector2i:
	return Vector2i((point / CELL).floor()).clamp(Vector2i.ZERO, _astar.region.size - Vector2i.ONE)
