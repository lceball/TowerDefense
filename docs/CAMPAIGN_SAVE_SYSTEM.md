# Kampagnen-Speichersystem (Phase 2)

Stand: **28.12.2026** – Drei unabhängige Speicherplätze, versionierte Spielstände,
sichere Wellen-Checkpoints, Autosave, Medaillen und Rekorde für die Hoth-Kampagne.

Leitregel: **`CampaignProgress` bleibt die zentrale Fortschrittslogik.** Der eigenständige
`SaveManager` verwaltet nur Dateien, Validierung, Migration, Backups und
Speicherplatz-Metadaten. Einheitenfortschritt bleibt in `TowerProgress` (je platziertem
Turm). Es gibt kein globales Charakterlevel und keine neue Währung.

## 1. Architektur

| Baustein | Aufgabe |
|---|---|
| `scripts/core/campaign_progress.gd` | Kampagnenfortschritt: Freischaltungen, Abschlüsse, Bestwerte, optionale Ziele, Medaillen, Rekorde, Erfolgs-/Fehlerzähler. `SAVE_VERSION = 3`, `to_dict()`/`from_dict()` unverändert dreischlüssig (`version`, `levels`, `unlocked`). |
| `scripts/core/save_manager.gd` (`class_name SaveManager`) | Dateiverwaltung: Slots anlegen/laden/speichern/löschen/überschreiben, Index, Validierung, Sanitizing, atomares Schreiben, Backups, Korruptionsbehandlung, v0→v1-Migration, Legacy-Migration. |
| `scripts/entities/tower_progress.gd` | `to_save_dict()`, `sanitize_unlocked()`, `restore_from_save()` für den individuellen Fortschritt einer Einheit. |
| `scripts/game/game.gd` | Bindet alles an den Spielablauf: Autosave nach Wellen und Schlachtende, manuelles Speichern, Vormerken, Checkpoint-Aufbau und -Wiederherstellung, Fortsetzen, Slot-Wechsel, HUD-/Pausenstatus. |
| `scripts/ui/save_slots_panel.gd` | Speicherplatz-Auswahl mit drei Karten, Aktionen, Bestätigungsdialogen und Banner. |
| `scripts/ui/main_menu.gd` | Schaltflächen „Spiel starten“, „Fortsetzen“, „Kampagne laden“; „Fortsetzen“ nur bei gültigem Stand aktiv. |
| `scripts/ui/pause_menu.gd` | Knopf „Speichern“ und Statuszeile mit dem tatsächlichen Speicherzustand. |
| `scripts/ui/hud.gd` | Dezenter Speicherindikator, Prep-Fenster mit Kennzeichnung „Checkpoint geladen“, End-Chips für Medaillenstufe und Rekord. |
| `scripts/ui/galaxy_planet_data.gd` | Missionstexte mit Rekordzeile („Stufe X · Bestwert N Leben · Bestzeit MM:SS“). |

Nicht verändert: Gameplay-Werte, Level, Wellen, Gegner, Einheiten, Skill-Trees, Synergien,
Fähigkeiten, Planetenauswahl, Grafik- und Audioeinstellungen, Low-Poly-Stil.

## 2. Ablage und Dateien

Alles liegt unter Godot `user://`, nie unter `res://`. Standardordner: `user://saves/`.
`user://settings.cfg` bleibt separat und wird vom Speichersystem nie geschrieben.

| Datei | Inhalt |
|---|---|
| `slot_1.json` … `slot_3.json` | Aktueller Spielstand je Speicherplatz |
| `slot_N.bak.json` | Sicherung des vorherigen gültigen Spielstands |
| `slot_N.tmp.json` | Temporäre Datei während des Schreibens (wird danach umbenannt) |
| `slot_N.corrupt.json` | Beiseitegelegte beschädigte Datei nach Wiederherstellung aus Backup |
| `save_index.json` | Zuletzt verwendeter Speicherplatz (`{"version":1,"last_slot":N}`) |
| `legacy_campaign_progress.backup.json` | Sicherung der alten `campaign_progress.json` vor der Migration |

Zusätzlich legt die Legacy-Migration neben der alten Datei eine Sicherung
`campaign_progress.json.pre_save_system.bak` an. Die alte `campaign_progress.json` selbst
bleibt unverändert liegen.

## 3. Datenformat (Version 1)

Jede Speicherdatei ist ein versioniertes JSON-Objekt (Envelope):

| Schlüssel | Typ | Bedeutung |
|---|---|---|
| `save_version` | int | Formatversion, aktuell `1` (Konstante `SaveManager.SAVE_VERSION`) |
| `slot_id` | int | Speicherplatz 1–3; muss zum Dateinamen passen |
| `created_at` | String | Zeitpunkt der Slot-Erstellung (lokale Systemzeit) |
| `last_saved_at` | String | Zeitpunkt der letzten Speicherung |
| `campaign_data` | Dictionary | Ergebnis von `CampaignProgress.to_dict()` (Version 3) |
| `level_progress` | Dictionary | `last_planet_id`, `last_level_id`, `playtime_seconds`, `migrated_from`, `last_played_at` |
| `active_checkpoint` | Dictionary | Letzter sicherer Speicherpunkt zwischen zwei Wellen; leer, wenn keiner aktiv ist |
| `mission_records` | Dictionary | Rekordübersicht je Level (`CampaignProgress.mission_records()`) |

