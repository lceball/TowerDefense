class_name UIStyle
extends RefCounted
## Gestaltungswerte des alten Spiels "Echo Base – Schlacht von Hoth" (aus index.html/CSS).
## Farben, Schriften (Segoe UI / Bahnschrift als SystemFont) und Glas-StyleBoxen für alle
## nativen Controls. Menüs, HUD und Dialoge beziehen ihr Aussehen ausschließlich von hier.

# --- Farben: Text und Akzente -----------------------------------------------
const BG := Color("#0b1018")
const TEXT := Color("#e8eef5")
const TEXT_BRIGHT := Color("#eef5fc")
const MUTED := Color("#8fa9c4")
const TEXT_SOFT := Color("#b8c9da")
const HINT := Color("#93a9c0")
const EYEBROW := Color("#9fc2e6")
const HINT_DIM := Color("#7e97b0")
const CREDITS := Color("#ffd76a")
const LIVES := Color("#ff9c9c")
const WAVE := Color("#8fd4ff")
const ACCENT := Color("#f5d142")
const SUCCESS := Color("#8be28b")
const WARNING := Color("#ffb37a")
const DANGER_TEXT := Color("#ffd9d9")
const FOCUS_RING := Color("#8ed2ff")

# --- Farben: Docks ------------------------------------------------------------
const DOCK_TOP := Color(13.0 / 255.0, 25.0 / 255.0, 41.0 / 255.0, 0.90)
const DOCK_BOTTOM := Color(5.0 / 255.0, 12.0 / 255.0, 22.0 / 255.0, 0.86)
const DOCK_BORDER := Color(140.0 / 255.0, 186.0 / 255.0, 230.0 / 255.0, 0.34)
const DOCK_SHADOW := Color(2.0 / 255.0, 8.0 / 255.0, 16.0 / 255.0, 0.42)
const DOCK_HIGHLIGHT := Color(1.0, 1.0, 1.0, 0.09)
const DIVIDER := Color(124.0 / 255.0, 168.0 / 255.0, 212.0 / 255.0, 0.16)

# --- Farben: Baukarten --------------------------------------------------------
const CARD_TOP := Color(34.0 / 255.0, 55.0 / 255.0, 80.0 / 255.0, 0.94)
const CARD_BOTTOM := Color(19.0 / 255.0, 34.0 / 255.0, 53.0 / 255.0, 0.94)
const CARD_BORDER := Color(104.0 / 255.0, 150.0 / 255.0, 196.0 / 255.0, 0.48)
const CARD_HOVER_TOP := Color(43.0 / 255.0, 69.0 / 255.0, 98.0 / 255.0, 0.97)
const CARD_HOVER_BOTTOM := Color(26.0 / 255.0, 46.0 / 255.0, 70.0 / 255.0, 0.97)
const FOCUS_BLUE := Color("#6aa9e0")

# --- Farben: grüner Wellenbutton (#waveBtn) -----------------------------------
const WAVE_BTN_TOP := Color("#2a6a3d")
const WAVE_BTN_BOTTOM := Color("#1f4a2c")
const WAVE_BTN_BORDER := Color("#3f8a52")
const WAVE_BTN_HOVER_TOP := Color("#34804a")
const WAVE_BTN_HOVER_BOTTOM := Color("#275c37")
const WAVE_BTN_TEXT := Color("#e4ffe4")

# --- Farben: blaue Primär-Buttons (Hauptmenü, Einstellungen) ------------------
const PRIMARY_TOP := Color("#2d86bf")
const PRIMARY_BOTTOM := Color("#1b5584")
const PRIMARY_HOVER_TOP := Color("#3799d8")
const PRIMARY_HOVER_BOTTOM := Color("#236b9f")
const PRIMARY_BORDER := Color(88.0 / 255.0, 199.0 / 255.0, 255.0 / 255.0, 0.6)
const PRIMARY_BORDER_HOVER := Color("#9adcff")
const PRIMARY_TEXT := Color("#e8eef5")
const PRIMARY_TEXT_SUB := Color("#d6ecff")

# --- Farben: große Aktionsbuttons (Turm-Panel) --------------------------------
const BIG_GREEN_BG := Color("#1f4a2c")
const BIG_GREEN_BORDER := Color("#3f7a4a")
const BIG_GREEN_HOVER := Color("#2a6439")
const BIG_GREEN_TEXT := Color("#d9ffd9")
const BIG_UPGRADE_BG := Color("#1f3a5a")
const BIG_UPGRADE_BORDER := Color("#3f6a9a")
const BIG_UPGRADE_HOVER := Color("#29496f")
const BIG_UPGRADE_TEXT := Color("#dcecff")
const BIG_DANGER_BG := Color("#5a2323")
const BIG_DANGER_BORDER := Color("#8a3a3a")
const BIG_DANGER_HOVER := Color("#742d2d")
const BIG_DANGER_TEXT := Color("#ffd9d9")

# --- Farben: Menü-Buttons -----------------------------------------------------
const MENU_TOP := Color(20.0 / 255.0, 34.0 / 255.0, 53.0 / 255.0, 0.86)
const MENU_BOTTOM := Color(10.0 / 255.0, 19.0 / 255.0, 32.0 / 255.0, 0.86)
const MENU_BORDER := Color(124.0 / 255.0, 168.0 / 255.0, 212.0 / 255.0, 0.28)
const MENU_HOVER_TOP := Color(31.0 / 255.0, 53.0 / 255.0, 82.0 / 255.0, 0.94)
const MENU_HOVER_BOTTOM := Color(15.0 / 255.0, 29.0 / 255.0, 47.0 / 255.0, 0.94)
const MENU_HOVER_BORDER := Color(124.0 / 255.0, 190.0 / 255.0, 240.0 / 255.0, 0.72)
const MENU_DISABLED_TOP := Color(13.0 / 255.0, 23.0 / 255.0, 37.0 / 255.0, 0.82)
const MENU_DISABLED_BOTTOM := Color(8.0 / 255.0, 15.0 / 255.0, 25.0 / 255.0, 0.82)
const MENU_DISABLED_BORDER := Color(124.0 / 255.0, 168.0 / 255.0, 212.0 / 255.0, 0.14)
const MENU_DISABLED_TEXT := Color("#8fa3b7")
const MENU_DISABLED_SUB := Color("#6c8094")

# --- Farben: runde Icon-Buttons ----------------------------------------------
const ICON_BG := Color(27.0 / 255.0, 40.0 / 255.0, 57.0 / 255.0, 0.80)
const ICON_BORDER := Color(124.0 / 255.0, 168.0 / 255.0, 212.0 / 255.0, 0.34)
const ICON_HOVER_BG := Color("#213247")
const ICON_TEXT := Color("#c9d8e6")

# --- Farben: Dialog-Buttons (.btn) und Eingaben --------------------------------
const BTN_BG := Color("#172a40")
const BTN_BORDER := Color(124.0 / 255.0, 168.0 / 255.0, 212.0 / 255.0, 0.32)
const BTN_HOVER_BG := Color("#213b57")
const BTN_TEXT := Color("#e8eef5")
const BTN_GHOST_TEXT := Color("#a9c0d8")
const DIALOG_TOP := Color(19.0 / 255.0, 32.0 / 255.0, 48.0 / 255.0, 0.985)
const DIALOG_BOTTOM := Color(9.0 / 255.0, 17.0 / 255.0, 28.0 / 255.0, 0.985)
const DIALOG_BORDER := Color(124.0 / 255.0, 168.0 / 255.0, 212.0 / 255.0, 0.34)

const KEYCAP_BG := Color(8.0 / 255.0, 14.0 / 255.0, 23.0 / 255.0, 0.72)
const KEYCAP_BORDER := Color(130.0 / 255.0, 170.0 / 255.0, 210.0 / 255.0, 0.35)
const KEYCAP_TEXT := Color("#cfe2f4")

const OVERLAY_BG := Color("#141e2c")
const OVERLAY_BORDER := Color("#3a5675")
const TOAST_BG := Color(10.0 / 255.0, 16.0 / 255.0, 24.0 / 255.0, 0.94)

const BODY_FAMILY := "Segoe UI"
const DISPLAY_FAMILY := "Bahnschrift"

