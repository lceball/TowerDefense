# PROJECT_MAP – Star Fight

Schnellübersicht für Coding-Aufträge. **Immer zuerst hier und in `TASK_MAP.md` nachsehen**, statt das Repository zu durchsuchen. Der automatisch erzeugte Anhang am Ende wird nur bei Bedarf über `tools/dev/project_report.ps1 -Update` aktualisiert.

## Einstieg und Struktur

- **Engine:** Godot 4.8 Stable, GDScript, Forward+, keine Autoloads. Basis-Viewport 1280×720 (`canvas_items`/`expand`), UI skaliert auf 1920×1080 (logisches Raster 1280×720).
- **Hauptszene:** `res://scenes/main.tscn` → `scripts/game/game.gd` (`Game`). Darunter: `HothWorld` (Karte), `CameraRig`, `HUD`, `MainMenu`, `PauseMenu`, `SettingsPanel`, `SkillTreePanel`, `AudioManager` (Kindknoten/Singleton-Instanz), `Headquarters` (CanvasLayer 31, Phase 3).
- **Szenen:** `scenes/main.tscn`, `scenes/enemies/enemy_basic.tscn`, `scenes/towers/*`, `scenes/projectiles/*`, `scenes/ui/*`, `scenes/world/*`, `scenes/galaxy_selection.tscn`, `scenes/galaxy/*` (Hologramm-Projektor, Planet, Marker, Detailkarte), `scenes/headquarters.tscn` (Hauptquartier, eigene 3D-Welt im SubViewport).
- **Assets:** `assets/audio/` (109 Eigenproduktionen), `assets/galaxy/previews/` (sechs echte Levelaufnahmen 640×360), `shaders/` (inkl. `galaxy_*.gdshader`), `docs/screenshots/` (Belege), `icon.svg`.

