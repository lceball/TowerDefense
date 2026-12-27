class_name RouteStyleData
extends RefCounted
## Straßenstile je Route: eigenes Oberflächenprofil (Shader-Farben, Breite),
## eigener Randlinien-/Markierungsstil und eigener Pfostentyp. Jede Route in
## HothLevels verweist über "road_style" auf einen dieser Schlüssel.

const STYLES := {
	"echo_ice": {
		"label": "Glatte Eisstraße",
		"half_width": 0.98,
		"shader": {
			"ice_deep": Color(0.030, 0.120, 0.250), "ice_mid": Color(0.090, 0.270, 0.470),
			"ice_glare": Color(0.420, 0.700, 0.910), "snow_packed": Color(0.760, 0.860, 0.955),
			"snow_bright": Color(0.960, 0.982, 1.000), "snow_amount": 1.0,
		},
		"edge": Color(0.74, 0.88, 0.99), "edge_kind": "solid",
		"mark_kind": "dash", "mark_color": Color(0.84, 0.92, 0.99), "mark_spacing": 2.0, "mark_inset": 0.9,
		"post_kind": "beacon", "post_color": Color(1.0, 0.62, 0.28), "post_spacing": 3.6,
		"bank_top": Color(0.80, 0.86, 0.94), "bank_side": Color(0.62, 0.72, 0.86), "bank_lift": 0.0,
		"ice_chunks": true,
	},
	"canyon_pack": {
		"label": "Schlucht-Schneepiste",
		"half_width": 0.86,
		"shader": {
			"ice_deep": Color(0.210, 0.230, 0.265), "ice_mid": Color(0.370, 0.395, 0.440),
			"ice_glare": Color(0.600, 0.645, 0.705), "snow_packed": Color(0.770, 0.735, 0.670),
			"snow_bright": Color(0.950, 0.930, 0.880), "snow_amount": 1.18,
		},
		"edge": Color(0.90, 0.83, 0.72), "edge_kind": "solid",
		"mark_kind": "chevron", "mark_color": Color(1.0, 0.72, 0.38), "mark_spacing": 3.2, "mark_inset": 1.4,
		"post_kind": "cairn", "post_color": Color(1.0, 0.65, 0.32), "post_spacing": 4.2,
		"bank_top": Color(0.84, 0.82, 0.78), "bank_side": Color(0.62, 0.62, 0.64), "bank_lift": -0.02,
		"ice_chunks": true,
	},
	"plateau_ice": {
		"label": "Hochplateau-Blau Eis",
		"half_width": 0.73,
		"shader": {
			"ice_deep": Color(0.040, 0.150, 0.290), "ice_mid": Color(0.100, 0.340, 0.550),
			"ice_glare": Color(0.480, 0.780, 0.960), "snow_packed": Color(0.800, 0.890, 0.970),
			"snow_bright": Color(0.970, 0.990, 1.000), "snow_amount": 0.78,
		},
		"edge": Color(0.62, 0.88, 1.0), "edge_kind": "dashed",
		"mark_kind": "dash", "mark_color": Color(0.72, 0.92, 1.0), "mark_spacing": 2.6, "mark_inset": 1.0,
		"post_kind": "ice_pylon", "post_color": Color(0.45, 0.82, 1.0), "post_spacing": 4.0,
		"bank_top": Color(0.78, 0.87, 0.96), "bank_side": Color(0.56, 0.71, 0.88), "bank_lift": -0.03,
		"ice_chunks": true,
	},
	"lake_ice": {
		"label": "Seeglas-Eisbahn",
		"half_width": 0.92,
		"shader": {
			"ice_deep": Color(0.020, 0.210, 0.350), "ice_mid": Color(0.060, 0.410, 0.610),
			"ice_glare": Color(0.420, 0.860, 0.980), "snow_packed": Color(0.780, 0.930, 0.980),
			"snow_bright": Color(0.970, 1.000, 1.000), "snow_amount": 0.52,
		},
		"edge": Color(0.92, 0.98, 1.0), "edge_kind": "solid",
		"mark_kind": "tracks", "mark_color": Color(0.82, 0.97, 1.0), "mark_spacing": 3.4, "mark_inset": 1.2,
		"post_kind": "ice_pylon", "post_color": Color(0.72, 0.96, 1.0), "post_spacing": 4.6,
		"bank_top": Color(0.80, 0.91, 0.98), "bank_side": Color(0.60, 0.78, 0.92), "bank_lift": -0.04,
		"ice_chunks": true,
	},
	"shore_snow": {
		"label": "Südufer-Schneespur",
		"half_width": 0.76,
		"shader": {
			"ice_deep": Color(0.200, 0.250, 0.330), "ice_mid": Color(0.360, 0.430, 0.520),
			"ice_glare": Color(0.660, 0.740, 0.830), "snow_packed": Color(0.860, 0.890, 0.930),
			"snow_bright": Color(0.990, 0.990, 1.000), "snow_amount": 1.26,
		},
		"edge": Color(0.98, 0.56, 0.34), "edge_kind": "dashed",
		"mark_kind": "dash", "mark_color": Color(1.0, 0.68, 0.42), "mark_spacing": 2.4, "mark_inset": 1.0,
		"post_kind": "flag", "post_color": Color(1.0, 0.58, 0.36), "post_spacing": 4.2,
		"bank_top": Color(0.88, 0.90, 0.94), "bank_side": Color(0.68, 0.74, 0.84), "bank_lift": 0.01,
		"ice_chunks": false,
	},
	"industrial_steel": {
		"label": "Stahlplatten-Werksstraße",
		"half_width": 0.88,
		"shader": {
			"ice_deep": Color(0.095, 0.125, 0.165), "ice_mid": Color(0.215, 0.265, 0.325),
			"ice_glare": Color(0.420, 0.500, 0.580), "snow_packed": Color(0.660, 0.720, 0.780),
			"snow_bright": Color(0.880, 0.920, 0.950), "snow_amount": 0.42,
		},
		"edge": Color(1.0, 0.76, 0.22), "edge_kind": "hazard",
		"mark_kind": "hazard", "mark_color": Color(1.0, 0.78, 0.25), "mark_spacing": 2.2, "mark_inset": 1.0,
		"post_kind": "bollard", "post_color": Color(1.0, 0.74, 0.24), "post_spacing": 4.0,
		"bank_top": Color(0.76, 0.80, 0.84), "bank_side": Color(0.55, 0.61, 0.68), "bank_lift": -0.07,
		"ice_chunks": false,
	},
	"service_grate": {
		"label": "Wartungsrost-Gasse",
		"half_width": 0.75,
		"shader": {
			"ice_deep": Color(0.070, 0.165, 0.185), "ice_mid": Color(0.160, 0.315, 0.335),
			"ice_glare": Color(0.380, 0.620, 0.620), "snow_packed": Color(0.640, 0.760, 0.760),
			"snow_bright": Color(0.880, 0.950, 0.940), "snow_amount": 0.34,
		},
		"edge": Color(0.36, 0.86, 0.82), "edge_kind": "dashed",
		"mark_kind": "studs", "mark_color": Color(0.52, 0.94, 0.88), "mark_spacing": 1.5, "mark_inset": 0.9,
		"post_kind": "pipe", "post_color": Color(0.36, 0.86, 0.82), "post_spacing": 4.4,
		"bank_top": Color(0.75, 0.82, 0.82), "bank_side": Color(0.54, 0.64, 0.66), "bank_lift": -0.08,
		"ice_chunks": false,
	},
	"container_rust": {
		"label": "Container-Rostpiste",
		"half_width": 0.82,
		"shader": {
			"ice_deep": Color(0.195, 0.140, 0.115), "ice_mid": Color(0.375, 0.270, 0.220),
			"ice_glare": Color(0.620, 0.480, 0.400), "snow_packed": Color(0.720, 0.640, 0.560),
			"snow_bright": Color(0.930, 0.890, 0.840), "snow_amount": 0.74,
		},
		"edge": Color(1.0, 0.56, 0.26), "edge_kind": "hazard",
		"mark_kind": "dash", "mark_color": Color(1.0, 0.62, 0.30), "mark_spacing": 2.8, "mark_inset": 1.0,
		"post_kind": "bollard", "post_color": Color(1.0, 0.52, 0.24), "post_spacing": 4.4,
		"bank_top": Color(0.78, 0.75, 0.72), "bank_side": Color(0.58, 0.54, 0.52), "bank_lift": -0.06,
		"ice_chunks": false,
	},
	"ridge_snow": {
		"label": "Grat-Schneepfad",
		"half_width": 0.84,
		"shader": {
			"ice_deep": Color(0.180, 0.240, 0.340), "ice_mid": Color(0.340, 0.430, 0.540),
			"ice_glare": Color(0.640, 0.740, 0.860), "snow_packed": Color(0.840, 0.890, 0.950),
			"snow_bright": Color(0.980, 0.990, 1.000), "snow_amount": 1.20,
		},
		"edge": Color(0.78, 0.90, 1.0), "edge_kind": "solid",
		"mark_kind": "chevron", "mark_color": Color(0.86, 0.94, 1.0), "mark_spacing": 3.0, "mark_inset": 1.2,
		"post_kind": "cairn", "post_color": Color(1.0, 0.65, 0.32), "post_spacing": 4.2,
		"bank_top": Color(0.82, 0.88, 0.95), "bank_side": Color(0.64, 0.73, 0.86), "bank_lift": 0.0,
		"ice_chunks": true,
	},
	"ridge_ice": {
		"label": "Grat-Eisrinne",
		"half_width": 0.73,
		"shader": {
			"ice_deep": Color(0.030, 0.170, 0.340), "ice_mid": Color(0.080, 0.360, 0.600),
			"ice_glare": Color(0.400, 0.780, 0.980), "snow_packed": Color(0.760, 0.900, 0.980),
			"snow_bright": Color(0.960, 0.990, 1.000), "snow_amount": 0.68,
		},
		"edge": Color(0.56, 0.86, 1.0), "edge_kind": "dashed",
		"mark_kind": "dash", "mark_color": Color(0.62, 0.90, 1.0), "mark_spacing": 2.4, "mark_inset": 1.0,
		"post_kind": "ice_pylon", "post_color": Color(0.50, 0.86, 1.0), "post_spacing": 4.0,
		"bank_top": Color(0.78, 0.88, 0.97), "bank_side": Color(0.58, 0.73, 0.90), "bank_lift": -0.03,
		"ice_chunks": true,
	},
	"ledge_rock": {
		"label": "Windumwehter Gratfels",
		"half_width": 0.71,
		"shader": {
			"ice_deep": Color(0.130, 0.110, 0.150), "ice_mid": Color(0.270, 0.240, 0.320),
			"ice_glare": Color(0.460, 0.430, 0.550), "snow_packed": Color(0.640, 0.620, 0.720),
			"snow_bright": Color(0.860, 0.860, 0.940), "snow_amount": 0.50,
		},
		"edge": Color(0.78, 0.64, 1.0), "edge_kind": "solid",
		"mark_kind": "studs", "mark_color": Color(0.82, 0.70, 1.0), "mark_spacing": 1.5, "mark_inset": 0.9,
		"post_kind": "cairn", "post_color": Color(0.74, 0.58, 1.0), "post_spacing": 4.2,
		"bank_top": Color(0.77, 0.78, 0.86), "bank_side": Color(0.58, 0.59, 0.70), "bank_lift": -0.05,
		"ice_chunks": true,
	},
	"fortress_ice": {
		"label": "Festungs-Eisplattenstraße",
		"half_width": 0.93,
		"shader": {
			"ice_deep": Color(0.050, 0.090, 0.180), "ice_mid": Color(0.140, 0.220, 0.360),
			"ice_glare": Color(0.380, 0.500, 0.680), "snow_packed": Color(0.620, 0.700, 0.820),
			"snow_bright": Color(0.880, 0.930, 0.980), "snow_amount": 0.60,
		},
		"edge": Color(1.0, 0.70, 0.30), "edge_kind": "hazard",
		"mark_kind": "chevron", "mark_color": Color(1.0, 0.74, 0.36), "mark_spacing": 3.0, "mark_inset": 1.2,
		"post_kind": "bollard", "post_color": Color(1.0, 0.68, 0.28), "post_spacing": 4.0,
		"bank_top": Color(0.76, 0.82, 0.90), "bank_side": Color(0.58, 0.66, 0.80), "bank_lift": -0.04,
		"ice_chunks": true,
	},
	"glacier_ice": {
		"label": "Gletscher-Blaueisbahn",
		"half_width": 0.79,
		"shader": {
			"ice_deep": Color(0.030, 0.200, 0.300), "ice_mid": Color(0.080, 0.420, 0.540),
			"ice_glare": Color(0.440, 0.840, 0.920), "snow_packed": Color(0.780, 0.930, 0.960),
			"snow_bright": Color(0.970, 1.000, 1.000), "snow_amount": 0.60,
		},
		"edge": Color(0.72, 0.96, 1.0), "edge_kind": "dashed",
		"mark_kind": "dash", "mark_color": Color(0.74, 0.96, 1.0), "mark_spacing": 2.6, "mark_inset": 1.0,
		"post_kind": "ice_pylon", "post_color": Color(0.46, 0.92, 1.0), "post_spacing": 4.2,
		"bank_top": Color(0.80, 0.92, 0.97), "bank_side": Color(0.60, 0.79, 0.90), "bank_lift": -0.03,
		"ice_chunks": true,
	},
	"snow_basin": {
		"label": "Schneebecken-Tiefschnee",
		"half_width": 0.80,
		"shader": {
			"ice_deep": Color(0.220, 0.220, 0.340), "ice_mid": Color(0.400, 0.420, 0.560),
			"ice_glare": Color(0.680, 0.720, 0.860), "snow_packed": Color(0.860, 0.880, 0.960),
			"snow_bright": Color(0.990, 0.990, 1.000), "snow_amount": 1.30,
		},
		"edge": Color(0.80, 0.68, 1.0), "edge_kind": "solid",
		"mark_kind": "chevron", "mark_color": Color(0.86, 0.78, 1.0), "mark_spacing": 3.0, "mark_inset": 1.2,
		"post_kind": "flag", "post_color": Color(0.74, 0.58, 1.0), "post_spacing": 4.2,
		"bank_top": Color(0.87, 0.89, 0.96), "bank_side": Color(0.68, 0.72, 0.86), "bank_lift": 0.01,
		"ice_chunks": false,
	},
}


static func get_style(key: String) -> Dictionary:
	return STYLES.get(key, STYLES["echo_ice"])


static func style_of_route(route_id: String) -> Dictionary:
	var route: Dictionary = RouteData.get_route(route_id)
	return get_style(str(route.get("road_style", "echo_ice")))


static func style_key_of_route(route_id: String) -> String:
	var route: Dictionary = RouteData.get_route(route_id)
	return str(route.get("road_style", "echo_ice"))


static func road_half_width(route_id: String) -> float:
	return float(style_of_route(route_id).get("half_width", 0.86))
