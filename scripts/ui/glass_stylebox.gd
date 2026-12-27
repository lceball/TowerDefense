class_name GlassStyleBox
extends StyleBox
## Native StyleBox im Stil der alten Glas-Docks (index.html/CSS):
## Verlauf oben -> unten, runde Ecken, Rand, weicher Schatten, Innen-Highlight,
## optional Glow (ausgewählte Karte) und linker Akzentbalken (Primärbutton).
## Alles wird prozedural über den RenderingServer gezeichnet; keine Texturen nötig.

var fill_top: Color = Color(0.067, 0.110, 0.169, 0.90)
var fill_bottom: Color = Color(0.035, 0.067, 0.110, 0.86)
var border_color: Color = Color(0.486, 0.659, 0.831, 0.28)
var border_width: float = 1.0
var corner_radius: float = 14.0
var shadow_color: Color = Color(0.008, 0.031, 0.063, 0.38)
var shadow_size: float = 16.0
var shadow_offset: Vector2 = Vector2(0.0, 7.0)
var glow_color: Color = Color(0.0, 0.0, 0.0, 0.0)
var glow_size: float = 0.0
var highlight_color: Color = Color(1.0, 1.0, 1.0, 0.07)
var accent_left_color: Color = Color(0.0, 0.0, 0.0, 0.0)
var accent_left_width: float = 3.0
var accent_top_color: Color = Color(0.0, 0.0, 0.0, 0.0)
var accent_top_width: float = 3.0
## Optionale abgeschrägte Ecken für die Sci-Fi-Konsolenoptik (0 = klassisch rund).
## Bitmaske: 1 = oben links, 2 = oben rechts, 4 = unten rechts, 8 = unten links.
var chamfer: float = 0.0
var chamfer_mask: int = 0
## Dezente horizontale Scanlinien für die Frostline-Platten (0 = aus).
var scanline_alpha: float = 0.0
var scanline_gap: float = 6.0

const CORNER_SEGMENTS := 6
const SHADOW_LAYERS := 5


