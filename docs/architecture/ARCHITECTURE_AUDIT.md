# Architektur-Audit – Star Fight (26.12.2026)

Grundlage: Godot 4.8, GDScript, Forward+, keine Autoloads, Hauptszene `res://scenes/main.tscn`.
Ausgangsstand vor dieser Runde: **47 Testsuiten, 465 Tests, alle grün** (Phase 2 abgeschlossen), 40 Skripte mit ca. 40.900 Zeilen, 48 Testdateien mit ca. 19.600 Zeilen. Sicherung vor der Runde: `%TEMP%\eb_backup_pre_architecture_20261226`.

## 1. Festgestellte Schwachstellen

### 1.1 Überladene zentrale Skripte

| Skript | Zeilen vorher | Aufgaben im selben Skript |
|---|---:|---|
| `scripts/ui/hud.gd` | 3587 | Aufbau fast aller HUD-Panels (Rucksack, Trupp-Panel, Prep-Fenster, Einsatzlage, Bosssanzeige, Banner, Toasts, Hilfe, End-Overlay), Layout, Themes, Zustandsmaschine Rucksack, Eingabe-Weiterleitung |
| `scripts/game/game.gd` | 3551 | Modus/Rundensteuerung, Einstellungen, Pause/Tempo, Eingabe/Bau, Platzieren/Verkaufen, Spawn, Kampfauflösung (`_apply_damage` und Spezialschaden), Audio-Loops, Support-Einheiten, Synergien, Skill-Tree-Anbindung, aktive Fähigkeiten, Phase-2-Brücke (Prep, Ereignisse, Ziele), Wellenvorschau-Texte |
| `scripts/ui/skill_tree_panel.gd` | 2271 | Radialer Baum, Layout, Detailkarte, Freischalten, Animationen |
| `scripts/entities/enemy_visual.gd` | 1510 | Modellaufbau, Gang/Posen, Bodenkontakt, Materialien/Glow, Treffer-/Todeseffekte, Bossphasen |
| `scripts/entities/ahsoka_rig.gd` | 1418 | Rig, Posen, Klingen, Effekte |

Weitere große Dateien: `settings_panel.gd` (1247), `hoth_world.gd` (1192), `ui_style.gd` (1140), `audio_manager.gd` (1029), `enemy.gd` (995), `tower.gd` (964), `campaign_screen.gd` (936), `tower_visual.gd` (906), `settings.gd` (757), `main_menu.gd` (728), `enemy_models.gd` (735), `projectile.gd` (715).

### 1.2 Kopplung und Zuständigkeiten

- **`Game` ist der zentrale Vermittler.** Fast jedes System greift lesend/schreibend auf `Game` zu (`economy`, `wave_manager`, `hud`, `audio`, `map`, `camera`, `objectives`, `dynamic_events`). Die Tests nutzen diese Felder und private Methoden direkt (z. B. `_apply_damage` 69 Aufrufe, `_update_dynamic_events` 39, `_update_support_units`).
- **HUD ist zugleich Aufbau, Layout und Zustandsmaschine.** Tests prüfen viele private Felder (`_skill_button`, `_sell_button`, `_toast`, `_phase_badge`, `_wave_dock`, `_stats_dock`). Ein Komplettschnitt in kleine Panels würde viele Tests und Layout-Invarianten gleichzeitig brechen.
- **Gegnerlogik und Gegnerdarstellung** sind getrennt (`Enemy` = Gameplay/PathFollow3D, `EnemyVisual`/`EnemyModel*` = Darstellung), aber `Enemy.advance()` treibt die Visuals direkt. Daten und Darstellung sind über `GameData`, `EnemyModels`, `EnemyFactionData` bereits weitgehend getrennt.
- **Keine toten Manager-Duplikate:** `EnemyManager`/`TowerPlacementController` existieren nicht; Wellen, Wirtschaft, Targeting, Platzierungsregeln, Pools, Fähigkeiten, Synergien, Skill Trees, Routen, Ereignisse und Ziele sind bereits eigene Module unter `scripts/core/`.
- **UI liest Spielzustände über `Game` und HUD-Helfer** statt eigene Regeln zu berechnen (gut). Ausnahme: Vorschau- und Situationstexte lagen in `Game` vermischt mit Spielzustand.

### 1.3 Testsystem und Werkzeuge