### `campaign_data` (Version 3)

- `version`: `3`
- `unlocked`: Array der freigeschalteten Level-Schlüssel (`"hoth/echo_base"`, …)
- `levels`: je Level-Schlüssel ein Eintrag mit:
  - `completed` (bool), `best_wave` (int)
  - `rating` (`S`/`A`/`B`/`C`), `rating_score` (int), `medals` (int)
  - `objectives` (Dictionary Ziel-ID → `true`)
  - `lives_left` (int, Bestwert Basisleben beim Sieg)
  - `medal_tier` (`bronze`/`silver`/`gold`)
  - `best_time_seconds` (float, Bestzeit), `last_played_at` (String)
  - `successes`, `failures` (int, Zähler)
- Rekorde werden nur verbessert, nie verschlechtert. Ein schlechterer Versuch überschreibt
  keinen Bestwert.

### `active_checkpoint`

| Feld | Inhalt |
|---|---|
| `planet_id`, `level_id` | `hoth` und gültige Level-ID |
| `completed_waves`, `next_wave` | Abgeschlossene Wellen und nächste Welle (1–9 Wellen abgeschlossen) |
| `credits`, `lives`, `max_lives` | Wirtschaft und Basiszustand |
| `battle_time` | Schlachtzeit in Sekunden |
| `towers` | Array der platzierten Einheiten (siehe unten) |
| `objectives` | `MissionObjectives.snapshot()`: Zielzustände und Boss-Status |
| `battle_stats` | `credits_earned`, `kills`, `enemy_deaths`, `towers_built` |
| `saved_at` | Zeitstempel |
| `manual` | true, wenn ein vorgemerktes manuelles Speichern diesen Punkt erzeugt hat |

Jeder Eintrag in `towers` enthält nur notwendige Gameplay-Daten:

`uid` (eindeutige Instanz-ID), `type`, `pos` (`[x, z]`), `rotation_y`, `level`, `xp`,
`xp_carry` (Rest-XP-Fortschritt unterhalb der nächsten Stufe) und `unlocked` (Skill-Knoten-IDs).
Skillpunkte, Modifikatoren und Werte werden nicht gespeichert, sondern beim Laden aus Stufe
und Knoten neu berechnet. Keine Node-Pfade, keine Meshes, keine Animationen, keine
Projektile.

### `mission_records`

Spiegelt die Rekordfelder je Level (`completed`, `lives_left`, `best_wave`, `medals`,
`rating`, `rating_score`, `objectives`, `successes`, `failures`, `best_time_seconds`,
`medal_tier`, `last_played_at`). Beim Laden führt `CampaignProgress.apply_mission_records()`
sie mit `levels` zusammen, ohne Bestwerte zu senken: Erfolge/Fehler nur nach oben, Bestzeit
nur nach unten, Medaillenstufe nur nach Rang.

## 4. Validierung und Sanitizing

`SaveManager.validate_envelope()` prüft vor jedem Laden und Speichern:

- `save_version` vorhanden und unterstützt (`1`); andere Versionen werden über die
  Migrationskette behandelt.
- `slot_id` gültig und passend zur Datei.
- `campaign_data`: Version, bekannte Level-IDs, gültige Typen/Wertebereiche, gültige
  Wertungen (`S/A/B/C`) und Medaillenstufen, Ziel-IDs.
- `level_progress`: Zahlenbereiche, bekannte Planet-/Level-IDs.
- `active_checkpoint`: gültiges Level, `completed_waves` 0–9 (erzeugt werden 1–9),
  `next_wave = completed_waves + 1`, Credits/Leben in Grenzen
  (`lives <= max_lives`), endliche Zahlen, höchstens 64 Einheiten, bekannte Einheitentypen,
  eindeutige `uid`s, Position innerhalb des Spielfelds, `level` 1–10, `xp` 0–Maximalwert,
  gültige Skill-Knoten-IDs, gültige Zielzustände (`pending`/`completed`/`failed`).
- `mission_records`: bekannte Level, Einträge als Objekt.
- Dateigröße höchstens 2 MB (`MAX_FILE_BYTES`).

`SaveManager.sanitize_envelope()` / `sanitize_checkpoint()` klemmen Zahlen in gültige
Bereiche, verwerfen unbekannte Level, unbekannte Einheitentypen, ungültige Knoten-IDs und
unbekannte optionale Felder. Unbekannte zusätzliche Felder werden ignoriert, solange die
Version passt. Manipulierte oder fehlerhafte Dateien erzeugen keine unkontrollierten Werte.

