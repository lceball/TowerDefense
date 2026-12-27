class_name SynergyData
extends RefCounted
## Einheiten-Synergien (Kampfsystem-Overhaul). Reine Daten + effiziente Berechnung:
## Synergien werden nur neu ausgewertet, wenn sich die Türme ändern (Bau, Upgrade, Verkauf,
## Reset) – nie pro Frame. Die Boni fließen in Tower.stats sowie in die Schadensauflösung
## von Game ein; Marken/Status liegen als kurze Timer auf dem Gegner.

const ORDER: Array[String] = ["jedi_bond", "clone_coordination", "support_link", "controlled_attack"]

const DEFS := {
	"jedi_bond": {
		"name": "Jedi-Kampfverbund",
		"units": ["ahsoka", "anakin"],
		"pairs": [["ahsoka", "anakin"]],
		"radius": 5.5,
		"damage_mult": 0.15,
		"fire_rate_mult": 0.08,
		"desc": "Ahsoka und Anakin stehen nah beieinander: +15 % Schaden und +8 % Feuerrate für beide.",
	},
	"clone_coordination": {
		"name": "Klontruppen-Koordination",
		"units": ["clone_trooper", "clone_heavy"],
		"pairs": [["clone_trooper", "clone_heavy"]],
		"radius": 6.0,
		"mark_bonus": 0.25,
		"desc": "Ionentladungen des 212th markieren Ziele (4 s): Schüsse des 501st treffen markierte Ziele für +25 % Schaden.",
	},
	"support_link": {
		"name": "Unterstützungsverbund",
		"units": ["ahsoka", "clone_trooper", "clone_heavy"],
		"pairs": [["ahsoka", "clone_trooper"], ["ahsoka", "clone_heavy"]],
		"radius": 6.5,
		"range_mult": 0.12,
		"mark_bonus": 0.15,
		"desc": "Ahsoka markiert Ziele mit der Klinge (4 s): Klontruppen in ihrer Nähe erhalten +12 % Reichweite und +15 % Schaden auf markierte Ziele.",
	},
	"controlled_attack": {
		"name": "Kontrollierter Angriff",
		"units": ["anakin", "clone_heavy"],
		"pairs": [["anakin", "clone_heavy"]],
		"radius": 6.0,
		"mark_bonus": 0.30,
		"push_bonus": 0.25,
		"desc": "Von Ionen geschwächte Gegner nehmen durch Anakin +30 % Schaden; sein Machtstoß schleudert sie stärker und länger.",
	},
}


static func get_def(id: String) -> Dictionary:
	return DEFS.get(id, {})


static func synergy_name(id: String) -> String:
	return str(get_def(id).get("name", id))


static func desc(id: String) -> String:
	return str(get_def(id).get("desc", ""))


static func radius(id: String) -> float:
	return float(get_def(id).get("radius", 0.0))


## Alle Synergien, an denen ein Einheitentyp beteiligt sein kann (für die Panel-Anzeige).
static func ids_for_type(type: String) -> Array[String]:
	var out: Array[String] = []
	for id in ORDER:
		var units: Array = DEFS[id].get("units", [])
		if units.has(type):
			out.append(id)
	return out