| Ordner | Inhalt |
|---|---|
| `scripts/core/` | Reine Spielregeln/Daten: `game_data.gd`, `combat.gd`, `economy.gd`, `targeting.gd`, `placement_rules.gd`, `wave_manager.gd`, `node_pool.gd`, `projectile_pool.gd`, `ability_data.gd`, `synergy_data.gd`, `skill_tree_defs.gd`, `skill_trees.gd`, `campaign_data.gd`, `campaign_progress.gd`, `save_manager.gd` (Slots/Validierung/Migration), `hoth_levels.gd` (sechs Level), `route_data.gd`, `dynamic_event_manager.gd`, `mission_objectives.gd`, `enemy_faction_data.gd`, `material_quality.gd` |
| `scripts/game/` | `game.gd` (zentraler Ablauf), `camera_rig.gd`, `wave_briefing.gd` (reine Vorschau-/Textaufbereitung) |
| `scripts/entities/` | `tower.gd`, `tower_visual.gd`, `tower_progress.gd`, `ahsoka_rig.gd`, `character_rig.gd`, `character_anim.gd`, `char_models.gd`, `enemy.gd`, `enemy_visual.gd`, `enemy_geo.gd`, `enemy_model*.gd`, `enemy_models.gd`, `projectile.gd`, `combat_fx.gd`, `fx_*.gd`, `placement_preview.gd` |
| `scripts/world/` | `hoth_world.gd`, `hoth_terrain.gd`, `level_themes.gd` (6 Level-Themen), `hoth_environment.gd`, `hoth_weather.gd`, `echo_base.gd`, `route_visuals.gd`, `route_road_builder.gd`, `route_terminals.gd`, `event_visuals.gd`, `hoth_geometry.gd`, `surface_library.gd`, `visual_style.gd`, `hq_hangar.gd` (Venator-Kommandobrücke, API/Name aus Phase 3), `hq_ship.gd` (`HQShip`: Venator-Sternenzerstörer), `venator_window.gd` (`VenatorWindow`: gemeinsame Venator-Kommandobrücke für Hauptmenü (SubViewport, Kamerafahrten) und HQ-Hub), `surface_texture_library.gd` (`SurfaceTextureLibrary`: prozedurale Oberflächentexturen, gecacht), Weltraum-Deko (`space_*`, `star_destroyer.gd`, `sky_speeder.gd`) |
| `scripts/ui/` | `hud.gd`, `skill_tree_panel.gd`, `settings_panel.gd`, `main_menu.gd` (SubViewport-Kulisse, Brückenkonsole), `republic_design.gd` (`RepublicDesign`: Design-System), `pause_menu.gd`, `headquarters.gd` (HQ-Overlay/Hotspots/Panels), `save_slots_panel.gd` (Speicherplatz-Auswahl), `galaxy_selection.gd` (Hologramm-Auswahl), `galaxy_planet_data.gd`, `hologram_projector.gd`, `planet_projection.gd`, `planet_rotation_controller.gd` (kameraausgerichtete Quaternionen-Rotation), `planet_mission_route.gd` (fünf Holo-Wegsegmente), `mission_marker.gd`, `mission_detail_card.gd`, `galaxy_connector.gd`, `galaxy_preview_art.gd`, `guide_panel.gd`, `ui_style.gd`, `glass_stylebox.gd`, Helfer (`ui_icon.gd`, `unit_portrait.gd`, `gradient_label.gd`, `hud_progress_bar.gd`, `snow_overlay.gd`, Dialoge) |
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
| Routen | `route_data.gd`, `route_style_data.gd` (14 Straßenstile), `route_road_builder.gd`, `route_terminals.gd` (26 levelspezifische Start-/Endbauwerke, geschlossene Tunnelhülle, rückseitig geschlossene Zielanlagen, `landmark_family`), `level_base_sites.gd` (`LevelBaseSites`: eigene Basisanlage für Level 2–6, Echo Base nur Level 1), `level_themes.gd` (Kulissen, Dampf-/Schneeschwaden, Rotoren, ohne Laternen an der Strecke), `route_visuals.gd` (Straßenbelag, `ThreatIndicators` mit `ThreatEdges`/`ThreatChevrons` statt `AlertRing*`), `hoth_world.gd`, `Game`-Routenanzeige | `test_routes_system.gd`, `test_phase2_integration.gd`, `test_hoth_campaign.gd` |
| Dynamische Ereignisse | `dynamic_event_manager.gd`, `event_visuals.gd`, `Game`-Ereignis-Handler | `test_dynamic_events.gd`, `test_phase2_integration.gd` |
| Missionsziele | `mission_objectives.gd`, `campaign_progress.gd`, `Game`-Ziel-Handler | `test_mission_objectives.gd`, `test_phase2_integration.gd` |
| Wirtschaft, Platzierung, Verkauf | `economy.gd`, `placement_rules.gd`, `placement_preview.gd`, `Game`-Baubereich | `test_economy.gd`, `test_placement_rules.gd`, `test_placement_preview.gd` |
| HUD, Rucksack, Panels | `hud.gd`, `ui_style.gd`, `glass_stylebox.gd`, UI-Helfer | `test_hud.gd`, `test_ui_overhaul.gd`, `test_ui_style.gd`, `test_ui_ux_overhaul.gd` |
| Hauptquartier / Venator-Brücke (Phase 5) | `scenes/headquarters.tscn`, `scripts/ui/headquarters.gd`, `scripts/world/hq_hangar.gd`, `scripts/world/hq_ship.gd`, `Game`-HQ-Bereich (`_open_headquarters`, `_hq_*`, `_apply_hq_settings`), `audio_defs.gd`/`audio_manager.gd` (Zustand `"hq"`) | `test_headquarters.gd`, betroffene `test_campaign_screen.gd`, `test_galaxy_selection.gd`, `test_save_system.gd`, `test_game_scene.gd`, `test_phase4_4_qa.gd`, `test_audio_system.gd`; QA `hq`, `save`, `campaign` (1920×1080) |
| Menüs, Kampagne, Pause | `main_menu.gd` (Kulisse `venator_window.gd`), `pause_menu.gd`, `galaxy_selection.gd`, `galaxy_planet_data.gd`, `hologram_projector.gd`, `planet_projection.gd`, `planet_rotation_controller.gd`, `planet_mission_route.gd`, `mission_marker.gd`, `mission_detail_card.gd`, `galaxy_connector.gd`, `campaign_data.gd`, `campaign_progress.gd` | `test_main_menu.gd`, `test_space_menu.gd`, `test_campaign_architecture.gd`, `test_campaign_screen.gd`, `test_galaxy_selection.gd` |
| Speichern, Laden, Slots, Rekorde | `save_manager.gd`, `campaign_progress.gd`, `save_slots_panel.gd`, `Game`-Speicherbereich, `pause_menu.gd`, `main_menu.gd`, `hud.gd` (Speicherindikator), `tower_progress.gd` | `test_save_system.gd`, `test_main_menu.gd`, `test_galaxy_selection.gd`, `test_hud.gd`; QA `save` (1920×1080) |
| Hoth-Kampagne (6 Level) | `hoth_levels.gd`, `level_themes.gd`, `campaign_data.gd`, `campaign_progress.gd` (v3), `route_data.gd`, `route_style_data.gd`, `route_road_builder.gd`, `route_terminals.gd` (Tunnelhüllen/Zielabschluss), `route_visuals.gd` (Bedrohungskanten/-chevrons), `hoth_world.gd` (`apply_level`, L1-Höhle), `galaxy_selection.gd`, `galaxy_planet_data.gd`, `planet_mission_route.gd` (Holo-Weg), `game.gd` (`start_new_game`) | `test_hoth_campaign.gd`, `test_routes_system.gd`, `test_campaign_architecture.gd`, `test_campaign_screen.gd`, `test_galaxy_selection.gd` |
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
- `docs/PLANET_ROTATION_AND_MISSION_ROUTES.md` – Runde 27.12.2026: kameraausgerichtete Quaternionen-Rotation, neue Hoth-Marker (3 vorn/3 hinten), kreuzungsfreier Holo-Missionsweg, alle 14 Gegnerrouten, Start-/Zielportale, L1-Höhlenreparatur, Kreisersatz, Tests/QA.
- `docs/CAMPAIGN_SAVE_SYSTEM.md` – Speichersystem: drei Spielstände, Datenformat, Checkpoints, Autosave, manuelles Speichern, Einheitenfortschritt, Medaillen/Rekorde, Migration, Backups, Tests/QA.
- `docs/VENATOR_COMMAND_BRIDGE_OVERHAUL.md` – Phase 5: Komplettumbau der Venator-Kommandobrücke, gemeinsame Welt `VenatorWindow`, Kamerafahrten/Stationspanel, Hub-Integration, Tests, QA 1920×1080, Performance, Einschränkungen.
- `docs/VENATOR_BRIDGE_AND_DESIGN_SYSTEM.md` – Phase 4 (Historie): überarbeitetes Hauptmenü, Design-System (`RepublicDesign`), Venator-Kommandobrücke, Zuordnung der HQ-Funktionen, Übergänge, Tests, QA 1920×1080, Performance, Einschränkungen.
- `docs/HEADQUARTERS.md` – Phase 3 (Historie): ursprüngliches Hangar-Hauptquartier, Spielfluss, Hotspots/Panels, Strategietisch-Anbindung, Save-/Checkpoint-Anbindung; durch die Venator-Brücke abgelöst.
- `docs/PHASE_2_GAMEPLAY_OVERHAUL.md` – Routen, Ereignisse, Ziele, Prep.
- `docs/UI_UX_OVERHAUL.md` – HUD/Rucksack/Layout.
- `docs/AUDIO_SYSTEM.md`, `GRAPHICS_AND_SETTINGS.md`, `PERFORMANCE_AUDIT.md`.
- `PROJECT_STATUS.md` – Phasenstand und Verifikation; `AGENTS.md` – Kernregeln.

