class_name SkillTreePanel
extends CanvasLayer
## Skill-Tree-Fenster "Konstellation" (Runde 5, 25.12.2026): ein schwebendes Holo-Fenster
## vor einem tiefen Weltraum-Hintergrund (Sternenfeld, Nebel, Planetensäum, Sternschnuppen).
## Der Start liegt in der Mitte: das Porträt der Einheit im leuchtenden Kern. Von dort
## gehen drei Zweige strahlenförmig nach außen (oben links, oben rechts, unten). Jeder
## Zweig besteht aus zehn sechseckigen Holo-Knoten (x1–x10) mit zwei Gabelungen:
## x2 → x3 (Pfad x4/x5) oder x8 (Pfad x9/x10), und x3 → x4 (x5) oder x6 (x7).
## Sichtbar sind immer nur die freigeschalteten Knoten und die jeweils nächsten
## (an einer Gabelung zwei); spätere Stufen bleiben verborgen.
## Die Info-Karte unten rechts zeigt beim Hover ein Datenblatt, sonst die Legende.
## Die Ansicht ist rein anzeigend: Freischalten und Zurücksetzen laufen über Signale an Game.
## Geschlossen läuft kein Prozess und keine Animation.

signal unlock_requested(node_id: String)
signal reset_requested
signal closed

const PANEL_W := 1200.0
const PANEL_H := 672.0
const CANVAS_POS := Vector2(20.0, 92.0)
const TREE_AREA_W := 1160.0
const TREE_AREA_H := 528.0
const DETAIL_X := 852.0
const DETAIL_Y := 216.0
const DETAIL_W := 300.0
const DETAIL_H := 404.0
const NODE_W := 100.0
const NODE_H := 48.0
## Mittelpunkt des Baums im Baumfeld (Canvas-lokale Koordinaten).
const CANVAS_CENTER := Vector2(580.0, 264.0)
## Radius des leuchtenden Start-Kerns (Porträt in der Mitte).
const CORE_RADIUS := 32.0
## Positionen der zehn Holo-Knoten je Zweig, relativ zum Kern:
## x1–x2 Anlauf, x3 Gabelung I, x4/x5 Hauptpfad, x6/x7 Nebenpfad, x8–x10 Langpfad.
const SLOT_OFFSETS: Array = [
	[Vector2(-86.0, -60.0), Vector2(-134.0, -116.0), Vector2(-196.0, -180.0), Vector2(-304.0, -186.0), Vector2(-414.0, -178.0), Vector2(-304.0, -122.0), Vector2(-414.0, -114.0), Vector2(-196.0, -58.0), Vector2(-304.0, -58.0), Vector2(-414.0, -50.0)],
	[Vector2(86.0, -60.0), Vector2(134.0, -116.0), Vector2(190.0, -178.0), Vector2(298.0, -180.0), Vector2(406.0, -180.0), Vector2(298.0, -236.0), Vector2(406.0, -236.0), Vector2(80.0, -180.0), Vector2(-30.0, -180.0), Vector2(80.0, -236.0)],
	[Vector2(-8.0, 74.0), Vector2(-8.0, 136.0), Vector2(-120.0, 198.0), Vector2(-232.0, 198.0), Vector2(-344.0, 198.0), Vector2(-120.0, 136.0), Vector2(-232.0, 136.0), Vector2(104.0, 198.0), Vector2(104.0, 136.0), Vector2(104.0, 74.0)],
]
## Position und Breite der Zweig-Beschriftungen im Baumfeld (Canvas-lokal).
# Runde 10: Beschriftung 1 lag zuvor bei (900, 112) und wurde von der Detailkarte
# (DETAIL_Y 216, Canvas-lokal y 124) verdeckt. Jetzt sitzt sie neben Beschriftung 0 in
# der freien Kopfzeile des Baumfelds.
const BRANCH_LABEL_POS: Array[Vector2] = [Vector2(8.0, 4.0), Vector2(240.0, 4.0), Vector2(30.0, 490.0)]
const BRANCH_LABEL_W: Array[float] = [218.0, 240.0, 270.0]
const STATE_LABELS := {
	"locked": "Verborgen",
	"ready": "Nächster Knoten · zu wenig Punkte",
	"available": "Nächster Knoten · freischaltbar",
	"unlocked": "Freigeschaltet",
	"maxed": "Vollständig ausgebaut",
}
const STATE_COLORS := {
	"locked": Color(0.48, 0.55, 0.66),
	"ready": Color(0.62, 0.78, 0.96),
	"available": Color("#7dffcf"),
	"unlocked": Color("#ffe08a"),
	"maxed": Color("#ffe9a8"),
}

var _root: Control
var _backdrop: SpaceBackdrop
var _sparks: Control
var _panel: Control
var _frame: WindowFrame
var _open: bool = false
var _tween: Tween = null
var _anim_t: float = 0.0
# Runde 10 (Performance 1920x1080): Redraw-Takte. Der Sternenhimmel (großflächige
# Transparenzschichten) läuft mit ~12 Hz, Baumlinien mit ~20 Hz, Knotenpulse mit ~30 Hz.
# Eingaben (Hover, Klick) zeichnen sofort neu – nur die Hintergrundanimation ist gedrosselt.
var _bg_tick: float = 0.0
var _canvas_tick: float = 0.0
var _node_tick: float = 0.0

var _tower: Tower = null
var _hovered_id: String = ""
var _confirm_visible: bool = false
var _views_tower_type: String = ""
var _visible_signature: String = ""
var _accent: Color = Color("#ffd86b")

# Kopf
var _portrait_frame: PanelContainer
var _portrait: UnitPortrait
var _eyebrow_label: Label
var _title_label: Label
var _spec_label: Label
var _level_label: Label
var _points_label: Label
var _point_pips: StarPips
var _xp_bar: XpBar
var _xp_label: Label
var _close_button: Button

# Baum
var _tree_area: Control
var _tree_canvas: TreeCanvas
var _core_frame: PanelContainer
var _core_portrait: UnitPortrait
var _core_tag: Label
var _branch_labels: Array[Dictionary] = []
var _node_views: Dictionary = {}

# Detail / Tooltip
var _detail_panel: PanelContainer
var _detail_decor: DetailFrame
var _legend_title: Label
var _detail_stack: Control
var _legend_box: VBoxContainer
var _next_rows_box: VBoxContainer
var _tip_box: VBoxContainer
var _tip_badge: PanelContainer
var _tip_badge_label: Label
var _tip_glyph: Label
var _tip_title: Label
var _tip_branch: Label
var _tip_desc: Label
var _tip_cost: Label
var _tip_req: Label
var _tip_status: Label
var _tip_current: Label
var _tip_after: Label
var _tip_after_card: PanelContainer
var _tip_limit: Label
var _tip_hint: Label
## Automatische Tooltip-Dichte: 0 = normal, 1 = kompakt, 2 = dicht, 3 = minimal.
const TIP_DENSE_MAX := 3
var _tip_dense_level: int = 0
var _tip_fit_stage: int = -1

# Fuß
var _status_label: Label
var _reset_button: Button
var _confirm_row: Control
var _confirm_button: Button
var _cancel_button: Button


# ==============================================================================
# Gezeichnete Bausteine (native Controls, prozedurale Darstellung)
# ==============================================================================

## Vollflächiger Weltraum-Hintergrund: dunkler Verlauf, Milchstraßen-Band, farbige Nebel,
## funkelnde Sterne, Planetensäum unten rechts und gelegentliche Sternschnuppen.
class SpaceBackdrop extends Control:
	var accent: Color = Color("#ffd86b")
	var branch_colors: Array[Color] = []
	var phase: float = 0.0
	var _stars: Array[Dictionary] = []
	var _nebulae: Array[Dictionary] = []
	var _bg_tex: GradientTexture2D
	var _glow_tex: GradientTexture2D

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
		_generate()

	## Weicher radialer Lichtschein als Textur-Quad (Runde 10: ersetzt gestapelte
	## draw_circle-Schichten, die bei 1920x1080 pro Frame teuer neu vernetzt wurden).
	func _draw_glow(center: Vector2, radius: float, color: Color) -> void:
		if _glow_tex == null or radius <= 0.5 or color.a <= 0.002:
			return
		draw_texture_rect(_glow_tex, Rect2(center - Vector2(radius, radius), Vector2(radius * 2.0, radius * 2.0)), false, color)

	func configure(new_accent: Color, new_colors: Array[Color]) -> void:
		accent = new_accent
		branch_colors = new_colors
		queue_redraw()

	func _generate() -> void:
		# Raumverlauf (1 Textur-Quad statt 18 gestapelter Rechtecke).
		if _bg_tex == null:
			var bg := Gradient.new()
			bg.offsets = PackedFloat32Array([0.0, 0.45, 0.72, 1.0])
			bg.colors = PackedColorArray([Color(0.012, 0.016, 0.045), Color(0.030, 0.036, 0.105), Color(0.030, 0.034, 0.098), Color(0.016, 0.020, 0.058)])
			_bg_tex = GradientTexture2D.new()
			_bg_tex.gradient = bg
			_bg_tex.width = 8
			_bg_tex.height = 256
			_bg_tex.fill = GradientTexture2D.FILL_LINEAR
			_bg_tex.fill_from = Vector2(0.0, 0.0)
			_bg_tex.fill_to = Vector2(0.0, 1.0)
		if _glow_tex == null:
			var gl := Gradient.new()
			gl.offsets = PackedFloat32Array([0.0, 0.28, 0.58, 0.82, 1.0])
			gl.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.56), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.06), Color(1, 1, 1, 0)])
			_glow_tex = GradientTexture2D.new()
			_glow_tex.gradient = gl
			_glow_tex.width = 128
			_glow_tex.height = 128
			_glow_tex.fill = GradientTexture2D.FILL_RADIAL
			_glow_tex.fill_from = Vector2(0.5, 0.5)
			_glow_tex.fill_to = Vector2(1.0, 0.5)
		var rng := RandomNumberGenerator.new()
		rng.seed = 2026122501
		_stars.clear()
		for i in 170:
			var roll := rng.randf()
			var size := 0.9 + roll * roll * 2.2
			var tint := rng.randf()
			var col := Color(0.86, 0.92, 1.0)
			if tint > 0.80:
				col = Color(1.0, 0.88, 0.72)
			elif tint > 0.62:
				col = Color(0.72, 0.86, 1.0)
			elif tint < 0.10:
				col = Color(1.0, 0.78, 0.82)
			_stars.append({
				"x": rng.randf(), "y": rng.randf(), "size": size, "col": col,
				"twinkle": rng.randf_range(0.5, 2.4), "speed": rng.randf_range(0.55, 1.45),
				"phase": rng.randf_range(0.0, TAU), "bright": rng.randf_range(0.55, 1.0),
				"layer": rng.randf_range(0.25, 1.0),
			})
		_nebulae.clear()
		var bases: Array[Color] = [
			Color(0.16, 0.36, 0.86), Color(0.42, 0.20, 0.72), Color(0.10, 0.55, 0.60),
			Color(0.75, 0.28, 0.48), Color(0.22, 0.42, 0.95), Color(0.50, 0.32, 0.86),
		]
		for i in 10:
			var base: Color = bases[i % bases.size()]
			_nebulae.append({
				"x": rng.randf_range(-0.05, 1.05), "y": rng.randf_range(0.0, 1.05),
				"radius": rng.randf_range(0.14, 0.30), "col": base,
				"strength": rng.randf_range(0.45, 1.0), "phase": rng.randf_range(0.0, TAU),
				"drift": rng.randf_range(0.04, 0.10), "speed": rng.randf_range(0.03, 0.08),
			})

	func _draw() -> void:
		var s := size
		if s.x < 4.0 or s.y < 4.0:
			return
		# Tiefer Raumverlauf als ein gebackenes Verlaufs-Quad.
		if _bg_tex != null:
			draw_texture_rect(_bg_tex, Rect2(0.0, 0.0, s.x, s.y), false)
		else:
			draw_rect(Rect2(0.0, 0.0, s.x, s.y), Color(0.020, 0.026, 0.072))
		# Milchstraßen-Band quer über den Himmel (weiche Lichtschein-Quads, 9 statt 15).
		for k in 9:
			var f2 := float(k) / 8.0
			var p := Vector2(s.x * (-0.08 + f2 * 1.18), s.y * (0.86 - f2 * 0.78))
			var r := s.y * (0.36 + 0.15 * sin(f2 * PI))
			var ma := 0.090 + 0.045 * sin(f2 * PI)
			_draw_glow(p, r, Color(0.30, 0.42, 0.78, ma))
			_draw_glow(p, r * 0.50, Color(0.62, 0.72, 1.0, ma * 1.15))
		# Farbnebel mit langsamer Drift (ein Textur-Quad je Nebel).
		for neb in _nebulae:
			var nd: Dictionary = neb
			var nx: float = float(nd["x"]) + sin(phase * float(nd["speed"]) + float(nd["phase"])) * float(nd["drift"])
			var ny: float = float(nd["y"]) + cos(phase * float(nd["speed"]) * 0.8 + float(nd["phase"])) * float(nd["drift"]) * 0.7
			var nc: Color = nd["col"]
			var nr: float = float(nd["radius"]) * s.y
			var nstr: float = float(nd["strength"])
			var center := Vector2(nx * s.x, ny * s.y)
			_draw_glow(center, nr * 2.7, Color(nc.r, nc.g, nc.b, 0.26 * nstr))
		# Zarter Schleier der Zweigfarben um die Mitte.
		for ci in branch_colors.size():
			var bc := branch_colors[ci]
			var offs: Array = SLOT_OFFSETS[clampi(ci, 0, SLOT_OFFSETS.size() - 1)]
			var mid: Vector2 = CANVAS_CENTER + ((offs[2] as Vector2) + (offs[4] as Vector2)) * 0.5
			var cx := s.x * 0.5 + (mid.x - TREE_AREA_W * 0.5) * (s.x / 1280.0) * 0.9
			var cy := s.y * 0.5 + (mid.y - TREE_AREA_H * 0.5) * (s.y / 720.0) * 0.9
			_draw_glow(Vector2(cx + sin(phase * 0.10 + float(ci)) * 20.0, cy), s.y * 0.62, Color(bc.r, bc.g, bc.b, 0.075))
		# Planetensäum unten links mit dünner Atmosphäre.
		var pc := Vector2(s.x * 0.08, s.y * 1.28)
		var pr := s.y * 0.46
		_draw_glow(pc, pr + 150.0, Color(0.26, 0.50, 0.95, 0.18))
		draw_circle(pc, pr, Color(0.035, 0.070, 0.145, 1.0))
		draw_circle(pc + Vector2(-pr * 0.22, -pr * 0.20), pr * 0.84, Color(0.056, 0.100, 0.192, 1.0))
		draw_arc(pc, pr + 2.0, PI * 1.10, PI * 1.94, 72, Color(0.62, 0.84, 1.0, 0.60), 2.4, true)
		draw_arc(pc, pr + 9.0, PI * 1.14, PI * 1.90, 72, Color(0.42, 0.70, 1.0, 0.20), 7.0, true)
		# Sterne mit Funkeln und Kreuz-Glanz bei den größten.
		for st in _stars:
			var d: Dictionary = st
			var tw := 0.72 + 0.28 * sin(phase * float(d["twinkle"]) + float(d["phase"]))
			var a: float = float(d["bright"]) * tw
			var col: Color = d["col"]
			var pos := Vector2(float(d["x"]) * s.x, float(d["y"]) * s.y)
			pos.x += sin(phase * 0.05 * float(d["layer"]) + float(d["phase"])) * 4.0 * float(d["layer"])
			var rad: float = float(d["size"])
			draw_circle(pos, rad, Color(col.r, col.g, col.b, a))
			if rad > 2.0:
				var gl := rad * (3.0 + 1.6 * tw)
				draw_line(pos - Vector2(gl, 0.0), pos + Vector2(gl, 0.0), Color(col.r, col.g, col.b, a * 0.45), 1.1, true)
				draw_line(pos - Vector2(0.0, gl), pos + Vector2(0.0, gl), Color(col.r, col.g, col.b, a * 0.45), 1.1, true)
				draw_circle(pos, rad * 2.2, Color(col.r, col.g, col.b, a * 0.10))
		# Sternschnuppe: alle 9 s ein kurzer Schweif.
		var cycle := 9.0
		var local_t := fmod(phase + 2.2, cycle)
		if local_t < 1.1:
			var k := local_t / 1.1
			var idx := int((phase + 2.2) / cycle)
			var seed_a := float((idx * 37) % 11) / 11.0
			var start := Vector2(s.x * (0.12 + seed_a * 0.62), s.y * (0.08 + seed_a * 0.14))
			var dir := Vector2(0.86, 0.50).normalized()
			var head := start + dir * (k * s.x * 0.30)
			var tail := head - dir * (s.y * (0.08 + 0.05 * sin(k * PI)))
			var sa := sin(k * PI)
			draw_line(tail, head, Color(0.80, 0.92, 1.0, 0.55 * sa), 2.2, true)
			draw_line(tail.lerp(head, 0.55), head, Color(1.0, 1.0, 1.0, 0.85 * sa), 1.2, true)
			draw_circle(head, 2.6, Color(1.0, 1.0, 1.0, 0.9 * sa))