## Wertet alle Synergien für die übergebenen Türme aus.
## towers: Array aus Tower-Knoten (oder Objekten mit get_type(), get_instance_id() und
## global_position/position). Rückgabe:
##   active: { synergy_id: [instance_id, ...] }  (nur aktive Synergien)
##   by_tower: { instance_id: { "ids": [synergy_id...], "damage_mult": float, "range_mult": float, "fire_rate_mult": float } }
##   active_ids: Array[String] (in ORDER-Reihenfolge)
static func compute(towers: Array) -> Dictionary:
	var active: Dictionary = {}
	var by_tower: Dictionary = {}
	var ids: Array[String] = []
	var n := towers.size()
	if n >= 2:
		for syn_id in ORDER:
			var def: Dictionary = DEFS[syn_id]
			var pairs: Array = def.get("pairs", [])
			var r2 := float(def.get("radius", 0.0))
			r2 *= r2
			var members: Array = []
			for i in n:
				var a: Node3D = towers[i] as Node3D
				if a == null:
					continue
				var ta := _tower_type(a)
				for j in range(i + 1, n):
					var b: Node3D = towers[j] as Node3D
					if b == null:
						continue
					var tb := _tower_type(b)
					if not _pair_matches(pairs, ta, tb):
						continue
					if _flat_distance_sq(a, b) > r2:
						continue
					var ida := a.get_instance_id()
					var idb := b.get_instance_id()
					if not members.has(ida):
						members.append(ida)
					if not members.has(idb):
						members.append(idb)
			if members.is_empty():
				continue
			active[syn_id] = members
			ids.append(syn_id)
			for member_id in members:
				var entry: Dictionary = by_tower.get(member_id, {"ids": [], "damage_mult": 0.0, "range_mult": 0.0, "fire_rate_mult": 0.0})
				var entry_ids: Array = entry["ids"]
				entry_ids.append(syn_id)
				entry["ids"] = entry_ids
				entry["damage_mult"] = float(entry["damage_mult"]) + float(def.get("damage_mult", 0.0))
				# Reichweitenbonus nur für Klontruppen (Unterstützungsverbund), nicht für Ahsoka.
				var range_bonus := float(def.get("range_mult", 0.0))
				if range_bonus > 0.0 and _tower_type(towers[_index_of_id(towers, member_id)]) == "ahsoka":
					range_bonus = 0.0
				entry["range_mult"] = float(entry["range_mult"]) + range_bonus
				entry["fire_rate_mult"] = float(entry["fire_rate_mult"]) + float(def.get("fire_rate_mult", 0.0))
				by_tower[member_id] = entry
	return {"active": active, "by_tower": by_tower, "active_ids": ids}


static func _tower_type(tower: Node3D) -> String:
	if tower.has_method("get_type"):
		return str(tower.call("get_type"))
	return ""


static func _index_of_id(towers: Array, instance_id: int) -> int:
	for i in towers.size():
		var t: Node3D = towers[i] as Node3D
		if t != null and t.get_instance_id() == instance_id:
			return i
	return 0


static func _pair_matches(pairs: Array, a: String, b: String) -> bool:
	for pair in pairs:
		var p0 := str(pair[0])
		var p1 := str(pair[1])
		if (a == p0 and b == p1) or (a == p1 and b == p0):
			return true
	return false


static func _flat_distance_sq(a: Node3D, b: Node3D) -> float:
	var pa := a.global_position if a.is_inside_tree() else a.position
	var pb := b.global_position if b.is_inside_tree() else b.position
	var dx := pa.x - pb.x
	var dz := pa.z - pb.z
	return dx * dx + dz * dz


## Kompakte Panel-Zeilen für eine Einheit: aktive Synergien hervorgehoben, mögliche grau.
## Rückgabe: { "text": String, "active": bool }
static func panel_summary(type: String, tower_id: int, computed: Dictionary) -> Dictionary:
	var ids := ids_for_type(type)
	if ids.is_empty():
		return {"text": "", "active": false}
	var by_tower: Dictionary = computed.get("by_tower", {})
	var tower_entry: Dictionary = by_tower.get(tower_id, {})
	var active_ids: Array = tower_entry.get("ids", [])
	var lines: Array[String] = []
	var any_active := false
	for id in ids:
		var is_active := active_ids.has(id)
		if is_active:
			any_active = true
			lines.append("[color=#8fe36a]● %s[/color]" % synergy_name(id))
		else:
			lines.append("[color=#7f93ab]○ %s[/color]" % synergy_name(id))
	return {"text": "Synergien: " + "  ".join(lines), "active": any_active}