<!-- AUTO:PROJECT_MAP:START -->
<!-- This block is generated by tools/dev/project_report.ps1. Do not edit manually. -->
_Stand: 2026-12-28 23:16 (automatisch erzeugt)_

**Kennzahlen:** 110 Skripte (67055 Zeilen), 12 Szenen, 53 Testsuiten, 27 Doku-Dateien, 18 Tool-Dateien. Autoloads: keine (project.godot).

**Skripte nach Ordner**

| Ordner | Dateien | Zeilen |
|---|---:|---:|
| `scripts/core/` | 22 | 7109 |
| `scripts/game/` | 4 | 5743 |
| `scripts/entities/` | 26 | 12953 |
| `scripts/ui/` | 31 | 23430 |
| `scripts/world/` | 24 | 15817 |
| `scripts/audio/` | 2 | 1227 |
| `scripts/` (Wurzel) | 1 | 776 |

**Grosse Skripte (mehr als 500 Zeilen)**

| Skript | Zeilen |
|---|---:|
| `scripts/game/game.gd` | 4513 |
| `scripts/ui/hud.gd` | 3873 |
| `scripts/ui/galaxy_selection.gd` | 3409 |
| `scripts/world/venator_window.gd` | 2483 |
| `scripts/ui/skill_tree_panel.gd` | 2271 |
| `scripts/entities/ahsoka_rig.gd` | 1617 |
| `scripts/ui/headquarters.gd` | 1577 |
| `scripts/ui/main_menu.gd` | 1566 |
| `scripts/entities/enemy_visual.gd` | 1544 |
| `scripts/ui/ui_style.gd` | 1418 |
| `scripts/world/route_terminals.gd` | 1307 |
| `scripts/ui/settings_panel.gd` | 1284 |
| `scripts/world/hoth_world.gd` | 1206 |
| `scripts/core/hoth_levels.gd` | 1178 |
| `scripts/entities/char_models.gd` | 1166 |
| `scripts/world/space_backdrop.gd` | 1104 |
| `scripts/world/level_themes.gd` | 1094 |
| `scripts/entities/enemy.gd` | 1068 |
| `scripts/entities/tower_visual.gd` | 1059 |
| `scripts/audio/audio_manager.gd` | 1030 |
| `scripts/core/save_manager.gd` | 1029 |
| `scripts/entities/tower.gd` | 1014 |
| `scripts/world/hoth_geometry.gd` | 989 |
| `scripts/settings.gd` | 776 |
| `scripts/world/surface_texture_library.gd` | 769 |
| `scripts/ui/planet_projection.gd` | 740 |
| `scripts/world/echo_base.gd` | 725 |
| `scripts/entities/projectile.gd` | 715 |
| `scripts/ui/save_slots_panel.gd` | 675 |
| `scripts/ui/hologram_projector.gd` | 638 |
| `scripts/entities/character_anim.gd` | 629 |
| `scripts/core/skill_trees.gd` | 619 |
| `scripts/game/camera_rig.gd` | 618 |
| `scripts/core/game_data.gd` | 602 |
| `scripts/world/hoth_terrain.gd` | 601 |
| `scripts/world/star_destroyer.gd` | 594 |
| `scripts/ui/mission_detail_card.gd` | 574 |
| `scripts/ui/galaxy_preview_art.gd` | 560 |
| `scripts/ui/galaxy_planet_data.gd` | 551 |
| `scripts/core/mission_objectives.gd` | 536 |
| `scripts/world/venator_star_destroyer.gd` | 504 |
| `scripts/world/level_base_sites.gd` | 501 |

