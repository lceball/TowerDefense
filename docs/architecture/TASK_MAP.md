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

## Grafik / Materialien / Shader

- Gemeinsamer Oberflächen-Shader (Facetten, Vertexfarben, dezente Metallabnutzung, AO): `shaders/hardsurface.gdshaderinc` (+ `hardsurface.gdshader`, `_double`, `_nofog`), Presets in `scripts/world/surface_library.gd`. Verbindliche Low-Poly-Art-Direction: `scripts/world/visual_style.gd` (`ART_DIRECTION`, `MATERIAL_TYPES`, `FLAT_SHADING_RULES`, `STYLE_RULES`, `POLY_BUDGET`) und `AGENTS.md`; Details `docs/LOW_POLY_VISUAL_OVERHAUL.md`.
- Low-Poly-Presets: Figuren `clone_armor_lp`, `trooper_lp`, `walker_lp`, `jedi_cloth_lp`, `jedi_skin_lp`, `fig_metal_lp` (zugeordnet in `tower_visual.gd`/`enemy_visual.gd`); Welt/Gebäude/Deko `structure_lp`, `metal_lp`, `wood_lp`, `snow_lp`, `ice_lp`, `snow_bank`, `ice_trim`, `ice_chunk`; Projektor `holo_metal_lp`; Schiffe `hull_sd_lp`, `hull_venator_lp`, `hull_stripe_lp`, `fighter_lp`, `speeder_lp`. Presets ohne Bump, mit `facet_tint`/`facet_edge`.
- Hoth-Welt: `shaders/hoth_snow.gdshader` (+ Hangneigung in Blau aus `hoth_terrain.gd`), `hoth_ice.gdshader`, `hoth_road.gdshader`, `hoth_sky.gdshader`; Licht/Post in `hoth_environment.gd`. Levelthemen/Deko: `level_themes.gd` (Crags für Sperrflächen und Bergketten, keine schwebenden Schneescheiben, keine weißen Tischplatten), `hoth_terrain.gd` (`SnowDrifts`-Dünenrücken, Südstreifen der Kameralinie frei), `hoth_world.gd` (Tor-Felsflächen ruhig), `level_base_sites.gd`, `echo_base.gd`, `route_terminals.gd`.
- Low-Poly-Bausteine: `HothGeometry.add_chamfer_box_basis` (44), `add_rock_chunk_basis` (12), `add_crag`, `build_snow_drift_mesh` (18), dazu `build_cyl_mesh`, `build_torus_mesh`, `add_torus`, `build_icosphere_mesh` (flache Normalen). Godot-Primitive nur noch für shader-getriebene Streak-Blobs in `space_backdrop.gd` und Billboards.
- Projektor/Menü: `scripts/ui/hologram_projector.gd` (Trommeln, Prismen, Chamfer-Meshes, MultiMeshes `DaisArmor`/`DaisBolts`; Logik/Marker/Blase unangetastet), `star_destroyer.gd`, `venator_star_destroyer.gd`, `escort_ship.gd`, `space_fighter.gd`, `sky_speeder.gd`.
- Effekte: `scripts/entities/fx_util.gd` (Lichtpunkt-Textur, HDR-additive Materialien, facettierte Partikelkugeln), `fx_explosion.gd` (facettierte Splitter), `enemy_visual.gd` (Leucht-HDR, Low-Poly-Schutzkuppel), `combat_fx.gd` (Blitzlicht-Pool).
- Tests: `test_hoth_world.gd`, `test_visual_design.gd` (Art-Direction, Presets, neue Geometrie-Helfer), `test_combat_system.gd`, `test_enemy_models.gd`, `test_tower_models.gd`, `test_space_menu.gd`; Fenster-QA `tools/qa/run_qa.ps1 -Scenario art|levels|campaign|smoke` (1920×1080).

## Turmmodell / Bauvorschau / Platzieren

