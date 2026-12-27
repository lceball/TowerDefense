# TASK_MAP – Welche Dateien bei welchem Auftrag?

Regel: **Nur die genannten Dateien plus deren direkte Abhängigkeiten lesen.** Danach Teststufe über `docs/development/TEST_WORKFLOW.md` wählen; die Suite-Namen gelten auch für `tools/dev/quick_check.ps1 -Files ...` (Auswahl automatisch über `tests/test_profiles.json`).

## Spezialfähigkeit ändern/verbessern

- Daten: `scripts/core/ability_data.gd` (`DEFS`: Name, Abklingzeit, Schaden, Radius, Zielmodus, Texte).
- Ausführung: `scripts/game/game.gd` → Abschnitt „Aktive Fähigkeiten“ (`_ability_*`, `_apply_ability_*`, `_tick_ability_*`), gemeinsamer Schadenspfad `_apply_damage`.
- Anzeige: `scripts/ui/hud.gd` (Fähigkeitsknopf/Tooltip), ggf. `scripts/core/synergy_data.gd` bei Wechselwirkung.
- Doku: `docs/UNIT_SKILL_TREES.md` (Fähigkeiten/Synergien), `docs/PHASE_2_GAMEPLAY_OVERHAUL.md` nur bei Phase-2-Bezug.
- Tests: `test_abilities.gd`, `test_synergies.gd`, `test_skill_tree_integration.gd`, `test_phase4_4_qa.gd`; bei UI-Änderung `test_hud.gd`.

## Neuen Gegnertyp ergänzen

- Gameplay-Daten: `scripts/core/game_data.gd` (`ENEMIES`, `ENEMY_ORDER`, ggf. `INTRO_HINTS`/Fähigkeiten), `scripts/core/route_data.gd` nur bei eigener Route.
- Logik/Fähigkeiten: `scripts/entities/enemy.gd` (`configure`, `advance`, Spezialverhalten wie Schild/Techniker/Scout/Boss), ggf. `combat.gd`.
- Darstellung: `scripts/entities/enemy_models.gd` + `enemy_model_<neu>.gd` (Modellteile über `EnemyGeo`), `enemy_visual.gd` nur bei neuer Animation/Körperstruktur, `enemy_faction_data.gd` für Fraktionsprofil.
- Boss: `docs/architecture/CODE_GUIDELINES.md` (Bossregeln) + `test_boss_phases.gd`.
- Tests: `test_enemy.gd`, `test_new_enemies.gd`, `test_enemy_models.gd`, `test_enemy_gait_and_atat_neck.gd`, `test_enemy_factions.gd`, `test_game_data.gd`.
- Visual QA (1920×1080) nur bei neuer Optik: `tools/qa/run_qa.ps1`.

## Skill-Tree-Fähigkeit ergänzen/ändern

- Knotendaten: `scripts/core/skill_tree_defs.gd` (ID, Name, Glyph, Kosten, requires, Beschreibung, Mods).
- Regeln/Texte/Caps: `scripts/core/skill_trees.gd`.
- Wirkung: `scripts/entities/tower.gd` (`_recompute_stats`, `get_ability_*`), `Game._recompute_synergies`, ggf. Fähigkeits-/Synergie-Berechnung.
- UI: `scripts/ui/skill_tree_panel.gd` (nur bei Layout/Darstellung), `scripts/entities/tower_progress.gd` (XP/Level).
- Doku: `docs/UNIT_SKILL_TREES.md` und `docs/UPGRADE_SYSTEM_CLEANUP.md`.
- Tests: `test_skill_trees.gd`, `test_skill_master.gd`, `test_skill_tree_integration.gd`, `test_abilities.gd`, `test_synergies.gd`, bei UI `test_hud.gd`.

## Neue Welle / Wellenänderung

- Daten: `scripts/core/game_data.gd` (`WAVES`, Spawn-Gruppen mit `type`, `count`, `delay`, `route`/`routes`; Wellenanzahl nicht ohne Auftrag ändern).
- Ablauf: `scripts/core/wave_manager.gd` (Spawning, Routenverteilung, Fortschritt, Bosszustände), `scripts/game/game.gd` (Wellenstart, Prep-Fenster, Boss-Sperre), `scripts/game/wave_briefing.gd` (Vorschautexte).
- Balance/Übersicht: `docs/PHASE_2_GAMEPLAY_OVERHAUL.md`.
- Tests: `test_wave_manager.gd`, `test_original_waves_game.gd`, `test_boss_phases.gd`, `test_routes_system.gd`, `test_prep_window.gd`.

## Neuer Audioeffekt / Audioänderung