## 5. Schreibstrategie, Backups und Fehlerbehandlung

Ablauf bei `save_slot()`:

1. Envelope bauen und validieren.
2. JSON in `slot_N.tmp.json` schreiben.
3. Temporäre Datei zurücklesen und prüfen.
4. Bisherigen gültigen Stand nach `slot_N.bak.json` kopieren.
5. Temporäre Datei über `slot_N.json` legen (atomarer Ersatz).
6. Ergebnis prüfen; bei Fehler wird das Backup zurückgespielt.

Bei beschädigter Datei (`load_slot`):

- Kein Absturz, kein `push_warning` (Logging über `print`).
- Rückgabe mit `ok = false`, `status = "corrupt"`, `backup_available` und verständlicher
  Meldung.
- Ist ein gültiges Backup vorhanden, bietet die Speicherplatz-Karte „Sicherung
  wiederherstellen“ an (`restore_backup()`). Die beschädigte Datei wird als
  `slot_N.corrupt.json` beiseitegelegt, das Backup ersetzt den Slot.
- Ein Slot mit beschädigtem Stand und Backup gilt nicht als leer; „Neue Kampagne“ ist dort
  nur über Bestätigung möglich.

Fehlertexte in der Oberfläche: „Spielstand erfolgreich geladen.“, „Spielstand konnte nicht
geladen werden.“, „Sicherung wiederhergestellt.“, „Spielstand ist beschädigt.“, „Keine
gespeicherten Kampagnen vorhanden.“, „Spielstand gespeichert.“ / „Speichern
fehlgeschlagen“. Technische Details (`SaveManager: …`) stehen zusätzlich im Log.

## 6. Migration

### 6.1 Alte `campaign_progress.json` (Legacy)

`migrate_legacy_if_needed()` läuft einmal beim Start:

1. Existiert eine alte `user://campaign_progress.json` und noch kein Speicherplatz, wird
   sie zuerst nach `user://saves/legacy_campaign_progress.backup.json` und
   `campaign_progress.json.pre_save_system.bak` kopiert.
2. Der Inhalt wird als Speicherplatz 1 gespeichert (`migrated_from = "campaign_progress_v3"`,
   `last_slot = 1`). Freischaltungen, Abschlüsse, Wertung, Medaillen und Ziele bleiben
   erhalten.
3. Die alte Datei bleibt unangetastet. `settings.cfg` wird nie berührt.
4. Weitere Aufrufe sind idempotent: Sind Slots vorhanden, passiert nichts
   (`reason = "slots_exist"`).

### 6.2 Formatversionen

`_migrate_envelope()` hebt ältere Envelopes kontrolliert an (v0 → v1: fehlende Felder
ergänzen, bekannte Daten übernehmen). Nicht unterstützte Zukunftsversionen werden abgelehnt
und als beschädigt gemeldet, statt Daten falsch zu deuten.

### 6.3 Echte Migration (28.12.2026 geprüft)

Geprüft mit dem echten Benutzerprofil (`%APPDATA%/Godot/app_userdata/Star Fight`) in einem
echten Fensterlauf ohne Test-Overrides:

- Vorher/Nachher-SHA1 der alten `campaign_progress.json` identisch
  (`17497ceb…`), `settings.cfg` unverändert (`9c1e2e7a…`).
- `user://saves/slot_1.json`, `save_index.json` und
  `legacy_campaign_progress.backup.json` angelegt; `last_slot = 1`.
- Übernommen: `hoth/echo_base` abgeschlossen (Wertung B, 3 Medaillen, 3 Ziele, Bestwert
  7 Leben), `hoth/whiteout_canyon` freigeschaltet, 2 freigeschaltete Level.
- „Fortsetzen“ im Hauptmenü aktiv; zweiter Migrationsaufruf: `migrated = false`
  (`slots_exist`).
- Hinweis: Alte Daten enthalten keine Medaillenstufe und keine Bestzeit; diese Felder
  bleiben leer, statt Werte zu erfinden.

## 7. Speicherplatz-Verwaltung und UI

### 7.1 Hauptmenü

- **Spiel starten:** öffnet seit Phase 3 das Hauptquartier (`docs/HEADQUARTERS.md`); die
  bestehende Planetenauswahl wird über den Strategietisch geöffnet. Ohne aktiven Slot wird
  automatisch ein freier Speicherplatz als neue Kampagne angelegt und gebunden. Sind alle
  Plätze belegt oder beschädigt, öffnet sich die Speicherplatzwahl mit Hinweis.
- **Fortsetzen:** nur aktiv, wenn der zuletzt verwendete Speicherplatz gültig ist. Lädt den
  letzten Slot und öffnet immer das Hauptquartier. Ein aktiver Checkpoint wird dort in der
  Missionsbesprechung als „Unterbrochener Einsatz“ angezeigt und über „Einsatz fortsetzen“
  im Vorbereitungsfenster geladen (bestehende Checkpoint-Wiederaufnahme); ohne Checkpoint
  zeigt die Besprechung den Kampagnenstand und der Strategietisch öffnet die Auswahl. Bei
  beschädigtem Stand erscheint die Speicherplatzwahl mit Fehlermeldung und Backup-Angebot.