# --- Farben: ergänzende Bausteine (Hauptmenü, Einstellungen, Badges) ---------
const TEXT_LEAD := Color("#b5c8da")
const TITLE_SMALL := Color("#9dc6e9")
const FOOTER_TEXT := Color("#7b96b1")
const MENU_TOP_TEXT := Color("#8fb2d2")
const MENU_VERSION_TEXT := Color("#6f8fa9")
const QUIET_TEXT := Color("#c4d5e6")
const CARD_STATS := Color("#9bb4cd")
const PANE_INTRO := Color("#93aac2")
const SET_DESC := Color("#8aa2bb")
const ROW_DIVIDER := Color(124.0 / 255.0, 168.0 / 255.0, 212.0 / 255.0, 0.10)
const SELECT_BG := Color("#142336")
const SELECT_BORDER := Color(124.0 / 255.0, 168.0 / 255.0, 212.0 / 255.0, 0.32)
const KEYBIND_BG := Color("#142336")
const KEYBIND_HOVER_BG := Color("#1c3048")
const KEYBIND_BORDER := Color(124.0 / 255.0, 168.0 / 255.0, 212.0 / 255.0, 0.36)
const CAPTURE_BG := Color("#2a2a1c")
const CAPTURE_TEXT := Color("#ffe98a")
const SLIDER_TRACK := Color("#2b4058")
const SLIDER_FILL := Color("#58c7ff")
const RANGE_VALUE := Color("#b8d4ec")
const SWITCH_OFF_BG := Color("#22364d")
const SWITCH_OFF_BORDER := Color(124.0 / 255.0, 168.0 / 255.0, 212.0 / 255.0, 0.36)
const SWITCH_OFF_KNOB := Color("#a9bfd6")
const SWITCH_ON_BG := Color("#1f5f8f")
const SWITCH_ON_BORDER := Color("#58c7ff")
const SWITCH_ON_KNOB := Color("#ffffff")
const TAB_TEXT := Color("#a9c0d8")
const TAB_HOVER_BG := Color(44.0 / 255.0, 72.0 / 255.0, 104.0 / 255.0, 0.45)
const TAB_ACTIVE_TOP := Color(42.0 / 255.0, 104.0 / 255.0, 160.0 / 255.0, 0.55)
const TAB_ACTIVE_BOTTOM := Color(27.0 / 255.0, 69.0 / 255.0, 108.0 / 255.0, 0.55)
const TAB_ACTIVE_BORDER := Color(88.0 / 255.0, 199.0 / 255.0, 255.0 / 255.0, 0.40)
const TAB_PANEL_BG := Color(6.0 / 255.0, 12.0 / 255.0, 21.0 / 255.0, 0.35)
const SETTINGS_FOOT_BG := Color(6.0 / 255.0, 12.0 / 255.0, 21.0 / 255.0, 0.42)
const SPEED_BG := Color("#1b2839")
const SPEED_BORDER := Color("#2f4660")
const SPEED_HOVER_BG := Color("#213247")
const SPEED_TEXT := Color("#c9d8e6")
const SPEED_ACTIVE_BG := Color("#1f3a5a")
const SPEED_ACTIVE_BORDER := Color("#58c7ff")
const AUTO_ON_BG := Color("#1f3a2c")
const AUTO_ON_BORDER := Color("#3f7a4a")
const AUTO_STATE_ON := Color("#8be28b")
const AUTO_STATE_OFF := Color("#8fa3b8")
const AUTO_BOX_BORDER := Color("#5b7188")
const AUTO_BOX_BG := Color("#0f1622")
const AUTO_CHECK_BG := Color("#62d68b")
const AUTO_CHECK_MARK := Color("#0b2a16")
const BADGE_BG := Color(10.0 / 255.0, 16.0 / 255.0, 24.0 / 255.0, 0.80)
const PAUSE_BADGE_BG := Color(9.0 / 255.0, 17.0 / 255.0, 28.0 / 255.0, 0.90)
const PAUSE_BADGE_BORDER := Color(245.0 / 255.0, 209.0 / 255.0, 66.0 / 255.0, 0.50)
const PAUSE_BADGE_TEXT := Color("#ffe58f")
const HINT_PILL_BG := Color(9.0 / 255.0, 17.0 / 255.0, 28.0 / 255.0, 0.62)
const HINT_PILL_BORDER := Color(124.0 / 255.0, 168.0 / 255.0, 212.0 / 255.0, 0.20)
const WAVE_BAR_BG := Color("#223347")
const WAVE_BAR_START := Color("#58c7ff")
const WAVE_BAR_END := Color("#8be28b")
const BOSS_BAR_BG := Color("#17222f")
const BOSS_BAR_COLORS: Array[Color] = [Color("#ff8a3c"), Color("#ff5a3c"), Color("#c0281f")]
const RETURN_BOX_BG := Color(60.0 / 255.0, 26.0 / 255.0, 20.0 / 255.0, 0.28)
const RETURN_BOX_BORDER := Color(255.0 / 255.0, 123.0 / 255.0, 74.0 / 255.0, 0.30)
const RETURN_BOX_TITLE := Color("#ffe1d6")
const RETURN_BOX_TEXT := Color("#c7a79c")
const CONFIRM_TOP := Color(21.0 / 255.0, 35.0 / 255.0, 52.0 / 255.0, 0.99)
const CONFIRM_BOTTOM := Color(10.0 / 255.0, 18.0 / 255.0, 30.0 / 255.0, 0.99)
const CONFIRM_BORDER := Color(124.0 / 255.0, 168.0 / 255.0, 212.0 / 255.0, 0.36)

# --- Farben: Feinschliff (Oberflächen, Chips, Guide) --------------------------
const TILE_BG := Color(1.0, 1.0, 1.0, 0.045)
const TILE_BORDER := Color(1.0, 1.0, 1.0, 0.065)
const CHIP_NEUTRAL_BG := Color(1.0, 1.0, 1.0, 0.06)
const CHIP_NEUTRAL_BORDER := Color(1.0, 1.0, 1.0, 0.12)
const SUCCESS_BRIGHT := Color("#7fe3a1")
const DANGER_BRIGHT := Color("#ff7b6b")
const SECTION_RULE := Color(124.0 / 255.0, 168.0 / 255.0, 212.0 / 255.0, 0.22)
const TOAST_BORDER := Color(124.0 / 255.0, 190.0 / 255.0, 240.0 / 255.0, 0.45)
const TOOLTIP_BG := Color(8.0 / 255.0, 14.0 / 255.0, 24.0 / 255.0, 0.97)
const TOOLTIP_BORDER := Color(124.0 / 255.0, 190.0 / 255.0, 240.0 / 255.0, 0.42)
const GUIDE_PANEL_TOP := Color(17.0 / 255.0, 30.0 / 255.0, 46.0 / 255.0, 0.99)
const GUIDE_PANEL_BOTTOM := Color(8.0 / 255.0, 15.0 / 255.0, 26.0 / 255.0, 0.99)
const KEYCAP_ACCENT_TEXT := Color("#ffe08a")

# --- UI/UX-Overhaul: Sci-Fi-Konsole (HUD, Rucksack, Pause, Endbildschirme) ------
const HOLO := Color("#5fd6ff")
const HOLO_BRIGHT := Color("#bdefff")
const HOLO_SOFT := Color("#9edcff")
const HOLO_DEEP := Color("#1d7fa8")
const AMBER := Color("#ffc857")
const ROSE := Color("#ff8796")
const MINT := Color("#7ff0c2")
const HUD_TOP := Color(0.040, 0.082, 0.132, 0.94)
const HUD_BOTTOM := Color(0.016, 0.036, 0.064, 0.95)
const HUD_BORDER := Color(0.42, 0.76, 0.94, 0.30)
const HUD_BORDER_STRONG := Color(0.55, 0.86, 1.0, 0.68)
const HUD_SHADOW := Color(0.0, 0.02, 0.05, 0.50)
const HUD_INSET_BG := Color(1.0, 1.0, 1.0, 0.045)
const HUD_INSET_BORDER := Color(0.62, 0.84, 1.0, 0.10)
const HUD_CARD_TOP := Color(0.060, 0.105, 0.160, 0.97)
const HUD_CARD_BOTTOM := Color(0.030, 0.058, 0.096, 0.98)
const HUD_TEXT_DARK := Color("#04121c")
const HOLO_BAR_BG := Color(0.07, 0.12, 0.18, 0.95)
const BACKPACK_LOCK_TEXT := Color("#ffd98a")

# --- Runde 3: "Frostline Command" (kompaktes Feldterminal) ---------------------
## Kalte, fast schwarze Platten, haarfeine Frostlinien, Ember-Gelb als einziger warmer
## Signalfarbton, abgeschrägte Ecken und dezente Scanlinien. Ersetzt die großen,
## rundlichen Glas-Docks der früheren HUD-Runde.
const EMBER := Color("#f5d142")
const ICE := Color("#8fd8ff")
const MOSS := Color("#7fe3a1")
const FROST_LINE := Color(0.62, 0.82, 1.0, 0.24)
const PLATE_TOP := Color(0.050, 0.082, 0.130, 0.965)
const PLATE_BOTTOM := Color(0.020, 0.036, 0.062, 0.975)
const PLATE_SOLID_TOP := Color(0.050, 0.082, 0.130, 0.990)
const PLATE_SOLID_BOTTOM := Color(0.012, 0.024, 0.042, 0.992)
const SIGNAL_INK := Color("#1a1608")

static var _body_fonts: Dictionary = {}
static var _display_fonts: Dictionary = {}
static var _icon_fonts: Dictionary = {}
static var _spaced_fonts: Dictionary = {}
static var _circle_textures: Dictionary = {}
static var _theme: Theme = null


# --- Schriften ----------------------------------------------------------------

static func _make_system_font(family: String, weight: int) -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray([family, "Segoe UI", "Arial"])
	font.font_weight = weight
	font.allow_system_fallback = true
	return font


## Segoe UI in der gewünschten Stärke (400, 600, 700).
static func body_font(weight: int = 400) -> Font:
	if not _body_fonts.has(weight):
		_body_fonts[weight] = _make_system_font(BODY_FAMILY, weight)
	return _body_fonts[weight]


## Bahnschrift für Titel und große Überschriften.
static func display_font(weight: int = 700) -> Font:
	if not _display_fonts.has(weight):
		_display_fonts[weight] = _make_system_font(DISPLAY_FAMILY, weight)
	return _display_fonts[weight]


## Symbolschrift für die Unicode-Icons des Originals (♪ ↺ ⚙ ◐ ⌨ ✦ ✕ ★).
static func icon_font(weight: int = 400) -> Font:
	if not _icon_fonts.has(weight):
		var font := SystemFont.new()
		font.font_names = PackedStringArray(["Segoe UI Symbol", "Segoe UI Emoji", "Segoe UI", "Arial"])
		font.font_weight = weight
		font.allow_system_fallback = true
		_icon_fonts[weight] = font
	return _icon_fonts[weight]


