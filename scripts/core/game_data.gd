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

# --- Upgrades (maximal 3 Stufen) --------------------------------------------
const MAX_LEVEL := 3
const UPGRADE_DAMAGE_MULT := 1.5
const UPGRADE_FIRE_RATE_MULT := 1.15
const UPGRADE_RANGE_BONUS_PX := 14.0
const UPGRADE_SPLASH_MULT := 1.15
const UPGRADE_SLOW_BONUS := 0.06
const UPGRADE_SLOW_DURATION_BONUS := 0.3
const UPGRADE_ION_BONUS_MULT := 1.5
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

# --- Türme: zwei Klonkrieger (Blaster) und zwei Jedi (Nahkampf, später Wurf) --
# kind "melee": Nahkampf mit Lichtschwert; ab Stufe throw_level wirft der Jedi die
# Klinge auf bis zu throw_range mit Flächenschaden throw_splash.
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
		"upgrades": [
			{"name": "Doppelschütze", "cost": 70},
			{"name": "Veteranen-Trupp", "cost": 120},
		],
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
		"upgrades": [
			{"name": "Ionenwerfer", "cost": 110},
			{"name": "Schwerer Ionenblaster", "cost": 180},
		],
	},
	"ahsoka": {
		"name": "Ahsoka Tano",
		"kind": "melee",
		"cost": 120,
		"range": 78.0,
		"damage": 26.0,
		"fire_rate": 1.7,
		"projectile_speed": 300.0,
		"throw_level": 2,
		"throw_range": 165.0,
		"throw_splash": 42.0,
		"armor_pierce": 0.6,
		"color": "#4fe3c1",
		"desc": "Nahkampf mit zwei Lichtschwertern. Ab Stufe 2 Wurf.",
		"upgrades": [
			{"name": "Lichtschwertwurf", "cost": 140},
			{"name": "Meisterin der Klingen", "cost": 230},
		],
	},
	"anakin": {
		"name": "Anakin Skywalker",
		"kind": "melee",
		"cost": 130,
		"range": 84.0,
		"damage": 34.0,
		"fire_rate": 1.25,
		"projectile_speed": 310.0,
		"throw_level": 2,
		"throw_range": 175.0,
		"throw_splash": 48.0,
		"armor_pierce": 0.6,
		"color": "#4f8cff",
		"desc": "Nahkampf mit blauem Lichtschwert. Ab Stufe 2 Wurf.",
		"upgrades": [
			{"name": "Lichtschwertwurf", "cost": 160},
			{"name": "Auserwählter", "cost": 250},
		],
	},
}

# --- Gegner: genau die drei Typen aus der alten config.js -------------------
const ENEMY_ORDER: Array[String] = ["stormtrooper", "atSt", "atAt"]
const ENEMIES := {
	"stormtrooper": {
		"name": "Sturmtruppler",
		"hp": 34.0,
		"speed": 46.0,
		"reward": 12,
		"radius": 11.0,
		"armor": 0.0,
		"color": "#f0f0f0",
	},
	"atSt": {
		"name": "AT-ST",
		"hp": 150.0,
		"speed": 30.0,
		"reward": 35,
		"radius": 17.0,
		"armor": 3.0,
		"color": "#8e959c",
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
	},
}

