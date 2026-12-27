# AI_WORKFLOW – Verbindliche Arbeitsweise für Coding-Aufträge

Ziel: Jeder Auftrag wird **lokal, gezielt und ohne erneute Komplettanalyse** umgesetzt. Diese Regeln gelten für Freebuff und jede andere Coding-KI.

## Regel 1 – Aufgabenbereich zuerst begrenzen

1. Auftrag einer Aufgabenart aus `docs/architecture/TASK_MAP.md` zuordnen.
2. Dort genannte Dateien und Tests als Startpunkt nehmen.
3. `docs/architecture/PROJECT_MAP.md` nur für die Orientierung lesen (Ordner, zuständiges System). **Nicht** das ganze Projekt durchsuchen, wenn der Auftrag ein Modul betrifft.

## Regel 2 – Bestehenden Code verstehen, nur relevante Abhängigkeiten

- Nur die Dateien aus der TASK_MAP plus deren direkte Abhängigkeiten lesen (`DEPENDENCY_MAP.md`), Hotspots gezielt mit `code_search`/`read_files` (Bereiche statt ganzer Riesen-Dateien).
- Bei unklarer Zuständigkeit: `DEPENDENCY_MAP.md` und die dort genannte Fachdoku lesen, bevor Code geändert wird.
- Vorhandene Muster und APIs übernehmen (gleiche Helfer, gleiche Datenorte, gleiche Signalwege).

## Regel 3 – Kleine, lokale Änderungen bevorzugen

- Funktionierendes nicht neu bauen, wenn eine gezielte Erweiterung reicht. Keine unnötigen Manager, Autoloads, Abstraktionen oder Framework-Wechsel.
- Datenänderungen in `*_data.gd`/`DEFS`, Logik am zuständigen Modul, Anzeige im UI. Keine Werte doppelt halten.
- Bestehende öffentliche APIs, Testfelder und Node-Namen erhalten; bei Extraktionen dünne Weiterleitungen stehen lassen (Vorbild `WaveBriefing` in `Game`).
- Detailregeln (Skill Tree, Phase 2, UI, Grafik, Settings, Performance) stehen in `docs/architecture/CODE_GUIDELINES.md` – nur die Abschnitte lesen, die der Auftrag betrifft.

## Regel 4 – Tests passend auswählen

Stufen und Befehle: `docs/development/TEST_WORKFLOW.md`. Kurz:

| Änderung | Mindestprüfung |
|---|---|
| Doku/Text ohne Code | keine Tests (kurz gegenlesen) |
| Kleiner Bugfix, Datenwert, UI-Text | Quick Check: Import + betroffene Suiten (`tools/dev/quick_check.ps1`) |
| Ein System (z. B. Skill Tree, Gegner, Audio) | Modultest (`tools/dev/module_test.ps1 -Module ...`) + direkte Integrationstests |
| Mehrere Systeme / Fähigkeit + Synergie / HUD + Platzierung | Integrationstier (`-IncludeIntegration` oder `quick_check.ps1 -Tier integration`) |
| Zentrale Systeme (`game.gd`, `hud.gd`, `ui_style.gd`), Architektur, Phasenabschluss | Full Regression (`tools/dev/full_test.ps1`) |
| Sichtbare Optik geändert | zusätzlich Visual QA 1920×1080 (`tools/qa/run_qa.ps1`) und Bilder ansehen |
| Laufzeitpfad geändert | Benchmark (`tools/performance/run_bench.ps1`), Vorher/Nachher in `PERFORMANCE_AUDIT.md` |

- Keine Volltests nach jedem kleinen Fix. Volltest nur, wenn die Änderung ihn wirklich erfordert (siehe Tabelle) oder ein Fehler seine Ursache nicht anders eingrenzbar ist.

## Regel 5 – Visuelle Prüfungen gezielt einsetzen

- Screenshots/Fenster-QA nur, wenn sich Darstellung ändert (HUD, Panels, Modelle, Animationen, Shader, Beleuchtung, Menüs).
- **Immer 1920×1080**, echtes Fenster, nur über `tools/qa/run_qa.ps1` (Basis `tools/qa/qa_base.gd`). Neue Szenarien leiten von `qa_base.gd` ab statt neue Treiber zu schreiben.
- Screenshots wirklich ansehen; nur berichten, was sichtbar geprüft wurde. Keine Screenshot-Reihen in anderen Auflösungen.
- Bestehende Belegbilder unter `docs/screenshots/` nur ersetzen, wenn der Auftrag es verlangt; QA-Bilder standardmäßig in `$TEMP/eb_qa`.

## Regel 6 – Dokumentation nur gezielt aktualisieren