## Leert die Zwischenspeicher für Schriften und Texturen (für Tests und sauberes Beenden).
static func clear_font_cache() -> void:
	_spaced_fonts.clear()
	_body_fonts.clear()
	_display_fonts.clear()
	_icon_fonts.clear()
	_circle_textures.clear()
	_theme = null


## Font mit zusätzlichem Buchstabenabstand in Pixeln (CSS: letter-spacing).
static func spaced(font: Font, letter_spacing_px: float) -> Font:
	var key := "%d:%s" % [font.get_instance_id(), str(snappedf(letter_spacing_px, 0.01))]
	if not _spaced_fonts.has(key):
		var variation := FontVariation.new()
		variation.base_font = font
		variation.spacing_glyph = int(roundf(letter_spacing_px))
		_spaced_fonts[key] = variation
	return _spaced_fonts[key]


# --- StyleBox-Bausteine -------------------------------------------------------

## Setzt die Innenabstände eines StyleBox (Padding).
static func padded(box: StyleBox, left: float, top: float, right: float, bottom: float) -> StyleBox:
	box.set_content_margin(SIDE_LEFT, left)
	box.set_content_margin(SIDE_TOP, top)
	box.set_content_margin(SIDE_RIGHT, right)
	box.set_content_margin(SIDE_BOTTOM, bottom)
	return box


## Grundbaustein: Verlauf, Rand, runde Ecken, ohne Schatten.
static func make_box(top: Color, bottom: Color, border: Color, radius: float, border_width: float = 1.0) -> GlassStyleBox:
	var box := GlassStyleBox.new()
	box.fill_top = top
	box.fill_bottom = bottom
	box.border_color = border
	box.border_width = border_width
	box.corner_radius = radius
	box.shadow_size = 0.0
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.0)
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.06)
	return box


## Einfarbige Fläche (Fortschrittsbalken, Eingabefelder, kleine Flächen).
static func flat_box(color: Color, radius: float = 0.0, border_color: Color = Color(0.0, 0.0, 0.0, 0.0), border_width: float = 0.0) -> GlassStyleBox:
	var box := make_box(color, color, border_color, radius, border_width)
	box.highlight_color = Color(0.0, 0.0, 0.0, 0.0)
	return box


## Schwebendes Glas-Dock (Radius 16, tiefer Verlauf, weicher Schatten, Innen-Highlight).
static func dock_box() -> GlassStyleBox:
	var box := make_box(DOCK_TOP, DOCK_BOTTOM, DOCK_BORDER, 16.0)
	box.shadow_color = DOCK_SHADOW
	box.shadow_size = 22.0
	box.shadow_offset = Vector2(0.0, 10.0)
	box.highlight_color = DOCK_HIGHLIGHT
	return box


## HUD-Dock mit farbigem Akzentbalken am oberen Rand (Kennzahlen, Welle, Turm, Bauen).
static func dock_accent_box(accent: Color) -> GlassStyleBox:
	var box := dock_box()
	box.accent_top_color = Color(accent.r, accent.g, accent.b, 0.88)
	box.accent_top_width = 2.0
	return box


## Einstellungsfenster: fast deckend, Radius 18, kräftiger Schatten.
static func dialog_box() -> GlassStyleBox:
	var box := make_box(DIALOG_TOP, DIALOG_BOTTOM, DIALOG_BORDER, 18.0)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.62)
	box.shadow_size = 32.0
	box.shadow_offset = Vector2(0.0, 16.0)
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.08)
	box.accent_top_color = Color(FOCUS_RING.r, FOCUS_RING.g, FOCUS_RING.b, 0.55)
	box.accent_top_width = 2.0
	return box


## Baukarte (Blaster, Ionenkanone, Artillerie); accent = Farbstreifen des Turmtyps.
static func card_box(accent: Color = Color(0.0, 0.0, 0.0, 0.0)) -> GlassStyleBox:
	var box := make_box(CARD_TOP, CARD_BOTTOM, CARD_BORDER, 12.0)
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.06)
	if accent.a > 0.0:
		box.accent_top_color = Color(accent.r, accent.g, accent.b, 0.85)
		box.accent_top_width = 2.0
	return box


static func card_hover_box() -> GlassStyleBox:
	var box := make_box(CARD_HOVER_TOP, CARD_HOVER_BOTTOM, FOCUS_BLUE, 12.0)
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.09)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	box.shadow_size = 10.0
	box.shadow_offset = Vector2(0.0, 4.0)
	return box


## Ausgewählte Baukarte: gelber Rand, gelber Balken oben und weicher gelber Schein.
static func card_selected_box() -> GlassStyleBox:
	var box := make_box(CARD_TOP, CARD_BOTTOM, ACCENT, 12.0)
	box.glow_color = Color(245.0 / 255.0, 209.0 / 255.0, 66.0 / 255.0, 0.26)
	box.glow_size = 11.0
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.07)
	box.accent_top_color = ACCENT
	box.accent_top_width = 3.0
	return box


## Grüner Wellenbutton (#waveBtn), auch Hover und deaktiviert.
static func wave_button_box(hover: bool = false, disabled: bool = false) -> GlassStyleBox:
	var top := WAVE_BTN_HOVER_TOP if hover else WAVE_BTN_TOP
	var bottom := WAVE_BTN_HOVER_BOTTOM if hover else WAVE_BTN_BOTTOM
	var box := make_box(top, bottom, WAVE_BTN_BORDER, 9.0)
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.12)
	if disabled:
		box.fill_top.a = 0.55
		box.fill_bottom.a = 0.55
		box.border_color.a = 0.55
	return box


## Große Aktionsbuttons im Turm-Panel: "green", "upgrade", "danger", "ghost", "neutral".
static func big_button_box(kind: String = "neutral", hover: bool = false) -> GlassStyleBox:
	var bg := BTN_BG
	var bg_hover := BTN_HOVER_BG
	var border := BTN_BORDER
	match kind:
		"green":
			bg = BIG_GREEN_BG
			bg_hover = BIG_GREEN_HOVER
			border = BIG_GREEN_BORDER
		"upgrade":
			bg = BIG_UPGRADE_BG
			bg_hover = BIG_UPGRADE_HOVER
			border = BIG_UPGRADE_BORDER
		"danger":
			bg = BIG_DANGER_BG
			bg_hover = BIG_DANGER_HOVER
			border = BIG_DANGER_BORDER
		"ghost":
			bg = Color(0.0, 0.0, 0.0, 0.0)
			bg_hover = Color(44.0 / 255.0, 72.0 / 255.0, 104.0 / 255.0, 0.35)
			border = Color(124.0 / 255.0, 168.0 / 255.0, 212.0 / 255.0, 0.20)
	var box := make_box(bg_hover if hover else bg, bg_hover if hover else bg, FOCUS_BLUE if (hover and kind != "ghost") else border, 8.0)
	box.highlight_color = Color(0.0, 0.0, 0.0, 0.0)
	return box


## Dialog-Buttons (.btn): "default", "primary", "ghost", "danger".
static func dialog_button_box(kind: String = "default", hover: bool = false) -> GlassStyleBox:
	var box: GlassStyleBox
	match kind:
		"primary":
			box = make_box(PRIMARY_HOVER_TOP if hover else Color("#3494d2"), PRIMARY_HOVER_BOTTOM if hover else Color("#226699"), Color("#58c7ff"), 9.0)
		"ghost":
			var fill := Color(44.0 / 255.0, 72.0 / 255.0, 104.0 / 255.0, 0.35) if hover else Color(0.0, 0.0, 0.0, 0.0)
			box = make_box(fill, fill, FOCUS_BLUE if hover else Color(124.0 / 255.0, 168.0 / 255.0, 212.0 / 255.0, 0.20), 9.0)
		"danger":
			box = make_box(BIG_DANGER_HOVER if hover else Color(90.0 / 255.0, 35.0 / 255.0, 35.0 / 255.0, 0.78), BIG_DANGER_HOVER if hover else Color(90.0 / 255.0, 35.0 / 255.0, 35.0 / 255.0, 0.78), Color("#8a3a3a"), 9.0)
		_:
			box = make_box(BTN_HOVER_BG if hover else BTN_BG, BTN_HOVER_BG if hover else BTN_BG, FOCUS_BLUE if hover else BTN_BORDER, 9.0)
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.06)
	return box


## Menü-Button im Hauptmenü: Glas, primär (blau mit gelbem Balken), ruhig oder deaktiviert.
static func menu_button_box(primary: bool = false, hover: bool = false, disabled: bool = false, quiet: bool = false) -> GlassStyleBox:
	var top := MENU_TOP
	var bottom := MENU_BOTTOM
	var border := MENU_BORDER
	var highlight := Color(1.0, 1.0, 1.0, 0.05)
	if primary:
		top = PRIMARY_TOP
		bottom = PRIMARY_BOTTOM
		border = PRIMARY_BORDER
		highlight = Color(1.0, 1.0, 1.0, 0.22)
		if hover:
			top = PRIMARY_HOVER_TOP
			bottom = PRIMARY_HOVER_BOTTOM
			border = PRIMARY_BORDER_HOVER
	elif hover:
		top = MENU_HOVER_TOP
		bottom = MENU_HOVER_BOTTOM
		border = MENU_HOVER_BORDER
	if quiet and not hover:
		top = Color(9.0 / 255.0, 17.0 / 255.0, 29.0 / 255.0, 0.56)
		bottom = top
		border = Color(124.0 / 255.0, 168.0 / 255.0, 212.0 / 255.0, 0.16)
	if disabled:
		top = MENU_DISABLED_TOP
		bottom = MENU_DISABLED_BOTTOM
		border = MENU_DISABLED_BORDER
	var box := make_box(top, bottom, border, 14.0)
	box.highlight_color = highlight
	if primary and not disabled:
		box.accent_left_color = ACCENT
		box.accent_left_width = 3.0
		box.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
		box.shadow_size = 16.0
		box.shadow_offset = Vector2(0.0, 7.0)
	if disabled:
		box.shadow_size = 0.0
		box.shadow_color = Color(0.0, 0.0, 0.0, 0.0)
	return box