- Vorrat fertiger Turmmodelle (Vorlagen je Typ × Ausführung, Kopien, Wiederverwendung): `scripts/entities/tower_visual_pool.gd` (`prewarm`, `ensure_built`, `acquire`, `release`, Zähler `build_count`/`clone_count`/`reuse_count`/`release_count`), genutzt von `scripts/entities/tower.gd` (`visual_pool`, `_acquire_visual`, `_release_visual`).
- Modellbau und Kopie: `scripts/entities/tower_visual.gd` (`build`, `clone_from`, `_rebind_mesh_materials`, `reset_for_reuse`); Rigs `scripts/entities/character_rig.gd` (`setup`), `scripts/entities/ahsoka_rig.gd` (`duplicate_rebound`, `cancel_actions`). Beim Kopieren werden Meshes und statische Materialien geteilt; Leucht-, Mündungsfeuer- und Klingenmaterialien, CharacterRigs und Ahsoka-Klingenspuren sind eigen.
- Bauvorschau: `scripts/entities/placement_preview.gd` (Geister-Cache, `prewarm`, `get_ghost_visual`, `get_ring_node`; aktives Kind heißt „Ghost“).
- Pipeline-Warm-up nach Grafikwechsel/Schlachtstart: `scripts/game/visual_warmup.gd` (Unter-Viewport, Render-Ebene `1 << 19`, 16 Aufträge), angestoßen von `Game._sync_warmup_signature()` und `start_new_game()` in `scripts/game/game.gd`.
- Tests: `test_visual_warmup.gd`, `test_placement_preview.gd`, `test_tower_models.gd`, `test_character_overhaul.gd`, `test_skill_trees.gd`, `test_abilities.gd`, `test_game_scene.gd`. Messung/Doku: `docs/PERFORMANCE_AUDIT.md` §12, `docs/GRAPHICS_AND_SETTINGS.md` §18.

## Hauptmenü / Weltraum-Kulisse

- Menü: `scripts/ui/main_menu.gd`, `scripts/ui/ui_style.gd` (Menü-Bausteine), `shaders/main_menu_overlay.gdshader`, `scripts/world/space_backdrop.gd` (vier Jäger-Staffeln, Begleitschiffe, Turbolaser/Einschlagsblitze, Absturzschleife mit Feuer, Rauch und Explosion; Hüllen-Funktionen `compute_ship_hull_bounds`, `get_ship_hulls`, `distance_to_ship_hull`, Konstanten `SHIP_CLEARANCE`, `FIGHTER_SEPARATION`, Getter `get_escorts`, `get_crash_ship`, `get_spawned_turbo_laser_total`, `get_spawned_flash_total`).
- Schiffe: `scripts/world/star_destroyer.gd`, `venator_star_destroyer.gd`, `escort_ship.gd` (`EscortShip`: `"consular"`/`"gozanti"`, `setup(kind, damaged)`), `space_fighter.gd`, `sky_speeder.gd` (Low-Poly mit bevelten Boxen, Facettenkuppeln, geodätischen Kabinen, Triebwerksfahnen, Malstil-Overrides).
- Tests: `test_main_menu.gd`, `test_space_menu.gd`, `test_hoth_world.gd`; Fenster-QA `tools/qa/run_qa.ps1 -Scenario smoke|campaign`.

## Einstellung / Grafikoption ergänzen

- Schlüssel/Default/Validierung: `scripts/settings.gd` (`defaults`, `sanitize`, `PRESET_KEYS`, `apply`, `apply_current`).
- Panel: `scripts/ui/settings_panel.gd` (`OPTION_SETS`/`SWITCH_SECTION`, Slider/Schalter).
- Anwendung: `scripts/game/game.gd` (`_apply_runtime`, `apply_graphics_settings`, `_on_settings_applied`), Welt `hoth_world.gd` (`apply_graphics`), `hoth_environment.gd` (`apply_graphics`: SSAO, Glow, Tonemapping, Nebel, Bodendunst, SSR, Schatten), `snow_overlay.gd` (`apply_graphics`), `material_quality.gd`.
- Profilwerte (16): `aa`, `scaling`, `scaling_mode`, `shadows`, `ssao`, `glow`, `fog`, `texture_filter`, `particles`, `snow`, `env_detail`, `decor`, `debanding`, `tonemap`, `height_fog`, `ssr`.
- Doku: `docs/GRAPHICS_AND_SETTINGS.md`.
- Tests: `test_game_settings.gd`, `test_graphics_and_settings_overhaul.gd`, `test_settings_panel.gd`.

## UI-Panel / HUD ändern

