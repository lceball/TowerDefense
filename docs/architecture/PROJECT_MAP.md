# PROJECT_MAP – Star Fight

Schnellübersicht für Coding-Aufträge. **Immer zuerst hier und in `TASK_MAP.md` nachsehen**, statt das Repository zu durchsuchen. Der automatisch erzeugte Anhang am Ende wird nur bei Bedarf über `tools/dev/project_report.ps1 -Update` aktualisiert.

## Einstieg und Struktur

- **Engine:** Godot 4.8 Stable, GDScript, Forward+, keine Autoloads. Basis-Viewport 1280×720 (`canvas_items`/`expand`), UI skaliert auf 1920×1080 (logisches Raster 1280×720).
- **Hauptszene:** `res://scenes/main.tscn` → `scripts/game/game.gd` (`Game`). Darunter: `HothWorld` (Karte), `CameraRig`, `HUD`, `MainMenu`, `PauseMenu`, `SettingsPanel`, `SkillTreePanel`, `AudioManager` (Kindknoten/Singleton-Instanz).
- **Szenen:** `scenes/main.tscn`, `scenes/enemies/enemy_basic.tscn`, `scenes/towers/*`, `scenes/projectiles/*`, `scenes/ui/*`, `scenes/world/*`, `scenes/galaxy_selection.tscn`, `scenes/galaxy/*` (Hologramm-Projektor, Planet, Marker, Detailkarte).
- **Assets:** `assets/audio/` (109 Eigenproduktionen), `assets/galaxy/previews/` (sechs echte Levelaufnahmen 640×360), `shaders/` (inkl. `galaxy_*.gdshader`), `docs/screenshots/` (Belege), `icon.svg`.

