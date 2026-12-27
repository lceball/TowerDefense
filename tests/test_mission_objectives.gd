extends TestCase
## Phase 2: Optionale Missionsziele (MissionObjectives) und Speicherung in CampaignProgress.
## Prüft Definitionen, ereignisbasierte Aktualisierung, einmalige Belohnungen, Verfehlen,
## Wertung/Medaillen, Finalisierung sowie Speichern/Laden ohne Verlust der Levelstände.


func _new_objectives() -> MissionObjectives:
	return MissionObjectives.new()


func test_objective_definitions_are_complete_and_optional() -> void:
	var obj := _new_objectives()
	check_eq(obj.total_count(), 7, "sieben optionale Missionsziele")
	var ids := {}
	var reward_sum := 0
	var medal_count := 0
	for raw in MissionObjectives.DEFS:
		var def: Dictionary = raw
		var id := str(def.get("id", ""))
		check(id != "" and not ids.has(id), "eindeutige Ziel-ID %s" % id)
		ids[id] = true
		for key in ["id", "name", "desc", "kind", "target", "reward_credits", "medal", "mid_battle"]:
			check(def.has(key), "%s besitzt %s" % [id, key])
		check(str(def["name"]) != "" and str(def["desc"]) != "", "%s hat Namen und Beschreibung" % id)
		check(int(def["target"]) > 0)
		check(int(def["reward_credits"]) >= 0, "%s: keine negativen Belohnungen" % id)
		check(not def.has("skill_points") and not def.has("xp"), "%s vergibt keine Skillpunkte" % id)
		reward_sum += int(def["reward_credits"])
		if bool(def["medal"]):
			medal_count += 1
		check(obj.has_objective(id))
	check_eq(reward_sum, 200, "Summe aller Credit-Belohnungen: 60 + 50 + 50 + 40")
	check_eq(medal_count, 7)
	check_eq(ids.keys().size(), 7)
	for expected in ["base_defender", "efficient_defense", "tactical_specialist", "heavy_threat", "elite_hunter", "synergy_expert", "unit_master"]:
		check(ids.has(expected), "Ziel %s vorhanden" % expected)
	# Primäres Ziel bleibt unverändert: zehn Wellen + AT-AT in Welle 10.
	check_eq(GameData.total_waves(), 10)
	var has_boss := false
	for group in GameData.wave(10)["spawn"]:
		if str(group["type"]) == "atAt":
			has_boss = true
	check(has_boss, "AT-AT-Boss bleibt Kern von Welle 10")
	# Anfangszustand: alle Ziele offen, keine Medaillen, Wertung C.
	for raw_state in obj.get_all_states():
		var state: Dictionary = raw_state
		check_eq(str(state["status"]), MissionObjectives.STATUS_PENDING)
		check(str(state["progress_text"]) != "", "%s zeigt Fortschrittstext" % str(state["id"]))
	check_eq(obj.completed_count(), 0)
	check_eq(obj.failed_count(), 0)
	check_eq(obj.medals(), 0)
	check_eq(obj.get_rating(), "C")
	check_eq(obj.get_rating_rank(), 1)
	check_eq(obj.credits_rewarded_total(), 0)
	check_eq(obj.objective_lines().size(), 7)
	for line in obj.objective_lines():
		check(line.begins_with("○"), "offenes Ziel: %s" % line)
	# Ein Ziel ist nur optional: kein Sieg-Check in den Zielbedingungen.
	check(not obj.get_def("base_defender")["kind"] in ["victory", "win", "wave"])
	check(not obj.is_finalized())