- **Kampagne laden:** öffnet die Speicherplatzwahl; „Neue Kampagne“ und „Fortsetzen“
  öffnen danach das Hauptquartier.
- **Nach der Mission:** Der Ergebnisbildschirm bleibt unverändert; sein Knopf heißt jetzt
  „Hauptquartier“ und kehrt ins HQ zurück, das Fortschritt, Medaillen und Rekorde aus
  `CampaignProgress`/Save anzeigt.

### 7.2 Speicherplatz-Auswahl (`SaveSlotsPanel`)

Drei Karten zeigen: Slot-Nummer, Status-Chip (`AKTIV`, `BEREIT`, `LEER`, `BESCHÄDIGT`),
Kampagnenstatus („Aktiv · 1 / 6 Missionen“), Planet, zuletzt gespieltes Level, Fortschritt
mit Balken, beste Stufe/Medaillen, Spielzeit, Speicherdatum sowie Checkpoint-Zeile
(„Checkpoint · Welle N · Level“), falls vorhanden.

Aktionen:

- Leer: „Neue Kampagne starten“.
- Belegt: „Fortsetzen“, „Neue Kampagne“ (mit Sicherheitsabfrage vor dem Überschreiben),
  „Löschen“ (mit Sicherheitsabfrage).
- Beschädigt mit Backup: „Sicherung wiederherstellen“, „Neue Kampagne starten“ (bestätigt),
  „Beschädigten Platz löschen“.
- Beschädigt ohne Backup: „Neue Kampagne starten“ (bestätigt), „Löschen“.

Bestätigungsdialoge (`ConfirmDialog`) nennen Slot und Folge. Abbrechen ist immer möglich.
`SaveSlotsPanel.refresh()` entfernt alte Karten per `remove_child` + `queue_free`, damit
kein Button während seiner eigenen Signalemission freigegeben wird. Autowrap-Labels in
Karten haben eine feste Mindestbreite (280 px, Info-Werte 200 px), damit die
Mindesthöhenberechnung das Panel nicht aus dem Bild schiebt (im Fenster-QA mit
beschädigtem Slot gefunden und behoben).

Nach Aktionen erscheint ein Banner in der Auswahl (z. B. „Sicherung wiederhergestellt –
Speicherplatz 2 ist wieder spielbar.“). Beim Schließen wird ein gelöschter aktiver Slot
verworfen; „Spiel starten“ beginnt dann wieder frisch.

## 8. Autosave und Speicherindikator

Gespeichert wird nur an echten Ereignissen, nie pro Frame:

| Ereignis | Gespeicherter Inhalt | Ort im Code |
|---|---|---|
| Welle 1–9 abgeschlossen (Prep-Fenster öffnet) | Checkpoint der abgeschlossenen Welle (Autosave) | `Game._on_wave_completed` → `_save_checkpoint_after_wave` |
| Welle 10 abgeschlossen (Sieg) | Kampagnenfortschritt inkl. Medaille, Rekorde, Freischaltung; Checkpoint wird geleert | `Game._finish_battle(true)` → `_save_progress("saved_victory")` |
| Niederlage | Fehlerzähler, Versuche; Checkpoint wird geleert | `Game._finish_battle(false)` → `_save_progress("saved_defeat")` |
| Vorgemerktes manuelles Speichern | Checkpoint nach Wellenabschluss, `manual = true` | `_save_checkpoint_after_wave` |
| Manuelles Speichern im Prep-Fenster | sofortiger Checkpoint | `_on_save_pressed` → `_save_progress("saved_manual")` |

Neue Level-Freischaltung, Medaillen und Rekorde entstehen nur beim Sieg und sind damit
durch denselben Autosave gedeckt. Optionale Ziele werden ereignisbasiert im laufenden
Kampf verfolgt und mit dem Checkpoint bzw. beim Schlachtende gespeichert; es gibt keine
zusätzlichen Schreibvorgänge mitten in einer Welle.

Der HUD-Indikator (rechts unten, klein, über dem Rand) zeigt kurz „Speicherung vorgemerkt“,
„Spielstand gespeichert“ (bei manuellem Speichern mit „· Welle N“) oder „Speichern
fehlgeschlagen“. Die Anzeige verschwindet nach kurzer Zeit und blockiert keine Eingaben.

Bei einem Speicherfehler bleibt der bestehende Stand erhalten (temporäre Datei/Backup),
der Fehler wird geloggt, der Indikator und die Pausen-Statuszeile melden ihn, und der
Knopf „Speichern“ kann erneut benutzt werden.

## 9. Manuelles Speichern und Checkpoints

