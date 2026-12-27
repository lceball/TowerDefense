class_name GalaxyUiKit
extends RefCounted
## Eigenstaendiges UI-Bausystem fuer das Hologramm-Navigationsinterface.
## Dunkle, abgeschraegte Kommando-Platten mit feinen Lichtkanten, warmen
## Akzenten und technischen Rahmen - unabhaengig vom uebrigen Spiel-UI-Stil.

const BG_DEEP := Color("#040a12")
const BG_PANEL_TOP := Color(10.0 / 255.0, 24.0 / 255.0, 38.0 / 255.0, 0.90)
const BG_PANEL_BOTTOM := Color(4.0 / 255.0, 11.0 / 255.0, 20.0 / 255.0, 0.92)
const BG_INSET := Color(2.0 / 255.0, 8.0 / 255.0, 15.0 / 255.0, 0.62)
const LINE := Color(0.52, 0.82, 1.0, 0.22)
const LINE_SOFT := Color(0.52, 0.82, 1.0, 0.12)
const CYAN := Color("#6fe0ff")
const ICE := Color("#c6ecff")
const WHITE := Color("#f2f8fd")
const MUTED := Color("#8aa8bf")
const SOFT := Color("#b6cbdc")
const WARM := Color("#ffc46a")
const WARM_DEEP := Color("#d98a3d")
const GREEN := Color("#74e3b2")
const RED := Color("#ff8c7a")

const FONT_BODY := "Segoe UI"
const FONT_DISPLAY := "Bahnschrift"


static func display_font(weight: int = 700) -> Font:
	return UIStyle.spaced(UIStyle.display_font(weight), 0.6)


static func label(text: String, size: int = 12, color: Color = WHITE, weight: int = 500, display: bool = false, uppercase: bool = false, spacing: float = 0.0) -> Label:
	var node := Label.new()
	node.text = text.to_upper() if uppercase else text
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	var f := UIStyle.display_font(weight) if display else UIStyle.body_font(weight)
	if spacing > 0.0:
		f = UIStyle.spaced(f, spacing)
	node.add_theme_font_override("font", f)
	return node


## Abgeschraegte dunkle Kommando-Platte (oben links/unten rechts geschnitten).
static func panel_box(accent: Color = CYAN, cut: float = 14.0, active: bool = false) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(BG_PANEL_TOP.r, BG_PANEL_TOP.g, BG_PANEL_TOP.b, 0.90 if not active else 0.93)
	box.border_color = Color(accent.r, accent.g, accent.b, 0.32 if not active else 0.62)
	box.set_border_width_all(1)
	box.border_width_left = 2
	box.border_color = Color(accent.r, accent.g, accent.b, 0.34 if not active else 0.62)
	box.corner_radius_top_left = 2
	box.corner_radius_top_right = int(cut)
	box.corner_radius_bottom_right = 2
	box.corner_radius_bottom_left = int(cut * 0.72)
	box.corner_detail = 1
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
	box.shadow_size = 10
	box.shadow_offset = Vector2(0, 4)
	box.anti_aliasing = true
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	box.content_margin_top = 12.0
	box.content_margin_bottom = 12.0
	return box


static func inset_box(accent: Color = CYAN, active: bool = false) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(4.0 / 255.0, 13.0 / 255.0, 23.0 / 255.0, 0.66)
	box.border_color = Color(accent.r, accent.g, accent.b, 0.40 if active else 0.14)
	box.set_border_width_all(1)
	box.corner_radius_top_left = 2
	box.corner_radius_top_right = 6
	box.corner_radius_bottom_right = 2
	box.corner_radius_bottom_left = 6
	box.corner_detail = 1
	box.content_margin_left = 9.0
	box.content_margin_right = 9.0
	box.content_margin_top = 6.0
	box.content_margin_bottom = 6.0
	return box