# --- Zehn benannte Wellen (Originalreihenfolge und -werte) ------------------
const WAVES := [
	{
		"label": "Aufklärung",
		"spawn": [{"type": "stormtrooper", "count": 10, "interval": 0.9}],
	},
	{
		"label": "Vorstoß",
		"spawn": [{"type": "stormtrooper", "count": 14, "interval": 0.8}],
	},
	{
		"label": "Scout-Fahrzeuge",
		"spawn": [
			{"type": "stormtrooper", "count": 12, "interval": 0.8},
			{"type": "atSt", "count": 1, "interval": 3.0, "delay": 4.0},
		],
	},
	{
		"label": "Sturmangriff",
		"spawn": [
			{"type": "stormtrooper", "count": 16, "interval": 0.65},
			{"type": "atSt", "count": 2, "interval": 3.5, "delay": 5.0},
		],
	},
	{
		"label": "Läuferangriff",
		"spawn": [
			{"type": "stormtrooper", "count": 18, "interval": 0.6},
			{"type": "atSt", "count": 3, "interval": 3.0, "delay": 3.0},
		],
	},
	{
		"label": "Zermürbung",
		"spawn": [
			{"type": "stormtrooper", "count": 22, "interval": 0.5},
			{"type": "atSt", "count": 4, "interval": 2.6, "delay": 4.0},
		],
	},
	{
		"label": "Schwere Kolonne",
		"spawn": [
			{"type": "stormtrooper", "count": 24, "interval": 0.5},
			{"type": "atSt", "count": 5, "interval": 2.5, "delay": 2.0},
		],
	},
	{
		"label": "Blitzvorstoß",
		"spawn": [
			{"type": "stormtrooper", "count": 30, "interval": 0.42},
			{"type": "atSt", "count": 6, "interval": 2.2, "delay": 2.0},
		],
	},
	{
		"label": "Letzte Welle vor dem Boss",
		"spawn": [
			{"type": "stormtrooper", "count": 36, "interval": 0.38},
			{"type": "atSt", "count": 8, "interval": 2.1, "delay": 2.0},
		],
	},
	{
		"label": "AT-AT",
		"spawn": [
			{"type": "atAt", "count": 1, "interval": 1.0},
			{"type": "stormtrooper", "count": 24, "interval": 0.55, "delay": 6.0},
			{"type": "atSt", "count": 4, "interval": 3.0, "delay": 10.0},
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


# --- Turmwerte und Upgrades ---------------------------------------------------

## Anzahl möglicher Upgrades (Stufen 2 und 3), im Original höchstens MAX_LEVEL - 1.
static func tower_max_upgrades(type: String) -> int:
	if not TOWERS.has(type):
		return 0
	var upgrades: Array = TOWERS[type]["upgrades"]
	return mini(MAX_LEVEL - 1, upgrades.size())


static func max_level_for(type: String) -> int:
	return 1 + tower_max_upgrades(type)


## Werte für Stufe 1..3 in Godot-Einheiten (Meter, Meter pro Sekunde, Sekunden).
## Schlüssel: level, range, damage, fire_rate, projectile_speed, min_range,
## splash, slow, slow_duration, ion_bonus, weapon_kind, melee, melee_range,
## sabre_throw, armor_pierce.
## weapon_kind: "blaster" (Klon-Soldat), "ion" (Klon-Schwerer), "melee" (Jedi ohne
## Wurf) oder "sabre" (Jedi mit Lichtschwertwurf).
static func tower_stats(type: String, level: int = 1) -> Dictionary:
	if not TOWERS.has(type):
		return {}
	var base: Dictionary = TOWERS[type]
	var k := clampi(level - 1, 0, tower_max_upgrades(type))
	var stats := {
		"level": k + 1,
		"range": px(float(base["range"]) + UPGRADE_RANGE_BONUS_PX * k),
		"damage": float(base["damage"]) * pow(UPGRADE_DAMAGE_MULT, k),
		"fire_rate": float(base["fire_rate"]) * pow(UPGRADE_FIRE_RATE_MULT, k),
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
		stats["splash"] = px(float(base["splash"]) * pow(UPGRADE_SPLASH_MULT, k))
	if base.has("slow"):
		stats["slow"] = maxf(0.15, float(base["slow"]) - UPGRADE_SLOW_BONUS * k)
		stats["slow_duration"] = float(base["slow_duration"]) + UPGRADE_SLOW_DURATION_BONUS * k
		stats["ion_bonus"] = ION_BASE_BONUS * pow(UPGRADE_ION_BONUS_MULT, k)
		stats["weapon_kind"] = "ion"
	if str(base.get("kind", "")) == "melee":
		var melee_range := px(float(base["range"]))
		var unlock := int(base.get("throw_level", 2))
		stats["melee"] = true
		stats["melee_range"] = melee_range
		stats["armor_pierce"] = float(base.get("armor_pierce", 0.0))
		stats["min_range"] = melee_range
		stats["splash"] = 0.0
		stats["weapon_kind"] = "melee"
		if k + 1 >= unlock:
			stats["sabre_throw"] = true
			stats["weapon_kind"] = "sabre"
			stats["range"] = px(float(base.get("throw_range", base["range"])))
			stats["splash"] = px(float(base.get("throw_splash", 0.0)) * pow(UPGRADE_SPLASH_MULT, k - (unlock - 1)))
		else:
			stats["range"] = melee_range
	return stats


## Nächstes Upgrade für die aktuelle Stufe (1-basiert). Leer bei Maximalstufe.
## Rückgabe: name, cost, next_level. Wie im Original sind höchstens MAX_LEVEL - 1
## Upgrades kaufbar; der dritte Name in der alten config.js bleibt unerreichbar.
static func upgrade_info(type: String, current_level: int) -> Dictionary:
	if not TOWERS.has(type):
		return {}
	var owned := current_level - 1
	if owned < 0 or owned >= tower_max_upgrades(type):
		return {}
	var upgrades: Array = TOWERS[type]["upgrades"]
	var entry: Dictionary = upgrades[owned]
	return {"name": entry["name"], "cost": int(entry["cost"]), "next_level": owned + 2}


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


## Anzahl Blastergeschosse je Schuss: 1 / 2 / 3 auf Stufe 1 / 2 / 3 (Original: fireTower).
static func blaster_shot_count(level: int) -> int:
	if level >= 3:
		return 3
	if level == 2:
		return 2
	return 1


## Explosion beim Tod eines Gegners (Original: boom-Effekt in damageEnemy).
## radius in Metern, color, duration in Sekunden, kind für die Effektwahl.
static func enemy_death_fx(type: String) -> Dictionary:
	match type:
		"atAt":
			return {"kind": "boss", "radius": px(30.0 * 3.0), "color": Color(1.0, 0.702, 0.278), "duration": 0.9}
		"atSt":
			return {"kind": "atst", "radius": px(17.0 * 2.3), "color": Color(1.0, 0.604, 0.235), "duration": 0.38}
		_:
			return {"kind": "trooper", "radius": px(11.0 * 2.3), "color": Color(1.0, 0.604, 0.235), "duration": 0.38}