### 9.1 Sichere Speicherpunkte

Ein Checkpoint entsteht nur zwischen zwei Wellen, wenn keine Welle aktiv ist
(`wave_manager.is_wave_active() == false`, Prep-Fenster offen). Gespeichert werden Level,
abgeschlossene Wellen, nächste Welle, Credits, Basisleben, alle platzierten Einheiten mit
Position, Orientierung und individuellem Fortschritt, Missionsziele samt Boss-Status,
Kampfstatistik und die aktuellen Kampagnendaten. Aktive Gegner, Projektile und Effekte
werden bewusst nicht gespeichert.

### 9.2 Pausenmenü

Das Pausenmenü zeigt immer den tatsächlichen Zustand:

- Welle läuft, kein Auftrag vorgemerkt: „Welle N läuft – Speichern erst nach Wellenende.
  Letzter Speicherpunkt: …“. Ein Klick auf „Speichern“ merkt die Speicherung nur vor.
- Vorgemerkt: „Speicherung vorgemerkt – erfolgt nach Abschluss der laufenden Welle.
  Letzter Speicherpunkt: …“.
- Prep-Fenster: „Zwischen zwei Wellen – Speichern erstellt sofort einen sicheren
  Speicherpunkt“ bzw. mit letztem Speicherpunkt.
- Kein Speicher verfügbar (z. B. headless ohne Testpfad): entsprechender Hinweis.

„Letzter Speicherpunkt“ nennt Wellennummer und Level des zuletzt erfolgreich gespeicherten
Checkpoints (`noch keiner`, `vor Welle 1`, `Welle N (Levelname)`). Es gibt kein falsches
Versprechen eines laufenden Schlachtstands.

Wird das Spiel während einer laufenden Welle mit vorgemerktem Speichern geschlossen,
bleibt der letzte erfolgreiche Checkpoint erhalten. Die Vormerkung selbst ist nur
Sitzungszustand.

### 9.3 Checkpoint laden

`_load_and_resume_slot()` lädt die Daten, `_start_checkpoint_battle()` startet die
Schlacht direkt im Prep-Fenster:

- `camera.go_to_gameplay(true)`, Modus `PLAYING`, kein Autostart (`_autostart = false`,
  `_auto_timer = 0`).
- `_restore_checkpoint_state()`: Credits/Leben setzen, `wave_manager.restore_completed_waves`,
  Kampfstatistik und Schlachtzeit übernehmen, alle Einheiten über
  `_restore_tower_from_checkpoint()` neu instanziieren, Auren und Synergien neu berechnen,
  Ziele aus dem Snapshot wiederherstellen (sonst Reset mit aktuellem Leben).
- HUD: Wellen-Dock rechts oben zeigt die abgeschlossene Welle und die nächste Welle
  (Titel, Gegnerzahl, Startbonus), Prep-Fenster zeigt „Checkpoint geladen · Basis X/Y ·
  Besiegte Gegner gesamt N“.
- Es startet keine Welle von selbst; der Spieler drückt „Welle N starten“ oder aktiviert
  Autostart.

## 10. Individueller Einheitenfortschritt

Jede platzierte Einheit bleibt eigenständig (`Tower.progress`, eigene `uid`). Der
Checkpoint speichert je Einheit `uid`, Typ, Position, Orientierung, Stufe, XP,
freigeschaltete Knoten und Skillpunkte. Beim Laden:

- `Tower.configure(type)` setzt Basiseigenschaften.
- `tower.restore_progress_from_save(entry)` prüft Knoten-IDs gegen den Skill Tree des Typs
  (`TowerProgress.sanitize_unlocked`), setzt `xp` und `level` konsistent und berechnet die
  verfügbaren Skillpunkte aus Stufe minus ausgegebenen Kosten neu.
- `Tower._recompute_stats()` berechnet alle Werte frisch aus Basis + Skill-Mods + Aura +
  Synergie. Gespeicherte Modifikatoren werden nicht additiv übernommen; doppelte
  Anwendung ist ausgeschlossen (Test mit zwei Ahsokas und unterschiedlichen Bäumen).

Verkauf entfernt Turm und Fortschritt wie bisher. Eine neu platzierte Einheit startet
immer bei Stufe 1 mit 0 XP. Kein Fortschritt wird übertragen.

## 11. Kampagnenfortschritt, Rekorde, Medaillen

- Freischaltung bleibt linear: Level 1 frei, danach jeweils das nächste nach Sieg.
  Freigeschaltete Level sind wiederholbar; ein neuer Versuch setzt nichts zurück.
- Pro Level gespeichert: Abschluss, Bestwertung (`S/A/B/C`), Medaillen, optionale Ziele,
  beste Basisleben, Medaillenstufe, Bestzeit, Erfolgs- und Fehlerzähler, Versuche gesamt.
