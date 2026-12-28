class_name RepublicDesign
extends RefCounted
## Verbindliches Design-System für Hauptmenü und Venator-Kommandobrücke (Phase 4).
## Leitet die Gestaltung aus dem überarbeiteten Hauptmenü ab: dunkle Stahlblau-Töne,
## republikanisches Signalblau/Cyan für Hologramme, warmes Bernstein für Aktionen und
## Status, Weiß für Primärtext. Einheitliche Abstände, Radien, Ränder und Tempo.
## Reine Konstanten und Helfer; kein Zustand, keine Autoloads.

# --- Farben: Flächen und Rahmen ----------------------------------------------
const INK := Color("#040910")
const DEEP := Color("#07111d")
const HULL_DARK := Color("#0b1626")
const HULL := Color("#14263b")
const HULL_LIGHT := Color("#223c58")
const EDGE := Color("#3c6589")
const LINE := Color(0.45, 0.74, 0.96, 0.26)
const LINE_SOFT := Color(0.45, 0.74, 0.96, 0.12)
const GLASS_TOP := Color(0.070, 0.128, 0.196, 0.94)
const GLASS_BOTTOM := Color(0.032, 0.062, 0.102, 0.96)
const GLASS_SOLID_TOP := Color(0.060, 0.110, 0.172, 0.985)
const GLASS_SOLID_BOTTOM := Color(0.022, 0.042, 0.072, 0.990)

# --- Farben: Text -------------------------------------------------------------
const TEXT := Color("#eef5fc")
const TEXT_SOFT := Color("#b6cbe0")
const TEXT_MUTED := Color("#7e9ab6")
const TEXT_DIM := Color("#5d7995")

# --- Akzente ------------------------------------------------------------------
const REPUBLIC_BLUE := Color("#4a9fe0")
const HOLO := Color("#66d6ff")
const HOLO_CORE := Color("#c6f2ff")
const AMBER := Color("#f5c04a")
const AMBER_SOFT := Color("#ffe29a")
const SIGNAL_INK := Color("#181204")
const ORANGE := Color("#f08a3c")
const SUCCESS := Color("#7fe3a1")
const WARNING := Color("#ffb37a")
const DANGER := Color("#ff6e6e")
const UNIT_AHSOKA := Color("#4fc3f7")
const UNIT_ANAKIN := Color("#5b9dff")
const UNIT_501 := Color("#66b8ff")
const UNIT_212 := Color("#ffb45c")

# --- Typografie ---------------------------------------------------------------
const FONT_DISPLAY := "Bahnschrift"
const FONT_BODY := "Segoe UI"
const SIZE_MICRO := 8
const SIZE_TAG := 9
const SIZE_SMALL := 10
const SIZE_BODY := 12
const SIZE_LEAD := 14
const SIZE_TITLE := 18
const SIZE_HERO := 22

# --- Raster, Formen, Tempo ----------------------------------------------------
const SPACE_1 := 4.0
const SPACE_2 := 8.0
const SPACE_3 := 12.0
const SPACE_4 := 16.0
const SPACE_5 := 24.0
const CUT := 14.0
const CUT_SMALL := 8.0
const RADIUS := 8.0
const BORDER := 1.0
const T_FAST := 0.12
const T_UI := 0.22
const T_PANEL := 0.28
const T_BRIDGE := 0.45

# --- 3D-Beleuchtung und Materialcharakter ------------------------------------
const LIGHT_KEY := Color(0.72, 0.85, 1.0)
const LIGHT_HOLO := Color(0.34, 0.78, 1.0)
const LIGHT_AMBER := Color(1.0, 0.72, 0.38)
const LIGHT_FILL := Color(0.26, 0.38, 0.56)
const MAT_HULL := Color(0.16, 0.20, 0.26)
const MAT_HULL_PANEL := Color(0.27, 0.33, 0.41)
const MAT_FLOOR := Color(0.095, 0.12, 0.16)
const MAT_DARK := Color(0.055, 0.075, 0.10)
const MAT_RED := Color(0.62, 0.16, 0.13)
const MAT_TRIM := Color(0.22, 0.31, 0.42)