## Runder Icon-Button (30 px). Radius = halbe Kantenlänge.
static func icon_button_box(radius: float = 15.0, hover: bool = false, active: bool = false) -> GlassStyleBox:
	var fill := ICON_HOVER_BG if (hover or active) else ICON_BG
	var box := make_box(fill, fill, FOCUS_BLUE if (hover or active) else ICON_BORDER, radius)
	box.highlight_color = Color(0.0, 0.0, 0.0, 0.0)
	return box


## Kleine Tasten-Kapsel (Hotkey 1/2/3 in den Baukarten).
static func keycap_box() -> GlassStyleBox:
	var box := make_box(KEYCAP_BG, KEYCAP_BG, KEYCAP_BORDER, 5.0)
	box.highlight_color = Color(0.0, 0.0, 0.0, 0.0)
	return box


## Toast-Meldung (unten mittig, mit blauem Akzentbalken links).
static func toast_box() -> GlassStyleBox:
	var box := make_box(TOAST_BG, TOAST_BG, TOAST_BORDER, 11.0)
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.06)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	box.shadow_size = 14.0
	box.shadow_offset = Vector2(0.0, 6.0)
	box.accent_left_color = FOCUS_RING
	box.accent_left_width = 3.0
	return box


## Tastatur-Fokusrahmen (helle blaue Linie, transparent gefüllt).
static func focus_box(radius: float = 10.0) -> GlassStyleBox:
	var box := make_box(Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0), FOCUS_RING, radius, 2.0)
	box.highlight_color = Color(0.0, 0.0, 0.0, 0.0)
	box.glow_color = Color(142.0 / 255.0, 210.0 / 255.0, 1.0, 0.35)
	box.glow_size = 4.0
	return box


# --- Text und Buttons ---------------------------------------------------------

## Erstellt ein Label mit den Original-Schriftwerten (Größen in Pixeln wie im alten CSS).
static func label(text: String, size: int = 13, color: Color = TEXT, weight: int = 400, display: bool = false, uppercase: bool = false, letter_spacing: float = 0.0) -> Label:
	var node := Label.new()
	node.text = text.to_upper() if uppercase else text
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	var base_font := display_font(weight) if display else body_font(weight)
	if letter_spacing > 0.0:
		node.add_theme_font_override("font", spaced(base_font, letter_spacing))
	else:
		node.add_theme_font_override("font", base_font)
	return node


## Kleine Überschrift in Großbuchstaben (".eyebrow" / ".dockHead h2").
static func eyebrow(text: String, color: Color = EYEBROW) -> Label:
	return label(text, 11, color, 700, false, true, 1.1)


## Weist einem nativen Button die Glas-StyleBoxen und Textfarben zu.
static func apply_button(button: Button, normal: StyleBox, hover: StyleBox, pressed: StyleBox, disabled: StyleBox, font_color: Color, font_size: int = 13, weight: int = 600, display: bool = false, hover_font_color: Variant = null, pressed_font_color: Variant = null, disabled_font_color: Variant = null, focus_radius: float = 10.0) -> void:
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", focus_box(focus_radius))
	button.add_theme_font_override("font", display_font(weight) if display else body_font(weight))
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", font_color)
	button.add_theme_color_override("font_hover_color", font_color if hover_font_color == null else hover_font_color)
	button.add_theme_color_override("font_pressed_color", font_color if pressed_font_color == null else pressed_font_color)
	button.add_theme_color_override("font_hover_pressed_color", font_color if pressed_font_color == null else pressed_font_color)
	button.add_theme_color_override("font_focus_color", font_color)
	button.add_theme_color_override("font_disabled_color", Color("#7c8fa3") if disabled_font_color == null else disabled_font_color)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


# --- Weitere StyleBox-Bausteine (HUD-Details, Einstellungen) -------------------

## Tempo-Buttons im Wellen-Dock (1x–4x).
static func speed_button_box(active: bool = false, hover: bool = false) -> GlassStyleBox:
	var bg := SPEED_BG
	var border := SPEED_BORDER
	if active:
		bg = SPEED_ACTIVE_BG
		border = SPEED_ACTIVE_BORDER
	elif hover:
		bg = SPEED_HOVER_BG
		border = FOCUS_BLUE
	var box := make_box(bg, bg, border, 7.0)
	box.highlight_color = Color(0.0, 0.0, 0.0, 0.0)
	return box


## Autostart-Button im Wellen-Dock (an/aus).
static func auto_button_box(on: bool = false, hover: bool = false) -> GlassStyleBox:
	var bg := SPEED_BG
	var border := SPEED_BORDER
	if on:
		bg = AUTO_ON_BG
		border = AUTO_ON_BORDER
	if hover:
		bg = SPEED_HOVER_BG if not on else Color("#254633")
		border = FOCUS_BLUE
	var box := make_box(bg, bg, border, 7.0)
	box.highlight_color = Color(0.0, 0.0, 0.0, 0.0)
	return box


## Tab-Button im Einstellungsfenster.
static func tab_button_box(active: bool = false, hover: bool = false) -> GlassStyleBox:
	var box: GlassStyleBox
	if active:
		box = make_box(TAB_ACTIVE_TOP, TAB_ACTIVE_BOTTOM, TAB_ACTIVE_BORDER, 9.0)
		box.highlight_color = Color(1.0, 1.0, 1.0, 0.08)
		box.accent_left_color = ACCENT
		box.accent_left_width = 3.0
	elif hover:
		box = make_box(TAB_HOVER_BG, TAB_HOVER_BG, Color(0.0, 0.0, 0.0, 0.0), 9.0)
		box.highlight_color = Color(0.0, 0.0, 0.0, 0.0)
	else:
		box = make_box(Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0), 9.0)
		box.highlight_color = Color(0.0, 0.0, 0.0, 0.0)
	return box


## Auswahlfeld (OptionButton) in den Einstellungen.
static func select_box(hover: bool = false) -> GlassStyleBox:
	var box := make_box(SELECT_BG, SELECT_BG, FOCUS_BLUE if hover else SELECT_BORDER, 8.0)
	box.highlight_color = Color(0.0, 0.0, 0.0, 0.0)
	return box


## Tastenfeld in der Tastenbelegung (normal / Hover / Aufnahme).
static func keybind_box(capturing: bool = false, hover: bool = false) -> GlassStyleBox:
	var bg := KEYBIND_BG
	var border := KEYBIND_BORDER
	if capturing:
		bg = CAPTURE_BG
		border = ACCENT
	elif hover:
		bg = KEYBIND_HOVER_BG
		border = FOCUS_BLUE
	var box := make_box(bg, bg, border, 8.0)
	box.highlight_color = Color(0.0, 0.0, 0.0, 0.0)
	if capturing:
		box.glow_color = Color(245.0 / 255.0, 209.0 / 255.0, 66.0 / 255.0, 0.35)
		box.glow_size = 4.0
	return box


## Status-Badge oben mittig (Phasen-Hinweis).
static func badge_box() -> GlassStyleBox:
	var box := make_box(BADGE_BG, BADGE_BG, Color(0.0, 0.0, 0.0, 0.0), 16.0)
	box.highlight_color = Color(0.0, 0.0, 0.0, 0.0)
	return box


## Pause-Badge oben mittig.
static func pause_badge_box() -> GlassStyleBox:
	var bg := Color(10.0 / 255.0, 16.0 / 255.0, 24.0 / 255.0, 0.88)
	var border := Color(EMBER.r, EMBER.g, EMBER.b, 0.62)
	var box := make_box(bg, bg, border, 0.0, 1.0)
	box.chamfer = 5.0
	box.chamfer_mask = 5
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.03)
	return box


## Phasen-Badge oben mittig (dunkler Hintergrund für Lesbarkeit über hellem Schnee).
static func phase_badge_box() -> GlassStyleBox:
	var bg := Color(10.0 / 255.0, 16.0 / 255.0, 24.0 / 255.0, 0.86)
	var box := make_box(bg, bg, Color(HOLO.r, HOLO.g, HOLO.b, 0.42), 5.0, 1.0)
	box.chamfer = 5.0
	box.chamfer_mask = 5
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.03)
	return box


## Hinweis-Pille unten mittig.
static func hint_pill_box() -> GlassStyleBox:
	var box := make_box(HINT_PILL_BG, HINT_PILL_BG, HINT_PILL_BORDER, 16.0)
	box.highlight_color = Color(0.0, 0.0, 0.0, 0.0)
	return box


## Roter Hinweiskasten in den Einstellungen ("Aktuelle Schlacht verlassen").
static func return_box() -> GlassStyleBox:
	var box := make_box(RETURN_BOX_BG, RETURN_BOX_BG, RETURN_BOX_BORDER, 12.0)
	box.highlight_color = Color(0.0, 0.0, 0.0, 0.0)
	return box