| Ordner | Inhalt |
|---|---|
| `scripts/core/` | Reine Spielregeln/Daten: `game_data.gd`, `combat.gd`, `economy.gd`, `targeting.gd`, `placement_rules.gd`, `wave_manager.gd`, `node_pool.gd`, `projectile_pool.gd`, `ability_data.gd`, `synergy_data.gd`, `skill_tree_defs.gd`, `skill_trees.gd`, `campaign_data.gd`, `campaign_progress.gd`, `hoth_levels.gd` (sechs Level), `route_data.gd`, `dynamic_event_manager.gd`, `mission_objectives.gd`, `enemy_faction_data.gd`, `material_quality.gd` |
| `scripts/game/` | `game.gd` (zentraler Ablauf), `camera_rig.gd`, `wave_briefing.gd` (reine Vorschau-/Textaufbereitung) |
| `scripts/entities/` | `tower.gd`, `tower_visual.gd`, `tower_progress.gd`, `ahsoka_rig.gd`, `character_rig.gd`, `character_anim.gd`, `char_models.gd`, `enemy.gd`, `enemy_visual.gd`, `enemy_geo.gd`, `enemy_model*.gd`, `enemy_models.gd`, `projectile.gd`, `combat_fx.gd`, `fx_*.gd`, `placement_preview.gd` |
| `scripts/world/` | `hoth_world.gd`, `hoth_terrain.gd`, `level_themes.gd` (6 Level-Themen), `hoth_environment.gd`, `hoth_weather.gd`, `echo_base.gd`, `route_visuals.gd`, `route_road_builder.gd`, `route_terminals.gd`, `event_visuals.gd`, `hoth_geometry.gd`, `surface_library.gd`, `visual_style.gd`, Weltraum-Deko (`space_*`, `star_destroyer.gd`, `sky_speeder.gd`) |
| `scripts/ui/` | `hud.gd`, `skill_tree_panel.gd`, `settings_panel.gd`, `main_menu.gd`, `pause_menu.gd`, `galaxy_selection.gd` (Hologramm-Auswahl), `galaxy_planet_data.gd`, `hologram_projector.gd`, `planet_projection.gd`, `mission_marker.gd`, `mission_detail_card.gd`, `galaxy_connector.gd`, `galaxy_preview_art.gd`, `guide_panel.gd`, `ui_style.gd`, `glass_stylebox.gd`, Helfer (`ui_icon.gd`, `unit_portrait.gd`, `gradient_label.gd`, `hud_progress_bar.gd`, `snow_overlay.gd`, Dialoge) |
| `scripts/audio/` | `audio_defs.gd` (Busse/Ereignisse/Schleifen/Musik), `audio_manager.gd` |
| `scripts/settings.gd` | `GameSettings`: Defaults, Validierung, Profile, Laden/Speichern, Anwenden |
| `tests/` | Headless-Suiten `test_*.gd` + `test_runner.gd` + `test_profiles.json` |
| `tools/` | `dev/` (Workflow), `qa/` (Fenster-QA 1920×1080), `performance/` (Benchmark), `audio_synth/` (C#-Synthesizer) |
| `docs/` | Fachdokumente; Architektur unter `docs/architecture/`, Workflow unter `docs/development/` |

## Aufgabe → zuständiges System → Tests

| Aufgabe | Zuständige Dateien | Zugehörige Tests |
|---|---|---|
| Gegnerbewegung, Gegner-Gameplay | `scripts/entities/enemy.gd`, `scripts/core/game_data.gd`, `scripts/core/route_data.gd`, `scripts/core/node_pool.gd` | `test_enemy.gd`, `test_new_enemies.gd`, `test_boss_phases.gd`, `test_routes_system.gd` |
| Gegnerdarstellung, -modelle, Gang | `enemy_visual.gd`, `enemy_geo.gd`, `enemy_model_*.gd`, `enemy_models.gd`, `enemy_faction_data.gd` | `test_enemy_models.gd`, `test_enemy_gait_and_atat_neck.gd`, `test_enemy_factions.gd` |
| Türme, Kampf, Projektile, Targeting | `tower.gd`, `tower_visual.gd`, `projectile.gd`, `scripts/core/combat.gd`, `targeting.gd`, `projectile_pool.gd`, `combat_fx.gd` | `test_tower.gd`, `test_tower_models.gd`, `test_combat_system.gd`, `test_targeting.gd`, `test_projectile_pool.gd` |
| Aktive Spezialfähigkeiten | `scripts/core/ability_data.gd`, `Game` (Fähigkeitsbereich), `hud.gd` | `test_abilities.gd`, `test_phase4_4_qa.gd` |
| Synergien | `scripts/core/synergy_data.gd`, `Game._recompute_synergies`, `tower.gd` | `test_synergies.gd`, `test_skill_tree_integration.gd` |
| Skill Tree, XP, Fortschritt | `skill_tree_defs.gd`, `skill_trees.gd`, `tower_progress.gd`, `skill_tree_panel.gd`, `Game`-Skill-Brücke | `test_skill_trees.gd`, `test_skill_master.gd`, `test_skill_tree_integration.gd` |
| Wellen, Bosse, Vorbereitung | `wave_manager.gd`, `game_data.gd` (`WAVES`), `Game` (Wellen-/Prep-Bereich), `wave_briefing.gd` | `test_wave_manager.gd`, `test_original_waves_game.gd`, `test_boss_phases.gd`, `test_prep_window.gd` |
| Routen | `route_data.gd`, `route_style_data.gd` (14 Straßenstile), `route_road_builder.gd`, `route_terminals.gd` (Start-/Endportale), `route_visuals.gd`, `hoth_world.gd`, `Game`-Routenanzeige | `test_routes_system.gd`, `test_phase2_integration.gd` |
| Dynamische Ereignisse | `dynamic_event_manager.gd`, `event_visuals.gd`, `Game`-Ereignis-Handler | `test_dynamic_events.gd`, `test_phase2_integration.gd` |
| Missionsziele | `mission_objectives.gd`, `campaign_progress.gd`, `Game`-Ziel-Handler | `test_mission_objectives.gd`, `test_phase2_integration.gd` |
| Wirtschaft, Platzierung, Verkauf | `economy.gd`, `placement_rules.gd`, `placement_preview.gd`, `Game`-Baubereich | `test_economy.gd`, `test_placement_rules.gd`, `test_placement_preview.gd` |
| HUD, Rucksack, Panels | `hud.gd`, `ui_style.gd`, `glass_stylebox.gd`, UI-Helfer | `test_hud.gd`, `test_ui_overhaul.gd`, `test_ui_style.gd`, `test_ui_ux_overhaul.gd` |
| Menüs, Kampagne, Pause | `main_menu.gd`, `pause_menu.gd`, `galaxy_selection.gd`, `galaxy_planet_data.gd`, `hologram_projector.gd`, `planet_projection.gd`, `mission_marker.gd`, `mission_detail_card.gd`, `galaxy_connector.gd`, `campaign_data.gd`, `campaign_progress.gd` | `test_main_menu.gd`, `test_space_menu.gd`, `test_campaign_architecture.gd`, `test_campaign_screen.gd`, `test_galaxy_selection.gd` |
| Hoth-Kampagne (6 Level) | `hoth_levels.gd`, `level_themes.gd`, `campaign_data.gd`, `campaign_progress.gd` (v3), `route_data.gd`, `route_style_data.gd`, `route_road_builder.gd`, `route_terminals.gd`, `hoth_world.gd` (`apply_level`), `galaxy_selection.gd`, `galaxy_planet_data.gd`, `game.gd` (`start_new_game`) | `test_hoth_campaign.gd`, `test_routes_system.gd`, `test_campaign_architecture.gd`, `test_campaign_screen.gd`, `test_galaxy_selection.gd` |
| Einstellungen, Grafik | `scripts/settings.gd`, `settings_panel.gd`, `Game`-Einstellungsbereich, `material_quality.gd` | `test_game_settings.gd`, `test_graphics_and_settings_overhaul.gd`, `test_settings_panel.gd` |
| Audio | `audio_defs.gd`, `audio_manager.gd`, `Game._update_audio_loops` | `test_audio_system.gd` |
| Welt, Hoth, Kamera | `hoth_world.gd`, `hoth_terrain.gd`, `hoth_environment.gd`, `hoth_weather.gd`, `camera_rig.gd`, `snow_overlay.gd` | `test_hoth_world.gd`, `test_snow_overlay.gd`, `test_orbit_camera.gd`, `test_visual_design.gd` |
| Figuren/Rigs | `character_rig.gd`, `character_anim.gd`, `char_models.gd`, `ahsoka_rig.gd` | `test_character_overhaul.gd`, `test_character_overhaul.gd` |
| Pools/Speicher | `node_pool.gd`, `projectile_pool.gd` | `test_node_pool.gd`, `test_projectile_pool.gd` |
| Entwicklungswerkzeuge | `tests/test_runner.gd`, `tests/test_profiles.json`, `tools/dev/*`, `tools/qa/*`, `tools/performance/*` | `test_workflow_tools.gd` + `tools/dev/*.ps1` |

## Zentrale Datenstrukturen

- `GameData`: `TOWER_ORDER`, `ENEMY_ORDER`, `TOWERS`, `ENEMIES`, `WAVES` (10 Wellen, 268 Gegner, Gruppen mit `route`/`routes`), `tower_stats()`, `enemy_health_multiplier()`, `wave_start_bonus()`.
- `AbilityData.DEFS` (4 aktive Fähigkeiten), `SynergyData.DEFS` (4 Synergien), `SkillTreeDefs` (4 × 30 Knoten) + `SkillTrees` (Regeln/Caps/Texte), `RouteData`, `DynamicEventManager.DEFS`, `MissionObjectives.DEFS`, `EnemyFactionData`, `CampaignData`, `CampaignProgress`.
- `Tower.progress: TowerProgress` (Instanz-Fortschritt), `Tower._recompute_stats()` als einziger Wertberechnungspfad.

## Dokumente (wann lesen)

- `docs/architecture/TASK_MAP.md` – konkrete Dateiliste je Auftragsart.
- `docs/architecture/DEPENDENCY_MAP.md` – Datenflüsse und Kopplung.
- `docs/architecture/CODE_GUIDELINES.md` – Detailregeln (Skill Tree, Phase 2, UI/HUD, Grafik, Settings, Performance).
- `docs/development/AI_WORKFLOW.md`, `TEST_WORKFLOW.md` – Arbeitsweise, Teststufen, Tools.
- `docs/UNIT_SKILL_TREES.md`, `UPGRADE_SYSTEM_CLEANUP.md` – Skill Tree.
- `docs/Holographic_Galaxy_Selection.md` – Neubau der holografischen Planetenauswahl (Design, Projektor, drei Planeten inkl. Platzhalter, Rotation, Wechsel, Marker, Linie, Karte, Start, QA).
- `docs/PHASE_2_GAMEPLAY_OVERHAUL.md` – Routen, Ereignisse, Ziele, Prep.
- `docs/UI_UX_OVERHAUL.md` – HUD/Rucksack/Layout.
- `docs/AUDIO_SYSTEM.md`, `GRAPHICS_AND_SETTINGS.md`, `PERFORMANCE_AUDIT.md`.
- `PROJECT_STATUS.md` – Phasenstand und Verifikation; `AGENTS.md` – Kernregeln.

<!-- AUTO:PROJECT_MAP:START -->
<!-- This block is generated by tools/dev/project_report.ps1. Do not edit manually. -->
_Stand: 2026-12-27 02:18 (automatisch erzeugt)_

**Kennzahlen:** 97 Skripte (51493 Zeilen), 11 Szenen, 50 Testsuiten, 21 Doku-Dateien, 13 Tool-Dateien. Autoloads: keine (project.godot).

**Skripte nach Ordner**

| Ordner | Dateien | Zeilen |
|---|---:|---:|
| `scripts/core/` | 21 | 5826 |
| `scripts/game/` | 3 | 4327 |
| `scripts/entities/` | 25 | 11618 |
| `scripts/ui/` | 27 | 19078 |
| `scripts/world/` | 18 | 8665 |
| `scripts/audio/` | 2 | 1222 |
| `scripts/` (Wurzel) | 1 | 757 |

**Grosse Skripte (mehr als 500 Zeilen)**

| Skript | Zeilen |
|---|---:|
| `scripts/ui/hud.gd` | 3760 |
| `scripts/game/game.gd` | 3581 |
| `scripts/ui/galaxy_selection.gd` | 3220 |
| `scripts/ui/skill_tree_panel.gd` | 2271 |
| `scripts/entities/enemy_visual.gd` | 1529 |
| `scripts/entities/ahsoka_rig.gd` | 1418 |
| `scripts/world/hoth_world.gd` | 1346 |
| `scripts/ui/ui_style.gd` | 1309 |
| `scripts/ui/settings_panel.gd` | 1276 |
| `scripts/core/hoth_levels.gd` | 1185 |
| `scripts/entities/enemy.gd` | 1068 |
| `scripts/audio/audio_manager.gd` | 1029 |
| `scripts/entities/tower.gd` | 964 |
| `scripts/entities/tower_visual.gd` | 906 |
| `scripts/settings.gd` | 757 |
| `scripts/world/hoth_geometry.gd` | 747 |
| `scripts/entities/char_models.gd` | 735 |
| `scripts/ui/main_menu.gd` | 732 |
| `scripts/world/echo_base.gd` | 727 |
| `scripts/entities/projectile.gd` | 715 |
| `scripts/ui/planet_projection.gd` | 668 |
| `scripts/world/level_themes.gd` | 654 |
| `scripts/entities/character_anim.gd` | 629 |
| `scripts/world/route_terminals.gd` | 625 |
| `scripts/core/skill_trees.gd` | 619 |
| `scripts/game/camera_rig.gd` | 618 |
| `scripts/core/game_data.gd` | 602 |
| `scripts/world/hoth_terrain.gd` | 598 |
| `scripts/ui/mission_detail_card.gd` | 574 |
| `scripts/ui/hologram_projector.gd` | 561 |
| `scripts/ui/galaxy_preview_art.gd` | 560 |
| `scripts/world/star_destroyer.gd` | 510 |
| `scripts/world/space_backdrop.gd` | 503 |

**Szenen**

- `scenes/enemies/enemy_basic.tscn` (43 Zeilen)
- `scenes/galaxy/hologram_projector.tscn` (6 Zeilen)
- `scenes/galaxy/mission_detail_card.tscn` (6 Zeilen)
- `scenes/galaxy/mission_marker.tscn` (6 Zeilen)
- `scenes/galaxy/planet_projection.tscn` (6 Zeilen)
- `scenes/galaxy_selection.tscn` (7 Zeilen)
- `scenes/main.tscn` (75 Zeilen)
- `scenes/projectiles/projectile_basic.tscn` (6 Zeilen)
- `scenes/towers/tower_basic.tscn` (18 Zeilen)
- `scenes/ui/hud.tscn` (6 Zeilen)
- `scenes/world/hoth_world.tscn` (8 Zeilen)

**Testsuiten (50) und Testmethoden**

| Suite | Tests | Module laut test_profiles.json |
|---|---:|---|
| `test_abilities` | 8 | combat, abilities |
| `test_audio_system` | 17 | audio, settings |
| `test_boss_phases` | 6 | enemy, waves |
| `test_campaign_architecture` | 6 | core, campaign, progression |
| `test_campaign_screen` | 10 | campaign, progression, ui |
| `test_character_overhaul` | 13 | visual |
| `test_combat_system` | 19 | enemy, combat |
| `test_dynamic_events` | 9 | routes, events, objectives |
| `test_economy` | 8 | core, placement |
| `test_enemy` | 7 | enemy |
| `test_enemy_factions` | 7 | enemy |
| `test_enemy_gait_and_atat_neck` | 9 | enemy |
| `test_enemy_models` | 14 | enemy, visual |
| `test_galaxy_selection` | 17 | campaign, ui |
| `test_game_data` | 12 | core |
| `test_game_scene` | 26 | enemy, world, placement |
| `test_game_settings` | 16 | audio, settings |
| `test_graphics_and_settings_overhaul` | 19 | settings |
| `test_hoth_campaign` | 12 | core, campaign, progression, waves, routes, events, objectives, world, ui |
| `test_hoth_world` | 12 | world |
| `test_hud` | 14 | abilities, progression, routes, events, ui, placement |
| `test_main_menu` | 6 | settings, ui |
| `test_mission_objectives` | 4 | objectives |
| `test_new_enemies` | 10 | enemy |
| `test_node_pool` | 6 | core |
| `test_orbit_camera` | 11 | world |
| `test_original_waves_game` | 6 | waves, routes |
| `test_phase2_integration` | 4 | campaign, events, objectives |
| `test_phase4_4_qa` | 9 | enemy, combat, abilities, audio |
| `test_placement_preview` | 4 | ui, placement |
| `test_placement_rules` | 7 | placement |
| `test_prep_window` | 6 | waves, events, ui |
| `test_projectile_pool` | 5 | core, combat |
| `test_routes_system` | 8 | waves, routes, events |
| `test_settings_panel` | 19 | settings, ui |
| `test_skill_master` | 5 | progression |
| `test_skill_tree_integration` | 10 | abilities, progression |
| `test_skill_trees` | 14 | progression |
| `test_snow_overlay` | 4 | world, visual |
| `test_space_menu` | 6 | ui |
| `test_synergies` | 10 | combat, abilities |
| `test_targeting` | 5 | core, combat |
| `test_tower` | 7 | combat |
| `test_tower_models` | 18 | combat, visual |
| `test_ui_overhaul` | 9 | ui |
| `test_ui_style` | 6 | ui |
| `test_ui_ux_overhaul` | 16 | ui |
| `test_visual_design` | 8 | world, visual |
| `test_wave_manager` | 15 | core, waves, routes |
| `test_workflow_tools` | 8 | workflow |

**Dokumentation**

- `docs/ABSCHLUSSBERICHT_4_4.md` (220 Zeilen)
- `docs/ABSCHLUSSBERICHT_CHARACTER_OVERHAUL.md` (160 Zeilen)
- `docs/ABSCHLUSSBERICHT_GAME_OVERHAUL.md` (477 Zeilen)
- `docs/ABSCHLUSSBERICHT_VISUAL.md` (151 Zeilen)
- `docs/architecture/ARCHITECTURE_AUDIT.md` (90 Zeilen)
- `docs/architecture/CODE_GUIDELINES.md` (90 Zeilen)
- `docs/architecture/DEPENDENCY_MAP.md` (64 Zeilen)
- `docs/architecture/PROJECT_MAP.md` (268 Zeilen)
- `docs/architecture/TASK_MAP.md` (127 Zeilen)
- `docs/AUDIO_SYSTEM.md` (511 Zeilen)
- `docs/development/AI_WORKFLOW.md` (102 Zeilen)
- `docs/development/TEST_WORKFLOW.md` (104 Zeilen)
- `docs/GRAPHICS_AND_SETTINGS.md` (477 Zeilen)
- `docs/Holographic_Galaxy_Selection.md` (276 Zeilen)
- `docs/HOTH_PLANET_CAMPAIGN.md` (464 Zeilen)
- `docs/LEVEL_BALANCE.md` (268 Zeilen)
- `docs/PERFORMANCE_AUDIT.md` (324 Zeilen)
- `docs/PHASE_2_GAMEPLAY_OVERHAUL.md` (516 Zeilen)
- `docs/UI_UX_OVERHAUL.md` (778 Zeilen)
- `docs/UNIT_SKILL_TREES.md` (467 Zeilen)
- `docs/UPGRADE_SYSTEM_CLEANUP.md` (311 Zeilen)

**Werkzeuge**

- `tools/dev/changed_files.ps1`
- `tools/dev/common.ps1`
- `tools/dev/full_test.ps1`
- `tools/dev/module_test.ps1`
- `tools/dev/project_report.ps1`
- `tools/dev/quick_check.ps1`
- `tools/dev/select_tests.ps1`
- `tools/performance/bench_runtime.gd`
- `tools/performance/run_bench.ps1`
- `tools/qa/qa_base.gd`
- `tools/qa/qa_campaign.gd`
- `tools/qa/qa_smoke.gd`
- `tools/qa/run_qa.ps1`

**Erkannte Skript-Abhaengigkeiten (preload/load mit `res://`)**

| Skript | Referenziert |
|---|---|
| `scripts/core/skill_trees.gd` | scripts/core/skill_tree_defs.gd |
| `scripts/entities/ahsoka_rig.gd` | scripts/world/hoth_geometry.gd |
| `scripts/entities/char_models.gd` | scripts/world/hoth_geometry.gd |
| `scripts/entities/enemy_visual.gd` | scripts/world/surface_library.gd |
| `scripts/entities/placement_preview.gd` | shaders/placement_outline.gdshader |
| `scripts/entities/projectile.gd` | scripts/world/surface_library.gd |
| `scripts/entities/tower_visual.gd` | scripts/world/surface_library.gd, scripts/entities/ahsoka_rig.gd |
| `scripts/game/game.gd` | scenes/towers/tower_basic.tscn, scenes/enemies/enemy_basic.tscn, scripts/ui/pause_menu.gd, scripts/ui/guide_panel.gd, scripts/entities/placement_preview.gd, scripts/world/space_backdrop.gd, scenes/galaxy_selection.tscn, scripts/ui/skill_tree_panel.gd |
| `scripts/ui/galaxy_preview_art.gd` | scripts/world/hoth_geometry.gd |
| `scripts/ui/galaxy_selection.gd` | scenes/galaxy/planet_projection.tscn, scenes/galaxy/hologram_projector.tscn, scenes/galaxy/mission_detail_card.tscn, shaders/galaxy_backdrop.gdshader, shaders/galaxy_projector_beam.gdshader |
| `scripts/ui/hologram_projector.gd` | shaders/galaxy_projector_beam.gdshader |
| `scripts/ui/planet_carousel.gd` | scenes/galaxy/planet_projection.tscn |
| `scripts/ui/planet_projection.gd` | scenes/galaxy/mission_marker.tscn, shaders/galaxy_holo_grid.gdshader, shaders/galaxy_clouds.gdshader, shaders/galaxy_atmosphere.gdshader |
| `scripts/world/echo_base.gd` | scripts/world/surface_library.gd, shaders/hoth_flag.gdshader |
| `scripts/world/hoth_environment.gd` | shaders/hoth_sky.gdshader |
| `scripts/world/hoth_terrain.gd` | scripts/world/surface_library.gd, shaders/hoth_snow.gdshader, shaders/hoth_ice.gdshader |
| `scripts/world/hoth_world.gd` | scripts/world/surface_library.gd, shaders/hoth_road.gdshader, shaders/hoth_road_drift.gdshader, scripts/world/level_themes.gd |
| `scripts/world/level_themes.gd` | scripts/world/surface_library.gd |
| `scripts/world/route_road_builder.gd` | scripts/world/surface_library.gd, shaders/hoth_road.gdshader, shaders/hoth_road_drift.gdshader |
| `scripts/world/route_terminals.gd` | scripts/world/surface_library.gd |
| `scripts/world/route_visuals.gd` | scripts/world/surface_library.gd, shaders/hoth_road.gdshader |
| `scripts/world/sky_speeder.gd` | scripts/world/surface_library.gd |
| `scripts/world/space_backdrop.gd` | scripts/world/star_destroyer.gd, scripts/world/venator_star_destroyer.gd, scripts/world/space_fighter.gd, shaders/space_planet.gdshader, shaders/space_streak.gdshader, scripts/world/hoth_geometry.gd, scripts/world/surface_library.gd |
| `scripts/world/space_fighter.gd` | scripts/world/surface_library.gd |
| `scripts/world/star_destroyer.gd` | scripts/world/surface_library.gd |
| `scripts/world/surface_library.gd` | shaders/hardsurface.gdshader, shaders/hardsurface_nofog.gdshader, shaders/hardsurface_double.gdshader |
| `scripts/world/venator_star_destroyer.gd` | scripts/world/surface_library.gd |

<!-- AUTO:PROJECT_MAP:END -->
