class_name PlacementRules
extends RefCounted
## Freie Platzierung wie im alten Spiel (spiel.js: canBuild, towerAtPoint).
## Alle Punkte sind Godot-Bodenpunkte (x, z) in Metern. Die Pfadecken und der Basispunkt
## kommen aus GameData (path_corners_world / base_point_world).

const REASON_NO_SPACE := "Dort ist kein Platz zum Bauen."
const REASON_OUTSIDE := "Zu nah am Spielfeldrand."
const REASON_PATH := "Zu nah am Pfad."
const REASON_BASE := "Zu nah an Echo Base."
const REASON_TOWER := "Zu nah an einem anderen Turm."


## Abstand eines Punktes zur Strecke a-b.
static func dist_to_segment(point: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var length_sq := ab.length_squared()
	var t := 0.0
	if length_sq > 0.0:
		t = clampf((point - a).dot(ab) / length_sq, 0.0, 1.0)
	return point.distance_to(a + ab * t)


## Kleinster Abstand zu allen Pfadabschnitten.
static func dist_to_path(point: Vector2, corners: Array[Vector2]) -> float:
	var best := INF
	for i in range(corners.size() - 1):
		best = minf(best, dist_to_segment(point, corners[i], corners[i + 1]))
	return best


## True, wenn der Punkt den Mindestabstand zum Spielfeldrand einhält.
static func is_inside_board(point: Vector2, half_extents: Vector2 = GameData.BOARD_HALF, margin: float = GameData.EDGE_MARGIN) -> bool:
	return absf(point.x) <= half_extents.x - margin and absf(point.y) <= half_extents.y - margin


## Prüft alle Platzierungsregeln. Leerer Text bedeutet: Platz ist frei.
## Sonst steht dort der Grund (für Meldungen und Tests).
## blocked_rects sind zusätzliche Sperrflächen auf dem Spielfeld (x, z, Breite, Tiefe).
static func check(point: Vector2, tower_positions: Array[Vector2], corners: Array[Vector2], base_point: Vector2, half_extents: Vector2 = GameData.BOARD_HALF, blocked_rects: Array[Rect2] = []) -> String:
	if not is_inside_board(point, half_extents):
		return REASON_OUTSIDE
	if dist_to_path(point, corners) < GameData.PATH_CLEARANCE:
		return REASON_PATH
	if point.distance_to(base_point) < GameData.BASE_CLEARANCE:
		return REASON_BASE
	for rect in blocked_rects:
		if rect.has_point(point):
			return REASON_BASE
	for tower_position in tower_positions:
		if point.distance_to(tower_position) < GameData.TOWER_SPACING:
			return REASON_TOWER
	return ""


static func can_place(point: Vector2, tower_positions: Array[Vector2], corners: Array[Vector2], base_point: Vector2, half_extents: Vector2 = GameData.BOARD_HALF, blocked_rects: Array[Rect2] = []) -> bool:
	return check(point, tower_positions, corners, base_point, half_extents, blocked_rects).is_empty()


## Index des Turms unter dem Klickpunkt oder -1 (spiel.js: towerAtPoint).
## Bei gleichem Abstand gewinnt der später gebaute Turm, wie im Original.
static func tower_index_at(point: Vector2, tower_positions: Array[Vector2], pick_radius: float = GameData.PICK_RADIUS) -> int:
	var best := -1
	var best_distance := pick_radius
	for i in tower_positions.size():
		var distance := point.distance_to(tower_positions[i])
		if distance <= best_distance:
			best_distance = distance
			best = i
	return best