func test_event_updates_complete_rewards_once_fail_correctly_and_never_double() -> void:
	var obj := _new_objectives()
	var completed_events: Array = []
	var failed_events: Array = []
	var changed_count := [0]
	obj.completed.connect(func(id: String, def: Dictionary, credits: int) -> void: completed_events.append([id, credits, str(def["name"])]))
	obj.failed.connect(func(id: String, def: Dictionary) -> void: failed_events.append([id, str(def["name"])]))
	obj.changed.connect(func() -> void: changed_count[0] += 1)

	# Taktischer Spezialist: drei VERSCHIEDENE Fähigkeiten, Duplikate zählen nicht.
	obj.on_ability_used("precision_salvo")
	obj.on_ability_used("precision_salvo")
	obj.on_ability_used("ion_emp")
	check_eq(obj.get_state("tactical_specialist"), MissionObjectives.STATUS_PENDING)
	check_eq(obj.get_progress("tactical_specialist"), 2, "nur verschiedene Fähigkeiten zählen")
	obj.on_ability_used("sabre_whirl")
	check_eq(obj.get_state("tactical_specialist"), MissionObjectives.STATUS_COMPLETED)
	check_eq(obj.credits_rewarded_total(), 60)
	var completed_after_tactical := completed_events.size()
	obj.on_ability_used("force_push")
	obj.on_ability_used("sabre_whirl")
	check_eq(completed_events.size(), completed_after_tactical, "weitere Fähigkeiten lösen keine zweite Belohnung aus")
	check_eq(obj.credits_rewarded_total(), 60)

	# Schwere Bedrohung: 12 mechanische Kills, nur AT-ST/AT-AT zählen.
	for i in 6:
		obj.on_enemy_killed("stormtrooper", false, -1.0)
		obj.on_enemy_killed("scout", false, -1.0)
	check_eq(obj.get_progress("heavy_threat"), 0, "Infanterie zählt nicht als schwere Bedrohung")
	for i in 11:
		obj.on_enemy_killed("atSt", false, -1.0)
	check_eq(obj.get_state("heavy_threat"), MissionObjectives.STATUS_PENDING)
	check_eq(obj.get_progress("heavy_threat"), 11)
	obj.on_enemy_killed("atSt", false, -1.0)
	check_eq(obj.get_state("heavy_threat"), MissionObjectives.STATUS_COMPLETED)
	check_eq(obj.credits_rewarded_total(), 110)
	obj.on_enemy_killed("atSt", false, -1.0)
	obj.on_enemy_killed("atAt", false, -1.0)
	check_eq(obj.credits_rewarded_total(), 110, "keine doppelte Schwere-Bedrohung-Belohnung")
	var heavy_events := 0
	for event in completed_events:
		if str(event[0]) == "heavy_threat":
			heavy_events += 1
	check_eq(heavy_events, 1)
	check_eq(completed_events[completed_events.size() - 1][0], "heavy_threat", "die letzte Belohnung war die schwere Bedrohung")

	# Synergieexperte: drei unterschiedliche Synergien.
	obj.on_synergy_activated("jedi_bond")
	obj.on_synergy_activated("jedi_bond")
	obj.on_synergy_activated("clone_bond")
	check_eq(obj.get_progress("synergy_expert"), 2)
	obj.on_synergy_activated("command_aura")
	check_eq(obj.get_state("synergy_expert"), MissionObjectives.STATUS_COMPLETED)
	check_eq(obj.credits_rewarded_total(), 160)
	obj.on_synergy_activated("fourth_synergy")
	check_eq(obj.credits_rewarded_total(), 160, "weitere Synergien zahlen nicht noch einmal")

	# Einheitenmeister: Level 5.
	obj.on_unit_level(2)
	obj.on_unit_level(4)
	check_eq(obj.get_progress("unit_master"), 4)
	obj.on_unit_level(5)
	check_eq(obj.get_state("unit_master"), MissionObjectives.STATUS_COMPLETED)
	check_eq(obj.credits_rewarded_total(), 200)
	obj.on_unit_level(6)
	check_eq(obj.get_progress("unit_master"), 5, "abgeschlossenes Ziel bleibt bei 5 / 5")
	check_eq(obj.get_state("unit_master"), MissionObjectives.STATUS_COMPLETED, "einmal abgeschlossen bleibt abgeschlossen")
	check_eq(obj.credits_rewarded_total(), 200)

	# Basisverteidiger: unter 16 Leben verfehlt; Effiziente Verteidigung: ab 3 Durchbrüchen verfehlt.
	obj.on_lives_changed(20)
	obj.on_lives_changed(16)
	check_eq(obj.get_state("base_defender"), MissionObjectives.STATUS_PENDING, "genau 16 Leben noch offen")
	obj.on_breach()
	obj.on_breach()
	check_eq(obj.get_state("efficient_defense"), MissionObjectives.STATUS_PENDING, "2 Durchbrüche noch offen")
	obj.on_lives_changed(15)
	check_eq(obj.get_state("base_defender"), MissionObjectives.STATUS_FAILED, "unter 16 Leben verfehlt")
	check_eq(failed_events.size(), 1)
	obj.on_lives_changed(10)
	check_eq(failed_events.size(), 1, "kein doppeltes Verfehlen")
	obj.on_breach()
	check_eq(obj.get_state("efficient_defense"), MissionObjectives.STATUS_FAILED, "3 Durchbrüche verfehlt")
	obj.on_breach()
	check_eq(failed_events.size(), 2, "auch hier kein doppeltes Verfehlen")

	# Elitejäger: Boss innerhalb von 80 s nach seinem Erscheinen.
	obj.on_boss_spawned(100.0)
	obj.on_enemy_killed("atAt", true, 40.0)
	check_eq(obj.get_state("elite_hunter"), MissionObjectives.STATUS_COMPLETED)
	check_eq(obj.get_progress("elite_hunter"), 40)
	check_eq(obj.progress_text("elite_hunter"), "Boss in 40 s")
	check_eq(obj.medals(), 5)
	check_eq(obj.completed_count(), 5)
	check_eq(obj.failed_count(), 2)
	check_eq(obj.get_rating(), "A", "5 Medaillen = Wertung A")
	check_eq(obj.get_rating_rank(), 3)
	check_eq(obj.rating_score(), 5 * 100 + 10 * 5, "Wertpunkte: Medaillen + Leben")
	check_eq(obj.credits_rewarded_total(), 200)
	check(changed_count[0] > 0, "Änderungen werden ereignisbasiert gemeldet")
	check_eq(completed_events.size(), 5, "genau fünf Abschlussereignisse (einmal je Ziel)")
	var lines := obj.objective_lines()
	var done_lines := 0
	var failed_lines := 0
	for line in lines:
		if line.begins_with("✓"):
			done_lines += 1
		elif line.begins_with("✗"):
			failed_lines += 1
	check_eq(done_lines, 5)
	check_eq(failed_lines, 2)
	# Zeilen sind stabil: weitere Ereignisse ändern nichts mehr.
	obj.on_lives_changed(1)
	obj.on_ability_used("andere_faehigkeit")
	obj.on_synergy_activated("noch_eine")
	check_eq(completed_events.size(), 5)
	check_eq(failed_events.size(), 2)
	check_eq(obj.credits_rewarded_total(), 200)