static func button_box(kind: String = "ghost", state: String = "normal", accent: Color = CYAN) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	var fill := Color(0.04, 0.11, 0.19, 0.72)
	var border := Color(accent.r, accent.g, accent.b, 0.30)
	var text := Color(0.86, 0.94, 1.0, 1.0)
	match kind:
		"primary":
			fill = Color(0.10, 0.36, 0.54, 0.86)
			border = Color(accent.r, accent.g, accent.b, 0.78)
			if state == "hover":
				fill = Color(0.15, 0.48, 0.68, 0.95)
				border = Color(1.0, 1.0, 1.0, 0.85)
			elif state == "pressed":
				fill = Color(0.08, 0.30, 0.46, 0.95)
			elif state == "disabled":
				fill = Color(0.07, 0.11, 0.15, 0.70)
				border = Color(0.55, 0.62, 0.70, 0.22)
		"warm":
			fill = Color(0.30, 0.19, 0.08, 0.78)
			border = Color(WARM.r, WARM.g, WARM.b, 0.62)
			if state == "hover":
				fill = Color(0.42, 0.27, 0.11, 0.92)
				border = Color(1.0, 0.88, 0.64, 1.0)
		"ghost":
			fill = Color(0.04, 0.10, 0.17, 0.55)
			border = Color(accent.r, accent.g, accent.b, 0.24)
			if state == "hover":
				fill = Color(0.08, 0.20, 0.31, 0.80)
				border = Color(accent.r, accent.g, accent.b, 0.66)
			elif state == "pressed":
				fill = Color(0.05, 0.14, 0.23, 0.86)
			elif state == "disabled":
				fill = Color(0.04, 0.08, 0.13, 0.40)
				border = Color(0.5, 0.6, 0.7, 0.12)
		"selected":
			fill = Color(0.08, 0.24, 0.37, 0.88)
			border = Color(accent.r, accent.g, accent.b, 0.72)
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.border_width_left = 2 if kind != "ghost" else 1
	box.corner_radius_top_left = 2
	box.corner_radius_top_right = 9
	box.corner_radius_bottom_right = 2
	box.corner_radius_bottom_left = 9
	box.corner_detail = 1
	box.anti_aliasing = true
	box.content_margin_left = 12.0
	box.content_margin_right = 12.0
	box.content_margin_top = 7.0
	box.content_margin_bottom = 7.0
	box.set_meta("text_color", text)
	return box


static func style_button(button: Button, kind: String = "ghost", font_size: int = 11, accent: Color = CYAN, display: bool = true, weight: int = 700) -> void:
	var disabled := button_box(kind, "disabled", accent)
	button.add_theme_stylebox_override("normal", button_box(kind, "normal", accent))
	button.add_theme_stylebox_override("hover", button_box(kind, "hover", accent))
	button.add_theme_stylebox_override("pressed", button_box(kind, "pressed", accent))
	button.add_theme_stylebox_override("disabled", disabled)
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color(0, 0, 0, 0)
	focus.border_color = Color(accent.r, accent.g, accent.b, 0.85)
	focus.set_border_width_all(1)
	focus.corner_radius_top_right = 9
	focus.corner_radius_bottom_left = 9
	focus.expand_margin_left = 2.0
	focus.expand_margin_right = 2.0
	focus.expand_margin_top = 2.0
	focus.expand_margin_bottom = 2.0
	button.add_theme_stylebox_override("focus", focus)
	button.add_theme_font_override("font", display_font(weight) if display else UIStyle.body_font(weight))
	button.add_theme_font_size_override("font_size", font_size)
	var base_text := WHITE if kind == "primary" else Color(0.84, 0.93, 1.0, 1.0)
	if kind == "warm":
		base_text = Color(1.0, 0.92, 0.78, 1.0)
	button.add_theme_color_override("font_color", base_text)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", base_text)
	button.add_theme_color_override("font_disabled_color", Color(0.52, 0.62, 0.72, 1.0))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not button.disabled else Control.CURSOR_ARROW