- **Medaillenstufe** (`CampaignProgress.medal_tier_for`, klare Kriterien):
  - **Bronze:** Mission erfolgreich abgeschlossen.
  - **Silber:** Sieg mit mindestens 60 % Basisleben und mindestens 30 % der optionalen
    Ziele (mindestens 1).
  - **Gold:** Sieg mit besiegtem Boss, mindestens 85 % Basisleben und mindestens 60 % der
    optionalen Ziele (mindestens 2, sofern Ziele vorhanden).
  - Niederlage: keine Stufe. Ohne optionale Ziele zählen nur Basisleben und Boss.
- Ein besserer Versuch aktualisiert den Rekord (Stufe, Basisleben, Wertungspunkte,
  Bestzeit); ein schlechterer ändert keinen Bestwert. Der Ergebnisbildschirm zeigt
  „Medaillenstufe X“ und „Neuer Rekord gespeichert“ nur bei tatsächlicher Verbesserung.
- Die Planetenauswahl zeigt Rekorde im Missionsdetail: „Abgeschlossen · Wertung B ·
  3 Medaillen · 3 Ziele · Stufe Silber · Bestwert 20 Leben · Bestzeit 02:34“.
- Spielzeit wird als aktive Schlachtzeit gezählt (ohne Pause, Menüs, Einstellungen oder
  Skill-Tree-Pause) und beim Speichern fortgeschrieben.
- Keine neue Währung: Credits bleiben reine Spielwährung.

## 12. Kompatibilitätsmodus und Umgebungsvariablen

| Umgebung | Verhalten |
|---|---|
| Nichts gesetzt, Fenster/Desktop | Normalmodus: `user://saves/`, drei Slots, Migration, Autosave, UI |
| `EB_SAVE_DIR` gesetzt | Eigener Speicherordner (Tests, QA, Benchmarks); Normalmodus |
| Nur `EB_PROGRESS_PATH` gesetzt (ohne `EB_SAVE_DIR`) | Legacy-Kompatibilitätsmodus für bestehende Tests/QA: Slot-Verwaltung aus, `last_slot()` 0, „Fortsetzen“ aus, `save_slot` schreibt die alte CampaignProgress-Datei (Format 3) |
| Headless ohne beide Variablen | `storage_allowed() == false`: Speichern aus, keine Schreibzugriffe |

`EB_SETTINGS_PATH` bleibt unabhängig davon für Einstellungen zuständig. Tests und QA
isolieren Fortschritt und Saves immer über diese Variablen; die echten Nutzerdaten werden
nicht als Testquelle verwendet.

## 13. Tests

### 13.1 Automatisierte Tests (`tests/test_save_system.gd`, 9 Tests)

Die Tests schreiben echte Dateien in `user://test_save_system_slots`, laden sie mit neuen
`SaveManager`-/`Game`-Instanzen neu und prüfen die Dateien direkt:

1. `test_save_manager_slots_create_save_load_delete_overwrite` – neue Kampagne, speichern,
   laden, löschen, überschreiben, Index/`last_slot`, doppelte Aktionen.
2. `test_save_manager_corrupt_backup_validation_and_write_failure` – beschädigte Datei,
   Backup-Wiederherstellung, Validierungsfehler, Schreibfehler ohne Datenverlust.
3. `test_legacy_migration_is_backed_up_preserved_and_idempotent` – Legacy-Migration,
   Sicherungen, Erhalt der Daten, Idempotenz.
4. `test_versioned_migration_v0_and_future_version` – v0→v1-Migration, Ablehnung von v99.
5. `test_campaign_records_medals_all_levels_and_three_independent_slots` – Levelabschlüsse,
   Freischaltungen, Wiederholung, Rekorde, Medaillen, optionale Ziele, drei unabhängige
   Slots, Neustart-Laden, alle sechs Level.
6. `test_tower_progress_two_ahsokas_individual_and_single_application` – zwei Ahsoka-Instanzen
   mit unterschiedlichen Skill Trees, XP/Level/Skillpunkte/Positionen, Verkauf ohne
   Übertrag, Modifikatoren nicht doppelt.
7. `test_checkpoint_autosave_manual_pending_and_restart_continue` – Checkpoint nach Welle,
   manuelles Speichern im Prep, Vormerken während Welle, Neustart über neue `Game`-Instanz,
   Wellenfortschritt, Credits, Leben, Einheiten, nächste Welle ohne Doppelstart.
8. `test_full_restart_campaign_flow_medals_records_and_all_six_levels` – kompletter Ablauf
   Spielstart → Kampagne → Level 1 → Level 2 frei → Neustart → Fortsetzen → alle sechs
   Level → Niederlage.
9. `test_save_slots_panel_confirms_backup_restore_and_failed_save_recovery` – Panel,
   Bestätigungen (Überschreiben/Löschen), Backup-Wiederherstellung, Fehleranzeige und
   erneuter Speicherversuch.