- `tests/test_runner.gd` konnte nur **alle** Suiten laufen lassen; keine Auswahl, keine Laufzeiten, kein Bericht. Jeder kleine Fix kostete den vollen Lauf (~8–10 min).
- Keine Datei-zu-Test-Zuordnung, keine Modulprofile, keine Projektkarte/Task Map.
- Werkzeuge lagen nur verstreut (`tools/audio_synth`); QA-Treiber und Benchmarks wurden pro Runde neu geschrieben und danach gelöscht.
- `AGENTS.md` war 179 Zeilen lang und enthielt viele Detailregeln, die besser in Fachdokumente gehören.

### 1.4 Laufzeit-Engpässe (gemessen, echtes Fenster 1920×1080, VSync aus)

Messtool: `tools/performance/bench_runtime.gd` (4 s Messung, 2 s Warmlauf, Szenarien `enemies100`, `enemies300`, `combat`, `wave8`). Ausgangsmessung `%TEMP%\eb_bench_before.log`:

| Szenario | FPS | Ø Frame | p95 | Process | Physics | Draw Calls |
|---|---:|---:|---:|---:|---:|---:|
| `enemies100` | 96,8 | 10,33 ms | 14,20 ms | 9,72 ms | 6,54 ms | 6.623 |
| `enemies300` | **7,4** | **135,12 ms** | 144,72 ms | 20,50 ms | 19,32 ms | **18.024** |
| `combat` | 89,5 | 11,17 ms | – | 9,67 ms | 7,70 ms | ca. 5.000 |
| `wave8` | 110,0 (Present-Limit) | 9,09 ms | – | 9,15 ms | 3,00 ms | ca. 2.924 |

Die alte Angabe „26,5 FPS / 15,9 ms“ war nicht mehr aktuell. Tatsächliche Ursache bei 300 Gegnern: **Draw-Call-Flut durch Schattenwurf** (18.024 Draw Calls; ohne Gegner-Schatten 6.641) plus CPU-Kosten pro Gegner (bis zu ~17 Mesh-Teile Solid + Glow je Sturmtruppler) und pro-Frame-Schleifen in `Game._process`.

## 2. Durchgeführte Verbesserungen

### 2.1 Struktur (Stufe B/C – gezielt, nicht Komplettumbau)

- **`scripts/game/wave_briefing.gd` (`WaveBriefing`)**: reine Funktionen für Wellenvorschau, Routen-Klartext/BBCode, Routenanzeige, Einsatzlagen-Einträge und Ereignistext aus `Game` ausgelagert. Die bisherigen `Game`-Methoden bleiben als dünne Weiterleitungen erhalten (Tests/HUD unverändert). Ergebnis: `Game` enthält keine Textaufbereitung mehr, `WaveBriefing` ist ohne Szene testbar (`test_workflow_tools.gd`).
- **Bewusst kein Komplettschnitt von `Game`/`HUD`:** Die Tests hängen direkt an privaten Feldern/Methoden beider Skripte. Ein Umbau in viele Controller hätte hunderte Teständerungen und ein hohes Regressionsrisiko bedeutet, ohne den gemessenen Nutzen zu rechtfertigen. Stattdessen: Extraktion abgeschlossener Verantwortlichkeiten (Wellenvorschau), klarere Abhängigkeiten über kleine Schnittstellen und dokumentierte Task Map. Weitere Kandidaten stehen in §4.

### 2.2 Laufzeitoptimierungen (alle mit Vorher/Nachher-Messung)

1. **Gegner-Visual-LOD** (`scripts/entities/enemy.gd`, `enemy_visual.gd`):
   - Gegner außerhalb des Kamerakegels: Modell wird ausgeblendet und nicht animiert; Bewegung, Kollision, Gameplay und Pooling laufen unverändert weiter. Beim Wiedereintritt wird das Modell sofort sichtbar und die Animation mit begrenztem Delta nachgeführt. Kein Gameplay-Einfluss.
   - Weit sichtbare Gegner (≥ 20 m zur Kamera): kein Schattenwurf mehr (spart Draw Calls im Shadow-Pass), Animation mit 30 Hz statt 60 Hz; Position/Bewegung bleiben 60 Hz.
   - Kamerakegel wird **einmal pro Physik-Frame** für alle Gegner zwischengespeichert (Frustum-Ebenen). Headless (Tests) ist das LOD vollständig aus (`DisplayServer.get_name() == "headless"`), damit Abläufe deterministisch bleiben.
