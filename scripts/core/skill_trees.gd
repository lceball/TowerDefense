class_name SkillTrees
extends RefCounted
## Skill-Tree-Regeln für Star Fight (Runde 5 „Konstellation“, 25.12.2026).
##
## Vier Einheiten, je ein Baum mit drei thematischen Zweigen. Jeder Zweig hat zehn
## Knoten und zwei Gabelungen: x2 verzweigt in x3 und x8, x3 verzweigt in die
## Capstones x4 und x6 (jeweils mit Meister x5 bzw. x7; x8→x9→x10 ist der dritte
## Meisterpfad). Jeder mögliche Pfad kostet 9 Punkte (1 + 1 + 2 + 3 + 2); 9 Punkte
## meistern genau einen Pfad. Alle 120 Fähigkeiten haben eine eigene Idee,
## Beschreibung und Wirkung; die alten Ausbau-Upgrades sind als Knoten enthalten.
##
## Keine Zustände: Alle Funktionen sind rein (Daten, XP-Tabellen, Obergrenzen,
## Modifikatoren, Tooltip-Texte).

const MAX_CHARACTER_LEVEL := 10
## Kumulierte XP für Stufe 1..10. Jede neue Stufe ab Stufe 2 gibt genau 1 Skillpunkt.
const XP_THRESHOLDS: Array[int] = [0, 60, 150, 280, 450, 660, 900, 1180, 1500, 1900]
## Höchstens 9 Skillpunkte je Einheit (Stufe 10).
const MAX_SKILL_POINTS := MAX_CHARACTER_LEVEL - 1
## XP je Punkt tatsächlich zugefügten Schadens.
const XP_PER_DAMAGE := 0.10
## Unterstützungs-XP: je wirksamer Verlangsamung (212th) bzw. Markierung (501st).
const SUPPORT_XP_SLOW := 2
const SUPPORT_XP_MARK := 2
## Abschluss-XP je Gegnertyp (zusätzlich zum Schadens-XP).
const KILL_XP := {"stormtrooper": 8, "scout": 5, "shield_bearer": 12, "technician": 10, "atSt": 25, "atAt": 400}
## Kosten für das Zurücksetzen aller Skills (Credits, nur nach Bestätigung).
const RESET_COST := 40
## Zeitspanne in Sekunden, nach der Anakins Wutstapel ohne Angriff verfallen.
const RAMP_DECAY_SECONDS := 3.5
## Suchradius in Metern für durchschlagende Schüsse (501st/212th).
const PIERCE_RADIUS := 1.8
## Finisher (Meisterfähigkeit): Leben unter diesem Anteil löst den Bonusschaden aus.
const EXECUTE_THRESHOLD := 0.35
## Zeitspanne in Sekunden, nach der Anakins Rauschstapel (Kriegsrausch) verfallen.
const FRENZY_DECAY_SECONDS := 4.0

# --- Obergrenzen der Modifikatoren (Balancing) --------------------------------

## Additive Prozent-/Wert-Obergrenzen. Kein Build kann diese Werte überschreiten.
## Die Türme werden auf Basisstufe gebaut (keine Ausbau-Stufen mehr); alle Werte
## wachsen nur über den Skill Tree. 9 Punkte reichen für genau einen Meisterpfad.
const CAPS := {
	"damage_pct": 0.30,
	"fire_rate_pct": 0.20,
	"range_pct": 0.20,
	"splash_pct": 0.50,
	"ion_pct": 0.40,
	"vs_armored_pct": 0.35,
	"vs_boss_pct": 0.45,
	"slow_add": 0.40,
	"mark_bonus": 0.25,
	"splash_slow_add": 0.60,
	"cleave_frac": 0.60,
	"pierce_frac": 0.60,
	"strike_bonus_pct": 0.80,
	"ramp_step_pct": 0.04,
	"ramp_max": 9.0,
	"ramp_per_attack": 2.0,
	"extra_shots": 2.0,
	"cleave_targets": 4.0,
	"pierce_targets": 1.0,
	"cleave_slow_add": 0.25,
	"execute_pct": 0.25,
	"frenzy_step_pct": 0.03,
	"frenzy_max": 5.0,
	"ion_chain_targets": 1.0,
	"ion_chain_frac": 0.30,
	"ion_chain_radius": 2.5,
	"ion_chain_slow_add": 0.25,
	"ion_chain_slow_duration": 1.25,
	"knock_distance": 1.2,
	"splash_knock": 0.8,
	"splash_stun": 0.6,
	"stun_duration": 1.1,
	"aura_damage_pct": 0.12,
	"aura_fire_rate_pct": 0.08,
	"aura_range_pct": 0.08,
	"armor_pierce_add": 1.0,
	"opening_pct": 0.35,
	"vs_slowed_pct": 0.30,
	"nova_radius": 3.5,
	"nova_frac": 0.60,
	"nova_stun": 0.8,
	"unlock_throw": 1.0,
	"ability_power_pct": 0.40,
	"ability_radius_pct": 0.30,
	"ability_cooldown_pct": 0.35,
	"ability_shots": 2.0,
	"synergy_pct": 0.40,
}