## Fensterrahmen: Glasfläche mit weichem Schimmer, leuchtender Kontur und Eckklammern.
class WindowFrame extends Control:
	var accent: Color = Color("#ffd86b")
	var phase: float = 0.0
	var _glow: StyleBoxFlat
	var _shadow: StyleBoxFlat
	var _glass: StyleBoxFlat
	var _sheen: StyleBoxFlat
	var _inner: StyleBoxFlat

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
		_make_boxes()

	func configure(new_accent: Color) -> void:
		accent = new_accent
		_make_boxes()
		queue_redraw()

	func _make_boxes() -> void:
		_glow = StyleBoxFlat.new()
		_glow.bg_color = Color(accent.r, accent.g, accent.b, 0.035)
		_glow.border_color = Color(accent.r, accent.g, accent.b, 0.20)
		_glow.set_border_width_all(1)
		_glow.set_corner_radius_all(34)
		_shadow = StyleBoxFlat.new()
		_shadow.bg_color = Color(0, 0, 0, 0)
		_shadow.set_corner_radius_all(28)
		_shadow.shadow_color = Color(0.0, 0.005, 0.03, 0.62)
		_shadow.shadow_size = 26
		_shadow.shadow_offset = Vector2(0.0, 12.0)
		_glass = StyleBoxFlat.new()
		_glass.bg_color = Color(0.026, 0.045, 0.102, 0.64)
		_glass.border_color = Color(0.58, 0.76, 1.0, 0.42)
		_glass.set_border_width_all(1)
		_glass.set_corner_radius_all(24)
		_glass.anti_aliasing = true
		_sheen = StyleBoxFlat.new()
		_sheen.bg_color = Color(0.52, 0.70, 1.0, 0.065)
		_sheen.set_corner_radius_all(20)
		_sheen.corner_radius_bottom_left = 8
		_sheen.corner_radius_bottom_right = 8
		_inner = StyleBoxFlat.new()
		_inner.bg_color = Color(0, 0, 0, 0)
		_inner.border_color = Color(accent.r, accent.g, accent.b, 0.20)
		_inner.set_border_width_all(1)
		_inner.set_corner_radius_all(20)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 10.0 or h < 10.0:
			return
		draw_style_box(_glow, Rect2(-10.0, -8.0, w + 20.0, h + 16.0))
		draw_style_box(_shadow, Rect2(0.0, 6.0, w, h))
		draw_style_box(_glass, Rect2(0.0, 0.0, w, h))
		draw_style_box(_sheen, Rect2(6.0, 6.0, w - 12.0, 78.0))
		draw_style_box(_inner, Rect2(4.0, 4.0, w - 8.0, h - 8.0))
		draw_line(Vector2(22.0, 86.0), Vector2(w - 22.0, 86.0), Color(0.62, 0.80, 1.0, 0.14), 1.0, true)
		draw_line(Vector2(22.0, 620.0), Vector2(w - 22.0, 620.0), Color(0.62, 0.80, 1.0, 0.10), 1.0, true)
		var bcol := Color(accent.r, accent.g, accent.b, 0.80)
		var arm := 26.0
		var off := 12.0
		for corner in 4:
			var cx := off if (corner % 2) == 0 else w - off
			var cy := off if corner < 2 else h - off
			var sx := 1.0 if (corner % 2) == 0 else -1.0
			var sy := 1.0 if corner < 2 else -1.0
			draw_line(Vector2(cx, cy), Vector2(cx + sx * arm, cy), bcol, 2.2, true)
			draw_line(Vector2(cx, cy), Vector2(cx, cy + sy * arm), bcol, 2.2, true)
			draw_circle(Vector2(cx, cy), 2.4, Color(1.0, 0.97, 0.86, 0.95))
			var tw := 0.5 + 0.5 * sin(phase * 1.4 + float(corner) * 1.7)
			var sp := Vector2(cx + sx * 42.0, cy + sy * 9.0) if corner < 2 else Vector2(cx + sx * 9.0, cy + sy * 42.0)
			draw_circle(sp, 1.8, Color(1.0, 0.95, 0.82, 0.30 + 0.50 * tw))
			if tw > 0.55:
				draw_line(sp - Vector2(5.0, 0.0), sp + Vector2(5.0, 0.0), Color(1.0, 0.95, 0.82, 0.35 * tw), 1.0, true)
				draw_line(sp - Vector2(0.0, 5.0), sp + Vector2(0.0, 5.0), Color(1.0, 0.95, 0.82, 0.35 * tw), 1.0, true)


## Erfahrungsleiste mit Schimmer.
class XpBar extends Control:
	var ratio: float = 0.0
	var accent: Color = Color("#ffd86b")
	var phase: float = 0.0
	var _bg: StyleBoxFlat
	var _fill: StyleBoxFlat

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)
		_make_boxes()

	func configure(new_ratio: float, new_accent: Color) -> void:
		ratio = clampf(new_ratio, 0.0, 1.0)
		accent = new_accent
		_make_boxes()
		queue_redraw()

	func _make_boxes() -> void:
		_bg = StyleBoxFlat.new()
		_bg.bg_color = Color(0.05, 0.08, 0.15, 0.88)
		_bg.border_color = Color(0.55, 0.72, 1.0, 0.22)
		_bg.set_border_width_all(1)
		_bg.set_corner_radius_all(5)
		_fill = StyleBoxFlat.new()
		_fill.bg_color = Color(accent.r, accent.g, accent.b, 0.92)
		_fill.set_corner_radius_all(5)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 8.0:
			return
		draw_style_box(_bg, Rect2(0.0, 0.0, w, h))
		var fw := maxf(0.0, (w - 2.0) * ratio)
		if fw > 1.0:
			draw_style_box(_fill, Rect2(1.0, 1.0, fw, h - 2.0))
			var glint := fposmod(phase * 0.30, 1.0) * maxf(fw - 10.0, 0.0)
			draw_rect(Rect2(1.0 + glint, 1.5, 8.0, maxf(1.0, h - 3.0)), Color(1.0, 1.0, 1.0, 0.30))
			draw_circle(Vector2(1.0 + fw, h * 0.5), 2.2, Color(1.0, 1.0, 1.0, 0.85))


## Neun Punkte-Rauten: vergebene Punkte gedimmt, verfügbare leuchten im Takt.
class StarPips extends Control:
	var earned: int = 0
	var spent: int = 0
	var phase: float = 0.0
	var accent: Color = Color("#ffd86b")

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func configure(points_available: int, points_spent: int) -> void:
		earned = clampi(points_available + points_spent, 0, 9)
		spent = clampi(points_spent, 0, 9)
		queue_redraw()

	func _draw() -> void:
		var step := 9.6
		for i in 9:
			var c := Vector2(5.0 + float(i) * step, 7.0)
			var pts := PackedVector2Array([c + Vector2(0.0, -4.4), c + Vector2(4.0, 0.0), c + Vector2(0.0, 4.4), c + Vector2(-4.0, 0.0)])
			if i < earned and i >= spent:
				var pulse := 0.78 + 0.22 * sin(phase * 2.2 + float(i) * 0.5)
				draw_circle(c, 5.8, Color(accent.r, accent.g, accent.b, 0.14 * pulse))
				draw_colored_polygon(pts, Color(accent.r, accent.g, accent.b, 0.95))
				draw_circle(c, 1.3, Color(1.0, 1.0, 1.0, 0.85 * pulse))
			elif i < spent:
				draw_colored_polygon(pts, Color(0.62, 0.52, 0.30, 0.85))
			else:
				var pts2 := PackedVector2Array()
				for p in pts:
					pts2.append(c + (p - c) * 0.72)
				draw_colored_polygon(pts2, Color(0.32, 0.40, 0.54, 0.55))


