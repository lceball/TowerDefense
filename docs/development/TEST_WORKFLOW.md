# TEST_WORKFLOW – Gestuftes Testsystem und Werkzeuge

Alle Tests laufen headless über `tests/test_runner.gd` (Ausnahme: Fenster-QA und Benchmark im echten Fenster). Die vollständige Suite bleibt erhalten und ist die Referenz; sie läuft nur noch, wenn die Änderung sie wirklich braucht.

## 1. Stufen

| Stufe | Zweck | Werkzeug / Befehl | Umfang |
|---|---|---|---|
| **Quick** | Kleine Änderung (Text, UI-Korrektur, Bugfix, Datenwert) | `tools/dev/quick_check.ps1` (optional `-Files ...`/`-Modules ...`) | Importcheck + nur gemappte Suiten (Always `test_ui_style` + Dateiregeln) |
| **Module** | Änderung an einem System (Gegner, Skill Tree, Audio, Fähigkeiten, Einstellungen, Routen …) | `tools/dev/module_test.ps1 -Module <name>` | Modulsuiten + Dateiregeln + Always |
| **Integration** | Mehrere Systeme interagieren (Fähigkeit + Synergie, Gegner + Skill Tree, HUD + Platzierung, Boss + Wellen) | `tools/dev/module_test.ps1 -Module <name> -IncludeIntegration` oder `tools/dev/quick_check.ps1 -Files ... -Tier integration` | Modul-/Dateisuite + alle Integration-Suiten (`test_profiles.json` → `integration`) |
| **Full Regression** | Architektur, zentrale Systeme (`game.gd`, `hud.gd`, `ui_style.gd`), mehrere gekoppelte Module, Phasenabschluss, Release | `tools/dev/full_test.ps1` | alle Suiten in `tests/test_*.gd` + Importcheck |
| **Visual QA** | **Nur bei sichtbaren Änderungen** (HUD, Panels, Modelle, Texturen, Animationen, Shader, Menüs, Beleuchtung) | `tools/qa/run_qa.ps1 -Scenario smoke` | echtes Fenster **1920×1080**, PNG-Screenshots, Sichtprüfung durch die KI |
| **Performance** | Änderungen an Hotpaths, Pools, Darstellung, Game-Loops | `tools/performance/run_bench.ps1 [-NoLod]` | echtes Fenster 1920×1080, VSync aus, Szenarien `enemies100,enemies300,combat,wave8` |

**Sichtbare Prüfungen finden ausschließlich bei 1920×1080 statt.** Keine Screenshot-Reihen in anderen Auflösungen.

## 2. Test-Runner direkt

```bash
GODOT="/c/Users/FynnKubat/Downloads/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe"
export EB_SETTINGS_PATH="$TEMP/eb_settings_test.cfg"
export EB_PROGRESS_PATH="$TEMP/eb_progress_test.json"

# alle Suiten
"$GODOT" --headless --path . --script res://tests/test_runner.gd

# gezielte Suiten / Methoden
EB_TEST_SUITES="test_enemy,test_skill_tree_integration" "$GODOT" --headless --path . --script res://tests/test_runner.gd
EB_TEST_SUITES="enemy" EB_TEST_FILTER="gait" "$GODOT" --headless --path . --script res://tests/test_runner.gd
EB_TEST_LIST=1 EB_TEST_SUITES="abilities" "$GODOT" --headless --path . --script res://tests/test_runner.gd
EB_TEST_REPORT="$TEMP/eb_report.json" "$GODOT" --headless --path . --script res://tests/test_runner.gd
```

- `EB_TEST_SUITES`: Kommaliste, `test_`-Präfix optional (`enemy` == `test_enemy`), Muster erlaubt (`test_skill*`). Unbekannte Suite → Exit 1.
- `EB_TEST_FILTER`: Kommaliste von Methoden-Teilstrings (case-insensitiv).
- `EB_TEST_LIST=1`: listet Suiten und Methoden, führt nichts aus, Exit 0.
- `EB_TEST_REPORT`: schreibt JSON `{timestamp, suites:[{suite,tests,failed,ms}], tests, passed, failed, ms}`.
- Ausgabe je Suite: `SUITE <datei> tests=N failed=N ms=X`; Ergebniszeilen unverändert (`PASS ...`, `FAIL ...`, `=== Result: N tests, N passed, N failed ===`, zusätzlich `=== Duration: ... ms ===`).
- Importcheck: `"$GODOT" --headless --path . --import` (nie `.godot` löschen).
- Headless-Smoke der Hauptszene: `EB_SETTINGS_PATH="$TEMP/eb_settings_smoke.cfg" "$GODOT" --headless --path . --quit-after 150 res://scenes/main.tscn`.