## Bestätigungsdialog (CanvasLayer 70).
static func confirm_box() -> GlassStyleBox:
	var box := make_box(CONFIRM_TOP, CONFIRM_BOTTOM, CONFIRM_BORDER, 14.0)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	box.shadow_size = 28.0
	box.shadow_offset = Vector2(0.0, 14.0)
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.08)
	return box


## Kachel für Kennzahlen im Status-Dock.
static func stat_tile_box() -> GlassStyleBox:
	var box := make_box(TILE_BG, TILE_BG, TILE_BORDER, 11.0)
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.035)
	return box


## Farbige Icon-Plakette (runde Ecke, getönte Füllung, passender Rand).
static func icon_badge_box(color: Color, radius: float = 9.0) -> GlassStyleBox:
	var fill := Color(color.r, color.g, color.b, 0.16)
	var box := make_box(fill, fill, Color(color.r, color.g, color.b, 0.40), radius)
	box.highlight_color = Color(0.0, 0.0, 0.0, 0.0)
	return box


## Kleine Pille für Kosten, Zähler und Status-Chips.
static func chip_box(color: Color = CHIP_NEUTRAL_BORDER, radius: float = 8.0) -> GlassStyleBox:
	var fill := Color(color.r, color.g, color.b, 0.14) if color != CHIP_NEUTRAL_BORDER else CHIP_NEUTRAL_BG
	var border := Color(color.r, color.g, color.b, 0.38) if color != CHIP_NEUTRAL_BORDER else CHIP_NEUTRAL_BORDER
	var box := make_box(fill, fill, border, radius)
	box.highlight_color = Color(0.0, 0.0, 0.0, 0.0)
	return box


## Karte für das Sieg-/Niederlage-Overlay mit farbigem Oberbalken und Schein.
static func end_overlay_box(victory: bool) -> GlassStyleBox:
	var accent := SUCCESS_BRIGHT if victory else DANGER_BRIGHT
	var top := Color(15.0 / 255.0, 28.0 / 255.0, 44.0 / 255.0, 0.98)
	var bottom := Color(7.0 / 255.0, 13.0 / 255.0, 23.0 / 255.0, 0.985)
	var box := make_box(top, bottom, Color(accent.r, accent.g, accent.b, 0.45), 18.0)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.60)
	box.shadow_size = 32.0
	box.shadow_offset = Vector2(0.0, 16.0)
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.08)
	box.accent_top_color = accent
	box.accent_top_width = 3.0
	box.glow_color = Color(accent.r, accent.g, accent.b, 0.12)
	box.glow_size = 16.0
	return box


## Pausenmenü und Handbuch: fast deckende Glasfläche mit kräftigem Schatten.
static func sheet_box() -> GlassStyleBox:
	var box := make_box(GUIDE_PANEL_TOP, GUIDE_PANEL_BOTTOM, Color(124.0 / 255.0, 168.0 / 255.0, 212.0 / 255.0, 0.40), 20.0)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.64)
	box.shadow_size = 34.0
	box.shadow_offset = Vector2(0.0, 18.0)
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.08)
	box.accent_top_color = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.70)
	box.accent_top_width = 2.0
	return box


## Boss-Leisten-Kasten (AT-AT).
static func boss_box() -> GlassStyleBox:
	var box := make_box(Color(10.0 / 255.0, 17.0 / 255.0, 28.0 / 255.0, 0.90), Color(8.0 / 255.0, 14.0 / 255.0, 24.0 / 255.0, 0.92), DOCK_BORDER, 12.0)
	box.shadow_color = DOCK_SHADOW
	box.shadow_size = 14.0
	box.shadow_offset = Vector2(0.0, 6.0)
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.06)
	return box


# --- Sci-Fi-Konsolen-Stile (UI/UX-Overhaul) -----------------------------------

## Hauptpanel des neuen HUDs: dunkles Glas, feine Leuchtränder, abgeschrägte Ecken.
## Standardmaske 1|4 = oben links und unten rechts abgeschrägt.
static func hud_panel_box(accent: Color = HOLO, cut: float = 10.0, mask: int = 5) -> GlassStyleBox:
	var box := make_box(PLATE_TOP, PLATE_BOTTOM, Color(0.62, 0.82, 1.0, 0.24), 0.0, 1.1)
	box.chamfer = cut
	box.chamfer_mask = mask
	box.shadow_color = Color(0.0, 0.015, 0.03, 0.42)
	box.shadow_size = 8.0
	box.shadow_offset = Vector2(0.0, 3.0)
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.035)
	box.scanline_alpha = 0.022
	box.scanline_gap = 6.0
	if accent.a > 0.0:
		box.accent_top_color = Color(accent.r, accent.g, accent.b, 0.92)
		box.accent_top_width = 2.0
	return box


## Eingelassene Kachel für Kennzahlen, Werte und kleine Statusflächen.
static func hud_inset_box(accent: Color = Color(0.0, 0.0, 0.0, 0.0), active: bool = false) -> GlassStyleBox:
	var top := Color(1.0, 1.0, 1.0, 0.032)
	var bottom := top
	var border := Color(0.62, 0.84, 1.0, 0.09)
	if active:
		top = Color(accent.r, accent.g, accent.b, 0.15)
		bottom = Color(accent.r, accent.g, accent.b, 0.07)
		border = Color(accent.r, accent.g, accent.b, 0.46)
	elif accent.a > 0.0:
		border = Color(accent.r, accent.g, accent.b, 0.13)
	var box := make_box(top, bottom, border, 0.0, 1.0)
	box.chamfer = 4.0
	box.chamfer_mask = 5
	box.highlight_color = Color(0.0, 0.0, 0.0, 0.0)
	box.shadow_size = 0.0
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.0)
	if accent.a > 0.0:
		box.accent_left_color = Color(accent.r, accent.g, accent.b, 0.88 if active else 0.55)
		box.accent_left_width = 2.0
	return box


## Aktions- und Segmentknöpfe des neuen HUDs: "primary", "wave", "upgrade", "danger", "ghost", "neutral".
static func holo_button_box(kind: String = "neutral", hover: bool = false, disabled: bool = false, active: bool = false) -> GlassStyleBox:
	var top := Color(0.075, 0.115, 0.16, 0.90)
	var bottom := Color(0.040, 0.066, 0.098, 0.92)
	var border := Color(0.70, 0.84, 1.0, 0.22)
	match kind:
		"primary":
			top = Color("#1a7198") if not hover else Color("#2492c2")
			bottom = Color("#0e4868") if not hover else Color("#146082")
			border = Color("#8fe0ff") if not hover else Color("#d4f4ff")
		"wave":
			top = Color("#1f7a67") if not hover else Color("#28a085")
			bottom = Color("#114a42") if not hover else Color("#176459")
			border = Color("#84ecd0") if not hover else Color("#d0fff0")
		"upgrade":
			top = Color("#1c567e") if not hover else Color("#2874a6")
			bottom = Color("#10344f") if not hover else Color("#184a6d")
			border = Color("#6fcdf5") if not hover else Color("#bdefff")
		"skill":
			top = Color("#8a5f14") if not hover else Color("#b07a1c")
			bottom = Color("#4d340a") if not hover else Color("#6b4a10")
			border = Color("#ffd86b") if not hover else Color("#fff0b8")
		"danger":
			top = Color("#762b34") if not hover else Color("#963943")
			bottom = Color("#42171d") if not hover else Color("#5c2229")
			border = Color("#ff9aa4") if not hover else Color("#ffd0d5")
		"ghost":
			top = Color(1.0, 1.0, 1.0, 0.028) if not hover else Color(ICE.r, ICE.g, ICE.b, 0.12)
			bottom = Color(0.0, 0.0, 0.0, 0.08) if not hover else Color(HOLO.r, HOLO.g, HOLO.b, 0.06)
			border = Color(0.70, 0.84, 1.0, 0.14) if not hover else Color(ICE.r, ICE.g, ICE.b, 0.58)
	if active:
		border = ICE
		top = Color(ICE.r, ICE.g, ICE.b, 0.20)
		bottom = Color(ICE.r, ICE.g, ICE.b, 0.09)
	if disabled:
		top = Color(top.r, top.g, top.b, 0.34)
		bottom = Color(bottom.r, bottom.g, bottom.b, 0.34)
		border = Color(border.r, border.g, border.b, 0.16)
	var box := make_box(top, bottom, border, 0.0, 1.1)
	box.chamfer = 6.0
	box.chamfer_mask = 5
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.05 if kind == "primary" or kind == "wave" else 0.025)
	box.shadow_size = 0.0
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.0)
	if kind == "primary" and not disabled:
		box.accent_left_color = ICE
		box.accent_left_width = 2.0
	if kind == "wave" and not disabled:
		box.accent_left_color = MINT
		box.accent_left_width = 2.0
	return box


## Tempo-Segment im neuen HUD (aktiver Zustand leuchtet zyan).
static func holo_segment_box(active: bool = false, hover: bool = false) -> GlassStyleBox:
	var top := Color(0.06, 0.105, 0.155, 0.85)
	var bottom := top
	var border := Color(0.60, 0.82, 1.0, 0.16)
	if active:
		top = Color(0.11, 0.36, 0.52, 0.95)
		bottom = Color(0.07, 0.24, 0.37, 0.95)
		border = HOLO
	elif hover:
		top = Color(0.10, 0.19, 0.28, 0.92)
		bottom = top
		border = Color(HOLO.r, HOLO.g, HOLO.b, 0.55)
	var box := make_box(top, bottom, border, 0.0, 1.0)
	box.chamfer = 4.0
	box.chamfer_mask = 5
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.03)
	box.shadow_size = 0.0
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.0)
	return box


