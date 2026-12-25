class_name SurfaceLibrary
extends RefCounted
## Preset-Bibliothek für das prozedurale Detail-Material (hardsurface.gdshader).
## Jede Oberfläche im Spiel bekommt ein auf ihren Werkstoff abgestimmtes Material:
## Turm-Panzerung, Läufer-Panzerung, Sturmtruppler-Rüstung, Beton, Metall, Holz,
## Schnee, Fels, Gletschereis, Schiffsrumpf oder Jägernabe. Die Shader-Parameter
## werden je Aufruf gesetzt; Materialien werden bewusst neu erzeugt, damit jedes
## Objekt eigene Werte (z. B. Trefferblitz) halten kann.

const SHADER := preload("res://shaders/hardsurface.gdshader")
const SHADER_NOFOG := preload("res://shaders/hardsurface_nofog.gdshader")
const SHADER_DOUBLE := preload("res://shaders/hardsurface_double.gdshader")

const PRESETS := {
	# --- Turm-Panzerung: große Platten, abgeplatzte Farbe, Schnee obenauf ------
	"tower": {
		"use_vertex_color": true, "vertex_color_srgb": true, "world_space": false,
		"detail_scale": 1.0, "panel_scale": 2.6, "panel_strength": 0.9, "panel_seed": 0.0,
		"wear": 0.56, "grime": 0.62, "snow_amount": 0.7, "frost": 0.45, "strata": 0.0,
		"roughness_base": 0.50, "roughness_variation": 0.26, "metallic_base": 0.42,
		"metallic_wear": 0.9, "bump_height": 0.011, "ground_grime": 0.6, "grime_height": 0.62,
		"tint_variation": 0.22, "wear_tint": Color(0.36, 0.40, 0.46), "sparkle": 0.35,
	},
	# --- Läufer (AT-AT, AT-ST): viele kleine Paneele, Staub, Frost --------------
	"walker": {
		"use_vertex_color": true, "vertex_color_srgb": true, "world_space": false,
		"detail_scale": 1.0, "panel_scale": 3.3, "panel_strength": 0.72, "panel_seed": 1.0,
		"wear": 0.5, "grime": 0.55, "snow_amount": 0.6, "frost": 0.42, "strata": 0.0,
		"roughness_base": 0.48, "roughness_variation": 0.25, "metallic_base": 0.30,
		"metallic_wear": 0.85, "bump_height": 0.008, "ground_grime": 0.5, "grime_height": 0.55,
		"tint_variation": 0.2, "wear_tint": Color(0.36, 0.40, 0.46), "sparkle": 0.3,
	},
	# --- Sturmtruppler: feine Rüstungsnähte, wenig Schmutz ----------------------
	"trooper": {
		"use_vertex_color": true, "vertex_color_srgb": true, "world_space": false,
		"detail_scale": 1.0, "panel_scale": 5.2, "panel_strength": 0.55, "panel_seed": 2.0,
		"wear": 0.32, "grime": 0.38, "snow_amount": 0.38, "frost": 0.3, "strata": 0.0,
		"roughness_base": 0.44, "roughness_variation": 0.22, "metallic_base": 0.15,
		"metallic_wear": 0.75, "bump_height": 0.0045, "ground_grime": 0.35, "grime_height": 0.4,
		"tint_variation": 0.14, "wear_tint": Color(0.34, 0.38, 0.44), "sparkle": 0.25,
	},
	# --- Klonrüstung: kleine Platten, mattes Plastoid mit Schnee auf den Schultern ---
	"clone_armor": {
		"use_vertex_color": true, "vertex_color_srgb": true, "world_space": false,
		"detail_scale": 1.0, "panel_scale": 5.8, "panel_strength": 0.5, "panel_seed": 4.0,
		"wear": 0.30, "grime": 0.34, "snow_amount": 0.32, "frost": 0.26, "strata": 0.0,
		"roughness_base": 0.42, "roughness_variation": 0.22, "metallic_base": 0.12,
		"metallic_wear": 0.7, "bump_height": 0.004, "ground_grime": 0.3, "grime_height": 0.4,
		"tint_variation": 0.10, "wear_tint": Color(0.36, 0.40, 0.46), "sparkle": 0.2,
	},
	# --- Jedi-Stoff: Gewebe mit feiner Körnung, weich und matt ------------------
	"jedi_cloth": {
		"use_vertex_color": true, "vertex_color_srgb": true, "world_space": false,
		"detail_scale": 1.0, "panel_scale": 0.0, "panel_strength": 0.0, "panel_seed": 0.0,
		"wear": 0.22, "grime": 0.28, "snow_amount": 0.14, "frost": 0.16, "strata": 0.0,
		"roughness_base": 0.90, "roughness_variation": 0.12, "metallic_base": 0.0,
		"metallic_wear": 0.0, "bump_height": 0.006, "ground_grime": 0.22, "grime_height": 0.45,
		"tint_variation": 0.16, "wear_tint": Color(0.50, 0.48, 0.44), "sparkle": 0.1,
		"micro_amount": 0.55,
	},
	# --- Jedi-Haut/Togruta: glatt, leicht schimmernd, wenig Schnee --------------
	"jedi_skin": {
		"use_vertex_color": true, "vertex_color_srgb": true, "world_space": false,
		"detail_scale": 1.0, "panel_scale": 0.0, "panel_strength": 0.0, "panel_seed": 0.0,
		"wear": 0.08, "grime": 0.14, "snow_amount": 0.08, "frost": 0.08, "strata": 0.0,
		"roughness_base": 0.52, "roughness_variation": 0.14, "metallic_base": 0.0,
		"metallic_wear": 0.0, "bump_height": 0.002, "ground_grime": 0.10, "grime_height": 0.4,
		"tint_variation": 0.12, "wear_tint": Color(0.85, 0.62, 0.50), "sparkle": 0.0,
		"micro_amount": 0.35,
	},
	# --- Echo-Base-Beton: Schalungsfugen, Verwitterung, dichter Schnee ---------
	"concrete": {
		"use_vertex_color": false, "world_space": true,
		"detail_scale": 1.0, "panel_scale": 0.85, "panel_strength": 0.6, "panel_seed": 1.0,
		"wear": 0.55, "grime": 0.85, "snow_amount": 0.85, "frost": 0.55, "strata": 0.0,
		"roughness_base": 0.86, "roughness_variation": 0.2, "metallic_base": 0.0,
		"metallic_wear": 0.0, "bump_height": 0.016, "ground_grime": 0.9, "grime_height": 1.15,
		"tint_variation": 0.3, "wear_tint": Color(0.62, 0.68, 0.76), "sparkle": 0.25,
	},
	# --- Metall (Stahlträger, Rohre, Pfosten, Kisten): Platten, Rost, Frost -----
	"base_metal": {
		"use_vertex_color": false, "world_space": true,
		"detail_scale": 1.0, "panel_scale": 2.6, "panel_strength": 0.78, "panel_seed": 0.0,
		"wear": 0.55, "grime": 0.6, "snow_amount": 0.62, "frost": 0.5, "strata": 0.0,
		"roughness_base": 0.46, "roughness_variation": 0.28, "metallic_base": 0.62,
		"metallic_wear": 0.9, "bump_height": 0.008, "ground_grime": 0.5, "grime_height": 0.9,
		"tint_variation": 0.24, "wear_tint": Color(0.42, 0.46, 0.52), "sparkle": 0.3,
	},
	# --- Holz (Kisten): Bretterfugen, Maserung, Schnee --------------------------
	"wood": {
		"use_vertex_color": false, "world_space": true,
		"detail_scale": 1.0, "panel_scale": 4.6, "panel_strength": 0.7, "panel_seed": 3.7,
		"wear": 0.5, "grime": 0.6, "snow_amount": 0.72, "frost": 0.42, "strata": 0.28,
		"roughness_base": 0.82, "roughness_variation": 0.22, "metallic_base": 0.0,
		"metallic_wear": 0.0, "bump_height": 0.009, "ground_grime": 0.65, "grime_height": 0.7,
		"tint_variation": 0.32, "wear_tint": Color(0.66, 0.52, 0.34), "sparkle": 0.2,
	},
	# --- Schnee (Verwehungen, Häufchen): weiche Maserung, Funken ---------------
	"snow": {
		"use_vertex_color": false, "world_space": true,
		"detail_scale": 0.55, "panel_scale": 0.0, "panel_strength": 0.0,
		"wear": 0.0, "grime": 0.04, "snow_amount": 0.0, "frost": 0.03, "strata": 0.0,
		"roughness_base": 0.93, "roughness_variation": 0.10, "metallic_base": 0.0,
		"metallic_wear": 0.0, "bump_height": 0.022, "ground_grime": 0.0, "grime_height": 0.5,
		"tint_variation": 0.025, "wear_tint": Color(0.9, 0.94, 1.0), "sparkle": 0.3, "self_light": 0.06,
		"base_color": Color(0.78, 0.85, 0.94),
	},
	# --- Schneewälle an der Straße (Vertexfarben: helle Krone, blaue Flanke) -----
	"snow_bank": {
		"use_vertex_color": true, "vertex_color_srgb": false, "world_space": true,
		"detail_scale": 0.9, "panel_scale": 0.0, "panel_strength": 0.0,
		"wear": 0.0, "grime": 0.02, "snow_amount": 0.0, "frost": 0.05, "strata": 0.0,
		"roughness_base": 0.9, "roughness_variation": 0.12, "metallic_base": 0.0,
		"metallic_wear": 0.0, "bump_height": 0.024, "ground_grime": 0.0, "grime_height": 0.4,
		"tint_variation": 0.025, "wear_tint": Color(0.9, 0.94, 1.0), "sparkle": 0.4,
	},
	# --- Schneefelsen: Gesteinsschichten, Risse, Schneekappen ------------------
	"rock": {
		"use_vertex_color": true, "vertex_color_srgb": false, "world_space": true,
		"detail_scale": 1.0, "panel_scale": 0.0, "panel_strength": 0.0,
		"wear": 0.28, "grime": 0.34, "snow_amount": 0.95, "frost": 0.5, "strata": 0.5,
		"roughness_base": 0.92, "roughness_variation": 0.24, "metallic_base": 0.0,
		"metallic_wear": 0.0, "bump_height": 0.028, "ground_grime": 0.0, "grime_height": 0.5,
		"tint_variation": 0.24, "wear_tint": Color(0.55, 0.64, 0.76), "sparkle": 0.3,
	},
	# --- Ferner Gebirgsring: grobe Schichten, viel Schnee ----------------------
	"mountain": {
		"use_vertex_color": true, "vertex_color_srgb": false, "world_space": true,
		"detail_scale": 0.13, "panel_scale": 0.0, "panel_strength": 0.0,
		"wear": 0.15, "grime": 0.28, "snow_amount": 0.65, "frost": 0.45, "strata": 0.34,
		"roughness_base": 0.9, "roughness_variation": 0.14, "metallic_base": 0.0,
		"metallic_wear": 0.0, "bump_height": 0.30, "ground_grime": 0.0, "grime_height": 0.5,
		"tint_variation": 0.12, "wear_tint": Color(0.52, 0.62, 0.76), "sparkle": 0.25,
		"micro_amount": 0.06,
	},
	# --- Gletschereis (Eisbrocken am Fahrbahnrand, Eisplatten) ------------------
	"ice_chunk": {
		"use_vertex_color": false, "world_space": true,
		"detail_scale": 1.0, "panel_scale": 0.0, "panel_strength": 0.0,
		"wear": 0.3, "grime": 0.08, "snow_amount": 0.0, "frost": 0.5, "strata": 0.55,
		"roughness_base": 0.16, "roughness_variation": 0.2, "metallic_base": 0.06,
		"metallic_wear": 0.06, "bump_height": 0.014, "ground_grime": 0.0, "grime_height": 0.4,
		"tint_variation": 0.26, "wear_tint": Color(0.82, 0.92, 1.0), "sparkle": 0.8,
	},
	# --- Vereiste Kanten und Markierungen an der Straße -------------------------
	"ice_trim": {
		"use_vertex_color": true, "vertex_color_srgb": false, "world_space": true,
		"detail_scale": 1.0, "panel_scale": 0.0, "panel_strength": 0.0,
		"wear": 0.0, "grime": 0.08, "snow_amount": 0.0, "frost": 0.32, "strata": 0.0,
		"roughness_base": 0.20, "roughness_variation": 0.2, "metallic_base": 0.05,
		"metallic_wear": 0.0, "bump_height": 0.006, "ground_grime": 0.0, "grime_height": 0.4,
		"tint_variation": 0.18, "wear_tint": Color(0.86, 0.94, 1.0), "sparkle": 0.5,
	},
	# --- Leitpfosten (dunkler Pfosten, Stahlring, Warnkappe) --------------------
	"post": {
		"use_vertex_color": true, "vertex_color_srgb": false, "world_space": true,
		"detail_scale": 1.0, "panel_scale": 0.0, "panel_strength": 0.0,
		"wear": 0.5, "grime": 0.55, "snow_amount": 0.75, "frost": 0.5, "strata": 0.0,
		"roughness_base": 0.5, "roughness_variation": 0.25, "metallic_base": 0.3,
		"metallic_wear": 0.9, "bump_height": 0.004, "ground_grime": 0.45, "grime_height": 0.32,
		"tint_variation": 0.22, "wear_tint": Color(0.42, 0.46, 0.52), "sparkle": 0.25,
	},
	# --- Brücke/Rumpf des Sternenzerstörers (Modell-Einheiten, ~0.47 m je Einheit)
	"hull_sd": {
		"use_vertex_color": true, "vertex_color_srgb": false, "world_space": false,
		"detail_scale": 1.0, "panel_scale": 0.070, "panel_strength": 0.64, "panel_seed": 0.0,
		"wear": 0.15, "grime": 0.13, "snow_amount": 0.0, "frost": 0.03, "strata": 0.0,
		"roughness_base": 0.56, "roughness_variation": 0.24, "metallic_base": 0.34,
		"metallic_wear": 0.7, "bump_height": 0.22, "ground_grime": 0.0, "grime_height": 0.5,
		"tint_variation": 0.10, "wear_tint": Color(0.46, 0.50, 0.58), "sparkle": 0.0,
		"base_color": Color(0.66, 0.70, 0.78),
		"micro_amount": 0.65,
	},
	# --- Venator-Rumpf der Republik ---------------------------------------------
	"hull_venator": {
		"use_vertex_color": true, "vertex_color_srgb": false, "world_space": false,
		"detail_scale": 1.0, "panel_scale": 0.090, "panel_strength": 0.58, "panel_seed": 2.0,
		"wear": 0.18, "grime": 0.14, "snow_amount": 0.0, "frost": 0.03, "strata": 0.0,
		"roughness_base": 0.52, "roughness_variation": 0.24, "metallic_base": 0.32,
		"metallic_wear": 0.7, "bump_height": 0.20, "ground_grime": 0.0, "grime_height": 0.5,
		"tint_variation": 0.10, "wear_tint": Color(0.46, 0.46, 0.48), "sparkle": 0.0,
		"base_color": Color(0.70, 0.71, 0.75),
		"micro_amount": 0.65,
	},
	# --- Farbstreifen auf dem Venator -------------------------------------------
	"hull_stripe": {
		"use_vertex_color": true, "vertex_color_srgb": false, "world_space": false,
		"detail_scale": 1.0, "panel_scale": 0.11, "panel_strength": 0.40, "panel_seed": 3.0,
		"wear": 0.20, "grime": 0.16, "snow_amount": 0.0, "frost": 0.02, "strata": 0.0,
		"roughness_base": 0.46, "roughness_variation": 0.22, "metallic_base": 0.24,
		"metallic_wear": 0.6, "bump_height": 0.10, "ground_grime": 0.0, "grime_height": 0.5,
		"tint_variation": 0.08, "wear_tint": Color(0.46, 0.46, 0.48), "sparkle": 0.0,
		"micro_amount": 0.6,
	},
	# --- Jäger (TIE, X-Flügler) --------------------------------------------------
	"fighter": {
		"use_vertex_color": true, "vertex_color_srgb": false, "world_space": false,
		"detail_scale": 1.0, "panel_scale": 0.95, "panel_strength": 0.50, "panel_seed": 1.0,
		"wear": 0.20, "grime": 0.20, "snow_amount": 0.0, "frost": 0.02, "strata": 0.0,
		"roughness_base": 0.42, "roughness_variation": 0.24, "metallic_base": 0.42,
		"metallic_wear": 0.8, "bump_height": 0.020, "ground_grime": 0.0, "grime_height": 0.5,
		"tint_variation": 0.09, "wear_tint": Color(0.44, 0.48, 0.55), "sparkle": 0.0,
		"micro_amount": 0.65,
	},
	# --- Snowspeeder (Einzelteile aus BoxMesh, Weltkoordinaten) ------------------
	"speeder": {
		"use_vertex_color": false, "world_space": true,
		"detail_scale": 1.0, "panel_scale": 2.4, "panel_strength": 0.72, "panel_seed": 0.0,
		"wear": 0.45, "grime": 0.45, "snow_amount": 0.55, "frost": 0.42, "strata": 0.0,
		"roughness_base": 0.48, "roughness_variation": 0.24, "metallic_base": 0.32,
		"metallic_wear": 0.85, "bump_height": 0.008, "ground_grime": 0.0, "grime_height": 0.5,
		"tint_variation": 0.2, "wear_tint": Color(0.38, 0.42, 0.48), "sparkle": 0.2,
	},
	# --- Artilleriegranate (dunkles Metall, kleine Maßstäbe) ---------------------
	"shell": {
		"use_vertex_color": false, "world_space": false,
		"detail_scale": 1.0, "panel_scale": 0.0, "panel_strength": 0.0,
		"wear": 0.45, "grime": 0.4, "snow_amount": 0.0, "frost": 0.0, "strata": 0.0,
		"roughness_base": 0.4, "roughness_variation": 0.24, "metallic_base": 0.6,
		"metallic_wear": 0.9, "bump_height": 0.03, "ground_grime": 0.0, "grime_height": 0.5,
		"tint_variation": 0.22, "wear_tint": Color(0.40, 0.42, 0.46), "sparkle": 0.0,
	},
}