**Szenen**

- `scenes/enemies/enemy_basic.tscn` (43 Zeilen)
- `scenes/galaxy/hologram_projector.tscn` (6 Zeilen)
- `scenes/galaxy/mission_detail_card.tscn` (6 Zeilen)
- `scenes/galaxy/mission_marker.tscn` (6 Zeilen)
- `scenes/galaxy/planet_projection.tscn` (6 Zeilen)
- `scenes/galaxy_selection.tscn` (7 Zeilen)
- `scenes/headquarters.tscn` (7 Zeilen)
- `scenes/main.tscn` (75 Zeilen)
- `scenes/projectiles/projectile_basic.tscn` (6 Zeilen)
- `scenes/towers/tower_basic.tscn` (18 Zeilen)
- `scenes/ui/hud.tscn` (6 Zeilen)
- `scenes/world/hoth_world.tscn` (8 Zeilen)

**Testsuiten (53) und Testmethoden**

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
| `test_galaxy_selection` | 19 | campaign, ui |
| `test_game_data` | 12 | core |
| `test_game_scene` | 26 | enemy, world, placement |
| `test_game_settings` | 16 | audio, settings |
| `test_graphics_and_settings_overhaul` | 19 | settings |
| `test_headquarters` | 8 | campaign, audio, ui |
| `test_hoth_campaign` | 12 | core, campaign, progression, waves, routes, events, objectives, world, ui |
| `test_hoth_world` | 12 | world |
| `test_hud` | 14 | abilities, progression, routes, events, ui, placement |
| `test_main_menu` | 12 | settings, ui |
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
| `test_routes_system` | 9 | waves, routes, events |
| `test_save_system` | 9 |  |
| `test_settings_panel` | 19 | settings, ui |
| `test_skill_master` | 5 | progression |
| `test_skill_tree_integration` | 10 | abilities, progression |
| `test_skill_trees` | 14 | progression |
| `test_snow_overlay` | 4 | world, visual |
| `test_space_menu` | 7 | ui |
| `test_synergies` | 10 | combat, abilities |
| `test_targeting` | 5 | core, combat |
| `test_tower` | 7 | combat |
| `test_tower_models` | 18 | combat, visual |
| `test_ui_overhaul` | 9 | ui |
| `test_ui_style` | 6 | ui |
| `test_ui_ux_overhaul` | 16 | ui |
| `test_visual_design` | 10 | world, visual |
| `test_visual_warmup` | 8 |  |
| `test_wave_manager` | 15 | core, waves, routes |
| `test_workflow_tools` | 8 | workflow |