func _draw(canvas_item: RID, rect: Rect2) -> void:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var radius := clampf(corner_radius, 0.0, minf(rect.size.x, rect.size.y) * 0.5)

	# 1. Weicher Schein nach außen (z. B. ausgewählte Einheitenkarte).
	if glow_color.a > 0.0 and glow_size > 0.0:
		for i in SHADOW_LAYERS:
			var t := float(i + 1) / float(SHADOW_LAYERS)
			var grow := glow_size * t
			_draw_filled_polygon(canvas_item, _panel_points(rect.grow(grow), radius + grow, grow), _with_alpha(glow_color, glow_color.a * 0.20))

	# 2. Weicher Schlagschatten (CSS: 0 10px 30px rgba(2, 8, 16, .38)).
	if shadow_color.a > 0.0 and shadow_size > 0.0:
		for i in SHADOW_LAYERS:
			var t := float(i + 1) / float(SHADOW_LAYERS)
			var grow := shadow_size * t
			var layer_rect := Rect2(rect.position + shadow_offset * (0.35 + 0.65 * t), rect.size).grow(grow)
			_draw_filled_polygon(canvas_item, _panel_points(layer_rect, radius + grow, grow), _with_alpha(shadow_color, shadow_color.a * 0.19))

	# 3. Körper mit Verlauf.
	var body_points := _panel_points(rect, radius, 0.0)
	if fill_top.a > 0.0 or fill_bottom.a > 0.0:
		var colors := PackedColorArray()
		colors.resize(body_points.size())
		for i in body_points.size():
			var t := clampf((body_points[i].y - rect.position.y) / rect.size.y, 0.0, 1.0)
			colors[i] = fill_top.lerp(fill_bottom, t)
		RenderingServer.canvas_item_add_polygon(canvas_item, body_points, colors)

	# 3b. Optionale Scanlinien (Feldterminal-Optik), nur innerhalb der Plattenfläche.
	if scanline_alpha > 0.0 and rect.size.y > 12.0 and scanline_gap >= 2.0:
		var line_color := Color(border_color.r, border_color.g, border_color.b, scanline_alpha)
		var sy := rect.position.y + 3.0
		while sy < rect.end.y - 3.0:
			RenderingServer.canvas_item_add_rect(canvas_item, Rect2(rect.position.x + 2.0, sy, rect.size.x - 4.0, 1.0), line_color)
			sy += scanline_gap

	# 4. Innen-Highlight: weicher Glas-Schein im oberen Bereich und helle Oberkante.
	if highlight_color.a > 0.0 and rect.size.y > 10.0:
		var band_w := rect.size.x - radius * 2.0 - border_width * 2.0
		var band_h := minf(rect.size.y * 0.42, 34.0)
		if band_w > 2.0 and band_h > 2.0:
			var bx0 := rect.position.x + radius + border_width
			var by0 := rect.position.y + border_width
			var quad := PackedVector2Array([
				Vector2(bx0, by0), Vector2(bx0 + band_w, by0),
				Vector2(bx0 + band_w, by0 + band_h), Vector2(bx0, by0 + band_h),
			])
			var sheen := PackedColorArray([
				_with_alpha(highlight_color, highlight_color.a * 1.6),
				_with_alpha(highlight_color, highlight_color.a * 1.6),
				_with_alpha(highlight_color, 0.0),
				_with_alpha(highlight_color, 0.0),
			])
			RenderingServer.canvas_item_add_polygon(canvas_item, quad, sheen)
	if highlight_color.a > 0.0 and radius > 0.25:
		var highlight_points := PackedVector2Array()
		for point in body_points:
			if point.y <= rect.position.y + radius + 0.01:
				highlight_points.append(Vector2(point.x, point.y + 1.0))
		if highlight_points.size() >= 2:
			_draw_polyline(canvas_item, highlight_points, _with_alpha(highlight_color, minf(highlight_color.a * 2.2, 0.85)), 1.0)

	# 5. Rand.
	if border_width > 0.0 and border_color.a > 0.0:
		var outline := _panel_points(rect.grow(-border_width * 0.5), maxf(radius - border_width * 0.5, 0.0), -border_width * 0.5)
		outline.append(outline[0])
		_draw_polyline(canvas_item, outline, border_color, border_width)

	# 6. Linker Akzentbalken (Primärbutton im Hauptmenü: 3 px Gelb).
	if accent_left_color.a > 0.0 and accent_left_width > 0.0:
		var inset := minf(radius * 0.45, rect.size.y * 0.25)
		var bar_rect := Rect2(rect.position.x, rect.position.y + inset, accent_left_width, rect.size.y - inset * 2.0)
		var bar_radius := minf(accent_left_width * 0.5, bar_rect.size.y * 0.5)
		_draw_filled_polygon(canvas_item, _rounded_rect(bar_rect, bar_radius), accent_left_color)

	# 7. Oberer Akzentbalken (z. B. Sieg-/Niederlagekarte, hervorgehobene Karten).
	if accent_top_color.a > 0.0 and accent_top_width > 0.0:
		var inset_x := maxf(radius, 10.0)
		if rect.size.x - inset_x * 2.0 > 4.0:
			var top_rect := Rect2(rect.position.x + inset_x, rect.position.y + border_width + 0.5, rect.size.x - inset_x * 2.0, accent_top_width)
			_draw_filled_polygon(canvas_item, _rounded_rect(top_rect, accent_top_width * 0.5), accent_top_color)


