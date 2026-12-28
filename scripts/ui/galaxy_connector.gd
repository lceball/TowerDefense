class_name GalaxyConnector
extends Control
## 2D-Holo-Overlay ueber der 3D-Projektion:
##  - animierte Verbindungslinie vom gewaehlten Missionspunkt: kurze radiale Speiche
##    auf die Orbit-Schiene (AUSSERHALB der Planetenscheibe), Bogen entlang der Schiene,
##    weiche Bezier-Kurve zum Kartenanker. Kein Segment kreuzt die Kugel.
##  - Marker-Retikel (Auswahlring, Eckklammern, Koordinaten-Tag), Schloss-Symbole,
##    Abschluss-Haken, Hover-Tooltip mit Missionsinfo bzw. Freischalthinweis.
## Alle Koordinaten sind logische UI-Pixel (1280x720 Design, expand-faehig).

const RAIL_PAD := 34.0
const TOOLTIP_BG := Color(4.0 / 255.0, 12.0 / 255.0, 22.0 / 255.0, 0.96)
const TOOLTIP_BORDER := Color(0.50, 0.82, 1.0, 0.46)
const CYAN := Color(0.62, 0.92, 1.0)
const ICE := Color(0.70, 0.92, 1.0)
const WHITE := Color(0.95, 0.99, 1.0)
const WARM := Color(1.0, 0.78, 0.46)
const MOSS := Color(0.52, 0.92, 0.72)
const SLATE := Color(0.62, 0.70, 0.80)
const DARK_INK := Color(0.010, 0.040, 0.085)

var _font_title: Font
var _font_label: Font
var _font_small: Font
var _font_num: Font

var _time := 0.0
var _markers: Array[Dictionary] = []
var _tooltip: Dictionary = {}
var _right_limit := 0.0
var _disc_center := Vector2.ZERO
var _disc_radius := 0.0

var _active := false
var _alpha := 0.0
var _reveal := 0.0
var _marker_pos := Vector2.ZERO
var _planet_center := Vector2(568, 320)
var _planet_radius := 170.0
var _card_anchor := Vector2(864, 150)
var _path_cache: PackedVector2Array = PackedVector2Array()
var _path_cache_valid := false
var _path_lengths: PackedFloat32Array = PackedFloat32Array()
var _path_total := 0.0
var _arc_start_index := 2
var _rail_start_angle := 0.0
var _rail_end_angle := 0.0
var _rail_radius := 200.0
var _pulse_count := 4


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font_title = UIStyle.display_font(700)
	_font_label = UIStyle.body_font(600)
	_font_small = UIStyle.body_font(500)
	_font_num = UIStyle.display_font(700)


# --- Datenzufuhr von GalaxySelection ---------------------------------------

func set_marker_entries(entries: Array[Dictionary], hovered: Dictionary, right_limit: float, disc_center: Vector2 = Vector2.ZERO, disc_radius: float = 0.0) -> void:
	_markers = entries
	_tooltip = hovered
	_right_limit = right_limit
	_disc_center = disc_center
	_disc_radius = disc_radius if disc_radius > 1.0 else 0.0
	queue_redraw()


func set_connector(active: bool, marker_pos: Vector2, center: Vector2, radius: float, card_anchor: Vector2) -> void:
	if active:
		if not _active:
			_reveal = 0.0
			_alpha = maxf(_alpha, 0.25)
		_marker_pos = marker_pos
		_planet_center = center
		_planet_radius = maxf(radius, 8.0)
		_card_anchor = card_anchor
		_path_cache_valid = false
	_active = active
	queue_redraw()


func reset_connector() -> void:
	_active = false
	_alpha = 0.0
	_reveal = 0.0
	_path_cache_valid = false
	queue_redraw()


func set_reveal(progress: float) -> void:
	_reveal = clampf(progress, 0.0, 1.0)
	queue_redraw()


func get_connector_reveal() -> float:
	return _reveal


func get_connector_alpha() -> float:
	return _alpha


