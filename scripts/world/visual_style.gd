extends RefCounted
## Zentrales visuelles Designsystem für „Star Fight“ – globaler Stil „Stylized Low-Poly Sci-Fi“;
## die hier definierten Eistöne sind die Planetenspezifische Palette der Eiswelt Hoth.
## Verbindliche Farbpaletten, Material- und Geometrieregeln für alle 3D-Assets, Shader
## und UI-Elemente. Die Werte sind die dokumentierte Referenz; die Shader und
## Materialbibliotheken (SurfaceLibrary, UIStyle, HothGeometry) folgen ihnen.
## Regeln und Qualitätsanforderungen stehen in AGENTS.md.

# --- Eis & Schnee (Hoth-Welt, Eisplanet, Monde) -------------------------------
const ICE_LIGHT := Color(0.86, 0.93, 1.0)
const ICE_MID := Color(0.44, 0.66, 0.90)
const ICE_DEEP := Color(0.06, 0.16, 0.36)
const SNOW_WHITE := Color(0.90, 0.94, 1.0)
const SNOW_SHADOW := Color(0.38, 0.56, 0.86)
const ROAD_ASPHALT := Color(0.20, 0.26, 0.34)

# --- Metalle (Schiffe, Basen, Waffen, Klone) -----------------------------------
const STEEL_LIGHT := Color(0.70, 0.71, 0.75)
const STEEL := Color(0.46, 0.50, 0.58)
const GUNMETAL := Color(0.15, 0.16, 0.19)
const GUNMETAL_LIGHT := Color(0.30, 0.32, 0.36)
const HULL_IMPERIAL := Color(0.66, 0.70, 0.78)
const HULL_REPUBLIC := Color(0.70, 0.71, 0.75)
const ROCK := Color(0.33, 0.37, 0.46)

# --- Rüstungen, Stoffe, Figuren ------------------------------------------------
const ARMOR_WHITE := Color(0.80, 0.83, 0.87)
const SUIT_DARK := Color(0.09, 0.10, 0.13)
const CLONE_BLUE := Color(0.14, 0.34, 0.80)
const CLONE_ORANGE := Color(0.90, 0.44, 0.10)
const JEDI_ROBE := Color(0.17, 0.105, 0.065)
const JEDI_TUNIC := Color(0.24, 0.17, 0.11)
const AHSOKA_SKIN := Color(0.84, 0.46, 0.24)

# --- Energie, Leuchten, Fraktionen ---------------------------------------------
const ENERGY_CYAN := Color(0.36, 0.80, 1.0)
const ENERGY_AMBER := Color(1.0, 0.62, 0.28)
const SABRE_AHSOKA := Color(0.72, 1.0, 0.40)
const SABRE_ANAKIN := Color(0.28, 0.62, 1.0)
const FACTION_RED := Color(0.50, 0.07, 0.07)
const FACTION_GOLD := Color(0.88, 0.76, 0.50)

# --- Benutzeroberfläche (Spiegel der Tokens in UIStyle) ------------------------
const UI_INK := Color("#0b1018")
const UI_TEXT := Color("#e8eef5")
const UI_MUTED := Color("#8fa9c4")
const UI_ACCENT := Color("#f5d142")
const UI_CREDITS := Color("#ffd76a")
const UI_LIVES := Color("#ff9c9c")
const UI_WAVE := Color("#8fd4ff")
const UI_SUCCESS := Color("#8be28b")
const UI_WARNING := Color("#ffb37a")

# --- Geometrie-Regeln ------------------------------------------------------------
## Maximale Dreieckszahl je Kategorie (Richtwerte; Details in AGENTS.md).
const POLY_BUDGET := {
	"character": 9000,      # Eine Figur (ohne Plattform): Ahsoka, Anakin, Klon, Sturmtruppler
	"walker": 12000,        # AT-ST; AT-AT darf bis 20000 Dreiecke haben
	"capital_ship": 30000,  # Sternenzerstörer / Venator (Menü-Kulisse)
	"fighter": 5000,        # TIE-Jäger, X-Flügler
	"prop": 2500,           # Felsen, Eisspitzen, Kisten, Leitpfosten
	"planet": 1500,         # Eisplanet (1280 Dreiecke), Mond (320)
}


## Gesamte Palette als Nachschlagewerk (Name → Farbe) für Tests und Werkzeuge.
static func palette() -> Dictionary:
	return {
		"ice_light": ICE_LIGHT,
		"ice_mid": ICE_MID,
		"ice_deep": ICE_DEEP,
		"snow_white": SNOW_WHITE,
		"snow_shadow": SNOW_SHADOW,
		"road_asphalt": ROAD_ASPHALT,
		"steel_light": STEEL_LIGHT,
		"steel": STEEL,
		"gunmetal": GUNMETAL,
		"gunmetal_light": GUNMETAL_LIGHT,
		"hull_imperial": HULL_IMPERIAL,
		"hull_republic": HULL_REPUBLIC,
		"rock": ROCK,
		"armor_white": ARMOR_WHITE,
		"suit_dark": SUIT_DARK,
		"clone_blue": CLONE_BLUE,
		"clone_orange": CLONE_ORANGE,
		"jedi_robe": JEDI_ROBE,
		"jedi_tunic": JEDI_TUNIC,
		"ahsoka_skin": AHSOKA_SKIN,
		"energy_cyan": ENERGY_CYAN,
		"energy_amber": ENERGY_AMBER,
		"sabre_ahsoka": SABRE_AHSOKA,
		"sabre_anakin": SABRE_ANAKIN,
		"faction_red": FACTION_RED,
		"faction_gold": FACTION_GOLD,
		"ui_ink": UI_INK,
		"ui_text": UI_TEXT,
		"ui_muted": UI_MUTED,
		"ui_accent": UI_ACCENT,
		"ui_credits": UI_CREDITS,
		"ui_lives": UI_LIVES,
		"ui_wave": UI_WAVE,
		"ui_success": UI_SUCCESS,
		"ui_warning": UI_WARNING,
	}


## Prüft eine Farbe gegen die Regel „kühle Eis- und Schneetöne“ (Blau ≥ Rot).
static func is_cool_ice(color: Color) -> bool:
	return color.b >= color.r and color.b > 0.6