## Schlüssel, bei denen der kleinste positive Wert gilt (jeder N-te Angriff).
const MIN_KEYS: Array[String] = ["strike_interval", "stun_interval", "knock_interval", "nova_interval"]

## Kosten der fünf Stufen eines Pfades: Einstieg, Fortschritt, Spezialisierung,
## Capstone, Meister (Summe 9 = alle erreichbaren Punkte einer Einheit).
const BRANCH_COSTS_PER_TIER: Array[int] = [1, 1, 2, 3, 2]
## Kurzname der Stufe eines Knotens (Index = tier - 1).
const TIER_TAGS: Array[String] = ["EINSTIEG", "FORTSCHRITT", "SPEZIALISIERUNG", "CAPSTONE", "MEISTER"]

## Daten: scripts/core/skill_tree_defs.gd (vier Bäume, je drei Zweige mit zehn Knoten
## und zwei Gabelungen; jeder mögliche Pfad kostet 9 Punkte).
const DEFS := preload("res://scripts/core/skill_tree_defs.gd")

# Modifikator-Schlüssel, deren Obergrenze im Tooltip erklärt wird.
const CAP_HINTS := {
	"damage_pct": "Schaden", "fire_rate_pct": "Angriffsgeschwindigkeit", "range_pct": "Reichweite",
	"splash_pct": "Wurfradius", "ion_pct": "Ionenbonus", "vs_armored_pct": "Schaden gegen gepanzerte Gegner",
	"vs_boss_pct": "Schaden gegen Bosse", "slow_add": "Verlangsamung", "mark_bonus": "Markierungsbonus",
	"cleave_frac": "Wirbelschaden", "pierce_frac": "Durchschlagschaden", "strike_bonus_pct": "Spezialangriffsschaden",
	"ramp_max": "Wutstapel", "ramp_per_attack": "Wutstapel je Angriff", "extra_shots": "Zusatzschüsse", "armor_pierce_add": "Rüstungsdurchdringung",
	"execute_pct": "Finisher", "cleave_slow_add": "Wirbel-Bremse", "frenzy_max": "Rauschstapel",
	"ion_chain_targets": "Kettenblitz-Ziele", "ion_chain_frac": "Kettenblitzschaden", "ion_chain_slow_add": "Kettenblitz-Bremse",
	"opening_pct": "Eröffnungsbonus", "vs_slowed_pct": "Jagd auf Gebremste",
	"nova_radius": "Schockwellen-Radius", "nova_frac": "Schockwellen-Schaden",
	"nova_stun": "Schockwellen-Lähmung",
	"ability_power_pct": "Fähigkeitenschaden", "ability_radius_pct": "Fähigkeitsradius",
	"ability_cooldown_pct": "Abklingzeit", "ability_shots": "Fähigkeits-Trefferwellen",
	"synergy_pct": "Synergiebonus",
}

# --- Erfahrung und Level -----------------------------------------------------

## Kumulierte XP für eine Stufe (1..MAX_CHARACTER_LEVEL).
static func xp_for_level(level: int) -> int:
	var l := clampi(level, 1, MAX_CHARACTER_LEVEL)
	return XP_THRESHOLDS[l - 1]


static func max_xp() -> int:
	return XP_THRESHOLDS[XP_THRESHOLDS.size() - 1]