func build_path() -> PackedVector2Array:
	if _path_cache_valid:
		return _path_cache
	_path_cache = PackedVector2Array()
	_path_cache_valid = true
	_path_lengths = PackedFloat32Array()
	_path_total = 0.0
	var c := _planet_center
	var rail := _planet_radius + RAIL_PAD
	_rail_radius = rail
	var to_marker := _marker_pos - c
	if to_marker.length() < 0.5:
		to_marker = Vector2(0.0, -1.0)
	var start_angle := to_marker.angle()
	var to_card := _card_anchor - c
	var end_angle := atan2(to_card.y, maxf(to_card.x, 1.0))
	end_angle = clampf(end_angle, -0.74, 0.74)
	var delta := wrapf(end_angle - start_angle, -PI, PI)
	_rail_start_angle = start_angle
	_rail_end_angle = start_angle + delta
	var ring_start := c + Vector2.from_angle(start_angle) * rail
	var ring_end := c + Vector2.from_angle(start_angle + delta) * rail
	var dense := PackedVector2Array()
	dense.append(_marker_pos)
	dense.append(ring_start)
	# Bogen entlang der Orbit-Schiene (ausserhalb der Kugel).
	var samples := 26
	for i in range(1, samples + 1):
		var a := start_angle + delta * float(i) / float(samples)
		dense.append(c + Vector2.from_angle(a) * rail)
	_arc_start_index = 2
	# Weiche Bezier-Kurve von der Schiene zum Kartenanker.
	var radial_end := (ring_end - c).normalized()
	var tangent := Vector2(-radial_end.y, radial_end.x) * (1.0 if delta >= 0.0 else -1.0)
	var control_a := ring_end + tangent * 34.0 + radial_end * 14.0
	var control_b := _card_anchor - Vector2(maxf(60.0, absf(_card_anchor.x - c.x) * 0.34), 0.0)
	var bez := 14
	for i in range(1, bez + 1):
		var t := float(i) / float(bez)
		var p := _cubic(ring_end, control_a, control_b, _card_anchor, t)
		# Sicherheitsklammer: alle Kurvenpunkte bleiben ausserhalb der Planetenscheibe.
		var from_c := p - c
		if from_c.length() < rail - 2.0 and i < bez:
			p = c + from_c.normalized() * (rail - 2.0)
		dense.append(p)
	_path_cache = dense
	_path_lengths.resize(dense.size())
	_path_total = 0.0
	for i in dense.size():
		if i > 0:
			_path_total += dense[i - 1].distance_to(dense[i])
		_path_lengths[i] = _path_total
	return _path_cache


