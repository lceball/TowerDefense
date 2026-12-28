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
## Verbindliche Stilrichtung (Premium Stylized Low-Poly Sci-Fi).
const ART_DIRECTION := "Premium Stylized Low-Poly Sci-Fi"

## Maximale Dreieckszahl je Kategorie (Richtwerte; Details in AGENTS.md).
## Die Budgets hängen von Größe, Rolle und Kameraentfernung ab: kleine Deko bleibt
## bewusst sparsam, spielbare Figuren und Bosse dürfen für Silhouetten und
## Animationen mehr Geometrie tragen, ferne Kulisse bleibt stark vereinfacht.
const POLY_BUDGET := {
	"character": 13000,     # Eine Figur (ohne Plattform): Ahsoka, Anakin, Klon (max. 12.528), Sturmtruppler
	"walker": 15000,        # AT-ST inklusive Gelenken, Beinen und Waffen
	"boss": 22000,          # AT-AT (Boss) inklusive aller Panzerplatten und Gelenke
	"capital_ship": 30000,  # Sternenzerstörer / Venator (Menü-Kulisse)
	"fighter": 5000,        # TIE-Jäger, X-Flügler
	"prop": 2500,           # Felsen, Eisspitzen, Kisten, Leitpfosten
	"deco_small": 120,      # Kleine Deko (Bolzen, Klammern, Tick, Kanal, Splitter)
	"deco_prop": 600,       # Mittlere Props (Kiste, Fass, Boje, Laternenpfosten, Markierung)
	"emplacement": 4000,    # Kleine Anlage/Torhaus/Geschützstellung im Level
	"building": 16000,      # Hauptbasis, große Halle, Festungsturm (Echo Base gemessen 14.204)
	"site_composite": 60000,# Komplette Basisanlage je Level (Summe aller Bauteile)
	"projector": 15000,     # Hologramm-Projektor (Sockel, Pylonen, Ringe, Pods)
	"hologram": 4000,       # Hologramm-Marker, Orbitring, Strahl, Blase (additiv)
	"planet": 1500,         # Eisplanet (1280 Dreiecke), Mond (320)
	"background_prop": 400, # Ferne Asteroiden, Satelliten, Trümmer in der Menü-Kulisse
}

## Materialtypen des projektweiten Low-Poly-Materialsystems. Jeder Typ verweist auf
## ein Preset in SurfaceLibrary; neue Assets wählen ausschließlich aus dieser Liste.
const MATERIAL_TYPES := {
	"structure": {"preset": "structure_lp", "facet_tint": 0.20, "facet_edge": 0.34, "panel_grid": "grob"},
	"metal": {"preset": "metal_lp", "facet_tint": 0.22, "facet_edge": 0.38, "panel_grid": "keins"},
	"wood": {"preset": "wood_lp", "facet_tint": 0.18, "facet_edge": 0.28, "panel_grid": "keins"},
	"snow": {"preset": "snow_lp", "facet_tint": 0.16, "facet_edge": 0.20, "panel_grid": "keins"},
	"ice": {"preset": "ice_lp", "facet_tint": 0.22, "facet_edge": 0.34, "panel_grid": "keins"},
	"rock": {"preset": "rock", "facet_tint": 0.24, "facet_edge": 0.28, "panel_grid": "keins"},
	"holo_metal": {"preset": "holo_metal_lp", "facet_tint": 0.32, "facet_edge": 0.58, "panel_grid": "keins"},
	"hull_sd": {"preset": "hull_sd_lp", "facet_tint": 0.20, "facet_edge": 0.34, "panel_grid": "grob"},
	"hull_venator": {"preset": "hull_venator_lp", "facet_tint": 0.20, "facet_edge": 0.34, "panel_grid": "grob"},
	"hull_stripe": {"preset": "hull_stripe_lp", "facet_tint": 0.18, "facet_edge": 0.30, "panel_grid": "keins"},
	"fighter": {"preset": "fighter_lp", "facet_tint": 0.22, "facet_edge": 0.34, "panel_grid": "keins"},
	"speeder": {"preset": "speeder_lp", "facet_tint": 0.22, "facet_edge": 0.34, "panel_grid": "keins"},
	"armor_clone": {"preset": "clone_armor_lp", "facet_tint": 0.34, "facet_edge": 0.50, "panel_grid": "keins"},
	"armor_trooper": {"preset": "trooper_lp", "facet_tint": 0.34, "facet_edge": 0.50, "panel_grid": "keins"},
	"armor_walker": {"preset": "walker_lp", "facet_tint": 0.20, "facet_edge": 0.42, "panel_grid": "grob"},
	"cloth_jedi": {"preset": "jedi_cloth_lp", "facet_tint": 0.22, "facet_edge": 0.30, "panel_grid": "keins"},
	"skin": {"preset": "jedi_skin_lp", "facet_tint": 0.14, "facet_edge": 0.18, "panel_grid": "keins"},
	"figure_metal": {"preset": "fig_metal_lp", "facet_tint": 0.24, "facet_edge": 0.42, "panel_grid": "keins"},
}

