class_name GameData
extends RefCounted
## Originalwerte aus "Echo Base – Schlacht von Hoth" (alte config.js).
## Die Zahlen stehen wie im Original in alten Weltpixeln (960 x 640, Kachel 40 px).
## px() rechnet sie in Godot-Meter um: 1 alter Pixel = 0,0375 m, Spielfeld 36 m x 24 m.
## Schlüsselnamen mit Unterstrichen entsprechen den alten camelCase-Namen
## (fire_rate = fireRate, projectile_speed = projectileSpeed, slow_duration = slowDuration,
##  min_range = minRange).

# --- Welt und Umrechnung -----------------------------------------------------
const WIDTH := 960.0
const HEIGHT := 640.0
const TILE := 40.0
const PX := 0.0375
const CENTER_PX := Vector2(480.0, 320.0)
const BOARD_HALF := Vector2(18.0, 12.0)

# --- Kamera (Startwerte des alten Spiels) ------------------------------------
const CAM_PITCH_RAD := 0.7679
const CAM_PITCH_DEG := 44.0
const CAM_YAW_RAD := 0.0
const CAM_ZOOM := 1.0
const CAM_Z_EXAG := 1.65

# --- Startwerte und Wirtschaft ----------------------------------------------
const START_CREDITS := 200
const START_LIVES := 20
const SELL_RATIO := 0.6
const AUTOSTART_DELAY := 2.5
const SPEEDS: Array[int] = [1, 2, 3, 4]
const WAVE_START_BONUS := 10
const WAVE_START_BONUS_PER_WAVE := 2
const WAVE_CLEAR_BONUS := 25
const WAVE_CLEAR_BONUS_PER_WAVE := 5

# --- Basiswerte (keine Ausbau-Stufen mehr; Wachstum nur über den Skill Tree) ---
const ION_BASE_BONUS := 2.0

# --- Freie Platzierung (alte Weltpixel und Godot-Meter) ----------------------
const PLACEMENT_RADIUS_PX := 18.0
const PLACEMENT_PATH_CLEARANCE_PX := 35.0
const PLACEMENT_TOWER_SPACING_PX := 38.0
const PLACEMENT_BASE_CLEARANCE_PX := 52.0
const PLACEMENT_EDGE_MARGIN_PX := 24.0
const PLACEMENT_PICK_RADIUS_PX := 27.0

const PLACE_RADIUS := PLACEMENT_RADIUS_PX * PX
const PATH_CLEARANCE := PLACEMENT_PATH_CLEARANCE_PX * PX
const TOWER_SPACING := PLACEMENT_TOWER_SPACING_PX * PX
const BASE_CLEARANCE := PLACEMENT_BASE_CLEARANCE_PX * PX
const EDGE_MARGIN := PLACEMENT_EDGE_MARGIN_PX * PX
const PICK_RADIUS := PLACEMENT_PICK_RADIUS_PX * PX

# --- Pfad in Kacheln (Reihenfolge wie im Original) --------------------------
const PATH_TILES: Array[Vector2i] = [
	Vector2i(0, 4), Vector2i(8, 4), Vector2i(8, 11), Vector2i(15, 11),
	Vector2i(15, 2), Vector2i(19, 2), Vector2i(19, 13), Vector2i(23, 13),
]