func test_finalize_victory_defeat_elite_timeout_and_rating_thresholds() -> void:
	# Sieg: siegabhängige Ziele werden geprüft, offene Ziele verfehlt.
	var victory_obj := _new_objectives()
	var completed_count := [0]
	var failed_count := [0]
	victory_obj.completed.connect(func(_id: String, _def: Dictionary, _credits: int) -> void: completed_count[0] += 1)
	victory_obj.failed.connect(func(_id: String, _def: Dictionary) -> void: failed_count[0] += 1)
	victory_obj.on_synergy_activated("jedi_bond")
	victory_obj.on_synergy_activated("clone_bond")
	victory_obj.on_synergy_activated("command_aura")
	victory_obj.on_lives_changed(18)
	victory_obj.on_breach()
	check_eq(victory_obj.completed_count(), 1)
	victory_obj.finalize(true)
	check(victory_obj.is_finalized())
	check_eq(victory_obj.get_state("base_defender"), MissionObjectives.STATUS_COMPLETED, "Sieg mit 18 Leben erfüllt Basisverteidiger")
	check_eq(victory_obj.get_state("efficient_defense"), MissionObjectives.STATUS_COMPLETED, "Sieg mit 1 Durchbruch erfüllt Effiziente Verteidigung")
	check_eq(victory_obj.get_state("elite_hunter"), MissionObjectives.STATUS_FAILED, "ohne Boss-Sieg kein Elitejäger")
	check_eq(victory_obj.get_state("heavy_threat"), MissionObjectives.STATUS_FAILED)
	check_eq(victory_obj.get_state("tactical_specialist"), MissionObjectives.STATUS_FAILED)
	check_eq(victory_obj.get_state("unit_master"), MissionObjectives.STATUS_FAILED)
	check_eq(victory_obj.completed_count(), 3)
	check_eq(victory_obj.failed_count(), 4)
	check_eq(victory_obj.medals(), 3)
	check_eq(victory_obj.get_rating(), "B", "3 Medaillen = Wertung B")
	check_eq(victory_obj.rating_score(), 3 * 100 + 18 * 5)
	check_eq(victory_obj.credits_rewarded_total(), 50, "nur die Synergie-Belohnung wurde vergeben")
	check_eq(completed_count[0], 3)
	check_eq(failed_count[0], 4)
	var lines := victory_obj.objective_lines()
	check_eq(lines.size(), 7)
	check(lines[0].begins_with("✓") and lines[1].begins_with("✓"), "erfüllte Ziele mit Haken")
	check(lines[4].begins_with("✗"), "verfehltes Elitejäger-Ziel mit Kreuz")
	# Zweite Finalisierung ändert nichts und löst keine Ereignisse erneut aus.
	victory_obj.finalize(true)
	victory_obj.finalize(false)
	check_eq(completed_count[0], 3)
	check_eq(failed_count[0], 4)
	check_eq(victory_obj.rating_score(), 3 * 100 + 18 * 5)
	check_eq(victory_obj.get_rating(), "B")

	# Niederlage: kein Ziel gilt als erfüllt, alle offenen Ziele verfehlt.
	var defeat_obj := _new_objectives()
	var defeat_events := [0]
	defeat_obj.completed.connect(func(_id: String, _def: Dictionary, _credits: int) -> void: defeat_events[0] += 1)
	defeat_obj.on_lives_changed(5)
	defeat_obj.on_breach()
	defeat_obj.on_breach()
	defeat_obj.on_breach()
	defeat_obj.on_boss_spawned(1.0)
	defeat_obj.on_boss_breached()
	check_eq(defeat_obj.get_state("elite_hunter"), MissionObjectives.STATUS_FAILED)
	check_eq(defeat_obj.progress_text("elite_hunter"), "zu langsam", "Boss-Durchbruch zeigt verfehltes Elitejäger-Ziel")
	defeat_obj.finalize(false)
	check_eq(defeat_obj.completed_count(), 0, "Niederlage erfüllt kein optionales Ziel")
	check_eq(defeat_obj.failed_count(), 7)
	check_eq(defeat_obj.medals(), 0)
	check_eq(defeat_obj.get_rating(), "C")
	check_eq(defeat_obj.get_rating_rank(), 1)
	check_eq(defeat_obj.rating_score(), 0 * 100 + 5 * 5)
	check_eq(defeat_obj.credits_rewarded_total(), 0)
	check_eq(defeat_events[0], 0)
	for line in defeat_obj.objective_lines():
		check(line.begins_with("✗"), "verfehltes Ziel nach Niederlage: %s" % line)

	# Elitejäger: 80 s ist die Grenze; zu langsam verfehlt dauerhaft.
	var slow_obj := _new_objectives()
	slow_obj.on_boss_spawned(10.0)
	slow_obj.on_enemy_killed("atAt", true, 80.5)
	check_eq(slow_obj.get_state("elite_hunter"), MissionObjectives.STATUS_FAILED, "80,5 s sind zu langsam")
	check_eq(slow_obj.progress_text("elite_hunter"), "zu langsam")
	slow_obj.on_enemy_killed("atAt", true, 20.0)
	check_eq(slow_obj.get_state("elite_hunter"), MissionObjectives.STATUS_FAILED, "einmal verfehlt bleibt verfehlt")
	check_eq(slow_obj.get_progress("heavy_threat"), 2, "Boss-Kills zählen weiter zur schweren Bedrohung")
	var fast_obj := _new_objectives()
	fast_obj.on_boss_spawned(5.0)
	fast_obj.on_enemy_killed("atAt", true, 30.0)
	check_eq(fast_obj.get_state("elite_hunter"), MissionObjectives.STATUS_COMPLETED, "30 s sind schnell genug")
	check_eq(fast_obj.progress_text("elite_hunter"), "Boss in 30 s")
	check_eq(fast_obj.credits_rewarded_total(), 0, "Elitejäger bringt eine Medaille, keine Credits")

	# Wertungsstufen: 6 Medaillen = S, 0 = C.
	var s_obj := _new_objectives()
	s_obj.on_ability_used("precision_salvo")
	s_obj.on_ability_used("ion_emp")
	s_obj.on_ability_used("sabre_whirl")
	for i in 12:
		s_obj.on_enemy_killed("atSt", false, -1.0)
	s_obj.on_synergy_activated("a")
	s_obj.on_synergy_activated("b")
	s_obj.on_synergy_activated("c")
	s_obj.on_unit_level(5)
	s_obj.on_lives_changed(17)
	s_obj.on_boss_spawned(0.0)
	s_obj.on_enemy_killed("atAt", true, 50.0)
	s_obj.finalize(true)
	check_eq(s_obj.completed_count(), 7, "alle sieben Ziele erfüllt")
	check_eq(s_obj.medals(), 7)
	check_eq(s_obj.get_rating(), "S", "ab 6 Medaillen Wertung S")
	check_eq(s_obj.get_rating_rank(), 4)
	check_eq(s_obj.rating_score(), 7 * 100 + 17 * 5)


