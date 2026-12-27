extends "res://tools/qa/qa_base.gd"
## Wiederverwendbares Smoke-QA-Szenario (1920x1080):
## 01 Hauptmenü, 02 Gameplay-Start mit HUD, 03 Gegner + Türme in der Spielansicht,
## 04 Gesamtübersicht mit Gegnern auf allen Routen (prüft LOD/Schatten sichtbarer Gegner).

const SHOT_DIR := "eb_qa"


func run_scenario() -> void:
	await wait_frames(3)
	await capture("01_hauptmenue.png")

	await start_battle(true)
	game.hud.visible = true
	await wait_frames(3)
	await capture("02_gameplay_start.png")

	await start_battle(true)
	place_standard_towers(6)
	spawn_visible_enemies(36, ["stormtrooper", "scout", "shield_bearer", "technician", "atSt", "atSt"], 0.06, 0.42)
	game.hud.visible = true
	await wait_seconds(0.5)
	await capture("03_gegner_und_tuerme.png")

	# Weitwinkel-Übersicht: alle Routen und Gegner müssen sichtbar sein (LOD blendet nur
	# außerhalb des Kamerakegels aus; innerhalb bleibt das Modell vollständig sichtbar).
	var camera_state: Dictionary = game.camera._snapshot()
	var base_focus: Vector3 = camera_state.get("focus", Vector3.ZERO)
	await set_camera(float(camera_state.get("yaw", 0.0)), deg_to_rad(-56.0), 62.0, base_focus + Vector3(0.0, 0.0, -6.0), 55.0)
	await wait_seconds(0.3)
	await capture("04_gesamtuebersicht_gegner.png")
