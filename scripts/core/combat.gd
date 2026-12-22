class_name Combat
extends RefCounted
## Reine Kampf-Hilfsfunktionen nach der Original-Spiellogik (spiel.js).
## Schaden: GameData.hit_damage (Ionenbonus, dann Panzerung, mindestens 1).


## Artillerie-Ziel wie im Original (fireTower): Das Ziel wird um die Flugzeit vorhergesagt
## (aktuelle Geschwindigkeit inklusive Verlangsamung), begrenzt bis zum Pfadende.
## Rückgabe: land_pos (Bodenpunkt), travel_time (s), lead (Meter).
static func artillery_aim(tower_origin: Vector3, target: Enemy, projectile_speed: float) -> Dictionary:
	if target == null or not is_instance_valid(target):
		return {"land_pos": tower_origin, "travel_time": 0.1, "lead": 0.0}
	var offset := target.global_position - tower_origin
	offset.y = 0.0
	var travel := maxf(0.1, offset.length() / maxf(projectile_speed, 0.001))
	var path_length := target.get_path_length()
	var lead := minf(target.get_current_speed() * travel, maxf(0.0, path_length - target.progress))
	var land := target.get_path_point_at(target.progress + lead)
	return {"land_pos": land, "travel_time": travel, "lead": lead}


## Alle lebenden Gegner im Explosionsradius (horizontale Entfernung zum Zentrum).
## Jeder Gegner erscheint höchstens einmal; sterbende Gegner werden übersprungen.
static func splash_targets(candidates: Array, center: Vector3, radius: float) -> Array[Enemy]:
	var result: Array[Enemy] = []
	var radius_squared := radius * radius
	for entry in candidates:
		if entry == null or not is_instance_valid(entry):
			continue
		var enemy := entry as Enemy
		if enemy == null or not enemy.is_alive():
			continue
		var offset := enemy.global_position - center
		offset.y = 0.0
		if offset.length_squared() <= radius_squared:
			result.append(enemy)
	return result