- Aufbau/Layout/Zustand: `scripts/ui/hud.gd` (logisches Raster 1280×720, Abschnitte Rucksack, Trupp-Panel, Prep-Fenster, Einsatzlage, Banner, Toasts, Hilfe, End-Overlay), `scripts/ui/ui_style.gd` (Tokens/Theme), `glass_stylebox.gd`.
- Datenlieferung: `scripts/game/game.gd` → HUD-Vertrag (`show_tower_info`, `show_tower_selection`, `show_prep_window`, `set_situation`, `set_wave_preview`, `set_situation_event_text`, `notify_tower_placed`, `show_end_overlay`).
- Weitere Panels: `skill_tree_panel.gd`, `settings_panel.gd`, `main_menu.gd`, `pause_menu.gd`, `galaxy_selection.gd` (+ `galaxy_planet_data.gd`, `galaxy_ui_kit.gd`, `hologram_projector.gd`, `planet_carousel.gd`, `planet_projection.gd`, `planet_rotation_controller.gd`, `planet_mission_route.gd`, `mission_marker.gd`, `mission_detail_card.gd`, `galaxy_connector.gd`), `guide_panel.gd`.
- Doku: `docs/UI_UX_OVERHAUL.md`, `docs/PHASE_2_GAMEPLAY_OVERHAUL.md` (HUD-Regeln).
- Tests: `test_hud.gd`, `test_ui_style.gd`, `test_ui_overhaul.gd`, `test_ui_ux_overhaul.gd`, `test_placement_preview.gd`, `test_prep_window.gd`, `test_settings_panel.gd`.
- Sichtprüfung: **nur bei visuellen Änderungen**, immer 1920×1080 über `tools/qa/run_qa.ps1` (Szenario erweitern) und Screenshots ansehen.

## Neue Route / Wellenrouten

- `scripts/core/route_data.gd` (IDs, Namen, Farben, Bedrohungsstufen, Gruppenzuordnung), `scripts/core/route_style_data.gd` (14 Straßenstile), `scripts/world/route_road_builder.gd` (Straßen-Meshes inkl. Portalanschluss), `scripts/world/route_terminals.gd` (26 levelspezifische Start-/Endbauwerke mit eindeutiger `landmark_family`; `_tunnel_shell` als geschlossene Starttunnel mit Öffnung `half + 0,42`, `_build_end_enclosure` als rückseitiger Zielabschluss, keine Leuchtkugeln am Mündungsrand), `scripts/world/level_base_sites.gd` (eigene Basisanlagen für Level 2–6; Echo Base nur in Level 1 sichtbar), `scripts/world/level_themes.gd` (Kulissen, Dampf-/Schneeschwaden, Rotoren), `scripts/world/hoth_world.gd` (Pfad `Path3D` + `route_visuals.gd`, L1-Höhle mit `CaveShellInner`/`CaveMountain`), `scripts/world/route_visuals.gd` (Straßenbelag + `ThreatIndicators` mit feinen `ThreatEdges` und fünf flächigen Doppel-`ThreatChevrons`; keine `AlertRing*`-Kreise, keine Laternen/Beacons), `wave_manager.gd` (Verteilung), `hud.gd`/`wave_briefing.gd` nur Texte.
- Wegpunkte immer in `scripts/core/hoth_levels.gd` ändern; Start-/Zielportale, `Path3D`-Kurve, Spawn, Straßen und Bedrohungsindikatoren hängen an denselben Wegpunkten. Öffnung muss für den größten Gegner passen (`GameData.px(30) = 0,75 m` Radius).
- Tests: `test_routes_system.gd`, `test_wave_manager.gd`, `test_original_waves_game.gd`, `test_phase2_integration.gd`, `test_hoth_world.gd`, `test_hoth_campaign.gd`, `test_dynamic_events.gd` (Eiszonen). Fenster-QA 1920×1080: `tools/qa/run_qa.ps1 -Scenario levels` (`tools/qa/qa_levels.gd`: Portale, Kurvenkonsistenz, Gegnertypen, Welle 1/Welle 10, Boss, Sieg/Niederlage/Neustart).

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
- Darstellung: `scripts/world/level_themes.gd` (prozedurale Level-Theme-Geometrie), `hoth_terrain.gd` (`relief`, `terrain_seed`, Kamera-Korridor im Süden), `hoth_world.gd` (`apply_level`, Pfadaufbau, L1-Höhle), `galaxy_selection.gd` + `galaxy_planet_data.gd` + `planet_mission_route.gd` + `mission_marker.gd` + `mission_detail_card.gd` (sechs Oberflächenmarker – drei vorn, drei hinten –, fünf Holo-Wegsegmente, Vorschaubilder, Sperrstatus/Fortschritt).
- Routen: `scripts/core/route_data.gd` (`apply_level`/`reset`), `route_style_data.gd`, `route_road_builder.gd`, `route_terminals.gd`, `route_visuals.gd`; HUD zeigt Routen-Zeilen über `_ensure_situation_route_rows`.
- Tests: `test_hoth_campaign.gd` (12 Tests: Daten, Routen, Platzierung, Wellen/Boss/Wirtschaft, Stress/Pool, Ereignisse/Ziele, Freischaltung/Migration, Menü, Schwierigkeitskurve), `test_routes_system.gd`, `test_campaign_architecture.gd`, `test_campaign_screen.gd`, `test_hoth_world.gd`, `test_game_scene.gd`, `test_prep_window.gd`, `test_phase2_integration.gd`.
- Doku: `docs/PLANET_ROTATION_AND_MISSION_ROUTES.md` (Leitdokument 27.12.2026), `docs/HOTH_PLANET_CAMPAIGN.md`, `docs/LEVEL_BALANCE.md`, `docs/Holographic_Galaxy_Selection.md`; Fenster-QA 1920×1080 über `tools/qa/run_qa.ps1 -Scenario campaign` (`tools/qa/qa_campaign.gd`, Hologramm-Auswahl mit echten Mausereignissen) und `-Scenario levels` (`tools/qa/qa_levels.gd`, alle sechs Level inkl. Gameplay, Boss, Sieg, Niederlage, Neustart).