func test_campaign_progress_stores_objectives_medals_and_best_rating() -> void:
	var progress := CampaignProgress.new()
	check_eq(CampaignProgress.SAVE_VERSION, 3, "Speicherversion mit Freischaltliste")
	check(not progress.is_completed("hoth", "echo_base"))
	# Erster Sieg mit zwei Zielen, Wertung C.
	check(progress.complete("hoth", "echo_base", {
		"best_wave": 10, "lives_left": 12,
		"objectives": {"base_defender": true, "heavy_threat": true, "elite_hunter": false},
		"medals": 2, "rating": "C", "rating_score": 260,
	}))
	check(progress.is_completed("hoth", "echo_base"), "Levelabschluss bleibt gespeichert")
	check_eq(progress.best_wave("hoth", "echo_base"), 10)
	var objectives := progress.completed_objectives("hoth", "echo_base")
	objectives.sort()
	check_eq(objectives, ["base_defender", "heavy_threat"], "nur erfüllte Ziele mit true werden gespeichert")
	check_eq(progress.best_medals("hoth", "echo_base"), 2)
	check_eq(progress.best_rating("hoth", "echo_base"), "C")
	var data := progress.to_dict()
	check_eq(data.keys().size(), 3, "Version, Levelstände und Freischaltliste")
	check_eq(int(data["version"]), 3)
	check((data["unlocked"] as Array).has("hoth/echo_base") and (data["unlocked"] as Array).has("hoth/whiteout_canyon"), "Abschluss schaltet das nächste Level frei")
	var entry: Dictionary = (data["levels"] as Dictionary)["hoth/echo_base"]
	check_eq(int(entry["medals"]), 2)
	check_eq(str(entry["rating"]), "C")
	check_eq(int(entry["rating_score"]), 260)
	check(entry["objectives"] is Dictionary)

	# Speichern und Laden über JSON erhält Ziele, Medaillen und Wertung.
	var path := "user://test_phase2_progress.json"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	check(progress.save_to_file(path), "Erfolg wird gespeichert")
	var loaded := CampaignProgress.load_from_file(path)
	check(loaded.is_completed("hoth", "echo_base"))
	var loaded_objectives := loaded.completed_objectives("hoth", "echo_base")
	loaded_objectives.sort()
	check_eq(loaded_objectives, ["base_defender", "heavy_threat"], "Ziele überleben Speichern/Laden")
	check_eq(loaded.best_medals("hoth", "echo_base"), 2)
	check_eq(loaded.best_rating("hoth", "echo_base"), "C")
	check_eq(loaded.best_wave("hoth", "echo_base"), 10, "beste Welle bleibt erhalten")

	# Zweiter Sieg: ein neues Ziel kommt hinzu, Bestwerte verbessern sich.
	check(loaded.complete("hoth", "echo_base", {
		"best_wave": 10, "lives_left": 17,
		"objectives": {"synergy_expert": true, "base_defender": false, "unbekanntes_ziel": true},
		"medals": 4, "rating": "B", "rating_score": 485,
	}))
	var merged := loaded.completed_objectives("hoth", "echo_base")
	merged.sort()
	check_eq(merged, ["base_defender", "heavy_threat", "synergy_expert"], "Ziele werden addiert, nie entfernt")
	check(not merged.has("unbekanntes_ziel"), "unbekannte Ziel-IDs werden nicht gespeichert")
	check_eq(loaded.best_medals("hoth", "echo_base"), 4)
	check_eq(loaded.best_rating("hoth", "echo_base"), "B")
	check_eq(int(((loaded.to_dict()["levels"] as Dictionary)["hoth/echo_base"] as Dictionary)["rating_score"]), 485)

	# Dritter Sieg mit schlechterer Wertung: Bestwerte bleiben.
	check(loaded.complete("hoth", "echo_base", {
		"best_wave": 10, "lives_left": 16,
		"objectives": {"tactical_specialist": true},
		"medals": 1, "rating": "C", "rating_score": 105,
	}))
	check_eq(loaded.best_medals("hoth", "echo_base"), 4, "schlechtere Medaillenzahl überschreibt Bestwert nicht")
	check_eq(loaded.best_rating("hoth", "echo_base"), "B", "schlechtere Wertung überschreibt Bestwert nicht")
	check_eq(int(((loaded.to_dict()["levels"] as Dictionary)["hoth/echo_base"] as Dictionary)["rating_score"]), 485)
	var all_goals := loaded.completed_objectives("hoth", "echo_base")
	all_goals.sort()
	check_eq(all_goals, ["base_defender", "heavy_threat", "synergy_expert", "tactical_specialist"], "jedes erreichte Ziel bleibt gespeichert")
	check_eq(loaded.best_wave("hoth", "echo_base"), 10)

	# Alte Spielstände ohne Ziel-/Wertungsfelder bleiben gültig.
	var old_data := {
		"version": 1,
		"levels": {
			"hoth/echo_base": {"completed": true, "best_wave": 10, "lives_left": 12},
			"hoth/unbekannt": {"completed": true},
			"unbekannt/level": {"completed": true},
		},
	}
	var old_progress := CampaignProgress.new()
	old_progress.from_dict(old_data)
	check(old_progress.is_completed("hoth", "echo_base"), "alter Levelabschluss bleibt erhalten")
	check_eq(old_progress.best_wave("hoth", "echo_base"), 10)
	check_eq(old_progress.best_medals("hoth", "echo_base"), 0)
	check_eq(old_progress.best_rating("hoth", "echo_base"), "")
	check_eq(old_progress.completed_objectives("hoth", "echo_base"), [], "keine Ziele in alten Spielständen")
	check_eq((old_progress.to_dict()["levels"] as Dictionary).keys(), ["hoth/echo_base"], "nur bekannte Level werden übernommen")

	# Kaputte Zielwerte werden beim Laden bereinigt (kein Absturz, keine falschen Medaillen).
	var messy := CampaignProgress.new()
	messy.from_dict({
		"version": 2,
		"levels": {
			"hoth/echo_base": {
				"completed": true, "best_wave": 10,
				"objectives": ["keine", "liste"],
				"medals": "viel", "rating": 5,
			},
		},
	})
	check(messy.is_completed("hoth", "echo_base"), "Levelabschluss bleibt trotz kaputter Zusatzfelder")
	var messy_entry: Dictionary = (messy.to_dict()["levels"] as Dictionary)["hoth/echo_base"]
	check(not messy_entry.has("objectives"), "ungültige Zielliste wird verworfen")
	check_eq(messy.completed_objectives("hoth", "echo_base"), [])
	# Unbekannte IDs werden beim Laden nicht als erfüllt gezählt.
	var filtered := CampaignProgress.new()
	filtered.from_dict({
		"version": 2,
		"levels": {
			"hoth/echo_base": {
				"completed": true, "best_wave": 10,
				"objectives": {"base_defender": true, "quatsch": true, "heavy_threat": 0},
				"medals": 2, "rating": "B", "rating_score": 420,
			},
		},
	})
	var filtered_goals := filtered.completed_objectives("hoth", "echo_base")
	filtered_goals.sort()
	check_eq(filtered_goals, ["base_defender"], "nur wahrheitsgemäße Einträge zählen")
	check_eq(filtered.best_rating("hoth", "echo_base"), "B")
	check_eq(filtered.best_medals("hoth", "echo_base"), 2)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))