# --- Türme: zwei Klonkrieger (Blaster) und zwei Jedi (Nahkampf, Wurf per Skill) ---
# kind "melee": Nahkampf mit Lichtschwert; den Lichtschwertwurf (bis throw_range mit
# Flächenschaden throw_splash) schaltet der Skill Tree frei (Modifikator unlock_throw).
const TOWER_ORDER: Array[String] = ["clone_trooper", "clone_heavy", "ahsoka", "anakin"]
const TOWERS := {
	"clone_trooper": {
		"name": "Klon-Soldat",
		"cost": 60,
		"range": 130.0,
		"damage": 9.0,
		"fire_rate": 2.2,
		"projectile_speed": 440.0,
		"color": "#3b8cff",
		"desc": "Schnell, günstig, stark gegen Sturmtruppler.",
	},
	"clone_heavy": {
		"name": "Klon-Schwerer",
		"cost": 110,
		"range": 150.0,
		"damage": 8.0,
		"fire_rate": 1.0,
		"projectile_speed": 320.0,
		"slow": 0.55,
		"slow_duration": 2.0,
		"color": "#ff9a2e",
		"desc": "Ionenblaster bremst, stark gegen Fahrzeuge.",
	},
	"ahsoka": {
		"name": "Ahsoka Tano",
		"kind": "melee",
		"cost": 120,
		"range": 78.0,
		"damage": 26.0,
		"fire_rate": 1.7,
		"projectile_speed": 300.0,
		"throw_range": 165.0,
		"throw_splash": 42.0,
		"armor_pierce": 0.6,
		"color": "#4fe3c1",
		"desc": "Nahkampf mit zwei Lichtschwertern. Wurf per Skill Tree.",
	},
	"anakin": {
		"name": "Anakin Skywalker",
		"kind": "melee",
		"cost": 130,
		"range": 84.0,
		"damage": 34.0,
		"fire_rate": 1.25,
		"projectile_speed": 310.0,
		"throw_range": 175.0,
		"throw_splash": 48.0,
		"armor_pierce": 0.6,
		"color": "#4f8cff",
		"desc": "Nahkampf mit blauem Lichtschwert. Wurf per Skill Tree.",
	},
}

# --- Gegner: sechs Typen (drei Originaltypen + drei neue Mechanik-Gegner) ----
# Gameplay-Logik; das visuelle Design je Planet kommt aus EnemyFactionData.
# behavior: "scout" (schnell + Ausweichmanöver), "shield" (Schutzaura + Energieschild),
# "technician" (repariert AT-ST/AT-AT) oder "" (Standard).
const ENEMY_ORDER: Array[String] = ["stormtrooper", "scout", "shield_bearer", "technician", "atSt", "atAt"]
const ENEMIES := {
	"stormtrooper": {
		"name": "Sturmtruppler",
		"hp": 34.0,
		"speed": 46.0,
		"reward": 12,
		"radius": 11.0,
		"armor": 0.0,
		"color": "#f0f0f0",
		"behavior": "",
	},
	"scout": {
		"name": "Schneespäher",
		"hp": 24.0,
		"speed": 76.0,
		"reward": 11,
		"radius": 9.0,
		"armor": 0.0,
		"color": "#cfe4f5",
		"behavior": "scout",
	},
	"shield_bearer": {
		"name": "Schildträger",
		"hp": 95.0,
		"speed": 34.0,
		"reward": 24,
		"radius": 13.0,
		"armor": 2.0,
		"color": "#9fc8e8",
		"behavior": "shield",
	},
	"technician": {
		"name": "Feldtechniker",
		"hp": 58.0,
		"speed": 40.0,
		"reward": 22,
		"radius": 11.0,
		"armor": 1.0,
		"color": "#b8c4d2",
		"behavior": "technician",
	},
	"atSt": {
		"name": "AT-ST",
		"hp": 150.0,
		"speed": 30.0,
		"reward": 35,
		"radius": 17.0,
		"armor": 3.0,
		"color": "#8e959c",
		"behavior": "",
	},
	"atAt": {
		"name": "AT-AT",
		"hp": 3600.0,
		"speed": 15.0,
		"reward": 300,
		"radius": 30.0,
		"armor": 6.0,
		"boss": true,
		"leak": 20,
		"color": "#8e959c",
		"behavior": "",
	},
}