## Menü / Kampagne / Fortschritt / Speichern

- `scripts/ui/main_menu.gd`, `galaxy_selection.gd`, `galaxy_planet_data.gd`, `galaxy_ui_kit.gd`, `hologram_projector.gd`, `planet_carousel.gd`, `planet_projection.gd`, `planet_rotation_controller.gd`, `mission_marker.gd`, `mission_detail_card.gd`, `galaxy_connector.gd`, `galaxy_preview_art.gd`, `scenes/galaxy_selection.tscn`, `scenes/galaxy/*`, `shaders/galaxy_*.gdshader`, `space_backdrop.gd`/`space_fighter.gd`/`star_destroyer.gd`, `scripts/core/campaign_data.gd`, `campaign_progress.gd` (`EB_PROGRESS_PATH` in Tests!), `scripts/ui/display_confirm.gd`/`confirm_dialog.gd`, `scripts/ui/save_slots_panel.gd` (nur Speicher-UI, siehe eigener Abschnitt).
- Tests: `test_main_menu.gd`, `test_space_menu.gd`, `test_campaign_architecture.gd`, `test_campaign_screen.gd`, `test_galaxy_selection.gd`, `test_game_settings.gd`, `test_save_system.gd`.

## Speichersystem / Checkpoints / Rekorde