## Stufe zu einer XP-Menge (1..MAX_CHARACTER_LEVEL).
static func level_for_xp(xp: int) -> int:
	var level := 1
	for i in XP_THRESHOLDS.size():
		if xp >= XP_THRESHOLDS[i]:
			level = i + 1
	return level


## XP, die für den Aufstieg von level auf level + 1 benötigt werden (0 auf Maximalstufe).
static func xp_span(level: int) -> int:
	if level >= MAX_CHARACTER_LEVEL:
		return 0
	return XP_THRESHOLDS[level] - XP_THRESHOLDS[level - 1]


## Abschluss-XP für einen Gegnertyp (0 bei unbekanntem Typ).
static func kill_xp(enemy_type: String) -> int:
	return int(KILL_XP.get(enemy_type, 0))


# --- Baum-Abfragen ------------------------------------------------------------

static func tree(tower_type: String) -> Dictionary:
	return DEFS.TREES.get(tower_type, {})


static func has_tree(tower_type: String) -> bool:
	return DEFS.TREES.has(tower_type)


static func branches(tower_type: String) -> Array:
	var t: Dictionary = tree(tower_type)
	return t.get("branches", [])


static func branch(tower_type: String, branch_index: int) -> Dictionary:
	var list := branches(tower_type)
	if branch_index < 0 or branch_index >= list.size():
		return {}
	return list[branch_index]


static func node_ids(tower_type: String) -> Array[String]:
	var ids: Array[String] = []
	for b in branches(tower_type):
		for n in b["nodes"]:
			ids.append(str(n["id"]))
	return ids


## Liefert die Knotendefinition samt Zweig-Informationen (branch_index, branch_id, color).
## Leeres Dictionary, wenn der Knoten nicht existiert.
static func node_info(tower_type: String, node_id: String) -> Dictionary:
	var list := branches(tower_type)
	for bi in list.size():
		var b: Dictionary = list[bi]
		for n in b["nodes"]:
			if str(n["id"]) == node_id:
				var info: Dictionary = (n as Dictionary).duplicate(true)
				info["branch_index"] = bi
				info["branch_id"] = str(b["id"])
				info["branch_name"] = str(b["name"])
				info["branch_color"] = str(b["color"])
				return info
	return {}


static func node(tower_type: String, node_id: String) -> Dictionary:
	return node_info(tower_type, node_id)


static func node_name(tower_type: String, node_id: String) -> String:
	return str(node(tower_type, node_id).get("name", ""))


static func node_cost(tower_type: String, node_id: String) -> int:
	return int(node(tower_type, node_id).get("cost", 0))


## Index eines Zweigs (-1, wenn unbekannt).
static func branch_index_of(tower_type: String, branch_id: String) -> int:
	var list := branches(tower_type)
	for i in list.size():
		if str(list[i]["id"]) == branch_id:
			return i
	return -1


## IDs aller Knoten, die direkt auf node_id folgen (Kinder im Baum; bei einer Gabelung
## sind es zwei). Leer, wenn der Knoten unbekannt ist oder ein Blatt (Meister) ist.
static func children_of(tower_type: String, node_id: String) -> Array[String]:
	var out: Array[String] = []
	if node_id.is_empty():
		return out
	for b in branches(tower_type):
		for n in b["nodes"]:
			if str(n.get("requires", "")) == node_id:
				out.append(str(n["id"]))
	return out


## Wahre Gabelung: Sind mehrere Kinder von req vorhanden und wurde bereits ein anderes
## Kind freigeschaltet, ist dieser Knoten durch die Wahl des anderen Abzweigs gesperrt.
static func exclusive_sibling_owned(tower_type: String, node_id: String, unlocked: Array) -> bool:
	var info := node(tower_type, node_id)
	if info.is_empty():
		return false
	var req := str(info.get("requires", ""))
	if req.is_empty():
		return false
	for sibling in children_of(tower_type, req):
		if sibling != node_id and unlocked.has(sibling):
			return true
	return false


## IDs der Wurzeln eines Zweigs (Knoten ohne Voraussetzung; das sind die Einstiege).
static func branch_roots(tower_type: String, branch_index: int) -> Array[String]:
	var out: Array[String] = []
	var b := branch(tower_type, branch_index)
	if b.is_empty():
		return out
	for n in b["nodes"]:
		if str(n.get("requires", "")).is_empty():
			out.append(str(n["id"]))
	return out