# --- Zehn Wellen: Einführung -> Kombinationen -> Boss (Kampfsystem-Overhaul) ---
# Neuzusammensetzung (Kampfsystem-Overhaul): Sturmtruppler-Anzahlen in mittleren/späten
# Wellen gesenkt, da Schildträger, Techniker und Späher dazukommen; Welle 1 unverändert,
# Welle 10 bleibt der AT-AT-Bosskampf mit Begleitschutz. Einführung: Späher W2,
# Schildträger W4, Techniker W5.
# Phase 2 (mehrere Routen): Jede Gruppe hat "route" (feste Route) oder "routes"
# (reihum verteilt). Anzahlen, Typen, Intervalle und Delays bleiben unverändert.
# Zuordnung: Sturmtruppler teilen sich Hauptweg/Südschneise, Späher kommen über die
# Nordrinne, Schildträger verteilen sich auf mehrere Wege, Techniker und schwere
# Fahrzeuge (AT-ST/AT-AT) folgen dem Hauptweg. Welle 1 führt nur über den Hauptweg.
const WAVES := [
	{
		"label": "Aufklärung",
		"spawn": [{"type": "stormtrooper", "count": 10, "interval": 0.9, "route": "main"}],
	},
	{
		"label": "Vorstoß",
		"spawn": [
			{"type": "stormtrooper", "count": 12, "interval": 0.8, "routes": ["main", "south"]},
			{"type": "scout", "count": 4, "interval": 1.1, "delay": 5.0, "route": "north"},
		],
	},
	{
		"label": "Scout-Fahrzeuge",
		"spawn": [
			{"type": "stormtrooper", "count": 10, "interval": 0.8, "routes": ["main", "south"]},
			{"type": "scout", "count": 6, "interval": 0.9, "delay": 1.5, "route": "north"},
			{"type": "atSt", "count": 1, "interval": 3.0, "delay": 4.5, "route": "main"},
		],
	},
	{
		"label": "Sturmangriff",
		"spawn": [
			{"type": "stormtrooper", "count": 12, "interval": 0.65, "routes": ["main", "south"]},
			{"type": "scout", "count": 5, "interval": 0.8, "delay": 3.0, "route": "north"},
			{"type": "shield_bearer", "count": 2, "interval": 4.5, "delay": 5.0, "routes": ["main", "north"]},
			{"type": "atSt", "count": 2, "interval": 3.5, "delay": 7.0, "route": "main"},
		],
	},
	{
		"label": "Läuferangriff",
		"spawn": [
			{"type": "stormtrooper", "count": 12, "interval": 0.6, "routes": ["main", "south"]},
			{"type": "scout", "count": 5, "interval": 0.8, "delay": 2.0, "route": "north"},
			{"type": "shield_bearer", "count": 2, "interval": 4.5, "delay": 4.0, "routes": ["main", "north", "south"]},
			{"type": "technician", "count": 1, "interval": 1.0, "delay": 7.0, "route": "main"},
			{"type": "atSt", "count": 3, "interval": 3.2, "delay": 6.0, "route": "main"},
		],
	},
	{
		"label": "Zermürbung",
		"spawn": [
			{"type": "stormtrooper", "count": 14, "interval": 0.5, "routes": ["main", "south"]},
			{"type": "scout", "count": 6, "interval": 0.7, "delay": 2.0, "route": "north"},
			{"type": "shield_bearer", "count": 3, "interval": 4.2, "delay": 3.5, "routes": ["main", "north", "south"]},
			{"type": "technician", "count": 2, "interval": 6.0, "delay": 5.0, "route": "main"},
			{"type": "atSt", "count": 3, "interval": 3.0, "delay": 8.0, "route": "main"},
		],
	},
	{
		"label": "Schwere Kolonne",
		"spawn": [
			{"type": "stormtrooper", "count": 16, "interval": 0.5, "routes": ["main", "south"]},
			{"type": "scout", "count": 6, "interval": 0.65, "delay": 2.0, "route": "north"},
			{"type": "shield_bearer", "count": 4, "interval": 4.0, "delay": 3.0, "routes": ["main", "north", "south"]},
			{"type": "technician", "count": 2, "interval": 6.0, "delay": 6.0, "route": "main"},
			{"type": "atSt", "count": 4, "interval": 2.8, "delay": 7.0, "route": "main"},
		],
	},
	{
		"label": "Blitzvorstoß",
		"spawn": [
			{"type": "stormtrooper", "count": 18, "interval": 0.42, "routes": ["main", "south"]},
			{"type": "scout", "count": 10, "interval": 0.5, "delay": 1.5, "route": "north"},
			{"type": "shield_bearer", "count": 4, "interval": 4.0, "delay": 4.0, "routes": ["main", "north", "south"]},
			{"type": "technician", "count": 3, "interval": 5.5, "delay": 6.0, "route": "main"},
			{"type": "atSt", "count": 5, "interval": 2.6, "delay": 7.0, "route": "main"},
		],
	},
	{
		"label": "Letzte Welle vor dem Boss",
		"spawn": [
			{"type": "stormtrooper", "count": 22, "interval": 0.38, "routes": ["main", "south"]},
			{"type": "scout", "count": 10, "interval": 0.5, "delay": 1.5, "route": "north"},
			{"type": "shield_bearer", "count": 5, "interval": 3.8, "delay": 3.0, "routes": ["main", "north", "south"]},
			{"type": "technician", "count": 4, "interval": 5.0, "delay": 4.0, "route": "main"},
			{"type": "atSt", "count": 6, "interval": 2.4, "delay": 10.0, "route": "main"},
		],
	},
	{
		"label": "AT-AT",
		"spawn": [
			{"type": "atAt", "count": 1, "interval": 1.0, "route": "main"},
			{"type": "stormtrooper", "count": 18, "interval": 0.55, "delay": 6.0, "routes": ["main", "south"]},
			{"type": "scout", "count": 6, "interval": 0.7, "delay": 9.0, "route": "north"},
			{"type": "shield_bearer", "count": 2, "interval": 5.0, "delay": 14.0, "routes": ["main", "north"]},
			{"type": "technician", "count": 3, "interval": 5.5, "delay": 8.0, "route": "main"},
			{"type": "atSt", "count": 4, "interval": 3.0, "delay": 11.0, "route": "main"},
		],
	},
]