**Dokumentation**

- `docs/ABSCHLUSSBERICHT_4_4.md` (220 Zeilen)
- `docs/ABSCHLUSSBERICHT_CHARACTER_OVERHAUL.md` (160 Zeilen)
- `docs/ABSCHLUSSBERICHT_GAME_OVERHAUL.md` (477 Zeilen)
- `docs/ABSCHLUSSBERICHT_VISUAL.md` (151 Zeilen)
- `docs/architecture/ARCHITECTURE_AUDIT.md` (90 Zeilen)
- `docs/architecture/CODE_GUIDELINES.md` (109 Zeilen)
- `docs/architecture/DEPENDENCY_MAP.md` (64 Zeilen)
- `docs/architecture/PROJECT_MAP.md` (302 Zeilen)
- `docs/architecture/TASK_MAP.md` (174 Zeilen)
- `docs/AUDIO_SYSTEM.md` (511 Zeilen)
- `docs/CAMPAIGN_SAVE_SYSTEM.md` (511 Zeilen)
- `docs/development/AI_WORKFLOW.md` (102 Zeilen)
- `docs/development/TEST_WORKFLOW.md` (107 Zeilen)
- `docs/GRAPHICS_AND_SETTINGS.md` (748 Zeilen)
- `docs/HEADQUARTERS.md` (306 Zeilen)
- `docs/Holographic_Galaxy_Selection.md` (790 Zeilen)
- `docs/HOTH_PLANET_CAMPAIGN.md` (517 Zeilen)
- `docs/LEVEL_BALANCE.md` (283 Zeilen)
- `docs/LOW_POLY_VISUAL_OVERHAUL.md` (346 Zeilen)
- `docs/PERFORMANCE_AUDIT.md` (468 Zeilen)
- `docs/PHASE_2_GAMEPLAY_OVERHAUL.md` (524 Zeilen)
- `docs/PLANET_ROTATION_AND_MISSION_ROUTES.md` (511 Zeilen)
- `docs/UI_UX_OVERHAUL.md` (820 Zeilen)
- `docs/UNIT_SKILL_TREES.md` (467 Zeilen)
- `docs/UPGRADE_SYSTEM_CLEANUP.md` (311 Zeilen)
- `docs/VENATOR_BRIDGE_AND_DESIGN_SYSTEM.md` (228 Zeilen)
- `docs/VENATOR_COMMAND_BRIDGE_OVERHAUL.md` (486 Zeilen)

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
- `tools/qa/qa_art.gd`
- `tools/qa/qa_base.gd`
- `tools/qa/qa_campaign.gd`
- `tools/qa/qa_hq.gd`
- `tools/qa/qa_levels.gd`
- `tools/qa/qa_menu.gd`
- `tools/qa/qa_save.gd`
- `tools/qa/qa_smoke.gd`
- `tools/qa/run_qa.ps1`

**Erkannte Skript-Abhaengigkeiten (preload/load mit `res://`)**

