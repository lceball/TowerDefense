class_name UnitPortrait
extends Control
## Stilisiertes Charakterporträt der vier spielbaren Einheiten als Vektorzeichnung.
## Bewusst als eigene Low-Poly-/Emblem-Anmutung im selben Stil wie die 3D-Figuren;
## keine externe Bilddatei, keine Kopie von Modelltexturen. Wird nur bei Wechsel neu gezeichnet.

const UNIT_TINTS := {
	"clone_trooper": Color("#3b8cff"),
	"clone_heavy": Color("#ff9a2e"),
	"ahsoka": Color("#4fe3c1"),
	"anakin": Color("#4f8cff"),
}

var unit_type: String = "clone_trooper"
var _s: float = 1.0
var _o: Vector2 = Vector2.ZERO


func _init(type_id: String = "clone_trooper", pixel_size: float = 56.0) -> void:
	unit_type = type_id
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(pixel_size, pixel_size)
	size = Vector2(pixel_size, pixel_size)


func set_unit_type(type_id: String) -> void:
	if unit_type == type_id:
		return
	unit_type = type_id
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func get_tint() -> Color:
	return UNIT_TINTS.get(unit_type, UIStyle.HOLO)


func _draw() -> void:
	if size.x <= 2.0 or size.y <= 2.0:
		return
	_s = minf(size.x, size.y) / 64.0
	_o = Vector2((size.x - 64.0 * _s) * 0.5, (size.y - 64.0 * _s) * 0.5)
	var tint := get_tint()
	_draw_frame(tint)
	match unit_type:
		"clone_trooper":
			_draw_clone(tint, false)
		"clone_heavy":
			_draw_clone(tint, true)
		"ahsoka":
			_draw_ahsoka()
		"anakin":
			_draw_anakin()
		_:
			_draw_clone(tint, false)


# --- Rahmen und Hintergrund ---------------------------------------------------

func _draw_frame(tint: Color) -> void:
	# Dunkle Glasfläche mit dezentem Farbschein und Facettenraster.
	var bg_rect := Rect2(1.0, 1.0, size.x - 2.0, size.y - 2.0)
	var corner := maxf(4.0, 8.0 * _s)
	var outer := GlassStyleBox._rounded_rect(bg_rect, corner)
	draw_colored_polygon(outer, Color(0.035, 0.07, 0.115, 0.98))
	# Schräger Lichtkeil oben rechts.
	_poly([Vector2(34, 2), Vector2(62, 2), Vector2(62, 30)], Color(tint.r, tint.g, tint.b, 0.16))
	_poly([Vector2(2, 44), Vector2(20, 62), Vector2(2, 62)], Color(tint.r, tint.g, tint.b, 0.10))
	# Dezente Scanlines.
	for i in 5:
		var y := 9.0 + float(i) * 11.0
		_polyline([Vector2(5, y), Vector2(59, y)], Color(0.75, 0.9, 1.0, 0.035), 0.8)
	# Weicher Farbschein hinter der Figur.
	_circle(Vector2(32, 30), 21.0, Color(tint.r, tint.g, tint.b, 0.10))
	_circle(Vector2(32, 30), 13.0, Color(tint.r, tint.g, tint.b, 0.08))
	var outline := GlassStyleBox._rounded_rect(bg_rect.grow(-0.5), corner)
	outline.append(outline[0])
	draw_polyline(outline, Color(tint.r, tint.g, tint.b, 0.78), maxf(1.0, 1.4 * _s), true)
	# Kleine Eckmarke oben links.
	_polyline([Vector2(2, 9), Vector2(2, 2), Vector2(9, 2)], Color(tint.r, tint.g, tint.b, 0.95), 1.6)


# --- Klone --------------------------------------------------------------------