static func wrap_label(label: Label, width: float) -> Label:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = width
	label.size = Vector2(width, 10.0)
	label.add_theme_constant_override("line_spacing", 2)
	return label


static func divider(accent: Color = CYAN, alpha: float = 0.16) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = Color(accent.r, accent.g, accent.b, alpha)
	rect.custom_minimum_size = Vector2(0, 1)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## Kleiner 2D-Planetenswatch fuer die Planetenauswahl (passend zu den 3D-Stilen).
static func planet_swatch(style: String, size: int = 54) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(float(size) * 0.5, float(size) * 0.5)
	var r := float(size) * 0.44
	var light := Vector3(-0.45, 0.55, 0.70).normalized()
	for y in size:
		for x in size:
			var p := Vector2(float(x) + 0.5 - c.x, float(y) + 0.5 - c.y)
			var d := p.length() / r
			if d > 1.0:
				continue
			var nx := p.x / r
			var ny := -p.y / r
			var nz := sqrt(maxf(0.0, 1.0 - nx * nx - ny * ny))
			var n := Vector3(nx, ny, nz)
			var lon := atan2(n.x, n.z)
			var lat := asin(clampf(n.y, -1.0, 1.0))
			var col := _swatch_color(style, lon, lat)
			var lit := clampf(n.dot(light) * 0.62 + 0.48, 0.0, 1.0)
			col = col * (0.35 + 0.85 * lit)
			var rim := pow(1.0 - nz, 2.4)
			var atmo := _swatch_atmo(style)
			col = col.lerp(atmo, rim * 0.72)
			var edge := smoothstep(1.0, 0.94, d)
			img.set_pixel(x, y, Color(clampf(col.r, 0.0, 1.0), clampf(col.g, 0.0, 1.0), clampf(col.b, 0.0, 1.0), edge))
	return ImageTexture.create_from_image(img)


static func _swatch_color(style: String, lon: float, lat: float) -> Color:
	match style:
		"desert":
			var band := 0.5 + 0.5 * sin(lat * 8.0 + sin(lon * 2.2) * 0.8)
			var c := Color(0.82, 0.60, 0.36).lerp(Color(0.60, 0.38, 0.22), band * 0.65)
			c = c.lerp(Color(0.94, 0.80, 0.55), pow(maxf(0.0, sin(lon * 3.0 + lat * 2.0)), 6.0) * 0.5)
			return c.lerp(Color(0.92, 0.84, 0.70), smoothstep(1.05, 1.38, absf(lat)) * 0.5)
		"verdant":
			var land := sin(lon * 2.4 + sin(lat * 3.1) * 1.3) * sin(lat * 2.7 - 0.4) + 0.35 * sin(lon * 5.0 + lat * 4.0)
			if land > 0.12:
				var g := Color(0.07, 0.28, 0.16).lerp(Color(0.16, 0.42, 0.22), clampf(land, 0.0, 1.0))
				return g.lerp(Color(0.38, 0.40, 0.22), smoothstep(0.55, 0.9, land) * 0.6)
			var sea := Color(0.03, 0.22, 0.28).lerp(Color(0.06, 0.40, 0.42), clampf(0.12 - land, 0.0, 0.5) * 1.6)
			return sea
		_:
			var ice := 0.5 + 0.5 * sin(lon * 3.0 + lat * 4.0) * sin(lat * 5.0 + 0.6)
			var c := Color(0.80, 0.88, 0.96).lerp(Color(0.46, 0.66, 0.88), ice * 0.55)
			c = c.lerp(Color(0.28, 0.38, 0.52), smoothstep(0.55, 0.86, ice) * 0.45)
			return c.lerp(Color(0.90, 0.96, 1.0), smoothstep(1.0, 1.35, absf(lat)) * 0.6)


static func _swatch_atmo(style: String) -> Color:
	match style:
		"desert":
			return Color(1.0, 0.66, 0.34)
		"verdant":
			return Color(0.26, 0.92, 0.78)
		_:
			return Color(0.48, 0.82, 1.0)