Ergebnis: **9/9 grün, 0 Engine-Fehler** (~23 s). Fokussierte Gruppe aus
`test_save_system`, `test_galaxy_selection`, `test_main_menu`, `test_hud`:
**49/49 Tests grün**. Vollständige Regression siehe Abschnitt 16.

### 13.2 Fenster-QA 1920×1080 (`tools/qa/qa_save.gd`, Szenario `save`)

`tools/qa/run_qa.ps1 -Scenario save` startet das echte Spiel im Fenster bei 1920×1080 mit
isoliertem `EB_SAVE_DIR` und `EB_PROGRESS_PATH`. Der Lauf prüft echte UI-Pfade und Dateien
(Phase-3-Anpassung: Neue Kampagne und „Fortsetzen“ öffnen das Hauptquartier, Checkpoint
über „Einsatz fortsetzen“, Rekorde in der Besprechung und der Strategietisch zur Auswahl;
siehe `docs/HEADQUARTERS.md` §10):

**Ergebnis (Phase 2): `QA_DONE failures=0`, 82 Checks, 18 Screenshots, alle 1920×1080.**
Phase-3-Nachtrag: `tools/qa/qa_save.gd` wurde auf den HQ-Flow erweitert (21 Screenshots),
siehe `docs/HEADQUARTERS.md` §10 und `PROJECT_STATUS.md`.

Ablauf: leeres Hauptmenü („Fortsetzen“ aus) → leere Speicherplätze → neue Kampagne →
Einheiten platzieren → Pause mit vorgemerktem Speichern in Welle 1 → Prep-Fenster mit
Autosave → Pause im Prep (sofort speichern) → Vormerken in Welle 2 → Prep nach Welle 2 →
Hauptmenü mit aktivem „Fortsetzen“ → Checkpoint laden (Einheiten mit Stufe 5,
2 Skillpunkten und Positionen) → Welle 2 abschließen, Sieg mit Medaille und Rekord →
belegte Slots → Überschreiben-Bestätigung → Löschen-Bestätigung → beschädigter Slot mit
Backup-Angebot → Backup wiederherstellen → Planetenauswahl mit Rekordanzeige.

Screenshots in `docs/screenshots/campaign_save_1920x1080/`:

| Datei | Inhalt |
|---|---|
| `01_main_menu_empty.png` | Hauptmenü ohne Spielstand, „Fortsetzen“ deaktiviert |
| `02_slots_empty.png` | Drei leere Speicherplätze |
| `03_galaxy_new_campaign.png` | Planetenauswahl nach neuem Kampagnenstart |
| `04_battle_units_ready.png` | Schlacht mit platzierten Einheiten |
| `05_pause_save_pending_wave1.png` | Pause in Welle 1, Speicherung vorgemerkt |
| `06_prep_wave1_autosaved.png` | Prep-Fenster nach Welle 1, Autosave |
| `07_pause_save_prep.png` | Pause im Prep-Fenster, sofort speicherbar |
| `08_pause_save_pending_wave2.png` | Pause in Welle 2, vorgemerkt mit letztem Speicherpunkt |
| `09_prep_wave2_saved.png` | Prep-Fenster nach Welle 2 |
| `10_main_menu_continue.png` | Hauptmenü mit aktivem „Fortsetzen“ |
| `11_checkpoint_loaded_units.png` | Geladener Checkpoint: Prep-Fenster, Einheit Stufe 5/2 Skillpunkte, Wellen-Dock Welle 3 |
| `12_victory_medal_record.png` | Sieg mit „Medaillenstufe Silber“ und „Neuer Rekord gespeichert“ |
| `13_slots_occupied.png` | Belegte Speicherplätze mit Fortschritt, Medaillen, Spielzeit |
| `14_confirm_overwrite.png` | Sicherheitsabfrage vor dem Überschreiben |
| `15_confirm_delete.png` | Sicherheitsabfrage vor dem Löschen |
| `16_slot_corrupt_backup.png` | Beschädigter Slot 2 mit „Sicherung wiederherstellen“ |
| `17_backup_restored.png` | Slot 2 wieder spielbar, Banner „Sicherung wiederhergestellt“ |
| `18_galaxy_records.png` | Hoth-Missionsdetail mit Rekordzeile (Stufe Silber, Bestwert 20 Leben, Bestzeit) |

Im QA-Lauf gefundene und behobene Mängel:

- Pause-Status zeigte nach Wellenende/Checkpoint-Laden falsche Texte (`Engine.time_scale = 0`
  blockierte Testwartezeiten) → echte Wartezeiten und Statustexte korrigiert.
- `SaveSlotsPanel.refresh()` gab Buttons während der Signalemission frei → `queue_free`.
- `push_warning` beendete den fenstrierten QA-Lauf bei `*>`-Umleitung hart → Speicher-Log
  nutzt `print`.
- Wellen-Dock rechts oben zeigte nach Checkpoint-Laden noch „Welle 1“ → `Game` setzt Welle
  und nächste Welle nun korrekt.