## Längster Pfad (Summe der Stufenkosten) von node_id bis zu einem Blatt.
static func _path_cost(tower_type: String, node_id: String) -> int:
	var info := node(tower_type, node_id)
	if info.is_empty():
		return 0
	var best := 0
	for child in children_of(tower_type, node_id):
		best = maxi(best, _path_cost(tower_type, child))
	return int(info.get("cost", 0)) + best


## Gesamtkosten eines Zweigs: teuerster Pfad von der Wurzel bis zum Meister
## (9 Punkte = alle erreichbaren Punkte einer Einheit).
static func branch_cost(tower_type: String, branch_index: int) -> int:
	var best := 0
	for root_id in branch_roots(tower_type, branch_index):
		best = maxi(best, _path_cost(tower_type, root_id))
	return best


## Punkte, die in einem Zweig investiert wurden.
static func points_in_branch(tower_type: String, unlocked: Array, branch_id: String) -> int:
	var total := 0
	for id in unlocked:
		var info := node(tower_type, str(id))
		if not info.is_empty() and str(info["branch_id"]) == branch_id:
			total += int(info["cost"])
	return total


# --- Modifikatoren ------------------------------------------------------------

## Berechnet die Modifikatoren aus einer Menge freigeschalteter Fähigkeiten.
## Additive Schlüssel werden summiert, Intervall-Schlüssel (strike_interval,
## stun_interval, knock_interval) nehmen den kleinsten positiven Wert, danach
## greifen die Obergrenzen aus CAPS. Nur Werte ungleich 0 stehen im Ergebnis.
static func modifiers_for(tower_type: String, unlocked: Array) -> Dictionary:
	var mods: Dictionary = {}
	if not DEFS.TREES.has(tower_type):
		return mods
	var unlocked_set: Dictionary = {}
	for id in unlocked:
		unlocked_set[str(id)] = true
	for b in branches(tower_type):
		for n in b["nodes"]:
			if not unlocked_set.has(str(n["id"])):
				continue
			var node_mods: Dictionary = n.get("mods", {})
			for key in node_mods:
				var k := str(key)
				var value := float(node_mods[key])
				if k in MIN_KEYS:
					if value > 0.0:
						var existing := float(mods.get(k, 0.0))
						mods[k] = value if existing <= 0.0 else minf(existing, value)
				else:
					mods[k] = float(mods.get(k, 0.0)) + value
	for key in mods.keys():
		if CAPS.has(key):
			mods[key] = minf(float(mods[key]), float(CAPS[key]))
	return mods


## Addiert zwei Modifikator-Sätze (z. B. eigene Skills + erhaltene Auren) mit denselben
## Regeln und Obergrenzen. Wird für die Aura-Boni der unterstützenden Klone genutzt.
static func merge_mods(base: Dictionary, extra: Dictionary) -> Dictionary:
	var out: Dictionary = base.duplicate()
	for key in extra:
		var k := str(key)
		var value := float(extra[key])
		if value == 0.0:
			continue
		if k in MIN_KEYS:
			var existing := float(out.get(k, 0.0))
			out[k] = value if existing <= 0.0 else minf(existing, value)
		else:
			out[k] = float(out.get(k, 0.0)) + value
	for key in out.keys():
		if CAPS.has(key):
			out[key] = minf(float(out[key]), float(CAPS[key]))
	return out


# --- Texte für Tooltip und Anzeige ---------------------------------------------

static func _pct(value: float) -> String:
	var p := value * 100.0
	if absf(p - roundf(p)) < 0.05:
		return "%d %%" % int(roundf(p))
	return "%.1f %%" % p


static func _num(value: float) -> String:
	if absf(value - roundf(value)) < 0.05:
		return str(int(roundf(value)))
	if absf(value * 10.0 - roundf(value * 10.0)) < 0.01:
		return "%.1f" % value
	# Hundertstel nicht auf Zehntel runden (z. B. Betäubungsschuss 0,35 s).
	return "%.2f" % value


