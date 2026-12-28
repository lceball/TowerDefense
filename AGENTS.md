# AGENTS.md – Star Fight (Godot 4.8)

Komprimierte Leitlinien. **Detailregeln:** `docs/architecture/CODE_GUIDELINES.md`. **Orientierung:** `docs/architecture/PROJECT_MAP.md`, `TASK_MAP.md`, `DEPENDENCY_MAP.md`. **Arbeitsweise:** `docs/development/AI_WORKFLOW.md`, `TEST_WORKFLOW.md`.

## Projekt in fünf Zeilen

- Godot **4.8 Stable**, **GDScript**, **Forward+**, Windows-Desktop, **keine Autoloads**; Basis 1280×720, UI-Raster 1280×720 (skaliert auf 1920×1080). Hauptszene `res://scenes/main.tscn` → `scripts/game/game.gd` (`Game`).
- Vier Einheiten (`clone_trooper`, `clone_heavy`, `ahsoka`, `anakin`), sechs Gegnertypen (`stormtrooper` inkl. Kommandant, `scout`, `shield_bearer`, `technician`, `atSt`, `atAt`), zehn Originalwellen (268 Gegner), Hoth als einzige vollständige Welt; Multi-Planeten-Architektur in `CampaignData` bleibt erhalten.
- **Skill Tree ist das einzige Upgrade-System** (kein Credit-Upgrade, Details §1.3 / `CODE_GUIDELINES.md` §2).
- Phase 2 aktiv: drei Routen, dynamische Ereignisse, Vorbereitungsfenster, Missionsziele (`docs/PHASE_2_GAMEPLAY_OVERHAUL.md`). Phase 5 aktiv: vollständig neu modellierte Venator-Kommandobrücke als gemeinsame 3D-Welt (`VenatorWindow`) für Hauptmenü und HQ-Hub, Design-System `RepublicDesign`, Kamerafahrten bei jedem Menüklick zu eigenen Stationen, Stationspanel für Start (drei Speicherplätze) und Beenden, Hub mit Strategietisch (`GalaxySelection`), Besprechung, Einheiten- und Schiffsstation (`docs/VENATOR_COMMAND_BRIDGE_OVERHAUL.md`; Historie `docs/VENATOR_BRIDGE_AND_DESIGN_SYSTEM.md`, `docs/HEADQUARTERS.md`). Phase 6: prozedurale Oberflächentexturen über `SurfaceTextureLibrary` (triplanar, gecacht) für Brücke, Besatzung, Displays, Hoth und Venator-Außenhaut; Kopfgeometrie jeder Figur hängt als eigenes Surface unter dem Kopf-Pivot `Head`. Phase 7: Textur-Bibliothek 2.0 (bis 256 px, Hoth 384×192, Roughness, neue Planetentexturen), Holo-Projektor mit animiertem Planetensystem und Kamera-Anker `projector` (Zoom bei „Spiel starten“/„Fortsetzen“), 14 detaillierte Low-Poly-Besatzungsfiguren (~63k Dreiecke) sowie zusätzliche Brücken- und Venator-Außenhaut-Details (`docs/VENATOR_COMMAND_BRIDGE_OVERHAUL.md` Abschnitt 13).
- Leitdokumente: `docs/HEADQUARTERS.md`, `docs/CAMPAIGN_SAVE_SYSTEM.md`, `docs/UNIT_SKILL_TREES.md`, `UPGRADE_SYSTEM_CLEANUP.md`, `UI_UX_OVERHAUL.md`, `PHASE_2_GAMEPLAY_OVERHAUL.md`, `AUDIO_SYSTEM.md`, `GRAPHICS_AND_SETTINGS.md`, `PERFORMANCE_AUDIT.md`; Stand/Verifikation: `PROJECT_STATUS.md`.

## Unveränderliche Kernregeln