## 3. Automatische Testauswahl (`tests/test_profiles.json`)

- `modules`: 16 Module (`core`, `enemy`, `combat`, `abilities`, `progression`, `waves`, `routes`, `events`, `objectives`, `world`, `audio`, `settings`, `ui`, `placement`, `visual`, `workflow`) mit ihren Suiten.
- `file_rules`: Muster → Suiten. Spezifische Regeln werden mit `fallback: true` ergänzt: Fallback-Regeln greifen nur, wenn keine spezifische Regel passt. Alle passenden spezifischen Regeln werden **vereinigt** (nie weniger testen).
- `"suites": "ALL"` (z. B. `game.gd`, `ui_style.gd`, `project.godot`, `scenes/**`) → komplette Regression. Unbekannte Skripte unter `scripts/` → vorsichtshalber `ALL`.
- `@self` bei `tests/test_*.gd` nimmt die geänderte Suite selbst; `test_runner.gd`/`test_case.gd` → `ALL`.
- `always`: `test_ui_style` (läuft bei Code-Änderungen mit, nicht bei reinen Doku-Änderungen).
- `integration`: gemeinsame Integration-Suiten für die Integrationsstufe.
- Doku-/Markdown-Änderungen ergeben keine Suiten.
- **Pflege:** Neues Skript → Regel ergänzen (und ggf. Modul). `test_workflow_tools.gd` prüft, dass alle Regeln/Module nur existierende Suiten nennen. Wenn Abhängigkeiten unklar sind: breiter eintragen statt Tests auslassen.

```powershell
powershell -File tools/dev/select_tests.ps1 -Files scripts/core/economy.gd -Tier quick      # -> test_combat_system,test_economy,...
powershell -File tools/dev/select_tests.ps1 -Modules enemy -Tier integration -List
powershell -File tools/dev/select_tests.ps1 -Tier full -Json
```

## 4. Werkzeuge

### `tools/dev/` (Windows PowerShell 5.1-kompatibel, Godot über `EB_GODOT` oder Standardpfad)

| Werkzeug | Aufgabe |
|---|---|
| `common.ps1` | Projektwurzel, Godot-Pfad, Profil-Laden, Temp-Env (`EB_SETTINGS_PATH`, `EB_PROGRESS_PATH`), Headless-Aufruf |
| `changed_files.ps1` | geänderte + unverfolgte Dateien aus Git (`-Base <ref>` optional), ohne `.godot`/`tmp_work` |
| `select_tests.ps1` | Datei-/Modulauswahl nach Profil (`-Tier quick|module|integration|full`, `-List`, `-Json`) |
| `quick_check.ps1` | Importcheck + gemappte Suiten; ohne `-Files` automatisch Git-Änderungen; `-DryRun`, `-SkipImport`, `-Modules`, `-Tier` |
| `module_test.ps1` | Modultest (`-Module a,b`, `-IncludeIntegration`, `-Files`, `-DryRun`) |
| `full_test.ps1` | komplette Regression, Log + JSON-Bericht in `$TEMP`, gibt Ergebniszeilen + Fehleranzahl aus |
| `project_report.ps1` | erzeugt den Auto-Block in `docs/architecture/PROJECT_MAP.md` (`-Update`), `-DryRun` zum Anzeigen |

### `tools/qa/` (echtes Fenster, 1920×1080)