## Beschreibt einen einzelnen Modifikator-Wert in Klartext (nur echte Werte).
static func format_mod(key: String, value: float) -> String:
	if value == 0.0:
		return ""
	match key:
		"damage_pct":
			return "Schaden %s" % _signed_pct(value)
		"fire_rate_pct":
			return "Angriffsgeschwindigkeit %s" % _signed_pct(value)
		"range_pct":
			return "Reichweite %s" % _signed_pct(value)
		"splash_pct":
			return "Wurfradius %s" % _signed_pct(value)
		"ion_pct":
			return "Ionenbonus %s" % _signed_pct(value)
		"vs_armored_pct":
			return "Schaden gegen gepanzerte Gegner %s" % _signed_pct(value)
		"vs_boss_pct":
			return "Schaden gegen Bosse %s" % _signed_pct(value)
		"armor_pierce_add":
			return "Rüstungsdurchdringung +%d Prozentpunkte" % int(roundf(value * 100.0))
		"slow_add":
			return "Verlangsamung %d Prozentpunkte stärker" % int(roundf(value * 100.0))
		"slow_duration_add":
			return "Verlangsamung hält %s s länger" % _num(value)
		"strike_interval":
			return "Spezialangriff: jeder %d. Angriff" % int(roundf(value))
		"strike_bonus_pct":
			return "Spezialangriff-Schaden +%d %%" % int(roundf(value * 100.0))
		"stun_interval":
			return "Lähmung: jeder %d. Angriff" % int(roundf(value))
		"stun_duration":
			return "Lähmung %s s (Tempo 5 %%)" % _num(value)
		"knock_interval":
			return "Rückstoß: jeder Angriff" if value <= 1.0 else "Rückstoß: jeder %d. Angriff" % int(roundf(value))
		"knock_distance":
			return "Rückstoß %s m" % _num(value)
		"cleave_targets":
			return "Wirbel-Zusatzziele %d" % int(roundf(value))
		"cleave_frac":
			return "Wirbelschaden +%d %%" % int(roundf(value * 100.0))
		"cleave_radius":
			return "Wirbelradius +%s m" % _num(value)
		"pierce_targets":
			return "Durchschlag: %d weiterer Gegner" % int(roundf(value))
		"pierce_frac":
			return "Durchschlagschaden +%d %%" % int(roundf(value * 100.0))
		"extra_shots":
			return "+%d Schuss je Salve" % int(roundf(value))
		"ramp_step_pct":
			return "Wut je Stapel +%d %%" % int(roundf(value * 100.0))
		"ramp_max":
			return "Max. Wutstapel %d (bis +%d %%)" % [int(roundf(value)), int(roundf(value * float(CAPS["ramp_step_pct"]) * 100.0))]
		"ramp_decay_add":
			return "Wut verfällt %s s später" % _num(value)
		"ramp_per_attack":
			return "Wut: %d Stapel je Angriff" % int(roundf(value))
		"mark_bonus":
			return "Markierung: +%d %% Schaden für alle Türme" % int(roundf(value * 100.0))
		"mark_duration_add":
			return "Markierung hält %s s" % _num(value)
		"mark_slow_add":
			return "Markierte Gegner %d %% langsamer" % int(roundf(value * 100.0))
		"mark_slow_duration":
			return "Markierungs-Bremse %s s" % _num(value)
		"splash_slow_add":
			return "Wurf-Bremse %d %%" % int(roundf(value * 100.0))
		"splash_slow_duration":
			return "Wurf-Bremse %s s" % _num(value)
		"splash_stun":
			return "Wurf-Lähmung %s s" % _num(value)
		"splash_knock":
			return "Wurf-Rückstoß %s m" % _num(value)
		"aura_radius":
			return "Aura-Radius %s m" % _num(value)
		"aura_damage_pct":
			return "Aura: verbündete Türme +%d %% Schaden" % int(roundf(value * 100.0))
		"aura_fire_rate_pct":
			return "Aura: verbündete Türme +%d %% Feuertempo" % int(roundf(value * 100.0))
		"aura_range_pct":
			return "Aura: verbündete Türme +%d %% Reichweite" % int(roundf(value * 100.0))
		"ion_splash_radius":
			return "Ionenentladung Radius %s m" % _num(value)
		"ion_splash_frac":
			return "Ionenentladung +%d %% Schaden" % int(roundf(value * 100.0))
		"ion_splash_slow_add":
			return "Ionenentladung bremst %d %%" % int(roundf(value * 100.0))
		"ion_splash_slow_duration":
			return "Ionenentladung Bremse %s s" % _num(value)
		"splash_on_special_radius":
			return "Schwerer Angriff Radius %s m" % _num(value)
		"splash_on_special_frac":
			return "Schwerer Angriff Flächenschaden +%d %%" % int(roundf(value * 100.0))
		"execute_pct":
			return "Finisher: +%d %% gegen Gegner unter %d %% Leben" % [int(roundf(value * 100.0)), int(roundf(EXECUTE_THRESHOLD * 100.0))]
		"cleave_slow_add":
			return "Wirbel-Bremse %d %%" % int(roundf(value * 100.0))
		"cleave_slow_duration":
			return "Wirbel-Bremse %s s" % _num(value)
		"frenzy_step_pct":
			return "Rausch je Stapel +%d %%" % int(roundf(value * 100.0))
		"frenzy_max":
			return "Rausch: max. %d Stapel (bis +%d %%)" % [int(roundf(value)), int(roundf(value * float(CAPS["frenzy_step_pct"]) * 100.0))]
		"mark_spread_radius":
			return "Kettenfunk Radius %s m" % _num(value)
		"mark_spread_duration":
			return "Kettenfunk %s s" % _num(value)
		"ion_chain_targets":
			return "Kettenblitz: %d weiterer Gegner" % int(roundf(value))
		"ion_chain_frac":
			return "Kettenblitz +%d %% Schaden" % int(roundf(value * 100.0))
		"ion_chain_radius":
			return "Kettenblitz Radius %s m" % _num(value)
		"ion_chain_slow_add":
			return "Kettenblitz bremst %d %%" % int(roundf(value * 100.0))
		"ion_chain_slow_duration":
			return "Kettenblitz Bremse %s s" % _num(value)
		"opening_pct":
			return "Eröffnung: +%d %% gegen Gegner mit vollem Leben" % int(roundf(value * 100.0))
		"vs_slowed_pct":
			return "Jagd: +%d %% gegen gebremste Gegner" % int(roundf(value * 100.0))
		"unlock_throw":
			return "Lichtschwertwurf freigeschaltet"
		"nova_interval":
			return "Schockwelle: jeder %d. Angriff" % int(roundf(value))
		"nova_radius":
			return "Schockwellen-Radius %s m" % _num(value)
		"nova_frac":
			return "Schockwellen-Schaden +%d %%" % int(roundf(value * 100.0))
		"nova_stun":
			return "Schockwellen-Lähmung %s s" % _num(value)
		"ability_power_pct":
			return "Fähigkeitenschaden %s" % _signed_pct(value)
		"ability_radius_pct":
			return "Fähigkeitsradius %s" % _signed_pct(value)
		"ability_cooldown_pct":
			return "Abklingzeit −%d %%" % int(roundf(value * 100.0))
		"ability_shots":
			return "Fähigkeit: +%d Trefferwelle%s" % [int(roundf(value)), "" if int(roundf(value)) == 1 else "n"]
		"synergy_pct":
			return "Synergiebonus %s" % _signed_pct(value)
	return ""