# --- Umrechnung ---------------------------------------------------------------

## Alte Weltpixel in Godot-Meter.
static func px(value_px: float) -> float:
	return value_px * PX


## Punkt in alten Weltpixeln (0..960, 0..640) als Godot-Bodenpunkt (x, z).
static func world_from_px(point_px: Vector2) -> Vector2:
	return (point_px - CENTER_PX) * PX


## Godot-Bodenpunkt (x, z) zurück in alte Weltpixel.
static func px_from_world(point: Vector2) -> Vector2:
	return point / PX + CENTER_PX


# --- Karte --------------------------------------------------------------------

## Die acht Pfadecken in alten Weltpixeln (Kachelmitten wie im Original).
static func path_corners_px() -> Array[Vector2]:
	var result: Array[Vector2] = []
	for tile in PATH_TILES:
		result.append(Vector2(tile.x * TILE + TILE * 0.5, tile.y * TILE + TILE * 0.5))
	return result


## Die acht Pfadecken als Godot-Bodenpunkte (x, z) in Metern.
static func path_corners_world() -> Array[Vector2]:
	var result: Array[Vector2] = []
	for corner in path_corners_px():
		result.append(world_from_px(corner))
	return result


## Eingang von Echo Base (letzte Pfadecke) als Godot-Bodenpunkt.
static func base_point_world() -> Vector2:
	var corners := path_corners_world()
	return corners[corners.size() - 1]


static func path_length_px() -> float:
	var corners := path_corners_px()
	var total := 0.0
	for i in range(corners.size() - 1):
		total += corners[i].distance_to(corners[i + 1])
	return total


static func path_length_world() -> float:
	return px(path_length_px())


# --- Turmtypen ----------------------------------------------------------------