func _draw_clone(tint: Color, heavy: bool) -> void:
	var armor := Color("#dfe8f2")
	var armor_mid := Color("#aebccb")
	var armor_dark := Color("#71859a")
	var ink := Color(0.03, 0.065, 0.105, 0.96)
	# Schultern und Brustplatte.
	_poly([Vector2(12, 63), Vector2(14, 52), Vector2(23, 47), Vector2(32, 50), Vector2(41, 47), Vector2(50, 52), Vector2(52, 63)], armor_mid)
	_poly([Vector2(24, 49), Vector2(32, 51), Vector2(40, 49), Vector2(41, 63), Vector2(23, 63)], armor)
	_poly([Vector2(32, 51), Vector2(40, 49), Vector2(41, 63), Vector2(32, 63)], armor_dark, 0.55)
	_polyline([Vector2(25, 56), Vector2(31, 58)], tint, 2.0)
	_polyline([Vector2(39, 56), Vector2(33, 58)], tint, 2.0)
	if heavy:
		# 212th: orangefarbene Schulterplatte und Ionen-Rucksack-Kontur.
		_poly([Vector2(9, 62), Vector2(11, 51), Vector2(22, 47), Vector2(25, 50), Vector2(17, 55), Vector2(16, 62)], tint, 0.90)
		_polyline([Vector2(12, 53), Vector2(20, 50)], Color(1, 1, 1, 0.35), 1.4)
		_arc(Vector2(49, 56), 5.0, -1.3, 1.3, Color(1.0, 0.78, 0.42, 0.9), 2.0)
		_circle(Vector2(49, 56), 1.4, Color(1.0, 0.86, 0.55, 0.95))
	# Hals.
	_poly([Vector2(27, 43), Vector2(37, 43), Vector2(39, 51), Vector2(25, 51)], ink)
	# Helmdom (facettiert).
	_poly([Vector2(17, 29), Vector2(19, 17), Vector2(25, 10), Vector2(32, 8), Vector2(39, 10), Vector2(45, 17), Vector2(47, 29), Vector2(44, 40), Vector2(38, 46), Vector2(26, 46), Vector2(20, 40)], armor)
	# Schattierte Helmhälfte rechts.
	_poly([Vector2(32, 8), Vector2(39, 10), Vector2(45, 17), Vector2(47, 29), Vector2(44, 40), Vector2(38, 46), Vector2(32, 46)], armor_dark, 0.48)
	# Helmfirst und Truppfarbe.
	_poly([Vector2(32, 8), Vector2(35.5, 11), Vector2(35.5, 25), Vector2(32, 27)], tint, 0.95)
	_poly([Vector2(28.5, 8), Vector2(32, 8), Vector2(32, 27), Vector2(28.5, 25)], tint.lightened(0.25), 0.75)
	if not heavy:
		# 501st: blaue Wangenstreifen.
		_poly([Vector2(19, 33), Vector2(22, 33), Vector2(24, 41), Vector2(21, 40)], tint, 0.92)
		_poly([Vector2(42, 33), Vector2(45, 33), Vector2(43, 40), Vector2(40, 41)], tint, 0.92)
	else:
		# 212th: oranges Helmvisier-Detail.
		_poly([Vector2(20, 31), Vector2(44, 31), Vector2(43, 34), Vector2(21, 34)], tint, 0.55)
	# T-Visier.
	_poly([Vector2(20, 26), Vector2(44, 26), Vector2(43, 33), Vector2(35.5, 34), Vector2(35.5, 43), Vector2(28.5, 43), Vector2(28.5, 34), Vector2(21, 33)], ink)
	_polyline([Vector2(22, 27.5), Vector2(42, 27.5)], Color(0.55, 0.82, 1.0, 0.75), 1.1)
	# Atemventile und Backenplatten.
	_poly([Vector2(23, 36), Vector2(27, 36), Vector2(28, 43), Vector2(24, 41)], armor_mid, 0.85)
	_poly([Vector2(41, 36), Vector2(37, 36), Vector2(36, 43), Vector2(40, 41)], armor_mid, 0.85)
	_polyline([Vector2(27, 42), Vector2(31, 42)], armor_dark, 1.4)
	_polyline([Vector2(33, 42), Vector2(37, 42)], armor_dark, 1.4)
	# Facettenkante links.
	_polyline([Vector2(19, 18), Vector2(25, 11), Vector2(31, 9)], Color(1, 1, 1, 0.65), 1.3)
	if heavy:
		# Macrobinocular-Aufsatz am Helm.
		_poly([Vector2(38, 13), Vector2(47, 15), Vector2(47, 20), Vector2(41, 20)], ink, 0.9)
		_polyline([Vector2(40, 15.5), Vector2(45.5, 17)], tint, 1.6)