- Nur betroffene Dokumente fortschreiben:
  - Neue/geänderte Dateien oder Zuständigkeiten → `TASK_MAP.md` (und ggf. `PROJECT_MAP.md`, dann `tools/dev/project_report.ps1 -Update`).
  - Neue Regeln → `CODE_GUIDELINES.md` oder Fachdoku.
  - Neues Werkzeug/Teststufe → `TEST_WORKFLOW.md`.
  - Abgeschlossene Phase/Verifikation → `PROJECT_STATUS.md` (kurzer Abschnitt, keine Neuschreibung).
  - Performance-Änderung mit Messung → `docs/PERFORMANCE_AUDIT.md`.
  - `AGENTS.md` nur bei Änderung der Kernregeln; kompakt halten und auf Langtexte verweisen.
- `PROJECT_MAP.md`-Auto-Block nicht von Hand editieren; nur `tools/dev/project_report.ps1 -Update` bei Bedarf.

## Regel 7 – Keine Wiederholungsarbeit

- Bereits erfolgreich geprüfte Tests nicht ohne Anlass erneut starten. Wiederholen nur, wenn Änderungen das Ergebnis beeinflussen können oder ein Fehler auftritt.
- Erfolgreiche Werkzeuge wiederverwenden: `tools/dev/*` (Auswahl/Checks), `tools/qa/qa_base.gd` + `run_qa.ps1`, `tools/performance/bench_runtime.gd` + `run_bench.ps1`. Keine neuen Einmal-Testtreiber pro Runde.
- Messwerte und Logs aus `$TEMP` nur so lange behalten, wie sie gebraucht werden; `eb_backup_*` nie löschen.

## Regel 8 – Abschlussbericht kompakt halten

Nur berichten:

1. **Geänderte/neue Dateien** (kurz, gruppiert).
2. **Neue Funktionen/Verhalten** (was der Nutzer sieht/merkt).
3. **Tests/Prüfungen** (exakte Stufe, Ergebnis, ggf. Benchmark vorher/nachher).
4. **Bekannte Probleme/Grenzen** und was nicht geprüft wurde.

Keine Zusammenfassungen unveränderter Systeme, keine Wiederholung der Auftragsbeschreibung, keine Behauptungen ohne tatsächliche Prüfung.

## Konkreter Ablauf pro Auftrag

1. Auftrag lesen → TASK_MAP-Abschnitt wählen → relevante Dateien/Doku lesen.
2. Betroffene Detailregeln in `CODE_GUIDELINES.md` prüfen (z. B. Skill-Tree-Verbote, HUD-Vertrag, Phase-2-Fairness).
3. Änderung klein und datengetrieben umsetzen; bei Bedarf Sicherung/Backup erwägen (nur für Riskantes).
4. Importcheck + passende Teststufe:
   - `powershell -NoProfile -ExecutionPolicy Bypass -File tools/dev/quick_check.ps1` (automatisch per Git-Änderungen) oder
   - `... tools/dev/module_test.ps1 -Module <name>` bzw. `-IncludeIntegration`,
   - `... tools/dev/full_test.ps1` nur bei Bedarf (Großumbau, zentrale Dateien, Phasenabschluss).
5. Bei Optikänderung: `... tools/qa/run_qa.ps1` und Bilder ansehen.
6. Bei Performanceänderung: `... tools/performance/run_bench.ps1` (vorher/nachher, gleiche Einstellungen) und `PERFORMANCE_AUDIT.md` aktualisieren.
7. Betroffene Doku aktualisieren, temporäre Dateien aufräumen (`tmp_work/` löschen, `$TEMP/eb_*` außer `eb_backup_*` entfernen), kompakt berichten.

## Befehlsübersicht (Git Bash / PowerShell von der Projektwurzel)

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/dev/changed_files.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools/dev/select_tests.ps1 -Files scripts/core/economy.gd -Tier quick
powershell -NoProfile -ExecutionPolicy Bypass -File tools/dev/quick_check.ps1            # nutzt Git-Änderungen
powershell -NoProfile -ExecutionPolicy Bypass -File tools/dev/quick_check.ps1 -Files scripts/entities/tower.gd
powershell -NoProfile -ExecutionPolicy Bypass -File tools/dev/module_test.ps1 -Module enemy -IncludeIntegration
powershell -NoProfile -ExecutionPolicy Bypass -File tools/dev/full_test.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tools/dev/project_report.ps1 -Update
powershell -NoProfile -ExecutionPolicy Bypass -File tools/qa/run_qa.ps1 -Scenario smoke
powershell -NoProfile -ExecutionPolicy Bypass -File tools/performance/run_bench.ps1
```

Godot-Pfad: Standard `C:\Users\FynnKubat\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe`; abweichend `EB_GODOT` setzen. `user://settings.cfg` und `user://campaign_progress.json` werden von den Werkzeugen nie berührt (eigene `EB_SETTINGS_PATH`/`EB_PROGRESS_PATH` in `$TEMP`).