static func tower_count() -> int:
	return TOWERS.size()


static func enemy_count() -> int:
	return ENEMIES.size()


static func total_waves() -> int:
	return WAVES.size()


static func tower_types() -> Array[String]:
	return TOWER_ORDER.duplicate()


static func enemy_types() -> Array[String]:
	return ENEMY_ORDER.duplicate()


static func is_tower_type(type: String) -> bool:
	return TOWERS.has(type)


static func is_enemy_type(type: String) -> bool:
	return ENEMIES.has(type)


static func tower(type: String) -> Dictionary:
	return TOWERS.get(type, {})


static func enemy(type: String) -> Dictionary:
	return ENEMIES.get(type, {})


## Wellendefinition 1-basiert; leer, wenn die Welle nicht existiert.
static func wave(wave_number: int) -> Dictionary:
	if wave_number < 1 or wave_number > WAVES.size():
		return {}
	return WAVES[wave_number - 1]


static func tower_color(type: String) -> Color:
	var def := tower(type)
	return Color(str(def.get("color", "#ffffff")))


static func enemy_color(type: String) -> Color:
	var def := enemy(type)
	return Color(str(def.get("color", "#ffffff")))


# --- Turmwerte (Basisausführung; Wachstum nur über den Skill Tree) -----------

## Werte der Basisausführung in Godot-Einheiten (Meter, Meter pro Sekunde, Sekunden).
## Es gibt keine Ausbaustufen außerhalb des Skill Trees mehr: jeder Turm startet mit
## diesen Werten, Lichtschwertwurf und Schockwelle kommen ausschließlich aus Skills.
## Schlüssel: level, range, throw_range, throw_splash, damage, fire_rate,
## projectile_speed, min_range, splash, slow, slow_duration, ion_bonus, weapon_kind,
## melee, melee_range, sabre_throw, armor_pierce.
## weapon_kind: "blaster" (Klon-Soldat), "ion" (Klon-Schwerer), "melee" (Jedi ohne
## Wurf) oder "sabre" (Jedi mit Lichtschwertwurf).
static func tower_stats(type: String, _level: int = 1) -> Dictionary:
	if not TOWERS.has(type):
		return {}
	var base: Dictionary = TOWERS[type]
	var stats := {
		"level": 1,
		"range": px(float(base["range"])),
		"damage": float(base["damage"]),
		"fire_rate": float(base["fire_rate"]),
		"projectile_speed": px(float(base["projectile_speed"])),
		"min_range": px(float(base.get("min_range", 0.0))),
		"splash": 0.0,
		"slow": 0.0,
		"slow_duration": 0.0,
		"ion_bonus": 0.0,
		"weapon_kind": "blaster",
		"melee": false,
		"melee_range": 0.0,
		"sabre_throw": false,
		"armor_pierce": 0.0,
	}
	if base.has("splash"):
		stats["splash"] = px(float(base["splash"]))
	if base.has("slow"):
		stats["slow"] = float(base["slow"])
		stats["slow_duration"] = float(base["slow_duration"])
		stats["ion_bonus"] = ION_BASE_BONUS
		stats["weapon_kind"] = "ion"
	if str(base.get("kind", "")) == "melee":
		var melee_range := px(float(base["range"]))
		stats["melee"] = true
		stats["melee_range"] = melee_range
		stats["armor_pierce"] = float(base.get("armor_pierce", 0.0))
		stats["min_range"] = melee_range
		stats["splash"] = 0.0
		stats["weapon_kind"] = "melee"
		stats["range"] = melee_range
		# Wurfweite/-radius für den Skill "Lichtschwertwurf" (Jedi bleiben bis dahin im Nahkampf).
		stats["throw_range"] = px(float(base.get("throw_range", base["range"])))
		stats["throw_splash"] = px(float(base.get("throw_splash", 0.0)))
	return stats