## Autostart-Schalter: nutzt die bestehenden Randfarben (AUTO_ON_BORDER / SPEED_BORDER).
static func autostart_button_box(on: bool = false, hover: bool = false) -> GlassStyleBox:
	var top := Color(0.06, 0.105, 0.155, 0.85)
	var bottom := top
	var border := SPEED_BORDER
	if on:
		top = Color(0.09, 0.25, 0.20, 0.92)
		bottom = Color(0.06, 0.17, 0.14, 0.92)
		border = AUTO_ON_BORDER
	if hover:
		top = top.lightened(0.08)
		bottom = bottom.lightened(0.06)
		border = HOLO if not on else Color("#8be28b")
	var box := make_box(top, bottom, border, 0.0, 1.0)
	box.chamfer = 4.0
	box.chamfer_mask = 5
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.025)
	box.shadow_size = 0.0
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.0)
	return box


## Geschlossener Rucksack-Tab und geöffneter Zustand.
static func backpack_tab_box(open: bool = false, hover: bool = false) -> GlassStyleBox:
	var top := Color(0.060, 0.095, 0.140, 0.970) if not open else Color(0.115, 0.105, 0.065, 0.975)
	var bottom := Color(0.026, 0.046, 0.074, 0.975) if not open else Color(0.060, 0.060, 0.040, 0.980)
	var border := Color(0.62, 0.82, 1.0, 0.42) if not open else Color(EMBER.r, EMBER.g, EMBER.b, 0.85)
	if hover:
		border = Color(ICE.r, ICE.g, ICE.b, 0.82) if not open else Color("#ffe98f")
	var box := make_box(top, bottom, border, 0.0, 1.25)
	box.chamfer = 8.0
	box.chamfer_mask = 5
	box.shadow_color = Color(0.0, 0.015, 0.03, 0.45)
	box.shadow_size = 6.0
	box.shadow_offset = Vector2(0.0, 3.0)
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.04)
	box.accent_top_color = EMBER if open else Color(0.62, 0.82, 1.0, 0.65)
	box.accent_top_width = 2.0
	return box


## Ausgefahrenes Rucksack-Panel.
static func backpack_drawer_box(active: bool = false) -> GlassStyleBox:
	var box := hud_panel_box(EMBER if active else HOLO, 12.0, 5)
	box.border_color = Color(0.62, 0.82, 1.0, 0.48 if active else 0.34)
	box.border_width = 1.2
	box.shadow_size = 12.0
	box.shadow_offset = Vector2(0.0, 5.0)
	if active:
		box.accent_top_color = EMBER
		box.accent_top_width = 2.0
	return box


## Einheitenkarte im Rucksack: flaches Datenblatt mit linker Typkante.
## Normal, Hover, ausgewählt (Ember-Rand) oder zu teuer.
static func unit_card_box(accent: Color, hover: bool = false, selected: bool = false, insufficient: bool = false) -> GlassStyleBox:
	var top := HUD_CARD_TOP
	var bottom := HUD_CARD_BOTTOM
	var border := Color(accent.r, accent.g, accent.b, 0.38)
	var box := make_box(top, bottom, border, 0.0, 1.1)
	box.chamfer = 6.0
	box.chamfer_mask = 5
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.035)
	box.shadow_color = Color(0.0, 0.01, 0.03, 0.28)
	box.shadow_size = 4.0
	box.shadow_offset = Vector2(0.0, 2.0)
	box.accent_left_color = Color(accent.r, accent.g, accent.b, 0.90)
	box.accent_left_width = 3.0
	if insufficient:
		box.fill_top = Color(top.r * 0.66, top.g * 0.66, top.b * 0.70, 0.96)
		box.fill_bottom = Color(bottom.r * 0.66, bottom.g * 0.66, bottom.b * 0.70, 0.97)
		box.border_color = Color(0.84, 0.64, 0.34, 0.28)
		box.accent_left_color = Color(AMBER.r, AMBER.g, AMBER.b, 0.38)
	elif hover:
		box.fill_top = top.lightened(0.07)
		box.fill_bottom = bottom.lightened(0.05)
		box.border_color = Color(ICE.r, ICE.g, ICE.b, 0.82)
		box.shadow_size = 7.0
	if selected:
		box.fill_top = Color(0.115, 0.130, 0.125, 0.985)
		box.fill_bottom = Color(0.055, 0.068, 0.072, 0.990)
		box.border_color = EMBER
		box.border_width = 1.6
		box.accent_left_color = EMBER
		box.accent_left_width = 4.0
		box.shadow_size = 8.0
		box.shadow_color = Color(0.0, 0.01, 0.03, 0.45)
	return box


## Kennzahlen-Kachel auf dem Sieg-/Niederlagebildschirm.
static func end_stat_box(accent: Color) -> GlassStyleBox:
	var top := Color(accent.r, accent.g, accent.b, 0.10)
	var bottom := Color(accent.r, accent.g, accent.b, 0.035)
	var box := make_box(top, bottom, Color(accent.r, accent.g, accent.b, 0.24), 0.0, 1.0)
	box.chamfer = 5.0
	box.chamfer_mask = 5
	box.highlight_color = Color(0.0, 0.0, 0.0, 0.0)
	box.shadow_size = 0.0
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.0)
	box.accent_left_color = Color(accent.r, accent.g, accent.b, 0.85)
	box.accent_left_width = 2.0
	return box


## Pausenmenü, Guide, Bestätigung und Endbildschirm: dunkle Frostline-Platte
## mit Ember-Kante, Scanlinien und abgeschrägten Ecken.
static func holo_sheet_box(accent: Color = HOLO, cut: float = 18.0) -> GlassStyleBox:
	var box := make_box(PLATE_SOLID_TOP, PLATE_SOLID_BOTTOM, Color(accent.r, accent.g, accent.b, 0.46), 0.0, 1.3)
	box.chamfer = cut
	box.chamfer_mask = 5
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.62)
	box.shadow_size = 26.0
	box.shadow_offset = Vector2(0.0, 12.0)
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.045)
	box.accent_top_color = accent
	box.accent_top_width = 2.0
	box.scanline_alpha = 0.028
	box.scanline_gap = 6.0
	return box


## Boss-Leiste im neuen HUD: schmale dunkle Konsole mit Warnkante.
static func holo_boss_box() -> GlassStyleBox:
	var box := make_box(Color(0.075, 0.055, 0.062, 0.955), Color(0.035, 0.026, 0.034, 0.965), Color(1.0, 0.62, 0.35, 0.52), 0.0, 1.2)
	box.chamfer = 10.0
	box.chamfer_mask = 5
	box.shadow_color = Color(0.0, 0.01, 0.03, 0.5)
	box.shadow_size = 9.0
	box.shadow_offset = Vector2(0.0, 4.0)
	box.highlight_color = Color(1.0, 0.8, 0.6, 0.04)
	box.accent_top_color = Color(1.0, 0.56, 0.28, 0.95)
	box.accent_top_width = 2.0
	box.scanline_alpha = 0.03
	return box


## Menü-/Dialogplatte (Hauptmenü, Kampagne, Einstellungen, Pause).
static func command_panel_box(accent: Color = EMBER, cut: float = 16.0) -> GlassStyleBox:
	var box := make_box(PLATE_TOP, PLATE_BOTTOM, Color(0.62, 0.82, 1.0, 0.26), 0.0, 1.2)
	box.chamfer = cut
	box.chamfer_mask = 5
	box.shadow_color = Color(0.0, 0.012, 0.03, 0.55)
	box.shadow_size = 18.0
	box.shadow_offset = Vector2(0.0, 8.0)
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.04)
	box.accent_top_color = accent
	box.accent_top_width = 2.0
	box.scanline_alpha = 0.028
	box.scanline_gap = 6.0
	return box


## Kompaktes Status-Tag (eckig, abgeschrägt) für Chips und Zustände.
static func tag_box(color: Color, active: bool = true) -> GlassStyleBox:
	var top := Color(color.r, color.g, color.b, 0.20 if active else 0.07)
	var bottom := Color(color.r, color.g, color.b, 0.08 if active else 0.035)
	var border := Color(color.r, color.g, color.b, 0.60 if active else 0.26)
	var box := make_box(top, bottom, border, 0.0, 1.0)
	box.chamfer = 3.0
	box.chamfer_mask = 5
	box.highlight_color = Color(0.0, 0.0, 0.0, 0.0)
	box.shadow_size = 0.0
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.0)
	return box