| Datei | Aufgabe |
|---|---|
| `qa_base.gd` | wiederverwendbare Basis (`extends SceneTree`): Fenster 1920×1080 erzwingen und prüfen, Hauptszene laden, `start_battle`, `place_standard_towers`, `spawn_visible_enemies`, `set_camera`, `capture` (PNG mit Größenprüfung), `wait_frames`/`wait_seconds`, Fehlerliste, Exitcode 1 bei Fehlern |
| `qa_smoke.gd` | Standardszenario: `01_hauptmenue.png`, `02_gameplay_start.png`, `03_gegner_und_tuerme.png`, `04_gesamtuebersicht_gegner.png` |
| `qa_menu.gd` | Hauptmenü (Phase 5/7): Brückenübersicht, Hover, Tastaturfokus, Kamerafahrten zu Technik (Einstellungen), Archiv (Speicherplätze), Funk (Hilfe), Kommandositz (Beenden-Bestätigung) und Projektor-Zoom (`projector`: Holo-Planetensystem, ≥ 4 Holo-Planeten, Start-Stationspanel mit drei Speicherplätzen), Rückfahrten, Doppelklick-Sperre, neue Kampagne → HQ auf derselben Brücke, Rückkehr ins Menü; 10 Shots, 60 Checks, Perf `hauptmenue_idle`/`hq_nach_menu_start` (Flug 0,95 s + Panel) |
| `qa_hq.gd` | Venator-Brücke (Phase 5): Gesamtansicht, Strategietisch, Planetenauswahl, Briefing frei/gesperrt/nach Sieg, Einheiten, Venator-Konsole, Einstellungen, Mission, Ergebnis, Rückkehr, Hauptmenü-Zyklus; 14 Shots, Hotspot-/Kamera-Prüfung |
| `qa_save.gd`, `qa_campaign.gd` | Speichersystem- und Kampagnen-Flows inklusive HQ-/Brücken-Anbindung (21 bzw. 37 Shots); `qa_save` wartet nach „Kampagne laden“ auf die Kamerafahrt (1,35 s), `qa_campaign` startet über „Spiel starten“ → Taktik-Stationspanel → Speicherplatz 1 |
| `run_qa.ps1` | startet `tools/qa/qa_<Scenario>.gd` mit `EB_QA_OUT` (Standard `$TEMP/eb_qa`), temporären Einstellungen/Fortschritt, listet `QA_SHOT`/Fehler |

Neues QA-Szenario: `tools/qa/qa_<name>.gd` mit `extends "res://tools/qa/qa_base.gd"` und `run_scenario()`; Helfer der Basis nutzen. Aufruf `run_qa.ps1 -Scenario <name>`. Ausgaben: `QA_WINDOW window=(1920, 1080) ...`, `QA_SHOT <pfad> 1920x1080`, `QA_DONE failures=0 out=...`.

### `tools/performance/`

| Datei | Aufgabe |
|---|---|
| `bench_runtime.gd` | Fenster-Benchmark (1920×1080, VSync aus, `Engine.max_fps=0`): Szenarien `empty`, `enemies100`, `enemies300`, `combat`, `wave8`; 4 s Messung + 2 s Warmlauf; gibt FPS, Ø/p95/p99-Frame, Process-/Physics-Zeit, Draw Calls, `lod_hidden`, `in_frustum` aus |
| `run_bench.ps1` | Aufruf mit `-Scenarios`, `-Seconds`, `-Warmup`, `-NoLod` (LOD aus für A/B), `-NoShadow` (Diagnose: alle Gegner ohne Schatten), `-OutLog` |

Umgebungsvariablen direkt: `EB_BENCH_SCENARIOS`, `EB_BENCH_SECONDS`, `EB_BENCH_WARMUP`, `EB_BENCH_NO_LOD=1`, `EB_BENCH_NO_SHADOW=1`; immer mit eigenen `EB_SETTINGS_PATH`/`EB_PROGRESS_PATH`.

## 5. Tests ergänzen

- Neue Suiten: `tests/test_<system>.gd` mit `extends TestCase`, Methoden `test_*`; Runner findet sie automatisch. In `test_profiles.json` Modul/Dateiregeln zuordnen.
- Tests für Werkzeuge/Verträge: `tests/test_workflow_tools.gd` (WaveBriefing, LOD-Schnittstelle headless, Lebensbalken-Frühausstieg, Profilkonsistenz, Werkzeugdateien, Runner-Auswahl mit `EB_TEST_LIST`).
- Visuelle Belange über `tests/test_ui_style.gd`, `test_hud.gd`, `test_hud.gd`, Modell-/Gait-Tests absichern; Bildprüfung bleibt Aufgabe der Visual QA.
- Keine Tests entfernen/abschwächen. Bei Fehler: Ursache beheben, nur den betroffenen Check wiederholen.

## 6. Abschluss und Aufräumen

- Nach Architektur-/Phasenarbeit: **ein** vollständiger Lauf (`full_test.ps1`), Importcheck inklusive, Ausgabe auf `0 failed` und keine `SCRIPT ERROR` prüfen.
- Bei Optikänderungen: QA-Lauf 1920×1080 + Screenshots ansehen; Belegbilder nur nach Auftrag in `docs/screenshots/` ablegen.
- Temporäres aufräumen: `tmp_work/` komplett löschen; `$TEMP/eb_*` außer `eb_backup_*` entfernen; `user://`-Dateien des Nutzers bleiben unberührt.