2. **Lebensbalken:** `_update_health_bar_position()` bricht sofort ab, wenn der Balken unsichtbar ist (vorher 3D-Positionierung für jeden Gegner in jedem Physik-Tick). Beim Einblenden wird weiterhin sofort positioniert.
3. **Support-/Technikerlogik** in `Game._process` auf 10-Hz-Akkumulator umgestellt (gleiche Effektstärken, weniger komplette Gegnerdurchläufe pro Frame). Direkte Testaufrufe von `_update_support_units(delta)` behalten ihre Semantik.
4. **Audio-Schleifen:** `_update_audio_loops` läuft nur noch über die wenigen aktiven Motor-Schleifen (`_enemy_loops`, aktuell AT-ST/AT-AT) statt über alle aktiven Gegner und formatiert keine Strings mehr für Nicht-Schleifen-Gegner.

### 2.3 Testsystem und Werkzeuge

- `tests/test_runner.gd`: Suite-Auswahl (`EB_TEST_SUITES`), Methodenfilter (`EB_TEST_FILTER`), Auflisten (`EB_TEST_LIST=1`), Laufzeiten je Suite und gesamt, JSON-Bericht (`EB_TEST_REPORT`), unverändertes Ergebnisformat (`PASS/FAIL/=== Result ... ===`).
- `tests/test_profiles.json`: 16 Module, über 50 Dateiregeln, Integrations- und Always-Gruppen, `ALL`-Fälle für zentrale Dateien.
- `tools/dev/`: `common.ps1`, `changed_files.ps1`, `select_tests.ps1`, `quick_check.ps1`, `module_test.ps1`, `full_test.ps1`, `project_report.ps1`.
- `tools/qa/`: `qa_base.gd` (1920×1080-Treiberbasis), `qa_smoke.gd`, `run_qa.ps1`.
- `tools/performance/`: `bench_runtime.gd`, `run_bench.ps1`.
- Dokumentation: diese Datei, `PROJECT_MAP.md`, `TASK_MAP.md`, `DEPENDENCY_MAP.md`, `CODE_GUIDELINES.md`, `docs/development/AI_WORKFLOW.md`, `TEST_WORKFLOW.md`, kompakte `AGENTS.md`.

### 2.4 Ergebnisse der Laufzeitmessung

Siehe `docs/PERFORMANCE_AUDIT.md` §9. Kurzfassung: `enemies300` von **7,4 auf 27,6–29,6 FPS** (135,1 → 33,8–36,3 ms; Draw Calls 18.024 → 7.224), `enemies100` 96,8 → 103,5–107,3 FPS, `combat` 89,5 → 99,9–102,5 FPS, `wave8` bleibt im Present-Limit (110 FPS). Keine Gameplay-Werte geändert.

## 3. Verbleibende Risiken und Grenzen

- HUD und `Game` bleiben große Dateien. Weitere Aufteilungen brauchen zuerst eine Lockerung der Test-Kopplung an private Felder (eigene Runde, nicht nebenbei).
- Schatten-LOD entfernt Schatten weit sichtbarer Gegner (≥ 20 m). Das ist ein bewusster Qualitäts-Kompromiss für Massenanstürme und muss bei Änderungen an Kamera/Schatten erneut visuell geprüft werden (1920×1080).
- LOD ist an echtes Fenster gebunden; Headless-Tests decken es nur über die Schnittstelle (`set_shadow_lod`, `_lod_should_show_visual` headless = sichtbar) ab, nicht das Bild. Bildprüfung erfolgt über `tools/qa/run_qa.ps1`.
- `scripts/game/wave_briefing.gd` ist der erste Schritt einer modularen `Game`-Struktur; weitere Kandidaten siehe unten.

## 4. Nächste sinnvolle Kandidaten (nicht in dieser Runde umgesetzt)

1. **Combat-Auflösung aus `Game`** (`_apply_damage`-Familie, ~350 Zeilen) in einen `CombatResolver` mit `Game`-Handle auslagern – nur zusammen mit einer Test-Fassade, die `_apply_damage` weiter bedient.
2. **HUD-Panel-Builder** (`hud.gd` > 3.500 Zeilen): Prep-Fenster/Einsatzlage/Toasts in eigene Builder-Klassen; Tests müssten statt privater Felder stabile Getter nutzen.
3. **Gegner-Modellteile zusammenfassen** (arktische Zusatzteile starr am Eltern-Mesh): würde Draw Calls pro sichtbarem Sturmtruppler weiter senken (ca. 17 → 9 Solid-Meshes), erfordert aber Eingriffe in `EnemyModels`/`EnemyGeo` und Gait-Tests.
4. **Boss-Präsenz cachen** statt `_has_active_boss()`-Scan (wenige Aufrufe pro Frame, geringer Hebel).