- Beschädigte Slot-Karte mit langen Autowrap-Texten ließ die Panel-Mindesthöhe auf ~3950 px
  wachsen und schob das Panel aus dem 1080p-Bild → feste Mindestbreiten für Autowrap-Labels.
- QA-Ablauf für Screenshot 18 öffnete die Hoth-Detailansicht nicht (Aktivierungsübergang
  nicht abgeschlossen) → Übergang im QA-Treiber abgeschlossen.

## 14. Bekannte Einschränkungen

- **Kein Speichern mitten in einer Welle.** Laufende Gegner, Projektile, Effekte und
  Animationen werden nicht serialisiert. Manuelles Speichern während einer Welle merkt nur
  vor; der letzte erfolgreiche Checkpoint bleibt bis dahin gültig.
- **Vormerkung nicht dauerhaft.** Eine vorgemerkte Speicherung gilt nur für die laufende
  Sitzung. Wird das Spiel vor Wellenende geschlossen, bleibt der letzte Checkpoint.
- **Checkpoint nur zwischen Wellen 1–9.** Nach Welle 10 endet die Schlacht (Sieg/Niederlage);
  ein Checkpoint wird dort mit dem Schlachtende geleert.
- **„Fortsetzen“ lädt nur den zuletzt verwendeten Slot.** Andere Slots werden über
  „Kampagne laden“ gewählt. Ein beschädigter letzter Slot öffnet die Auswahl mit
  Fehlermeldung.
- **Legacy-Daten ohne neue Felder.** Aus der alten `campaign_progress.json` übernommene
  Level haben keine Medaillenstufe und keine Bestzeit; die Anzeige lässt diese Teile weg.
- **Spielzeit zählt nur aktive Schlachtzeit**, nicht Menü-, Pausen- oder
  Einstellungszeit.
- **Headless ohne Testvariablen** speichert nicht (`storage_allowed() == false`); das ist
  für automatisierte Läufe ohne Dateizugriffe gewollt.
- **Schreibfehler** (z. B. voller Datenträger, Rechte) sind über einen Test mit
  schreibgeschütztem Ziel geprüft; reale Datenträgerfehler wurden nicht simuliert.
- **Keine Verschlüsselung, keine Cloud, kein manueller Export.** Spielstände sind lokale
  JSON-Dateien unter `user://saves/`.
- **Fenster-QA 1920×1080** nutzt wie die übrige QA skriptgesteuerte UI-Pfade im echten
  Fenster, keine physische Maus/Tastatur. Getestet wurde ein 1920×1080-Fenster; andere
  Auflösungen wurden in dieser Runde nicht visuell geprüft (UI nutzt das skalierte
  1280×720-Raster).
- **Alte Testsuiten** laufen im Legacy-Kompatibilitätsmodus weiter; sie prüfen nicht das
  neue Slotformat. Dafür sind `test_save_system.gd` und das QA-Szenario `save` zuständig.

## 15. Erweiterbarkeit

- **Neues Feld im Spielstand:** in `build_envelope()` ergänzen, in `validate_envelope()`
  prüfen, in `sanitize_envelope()` mit sicherem Rückfall versehen. Unbekannte Felder in
  alten Dateien ignoriert der Loader bereits.
- **Neue Formatversion:** `SAVE_VERSION` erhöhen und in `_migrate_envelope()` einen
  Migrationsschritt von der alten auf die neue Version ergänzen; danach Tests für alte
  Dateien erweitern.
- **Neuer Planet / neue Level:** erfordert nur gültige Einträge in `CampaignData` bzw.
  `HothLevels`; Validierung, `slot_info()` und Rekordanzeige lesen die Level-IDs
  datengetrieben. Die Speicherplatz-Struktur ist nicht auf Hoth festgelegt, außer der
  Checkpoint-Validierung (`planet_id == "hoth"`), die mit dem nächsten spielbaren Planeten
  erweitert wird.
- **Neue Autosave-Ereignisse:** nur an diskreten, abgeschlossenen Zuständen über
  `Game._save_progress()` speichern, nie pro Frame.

## 16. Verifikation und Regression

- **Modultests:** `test_save_system.gd` 9/9 grün, 0 `SCRIPT ERROR`.
- **Fokussierte Gruppe:** 4 Suiten, 49/49 Tests grün (70,6 s, Exit 0).
- **Fenster-QA 1920×1080 (`save`):** 82 Checks, 0 Fehler, 18 Screenshots, alle gesichtet.
- **Echte Legacy-Migration:** im echten Benutzerprofil geprüft (Abschnitt 6.3);
  Originaldaten und `settings.cfg` per SHA1 als unverändert bestätigt.
- **Vollständige Regression (`tools/dev/full_test.ps1 -SkipImport`, 28.12.2026):** **52 Suiten,
  531/531 Tests bestanden, 0 Fehler**, 762 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1
  vorbestehende ObjectDB-Leakwarnung beim Beenden. Vorher: 51 Suiten / 522 Tests.