## Menü- und Dialogknöpfe: scharfe Kanten, Ember-Primäraktion, ruhige Nebenzeilen.
static func command_button_box(kind: String = "neutral", hover: bool = false, disabled: bool = false, active: bool = false) -> GlassStyleBox:
	var top := Color(0.070, 0.110, 0.158, 0.92)
	var bottom := Color(0.036, 0.060, 0.092, 0.94)
	var border := Color(0.62, 0.82, 1.0, 0.22)
	var accent := Color(0.0, 0.0, 0.0, 0.0)
	var accent_w := 0.0
	match kind:
		"signal":
			top = Color("#f6d247") if not hover else Color("#ffe174")
			bottom = Color("#d5a526") if not hover else Color("#e9bb3e")
			border = Color("#fff0b0") if not hover else Color("#fff7d6")
			accent = Color("#fff2c2")
			accent_w = 3.0
		"primary":
			top = Color("#1b7ba6") if not hover else Color("#28a0d2")
			bottom = Color("#0f4b6b") if not hover else Color("#15648c")
			border = Color("#7fdcff") if not hover else Color("#d0f4ff")
			accent = ICE
			accent_w = 2.0
		"wave":
			top = Color("#1f7a67") if not hover else Color("#28a085")
			bottom = Color("#114a42") if not hover else Color("#176459")
			border = Color("#84ecd0") if not hover else Color("#d0fff0")
			accent = MINT
			accent_w = 2.0
		"skill":
			top = Color("#8a5f14") if not hover else Color("#b07a1c")
			bottom = Color("#4d340a") if not hover else Color("#6b4a10")
			border = Color("#ffd86b") if not hover else Color("#fff0b8")
		"danger":
			top = Color("#762b34") if not hover else Color("#963943")
			bottom = Color("#42171d") if not hover else Color("#5c2229")
			border = Color("#ff9aa4") if not hover else Color("#ffd0d5")
		"ghost":
			top = Color(1.0, 1.0, 1.0, 0.050) if not hover else Color(ICE.r, ICE.g, ICE.b, 0.13)
			bottom = Color(0.0, 0.0, 0.0, 0.12) if not hover else Color(ICE.r, ICE.g, ICE.b, 0.06)
			border = Color(0.70, 0.84, 1.0, 0.27) if not hover else Color(ICE.r, ICE.g, ICE.b, 0.66)
		"quiet":
			top = Color(1.0, 1.0, 1.0, 0.0) if not hover else Color(1.0, 1.0, 1.0, 0.055)
			bottom = top
			border = Color(0.0, 0.0, 0.0, 0.0) if not hover else Color(ICE.r, ICE.g, ICE.b, 0.30)
	if active:
		border = ICE
		top = Color(ICE.r, ICE.g, ICE.b, 0.18)
		bottom = Color(ICE.r, ICE.g, ICE.b, 0.08)
	if disabled:
		top = Color(top.r, top.g, top.b, 0.20)
		bottom = Color(bottom.r, bottom.g, bottom.b, 0.20)
		border = Color(border.r, border.g, border.b, 0.12)
		accent = Color(accent.r, accent.g, accent.b, 0.25)
	var box := make_box(top, bottom, border, 0.0, 1.15)
	box.chamfer = 6.0
	box.chamfer_mask = 5
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.12 if kind == "signal" and not disabled else 0.035)
	box.shadow_size = 0.0
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.0)
	if accent.a > 0.0:
		box.accent_left_color = accent
		box.accent_left_width = accent_w
	return box


# --- Hauptmenü: Kommandozentrale (Frostline) ----------------------------------

## Menüplatte der Kommandozentrale: tiefes Nachtblau, Ember-Kante oben, abgeschrägte
## Ecken, weicher Schatten und feine Scanlinien. Etwas satter als Dialogplatten, damit
## sich der Hauptbildschirm klar von den Untermenüs abhebt.
static func menu_console_box(accent: Color = EMBER, cut: float = 16.0) -> GlassStyleBox:
	var box := make_box(Color(0.058, 0.094, 0.146, 0.945), Color(0.016, 0.031, 0.056, 0.972), Color(0.62, 0.82, 1.0, 0.30), 0.0, 1.25)
	box.chamfer = cut
	box.chamfer_mask = 5
	box.shadow_color = Color(0.0, 0.012, 0.03, 0.62)
	box.shadow_size = 28.0
	box.shadow_offset = Vector2(0.0, 13.0)
	box.highlight_color = Color(0.72, 0.86, 1.0, 0.055)
	box.accent_top_color = accent
	box.accent_top_width = 2.5
	box.scanline_alpha = 0.032
	box.scanline_gap = 5.0
	return box


## Primäraktion im Hauptmenü: leuchtende Ember-Plakette mit weichem Schein.
static func menu_cta_box(hover: bool = false) -> GlassStyleBox:
	var top := Color("#ffe071") if hover else Color("#f6d247")
	var bottom := Color("#e6b63a") if hover else Color("#d3a324")
	var border := Color("#fffbe8") if hover else Color("#fff0b0")
	var box := make_box(top, bottom, border, 0.0, 1.4)
	box.chamfer = 8.0
	box.chamfer_mask = 5
	box.highlight_color = Color(1.0, 0.99, 0.90, 0.32)
	box.accent_left_color = Color("#fff7d9")
	box.accent_left_width = 3.0
	box.shadow_color = Color(0.0, 0.012, 0.03, 0.52)
	box.shadow_size = 18.0 if hover else 13.0
	box.shadow_offset = Vector2(0.0, 6.0)
	box.glow_color = Color(EMBER.r, EMBER.g, EMBER.b, 0.34 if hover else 0.20)
	box.glow_size = 16.0 if hover else 11.0
	return box


## Nebenaktion im Hauptmenü: dunkle Frostline-Platte mit linkem Akzentbalken.
## kind: "normal" (Standard) oder "quiet" (zurückhaltend, z. B. Spiel beenden).
static func menu_action_box(kind: String = "normal", hover: bool = false, disabled: bool = false) -> GlassStyleBox:
	var top := Color(0.074, 0.118, 0.172, 0.94)
	var bottom := Color(0.030, 0.052, 0.084, 0.96)
	var border := Color(0.62, 0.82, 1.0, 0.24)
	var accent := Color(ICE.r, ICE.g, ICE.b, 0.55)
	var accent_w := 2.0
	if kind == "quiet":
		top = Color(1.0, 1.0, 1.0, 0.085) if hover else Color(1.0, 1.0, 1.0, 0.035)
		bottom = top
		border = Color(ICE.r, ICE.g, ICE.b, 0.42) if hover else Color(0.62, 0.82, 1.0, 0.10)
		accent = Color(0.0, 0.0, 0.0, 0.0)
		accent_w = 0.0
	elif disabled:
		top = Color(0.045, 0.070, 0.102, 0.72)
		bottom = Color(0.024, 0.040, 0.064, 0.74)
		border = Color(0.62, 0.82, 1.0, 0.10)
		accent = Color(ICE.r, ICE.g, ICE.b, 0.16)
	elif hover:
		top = Color(0.108, 0.168, 0.242, 0.98)
		bottom = Color(0.048, 0.082, 0.130, 0.98)
		border = Color(ICE.r, ICE.g, ICE.b, 0.78)
		accent = ICE
		accent_w = 3.0
	var box := make_box(top, bottom, border, 0.0, 1.15)
	box.chamfer = 8.0
	box.chamfer_mask = 5
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.0 if disabled else 0.05)
	box.shadow_size = 0.0
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.0)
	if accent.a > 0.0:
		box.accent_left_color = accent
		box.accent_left_width = accent_w
	if hover and not disabled and kind != "quiet":
		box.glow_color = Color(ICE.r, ICE.g, ICE.b, 0.15)
		box.glow_size = 10.0
		box.shadow_color = Color(0.0, 0.012, 0.03, 0.45)
		box.shadow_size = 12.0
		box.shadow_offset = Vector2(0.0, 5.0)
	return box


## Icon-Kachel in den Menü-Buttons: dunkle Glasfläche mit Frostlinie, auf der
## Primäraktion eine dunkle Plakette auf leuchtendem Ember-Grund.
static func menu_icon_tile_box(primary: bool = false, quiet: bool = false, disabled: bool = false) -> GlassStyleBox:
	var top := Color(0.62, 0.82, 1.0, 0.10)
	var bottom := Color(0.62, 0.82, 1.0, 0.035)
	var border := Color(0.62, 0.82, 1.0, 0.22)
	if primary:
		top = Color(0.10, 0.078, 0.012, 0.32)
		bottom = Color(0.10, 0.078, 0.012, 0.16)
		border = Color(0.10, 0.078, 0.012, 0.58)
	elif disabled:
		top = Color(0.62, 0.82, 1.0, 0.04)
		bottom = Color(0.62, 0.82, 1.0, 0.015)
		border = Color(0.62, 0.82, 1.0, 0.10)
	elif quiet:
		top = Color(0.0, 0.0, 0.0, 0.0)
		bottom = top
		border = Color(0.0, 0.0, 0.0, 0.0)
	var box := make_box(top, bottom, border, 0.0, 1.0)
	box.chamfer = 6.0
	box.chamfer_mask = 5
	box.highlight_color = Color(0.0, 0.0, 0.0, 0.0)
	box.shadow_size = 0.0
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.0)
	return box


## Missionskarte der Levelauswahl: flaches Datenblatt mit Schwierigkeitskante.
static func roster_card_box(accent: Color, hover: bool = false, disabled: bool = false, completed: bool = false) -> GlassStyleBox:
	var top := Color(0.058, 0.098, 0.145, 0.955)
	var bottom := Color(0.026, 0.050, 0.082, 0.970)
	var border := Color(0.62, 0.82, 1.0, 0.22)
	var rail := accent
	var rail_w := 3.0
	if completed:
		rail = MOSS
		border = Color(MOSS.r, MOSS.g, MOSS.b, 0.36)
	if disabled:
		top = Color(0.035, 0.055, 0.080, 0.92)
		bottom = Color(0.018, 0.032, 0.052, 0.94)
		border = Color(0.62, 0.82, 1.0, 0.10)
		rail = Color(rail.r, rail.g, rail.b, 0.28)
		rail_w = 2.0
	elif hover:
		top = top.lightened(0.05)
		bottom = bottom.lightened(0.04)
		border = Color(ICE.r, ICE.g, ICE.b, 0.72)
		rail_w = 4.0
	var box := make_box(top, bottom, border, 0.0, 1.1)
	box.chamfer = 10.0
	box.chamfer_mask = 5
	box.highlight_color = Color(1.0, 1.0, 1.0, 0.03)
	box.shadow_color = Color(0.0, 0.012, 0.03, 0.0 if disabled else (0.48 if hover else 0.34))
	box.shadow_size = 0.0 if disabled else (11.0 if hover else 6.0)
	box.shadow_offset = Vector2(0.0, 4.0)
	box.scanline_alpha = 0.0 if disabled else 0.02
	box.accent_left_color = rail
	box.accent_left_width = rail_w
	return box