func _cubic(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var u := 1.0 - t
	return p0 * (u * u * u) + p1 * (3.0 * u * u * t) + p2 * (3.0 * u * t * t) + p3 * (t * t * t)


func path_prefix(t: float) -> PackedVector2Array:
	var path := build_path()
	var out := PackedVector2Array()
	if path.is_empty():
		return out
	if t >= 0.999:
		return path
	if t <= 0.0:
		out.append(path[0])
		return out
	var target_len := _path_total * clampf(t, 0.0, 1.0)
	out.append(path[0])
	for i in range(1, path.size()):
		if _path_lengths[i] <= target_len:
			out.append(path[i])
		else:
			var seg_prev := _path_lengths[i - 1]
			var seg_len := maxf(_path_lengths[i] - seg_prev, 0.0001)
			var f := clampf((target_len - seg_prev) / seg_len, 0.0, 1.0)
			out.append(path[i - 1].lerp(path[i], f))
			break
	return out


func point_along(t: float) -> Vector2:
	var prefix := path_prefix(t)
	if prefix.is_empty():
		return _marker_pos
	return prefix[prefix.size() - 1]


# --- Animation -------------------------------------------------------------

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	var target := 1.0 if _active else 0.0
	_alpha = move_toward(_alpha, target, delta * 4.8)
	if _active:
		_reveal = move_toward(_reveal, 1.0, delta * 1.75)
	else:
		_reveal = move_toward(_reveal, 0.0, delta * 3.8)
	_path_cache_valid = false
	queue_redraw()


# --- Zeichnen --------------------------------------------------------------

func _draw() -> void:
	var view_rect := Rect2(Vector2.ZERO, size)
	for m in _markers:
		_draw_marker_accent(m, view_rect)
	if _alpha > 0.01 and _reveal > 0.005:
		_draw_connector()
	if not _tooltip.is_empty() and _right_limit > 0.0:
		_draw_tooltip(view_rect)


func _draw_marker_accent(m: Dictionary, view_rect: Rect2) -> void:
	var pos: Vector2 = m.get("pos", Vector2(-9999, -9999))
	var fade := float(m.get("fade", 0.0))
	var reveal := float(m.get("reveal", 0.0))
	if reveal <= 0.02 or fade <= 0.02:
		return
	if not view_rect.grow(36.0).has_point(pos):
		return
	var sel := bool(m.get("selected", false))
	var hov := bool(m.get("hovered", false))
	var status := str(m.get("status", GalaxyPlanetData.STATUS_AVAILABLE))
	# 2D-Akzente (Ring, Schloss, Tag) frueher ausblenden als das 3D-Modell: so
	# haengen Schloss oder Beschriftung nie ueber den Planetenrand hinaus.
	var limb := 1.0
	if _disc_radius > 1.0:
		var margin := _disc_radius - pos.distance_to(_disc_center)
		limb = smoothstep(_disc_radius * 0.02, _disc_radius * 0.18, margin)
	var a := clampf(fade, 0.0, 1.0) * smoothstep(0.0, 0.55, reveal) * limb
	var col := ICE
	if status == GalaxyPlanetData.STATUS_COMPLETED:
		col = MOSS
	elif status == GalaxyPlanetData.STATUS_LOCKED:
		col = SLATE

	if sel:
		# Rotierender Segmentring + Eckklammern + Koordinaten-Tag.
		var r := 18.0
		var rot := _time * 0.75
		for i in 4:
			var a0 := rot + float(i) * TAU / 4.0 + 0.22
			draw_arc(pos, r, a0, a0 + TAU / 4.0 - 0.44, 10, Color(0.88, 0.97, 1.0, 0.95 * a), 2.0, true)
		draw_arc(pos, r + 5.5, 0.0, TAU, 36, Color(CYAN.r, CYAN.g, CYAN.b, 0.24 * a), 1.0, true)
		draw_circle(pos, r + 9.0, Color(0.10, 0.36, 0.58, 0.12 * a))
		var tick := 5.5
		for d in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var corner: Vector2 = pos + d * (r + 10.0)
			draw_line(corner, corner - Vector2(d.x * tick, 0), Color(CYAN.r, CYAN.g, CYAN.b, 0.88 * a), 1.5)
			draw_line(corner, corner - Vector2(0, d.y * tick), Color(CYAN.r, CYAN.g, CYAN.b, 0.88 * a), 1.5)
		var coords := str(m.get("coords", ""))
		if not coords.is_empty():
			var text_size := _font_small.get_string_size(coords, HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
			var cpos := pos + Vector2(24.0, -27.0)
			cpos.x = minf(cpos.x, view_rect.size.x - 16.0 - text_size.x - 12.0)
			var tag_rect := Rect2(cpos.x - 6.0, cpos.y - 1.0, text_size.x + 12.0, 15.0)
			draw_rect(tag_rect, Color(DARK_INK.r, DARK_INK.g, DARK_INK.b, 0.82 * a), true)
			draw_rect(tag_rect, Color(CYAN.r, CYAN.g, CYAN.b, 0.42 * a), false, 1.0)
			draw_line(pos + Vector2(13.0, -13.0), Vector2(cpos.x - 2.0, cpos.y + 7.0), Color(CYAN.r, CYAN.g, CYAN.b, 0.48 * a), 1.0)
			draw_string(_font_small, Vector2(cpos.x, cpos.y + 10.0), coords, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.80, 0.94, 1.0, 0.92 * a))
	elif hov:
		draw_arc(pos, 16.0, 0.0, TAU, 30, Color(0.82, 0.95, 1.0, 0.82 * a), 1.4, true)
		for i in 4:
			var a0 := float(i) * TAU / 4.0 + PI * 0.25
			draw_line(pos + Vector2.from_angle(a0) * 13.0, pos + Vector2.from_angle(a0) * 20.0, Color(CYAN.r, CYAN.g, CYAN.b, 0.80 * a), 1.4)

	if status == GalaxyPlanetData.STATUS_LOCKED:
		_draw_lock_badge(pos + Vector2(12.0, 14.0), 9.0, Color(0.76, 0.84, 0.92, 0.90 * a), a)
	elif status == GalaxyPlanetData.STATUS_COMPLETED:
		_draw_check_badge(pos + Vector2(12.0, -13.0), 7.0, MOSS, a)


func _draw_lock_badge(center: Vector2, s: float, color: Color, alpha: float) -> void:
	draw_circle(center, s * 0.95, Color(DARK_INK.r, DARK_INK.g, DARK_INK.b, 0.82 * alpha))
	draw_arc(center, s * 0.95, 0.0, TAU, 20, Color(color.r, color.g, color.b, 0.55 * alpha), 1.0, true)
	var body := Rect2(center.x - s * 0.42, center.y - s * 0.06, s * 0.84, s * 0.62)
	draw_rect(body, color, true)
	draw_arc(center + Vector2(0, -s * 0.10), s * 0.30, PI, TAU, 12, color, maxf(1.2, s * 0.16), true)
	draw_circle(center + Vector2(0, s * 0.22), maxf(0.8, s * 0.10), Color(DARK_INK.r, DARK_INK.g, DARK_INK.b, alpha))


func _draw_check_badge(center: Vector2, r: float, color: Color, alpha: float) -> void:
	draw_circle(center, r, Color(0.03, 0.11, 0.11, 0.88 * alpha))
	draw_arc(center, r, 0.0, TAU, 20, Color(color.r, color.g, color.b, 0.95 * alpha), 1.4, true)
	draw_polyline(PackedVector2Array([
		center + Vector2(-r * 0.42, 0.0),
		center + Vector2(-r * 0.10, r * 0.34),
		center + Vector2(r * 0.46, -r * 0.34),
	]), Color(0.88, 1.0, 0.94, alpha), 1.7, true)


func _draw_connector() -> void:
	var a := _alpha
	var path := build_path()
	if path.size() < 2:
		return
	var full := _reveal >= 0.995
	var prefix := path_prefix(_reveal)
	if prefix.size() >= 2:
		# Mehrschichtige Hologramm-Leitung: dunkle Kontur, weicher Lichthof, Glanzkern.
		draw_polyline(prefix, Color(0.008, 0.030, 0.070, 0.60 * a), 9.0, true)
		draw_polyline(prefix, Color(0.18, 0.62, 1.0, 0.14 * a), 17.0, true)
		draw_polyline(prefix, Color(0.30, 0.78, 1.0, 0.42 * a), 6.0, true)
		draw_polyline(prefix, Color(0.86, 0.97, 1.0, 0.98 * a), 2.1, true)
		# Feine gestrichelte Begleitschiene (technische Datenleitung).
		_draw_dashed_offset(prefix, a)
		# Aufbau-Funke am wachsenden Ende.
		if not full and prefix.size() >= 2:
			var tip := prefix[prefix.size() - 1]
			draw_circle(tip, 11.0, Color(0.45, 0.86, 1.0, 0.26 * a))
			draw_circle(tip, 4.0, Color(1.0, 1.0, 1.0, 0.98 * a))

	# Skalen-Ticks auf der Orbit-Schiene (nur zwischen Start- und Endwinkel).
	if prefix.size() >= 2:
		_draw_rail_ticks(a)

	if full:
		# Energieimpulse entlang der Leitung: Lichthof + heller Kern + warmer Akzent.
		for i in _pulse_count:
			var t := fposmod(_time * 0.21 + float(i) / float(_pulse_count), 1.0)
			var p := point_along(t)
			var glow_a := sin(t * PI)
			draw_circle(p, 13.0, Color(0.42, 0.84, 1.0, 0.16 * a * glow_a))
			draw_circle(p, 5.6, Color(0.05, 0.26, 0.48, 0.72 * a * glow_a))
			draw_circle(p, 3.4, Color(0.96, 0.99, 1.0, 0.98 * a * glow_a))
			if i == 0:
				draw_circle(p, 1.8, Color(WARM.r, WARM.g, WARM.b, 0.95 * a * glow_a))

	# Startpunkt-Retikel exakt am Missionspunkt (dunkler Konturring + doppelter Leuchtring).
	var ring_r := 12.5 + 1.6 * sin(_time * 2.8)
	draw_circle(_marker_pos, 5.8, Color(DARK_INK.r, DARK_INK.g, DARK_INK.b, 0.68 * a))
	draw_circle(_marker_pos, 3.8, Color(0.96, 0.99, 1.0, 0.98 * a))
	draw_arc(_marker_pos, ring_r, 0.0, TAU, 30, Color(DARK_INK.r, DARK_INK.g, DARK_INK.b, 0.58 * a), 4.8, true)
	draw_arc(_marker_pos, ring_r, 0.0, TAU, 30, Color(0.76, 0.96, 1.0, 0.94 * a), 2.1, true)
	draw_arc(_marker_pos, ring_r + 5.0, _time * 0.4, _time * 0.4 + TAU * 0.55, 22, Color(WARM.r, WARM.g, WARM.b, 0.55 * a), 1.2, true)
	for i in 4:
		var ang := _time * 0.55 + float(i) * TAU / 4.0
		var inner := _marker_pos + Vector2.from_angle(ang) * (ring_r + 2.5)
		var outer := _marker_pos + Vector2.from_angle(ang) * (ring_r + 8.5)
		draw_line(inner, outer, Color(DARK_INK.r, DARK_INK.g, DARK_INK.b, 0.6 * a), 3.6, true)
		draw_line(inner, outer, Color(0.92, 0.98, 1.0, 0.95 * a), 1.7, true)

	# Anschluss an die Missionskarte: Pfeilspitze, Dock-Ring, Klammer.
	var end_dir := (_card_anchor - path[path.size() - 2]).normalized()
	if end_dir == Vector2.ZERO:
		end_dir = Vector2.RIGHT
	var perp := Vector2(-end_dir.y, end_dir.x)
	var tip := _card_anchor - end_dir * 1.0
	draw_circle(_card_anchor, 13.0, Color(DARK_INK.r, DARK_INK.g, DARK_INK.b, 0.50 * a))
	draw_colored_polygon(PackedVector2Array([
		tip,
		tip - end_dir * 10.0 + perp * 5.0,
		tip - end_dir * 10.0 - perp * 5.0,
	]), Color(0.88, 0.98, 1.0, 0.96 * a))
	draw_line(_card_anchor + Vector2(1.0, -11.0), _card_anchor + Vector2(1.0, 11.0), Color(0.76, 0.95, 1.0, 0.92 * a), 2.0)
	draw_arc(_card_anchor, 12.5, 0.0, TAU, 24, Color(0.62, 0.92, 1.0, 0.34 * a), 1.2, true)
	draw_arc(_card_anchor, 12.5, _time * 0.5, _time * 0.5 + TAU * 0.4, 14, Color(WARM.r, WARM.g, WARM.b, 0.55 * a), 1.4, true)


func _draw_dashed_offset(prefix: PackedVector2Array, a: float) -> void:
	var dash_len := 5.0
	var gap := 8.0
	var acc := 0.0
	for i in range(1, prefix.size()):
		var p0 := prefix[i - 1]
		var p1 := prefix[i]
		var seg_len := p0.distance_to(p1)
		if seg_len <= 0.01:
			continue
		var dir := (p1 - p0) / seg_len
		var t := 0.0
		while t < seg_len:
			var phase := fposmod(acc + t, dash_len + gap)
			if phase < dash_len:
				var e := minf(seg_len, t + dash_len - phase)
				draw_line(p0 + dir * t, p0 + dir * e, Color(0.84, 0.96, 1.0, 0.28 * a), 1.0, true)
				t = e
			else:
				t += (dash_len + gap) - phase
		acc += seg_len


func _draw_rail_ticks(a: float) -> void:
	var c := _planet_center
	var r := _rail_radius
	var delta := _rail_end_angle - _rail_start_angle
	var count := maxi(3, int(absf(delta) / 0.16))
	for i in range(1, count):
		var ang := _rail_start_angle + delta * float(i) / float(count)
		var dir := Vector2.from_angle(ang)
		var perp := Vector2(-dir.y, dir.x)
		var p := c + dir * r
		var long_tick := i % 3 == 0
		var half := 5.0 if long_tick else 2.6
		draw_line(p - perp * half, p + perp * half, Color(0.70, 0.92, 1.0, (0.34 if long_tick else 0.22) * a), 1.0, true)


func _draw_tooltip(view_rect: Rect2) -> void:
	var title := str(_tooltip.get("title", ""))
	var eyebrow := str(_tooltip.get("eyebrow", ""))
	var line1 := str(_tooltip.get("line1", ""))
	var line2 := str(_tooltip.get("line2", ""))
	var locked := bool(_tooltip.get("locked", false))
	var accent := GalaxyPlanetData.status_color(str(_tooltip.get("status", GalaxyPlanetData.STATUS_AVAILABLE)))
	if locked:
		accent = SLATE
	var pos: Vector2 = _tooltip.get("pos", Vector2.ZERO)
	var w := 252.0
	var h := 78.0 if not line2.is_empty() else 62.0
	var x := pos.x + 26.0
	var y := pos.y - h - 22.0
	var max_x := minf(view_rect.size.x - 16.0 - w, _right_limit - w - 12.0)
	if max_x < 16.0:
		max_x = view_rect.size.x - 16.0 - w
	x = clampf(x, 16.0, max(max_x, 16.0))
	if y < 84.0:
		y = pos.y + 28.0
	y = clampf(y, 84.0, view_rect.size.y - 84.0 - h)
	var rect := Rect2(x, y, w, h)
	# Abgeschraegte dunkle Karte.
	var poly := PackedVector2Array([
		Vector2(x + 2.0, y),
		Vector2(x + w, y),
		Vector2(x + w, y + h - 10.0),
		Vector2(x + w - 10.0, y + h),
		Vector2(x, y + h),
		Vector2(x, y + 2.0),
	])
	draw_colored_polygon(poly, TOOLTIP_BG)
	draw_polyline(PackedVector2Array([
		Vector2(x + 2.0, y), Vector2(x + w, y), Vector2(x + w, y + h - 10.0),
		Vector2(x + w - 10.0, y + h), Vector2(x, y + h), Vector2(x, y + 2.0), Vector2(x + 2.0, y),
	]), TOOLTIP_BORDER, 1.0, true)
	draw_rect(Rect2(x, y, 2.5, h), Color(accent.r, accent.g, accent.b, 0.94), true)
	draw_line(Vector2(x + w - 34.0, y), Vector2(x + w, y), Color(accent.r, accent.g, accent.b, 0.85), 1.5)
	if not eyebrow.is_empty():
		draw_string(_font_small, Vector2(x + 12.0, y + 15.0), eyebrow, HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, 8, Color(accent.r, accent.g, accent.b, 0.92))
	draw_string(_font_title, Vector2(x + 12.0, y + 31.0), title, HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, 11, Color(0.95, 0.98, 1.0, 1.0))
	draw_line(Vector2(x + 12.0, y + 38.0), Vector2(x + w - 12.0, y + 38.0), Color(0.55, 0.82, 1.0, 0.16), 1.0)
	draw_string(_font_label, Vector2(x + 12.0, y + 51.0), line1, HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, 9, Color(0.70, 0.86, 0.98, 1.0) if not locked else Color(0.82, 0.88, 0.94, 1.0))
	if not line2.is_empty():
		draw_string(_font_small, Vector2(x + 12.0, y + 65.0), line2, HORIZONTAL_ALIGNMENT_LEFT, w - 24.0, 9, Color(0.68, 0.78, 0.88, 1.0))
	# Zeiger zum Marker.
	draw_line(Vector2(pos.x + 11.0, pos.y - 12.0), Vector2(x, y + h), Color(0.60, 0.90, 1.0, 0.40), 1.0, true)