## Baumfeld: Sternenstaub, Konstellations-Ringe und -Sektoren, leuchtender Start-Kern in
## der Mitte und geschwungene Energielinien mit fließenden Funken und Pfeilspitzen.
class TreeCanvas extends Control:
	var phase: float = 0.0
	var branches: Array = []
	var core_color: Color = Color("#ffd86b")
	var _dust: Array[Vector3] = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_set_full_rect()
		resized.connect(_set_full_rect)
		var rng := RandomNumberGenerator.new()
		rng.seed = 5150731
		for i in 72:
			_dust.append(Vector3(rng.randf(), rng.randf(), rng.randf_range(0.7, 2.2)))

	func _set_full_rect() -> void:
		if get_parent() != null:
			size = (get_parent() as Control).size
		queue_redraw()

	func set_data(new_branches: Array, accent: Color) -> void:
		branches = new_branches
		core_color = accent
		queue_redraw()

	func _draw() -> void:
		if size.x < 4.0 or size.y < 4.0:
			return
		# Sternenstaub im Baumfeld.
		for d in _dust:
			var tw := 0.55 + 0.45 * sin(phase * 1.3 + d.x * 19.0 + d.y * 7.0)
			draw_circle(Vector2(d.x * size.x, d.y * size.y), d.z * 0.9, Color(0.82, 0.90, 1.0, 0.20 * tw + 0.10))
		# Konstellations-Karte: Sektor-Schleier je Zweig, Sternenringe und Skalenstriche.
		for bi in branches.size():
			var b: Dictionary = branches[bi]
			var color: Color = b["color"]
			var slots: Array = b.get("slots", [])
			var owned_n: int = int(b.get("owned", 0))
			var pulse_b := 0.5 + 0.5 * sin(phase * 0.9 + float(bi) * 2.1)
			if not slots.is_empty():
				var far_slot: Vector2 = slots[0]
				for s in slots:
					if CANVAS_CENTER.distance_to(s) > CANVAS_CENTER.distance_to(far_slot):
						far_slot = s
				var dir := (far_slot - CANVAS_CENTER).normalized()
				var spread := 0.32
				var a0 := dir.angle() - spread
				var a1 := dir.angle() + spread
				var far_r := CANVAS_CENTER.distance_to(far_slot) + 44.0
				var fan := PackedVector2Array([CANVAS_CENTER])
				for k in 9:
					var ang := lerpf(a0, a1, float(k) / 8.0)
					fan.append(CANVAS_CENTER + Vector2(cos(ang), sin(ang)) * far_r)
				draw_colored_polygon(fan, Color(color.r, color.g, color.b, 0.020 + 0.013 * float(owned_n) + 0.008 * pulse_b))
				var edge_a := CANVAS_CENTER + Vector2(cos(a0), sin(a0)) * far_r
				var edge_b := CANVAS_CENTER + Vector2(cos(a1), sin(a1)) * far_r
				draw_line(CANVAS_CENTER + Vector2(cos(a0), sin(a0)) * 46.0, edge_a, Color(color.r, color.g, color.b, 0.14), 1.2, true)
				draw_line(CANVAS_CENTER + Vector2(cos(a1), sin(a1)) * 46.0, edge_b, Color(color.r, color.g, color.b, 0.14), 1.2, true)
			for k in 10:
				var ang2 := float(k) * 0.897 + float(bi) * 1.3
				var rr := 60.0 + float(k % 3) * 24.0
				var anchor: Vector2 = slots[mini(slots.size() - 1, 2)] if slots.size() > 2 else CANVAS_CENTER
				var sp := anchor + Vector2(cos(ang2) * rr, sin(ang2 * 1.3 + phase * 0.25) * rr * 0.8)
				var tw2 := 0.35 + 0.65 * (0.5 + 0.5 * sin(phase * 1.7 + float(k) * 1.9 + float(bi)))
				draw_circle(sp, 1.6, Color(color.r, color.g, color.b, 0.50 * tw2))
		# Konzentrische Holo-Ringe mit rotierenden Skalenstrichen.
		for ri in 3:
			var rad := 118.0 + float(ri) * 92.0
			draw_arc(CANVAS_CENTER, rad, 0.0, TAU, 96, Color(0.55, 0.72, 0.98, 0.055 - 0.010 * float(ri)), 1.2, true)
			var ticks := 16 + ri * 8
			for ti in ticks:
				var ta := float(ti) * TAU / float(ticks) + phase * (0.035 if (ri % 2) == 1 else -0.025)
				var inner := rad - (5.0 if (ti % 4) == 0 else 2.5)
				var tc := Color(0.62, 0.80, 1.0, 0.18 if (ti % 4) == 0 else 0.08)
				draw_line(CANVAS_CENTER + Vector2(cos(ta), sin(ta)) * inner, CANVAS_CENTER + Vector2(cos(ta), sin(ta)) * rad, tc, 1.0, true)
		_draw_core()
		# Konstellations-Sockel: alle künftigen Slots als zarte Holo-Rauten andeuten.
		for bi in branches.size():
			var bslot: Dictionary = branches[bi]
			var scol: Color = bslot["color"]
			var sslots: Array = bslot.get("slots", [])
			var sown: int = int(bslot.get("owned", 0))
			for si in sslots.size():
				var sp0: Vector2 = sslots[si]
				var sp_pulse := 0.5 + 0.5 * sin(phase * 1.1 + float(si) * 0.7 + float(bi) * 2.0)
				var sa := 0.10 + 0.05 * sp_pulse + 0.015 * float(sown)
				var sock := PackedVector2Array([
					sp0 + Vector2(0.0, -15.0), sp0 + Vector2(27.0, -8.0), sp0 + Vector2(34.0, 0.0), sp0 + Vector2(27.0, 8.0),
					sp0 + Vector2(0.0, 15.0), sp0 + Vector2(-27.0, 8.0), sp0 + Vector2(-34.0, 0.0), sp0 + Vector2(-27.0, -8.0),
				])
				sock.append(sock[0])
				draw_polyline(sock, Color(scol.r, scol.g, scol.b, sa), 1.1, false)
				draw_circle(sp0, 2.2, Color(scol.r, scol.g, scol.b, sa * 1.6))
		# Verbindungen: Kern → Wurzeln, Knoten → nächste Knoten.
		for b in branches:
			var branch: Dictionary = b
			var color: Color = branch["color"]
			var edges: Array = branch.get("edges", [])
			for ei in edges.size():
				var e: Dictionary = edges[ei]
				var p0: Vector2 = e["from"]
				var p1: Vector2 = e["to"]
				var st: String = str(e["state"])
				var owned_link := st == "unlocked" or st == "maxed"
				if bool(e.get("is_root", false)):
					var rdir := (p1 - CANVAS_CENTER).normalized()
					p0 = CANVAS_CENTER + rdir * (CORE_RADIUS + 8.0)
				var bend := 9.0 if (ei % 2) == 0 else -9.0
				if bool(e.get("is_root", false)):
					bend = 0.0
				var pts := _curve_points(p0, p1, bend, 26)
				if pts.is_empty():
					continue
				# Breite Scheinlagen ohne Antialiasing (weich und deutlich günstiger zu rastern);
				# nur die dünne Kernlinie behält Kantenglättung.
				draw_polyline(pts, Color(color.r, color.g, color.b, 0.07), 13.0, false)
				draw_polyline(pts, Color(color.r, color.g, color.b, 0.15), 7.0, false)
				if owned_link:
					draw_polyline(pts, Color(color.r, color.g, color.b, 0.92), 3.0, true)
					draw_polyline(pts, Color(1.0, 1.0, 1.0, 0.46), 1.1, false)
				else:
					var pulse := 0.62 + 0.30 * sin(phase * 2.6 + float(ei))
					var dash_count := 8
					for d in dash_count:
						var t0 := (float(d) + fposmod(phase * 0.38, 1.0)) / float(dash_count)
						if t0 >= 0.96:
							continue
						var t1 := minf(t0 + 0.06, 0.98)
						var seg := _curve_slice(p0, p1, bend, t0, t1)
						draw_polyline(seg, Color(color.r, color.g, color.b, 0.84 * pulse), 2.8, false)
						draw_polyline(seg, Color(1.0, 1.0, 1.0, 0.42 * pulse), 1.0, false)
					# Pfeilspitze kurz vor der Grenze des nächsten Knotens.
					var seg_len := p0.distance_to(p1)
					if seg_len > 56.0:
						var tip_t := clampf(1.0 - 40.0 / seg_len, 0.60, 0.90)
						var tip := _curve_pos(p0, p1, bend, tip_t)
						var ahead := _curve_pos(p0, p1, bend, minf(tip_t + 0.04, 0.99))
						var dir := (ahead - tip).normalized()
						if dir.length() > 0.1:
							var perp := Vector2(-dir.y, dir.x)
							var arrow := PackedVector2Array([tip + dir * 2.5, tip - dir * 8.5 + perp * 5.2, tip - dir * 8.5 - perp * 5.2, tip + dir * 2.5])
							draw_colored_polygon(arrow, Color(color.r, color.g, color.b, 0.88 * pulse))
				for k in 3:
					var tk := fposmod(phase * 0.26 + float(ei) * 0.27 + float(k) / 3.0, 1.0)
					var sp2 := _curve_pos(p0, p1, bend, tk)
					var spark_a := 0.35 + 0.65 * sin(tk * PI)
					draw_circle(sp2, 5.0, Color(color.r, color.g, color.b, 0.18 * spark_a))
					draw_circle(sp2, 1.9, Color(1.0, 1.0, 1.0, 0.88 * spark_a))

	func _draw_core() -> void:
		var pulse := 0.5 + 0.5 * sin(phase * 1.6)
		var cc := core_color
		draw_circle(CANVAS_CENTER, 64.0, Color(cc.r, cc.g, cc.b, 0.040 + 0.022 * pulse))
		draw_circle(CANVAS_CENTER, 56.0, Color(cc.r, cc.g, cc.b, 0.062 + 0.030 * pulse))
		draw_circle(CANVAS_CENTER, 47.0, Color(cc.r, cc.g, cc.b, 0.085 + 0.040 * pulse))
		draw_circle(CANVAS_CENTER, 38.0, Color(0.030, 0.050, 0.108, 0.96))
		draw_circle(CANVAS_CENTER, 33.0, Color(cc.r * 0.14 + 0.030, cc.g * 0.14 + 0.050, cc.b * 0.16 + 0.090, 0.90))
		# Fester Leuchtring mit Skalenstrichen.
		draw_arc(CANVAS_CENTER, 39.5, 0.0, TAU, 64, Color(cc.r, cc.g, cc.b, 0.70), 1.8, true)
		for i in 24:
			var ta := float(i) * TAU / 24.0 + phase * 0.10
			var r0 := 51.0 if (i % 3) == 0 else 52.5
			draw_line(CANVAS_CENTER + Vector2(cos(ta), sin(ta)) * r0, CANVAS_CENTER + Vector2(cos(ta), sin(ta)) * 55.0, Color(cc.r, cc.g, cc.b, 0.50 if (i % 3) == 0 else 0.26), 1.4, true)
		# Drei rotierende Lichtbögen um den Kern.
		for i in 3:
			var a0 := phase * (0.42 + 0.10 * float(i)) + float(i) * TAU / 3.0
			draw_arc(CANVAS_CENTER, 44.5 + float(i) * 2.5, a0, a0 + 1.05, 22, Color(cc.r, cc.g, cc.b, 0.62), 2.3, true)
			draw_circle(CANVAS_CENTER + Vector2(cos(a0), sin(a0)) * (44.5 + float(i) * 2.5), 2.2, Color(1.0, 0.97, 0.88, 0.90))
		# Sechs pulsierende Eckfunken.
		for i in 6:
			var ang := float(i) * TAU / 6.0 - phase * 0.25
			var sp := CANVAS_CENTER + Vector2(cos(ang), sin(ang)) * 58.0
			var tw := 0.4 + 0.6 * (0.5 + 0.5 * sin(phase * 1.9 + float(i) * 1.4))
			draw_circle(sp, 4.0, Color(cc.r, cc.g, cc.b, 0.18 * tw))
			draw_circle(sp, 1.9, Color(1.0, 0.96, 0.84, 0.82 * tw))

	func _ctrl(p0: Vector2, p1: Vector2, bend: float) -> Vector2:
		var mid := (p0 + p1) * 0.5
		var dir := (p1 - p0).normalized()
		var perp := Vector2(-dir.y, dir.x)
		return mid + perp * bend

	func _curve_pos(p0: Vector2, p1: Vector2, bend: float, t: float) -> Vector2:
		var c := _ctrl(p0, p1, bend)
		var u := 1.0 - t
		return p0 * (u * u) + c * (2.0 * u * t) + p1 * (t * t)

	func _curve_points(p0: Vector2, p1: Vector2, bend: float, count: int) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in count:
			pts.append(_curve_pos(p0, p1, bend, float(i) / float(count - 1)))
		return pts

	func _curve_slice(p0: Vector2, p1: Vector2, bend: float, t0: float, t1: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in 5:
			pts.append(_curve_pos(p0, p1, bend, lerpf(t0, t1, float(i) / 4.0)))
		return pts


## Zweig-Plakette: schräge Glasplatte hinter dem Zweignamen mit Akzentkante, Symbolplatz
## und Fortschrittsbalken (gefüllt nach investierten Punkten im Zweig).
class BranchPlate extends Control:
	var color: Color = Color.WHITE
	var owned: int = 0
	var total: int = 9
	var phase: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func configure(new_color: Color, new_owned: int, new_total: int) -> void:
		color = new_color
		owned = clampi(new_owned, 0, maxi(1, new_total))
		total = maxi(1, new_total)
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 24.0 or h < 12.0:
			return
		var c := color
		var pulse := 0.5 + 0.5 * sin(phase * 1.3)
		var plate := PackedVector2Array([
			Vector2(0.0, 3.0), Vector2(w - 12.0, 3.0), Vector2(w, 15.0),
			Vector2(w, h - 3.0), Vector2(8.0, h - 3.0), Vector2(0.0, h - 11.0),
		])
		if owned > 0:
			var glow := PackedVector2Array()
			for p in plate:
				glow.append(Vector2(w * 0.5, h * 0.5) + (p - Vector2(w * 0.5, h * 0.5)) * 1.04)
			draw_colored_polygon(glow, Color(c.r, c.g, c.b, 0.05 + 0.02 * pulse))
		draw_colored_polygon(plate, Color(c.r * 0.09 + 0.022, c.g * 0.09 + 0.034, c.b * 0.10 + 0.072, 0.86))
		# Obere Lichtkante.
		var band := PackedVector2Array([Vector2(0.0, 3.0), Vector2(w - 12.0, 3.0), Vector2(w, 15.0), Vector2(w, 20.0), Vector2(w - 12.0, 8.0), Vector2(0.0, 8.0)])
		draw_colored_polygon(band, Color(c.r, c.g, c.b, 0.16))
		draw_polyline(_closed(plate), Color(c.r, c.g, c.b, 0.52), 1.2, true)
		# Akzentkante links.
		draw_colored_polygon(PackedVector2Array([Vector2(0.0, 3.0), Vector2(3.0, 3.0), Vector2(3.0, h - 9.0), Vector2(0.0, h - 11.0)]), Color(c.r, c.g, c.b, 0.92))
		# Symbolplatz (Hex-Rahmen) für die Zweig-Glyphe.
		var gx := 17.0
		var gy := h * 0.5
		var gh := PackedVector2Array([
			Vector2(gx - 7.5, gy - 8.0), Vector2(gx + 7.5, gy - 8.0), Vector2(gx + 11.0, gy),
			Vector2(gx + 7.5, gy + 8.0), Vector2(gx - 7.5, gy + 8.0), Vector2(gx - 11.0, gy),
		])
		draw_colored_polygon(gh, Color(c.r, c.g, c.b, 0.14))
		draw_polyline(_closed(gh), Color(c.r, c.g, c.b, 0.60), 1.2, true)
		# Fortschrittsbalken unter den Texten.
		var bar_x := 33.0
		var bar_w := maxf(10.0, w - bar_x - 14.0)
		var bar_y := h - 6.0
		draw_line(Vector2(bar_x, bar_y), Vector2(bar_x + bar_w, bar_y), Color(0.42, 0.55, 0.74, 0.34), 2.4, true)
		var ratio := clampf(float(owned) / float(total), 0.0, 1.0)
		if ratio > 0.0:
			draw_line(Vector2(bar_x, bar_y), Vector2(bar_x + bar_w * ratio, bar_y), Color(c.r, c.g, c.b, 0.95), 2.6, true)
			var tip_x := bar_x + bar_w * ratio
			draw_circle(Vector2(tip_x, bar_y), 3.4, Color(c.r, c.g, c.b, 0.24 + 0.12 * pulse))
			draw_circle(Vector2(tip_x, bar_y), 1.7, Color(1.0, 1.0, 1.0, 0.92))
		for i in total:
			var tx := bar_x + bar_w * (float(i) / float(total))
			draw_line(Vector2(tx, bar_y - 1.0), Vector2(tx, bar_y + 1.0), Color(0.02, 0.04, 0.08, 0.85), 1.0, true)

	func _closed(pts: PackedVector2Array) -> PackedVector2Array:
		var out := PackedVector2Array(pts)
		out.append(pts[0])
		return out


## Detailkarten-Schmuck: Akzentlinie oben und Eckklammern (liegt über der Karte, zeichnet
## nur im Randbereich und blockiert keine Eingaben).
class DetailFrame extends Control:
	var accent: Color = Color("#ffd86b")

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func configure(new_accent: Color) -> void:
		accent = new_accent
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 24.0 or h < 24.0:
			return
		var a := accent
		draw_line(Vector2(26.0, 3.0), Vector2(w * 0.5 - 8.0, 3.0), Color(a.r, a.g, a.b, 0.0), 2.0, true)
		draw_line(Vector2(w * 0.5 + 8.0, 3.0), Vector2(w - 26.0, 3.0), Color(a.r, a.g, a.b, 0.55), 2.0, true)
		var dia := PackedVector2Array([Vector2(w * 0.5, 0.4), Vector2(w * 0.5 + 4.2, 3.2), Vector2(w * 0.5, 6.0), Vector2(w * 0.5 - 4.2, 3.2)])
		draw_colored_polygon(dia, Color(a.r, a.g, a.b, 0.95))
		var bc := Color(a.r, a.g, a.b, 0.65)
		for corner in 4:
			var cx := 6.0 if (corner % 2) == 0 else w - 6.0
			var cy := 10.0 if corner < 2 else h - 6.0
			var sx := 1.0 if (corner % 2) == 0 else -1.0
			var sy := 1.0 if corner < 2 else -1.0
			draw_line(Vector2(cx, cy), Vector2(cx + sx * 8.0, cy), bc, 1.6, true)
			draw_line(Vector2(cx, cy), Vector2(cx, cy + sy * 8.0), bc, 1.6, true)


## Holo-Kristall (100 × 48): sechseckiger Leuchtknoten mit Glyphen-Wasserzeichen, Name,
## Kosten-Sockel am rechten Rand und Stufen-Pips. Freigeschaltete Knoten füllen sich
## mit der Zweigfarbe, der nächste Knoten pulsiert, spätere Stufen werden gar nicht
## erst erzeugt.
class HoloNodeButton extends Button:
	var node_id: String = ""
	var state: String = "available"
	var branch_color: Color = Color.WHITE
	var cost: int = 1
	var glyph: String = "◆"
	var tier: int = 1
	var phase: float = 0.0
	var hovered: bool = false
	var _seed: float = 0.0
	var _name_label: Label
	var _cost_label: Label
	var _glyph_label: Label

	func setup(info: Dictionary, new_state: String, color: Color, new_cost: int) -> void:
		node_id = str(info.get("id", ""))
		state = new_state
		branch_color = color
		cost = new_cost
		glyph = str(info.get("glyph", "◆"))
		tier = clampi(int(info.get("tier", 1)), 1, 5)
		flat = true
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		# Druck-Sound übernimmt das Panel/Game (ui_confirm bei Erfolg, ui_error bei Fehlschlag):
		# der automatische ui_click der UI-Hooks wird dadurch nicht zusätzlich abgespielt.
		set_meta("eb_sfx_press", "")
		for sb_name in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(sb_name, StyleBoxEmpty.new())
		_seed = float(abs(hash(node_id)) % 628) / 100.0
		_glyph_label = UIStyle.label(glyph, 28, color.lightened(0.25), 700, true)
		_glyph_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_glyph_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_glyph_label.position = Vector2(4.0, 0.0)
		_glyph_label.size = Vector2(NODE_W - 8.0, NODE_H)
		_glyph_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glyph_label.modulate = Color(1.0, 1.0, 1.0, 0.22)
		add_child(_glyph_label)
		var node_name := str(info.get("name", ""))
		var name_size := 10 if (not node_name.contains(" ") and node_name.length() > 13) else 11
		_name_label = UIStyle.label(node_name, name_size, UIStyle.TEXT_BRIGHT, 700)
		_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_name_label.position = Vector2(5.0, 3.0)
		_name_label.size = Vector2(NODE_W - 20.0, 28.0)
		_name_label.add_theme_constant_override("outline_size", 4)
		_name_label.add_theme_color_override("font_outline_color", Color(0.012, 0.020, 0.050, 1.0))
		_name_label.add_theme_constant_override("line_spacing", -4)
		_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_name_label)
		_cost_label = UIStyle.label(str(cost), 11, Color("#ffe9a8"), 700, true)
		_cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_cost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_cost_label.position = Vector2(NODE_W - 17.0, NODE_H * 0.5 - 8.0)
		_cost_label.size = Vector2(19.0, 16.0)
		_cost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_cost_label)
		apply_state(new_state, color)

	func apply_state(new_state: String, color: Color) -> void:
		state = new_state
		branch_color = color
		var owned := state == "unlocked" or state == "maxed"
		var avail := state == "available"
		var ready := state == "ready"
		var name_col := UIStyle.TEXT_BRIGHT
		var cost_col := Color("#ffe9a8")
		if owned:
			name_col = Color("#fffbf0")
			cost_col = Color("#ffe9a8")
		elif avail:
			name_col = Color("#f6fdff")
			cost_col = Color("#c4ffe9")
		elif ready:
			name_col = Color("#c2d3e8")
			cost_col = Color("#a8bddb")
		if _name_label != null:
			_name_label.add_theme_color_override("font_color", name_col)
		if _cost_label != null:
			_cost_label.add_theme_color_override("font_color", cost_col)
			_cost_label.text = str(cost)
		if _glyph_label != null:
			_glyph_label.add_theme_color_override("font_color", color.lightened(0.40))
			_glyph_label.modulate = Color(1.0, 1.0, 1.0, 0.30 if owned else 0.22 if avail else 0.12)
			_glyph_label.size = Vector2(NODE_W - 18.0, NODE_H - 8.0)
			_glyph_label.position = Vector2(0.0, 0.0)
		queue_redraw()

	func set_hovered(value: bool) -> void:
		if hovered == value:
			return
		hovered = value
		queue_redraw()

	func _process(_delta: float) -> void:
		# Wird vom Panel nicht gebraucht; Animation läuft über set_phase aus dem Panel.
		pass

	func set_phase(value: float) -> void:
		phase = value
		queue_redraw()

	func _glow_alpha() -> float:
		var pulse := 0.5 + 0.5 * sin(phase * 2.3 + _seed)
		match state:
			"unlocked", "maxed":
				return 0.22 + 0.05 * pulse + (0.07 if hovered else 0.0)
			"available":
				return 0.20 + 0.18 * pulse + (0.09 if hovered else 0.0)
			"ready":
				return 0.09 + (0.04 if hovered else 0.0)
		return 0.0

	## Sechseck-Pfad (breite Platte mit abgeschrägten Ecken) um den Mittelpunkt.
	func _hex_poly(center: Vector2, half_w: float, half_h: float, cut: float) -> PackedVector2Array:
		var c := minf(cut, half_w * 0.6)
		return PackedVector2Array([
			center + Vector2(-half_w + c, -half_h), center + Vector2(half_w - c, -half_h),
			center + Vector2(half_w, 0.0), center + Vector2(half_w - c, half_h),
			center + Vector2(-half_w + c, half_h), center + Vector2(-half_w, 0.0),
		])

	func _closed(pts: PackedVector2Array) -> PackedVector2Array:
		var out := PackedVector2Array(pts)
		if not out.is_empty():
			out.append(out[0])
		return out

	func _draw() -> void:
		var w := NODE_W
		var h := NODE_H
		var c := branch_color
		var owned := state == "unlocked" or state == "maxed"
		var avail := state == "available"
		var ready := state == "ready"
		var center := Vector2(w * 0.5, h * 0.5)
		var ga := _glow_alpha()
		if ga > 0.0:
			for layer in 3:
				var grow := 3.5 + 3.0 * float(layer + 1)
				draw_colored_polygon(_hex_poly(center, w * 0.5 + grow, h * 0.5 + grow, 16.0 + float(layer) * 2.0), Color(c.r, c.g, c.b, ga * (0.26 - 0.06 * float(layer))))
		# Sockelschatten und gefüllte Hex-Platte.
		draw_colored_polygon(_hex_poly(center + Vector2(0.0, 3.0), w * 0.5, h * 0.5, 14.0), Color(0.0, 0.005, 0.02, 0.34))
		var body: Color
		var lit: Color
		var rim: Color
		if owned:
			body = Color(clampf(c.r * 0.30 + 0.035, 0.0, 1.0), clampf(c.g * 0.30 + 0.050, 0.0, 1.0), clampf(c.b * 0.32 + 0.080, 0.0, 1.0), 1.0)
			lit = Color(clampf(c.r * 0.56 + 0.060, 0.0, 1.0), clampf(c.g * 0.56 + 0.075, 0.0, 1.0), clampf(c.b * 0.56 + 0.105, 0.0, 1.0), 1.0)
			rim = Color(clampf(c.r + 0.26, 0.0, 1.0), clampf(c.g + 0.24, 0.0, 1.0), clampf(c.b + 0.16, 0.0, 1.0), 0.86)
		elif avail:
			body = Color(clampf(c.r * 0.20 + 0.025, 0.0, 1.0), clampf(c.g * 0.20 + 0.040, 0.0, 1.0), clampf(c.b * 0.24 + 0.075, 0.0, 1.0), 1.0)
			lit = Color(clampf(c.r * 0.38 + 0.050, 0.0, 1.0), clampf(c.g * 0.38 + 0.065, 0.0, 1.0), clampf(c.b * 0.42 + 0.100, 0.0, 1.0), 1.0)
			rim = Color(clampf(c.r + 0.20, 0.0, 1.0), clampf(c.g + 0.22, 0.0, 1.0), clampf(c.b + 0.22, 0.0, 1.0), 0.88)
		elif ready:
			body = Color(clampf(c.r * 0.12 + 0.045, 0.0, 1.0), clampf(c.g * 0.12 + 0.060, 0.0, 1.0), clampf(c.b * 0.14 + 0.095, 0.0, 1.0), 1.0)
			lit = Color(clampf(c.r * 0.20 + 0.070, 0.0, 1.0), clampf(c.g * 0.20 + 0.090, 0.0, 1.0), clampf(c.b * 0.22 + 0.125, 0.0, 1.0), 1.0)
			rim = Color(0.60, 0.74, 0.92, 0.55)
		else:
			body = Color(0.07, 0.10, 0.16, 1.0)
			lit = Color(0.11, 0.15, 0.22, 1.0)
			rim = Color(0.45, 0.53, 0.64, 0.4)
		if hovered:
			lit = lit.lightened(0.09)
			rim = rim.lightened(0.10)
			rim.a = minf(1.0, rim.a + 0.12)
		draw_colored_polygon(_hex_poly(center, w * 0.5 - 1.0, h * 0.5 - 1.0, 14.0), body)
		# Obere Lichtkante (facettierte Kristallfläche).
		draw_colored_polygon(_hex_poly(center + Vector2(0.0, -h * 0.16), w * 0.5 - 7.0, h * 0.5 - 8.0, 11.0), Color(lit.r, lit.g, lit.b, 0.72 if owned else 0.55 if avail else 0.38))
		if owned:
			# Wandernder Lichtschimmer über die Platte.
			var sweep := fposmod(phase * 0.45 + _seed, 1.0)
			var sx := 6.0 + sweep * float(w - 12.0)
			draw_line(Vector2(sx, 7.0), Vector2(sx - 6.0, h - 7.0), Color(1.0, 1.0, 1.0, 0.16), 2.0, true)
		var border := _closed(_hex_poly(center, w * 0.5 - 1.0, h * 0.5 - 1.0, 14.0))
		draw_polyline(border, Color(rim.r, rim.g, rim.b, rim.a * (0.90 if owned else 0.95)), 2.2 if owned else 1.7, true)
		if avail:
			var pulse := 0.5 + 0.5 * sin(phase * 2.6 + _seed)
			var outer := _closed(_hex_poly(center, w * 0.5 + 2.0 + 1.5 * pulse, h * 0.5 + 2.0 + 1.5 * pulse, 15.0))
			draw_polyline(outer, Color(c.r, c.g, c.b, 0.30 + 0.45 * pulse), 1.6, true)
		if hovered:
			var hot := _closed(_hex_poly(center, w * 0.5 + 2.5, h * 0.5 + 2.5, 15.0))
			draw_polyline(hot, Color(1.0, 1.0, 1.0, 0.55), 1.4, true)
		# Kleine Eckklammern als Holo-Rahmen.
		var tick := Color(rim.r, rim.g, rim.b, 0.95 if owned or avail else 0.5)
		for px in [Vector2(center.x - w * 0.5 + 4.0, center.y - h * 0.5 + 4.0), Vector2(center.x + w * 0.5 - 4.0, center.y + h * 0.5 - 4.0)]:
			var dir := Vector2(1.0, 1.0) if px.x < center.x else Vector2(-1.0, -1.0)
			draw_line(px, px + Vector2(dir.x * 6.0, 0.0), tick, 1.2, true)
			draw_line(px, px + Vector2(0.0, dir.y * 4.0), tick, 1.2, true)
		# Stufen-Pips (5 Rauten, gefüllt bis zur Stufe) unten mittig.
		var pip_col := Color(1.0, 0.92, 0.66, 0.98) if owned else Color(c.r, c.g, c.b, 0.95) if avail else Color(0.66, 0.78, 0.95, 0.70)
		for i in 5:
			var pc := Vector2(center.x - 16.0 + float(i) * 8.0, h - 6.5)
			var pr := 2.9 if i < tier else 1.9
			var pts := PackedVector2Array([pc + Vector2(0.0, -pr), pc + Vector2(pr, 0.0), pc + Vector2(0.0, pr), pc + Vector2(-pr, 0.0)])
			if i < tier:
				draw_circle(pc, pr + 1.4, Color(pip_col.r, pip_col.g, pip_col.b, 0.16))
				draw_colored_polygon(pts, pip_col)
			else:
				draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(0.58, 0.68, 0.82, 0.40), 1.0, true)
		# Statusmarke oben links: Goldstern (freigeschaltet), Raute (freischaltbar), Schloss (zu wenig Punkte).
		if owned:
			var star_c := Vector2(11.0, h - 9.0)
			var sa := 0.78 + 0.22 * sin(phase * 1.9 + _seed)
			draw_circle(star_c, 6.4, Color(1.0, 0.86, 0.42, 0.22 * sa))
			draw_colored_polygon(_star_poly(star_c, 4.9, 2.0), Color(1.0, 0.94, 0.68, 0.98 * sa))
		elif avail:
			var ma := 0.62 + 0.38 * sin(phase * 2.6 + _seed)
			var mc := Vector2(10.5, h - 9.0)
			var diamond := PackedVector2Array([mc + Vector2(0.0, -4.4), mc + Vector2(4.0, 0.0), mc + Vector2(0.0, 4.4), mc + Vector2(-4.0, 0.0)])
			draw_colored_polygon(diamond, Color(c.r, c.g, c.b, 0.60 + 0.38 * ma))
			draw_circle(mc, 1.3, Color(1.0, 1.0, 1.0, 0.75 + 0.25 * ma))
		elif ready:
			var lc := Vector2(10.5, h - 9.0)
			var lock_col := Color(0.72, 0.82, 0.96, 0.78)
			draw_rect(Rect2(lc.x - 4.6, lc.y - 1.0, 9.2, 6.4), lock_col)
			draw_arc(lc + Vector2(0.0, -1.2), 3.2, PI, TAU, 10, lock_col, 1.5, true)
			draw_circle(lc + Vector2(0.0, 2.2), 1.1, Color(0.06, 0.09, 0.15, 0.95))
		# Kosten-Sockel am rechten Rand (kleines Hex mit Zahl).
		var socket := Vector2(w - 4.0, h * 0.5)
		var hex_c := Color(0.020, 0.035, 0.080, 0.96)
		draw_colored_polygon(_hex_poly(socket, 10.5, 10.5, 4.2), hex_c)
		var socket_ring := Color(1.0, 0.88, 0.52, 0.95) if owned else Color(c.r, c.g, c.b, 0.92) if avail else Color(0.62, 0.76, 0.94, 0.70)
		draw_polyline(_closed(_hex_poly(socket, 9.4, 9.4, 3.8)), socket_ring, 1.6, true)

	func _star_poly(center: Vector2, outer: float, inner: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in 10:
			var ang := -PI * 0.5 + float(i) * PI / 5.0
			var rad := outer if (i % 2) == 0 else inner
			pts.append(center + Vector2(cos(ang), sin(ang)) * rad)
		return pts

## Freischalt-Burst: kurzer Ring aus Sternen und Funken um den neuen Knoten.
## Prozessiert sich selbst (kein Tween, keine Lambdas), damit ein Neuaufbau der
## Knoten-Buttons den Effekt nicht abbricht.
class BurstFX extends Control:
	var origin: Vector2 = Vector2.ZERO
	var color: Color = Color.WHITE
	var max_radius: float = 96.0
	var progress: float = 0.0
	const LIFE := 0.55

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(true)

	func _process(delta: float) -> void:
		var ts := Engine.time_scale
		var dt := delta / ts if ts > 0.001 else 1.0 / 60.0
		progress = minf(1.0, progress + dt / LIFE)
		queue_redraw()
		if progress >= 1.0:
			queue_free()

	func _draw() -> void:
		var t := clampf(progress, 0.0, 1.0)
		var a := (1.0 - t) * (1.0 - t)
		if a <= 0.004:
			return
		var r := 18.0 + t * max_radius
		draw_arc(origin, r, 0.0, TAU, 48, Color(color.r, color.g, color.b, 0.85 * a), 3.0, true)
		draw_arc(origin, r * 0.64, 0.0, TAU, 36, Color(1.0, 1.0, 1.0, 0.65 * a), 1.8, true)
		for i in 12:
			var ang := float(i) * TAU / 12.0 + t * 0.8
			var dir := Vector2(cos(ang), sin(ang))
			var p0 := origin + dir * (r * 0.72)
			var p1 := origin + dir * (r * 1.16)
			draw_line(p0, p1, Color(color.r, color.g, color.b, 0.9 * a), 2.4, true)
			draw_circle(origin + dir * (r * 1.16), 3.0 * a, Color(1.0, 0.96, 0.84, 0.95 * a))
		draw_circle(origin, 22.0 * a, Color(1.0, 1.0, 1.0, 0.55 * a))


# ==============================================================================
# Lebenszyklus
# ==============================================================================

func _ready() -> void:
	layer = 66
	set_process(false)
	_build()
	_root.visible = false


## Öffnet das Skill-Tree-Fenster für einen Turm. Erwartet einen Turm mit TowerProgress.
func open_for(tower: Tower) -> void:
	if not is_inside_tree() or tower == null or not is_instance_valid(tower):
		return
	if tower.get_progress() == null or not SkillTrees.has_tree(tower.get_type()):
		return
	_tower = tower
	_hovered_id = ""
	_confirm_visible = false
	_anim_t = 0.0
	_status_label.text = "Klicke einen leuchtenden Knoten an. Ab Stufe 2/3 gabelt sich jeder Zweig in zwei Wege."
	_open = true
	_visible_signature = ""
	_views_tower_type = ""
	_root.visible = true
	set_process(true)
	_refresh()
	_root.modulate.a = 0.0
	_panel.pivot_offset = Vector2(PANEL_W, PANEL_H) * 0.5
	_panel.scale = Vector2(0.965, 0.965)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_ignore_time_scale(true)
	_tween.set_parallel(true)
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_root, "modulate:a", 1.0, 0.16)
	_tween.tween_property(_panel, "scale", Vector2.ONE, 0.22)