## Verkaufserlös: 60 % der ausgegebenen Credits, abgerundet (Original: SELL_RATIO).
static func sell_refund(spent: int) -> int:
	return int(floor(float(spent) * SELL_RATIO))


# --- Wellen -------------------------------------------------------------------

static func wave_enemy_count(wave_number: int) -> int:
	var definition := wave(wave_number)
	if definition.is_empty():
		return 0
	var total := 0
	for group in definition["spawn"]:
		total += int(group["count"])
	return total


## Startbonus vor Welle 1..10: 10 + 2 je bereits gespielter Welle.
static func wave_start_bonus(wave_number: int) -> int:
	return WAVE_START_BONUS + (maxi(1, wave_number) - 1) * WAVE_START_BONUS_PER_WAVE


## Abschlussbonus nach Welle 1..10: 25 + 5 je Wellennummer.
static func wave_clear_bonus(wave_number: int) -> int:
	return WAVE_CLEAR_BONUS + maxi(1, wave_number) * WAVE_CLEAR_BONUS_PER_WAVE


# --- Gegner -------------------------------------------------------------------

## Lebensmultiplikator: +5 % je Welle, außer beim Boss (AT-AT bleibt bei 3600).
static func enemy_health_multiplier(wave_number: int, boss: bool) -> float:
	if boss:
		return 1.0
	return 1.0 + float(maxi(1, wave_number) - 1) * 0.05


## Werte in Godot-Einheiten. Schlüssel: type, name, hp, speed, reward, radius,
## armor, leak, boss, color. hp enthält bereits die Wellenskalierung (nicht beim Boss).
static func enemy_stats(type: String, wave_number: int = 1) -> Dictionary:
	if not ENEMIES.has(type):
		return {}
	var base: Dictionary = ENEMIES[type]
	var boss: bool = base.get("boss", false)
	return {
		"type": type,
		"name": base["name"],
		"hp": float(round(float(base["hp"]) * enemy_health_multiplier(wave_number, boss))),
		"speed": px(float(base["speed"])),
		"reward": int(base["reward"]),
		"radius": px(float(base["radius"])),
		"armor": float(base["armor"]),
		"leak": int(base.get("leak", 1)),
		"boss": boss,
		"color": base["color"],
		"behavior": str(base.get("behavior", "")),
	}


## Schaden nach Panzerung wie im Original: mindestens 1 Schaden.
static func damage_after_armor(amount: float, armor: float) -> float:
	return maxf(1.0, amount - armor)


# --- Kampfsystem (Original: spiel.js) ----------------------------------------

## Streuung je Blastergeschoss (Original: 0.07 im Bogenmaß).
const BLASTER_SPREAD_STEP := 0.07
## Flughöhe des Artilleriegeschosses am Scheitelpunkt (Original: 62 px).
const ARTILLERY_ARC_HEIGHT_PX := 62.0
## Effektdauer und Farbe der Artillerieexplosion (Original: render.js drawEffect).
const ARTILLERY_FX_DURATION := 0.4
const SCORCH_DURATION := 1.6
const SCORCH_RADIUS_FACTOR := 0.55
const REWARD_TEXT_DURATION := 0.9

## Schaden eines Treffers wie im Original (spiel.js: fireTower + damageEnemy):
## Ionenbonus multipliziert den Schaden, danach zieht die Panzerung ab, mindestens 1.
## ion_bonus = 0 bedeutet: kein Bonus (normale Projektile).
static func hit_damage(base_damage: float, armor: float, ion_bonus: float = 0.0) -> float:
	var raw := base_damage * (ion_bonus if ion_bonus > 0.0 else 1.0)
	return damage_after_armor(raw, armor)