- Dateien/Validierung/Migration/Backups: `scripts/core/save_manager.gd` (Slots 1–3 unter `user://saves/`, Envelope `save_version = 1`, `validate_envelope`, `sanitize_envelope`, `restore_backup`, `migrate_legacy_if_needed`; Legacy-Kompatibilitätsmodus nur mit `EB_PROGRESS_PATH`).
- Fortschritt/Rekorde: `scripts/core/campaign_progress.gd` (`record_failure`, `record_medal_tier`, `medal_tier_for`, `best_medal_tier/rank`, `best_lives`, `best_time_seconds`, `success_count`/`failure_count`/`attempt_count`, `mission_records`, `apply_mission_records`).
- Einheitenfortschritt im Checkpoint: `scripts/entities/tower_progress.gd` (`to_save_dict`, `sanitize_unlocked`, `restore_from_save`), `scripts/entities/tower.gd` (`restore_progress_from_save`), `scripts/core/wave_manager.gd` (`restore_completed_waves`), `scripts/core/mission_objectives.gd` (`snapshot`/`restore_snapshot`).
- Ablauf/UI: `scripts/game/game.gd` (Save-Integration: `_refresh_menu_save_state`, `_ensure_slot_for_campaign_start`, `_on_continue_pressed`, `_load_and_resume_slot`, Slot-Handler, `_build_checkpoint_snapshot`, `_save_checkpoint_after_wave`, `_on_save_pressed`, `_start_checkpoint_battle`, `_restore_checkpoint_state`, `_restore_tower_from_checkpoint`, Medaillen/Rekorde in `_finish_battle`), `scripts/ui/save_slots_panel.gd`, `main_menu.gd` (`set_save_state`), `pause_menu.gd` (Speichern/Status), `hud.gd` (Speicherindikator, Prep „Checkpoint geladen“, End-Chips), `galaxy_planet_data.gd` (`record_text`).
- Regeln: nur zwischen Wellen speichern; laufende Welle nur vormerken; `CampaignProgress.SAVE_VERSION = 3` und `to_dict()`-Schlüssel nicht ändern; echte Nutzerdaten nie in Tests/QA verwenden (`EB_SAVE_DIR` + `EB_PROGRESS_PATH` isolieren).
- Doku: `docs/CAMPAIGN_SAVE_SYSTEM.md` (Leitdokument), `docs/HOTH_PLANET_CAMPAIGN.md`, `docs/PHASE_2_GAMEPLAY_OVERHAUL.md` §4.3, `docs/UNIT_SKILL_TREES.md` §8.
- Tests/QA: `tests/test_save_system.gd` (9 Tests inkl. Neustart über neue `Game`-Instanzen), `test_galaxy_selection.gd`, `test_main_menu.gd`, `test_hud.gd`, `test_prep_window.gd`, `test_campaign_architecture.gd`; Fenster-QA 1920×1080 `tools/qa/run_qa.ps1 -Scenario save` (`tools/qa/qa_save.gd`, 18 Screenshots).

## Hologramm-Planetenauswahl / neuen Planeten anbinden

- Daten: `scripts/ui/galaxy_planet_data.gd` (`BODIES`: `hoth`, `unknown_02`, `unknown_03`; `planet_profile` inkl. Palette/Look, `markers_for` mit Länge/Breite, `mission_details`, `preview_texture`, `future_slots`); Planetengrunddaten in `scripts/core/campaign_data.gd` (`PLANETS`), Level in `hoth_levels.gd`/`CampaignData.LEVELS`. Neue spielbare Planeten nur nach ausdrücklichem Auftrag; aktuell ist nur Hoth spielbar, die zwei Platzhalter sind reine Projektionen ohne Level/Marker.
- Darstellung: `planet_carousel.gd` (drei Körper auf zyklischem Ring, `_pose_for_slot`, `direction_to`/`last_direction`/`slot_of`, gerichtete Karussell-Drehung mit Rückseiten-Umlauf und Wrap-around), `planet_projection.gd` (Kugel, Schalen, Marker-Verankerung, Darstellung; `OrbitRings` als kamera-zugewandter Halo außerhalb der Scheibe, Weg-Reveal an Marker gekoppelt), `planet_rotation_controller.gd` (kameraausgerichtete Quaternionen `D_neu = Q(UP,dx)·Q(RIGHT,dy)·D_alt`, Weltbasis `V·D·V⁻¹·Basis`, Trägheit 0,36/3,4 rad·s⁻¹/3,4 s⁻¹/0,032), `planet_mission_route.gd` (fünf Slerp-Großkreisbögen, `HALF_WIDTH = 0,019`, `ROUTE_LIFT = 0,020`, Zustandsfarben, `route_crossings()`), `shaders/galaxy_route.gdshader` (Holo-Band mit Energieimpulsen, Tiefentest, Alpha-Blending), `hologram_projector.gd` (Chip/Strahl/Tether), `mission_marker.gd` (Markerzustände), `mission_detail_card.gd` (Karte), `galaxy_connector.gd` (Linie/Retikel/Tooltip), `galaxy_ui_kit.gd` (Design-Kit), `galaxy_selection.gd` (3D-Welt, Zustände `ACTIVATING/OVERVIEW/ZOOMING/ZOOMED/SWITCHING/RETURNING/DEACTIVATING/STARTING`, Layout, Zoom, Start, Eingabe; `DRAG_THRESHOLD = 5 px`, Greif-Faktor `_drag_radians_per_pixel()` (1:1 für den Punkt unter dem Zeiger), Drag ab Marker dreht ohne Auswahl, `_sync_overlays_now()` nach jedem Drag-/Tween-Schritt, Fokus per kürzestem Quaternionenbogen; UI: Steuerungskarte unten links, Wähler mit `VORIGER/NÄCHSTER`, Flankenlabels `CarouselHintLayer`, `‹ SYSTEMANSICHT` im Zoom-Panel).
- Vorschauen: `assets/galaxy/previews/<level_id>.png` (640×360, echte Levelaufnahme; Fallback `galaxy_preview_art.gd`).
- Freischaltung/Start: `campaign_progress.gd`, `Game._on_campaign_mission_started()`, `HUD.get_end_campaign_button()`.
- Tests: `test_galaxy_selection.gd` (18, inkl. `test_planet_drag_keeps_markers_route_rigid_and_rings_as_halo`), `test_campaign_screen.gd` (10), `test_hoth_campaign.gd`, `test_game_scene.gd`, `test_workflow_tools.gd`; vollständige Regression `tools/dev/full_test.ps1`.
- Doku/QA: `docs/Holographic_Galaxy_Selection.md`, `docs/PLANET_ROTATION_AND_MISSION_ROUTES.md`; Fenster-QA 1920×1080 mit `tools/qa/run_qa.ps1 -Scenario campaign` (`tools/qa/qa_campaign.gd`, 27.12.2026: 210 Checks, 37 Screenshots) und `-Scenario levels` (`tools/qa/qa_levels.gd`, 27.12.2026: 465 Checks, 97 Screenshots).