## Schließt die Ansicht (ohne closed-Signal, z. B. beim Welt-Reset).
func close_instant() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_open = false
	set_process(false)
	if _sparks != null:
		for child in _sparks.get_children():
			child.queue_free()
	_root.visible = false
	_root.modulate.a = 1.0
	_panel.scale = Vector2.ONE
	_tower = null
	_hovered_id = ""
	_confirm_visible = false
	_tip_fit_stage = -1
	_tip_dense_level = 0


## Schließt die Ansicht und meldet das Schließen an Game (Pause wird beendet).
func close() -> void:
	if not _open:
		return
	close_instant()
	closed.emit()


func is_open() -> bool:
	return _open


func get_tower() -> Tower:
	return _tower


func get_hovered_node_id() -> String:
	return _hovered_id


## Aktualisiert die Ansicht nach Freischalten, Zurücksetzen oder Levelaufstieg.
func refresh_from_tower() -> void:
	if not _open:
		return
	if _tower == null or not is_instance_valid(_tower) or _tower.get_progress() == null:
		close()
		return
	_refresh()


## Setzt den Hover gezielt (für Tests und Tastaturfokus). Nur sichtbare Knoten
## (freigeschaltet oder eine der nächsten) haben ein Datenblatt.
func hover_node(node_id: String) -> void:
	if _tower == null or not is_instance_valid(_tower) or _tower.get_progress() == null:
		return
	var ttype := _tower.get_type()
	if SkillTrees.node(ttype, node_id).is_empty() or not is_visible_node(node_id):
		_hovered_id = ""
		_update_hover_flags()
		_update_detail()
		return
	_hovered_id = node_id
	_update_hover_flags()
	_update_detail()