1. Bestehendes Spiel erhalten: keine neuen Planeten/Level/Einheiten/Gegner ohne ausdrücklichen Auftrag; keine Werte/Wellen/Formeln ändern, wenn der Auftrag es nicht verlangt.
2. **Daten, Logik, Darstellung trennen:** Werte/Wellen/Knoten/Ereignisse/Ziele/Routen/Fraktionen nur in `*_data.gd`/`DEFS`; abgeschlossene Logik in eigene Module (Vorbild `scripts/game/wave_briefing.gd`); UI zeigt nur an und sendet Signale, keine Gameplay-Berechnung im HUD.
3. Keine neuen Autoloads, Manager oder Frameworks ohne zwingenden Grund; keine Duplikate derselben Aufgabe; bestehende APIs/Testfelder erhalten, bei Extraktionen dünne Weiterleitungen.
4. **Skill Tree:** individuell radial, `TowerProgress` je Instanz, einziger Wertpfad `Tower._recompute_stats()`, zentrale Schadens-/XP-Buchung über `Game._apply_damage`/`_credit_kill`; Credits nur für Platzierung und Reset (40). Statischer Scan in `test_skill_tree_integration.gd` verbietet Upgrade-Reste.
5. **Phase 2:** Routen datengetrieben (`route_data.gd`), Ereignisse nur über `DynamicEventManager.DEFS` mit Fairnessregeln (max. 1 aktiv, Vorwarnung, Boss-Sperre, Seed), Ziele nur über `MissionObjectives.DEFS` (ereignisbasiert, blockieren nie den Sieg, Belohnung nur Credits/Medaillen), Prep-Fenster wie in `gameplay.prep_time`. HUD-Layoutwerte (Einsatzlage, Prep-Fenster, Banner, Toasts, Badge) nicht ohne Prüfung verschieben.
6. **Grafik/UI:** Stil **„Premium Stylized Low-Poly Sci-Fi“**, Hoth-Palette, `HothGeometry`/`SurfaceLibrary`/`VisualStyle`, UI nur mit `UIStyle`/`GlassStyleBox`, Klick-Schutz `HUD.is_pointer_over_ui`, kein Einstellungsrad im HUD. **Verbindliche Low-Poly-Art-Direction** (unten): jede neue 3D-Geometrie folgt ihr. Details `CODE_GUIDELINES.md` §4–6, `GRAPHICS_AND_SETTINGS.md`, `LOW_POLY_VISUAL_OVERHAUL.md` und `UI_UX_OVERHAUL.md`.
7. **Einstellungen:** alle Schlüssel in `scripts/settings.gd`; neue Option nur mit Default, `sanitize`, Panel-Control, Anwendung, Speicherung, Test. `user://settings.cfg` nie von Tests/Tools anfassen.
8. **Performance:** Hotpaths schützen (Targeting-Cache, Pools, geteilte Materialien, Gegner-LOD, keine Allokationen in Hot Loops). LOD/visuelle Optimierungen dürfen Gameplay nicht ändern und sind headless aus. Erst messen, dann optimieren, Vorher/Nachher dokumentieren.
9. **Tests:** keine Tests entfernen/abschwächen; neue Schnittstellen/Tools testen. Teststufe nach Änderung wählen (Quick → Module → Integration → Full), nicht jeden Fix voll testen.
10. **Visual QA nur bei visuellen Änderungen**, immer **1920×1080**, echtes Fenster; Screenshots wirklich ansehen.
11. **Sauberkeit:** kein `git commit`/`push` ohne Auftrag; `.godot`/Import-Caches nie löschen; `tmp_work/` am Ende komplett löschen; `$TEMP/eb_*` außer `eb_backup_*` aufräumen; nur berichten, was tatsächlich geprüft wurde.
12. **Hauptquartier:** HQ speichert nichts und hat keine eigene Progression; der Strategietisch öffnet nur die bestehende `GalaxySelection`, Missionen starten nur über die bestehende Freischaltungsprüfung/Startlogik; keine Schiffs- oder Einheiten-Upgrades im HQ. Details `docs/VENATOR_BRIDGE_AND_DESIGN_SYSTEM.md` und `CODE_GUIDELINES.md` §9.

## Low-Poly-Art-Direction (verbindlich für alle 3D-Assets)

**Stil:** Premium Stylized Low-Poly Sci-Fi. Referenz und alle Werte: `scripts/world/visual_style.gd` (`ART_DIRECTION`, `MATERIAL_TYPES`, `FLAT_SHADING_RULES`, `STYLE_RULES`, `POLY_BUDGET`).

- **Geometrie statt Textur:** Klar erkennbare, bewusst gesetzte Dreiecksflächen mit flachen Per-Face-Normalen (`HothGeometry.add_tri`/`add_quad`, `add_chamfer_box_basis`, `add_rock_chunk_basis`, `add_crag`). Keine glatten Kugeln/Zylinder als fertige Modelle, keine fotorealistischen Texturen, keine starken Normalmaps, keine übermäßig glänzenden PBR-Flächen.
- **Materialbibliothek:** Nur die zentralen Presets aus `SurfaceLibrary` verwenden (`structure_lp`, `metal_lp`, `wood_lp`, `snow_lp`, `ice_lp`, `holo_metal_lp`, `hull_*_lp`, `fighter_lp`, `speeder_lp`, `*_armor_lp`, `walker_lp`, `jedi_*_lp`, `fig_metal_lp`, `rock`). Metall 0,2–0,6 Metallic, 0,36–0,62 Rauheit; Stoff/Rüstung matt; Eis leicht glänzend; `facet_tint` 0,14–0,34, `facet_edge` 0,18–0,58, `micro_amount` < 0,12, `bump_height` 0. Grobe Plattenraster nur dort, wo Tests sie fordern (Basiswände, Großschiffrümpfe, Läufer).
- **Figuren:** Klare Silhouette, stilisierte Proportionen, facettierte Rüstungsplatten und Stoffbahnen; Fraktionsfarben (501st blau, 212th orange) und Charaktermerkmale erhalten. Skeleton3D, Bone-Weights, Clips, Barrel-/Muzzle-APIs nie beschädigen.
- **Gegner:** Je Typ eigene Silhouette; polygonale Panzerplatten mit sichtbaren Fugen, getrennte Gelenke, Kommandant als eigene Variante. Keine losen oder ineinandergeschobenen Teile.
- **Gebäude/Deko:** Abgeschrägte Baukörper, gestufte Sockel, Strebepfeiler, Schneekappen; Felsen als unregelmäßige Blöcke/Crags, keine reinen Quader. Wiederholte Props in Varianten, nicht als identische Klone.
- **Landschaft:** Das facettierte Höhenfeld trägt den Stil; Schnee/Eis/Fels klare Flächen, kantige Verwehungen, facettierte Eisdecke, keine glatte weiße Fläche.
- **Hauptmenü:** Raumschiffe, Jäger, Asteroiden, Monde und Trümmer im selben Facetten-Malstil; feste Kulissenpositionen und Testknoten (`Hull`, `Superstructure`, `Stripes`, `Windows`, `Engines`) erhalten.
- **Hologramme/Planeten:** Projektor aus abgeschrägten Trommeln, Prismen und gefasten Ringen; additive Leuchtringe/Strahlen. Planetenrotation, Marker am inneren Planeten, HoloShell und Kampagnenweg dürfen visuell überarbeitet, aber **logisch nicht verändert** werden.
- **Budgets & Performance:** Dreieckszahlen nach `POLY_BUDGET` (kleine Deko sparsam, Figuren/Bosse detaillierter, ferne Kulisse einfach). Meshes/Materialien wiederverwenden, MultiMesh für Massen, wenige Materialien je Objekt, keine Echtzeit-Neuerzeugung statischer Geometrie. Vorher/Nachher bei deutlichen Modelländerungen messen.
- **Pflicht-QA:** Visuelle Prüfung nur bei 1920×1080 im echten Fenster, Screenshots tatsächlich ansehen. Doku: `docs/LOW_POLY_VISUAL_OVERHAUL.md` fortschreiben.