## Aktuelle Detailstufe für neue Materialien ("high" oder "low", gesetzt von Game bei der
## Grafikeinstellung "Oberflächenmuster"). Bestehende Materialien stellt MaterialQuality um.
static var detail_level: String = "high"


## Erzeugt ein neues Detail-Material für ein Preset. overrides überschreibt einzelne
## Shader-Parameter (z. B. base_color, panel_scale oder snow_amount).
static func create(preset: String, overrides: Dictionary = {}, no_fog: bool = false, double_sided: bool = false) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	if double_sided:
		mat.shader = SHADER_DOUBLE
	else:
		mat.shader = SHADER_NOFOG if no_fog else SHADER
	var params: Dictionary = PRESETS.get(preset, {})
	for key in params:
		mat.set_shader_parameter(key, params[key])
	mat.set_shader_parameter("detail", 1.0 if detail_level == "high" else 0.0)
	for key in overrides:
		mat.set_shader_parameter(key, overrides[key])
	return mat


## Kurzform für ein Material mit fester Farbe (ohne Vertexfarben).
static func colored(preset: String, color: Color, overrides: Dictionary = {}, no_fog: bool = false) -> ShaderMaterial:
	var params := overrides.duplicate()
	params["base_color"] = color
	params["use_vertex_color"] = false
	return create(preset, params, no_fog)