## Text des aktuell angezeigten Datenblatts (Name, Beschreibung, Kosten, Voraussetzung,
## Aktuell/Nach Freischaltung, Einschränkung, Zustand).
func get_tooltip_text() -> String:
	if not _open or _tower == null or not is_instance_valid(_tower) or _hovered_id.is_empty():
		return ""
	if not is_visible_node(_hovered_id):
		return ""
	var unlocked: Array = _tower.get_progress().unlocked if _tower.get_progress() != null else []
	var lines := SkillTrees.tooltip_lines(_tower.get_type(), _hovered_id, unlocked)
	lines.append("Status: %s" % STATE_LABELS.get(node_state(_hovered_id), ""))
	return "\n".join(lines)


## Zustand eines Knotens: "locked" (verborgen), "ready" (nächster Knoten, zu wenig Punkte),
## "available" (nächster Knoten, freischaltbar), "unlocked" oder "maxed" (Meister).
func node_state(node_id: String) -> String:
	if _tower == null or not is_instance_valid(_tower) or _tower.get_progress() == null:
		return "locked"
	var progress := _tower.get_progress()
	var info := SkillTrees.node(_tower.get_type(), node_id)
	if info.is_empty():
		return "locked"
	if progress.has_skill(node_id):
		return "maxed" if int(info.get("cost", 0)) >= 3 else "unlocked"
	var req := str(info.get("requires", ""))
	if SkillTrees.exclusive_sibling_owned(_tower.get_type(), node_id, progress.unlocked):
		return "locked"
	var reachable := req.is_empty() or progress.has_skill(req)
	if not reachable:
		return "locked"
	if progress.available_points() < int(info.get("cost", 1)):
		return "ready"
	return "available"


## Sichtbare Knoten in Reihenfolge (je Zweig: alle besessenen + die nächsten).
func get_visible_node_ids() -> Array[String]:
	var out: Array[String] = []
	if _tower == null or not is_instance_valid(_tower) or _tower.get_progress() == null:
		return out
	for bi in SkillTrees.branches(_tower.get_type()).size():
		for entry in _visible_entries(bi):
			out.append(str(entry["id"]))
	return out


func is_visible_node(node_id: String) -> bool:
	return get_visible_node_ids().has(node_id)


## IDs aller nächsten Knoten eines Zweigs (an der Gabelung zwei; leer, wenn der Zweig
## vollendet oder unbekannt ist).
func get_next_node_ids(branch_index: int) -> Array[String]:
	var out: Array[String] = []
	if _tower == null or not is_instance_valid(_tower) or _tower.get_progress() == null:
		return out
	var ttype := _tower.get_type()
	var progress := _tower.get_progress()
	var b := SkillTrees.branch(ttype, branch_index)
	if b.is_empty():
		return out
	for n in b["nodes"]:
		var nid := str(n["id"])
		if progress.has_skill(nid):
			continue
		var req := str(n.get("requires", ""))
		if SkillTrees.exclusive_sibling_owned(ttype, nid, progress.unlocked):
			continue
		if req.is_empty() or progress.has_skill(req):
			out.append(nid)
	return out


## Erster nächster Knoten eines Zweigs ("" wenn der Zweig vollendet oder unbekannt ist).
func get_next_node_id(branch_index: int) -> String:
	var ids := get_next_node_ids(branch_index)
	return ids[0] if not ids.is_empty() else ""


## Beschriftung eines Zweigs (Name und Punktestand) für Tests und Anzeige.
func get_branch_name_text(branch_index: int) -> String:
	if branch_index < 0 or branch_index >= _branch_labels.size():
		return ""
	return (_branch_labels[branch_index]["name_label"] as Label).text


func get_branch_points_text(branch_index: int) -> String:
	if branch_index < 0 or branch_index >= _branch_labels.size():
		return ""
	return (_branch_labels[branch_index]["pts_label"] as Label).text


func get_node_button(node_id: String) -> Button:
	var view: Dictionary = _node_views.get(node_id, {})
	return view.get("button", null) as Button


func get_reset_button() -> Button:
	return _reset_button


func get_confirm_button() -> Button:
	return _confirm_button


func get_cancel_button() -> Button:
	return _cancel_button


func get_close_button() -> Button:
	return _close_button


func get_points_label_text() -> String:
	return _points_label.text if _points_label != null else ""


func get_xp_label_text() -> String:
	return _xp_label.text if _xp_label != null else ""


func get_confirm_visible() -> bool:
	return _confirm_visible


func get_status_text() -> String:
	return _status_label.text if _status_label != null else ""


## Setzt die Statuszeile am unteren Rand (z. B. Ergebnis des Zurücksetzens aus Game).
func set_status_text(text: String) -> void:
	if _status_label != null:
		_status_label.text = text


func _input(event: InputEvent) -> void:
	if not _open or not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()


func _process(delta: float) -> void:
	if not _open:
		return
	var ts := Engine.time_scale
	var dt := delta / ts if ts > 0.001 else 1.0 / 60.0
	_anim_t += dt
	_bg_tick += dt
	_canvas_tick += dt
	_node_tick += dt
	if _bg_tick >= 0.10:
		_bg_tick = fmod(_bg_tick, 0.10)
		if _backdrop != null:
			_backdrop.phase = _anim_t
			_backdrop.queue_redraw()
		if _frame != null:
			_frame.phase = _anim_t
			_frame.queue_redraw()
	if _canvas_tick >= 0.066:
		_canvas_tick = fmod(_canvas_tick, 0.066)
		if _tree_canvas != null:
			_tree_canvas.phase = _anim_t
			_tree_canvas.queue_redraw()
	if _node_tick >= 0.04:
		_node_tick = fmod(_node_tick, 0.04)
		if _xp_bar != null:
			_xp_bar.phase = _anim_t
			_xp_bar.queue_redraw()
		if _point_pips != null:
			_point_pips.phase = _anim_t
			_point_pips.queue_redraw()
		for node_id in _node_views:
			var view: Dictionary = _node_views[node_id]
			var button := view.get("button") as HoloNodeButton
			if button != null:
				button.set_phase(_anim_t)
		for lbl in _branch_labels:
			var plate := lbl.get("plate") as BranchPlate
			if plate != null:
				plate.phase = _anim_t
				plate.queue_redraw()
	_tick_tip_fit()


