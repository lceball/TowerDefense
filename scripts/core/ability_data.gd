class_name AbilityData
extends RefCounted
## Aktive Spezialfähigkeiten der vier Einheiten (Kampfsystem-Overhaul).
## Reine Daten + Abfragehelfer; die Ausführung liegt in Game/Tower, die Darstellung in
## TowerVisual/CombatFX/CombatFX-Effekten. Skill-Tree-Modifikatoren werden über
## `cooldown_for` / `power_for` / `radius_for` eingerechnet (nie unbegrenzt stapelbar,
## weil jeder Skill-Knoten nur einmal zählt).

const ORDER: Array[String] = ["clone_trooper", "clone_heavy", "ahsoka", "anakin"]

const DEFS := {
	"clone_trooper": {
		"id": "precision_salvo",
		"name": "Präzisionssalve",
		"cooldown": 14.0,
		"radius": 0.0,
		"damage_mult": 1.5,
		"shots": 5,
		"tick_interval": 0.16,
		"armor_pierce": 0.4,
		"speed_mult": 1.45,
		"needs_target": true,
		"sound": "ability_precision_salvo",
		"desc": "Feuert fünf gezielte Hochgeschwindigkeitsschüsse auf das aktuelle Ziel (+50 % Schaden, durchdringt 40 % Panzerung).",
	},
	"clone_heavy": {
		"id": "ion_emp",
		"name": "Ionen-EMP",
		"cooldown": 18.0,
		"radius": 5.0,
		"damage_mult": 2.0,
		"ion_bonus": 1.5,
		"ticks": 1,
		"tick_interval": 0.0,
		"mech_slow": 0.40,
		"mech_slow_duration": 3.0,
		"interrupt": 3.0,
		"shield_drain": 70.0,
		"boss_shield_drain": 130.0,
		"sound": "ability_ion_emp",
		"desc": "Ionenimpuls im Umkreis: Ionenschaden, bremst Fahrzeuge, unterbricht Reparaturen und belastet Schilde schwer.",
	},
	"ahsoka": {
		"id": "sabre_whirl",
		"name": "Doppelklingenwirbel",
		"cooldown": 16.0,
		"radius": 4.4,
		"damage_mult": 1.0,
		"ticks": 3,
		"tick_interval": 0.15,
		"tick_mults": [0.8, 1.0, 1.2],
		"armor_pierce": 0.6,
		"sound": "ability_whirl",
		"desc": "Wirbelt mit beiden Lichtschwertern: drei schnelle Treffer rundherum, die 60 % der Panzerung durchdringen.",
	},
	"anakin": {
		"id": "force_push",
		"name": "Machtstoß",
		"cooldown": 17.0,
		"radius": 5.0,
		"damage_mult": 1.7,
		"armor_pierce": 0.3,
		"slow": 0.50,
		"slow_duration": 2.0,
		"interrupt": 3.0,
		"push_bonus": 0.25,
		"push_slow_bonus": 0.35,
		"push_slow_duration": 2.6,
		"sound": "ability_force_push",
		"desc": "Druckwelle im Umkreis: Schaden, kurzer Halt für Reparaturen und Ausweichmanöver, verlangsamt die Gegner.",
	},
}


static func has_ability(type: String) -> bool:
	return DEFS.has(type)


static func def(type: String) -> Dictionary:
	return DEFS.get(type, {})


static func ability_name(type: String) -> String:
	return str(def(type).get("name", ""))


static func ability_desc(type: String) -> String:
	return str(def(type).get("desc", ""))


## Abklingzeit in Sekunden inklusive Skill-Modifikator (ability_cooldown_mult < 1 = schneller).
static func cooldown_for(type: String, modifiers: Dictionary = {}) -> float:
	var base := float(def(type).get("cooldown", 0.0))
	var mult := float(modifiers.get("ability_cooldown_mult", 1.0))
	return maxf(1.0, base * clampf(mult, 0.45, 1.0))


## Schadensfaktor der Fähigkeit inklusive Skill-Modifikator (ability_power_mult).
static func power_for(type: String, modifiers: Dictionary = {}) -> float:
	var base := float(def(type).get("damage_mult", 1.0))
	return base * clampf(float(modifiers.get("ability_power_mult", 1.0)), 0.5, 2.2)


## Wirkradius in Metern inklusive Skill-Modifikator (ability_radius_mult).
static func radius_for(type: String, modifiers: Dictionary = {}) -> float:
	var base := float(def(type).get("radius", 0.0))
	return base * clampf(float(modifiers.get("ability_radius_mult", 1.0)), 0.5, 1.8)


static func tick_count(type: String) -> int:
	return maxi(1, int(def(type).get("ticks", def(type).get("shots", 1))))


## Beschreibung für das Trupp-Panel (Name, Kurztext, Abklingzeit).
static func panel_text(type: String, modifiers: Dictionary = {}, ready: bool = true, cooldown_left: float = 0.0) -> String:
	if not has_ability(type):
		return ""
	var state := "Bereit" if ready else ("%.1f s" % cooldown_left)
	return "Fähigkeit: %s · %s" % [ability_name(type), state]