# --- Ahsoka -------------------------------------------------------------------

func _draw_ahsoka() -> void:
	var skin := Color("#f0955a")
	var skin_shadow := Color("#c96f3d")
	var montral := Color("#4d86c8")
	var montral_light := Color("#a8d8f2")
	var stripe := Color("#e8f4fb")
	var outfit := Color("#2a3347")
	var ink := Color(0.045, 0.07, 0.11, 0.96)
	# Zwei grüne Lichtschwerter schräg hinter den Schultern.
	for blade in [[Vector2(11, 60), Vector2(23, 16)], [Vector2(53, 60), Vector2(41, 16)]]:
		_polyline([blade[0], blade[1]], Color(0.45, 1.0, 0.45, 0.20), 7.0)
		_polyline([blade[0], blade[1]], Color(0.62, 1.0, 0.58, 0.50), 3.8)
		_polyline([blade[0], blade[1]], Color(0.90, 1.0, 0.86, 0.96), 1.9)
	# Lekku (Kopftentakel) mit blauen Streifen.
	_poly([Vector2(23, 26), Vector2(18, 34), Vector2(16, 48), Vector2(20, 55), Vector2(26, 51), Vector2(27, 36)], montral)
	_poly([Vector2(41, 26), Vector2(46, 34), Vector2(48, 48), Vector2(44, 55), Vector2(38, 51), Vector2(37, 36)], montral)
	_poly([Vector2(19, 37), Vector2(25, 36), Vector2(25, 40), Vector2(18, 41)], stripe, 0.85)
	_poly([Vector2(18, 45), Vector2(25, 44), Vector2(24, 48), Vector2(18, 49)], stripe, 0.85)
	_poly([Vector2(45, 37), Vector2(39, 36), Vector2(39, 40), Vector2(46, 41)], stripe, 0.85)
	_poly([Vector2(46, 45), Vector2(39, 44), Vector2(40, 48), Vector2(46, 49)], stripe, 0.85)
	# Montrals (zwei große Hörner).
	_poly([Vector2(25, 24), Vector2(21, 10), Vector2(25, 3), Vector2(30, 12), Vector2(31, 24)], montral)
	_poly([Vector2(39, 24), Vector2(43, 10), Vector2(39, 3), Vector2(34, 12), Vector2(33, 24)], montral)
	_poly([Vector2(25, 24), Vector2(21, 10), Vector2(25, 3), Vector2(27, 10), Vector2(28, 24)], montral_light, 0.5)
	_poly([Vector2(39, 24), Vector2(43, 10), Vector2(39, 3), Vector2(37, 10), Vector2(36, 24)], Color("#2f5f99"), 0.45)
	_polyline([Vector2(24, 17), Vector2(29.5, 17)], stripe, 1.6)
	_polyline([Vector2(23, 11), Vector2(28.5, 11)], stripe, 1.5)
	_polyline([Vector2(40, 17), Vector2(34.5, 17)], stripe, 1.6)
	_polyline([Vector2(41, 11), Vector2(35.5, 11)], stripe, 1.5)
	# Schultern / Oberteil.
	_poly([Vector2(12, 63), Vector2(16, 53), Vector2(26, 49), Vector2(32, 52), Vector2(38, 49), Vector2(48, 53), Vector2(52, 63)], outfit)
	_poly([Vector2(26, 49), Vector2(32, 52), Vector2(38, 49), Vector2(40, 57), Vector2(32, 63), Vector2(24, 57)], Color("#3d4c66"))
	_polyline([Vector2(26, 50), Vector2(32, 55), Vector2(38, 50)], Color(0.55, 0.9, 0.85, 0.65), 1.5)
	# Hals.
	_poly([Vector2(28, 43), Vector2(36, 43), Vector2(38, 50), Vector2(26, 50)], skin_shadow)
	# Gesicht (facettiert).
	_poly([Vector2(23, 23), Vector2(28, 17), Vector2(36, 17), Vector2(41, 23), Vector2(40, 35), Vector2(36, 42), Vector2(32, 45), Vector2(28, 42), Vector2(24, 35)], skin)
	_poly([Vector2(32, 21), Vector2(41, 23), Vector2(40, 35), Vector2(36, 42), Vector2(32, 45)], skin_shadow, 0.45)
	# Stirnband / Kopfbedeckung.
	_poly([Vector2(23, 23), Vector2(27, 17), Vector2(37, 17), Vector2(41, 23), Vector2(38, 26), Vector2(32, 24), Vector2(26, 26)], Color("#3a587e"))
	_polyline([Vector2(25, 24), Vector2(32, 22), Vector2(39, 24)], Color(0.67, 0.9, 1.0, 0.8), 1.3)
	# Augen, Brauen und Mund.
	_poly([Vector2(25.5, 29), Vector2(30, 28.2), Vector2(30, 31.2), Vector2(26.2, 31.8)], ink)
	_poly([Vector2(34, 28.2), Vector2(38.5, 29), Vector2(37.8, 31.8), Vector2(34, 31.2)], ink)
	_circle(Vector2(28.2, 30.0), 0.8, Color(0.85, 0.97, 1.0, 0.9))
	_circle(Vector2(36.2, 30.0), 0.8, Color(0.85, 0.97, 1.0, 0.9))
	_polyline([Vector2(25, 27), Vector2(30, 26)], Color(0.2, 0.25, 0.35, 0.9), 1.2)
	_polyline([Vector2(34, 26), Vector2(39, 27)], Color(0.2, 0.25, 0.35, 0.9), 1.2)
	_polyline([Vector2(29.5, 37.5), Vector2(34.5, 37.5)], Color(0.45, 0.16, 0.14, 0.9), 1.5)
	_polyline([Vector2(31.2, 33.5), Vector2(32.8, 34.2)], skin_shadow, 1.1)
	# Weiße Gesichtsmarkierungen.
	_poly([Vector2(25.5, 34), Vector2(27.6, 33.2), Vector2(27.2, 35.2), Vector2(25.8, 36.0)], stripe, 0.85)
	_poly([Vector2(38.5, 34), Vector2(36.4, 33.2), Vector2(36.8, 35.2), Vector2(38.2, 36.0)], stripe, 0.85)