# ==============================================================================
# Aufbau
# ==============================================================================

func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UIStyle.build_theme()
	add_child(_root)

	_backdrop = SpaceBackdrop.new()
	_backdrop.name = "SpaceBackdrop"
	_root.add_child(_backdrop)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)

	_panel = Control.new()
	_panel.name = "CloudWindow"
	_panel.custom_minimum_size = Vector2(PANEL_W, PANEL_H)
	_panel.size = Vector2(PANEL_W, PANEL_H)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(_panel)

	_frame = WindowFrame.new()
	_frame.name = "WindowFrame"
	_panel.add_child(_frame)
	_frame.position = Vector2.ZERO
	_frame.size = Vector2(PANEL_W, PANEL_H)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_build_header()
	_build_tree_area()
	_build_detail_panel()
	_build_footer()

	# Funken-Ebene über dem Fenster für Freischalt-Bursts.
	_sparks = Control.new()
	_sparks.name = "Sparks"
	_root.add_child(_sparks)
	_sparks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sparks.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build_header() -> void:
	var header := Control.new()
	header.name = "Header"
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(header)
	header.position = Vector2(16.0, 6.0)
	header.size = Vector2(PANEL_W - 32.0, 76.0)

	_portrait_frame = PanelContainer.new()
	_portrait_frame.name = "PortraitFrame"
	_portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.position = Vector2(0.0, 2.0)
	_portrait_frame.size = Vector2(64.0, 64.0)
	_portrait_frame.add_theme_stylebox_override("panel", _flat_box(Color(0.05, 0.085, 0.16, 0.85), Color(1.0, 0.85, 0.50, 0.55), 1, 18, 6))
	header.add_child(_portrait_frame)
	_portrait = UnitPortrait.new("ahsoka", 50.0)
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.add_child(_portrait)

	_eyebrow_label = UIStyle.label("SKILL TREE", 11, Color("#ffe6a8"), 700, true, true, 1.6)
	_eyebrow_label.position = Vector2(80.0, 0.0)
	_eyebrow_label.size = Vector2(620.0, 15.0)
	header.add_child(_eyebrow_label)
	_title_label = UIStyle.label("", 26, UIStyle.TEXT_BRIGHT, 700, true)
	_title_label.position = Vector2(80.0, 13.0)
	_title_label.size = Vector2(640.0, 32.0)
	_title_label.clip_text = true
	_title_label.add_theme_constant_override("outline_size", 4)
	_title_label.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.05, 0.75))
	header.add_child(_title_label)
	_spec_label = UIStyle.label("", 13, UIStyle.MUTED, 500)
	_spec_label.position = Vector2(80.0, 45.0)
	_spec_label.size = Vector2(560.0, 19.0)
	_spec_label.clip_text = true
	header.add_child(_spec_label)

	_points_label = UIStyle.label("", 18, Color("#ffe9a8"), 700, true, true, 0.6)
	_points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_points_label.position = Vector2(820.0, 2.0)
	_points_label.size = Vector2(232.0, 24.0)
	_points_label.add_theme_constant_override("outline_size", 4)
	_points_label.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.05, 0.80))
	header.add_child(_points_label)
	_point_pips = StarPips.new()
	_point_pips.position = Vector2(1058.0, 8.0)
	_point_pips.size = Vector2(88.0, 14.0)
	header.add_child(_point_pips)

	_close_button = Button.new()
	_close_button.name = "CloseButton"
	_close_button.text = "✕"
	_close_button.tooltip_text = "Schließen (Esc)"
	_close_button.focus_mode = Control.FOCUS_NONE
	_close_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_close_button.position = Vector2(1152.0, 0.0)
	_close_button.size = Vector2(32.0, 32.0)
	_close_button.add_theme_font_override("font", UIStyle.body_font(700))
	_close_button.add_theme_font_size_override("font_size", 13)
	for sb_name in ["normal", "hover", "pressed"]:
		_close_button.add_theme_stylebox_override(sb_name, _flat_box(
			Color(0.10, 0.15, 0.25, 0.85) if sb_name == "normal" else Color(0.22, 0.32, 0.48, 0.95),
			Color(0.70, 0.82, 1.0, 0.40), 1, 16, 0))
	_close_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_close_button.add_theme_color_override("font_color", Color("#eaf3ff"))
	_close_button.add_theme_color_override("font_hover_color", Color.WHITE)
	_close_button.pressed.connect(close)
	header.add_child(_close_button)

	var xp_caption := UIStyle.label("ERFAHRUNG", 11, Color(0.62, 0.74, 0.90), 700, true, true, 1.2)
	xp_caption.position = Vector2(648.0, 46.0)
	xp_caption.size = Vector2(90.0, 14.0)
	header.add_child(xp_caption)
	_xp_bar = XpBar.new()
	_xp_bar.position = Vector2(742.0, 49.0)
	_xp_bar.size = Vector2(252.0, 10.0)
	header.add_child(_xp_bar)
	_level_label = UIStyle.label("", 11, UIStyle.TEXT_SOFT, 700, true, true, 0.6)
	_level_label.position = Vector2(1000.0, 46.0)
	_level_label.size = Vector2(184.0, 15.0)
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(_level_label)
	_xp_label = UIStyle.label("", 11, UIStyle.TEXT_SOFT, 600)
	_xp_label.position = Vector2(640.0, 62.0)
	_xp_label.size = Vector2(544.0, 15.0)
	_xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_xp_label.clip_text = true
	header.add_child(_xp_label)


func _build_tree_area() -> void:
	_tree_area = Control.new()
	_tree_area.name = "Branches"
	_tree_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tree_area.position = CANVAS_POS
	_tree_area.size = Vector2(TREE_AREA_W, TREE_AREA_H)
	_tree_area.clip_contents = false
	_panel.add_child(_tree_area)
	_tree_canvas = TreeCanvas.new()
	_tree_canvas.name = "TreeCanvas"
	_tree_area.add_child(_tree_canvas)
	_tree_canvas.position = Vector2.ZERO
	_tree_canvas.size = Vector2(TREE_AREA_W, TREE_AREA_H)


func _build_detail_panel() -> void:
	_detail_panel = PanelContainer.new()
	_detail_panel.name = "Detail"
	_detail_panel.position = Vector2(DETAIL_X, DETAIL_Y)
	_detail_panel.size = Vector2(DETAIL_W, DETAIL_H)
	_detail_panel.custom_minimum_size = Vector2(DETAIL_W, DETAIL_H)
	_detail_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_child(_detail_panel)
	_detail_decor = DetailFrame.new()
	_detail_decor.name = "DetailDecor"
	_detail_decor.position = Vector2(DETAIL_X, DETAIL_Y)
	_detail_decor.size = Vector2(DETAIL_W, DETAIL_H)
	_panel.add_child(_detail_decor)

	_detail_stack = Control.new()
	_detail_stack.name = "DetailStack"
	_detail_stack.custom_minimum_size = Vector2(DETAIL_W - 24.0, DETAIL_H - 24.0)
	_detail_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_panel.add_child(_detail_stack)

	_legend_box = VBoxContainer.new()
	_legend_box.name = "Legend"
	_legend_box.add_theme_constant_override("separation", 4)
	_legend_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legend_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_detail_stack.add_child(_legend_box)

	_legend_title = UIStyle.label("KONSTELLATION", 12, Color("#ffe6a8"), 700, true, true, 1.4)
	_legend_box.add_child(_legend_title)
	_legend_box.add_child(_legend_row("Freigeschalteter Knoten", Color("#ffe08a"), "Goldstern, Pips, Leuchtlinie"))
	_legend_box.add_child(_legend_row("Nächster Knoten", Color("#7dffcf"), "Pulsiert, Pfeil zeigt den Weg"))
	_legend_box.add_child(_legend_row("Verborgene Stufe", Color("#8296b0"), "Erscheint nach dem nächsten Knoten"))
	_legend_box.add_child(_divider())
	var next_title := UIStyle.label("NÄCHSTE KNOTEN", 12, Color("#ffe6a8"), 700, true, true, 1.4)
	_legend_box.add_child(next_title)
	_next_rows_box = VBoxContainer.new()
	_next_rows_box.name = "NextRows"
	_next_rows_box.add_theme_constant_override("separation", 4)
	_next_rows_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legend_box.add_child(_next_rows_box)

	_tip_box = VBoxContainer.new()
	_tip_box.name = "Tip"
	_tip_box.add_theme_constant_override("separation", 2)
	_tip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tip_box.visible = false
	_detail_stack.add_child(_tip_box)

	_tip_badge = PanelContainer.new()
	_tip_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_tip_box.add_child(_tip_badge)
	_tip_badge_label = UIStyle.label("EINSTIEG · STUFE 1 / 5", 11, Color("#ffe6a8"), 700, true, true, 0.8)
	_tip_badge.add_child(_tip_badge_label)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 6)
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_box.add_child(title_row)
	_tip_glyph = UIStyle.label("◆", 15, Color.WHITE, 700, true)
	_tip_glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(_tip_glyph)
	_tip_title = UIStyle.label("", 15, UIStyle.TEXT_BRIGHT, 700, true)
	_tip_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(_tip_title)

	_tip_branch = UIStyle.label("", 11, UIStyle.MUTED, 600)
	_tip_box.add_child(_tip_branch)
	_tip_desc = UIStyle.label("", 12, Color(0.82, 0.90, 0.97), 500)
	_tip_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_box.add_child(_tip_desc)
	_tip_cost = UIStyle.label("", 11, Color("#ffe9a8"), 700)
	_tip_box.add_child(_tip_cost)
	_tip_req = UIStyle.label("", 11, UIStyle.TEXT_SOFT, 500)
	_tip_req.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_box.add_child(_tip_req)
	_tip_status = UIStyle.label("", 11, UIStyle.TEXT_SOFT, 700)
	_tip_box.add_child(_tip_status)
	_tip_current = UIStyle.label("", 12, UIStyle.TEXT_SOFT, 500)
	_tip_current.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_box.add_child(_tip_current)
	_tip_after_card = PanelContainer.new()
	_tip_after_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_box.add_child(_tip_after_card)
	_tip_after = UIStyle.label("", 12, Color("#c8ffe9"), 600)
	_tip_after.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_after_card.add_child(_tip_after)
	_tip_limit = UIStyle.label("", 11, UIStyle.MUTED, 500)
	_tip_limit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_box.add_child(_tip_limit)
	_tip_hint = UIStyle.label("Klick den Knoten an, um ihn freizuschalten.", 11, Color("#ffe6a8"), 600)
	_tip_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_box.add_child(_tip_hint)


func _legend_row(title: String, color: Color, sub: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dot := ColorRect.new()
	dot.color = color
	dot.custom_minimum_size = Vector2(9.0, 9.0)
	dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(dot)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	var title_lbl := UIStyle.label(title, 12, color.lightened(0.30), 700)
	col.add_child(title_lbl)
	var sub_lbl := UIStyle.label(sub, 11, Color(0.60, 0.71, 0.84), 500)
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(sub_lbl)
	return row


func _build_footer() -> void:
	_status_label = UIStyle.label("", 12, UIStyle.TEXT_SOFT, 600)
	_status_label.position = Vector2(24.0, 628.0)
	_status_label.size = Vector2(640.0, 34.0)
	_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status_label.clip_text = true
	_panel.add_child(_status_label)

	_reset_button = Button.new()
	_reset_button.name = "ResetButton"
	_reset_button.text = "Skills zurücksetzen (40 Credits)"
	_reset_button.focus_mode = Control.FOCUS_NONE
	_reset_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_reset_button.position = Vector2(942.0, 622.0)
	_reset_button.size = Vector2(236.0, 34.0)
	_style_action_button(_reset_button, false)
	_reset_button.pressed.connect(_on_reset_pressed)
	_panel.add_child(_reset_button)

	_confirm_row = Control.new()
	_confirm_row.name = "ConfirmRow"
	_confirm_row.position = Vector2(676.0, 622.0)
	_confirm_row.size = Vector2(502.0, 34.0)
	_confirm_row.visible = false
	_confirm_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_confirm_row)
	_confirm_button = Button.new()
	_confirm_button.name = "ConfirmButton"
	_confirm_button.text = "Zurücksetzen (40 Credits)"
	_confirm_button.focus_mode = Control.FOCUS_NONE
	_confirm_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_confirm_button.position = Vector2(0.0, 0.0)
	_confirm_button.size = Vector2(260.0, 34.0)
	_style_action_button(_confirm_button, true)
	_confirm_button.pressed.connect(_on_confirm_reset)
	_confirm_row.add_child(_confirm_button)
	_cancel_button = Button.new()
	_cancel_button.name = "CancelButton"
	_cancel_button.text = "Abbrechen"
	_cancel_button.focus_mode = Control.FOCUS_NONE
	_cancel_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_cancel_button.position = Vector2(270.0, 0.0)
	_cancel_button.size = Vector2(124.0, 34.0)
	_style_action_button(_cancel_button, false)
	_cancel_button.pressed.connect(_on_cancel_reset)
	_confirm_row.add_child(_cancel_button)


# ==============================================================================
# Aktualisierung
# ==============================================================================

