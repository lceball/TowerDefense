class_name HudChrome
extends Control
## Dekorative HUD-Schicht (rein prozedural, mausdurchlässig): Eckklammern, Skalenstriche,
## feine Schraffur und Trennlinien. Liegt als erste/last child in Panels über der
## StyleBox, aber unter/textfrei, und kostet nur ein `_draw()` ohne Prozess.

var accent: Color = Color("#6fe3ff")
var mode: String = "rail"   ## "rail" (oben links), "column" (rechte Spalte), "banner", "card"
var inset: float = 5.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func configure(new_accent: Color, new_mode: String = "rail", new_inset: float = 5.0) -> void:
	accent = new_accent
	mode = new_mode
	inset = new_inset
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 24.0 or h < 14.0:
		return
	var line := Color(accent.r, accent.g, accent.b, 0.62)
	var soft := Color(accent.r, accent.g, accent.b, 0.22)
	if mode == "screen":
		# Dezenter Bildschirmrahmen: nur vier Eckklammern und kurze Skalenstriche.
		var sline := Color(accent.r, accent.g, accent.b, 0.34)
		var sarm := 22.0
		var p := 7.0
		for corner in 4:
			var cx := p if (corner % 2) == 0 else w - p
			var cy := p if corner < 2 else h - p
			var sx := 1.0 if (corner % 2) == 0 else -1.0
			var sy := 1.0 if corner < 2 else -1.0
			draw_line(Vector2(cx, cy), Vector2(cx + sx * sarm, cy), sline, 1.6, true)
			draw_line(Vector2(cx, cy), Vector2(cx, cy + sy * sarm), sline, 1.6, true)
			draw_circle(Vector2(cx + sx * 3.0, cy + sy * 3.0), 1.8, Color(accent.r, accent.g, accent.b, 0.72))
		for i in 8:
			draw_line(Vector2(w * 0.5 - 28.0 + float(i) * 8.0, 4.0), Vector2(w * 0.5 - 28.0 + float(i) * 8.0, 7.5 if (i % 2) == 0 else 6.0), Color(accent.r, accent.g, accent.b, 0.26), 1.0, true)
		return
	var arm := 9.0
	# Eckklammern oben links und unten rechts.
	draw_line(Vector2(inset, inset), Vector2(inset + arm, inset), line, 1.4, true)
	draw_line(Vector2(inset, inset), Vector2(inset, inset + arm), line, 1.4, true)
	draw_line(Vector2(w - inset, h - inset), Vector2(w - inset - arm, h - inset), line, 1.4, true)
	draw_line(Vector2(w - inset, h - inset), Vector2(w - inset, h - inset - arm), line, 1.4, true)
	# Feine Skalenstriche entlang der Oberkante (nur rechts, damit Text frei bleibt).
	var tick_count := int(clampf((w - 96.0) / 10.0, 0.0, 18.0))
	for i in tick_count:
		var x := w - 26.0 - float(i) * 7.0
		if x < 70.0:
			break
		var tall := (i % 4) == 0
		draw_line(Vector2(x, 3.0), Vector2(x, 3.0 + (4.5 if tall else 2.5)), soft, 1.0, true)
	if mode == "banner":
		# Warnschraffur links und rechts.
		for i in 6:
			var x0 := 10.0 + float(i) * 7.0
			draw_line(Vector2(x0, h - 5.0), Vector2(x0 + 5.0, h - 9.0), Color(accent.r, accent.g, accent.b, 0.34), 1.2, true)
			var x1 := w - 10.0 - float(i) * 7.0
			draw_line(Vector2(x1, h - 5.0), Vector2(x1 - 5.0, h - 9.0), Color(accent.r, accent.g, accent.b, 0.34), 1.2, true)
	elif mode == "card":
		# Feine Schraffur in der unteren rechten Ecke.
		for i in 4:
			var x := w - 12.0 - float(i) * 6.0
			draw_line(Vector2(x, h - 5.0), Vector2(x + 5.0, h - 10.0), soft, 1.0, true)