static func _signed_pct(value: float) -> String:
	var p := value * 100.0
	if absf(p - roundf(p)) < 0.05:
		return "+%d %%" % int(roundf(p))
	return "+%.1f %%" % p


## Liste aller gesetzten Modifikatoren als Textzeilen (für "Aktuell"/"Nach Freischaltung").
## keys = optionale Auswahl; ist keys leer, werden alle gesetzten Schlüssel beschrieben.
static func effect_lines(mods: Dictionary, keys: Array = []) -> Array[String]:
	var lines: Array[String] = []
	var wanted: Array = keys
	if wanted.is_empty():
		wanted = mods.keys()
		wanted.sort()
	for key in wanted:
		var k := str(key)
		var value := float(mods.get(k, 0.0))
		if value == 0.0:
			continue
		var text := format_mod(k, value)
		if not text.is_empty():
			lines.append(text)
	return lines


## Obergrenzen-Hinweis für die von einem Knoten berührten Schlüssel (leer, wenn keine).
static func cap_lines_for(mods: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	for key in mods:
		var k := str(key)
		if not CAPS.has(k) or not CAP_HINTS.has(k):
			continue
		var limit := float(CAPS[k])
		var hint := ""
		if k in ["ramp_max", "ramp_per_attack", "extra_shots", "cleave_targets", "pierce_targets", "frenzy_max", "ion_chain_targets", "ability_shots"]:
			hint = "Obergrenze %s: %s" % [str(CAP_HINTS[k]), str(int(roundf(limit)))]
		elif k == "armor_pierce_add":
			hint = "Obergrenze Rüstungsdurchdringung: +%d Prozentpunkte" % int(roundf(limit * 100.0))
		elif k == "ability_cooldown_pct":
			hint = "Obergrenze Abklingzeit: −%d %%" % int(roundf(limit * 100.0))
		elif k == "nova_radius":
			hint = "Obergrenze %s: %s m" % [str(CAP_HINTS[k]), _num(limit)]
		elif k == "nova_stun":
			hint = "Obergrenze %s: %s s" % [str(CAP_HINTS[k]), _num(limit)]
		else:
			hint = "Obergrenze %s: +%d %%" % [str(CAP_HINTS[k]), int(roundf(limit * 100.0))]
		if not lines.has(hint):
			lines.append(hint)
	return lines


## Tooltip-Daten für einen Knoten: alle Pflichtangaben als fertige Textzeilen.
## unlocked = aktuell freigeschaltete Fähigkeiten der Einheit (vor dem Kauf).
static func tooltip_lines(tower_type: String, node_id: String, unlocked: Array) -> Array[String]:
	var info := node(tower_type, node_id)
	var lines: Array[String] = []
	if info.is_empty():
		return lines
	lines.append(str(info["name"]))
	lines.append(str(info.get("desc", "")))
	var cost := int(info["cost"])
	lines.append("Kosten: %d Skillpunkt%s" % [cost, "" if cost == 1 else "e"])
	var req := str(info.get("requires", ""))
	if req.is_empty():
		lines.append("Voraussetzung: keine")
	else:
		var req_name := node_name(tower_type, req)
		lines.append("Voraussetzung: %s (%s)" % [req_name, "erfüllt" if unlocked.has(req) else "fehlt"])
	var node_mods: Dictionary = info.get("mods", {})
	var before := modifiers_for(tower_type, unlocked)
	var after_list: Array = unlocked.duplicate()
	if not after_list.has(node_id):
		after_list.append(node_id)
	var after := modifiers_for(tower_type, after_list)
	var keys: Array = node_mods.keys()
	var before_lines := effect_lines(before, keys)
	var after_lines := effect_lines(after, keys)
	if unlocked.has(node_id):
		lines.append("Status: bereits freigeschaltet")
		lines.append("Aktuell: " + ("; ".join(after_lines) if not after_lines.is_empty() else "keine Wirkung"))
		lines.append("Nach Freischaltung: bereits aktiv")
	else:
		lines.append("Aktuell: " + ("; ".join(before_lines) if not before_lines.is_empty() else "keine Wirkung"))
		lines.append("Nach Freischaltung: " + ("; ".join(after_lines) if not after_lines.is_empty() else "keine Wirkung"))
	var caps := cap_lines_for(node_mods)
	if not caps.is_empty():
		lines.append("Einschränkung: " + "; ".join(caps))
	else:
		lines.append("Einschränkung: keine (Wirkung gilt für alle Angriffe der Einheit)")
	return lines


## Aktive Spezialisierung: Zweig mit den meisten investierten Punkten (bei Gleichstand
## der erste). Leerer String, solange keine Fähigkeit freigeschaltet ist.
static func specialization_for(tower_type: String, unlocked: Array) -> String:
	var best_id := ""
	var best_points := 0
	for b in branches(tower_type):
		var pts := points_in_branch(tower_type, unlocked, str(b["id"]))
		if pts > best_points:
			best_points = pts
			best_id = str(b["id"])
	return best_id


static func branch_display_name(tower_type: String, branch_id: String) -> String:
	for b in branches(tower_type):
		if str(b["id"]) == branch_id:
			return str(b["name"])
	return ""