func _refresh() -> void:
	if _tower == null or not is_instance_valid(_tower):
		return
	var progress := _tower.get_progress()
	if progress == null:
		return
	var ttype := _tower.get_type()
	var tree := SkillTrees.tree(ttype)
	_accent = Color(str(tree.get("accent", "#ffd86b")))
	var colors: Array[Color] = []
	for b in SkillTrees.branches(ttype):
		colors.append(Color(str(b["color"])))
	_portrait.set_unit_type(ttype)
	_portrait_frame.add_theme_stylebox_override("panel", _flat_box(Color(0.05, 0.085, 0.16, 0.88), Color(_accent.r, _accent.g, _accent.b, 0.66), 1, 22, 7))
	_frame.configure(_accent)
	_backdrop.configure(_accent, colors)
	_detail_panel.add_theme_stylebox_override("panel", _flat_box(Color(0.028, 0.048, 0.102, 0.90), Color(_accent.r, _accent.g, _accent.b, 0.42), 1, 14, 12))
	if _detail_decor != null:
		_detail_decor.configure(_accent)
	if _legend_title != null:
		_legend_title.add_theme_color_override("font_color", _accent.lightened(0.32))
	_tip_after_card.add_theme_stylebox_override("panel", _flat_box(Color(0.040, 0.082, 0.125, 0.92), Color(0.48, 0.90, 0.76, 0.48), 1, 8, 6))
	_eyebrow_label.text = "SKILL TREE · %s" % str(tree.get("title", ""))
	_eyebrow_label.add_theme_color_override("font_color", _accent.lightened(0.30))
	_title_label.text = str(tree.get("name", ttype))
	var spec := progress.specialization_name()
	_spec_label.text = ("Spezialisierung: %s" % spec) if not spec.is_empty() else "Noch kein Zweig spezialisiert – wähle deinen ersten Knoten."
	_spec_label.add_theme_color_override("font_color", _accent.lightened(0.28) if not spec.is_empty() else Color(0.68, 0.78, 0.90))
	_level_label.text = "LEVEL %d / %d" % [progress.level, SkillTrees.MAX_CHARACTER_LEVEL]
	var points := progress.available_points()
	_points_label.text = "%d SKILLPUNKT%s" % [points, "" if points == 1 else "E"]
	_points_label.add_theme_color_override("font_color", Color("#ffe9a8") if points > 0 else UIStyle.MUTED)
	_point_pips.accent = _accent
	_point_pips.configure(points, progress.spent_points())
	_xp_bar.configure(progress.level_ratio(), _accent)
	if progress.is_max_level():
		_xp_label.text = "Maximalstufe · %d XP" % progress.xp
	else:
		_xp_label.text = "%d / %d XP bis Level %d" % [progress.xp_into_level(), progress.xp_needed_for_level(), progress.level + 1]

	if _views_tower_type != ttype:
		_views_tower_type = ttype
		_visible_signature = ""
		_rebuild_tree_views(ttype)
	# Der Kern (Porträt in der Mitte) wird erst in _rebuild_tree_views angelegt.
	if _core_portrait != null and _core_frame != null:
		_core_portrait.set_unit_type(ttype)
		_core_frame.add_theme_stylebox_override("panel", _flat_box(Color(0.032, 0.056, 0.120, 0.95), Color(_accent.r, _accent.g, _accent.b, 0.86), 1, 32, 6))
	if _core_tag != null:
		_core_tag.add_theme_color_override("font_color", _accent.lightened(0.38))

	# Sichtbare Knoten bestimmen: besessene + die jeweils nächsten je Zweig.
	var signature := ttype
	for bi in SkillTrees.branches(ttype).size():
		for entry in _visible_entries(bi):
			signature += "|%s:%d" % [str(entry["id"]), int(entry["slot"])]
	if signature != _visible_signature:
		_visible_signature = signature
		_sync_visible_nodes()
		_hovered_id = ""

	# Zweig-Beschriftungen, Knoten-Zustände, Verbindungen und Kern aktualisieren.
	var canvas_branches: Array = []
	for bi in SkillTrees.branches(ttype).size():
		var b: Dictionary = SkillTrees.branches(ttype)[bi]
		var bid := str(b["id"])
		var color := Color(str(b["color"]))
		if bi < _branch_labels.size():
			var lbl: Dictionary = _branch_labels[bi]
			var pts_now := SkillTrees.points_in_branch(ttype, progress.unlocked, bid)
			var pts_max := SkillTrees.branch_cost(ttype, bi)
			(lbl["pts_label"] as Label).text = "%d / %d P." % [pts_now, pts_max]
			(lbl["name_label"] as Label).add_theme_color_override("font_color", color.lightened(0.38))
			(lbl["glyph_label"] as Label).add_theme_color_override("font_color", color.lightened(0.36))
			var plate := lbl.get("plate") as BranchPlate
			if plate != null:
				plate.configure(color, pts_now, pts_max)
		var entries := _visible_entries(bi)
		var centers: Dictionary = {}
		var owned := 0
		for entry in entries:
			var nid := str(entry["id"])
			centers[nid] = entry["center"]
			var state := node_state(nid)
			if state == "unlocked" or state == "maxed":
				owned += 1
			if _node_views.has(nid):
				var view: Dictionary = _node_views[nid]
				var btn := view.get("button") as HoloNodeButton
				if btn != null:
					btn.cost = int(entry["node"].get("cost", 1))
					btn.apply_state(state, color)
					btn.set_phase(_anim_t)
		var edges: Array = []
		for entry in entries:
			var pid := str(entry["node"].get("requires", ""))
			var from_pt: Vector2 = CANVAS_CENTER if pid.is_empty() else (centers.get(pid, CANVAS_CENTER) as Vector2)
			edges.append({"from": from_pt, "to": entry["center"], "state": node_state(str(entry["id"])), "is_root": pid.is_empty()})
		var slots: Array = []
		for off in SLOT_OFFSETS[bi]:
			slots.append(CANVAS_CENTER + (off as Vector2))
		canvas_branches.append({"color": color, "edges": edges, "slots": slots, "owned": owned})
	_tree_canvas.set_data(canvas_branches, _accent)

	# Zurücksetzen-Knopf.
	var can_reset := not progress.unlocked.is_empty()
	_set_button_enabled(_reset_button, can_reset)
	_reset_button.text = ("Skills zurücksetzen (%d Credits)" % SkillTrees.RESET_COST) if can_reset else "Keine Skills freigeschaltet"
	if not can_reset:
		_set_confirm_visible(false)
	_update_detail()


## Sichtbare Einträge eines Zweigs in Daten-Reihenfolge: besessene Knoten und die
## nächsten Knoten (Wurzeln ohne Voraussetzung bzw. Kinder besessener Knoten).
func _visible_entries(branch_index: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _tower == null or not is_instance_valid(_tower) or _tower.get_progress() == null:
		return out
	var ttype := _tower.get_type()
	var progress := _tower.get_progress()
	var list := SkillTrees.branches(ttype)
	if branch_index < 0 or branch_index >= list.size():
		return out
	var nodes: Array = list[branch_index]["nodes"]
	for si in nodes.size():
		var n: Dictionary = nodes[si]
		var nid := str(n["id"])
		var req := str(n.get("requires", ""))
		if not (progress.has_skill(nid) or ((req.is_empty() or progress.has_skill(req)) and not SkillTrees.exclusive_sibling_owned(ttype, nid, progress.unlocked))):
			continue
		var off: Vector2 = SLOT_OFFSETS[branch_index][si] if si < (SLOT_OFFSETS[branch_index] as Array).size() else Vector2.ZERO
		out.append({"id": nid, "node": n, "slot": si, "tier": int(n.get("tier", 1)), "center": CANVAS_CENTER + off})
	return out


func _rebuild_tree_views(ttype: String) -> void:
	for child in _tree_area.get_children():
		if child != _tree_canvas:
			_tree_area.remove_child(child)
			child.queue_free()
	_branch_labels.clear()
	_node_views.clear()
	var branches := SkillTrees.branches(ttype)
	for bi in branches.size():
		var b: Dictionary = branches[bi]
		var col := Control.new()
		col.name = "Branch%d" % bi
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.position = BRANCH_LABEL_POS[bi]
		col.size = Vector2(BRANCH_LABEL_W[bi], 36.0)
		_tree_area.add_child(col)
		var color := Color(str(b["color"]))
		var plate := BranchPlate.new()
		plate.name = "BranchPlate"
		plate.position = Vector2.ZERO
		plate.size = Vector2(BRANCH_LABEL_W[bi], 36.0)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.configure(color, 0, 9)
		col.add_child(plate)
		var glyph := UIStyle.label(str(b.get("glyph", "◆")), 14, color.lightened(0.36), 700, true)
		glyph.position = Vector2(7.0, 8.0)
		glyph.size = Vector2(20.0, 20.0)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		col.add_child(glyph)
		var name_lbl := UIStyle.label(str(b["name"]), 13, color.lightened(0.38), 700, true, true, 0.5)
		name_lbl.position = Vector2(34.0, 2.0)
		name_lbl.size = Vector2(BRANCH_LABEL_W[bi] - 48.0, 17.0)
		name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_lbl.add_theme_constant_override("outline_size", 3)
		name_lbl.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.05, 0.85))
		col.add_child(name_lbl)
		var pts_lbl := UIStyle.label("0 / 9 P.", 11, Color(0.72, 0.82, 0.94), 600)
		pts_lbl.position = Vector2(34.0, 16.0)
		pts_lbl.size = Vector2(BRANCH_LABEL_W[bi] - 48.0, 13.0)
		pts_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pts_lbl.add_theme_constant_override("outline_size", 3)
		pts_lbl.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.05, 0.85))
		col.add_child(pts_lbl)
		_branch_labels.append({"root": col, "name_label": name_lbl, "glyph_label": glyph, "pts_label": pts_lbl, "plate": plate})

	# Start-Kern in der Mitte: Porträt der Einheit im leuchtenden Ring.
	_core_frame = PanelContainer.new()
	_core_frame.name = "Core"
	_core_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_core_frame.position = CANVAS_CENTER - Vector2(34.0, 34.0)
	_core_frame.size = Vector2(68.0, 68.0)
	_tree_area.add_child(_core_frame)
	_core_portrait = UnitPortrait.new(ttype, 50.0)
	_core_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_core_frame.add_child(_core_portrait)
	_core_tag = UIStyle.label("START", 10, _accent.lightened(0.38), 700, true, true, 1.6)
	_core_tag.name = "CoreTag"
	_core_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_core_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_core_tag.position = CANVAS_CENTER + Vector2(-36.0, -61.0)
	_core_tag.size = Vector2(72.0, 14.0)
	_core_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_core_tag.add_theme_constant_override("outline_size", 3)
	_core_tag.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.05, 0.90))
	_tree_area.add_child(_core_tag)


func _sync_visible_nodes() -> void:
	if _tower == null or not is_instance_valid(_tower) or _tower.get_progress() == null:
		return
	var ttype := _tower.get_type()
	# Alte Knoten sofort vom Baum lösen (nicht mitten im Signal freigeben) und später löschen.
	for nid in _node_views:
		var old_view: Dictionary = _node_views[nid]
		var old_btn := old_view.get("button") as Button
		if old_btn != null and is_instance_valid(old_btn):
			if old_btn.get_parent() != null:
				old_btn.get_parent().remove_child(old_btn)
			old_btn.queue_free()
	_node_views.clear()
	_hovered_id = ""
	var branches := SkillTrees.branches(ttype)
	for bi in branches.size():
		var b: Dictionary = branches[bi]
		var color := Color(str(b["color"]))
		var entries := _visible_entries(bi)
		for entry in entries:
			var nid := str(entry["id"])
			var info: Dictionary = entry["node"]
			var state := node_state(nid)
			var btn := HoloNodeButton.new()
			btn.name = "Node_%s" % nid
			btn.position = (entry["center"] as Vector2) - Vector2(NODE_W * 0.5, NODE_H * 0.5)
			btn.size = Vector2(NODE_W, NODE_H)
			_tree_area.add_child(btn)
			btn.setup(info, state, color, int(info.get("cost", 1)))
			btn.set_phase(_anim_t)
			btn.mouse_entered.connect(_on_node_hovered.bind(nid))
			btn.mouse_exited.connect(_on_node_unhovered.bind(nid))
			btn.pressed.connect(_on_node_pressed.bind(nid))
			_node_views[nid] = {"button": btn, "color": color, "node": info, "branch_index": bi, "slot": int(entry["slot"]), "center": entry["center"]}


func _update_hover_flags() -> void:
	for nid in _node_views:
		var view: Dictionary = _node_views[nid]
		var btn := view.get("button") as HoloNodeButton
		if btn != null:
			btn.set_hovered(str(nid) == _hovered_id)