## Flat-Shading-Regeln: Welche Flächen facettiert sind und wie Normalen entstehen.
const FLAT_SHADING_RULES := {
	"method": "SurfaceTool + ArrayMesh mit Per-Face-Normalen (HothGeometry.add_tri/add_quad)",
	"terrain": "Höhenfeld und Gebirgsring mit flacher Normale je Dreieck; keine Glättung",
	"characters": "Jede Rüstungsplatte, Stoffbahn und Helmschale aus eigenen Dreiecken mit flacher Normale",
	"enemies": "Wie Figuren; Panzerplatten und Gelenke als getrennte Facettenkörper",
	"buildings": "Abgeschrägte Quader (44 Dreiecke) und facettierte Zylinder (8–12 Seiten)",
	"deco": "Felsblöcke als versetzte Achtflächner, Felsspitzen als dreistufige Crag-Körper",
	"projector": "Abgeschrägte Trommeln, Prismen und gefaste Ringe; keine glatten Zylinder",
	"planets": "Ikosaeder mit Per-Face-Normalen und Vertexfarben; Marker rotieren starr mit der Oberfläche",
	"shader": "Facettentöne über facet_tint/facet_edge; Körnung < 0,12, kein Bump, keine Fototexturen",
	"smoothing_allowed": ["weiche Leuchtsphären (additive Effekte)", "projektive Strahlen (Shader)", "Rauch-Puffs als Ikosaeder"],
}

## Stilregeln je Asset-Gruppe (verbindlich für alle neuen 3D-Assets).
const STYLE_RULES := {
	"characters": "Klare Silhouette, stilisierte Proportionen, facettierte Rüstungsplatten und Stoffbahnen, wenig Farben (Hoth-Palette + Fraktionsfarbe), Skeleton/Animationen/Bone-Weights unverändert.",
	"enemies": "Eigene Silhouette je Typ (Helm, Schild, Werkzeug, Läuferprofil), polygonale Panzerplatten mit sichtbaren Fugen, Gelenke klar getrennt, Kommandant als eigene Variante.",
	"buildings": "Abgeschrägte Baukörper, gestufte Sockel, sichtbare Strebepfeiler und Lüftungen, Schneekappen auf Oberseiten, wenige große Farbflächen statt Fotodetails.",
	"landscape": "Geometrie trägt den Stil: facettiertes Höhenfeld, unregelmäßige Felsblöcke und Crag-Spitzen, kantige Schneewehen, facettierte Eisdecke, klare Übergänge Schnee/Eis/Fels.",
	"deco": "Gemeinsame Formsprache mit Felsen und Gebäuden; wiederholte Props in geometrischen und farblichen Varianten, keine identischen Klone; kleine Deko sparsam, mittlere Props mit klarer Funktion.",
	"main_menu": "Raumschiffe aus erkennbaren Einzelkomponenten mit Facettenrumpf, groben Panzerplatten und klaren Silhouetten; Jäger, Asteroiden, Monde und Trümmer im selben Malstil, keine glänzenden Standardmodelle.",
	"hologram": "Dunkle seidige Facettenmetalle, abgeschrägte Trommeln und Prismen, additive Leuchtringe und Strahlen; Projektor, Planeten, Marker und Blase teilen dieselbe geometrische Sprache. Planetenrotation und Markerlogik bleiben unangetastet.",
	"materials": "Zentrale Presets in SurfaceLibrary; Metall 0,2–0,6 Metallic und 0,36–0,62 Rauheit; Rüstung/Stoff matt; Eis leicht glänzend; keine Fototexturen, keine starken Normalmaps, keine übermäßigen Transparenzschichten.",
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