static func panel_box(accent: Color = HOLO, solid: bool = false, radius: int = 4) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = GLASS_SOLID_TOP if solid else GLASS_TOP
	box.border_color = Color(accent.r, accent.g, accent.b, 0.42)
	box.set_border_width_all(1)
	box.border_width_left = 2
	box.corner_radius_top_left = radius
	box.corner_radius_top_right = radius
	box.corner_radius_bottom_left = radius
	box.corner_radius_bottom_right = radius
	box.corner_detail = 1
	box.anti_aliasing = true
	box.shadow_color = Color(0.0, 0.01, 0.03, 0.45)
	box.shadow_size = 8
	box.content_margin_left = SPACE_4
	box.content_margin_right = SPACE_4
	box.content_margin_top = SPACE_3
	box.content_margin_bottom = SPACE_3
	return box


static func chip_box(accent: Color = HOLO) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(accent.r * 0.16, accent.g * 0.16, accent.b * 0.18, 0.82)
	box.border_color = Color(accent.r, accent.g, accent.b, 0.55)
	box.set_border_width_all(1)
	box.corner_radius_top_left = 3
	box.corner_radius_top_right = 3
	box.corner_radius_bottom_left = 3
	box.corner_radius_bottom_right = 3
	box.content_margin_left = 9
	box.content_margin_right = 9
	box.content_margin_top = 3
	box.content_margin_bottom = 3
	return box


static func button_box(kind: String = "normal", state: String = "normal", accent: Color = HOLO) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	var primary := kind == "primary"
	var quiet := kind == "quiet"
	var disabled := state == "disabled"
	box.bg_color = Color(0.06, 0.115, 0.18, 0.92)
	box.border_color = Color(accent.r, accent.g, accent.b, 0.34)
	if primary:
		box.bg_color = Color(0.96, 0.75, 0.29, 0.96)
		box.border_color = AMBER_SOFT
	elif quiet:
		box.bg_color = Color(0.04, 0.075, 0.12, 0.72)
		box.border_color = Color(accent.r, accent.g, accent.b, 0.18)
	if state == "hover" or state == "pressed" or state == "focus":
		if primary:
			box.bg_color = Color(1.0, 0.84, 0.44, 0.98)
			box.border_color = Color.WHITE
		else:
			box.bg_color = Color(0.10, 0.20, 0.31, 0.97)
			box.border_color = Color(accent.r, accent.g, accent.b, 0.92)
		box.shadow_color = Color(accent.r * 0.4, accent.g * 0.4, accent.b * 0.4, 0.28)
		box.shadow_size = 6
	if state == "pressed":
		box.bg_color = box.bg_color.darkened(0.12)
	if disabled:
		box.bg_color = Color(0.04, 0.07, 0.11, 0.70)
		box.border_color = Color(0.45, 0.56, 0.68, 0.14)
	box.set_border_width_all(1)
	box.border_width_left = 3 if not quiet else 2
	box.corner_radius_top_left = 3
	box.corner_radius_top_right = 10
	box.corner_radius_bottom_right = 3
	box.corner_radius_bottom_left = 10
	box.corner_detail = 1
	box.anti_aliasing = true
	box.content_margin_left = 12
	box.content_margin_right = 11
	box.content_margin_top = 5
	box.content_margin_bottom = 5
	return box


static func panel_style() -> StyleBoxFlat:
	return panel_box(HOLO, false)


static func badge(accent: Color = HOLO) -> StyleBoxFlat:
	return chip_box(accent)


static func unit_color(type_id: String) -> Color:
	match type_id:
		"ahsoka":
			return UNIT_AHSOKA
		"anakin":
			return UNIT_ANAKIN
		"clone_trooper":
			return UNIT_501
		"clone_heavy":
			return UNIT_212
	return HOLO