func _update_detail() -> void:
	if _tower == null or not is_instance_valid(_tower) or _tower.get_progress() == null or _hovered_id.is_empty() or not is_visible_node(_hovered_id):
		_legend_box.visible = true
		_tip_box.visible = false
		_update_legend()
		return
	var ttype := _tower.get_type()
	var info := SkillTrees.node(ttype, _hovered_id)
	if info.is_empty():
		_legend_box.visible = true
		_tip_box.visible = false
		return
	var progress := _tower.get_progress()
	var unlocked: Array = progress.unlocked
	var lines := SkillTrees.tooltip_lines(ttype, _hovered_id, unlocked)
	if lines.size() < 4:
		return
	_legend_box.visible = false
	_tip_box.visible = true
	var color := Color(str(info.get("branch_color", "#ffd86b")))
	var tier := clampi(int(info.get("tier", 1)), 1, SkillTrees.TIER_TAGS.size())
	var req := str(info.get("requires", ""))
	var alt := not req.is_empty() and SkillTrees.children_of(ttype, req).size() > 1
	var tier_tag := str(SkillTrees.TIER_TAGS[tier - 1]) + (" · ABZWEIG" if alt else "")
	var state := node_state(_hovered_id)
	_tip_badge.add_theme_stylebox_override("panel", _flat_box(Color(color.r * 0.20 + 0.06, color.g * 0.20 + 0.08, color.b * 0.20 + 0.12, 0.92), Color(color.r, color.g, color.b, 0.60), 1, 9, 3))
	_tip_badge_label.text = "%s · STUFE %d / 5" % [tier_tag, tier]
	_tip_badge_label.add_theme_color_override("font_color", color.lightened(0.45))
	_tip_glyph.text = str(info.get("glyph", "◆"))
	_tip_glyph.add_theme_color_override("font_color", color.lightened(0.35))
	_tip_title.text = str(info["name"])
	_tip_branch.text = "%s · %s" % [str(info.get("branch_name", "")), str(STATE_LABELS.get(state, ""))]
	_tip_branch.add_theme_color_override("font_color", (STATE_COLORS.get(state, color.lightened(0.35)) as Color).lightened(0.15))
	_tip_desc.text = lines[1]
	_tip_cost.text = lines[2]
	_tip_req.text = lines[3]
	_tip_req.add_theme_color_override("font_color", Color("#c8ffe9") if req.is_empty() or unlocked.has(req) else Color(1.0, 0.80, 0.62))
	var status_text := "Status: %s" % str(STATE_LABELS.get(state, ""))
	_tip_status.text = status_text
	_tip_status.add_theme_color_override("font_color", (STATE_COLORS.get(state, color.lightened(0.35)) as Color).lightened(0.22))
	var current_line := "Aktuell: keine Wirkung"
	var after_line := "Nach Freischaltung: keine Wirkung"
	var limit_line := ""
	for i in range(4, lines.size()):
		var line: String = lines[i]
		if line.begins_with("Aktuell:"):
			current_line = line
		elif line.begins_with("Nach Freischaltung:"):
			after_line = line
		elif line.begins_with("Einschränkung:"):
			limit_line = line
	_tip_current.text = current_line
	_tip_after.text = after_line
	_tip_limit.text = limit_line
	var owned := progress.has_skill(_hovered_id)
	_tip_current.add_theme_color_override("font_color", Color("#c8ffe9") if owned else UIStyle.TEXT_SOFT)
	_tip_after_card.visible = not owned
	if state == "available":
		_tip_hint.text = "Klick den Knoten an, um ihn freizuschalten."
		_tip_hint.add_theme_color_override("font_color", Color("#ffe6a8"))
	elif state == "ready":
		_tip_hint.text = "Es fehlen Skillpunkte. Sammle Erfahrung im Kampf, um diesen Knoten freizuschalten."
		_tip_hint.add_theme_color_override("font_color", Color("#a9c9ee"))
	elif owned:
		var next_ids := get_next_node_ids(int(info.get("branch_index", 0)))
		if next_ids.is_empty():
			_tip_hint.text = "Dieser Knoten ist aktiv. Der Zweig ist vollendet."
		elif next_ids.size() > 1:
			_tip_hint.text = "Dieser Knoten ist aktiv. Die nächsten Knoten des Zweigs sind bereits sichtbar."
		else:
			_tip_hint.text = "Dieser Knoten ist aktiv. Der nächste Knoten des Zweigs ist bereits sichtbar."
		_tip_hint.add_theme_color_override("font_color", Color("#ffe6a8"))
	else:
		_tip_hint.text = ""
	_reset_tip_fit()
	_update_legend()


## Setzt die Tooltip-Dichte fuer den neuen Knoten auf Normalgroesse zurueck.
func _reset_tip_fit() -> void:
	_tip_dense_level = 0
	_apply_tip_style(0)
	_tip_fit_stage = 0


## Passt die Tooltip-Schrift schrittweise an, bis der Text in die Detailkarte passt
## (kein Ueberlauf in die Fusszeile bei langen Meisterfaehigkeiten).
func _tick_tip_fit() -> void:
	if _tip_fit_stage < 0:
		return
	if _tip_fit_stage < 2:
		# Zwei Frames warten, bis das Layout die neue Texthoehe berechnet hat.
		_tip_fit_stage += 1
		return
	if not _tip_box.visible:
		_tip_fit_stage = -1
		return
	var avail := _detail_stack.size.y
	if _tip_box.size.y <= avail + 1.0 or _tip_dense_level >= TIP_DENSE_MAX:
		_tip_fit_stage = -1
		return
	_tip_dense_level += 1
	_apply_tip_style(_tip_dense_level)
	_tip_fit_stage = 0


func _apply_tip_style(level: int) -> void:
	var body := 12 if level == 0 else (11 if level == 1 else 10)
	var small := 11 if level == 0 else (10 if level == 1 else 9)
	var title_size := 15 if level == 0 else (14 if level == 1 else 13)
	var badge_size := 11 if level == 0 else (10 if level == 1 else 9)
	_tip_badge_label.add_theme_font_size_override("font_size", badge_size)
	_tip_title.add_theme_font_size_override("font_size", title_size)
	_tip_glyph.add_theme_font_size_override("font_size", title_size)
	_tip_branch.add_theme_font_size_override("font_size", small)
	_tip_desc.add_theme_font_size_override("font_size", body)
	_tip_cost.add_theme_font_size_override("font_size", small)
	_tip_req.add_theme_font_size_override("font_size", small)
	_tip_status.add_theme_font_size_override("font_size", small)
	_tip_current.add_theme_font_size_override("font_size", body)
	_tip_after.add_theme_font_size_override("font_size", body)
	_tip_limit.add_theme_font_size_override("font_size", small)
	_tip_hint.add_theme_font_size_override("font_size", small)
	_tip_box.add_theme_constant_override("separation", 2 if level == 0 else 1)
	var pad := 6 if level == 0 else (4 if level == 1 else 3)
	_tip_after_card.add_theme_stylebox_override("panel", _flat_box(Color(0.040, 0.082, 0.125, 0.92), Color(0.48, 0.90, 0.76, 0.48), 1, 8, pad))
	_tip_status.visible = level < 2
	_tip_hint.visible = level < 3
	_tip_current.visible = level < 3 and not (level >= 1 and _tip_current.text == "Aktuell: keine Wirkung")


func _update_legend() -> void:
	if _next_rows_box == null or _tower == null or not is_instance_valid(_tower) or _tower.get_progress() == null:
		return
	for child in _next_rows_box.get_children():
		_next_rows_box.remove_child(child)
		child.queue_free()
	var ttype := _tower.get_type()
	var progress := _tower.get_progress()
	var branches := SkillTrees.branches(ttype)
	for bi in branches.size():
		var b: Dictionary = branches[bi]
		var color := Color(str(b["color"]))
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_next_rows_box.add_child(row)
		var head := UIStyle.label(str(b["name"]), 12, color.lightened(0.36), 700, true, true, 0.4)
		row.add_child(head)
		var next_ids := get_next_node_ids(bi)
		if next_ids.is_empty():
			row.add_child(UIStyle.label("Zweig vollendet", 11, color.lightened(0.15), 500))
			continue
		for nid in next_ids:
			var info := SkillTrees.node(ttype, nid)
			var state := node_state(nid)
			var cost := int(info.get("cost", 1))
			var text := "→ %s · %d P. · " % [str(info.get("name", "")), cost]
			if state == "available":
				text += "bereit"
			elif state == "ready":
				text += "es fehlen %d" % maxi(0, cost - progress.available_points())
			else:
				text += str(STATE_LABELS.get(state, ""))
			var next_lbl := UIStyle.label(text, 11, UIStyle.TEXT_SOFT, 500)
			next_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			next_lbl.add_theme_color_override("font_color", Color("#cfe0f4") if state == "available" else UIStyle.MUTED)
			row.add_child(next_lbl)


func _flat_box(bg: Color, border: Color, border_width: int, radius: int, pad: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(maxi(0, border_width))
	box.set_corner_radius_all(maxi(0, radius))
	if pad > 0:
		box.content_margin_left = float(pad)
		box.content_margin_right = float(pad)
		box.content_margin_top = float(pad - 1)
		box.content_margin_bottom = float(pad - 1)
	box.anti_aliasing = true
	return box


func _style_action_button(button: Button, primary: bool) -> void:
	var base_top := Color(0.12, 0.24, 0.40, 0.92) if primary else Color(0.075, 0.115, 0.190, 0.90)
	var base_bottom := Color(0.065, 0.145, 0.270, 0.95) if primary else Color(0.040, 0.065, 0.115, 0.92)
	var border := Color(0.45, 0.78, 1.0, 0.55) if primary else Color(0.55, 0.70, 0.92, 0.32)
	var text_col := Color("#eef8ff") if primary else Color("#cfe0f4")
	var hover_border := border.lightened(0.25)
	for sb_name in ["normal", "hover", "pressed", "disabled"]:
		var box := _flat_box(base_top if sb_name == "normal" else base_top.lightened(0.08), border, 1, 10, 0)
		if sb_name == "hover":
			box.bg_color = base_top.lightened(0.10)
			box.border_color = hover_border
		elif sb_name == "pressed":
			box.bg_color = base_bottom
		elif sb_name == "disabled":
			box.bg_color = Color(0.055, 0.070, 0.105, 0.65)
			box.border_color = Color(0.45, 0.52, 0.64, 0.22)
		button.add_theme_stylebox_override(sb_name, box)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_font_override("font", UIStyle.body_font(600))
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_color_override("font_color", text_col)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", Color(0.55, 0.63, 0.74, 0.75))


func _divider() -> ColorRect:
	var line := ColorRect.new()
	line.color = Color(0.62, 0.78, 1.0, 0.14)
	line.custom_minimum_size = Vector2(0.0, 1.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


# ==============================================================================
# Tooltip / Detail
# ==============================================================================

func _on_node_hovered(node_id: String) -> void:
	if not _open:
		return
	if _hovered_id != node_id and is_visible_node(node_id):
		_hovered_id = node_id
		_update_hover_flags()
		_update_detail()


## Maus verlässt einen Knoten: die Info-Karte zeigt wieder die Legende.
func _on_node_unhovered(node_id: String) -> void:
	if not _open or _hovered_id != node_id:
		return
	_hovered_id = ""
	_update_hover_flags()
	_update_detail()


# ==============================================================================
# Aktionen
# ==============================================================================

func _on_node_pressed(node_id: String) -> void:
	if not _open or _tower == null or not is_instance_valid(_tower) or _tower.get_progress() == null:
		return
	var progress := _tower.get_progress()
	var ttype := _tower.get_type()
	var reason := progress.unlock_block_reason(node_id)
	if reason == "ok":
		_hovered_id = node_id
		unlock_requested.emit(node_id)
		# Game hat den Turm aktualisiert und refresh_from_tower() aufgerufen: neuer nächster Knoten steht.
		_play_unlock_feedback(node_id)
		return
	var info := SkillTrees.node(ttype, node_id)
	match reason:
		"owned":
			_status_label.text = "%s ist bereits freigeschaltet." % str(info.get("name", node_id))
		"prereq":
			var req := str(info.get("requires", ""))
			_status_label.text = "Voraussetzung fehlt: %s." % SkillTrees.node_name(ttype, req)
		"exclusive":
			var req_id := str(info.get("requires", ""))
			var picked := ""
			for sibling in SkillTrees.children_of(ttype, req_id):
				if sibling != node_id and progress.has_skill(sibling):
					picked = SkillTrees.node_name(ttype, sibling)
					break
			_status_label.text = "Dieser Abzweig ist blockiert: %s wurde bereits gewählt." % picked
		"points":
			var need := maxi(0, int(info.get("cost", 1)) - progress.available_points())
			_status_label.text = "Zu wenig Skillpunkte: es fehlen %d (benötigt %d)." % [need, int(info.get("cost", 1))]
		_:
			_status_label.text = "Diese Fähigkeit kann nicht freigeschaltet werden."
	AudioManager.play_ui("ui_error")
	_hovered_id = node_id if is_visible_node(node_id) else ""
	_update_hover_flags()
	_update_detail()
	if _node_views.has(node_id):
		_shake(_node_views[node_id].get("button") as Button)


func _play_unlock_feedback(node_id: String) -> void:
	var view: Dictionary = _node_views.get(node_id, {})
	_status_label.text = "Fähigkeit freigeschaltet: %s" % SkillTrees.node_name(_tower.get_type() if _tower != null else "", node_id)
	if view.is_empty():
		return
	var button := view.get("button") as Button
	if button != null:
		button.pivot_offset = button.size * 0.5
		button.scale = Vector2(1.08, 1.08)
		var tw := create_tween()
		tw.set_ignore_time_scale(true)
		tw.tween_property(button, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_spawn_burst(button, view.get("color") as Color)


func _spawn_burst(button: Button, color: Color) -> void:
	if _sparks == null:
		return
	var center := _root.get_global_transform().affine_inverse() * button.get_global_rect().get_center()
	var fx := BurstFX.new()
	fx.origin = center
	fx.color = color
	fx.max_radius = 78.0
	_sparks.add_child(fx)
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _shake(button: Button) -> void:
	if button == null:
		return
	var base := button.position
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(button, "position:x", base.x + 4.0, 0.045)
	tw.tween_property(button, "position:x", base.x - 4.0, 0.055)
	tw.tween_property(button, "position:x", base.x, 0.045)


func _on_reset_pressed() -> void:
	if _tower == null or not is_instance_valid(_tower) or _tower.get_progress() == null:
		return
	if _tower.get_progress().unlocked.is_empty():
		_status_label.text = "Keine Fähigkeiten freigeschaltet – nichts zurückzusetzen."
		AudioManager.play_ui("ui_error")
		return
	_set_confirm_visible(true)
	_status_label.text = "Zurücksetzen bestätigen: %d Credits, alle Punkte dieser Einheit kommen zurück." % SkillTrees.RESET_COST


func _on_cancel_reset() -> void:
	_set_confirm_visible(false)
	_status_label.text = "Zurücksetzen abgebrochen. Nichts wurde verändert."


func _on_confirm_reset() -> void:
	_set_confirm_visible(false)
	_status_label.text = "Skills zurückgesetzt."
	reset_requested.emit()


func _set_confirm_visible(visible_now: bool) -> void:
	_confirm_visible = visible_now
	if _confirm_row != null:
		_confirm_row.visible = visible_now
	if _reset_button != null:
		_reset_button.visible = not visible_now


func _set_button_enabled(button: Button, enabled: bool) -> void:
	if button == null:
		return
	button.disabled = not enabled
	button.modulate = Color.WHITE if enabled else Color(1.0, 1.0, 1.0, 0.55)