## Liefert den Umriss eines Panels: abgeschrägt (Sci-Fi-Ecken) oder klassisch rund.
## grow_amount vergrößert/verkleinert auch die Schräge (für Schein, Schatten, Rand).
func _panel_points(rect: Rect2, radius: float, grow_amount: float) -> PackedVector2Array:
	if chamfer <= 0.0 or chamfer_mask == 0:
		return _rounded_rect(rect, radius)
	var cut := clampf(chamfer + grow_amount * 0.5, 0.0, minf(rect.size.x, rect.size.y) * 0.42)
	if cut <= 0.25:
		return _rounded_rect(rect, radius)
	var tl := cut if (chamfer_mask & 1) != 0 else 0.0
	var tr := cut if (chamfer_mask & 2) != 0 else 0.0
	var br := cut if (chamfer_mask & 4) != 0 else 0.0
	var bl := cut if (chamfer_mask & 8) != 0 else 0.0
	var x0 := rect.position.x
	var y0 := rect.position.y
	var x1 := rect.end.x
	var y1 := rect.end.y
	var points := PackedVector2Array()
	if tl > 0.0:
		_append_point(points, Vector2(x0, y0 + tl))
		_append_point(points, Vector2(x0 + tl, y0))
	else:
		_append_point(points, Vector2(x0, y0))
	if tr > 0.0:
		_append_point(points, Vector2(x1 - tr, y0))
		_append_point(points, Vector2(x1, y0 + tr))
	else:
		_append_point(points, Vector2(x1, y0))
	if br > 0.0:
		_append_point(points, Vector2(x1, y1 - br))
		_append_point(points, Vector2(x1 - br, y1))
	else:
		_append_point(points, Vector2(x1, y1))
	if bl > 0.0:
		_append_point(points, Vector2(x0 + bl, y1))
		_append_point(points, Vector2(x0, y1 - bl))
	else:
		_append_point(points, Vector2(x0, y1))
	if points.size() > 3 and points[0].distance_squared_to(points[points.size() - 1]) <= 0.0001:
		points.remove_at(points.size() - 1)
	return points


func _draw_filled_polygon(canvas_item: RID, points: PackedVector2Array, color: Color) -> void:
	var colors := PackedColorArray()
	colors.resize(points.size())
	colors.fill(color)
	RenderingServer.canvas_item_add_polygon(canvas_item, points, colors)


func _draw_polyline(canvas_item: RID, points: PackedVector2Array, color: Color, width: float) -> void:
	var colors := PackedColorArray()
	colors.resize(points.size())
	colors.fill(color)
	RenderingServer.canvas_item_add_polyline(canvas_item, points, colors, width, true)


static func _with_alpha(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, clampf(alpha, 0.0, 1.0))


## Hängt einen Punkt an, wenn er nicht mit dem vorherigen zusammenfällt.
## Verhindert doppelte Stützpunkte bei Kreisen (Radius = halbe Kantenlänge).
static func _append_point(points: PackedVector2Array, point: Vector2) -> void:
	if points.is_empty() or points[points.size() - 1].distance_squared_to(point) > 0.0001:
		points.append(point)


## Umriss eines Rechtecks mit runden Ecken, im Uhrzeigersinn ab der linken Kante oben.
static func _rounded_rect(rect: Rect2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var r := clampf(radius, 0.0, minf(rect.size.x, rect.size.y) * 0.5)
	if r <= 0.25:
		_append_point(points, rect.position)
		_append_point(points, Vector2(rect.end.x, rect.position.y))
		_append_point(points, rect.end)
		_append_point(points, Vector2(rect.position.x, rect.end.y))
		return points
	var corners := [
		[Vector2(rect.position.x + r, rect.position.y + r), PI],
		[Vector2(rect.end.x - r, rect.position.y + r), PI * 1.5],
		[Vector2(rect.end.x - r, rect.end.y - r), 0.0],
		[Vector2(rect.position.x + r, rect.end.y - r), PI * 0.5],
	]
	for corner in corners:
		var center: Vector2 = corner[0]
		var start_angle: float = corner[1]
		for i in range(CORNER_SEGMENTS + 1):
			var angle := start_angle + (PI * 0.5) * float(i) / float(CORNER_SEGMENTS)
			_append_point(points, center + Vector2(cos(angle), sin(angle)) * r)
	if points.size() > 3 and points[0].distance_squared_to(points[points.size() - 1]) <= 0.0001:
		points.remove_at(points.size() - 1)
	return points