- Definition: `scripts/audio/audio_defs.gd` (Ereignisname, Bus, Lautstärke, Pitch, Priorität, 3D, Loop/Musik).
- Abspielen: `scripts/audio/audio_manager.gd` (Pool, Prioritäten, Ducking, Crossfade, UI-Automatik).
- Auslöser: `scripts/game/game.gd` (Kampf-/Wellen-/Ereignis-Sounds, `_update_audio_loops`, `_update_music_state`), bei Waffen/Treffern `tower.gd`/`enemy.gd`, UI `hud.gd`.
- Assets: `assets/audio/...` + `tools/audio_synth/` (C#-Synthesizer, Erzeugung dokumentiert in `docs/AUDIO_SYSTEM.md`); nie Fremd-Assets.
- Tests: `test_audio_system.gd`, `test_game_settings.gd` (Buslautstärken), `test_phase4_4_qa.gd` (Soundabdeckung).

## Einstellung / Grafikoption ergänzen

- Schlüssel/Default/Validierung: `scripts/settings.gd` (`defaults`, `sanitize`, `PRESET_KEYS`, `apply`, `apply_current`).
- Panel: `scripts/ui/settings_panel.gd` (`OPTION_SETS`/`SWITCH_SECTION`, Slider/Schalter).
- Anwendung: `scripts/game/game.gd` (`_apply_runtime`, `apply_graphics_settings`, `_on_settings_applied`), Welt `hoth_world.gd` (`apply_graphics`), `snow_overlay.gd` (`apply_graphics`), `material_quality.gd`.
- Doku: `docs/GRAPHICS_AND_SETTINGS.md`.
- Tests: `test_game_settings.gd`, `test_graphics_and_settings_overhaul.gd`, `test_settings_panel.gd`.

## UI-Panel / HUD ändern

- Aufbau/Layout/Zustand: `scripts/ui/hud.gd` (logisches Raster 1280×720, Abschnitte Rucksack, Trupp-Panel, Prep-Fenster, Einsatzlage, Banner, Toasts, Hilfe, End-Overlay), `scripts/ui/ui_style.gd` (Tokens/Theme), `glass_stylebox.gd`.
- Datenlieferung: `scripts/game/game.gd` → HUD-Vertrag (`show_tower_info`, `show_tower_selection`, `show_prep_window`, `set_situation`, `set_wave_preview`, `set_situation_event_text`, `notify_tower_placed`, `show_end_overlay`).
- Weitere Panels: `skill_tree_panel.gd`, `settings_panel.gd`, `main_menu.gd`, `pause_menu.gd`, `galaxy_selection.gd` (+ `galaxy_planet_data.gd`, `galaxy_ui_kit.gd`, `hologram_projector.gd`, `planet_carousel.gd`, `planet_projection.gd`, `planet_rotation_controller.gd`, `mission_marker.gd`, `mission_detail_card.gd`, `galaxy_connector.gd`), `guide_panel.gd`.
- Doku: `docs/UI_UX_OVERHAUL.md`, `docs/PHASE_2_GAMEPLAY_OVERHAUL.md` (HUD-Regeln).
- Tests: `test_hud.gd`, `test_ui_style.gd`, `test_ui_overhaul.gd`, `test_ui_ux_overhaul.gd`, `test_placement_preview.gd`, `test_prep_window.gd`, `test_settings_panel.gd`.
- Sichtprüfung: **nur bei visuellen Änderungen**, immer 1920×1080 über `tools/qa/run_qa.ps1` (Szenario erweitern) und Screenshots ansehen.

## Neue Route / Wellenrouten

- `scripts/core/route_data.gd` (IDs, Namen, Farben, Bedrohungsstufen, Gruppenzuordnung), `scripts/core/route_style_data.gd` (14 Straßenstile), `scripts/world/route_road_builder.gd` (Straßen-Meshes inkl. Portalanschluss), `scripts/world/route_terminals.gd` (themenbezogene Start-/Endportale), `scripts/world/hoth_world.gd` (Pfad `Path3D` + `route_visuals.gd`), `wave_manager.gd` (Verteilung), `hud.gd`/`wave_briefing.gd` nur Texte.
- Tests: `test_routes_system.gd`, `test_wave_manager.gd`, `test_original_waves_game.gd`, `test_phase2_integration.gd`, `test_hoth_world.gd`.

## Dynamisches Ereignis

- `scripts/core/dynamic_event_manager.gd` (`DEFS`: Vorwarnung, Dauer, Abklingzeit, min_wave, max_per_battle, Gewicht, Payload; Fairness/Timer), `game.gd` (Handler `_on_event_*`, `_update_dynamic_events`, `_clear_dynamic_event_state`), `scripts/world/event_visuals.gd` (Darstellung), `hud.gd` (Banner/Einsatzlage).
- Tests: `test_dynamic_events.gd`, `test_phase2_integration.gd`, `test_prep_window.gd`.

## Missionsziel

- `scripts/core/mission_objectives.gd` (`DEFS`, ereignisbasierter Fortschritt), `game.gd` (`_on_objectives_changed`, `_on_objective_completed`, `_on_objective_failed`), `campaign_progress.gd` (Bestwerte), `hud.gd` (Einsatzlage).
- Tests: `test_mission_objectives.gd`, `test_phase2_integration.gd`, `test_dynamic_events.gd`.

## Neues Planetengegnerprofil (ohne neuen Planeten)

- `scripts/core/enemy_faction_data.gd` (Fraktion: Palette/Material/Modellvariante), `enemy_models.gd` + `enemy_visual.gd` (nur Darstellung), `scripts/core/campaign_data.gd` (`enemy_types_for`, Kosmetik-Slots), `game.gd` (`_faction_id` beim Spawn).
- Regeln: gemeinsame Gameplay-Logik in `enemy.gd`/`game_data.gd` bleibt wiederverwendet; keine Duplikate des Gegnersystems, keine neuen Planeten/Level ohne Auftrag (`docs/architecture/CODE_GUIDELINES.md`).
- Tests: `test_enemy_factions.gd`, `test_enemy_models.gd`, `test_campaign_architecture.gd`, `test_phase4_4_qa.gd`.

## Platzierung, Bauen, Verkaufen

- `scripts/core/placement_rules.gd`, `scripts/entities/placement_preview.gd`, `game.gd` (Maus-/Eingabe-/Baubereich), `hud.gd` (Rucksack), `economy.gd`.
- Tests: `test_placement_rules.gd`, `test_placement_preview.gd`, `test_economy.gd`, `test_hud.gd`, `test_ui_ux_overhaul.gd`.

## Kamera / Welt / Beleuchtung

- `scripts/game/camera_rig.gd`, `scripts/world/hoth_world.gd`, `hoth_terrain.gd`, `hoth_environment.gd`, `hoth_weather.gd`, `snow_overlay.gd`, `visual_style.gd`, Shader unter `shaders/`.
- Tests: `test_orbit_camera.gd`, `test_hoth_world.gd`, `test_snow_overlay.gd`, `test_visual_design.gd`.
- Sichtprüfung 1920×1080 über QA-Tool.

## Hoth-Kampagne / Level ändern

- Daten: `scripts/core/hoth_levels.gd` (einzige Quelle für alle sechs Level: Name, Schwierigkeit, Thema, Routen-Waypoints, Bau-Sperren, zehn Wellen, Boss, Ereignisse, Ziele, Belohnungen). `scripts/core/campaign_data.gd` baut `LEVELS` dynamisch daraus; `CampaignProgress` (`SAVE_VERSION = 3`) speichert Freischaltung, Wertung und Ziele.
- Darstellung: `scripts/world/level_themes.gd` (prozedurale Level-Theme-Geometrie), `hoth_terrain.gd` (`relief`, `terrain_seed`, Kamera-Korridor im Süden), `hoth_world.gd` (`apply_level`, Pfadaufbau), `galaxy_selection.gd` + `galaxy_planet_data.gd` + `mission_marker.gd` + `mission_detail_card.gd` (sechs Oberflächenmarker, Vorschaubilder, Sperrstatus/Fortschritt).
- Routen: `scripts/core/route_data.gd` (`apply_level`/`reset`), `route_style_data.gd`, `route_road_builder.gd`, `route_terminals.gd`, `route_visuals.gd`; HUD zeigt Routen-Zeilen über `_ensure_situation_route_rows`.
- Tests: `test_hoth_campaign.gd` (12 Tests: Daten, Routen, Platzierung, Wellen/Boss/Wirtschaft, Stress/Pool, Ereignisse/Ziele, Freischaltung/Migration, Menü, Schwierigkeitskurve), `test_routes_system.gd`, `test_campaign_architecture.gd`, `test_campaign_screen.gd`, `test_hoth_world.gd`, `test_game_scene.gd`, `test_prep_window.gd`, `test_phase2_integration.gd`.
- Doku: `docs/HOTH_PLANET_CAMPAIGN.md`, `docs/LEVEL_BALANCE.md`, `docs/Holographic_Galaxy_Selection.md`; Fenster-QA 1920×1080 über `tools/qa/run_qa.ps1 -Scenario campaign` (`tools/qa/qa_campaign.gd`, Hologramm-Auswahl mit echten Mausereignissen).

## Menü / Kampagne / Fortschritt / Speichern

- `scripts/ui/main_menu.gd`, `galaxy_selection.gd`, `galaxy_planet_data.gd`, `galaxy_ui_kit.gd`, `hologram_projector.gd`, `planet_carousel.gd`, `planet_projection.gd`, `planet_rotation_controller.gd`, `mission_marker.gd`, `mission_detail_card.gd`, `galaxy_connector.gd`, `galaxy_preview_art.gd`, `scenes/galaxy_selection.tscn`, `scenes/galaxy/*`, `shaders/galaxy_*.gdshader`, `space_backdrop.gd`/`space_fighter.gd`/`star_destroyer.gd`, `scripts/core/campaign_data.gd`, `campaign_progress.gd` (`EB_PROGRESS_PATH` in Tests!), `scripts/ui/display_confirm.gd`/`confirm_dialog.gd`.
- Tests: `test_main_menu.gd`, `test_space_menu.gd`, `test_campaign_architecture.gd`, `test_campaign_screen.gd`, `test_galaxy_selection.gd`, `test_game_settings.gd`.

## Hologramm-Planetenauswahl / neuen Planeten anbinden

- Daten: `scripts/ui/galaxy_planet_data.gd` (`BODIES`: `hoth`, `unknown_02`, `unknown_03`; `planet_profile` inkl. Palette/Look, `markers_for` mit Länge/Breite, `mission_details`, `preview_texture`, `future_slots`); Planetengrunddaten in `scripts/core/campaign_data.gd` (`PLANETS`), Level in `hoth_levels.gd`/`CampaignData.LEVELS`. Neue spielbare Planeten nur nach ausdrücklichem Auftrag; aktuell ist nur Hoth spielbar, die zwei Platzhalter sind reine Projektionen ohne Level/Marker.
- Darstellung: `planet_carousel.gd` (drei Körper, Posen, Flankenlogik, Wechselanimation), `planet_projection.gd` (Kugel, Schalen, Marker-Verankerung, Darstellung), `planet_rotation_controller.gd` (Quaternionen `Qy·Qx·Basis`, Trägheit), `hologram_projector.gd` (Chip/Strahl/Tether), `mission_marker.gd` (Markerzustände), `mission_detail_card.gd` (Karte), `galaxy_connector.gd` (Linie/Retikel/Tooltip), `galaxy_ui_kit.gd` (Design-Kit), `galaxy_selection.gd` (3D-Welt, Zustände `ACTIVATING/OVERVIEW/ZOOMING/ZOOMED/SWITCHING/RETURNING/DEACTIVATING/STARTING`, Layout, Zoom, Start, Eingabe).
- Vorschauen: `assets/galaxy/previews/<level_id>.png` (640×360, echte Levelaufnahme; Fallback `galaxy_preview_art.gd`).
- Freischaltung/Start: `campaign_progress.gd`, `Game._on_campaign_mission_started()`, `HUD.get_end_campaign_button()`.
- Tests: `test_galaxy_selection.gd` (17), `test_campaign_screen.gd` (10), `test_hoth_campaign.gd`, `test_game_scene.gd`, `test_workflow_tools.gd`; vollständige Regression `tools/dev/full_test.ps1`.
- Doku/QA: `docs/Holographic_Galaxy_Selection.md`; Fenster-QA 1920×1080 mit `tools/qa/run_qa.ps1 -Scenario campaign` (`tools/qa/qa_campaign.gd`, 142 Checks, 26 Screenshots).

## Testsystem / Werkzeuge / Dokumentation

- `tests/test_runner.gd`, `tests/test_profiles.json`, `tools/dev/*.ps1`, `tools/qa/*`, `tools/performance/*`, `tools/audio_synth/*`.
- Tests: `test_workflow_tools.gd`; Werkzeuge zusätzlich direkt aufrufen (siehe `TEST_WORKFLOW.md`).
- Doku aktualisieren: `PROJECT_MAP.md` (Auto-Block via `project_report.ps1 -Update`), `TASK_MAP.md` bei neuen Dateien/Auftragsarten, `AGENTS.md` nur bei Regeländerungen.

## Runtime-Performance

- Messen: `tools/performance/run_bench.ps1` (Szenarien `enemies100`, `enemies300`, `combat`, `wave8`; `-NoLod` für A/B).
- Hotspots/Kandidaten: `enemy.gd`/`enemy_visual.gd` (LOD, Posen, Materialien), `game.gd` `_process`/`_update_support_units`/`_update_audio_loops`, `tower.gd` + `targeting.gd`, `projectile_pool.gd`/`projectile.gd`, `combat_fx.gd`.
- Doku: `docs/PERFORMANCE_AUDIT.md`.