## Hauptquartier / Venator-Brücke / Hauptmenü ändern

- Szene/Overlay: `scenes/headquarters.tscn`, `scripts/ui/headquarters.gd` (`Headquarters`: Top-/Hinweis-Leiste, Hotspots samt Überlappungsvermeidung, Panels Schiff/Besprechung/Einheiten, Signale, Test-Getter, Brücken-Texte, `BridgeOpenFade`/`BridgeAtmosphere`).
- 3D-Welt: `scripts/world/venator_window.gd` (`VenatorWindow`, 2491 Zeilen: gemeinsame Venator-Kommandobrücke für Menü und Hub; 10 Kamera-Anker inkl. `projector` (Zoom auf das Holo-Planetensystem) + `fly_to`/`cancel_flight`, Panoramafenster, Flottenkulisse, Kommandoplattform, Holo-Strategietisch mit animiertem Planetensystem (Hoth, Wüste, Ozean, Gasriese, Mond, Mini-Venator; `get_holo_planet_count()`), Kommandositz, 9 Konsolen, Briefing-/Einheiten-/Schiffsstation, Detail-Pass `_build_detail_pass`, 14 detaillierte Low-Poly-Crew-Figuren mit Idle (~63k Dreiecke; `get_crew_triangle_count()`), 10 Lichter, 3 MultiMeshes, Materialbibliothek, FX), `scripts/world/surface_texture_library.gd` (`SurfaceTextureLibrary`, 769 Zeilen: prozedurale Triplanar-Texturen 64–256 px, Hoth 384×192, Roughness, Planetentexturen, Hülle, Panzer, Boden, Stoff, Displays, Holo und Venator-Außenhaut), `scripts/world/hq_hangar.gd` (`HQHangar`: dünne Hülle um `VenatorWindow`, 4 `TowerVisual` auf den Sockeln, Anker-API, `fly_to_station`, `strategy_table` → `projector`), `scripts/world/hq_ship.gd` (`HQShip`, 406 Zeilen: Venator-Sternenzerstörer mit Außenhaut-Details wie Türmen, Luken, Rippen, Radarspiegeln, Flugdeckmarkierungen; 4 Triebwerke, Drohnen, Navigationslichter, Getter-API wie zuvor).
- Design-System: `scripts/ui/republic_design.gd` (`RepublicDesign`: Farben, Typografie, Abstände, Tempo, StyleBox-Helfer; gilt für Menü, Brücke, Overlay).
- Hauptmenü: `scripts/ui/main_menu.gd` (`MainMenu`: SubViewport-Kulisse, Brückenkonsole, Aktionen, Fokus/Hover, Signal `ui_sound_requested`; Kamerafahrten je Aktion (`ACTION_ANCHORS`), `_flight_locked`-Schutz, Stationspanel für Start (3 Speicherplätze, `slot_continue_requested`/`slot_new_campaign_requested`) und Beenden, `enter_station_view`/`return_to_overview`, Getter `get_current_anchor_id`/`is_station_panel_open`/`is_flight_locked`).
- Ablauf/Anbindung: `scripts/game/game.gd` (`_open_headquarters`, `_hq_context`, `_hq_suggested_level_id`, `_on_hq_*`, `_on_campaign_back`, `_on_end_campaign_pressed`, `_load_and_resume_slot`, `_apply_hq_settings`), `scripts/ui/hud.gd` (End-Knopf „Hauptquartier“), `scripts/audio/audio_defs.gd`/`audio_manager.gd` (Zustand `"hq"`, Layer `hq_generator`/`hq_radar`/`hq_ship`).
- Regeln: HQ speichert nichts und hat keine eigene Progression; alle Daten aus `CampaignProgress`/`GalaxyPlanetData.mission_details()`/`SaveManager.slot_info()`. Strategietisch öffnet nur die bestehende `GalaxySelection` (`_open_campaign(true)`, Zurück über `_galaxy_from_hq`); Missionstart nur über bestehende Freischaltungsprüfung und `start_new_game()`; gesperrte Missionen bleiben gesperrt; keine Schiffs-/Einheiten-Upgrades. Hotspots bleiben im Bild und dürfen sich nicht überlappen; SubViewport/Hangar-Prozess nur bei sichtbarem HQ aktiv. Während einer Kamerafahrt keine zweite Aktion; Rückkehr immer über `overview`. Kopfgeometrie der Crew gehört unter den Kopf-Pivot `Head`; Texturen kommen aus `SurfaceTextureLibrary` (triplanar).
- Tests: `test_headquarters.gd` (8), `test_main_menu.gd` (12, inkl. Kamerafahrt, Stationspanel, Beenden-Bestätigung, beschädigter Slot); betroffene Suiten `test_campaign_screen.gd`, `test_galaxy_selection.gd`, `test_save_system.gd`, `test_game_scene.gd`, `test_phase4_4_qa.gd`, `test_audio_system.gd`, `test_workflow_tools.gd`.
- Doku/QA: `docs/VENATOR_COMMAND_BRIDGE_OVERHAUL.md` (aktuell), `docs/VENATOR_BRIDGE_AND_DESIGN_SYSTEM.md` (Phase-4-Historie), `docs/HEADQUARTERS.md` (Phase-3-Historie); Fenster-QA 1920×1080 `tools/qa/run_qa.ps1 -Scenario menu|hq|save|campaign` (`tools/qa/qa_menu.gd`, `qa_hq.gd`, `qa_save.gd`, `qa_campaign.gd`), Screenshots `docs/screenshots/main_menu_1920x1080/`, `docs/screenshots/venator_bridge_1920x1080/`, Historie `docs/screenshots/hq_1920x1080/`.

## Testsystem / Werkzeuge / Dokumentation

- `tests/test_runner.gd`, `tests/test_profiles.json`, `tools/dev/*.ps1`, `tools/qa/*`, `tools/performance/*`, `tools/audio_synth/*`.
- Tests: `test_workflow_tools.gd`; Werkzeuge zusätzlich direkt aufrufen (siehe `TEST_WORKFLOW.md`).
- Doku aktualisieren: `PROJECT_MAP.md` (Auto-Block via `project_report.ps1 -Update`), `TASK_MAP.md` bei neuen Dateien/Auftragsarten, `AGENTS.md` nur bei Regeländerungen.

## Runtime-Performance

- Messen: `tools/performance/run_bench.ps1` (Szenarien `enemies100`, `enemies300`, `combat`, `wave8`; `-NoLod` für A/B).
- Hotspots/Kandidaten: `enemy.gd`/`enemy_visual.gd` (LOD, Posen, Materialien), `game.gd` `_process`/`_update_support_units`/`_update_audio_loops`, `tower.gd` + `targeting.gd`, `projectile_pool.gd`/`projectile.gd`, `combat_fx.gd`.
- Doku: `docs/PERFORMANCE_AUDIT.md`.
