extends TestCase
## Tests for the free tower placement rules from the old spiel.js.

var _corners: Array[Vector2]
var _base: Vector2


func before_each() -> void:
	_corners = GameData.path_corners_world()
	_base = GameData.base_point_world()


func _px(x_px: float, y_px: float) -> Vector2:
	return GameData.world_from_px(Vector2(x_px, y_px))


func _check_at(x_px: float, y_px: float, towers: Array[Vector2] = []) -> String:
	return PlacementRules.check(_px(x_px, y_px), towers, _corners, _base)


func test_dist_to_segment_and_path() -> void:
	check_almost_eq(PlacementRules.dist_to_segment(Vector2(0.0, 5.0), Vector2(-10.0, 0.0), Vector2(10.0, 0.0)), 5.0)
	check_almost_eq(PlacementRules.dist_to_segment(Vector2(15.0, 0.0), Vector2(-10.0, 0.0), Vector2(10.0, 0.0)), 5.0)
	check_almost_eq(PlacementRules.dist_to_segment(Vector2(5.0, 0.0), Vector2(0.0, 0.0), Vector2(0.0, 0.0)), 5.0)
	# 80 old pixels beside the vertical path segment x = 340 -> 3.0 m.
	check_almost_eq(PlacementRules.dist_to_path(_px(420.0, 300.0), _corners), 3.0, 0.001)
	check_almost_eq(PlacementRules.dist_to_path(_px(340.0, 300.0), _corners), 0.0, 0.001)
	# 10 old pixels below the horizontal path segment y = 460 -> 0.375 m.
	check_almost_eq(PlacementRules.dist_to_path(_px(500.0, 470.0), _corners), 0.375, 0.001)


func test_open_snow_is_a_valid_build_position() -> void:
	check_eq(_check_at(420.0, 300.0), "")
	check(PlacementRules.can_place(_px(420.0, 300.0), [], _corners, _base))
	check(PlacementRules.can_place(_px(25.0, 300.0), [], _corners, _base), "just inside the edge margin")
	check_eq(_check_at(700.0, 300.0), "")


func test_rejects_positions_too_close_to_the_path() -> void:
	# 20 old pixels left of the vertical path segment x = 340 (limit 35).
	check_eq(_check_at(360.0, 300.0), PlacementRules.REASON_PATH)
	check(not PlacementRules.can_place(_px(360.0, 300.0), [], _corners, _base))
	check_eq(_check_at(376.0, 300.0), "", "35+ old pixels beside the path are allowed")
	check_eq(_check_at(500.0, 440.0), PlacementRules.REASON_PATH, "20 px above the segment y = 460")


func test_rejects_positions_outside_the_edge_margin() -> void:
	check_eq(_check_at(12.0, 300.0), PlacementRules.REASON_OUTSIDE)
	check_eq(_check_at(950.0, 300.0), PlacementRules.REASON_OUTSIDE)
	check_eq(_check_at(500.0, 10.0), PlacementRules.REASON_OUTSIDE)
	check_eq(_check_at(500.0, 630.0), PlacementRules.REASON_OUTSIDE)


func test_rejects_positions_too_close_to_echo_base() -> void:
	# 50 old pixels from the base entrance (limit 52), 40 px away from the path.
	check_eq(_check_at(910.0, 500.0), PlacementRules.REASON_BASE)
	check(PlacementRules.can_place(_px(905.0, 500.0), [], _corners, _base), "53 px from the base is allowed")


func test_rejects_positions_too_close_to_another_tower() -> void:
	var towers: Array[Vector2] = [_px(420.0, 300.0)]
	check_eq(_check_at(455.0, 300.0, towers), PlacementRules.REASON_TOWER, "35 px < 38 px spacing")
	check_eq(_check_at(460.0, 300.0, towers), "", "40 px spacing is allowed")


func test_tower_index_at_picks_the_nearest_tower_within_pick_radius() -> void:
	var towers: Array[Vector2] = [_px(420.0, 300.0), _px(460.0, 300.0)]
	check_eq(PlacementRules.tower_index_at(_px(445.0, 305.0), towers), 1, "closest tower wins")
	check_eq(PlacementRules.tower_index_at(_px(430.0, 300.0), towers), 0)
	check_eq(PlacementRules.tower_index_at(_px(480.0, 300.0), towers), 1, "within 27 px pick radius")
	check_eq(PlacementRules.tower_index_at(_px(600.0, 300.0), towers), -1, "far away clicks select nothing")
	check_eq(PlacementRules.tower_index_at(_px(420.0, 300.0), []), -1)
	# 30 old pixels away: outside the 27 px pick radius, even though it is near the tower.
	check_eq(PlacementRules.tower_index_at(_px(390.0, 300.0), towers), -1)
	# Custom pick radius still works.
	check_eq(PlacementRules.tower_index_at(_px(390.0, 300.0), towers, 1.5), 0)