## Arbeiten mit den Werkzeugen (von der Projektwurzel)

```powershell
# Auswahl und Checks (Godot-Standardpfad; abweichend EB_GODOT setzen)
powershell -NoProfile -ExecutionPolicy Bypass -File tools/dev/quick_check.ps1                 # Git-Änderungen -> Import + gemappte Suiten
powershell -NoProfile -ExecutionPolicy Bypass -File tools/dev/module_test.ps1 -Module enemy -IncludeIntegration
powershell -NoProfile -ExecutionPolicy Bypass -File tools/dev/full_test.ps1                   # nur bei Bedarf (zentrale Systeme, Architektur, Abschluss)
powershell -NoProfile -ExecutionPolicy Bypass -File tools/dev/select_tests.ps1 -Files scripts/core/economy.gd -Tier quick
powershell -NoProfile -ExecutionPolicy Bypass -File tools/dev/project_report.ps1 -Update      # PROJECT_MAP-Auto-Block
powershell -NoProfile -ExecutionPolicy Bypass -File tools/qa/run_qa.ps1 -Scenario smoke       # 1920x1080-Fenster-QA -> $TEMP\eb_qa
powershell -NoProfile -ExecutionPolicy Bypass -File tools/performance/run_bench.ps1           # 1920x1080-Benchmark, -NoLod für A/B
```

- Godot: `C:\Users\FynnKubat\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe`. Tests/QA/Bench setzen `EB_SETTINGS_PATH` und `EB_PROGRESS_PATH` auf `$TEMP`-Dateien; für das Speichersystem (`docs/CAMPAIGN_SAVE_SYSTEM.md`) zusätzlich `EB_SAVE_DIR` (QA macht das automatisch, `tests/test_save_system.gd` nutzt einen eigenen Testordner). Echte `user://saves/` und `user://campaign_progress.json` nie als Testquelle verwenden.
- Headless-Runner: `tests/test_runner.gd` mit `EB_TEST_SUITES`, `EB_TEST_FILTER`, `EB_TEST_LIST`, `EB_TEST_REPORT`; Profile in `tests/test_profiles.json`. Alles Weitere in `docs/development/TEST_WORKFLOW.md`.
- Importcheck: `"$GODOT" --headless --path . --import`. Headless-Smoke: `"$GODOT" --headless --path . --quit-after 150 res://scenes/main.tscn`. Fenster: `"$GODOT" --path . res://scenes/main.tscn`.

## Ablauf für jeden Auftrag (Kurzform)

1. `TASK_MAP.md` → betroffene Dateien/Testnamen; nur diese + direkte Abhängigkeiten lesen.
2. Betroffene Detailregeln in `CODE_GUIDELINES.md` prüfen.
3. Klein und datengetrieben ändern; bestehende Schnittstellen erhalten.
4. Passende Teststufe laufen lassen (Tabelle in `AI_WORKFLOW.md` Regel 4); bei Optik zusätzlich QA 1920×1080, bei Performance Benchmark.
5. Nur betroffene Doku fortschreiben (`TASK_MAP.md`/`TEST_WORKFLOW.md`/Fachdoku/`PROJECT_STATUS.md`/`PERFORMANCE_AUDIT.md`); `AGENTS.md` nur bei Regeländerungen.
6. Aufräumen und kompakt berichten: geänderte Dateien, neues Verhalten, Prüfungen/Ergebnisse, Grenzen.