# --- Anakin -------------------------------------------------------------------

func _draw_anakin() -> void:
	var skin := Color("#f1b58c")
	var skin_shadow := Color("#c98a65")
	var hair := Color("#6a4526")
	var hair_light := Color("#996a3e")
	var tunic := Color("#2c2a30")
	var tunic_light := Color("#4a3b33")
	var ink := Color(0.05, 0.06, 0.09, 0.96)
	# Blaues Lichtschwert hinter der rechten Schulter.
	_polyline([Vector2(54, 62), Vector2(39, 9)], Color(0.30, 0.56, 1.0, 0.20), 7.0)
	_polyline([Vector2(54, 62), Vector2(39, 9)], Color(0.42, 0.68, 1.0, 0.52), 3.8)
	_polyline([Vector2(54, 62), Vector2(39, 9)], Color(0.86, 0.94, 1.0, 0.96), 1.9)
	# Schultern, Tunika und Jedi-Roben.
	_poly([Vector2(11, 63), Vector2(15, 53), Vector2(25, 48), Vector2(32, 51), Vector2(39, 48), Vector2(49, 53), Vector2(53, 63)], tunic)
	_poly([Vector2(17, 53), Vector2(25, 48), Vector2(29, 51), Vector2(24, 63), Vector2(14, 63)], tunic_light, 0.9)
	_poly([Vector2(47, 53), Vector2(39, 48), Vector2(35, 51), Vector2(40, 63), Vector2(50, 63)], tunic_light, 0.9)
	_poly([Vector2(29, 51), Vector2(35, 51), Vector2(36, 63), Vector2(28, 63)], Color("#20232c"))
	_polyline([Vector2(29, 52), Vector2(32, 57), Vector2(35, 52)], Color(0.56, 0.72, 0.96, 0.65), 1.5)
	_polyline([Vector2(22, 55), Vector2(26, 62)], Color(0.62, 0.5, 0.38, 0.5), 1.2)
	# Hals.
	_poly([Vector2(28, 43), Vector2(36, 43), Vector2(38, 50), Vector2(26, 50)], skin_shadow)
	# Gesicht.
	_poly([Vector2(22.5, 22), Vector2(28, 16), Vector2(36, 16), Vector2(41.5, 22), Vector2(40, 34), Vector2(36, 42), Vector2(32, 45), Vector2(28, 42), Vector2(24, 34)], skin)
	_poly([Vector2(32, 20), Vector2(41.5, 22), Vector2(40, 34), Vector2(36, 42), Vector2(32, 45)], skin_shadow, 0.42)
	# Haare, Strähnen und Pony.
	_poly([Vector2(21, 25), Vector2(21, 16), Vector2(26, 8), Vector2(34, 6), Vector2(41, 10), Vector2(44, 18), Vector2(42, 25), Vector2(38, 19), Vector2(34, 22), Vector2(29, 18), Vector2(25, 23)], hair)
	_poly([Vector2(25, 9), Vector2(34, 6), Vector2(40, 10), Vector2(36, 12), Vector2(29, 11)], hair_light, 0.55)
	_polyline([Vector2(27, 15), Vector2(31, 20)], Color(0.25, 0.15, 0.08, 0.8), 1.2)
	_polyline([Vector2(35, 13), Vector2(37, 20)], Color(0.25, 0.15, 0.08, 0.7), 1.2)
	# Augen, Brauen, Nase, Mund und die Narbe über dem rechten Auge.
	_poly([Vector2(26, 28.6), Vector2(30.2, 27.8), Vector2(30.2, 30.8), Vector2(26.6, 31.4)], ink)
	_poly([Vector2(34, 27.8), Vector2(38.4, 28.6), Vector2(37.8, 31.4), Vector2(34, 30.8)], ink)
	_circle(Vector2(28.4, 29.6), 0.8, Color(0.55, 0.8, 1.0, 0.9))
	_circle(Vector2(36.4, 29.6), 0.8, Color(0.55, 0.8, 1.0, 0.9))
	_polyline([Vector2(25.4, 26.4), Vector2(30.4, 25.7)], hair, 1.5)
	_polyline([Vector2(33.6, 25.7), Vector2(38.8, 26.4)], hair, 1.5)
	_polyline([Vector2(31.8, 31.2), Vector2(31.0, 34.4), Vector2(32.8, 35.0)], skin_shadow, 1.2)
	_polyline([Vector2(29.4, 38.0), Vector2(34.8, 38.0)], Color(0.48, 0.2, 0.16, 0.9), 1.5)
	_polyline([Vector2(36.8, 26.4), Vector2(37.4, 31.0)], Color(0.62, 0.36, 0.30, 0.85), 1.1)
	# Dunkle Jedi-Robenkragen.
	_polyline([Vector2(22, 53), Vector2(27, 48), Vector2(32, 52), Vector2(37, 48), Vector2(42, 53)], Color(0.68, 0.54, 0.38, 0.6), 1.5)


# --- Helfer -------------------------------------------------------------------

func _p(point: Vector2) -> Vector2:
	return _o + point * _s


func _points(raw: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for item in raw:
		out.append(_p(item))
	return out


func _poly(raw: Array, color: Color, alpha: float = 1.0) -> void:
	if raw.size() < 3:
		return
	draw_colored_polygon(_points(raw), Color(color.r, color.g, color.b, color.a * alpha))


func _polyline(raw: Array, color: Color, width: float = 1.4) -> void:
	if raw.size() < 2:
		return
	draw_polyline(_points(raw), color, maxf(0.8, width * _s), true)


func _arc(center: Vector2, radius: float, start_angle: float, end_angle: float, color: Color, width: float = 1.6) -> void:
	draw_arc(_p(center), radius * _s, start_angle, end_angle, 18, color, maxf(0.8, width * _s), true)


func _circle(center: Vector2, radius: float, color: Color) -> void:
	draw_circle(_p(center), radius * _s, color)