## Seitene Reiterzeile (Einstellungen): aktive Zeile mit Ember-Kante.
static func nav_tab_box(active: bool = false, hover: bool = false) -> GlassStyleBox:
	var top := Color(1.0, 1.0, 1.0, 0.0)
	var bottom := top
	var border := Color(0.0, 0.0, 0.0, 0.0)
	if active:
		top = Color(EMBER.r, EMBER.g, EMBER.b, 0.13)
		bottom = Color(EMBER.r, EMBER.g, EMBER.b, 0.05)
		border = Color(EMBER.r, EMBER.g, EMBER.b, 0.28)
	elif hover:
		top = Color(1.0, 1.0, 1.0, 0.055)
		bottom = top
		border = Color(ICE.r, ICE.g, ICE.b, 0.18)
	var box := make_box(top, bottom, border, 0.0, 1.0)
	box.chamfer = 5.0
	box.chamfer_mask = 5
	box.highlight_color = Color(0.0, 0.0, 0.0, 0.0)
	box.shadow_size = 0.0
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.0)
	if active:
		box.accent_left_color = EMBER
		box.accent_left_width = 3.0
	return box


# --- Texturen (rund gezeichnet) ------------------------------------------------

## Runde Textur (Schalter, Slider-Knopf). Wird gecacht.
static func circle_texture(diameter: int, fill: Color, border: Color, border_width: float = 0.0) -> ImageTexture:
	var key := "%d:%s:%s:%.2f" % [diameter, fill.to_html(), border.to_html(), border_width]
	if _circle_textures.has(key):
		return _circle_textures[key]
	var size := Vector2i(diameter, diameter)
	var image := Image.create(diameter, diameter, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var radius := float(diameter) * 0.5
	var inner := radius - border_width
	for y in diameter:
		for x in diameter:
			var distance := Vector2(float(x) + 0.5 - radius, float(y) + 0.5 - radius).length()
			var alpha := clampf(radius - distance + 0.5, 0.0, 1.0)
			if alpha <= 0.0:
				continue
			var color := fill
			if border_width > 0.0 and distance > inner - 0.5:
				var edge := clampf(distance - inner + 0.5, 0.0, 1.0)
				color = fill.lerp(border, edge)
			color.a *= alpha
			image.set_pixel(x, y, color)
	var texture := ImageTexture.create_from_image(image)
	_circle_textures[key] = texture
	return texture


## Knopf des Schiebereglers (CSS: 16 px, Füllung #eaf6ff, Rand 2 px #58c7ff).
static func grabber_texture(highlight: bool = false) -> ImageTexture:
	var fill := Color("#f4fbff") if highlight else Color("#eaf6ff")
	var border := Color("#9adcff") if highlight else Color("#58c7ff")
	return circle_texture(16, fill, border, 2.0)


# --- Hilfs-Controls ------------------------------------------------------------

## RichTextLabel mit Standard-Schriften des Spiels (BBCode, feste Breite durch Eltern).
static func rich_label(text: String, size: int = 12, color: Color = TEXT_SOFT, line_separation: int = 3) -> RichTextLabel:
	var node := RichTextLabel.new()
	node.bbcode_enabled = true
	node.fit_content = true
	node.scroll_active = false
	node.selection_enabled = false
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.add_theme_font_override("normal_font", body_font(400))
	node.add_theme_font_override("bold_font", body_font(700))
	node.add_theme_font_size_override("normal_font_size", size)
	node.add_theme_font_size_override("bold_font_size", size)
	node.add_theme_color_override("default_color", color)
	node.add_theme_constant_override("line_separation", line_separation)
	node.text = text
	return node


## Setzt einem RichTextLabel eigene Schriftgröße für fett/kursiv.
static func rich_label_sizes(node: RichTextLabel, normal_size: int, bold_size: int) -> void:
	node.add_theme_font_size_override("normal_font_size", normal_size)
	node.add_theme_font_size_override("bold_font_size", bold_size)


# --- Einheitliches Theme (Tooltips, Scrollbars, Standardschrift) ---------------

## Baut einmalig das gemeinsame Theme für HUD, Menüs und Dialoge.
## Enthält Standard-Schrift, gestylte Tooltips, Scrollbars und Popup-Menüs.
static func build_theme() -> Theme:
	if _theme != null:
		return _theme
	var theme := Theme.new()
	theme.default_font = body_font(400)
	theme.default_font_size = 13

	# Tooltips: dunkle Glasfläche mit hellem Rand, gut lesbar.
	var tip_box := padded(make_box(TOOLTIP_BG, TOOLTIP_BG, TOOLTIP_BORDER, 9.0), 11, 7, 11, 8)
	tip_box.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	tip_box.shadow_size = 12.0
	tip_box.shadow_offset = Vector2(0.0, 5.0)
	theme.set_stylebox("panel", "TooltipPanel", tip_box)
	theme.set_color("font_color", "TooltipLabel", TEXT)
	theme.set_color("font_outline_color", "TooltipLabel", Color(0.0, 0.0, 0.0, 0.0))
	theme.set_font("font", "TooltipLabel", body_font(400))
	theme.set_font_size("font_size", "TooltipLabel", 12)
	theme.set_constant("outline_size", "TooltipLabel", 0)
	theme.set_constant("line_spacing", "TooltipLabel", 2)

	# Popup-Menüs (z. B. Auswahlfelder in den Einstellungen).
	var popup_panel := padded(make_box(SELECT_BG, SELECT_BG, Color(124.0 / 255.0, 168.0 / 255.0, 212.0 / 255.0, 0.45), 9.0), 6, 6, 6, 6)
	popup_panel.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	popup_panel.shadow_size = 16.0
	popup_panel.shadow_offset = Vector2(0.0, 7.0)
	theme.set_stylebox("panel", "PopupMenu", popup_panel)
	theme.set_stylebox("hover", "PopupMenu", padded(flat_box(BTN_HOVER_BG, 6.0), 8, 6, 8, 6))
	theme.set_font("font", "PopupMenu", body_font(400))
	theme.set_font_size("font_size", "PopupMenu", 13)
	theme.set_color("font_color", "PopupMenu", TEXT)
	theme.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	theme.set_color("font_disabled_color", "PopupMenu", MENU_DISABLED_TEXT)
	theme.set_constant("v_separation", "PopupMenu", 6)

	# Schlanke Scrollbars für lange Listen (Einstellungen, Handbuch).
	var track := padded(flat_box(Color(1.0, 1.0, 1.0, 0.05), 4.0), 4, 0, 4, 0)
	var grab := padded(make_box(Color(0.56, 0.70, 0.84, 0.42), Color(0.56, 0.70, 0.84, 0.42), Color(0.0, 0.0, 0.0, 0.0), 4.0), 4, 14, 4, 14)
	var grab_hi := padded(make_box(Color(0.62, 0.80, 0.96, 0.72), Color(0.62, 0.80, 0.96, 0.72), Color(0.0, 0.0, 0.0, 0.0), 4.0), 4, 14, 4, 14)
	for bar_type in ["VScrollBar", "HScrollBar"]:
		theme.set_stylebox("scroll", bar_type, track)
		theme.set_stylebox("scroll_focus", bar_type, track)
		theme.set_stylebox("grabber", bar_type, grab)
		theme.set_stylebox("grabber_highlight", bar_type, grab_hi)
		theme.set_stylebox("grabber_pressed", bar_type, grab_hi)
	_theme = theme
	return _theme


# --- Dezente Hover-/Klick-Animation für Buttons -------------------------------

## Gibt einem nativen Button ein kurzes, weiches Skalieren bei Hover und Klick.
## Nur beim Überfahren aktiv, daher keine laufenden Kosten im Spiel.
static func attach_motion(button: BaseButton, hover_scale: float = 1.02, press_scale: float = 0.975) -> void:
	if button == null or button.has_meta("eb_motion"):
		return
	button.set_meta("eb_motion", true)
	button.resized.connect(func() -> void: button.pivot_offset = button.size * 0.5)
	button.mouse_entered.connect(func() -> void:
		if not button.disabled:
			_motion_scale(button, hover_scale, 0.09)
	)
	button.mouse_exited.connect(func() -> void:
		_motion_scale(button, 1.0, 0.11)
	)
	button.button_down.connect(func() -> void:
		if not button.disabled:
			_motion_scale(button, press_scale, 0.05)
	)
	button.button_up.connect(func() -> void:
		var target := hover_scale if (button.is_hovered() and not button.disabled) else 1.0
		_motion_scale(button, target, 0.09)
	)


static func _motion_scale(button: BaseButton, target: float, duration: float) -> void:
	if not button.is_inside_tree():
		return
	button.pivot_offset = button.size * 0.5
	var old: Variant = button.get_meta("eb_motion_tween") if button.has_meta("eb_motion_tween") else null
	if old is Tween and (old as Tween).is_valid():
		(old as Tween).kill()
	var tween := button.create_tween()
	tween.set_ignore_time_scale(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", Vector2.ONE * target, duration)
	button.set_meta("eb_motion_tween", tween)