## Explosion beim Tod eines Gegners (Original: boom-Effekt in damageEnemy).
## radius in Metern, color, duration in Sekunden, kind für die Effektwahl.
static func enemy_death_fx(type: String) -> Dictionary:
	match type:
		"atAt":
			return {"kind": "boss", "radius": px(30.0 * 3.0), "color": Color(1.0, 0.702, 0.278), "duration": 0.9}
		"atSt":
			return {"kind": "atst", "radius": px(17.0 * 2.3), "color": Color(1.0, 0.604, 0.235), "duration": 0.38}
		"scout":
			return {"kind": "trooper", "radius": px(9.0 * 2.1), "color": Color(0.72, 0.90, 1.0), "duration": 0.3}
		"shield_bearer":
			return {"kind": "shield", "radius": px(13.0 * 2.5), "color": Color(0.42, 0.80, 1.0), "duration": 0.5}
		"technician":
			return {"kind": "trooper", "radius": px(11.0 * 2.2), "color": Color(1.0, 0.70, 0.32), "duration": 0.36}
		_:
			return {"kind": "trooper", "radius": px(11.0 * 2.3), "color": Color(1.0, 0.604, 0.235), "duration": 0.38}


# --- Neue Gegnermechaniken (Kampfsystem-Overhaul) ------------------------------
# Späher: kurze Ausweichschübe (Tempo-Boost + laterale Ausweichbewegung im Visual,
# der PathFollow3D-Fortschritt bleibt unberührt).
const SCOUT_DODGE_FIRST := 1.1
const SCOUT_DODGE_INTERVAL := 2.6
const SCOUT_DODGE_DURATION := 0.42
const SCOUT_DODGE_BOOST := 1.45
const SCOUT_DODGE_WEAVE_M := 0.30
const SCOUT_DODGE_SOUND_COOLDOWN := 0.6

# Schildträger: Aura reduziert Schaden anderer Gegner; Energieschild des Trägers selbst
# puffert Schaden, bis die Energie leer ist -> Überlast (Aura und Puffer aus), dann Erholung.
const SHIELD_AURA_RADIUS := 2.4          # Meter
const SHIELD_AURA_REDUCTION := 0.35
const SHIELD_ENERGY := 110.0
const SHIELD_OVERLOAD_TIME := 5.5
const SHIELD_ION_DRAIN_MULT := 2.2

# Techniker: repariert mechanische Einheiten in Reichweite mit begrenzter Reserve.
const REPAIR_RADIUS := 3.6               # Meter
const REPAIR_RATE := 16.0                # LP/s
const REPAIR_RESERVE := 220.0            # max. insgesamt reparierte LP je Techniker
const REPAIR_INTERRUPT_TIME := 2.5
const REPAIR_FX_INTERVAL := 0.36

# Boss (AT-AT): Phase 1 Vormarsch (100..66 %), Phase 2 Verteidigungssystem (66..33 %),
# Phase 3 kritischer Zustand (33..0 %), Phase 4 Zerstörung. Schwellen in Prozent der
# maximalen LP; jede Phase wird genau einmal ausgelöst.
const BOSS_PHASE2_RATIO := 0.66
const BOSS_PHASE3_RATIO := 0.33
const BOSS_SHIELD_REDUCTION := 0.45
const BOSS_SHIELD_POOL := 300.0
const BOSS_SHIELD_RECHARGE_POOL := 190.0
const BOSS_SHIELD_DOWN_TIME := 7.5
const BOSS_SHIELD_ION_DRAIN_MULT := 1.6
const BOSS_CRITICAL_SPEED_FACTOR := 0.82

# Status-Timer auf Gegnern (Ionen-Schwäche, Klon- und Klingenmarkierung).
const ION_WEAK_DURATION := 3.0
const ION_MARK_DURATION := 4.0
const SABRE_MARK_DURATION := 4.0


static func enemy_behavior(type: String) -> String:
	return str(enemy(type).get("behavior", ""))


## Mechanische Einheiten (Fahrzeuge): Angriffsziele für Techniker-Reparatur und
## Ionen-Verlangsamung. Späher/Schildträger/Techniker sind Infanterie.
static func is_mechanical(type: String) -> bool:
	return type == "atSt" or type == "atAt"