| Skript | Referenziert |
|---|---|
| `scripts/core/skill_trees.gd` | scripts/core/skill_tree_defs.gd |
| `scripts/entities/ahsoka_rig.gd` | scripts/world/hoth_geometry.gd, scripts/entities/char_models.gd |
| `scripts/entities/char_models.gd` | scripts/world/hoth_geometry.gd |
| `scripts/entities/enemy_visual.gd` | scripts/world/surface_library.gd |
| `scripts/entities/placement_preview.gd` | shaders/placement_outline.gdshader |
| `scripts/entities/projectile.gd` | scripts/world/surface_library.gd |
| `scripts/entities/tower_visual.gd` | scripts/world/surface_library.gd, scripts/entities/ahsoka_rig.gd |
| `scripts/game/game.gd` | scenes/towers/tower_basic.tscn, scenes/enemies/enemy_basic.tscn, scripts/ui/pause_menu.gd, scripts/ui/guide_panel.gd, scripts/entities/placement_preview.gd, scripts/entities/tower_visual_pool.gd, scripts/game/visual_warmup.gd, scripts/world/space_backdrop.gd, scenes/galaxy_selection.tscn, scenes/headquarters.tscn, scripts/ui/skill_tree_panel.gd, scripts/ui/save_slots_panel.gd |
| `scripts/ui/galaxy_preview_art.gd` | scripts/world/hoth_geometry.gd |
| `scripts/ui/galaxy_selection.gd` | scenes/galaxy/planet_projection.tscn, scenes/galaxy/hologram_projector.tscn, scenes/galaxy/mission_detail_card.tscn, shaders/galaxy_backdrop.gdshader, shaders/galaxy_projector_beam.gdshader |
| `scripts/ui/headquarters.gd` | shaders/main_menu_overlay.gdshader |
| `scripts/ui/hologram_projector.gd` | scripts/world/surface_library.gd, shaders/galaxy_projector_beam.gdshader |
| `scripts/ui/main_menu.gd` | shaders/main_menu_overlay.gdshader |
| `scripts/ui/planet_carousel.gd` | scenes/galaxy/planet_projection.tscn |
| `scripts/ui/planet_mission_route.gd` | shaders/galaxy_route.gdshader |
| `scripts/ui/planet_projection.gd` | scenes/galaxy/mission_marker.tscn, shaders/galaxy_planet.gdshader, shaders/galaxy_holo_grid.gdshader, shaders/galaxy_clouds.gdshader, shaders/galaxy_atmosphere.gdshader |
| `scripts/world/echo_base.gd` | scripts/world/surface_library.gd, shaders/hoth_flag.gdshader |
| `scripts/world/escort_ship.gd` | scripts/world/surface_library.gd |
| `scripts/world/hoth_environment.gd` | shaders/hoth_sky.gdshader |
| `scripts/world/hoth_terrain.gd` | scripts/world/surface_library.gd, shaders/hoth_snow.gdshader, shaders/hoth_ice.gdshader |
| `scripts/world/hoth_world.gd` | scripts/world/surface_library.gd, shaders/hoth_road.gdshader, shaders/hoth_road_drift.gdshader, scripts/world/level_themes.gd |
| `scripts/world/level_base_sites.gd` | scripts/world/surface_library.gd |
| `scripts/world/level_themes.gd` | scripts/world/surface_library.gd |
| `scripts/world/route_road_builder.gd` | scripts/world/surface_library.gd, shaders/hoth_road.gdshader, shaders/hoth_road_drift.gdshader |
| `scripts/world/route_terminals.gd` | scripts/world/surface_library.gd |
| `scripts/world/route_visuals.gd` | scripts/world/surface_library.gd, shaders/hoth_road.gdshader |
| `scripts/world/sky_speeder.gd` | scripts/world/surface_library.gd |
| `scripts/world/space_backdrop.gd` | scripts/world/star_destroyer.gd, scripts/world/venator_star_destroyer.gd, scripts/world/escort_ship.gd, scripts/world/space_fighter.gd, shaders/space_planet.gdshader, shaders/space_streak.gdshader, scripts/world/hoth_geometry.gd, scripts/world/surface_library.gd |
| `scripts/world/space_fighter.gd` | scripts/world/surface_library.gd |
| `scripts/world/star_destroyer.gd` | scripts/world/surface_library.gd |
| `scripts/world/surface_library.gd` | shaders/hardsurface.gdshader, shaders/hardsurface_nofog.gdshader, shaders/hardsurface_double.gdshader |
| `scripts/world/venator_star_destroyer.gd` | scripts/world/surface_library.gd |

<!-- AUTO:PROJECT_MAP:END -->
