# Interaktives 3D-Hauptquartier (Phase 3)

> **Hinweis (28.12.2026, Phase 5):** Aktueller Stand ist der Komplettumbau der
> Venator-Brücke als gemeinsame Welt für Menü und Hub: `docs/VENATOR_COMMAND_BRIDGE_OVERHAUL.md`.
>
> **Hinweis (28.12.2026, Phase 4):** Dieses Dokument beschreibt die ursprüngliche
> Hangar-Fassung („RRV Nordlicht“). Der aktuelle Hub ist die **Venator-Kommandobrücke**
> (Dateien `scripts/world/hq_hangar.gd`/`hq_ship.gd` wurden vollständig auf die Brücke
> umgebaut, Klasse/API blieben gleich). Aktueller Stand, Design-System, Funktionen,
> Tests und Performance: `docs/VENATOR_BRIDGE_AND_DESIGN_SYSTEM.md`. Die unten stehenden
> Ablauf- und Anbindungsregeln (SaveManager/CampaignProgress, Strategietisch →
> GalaxySelection) gelten unverändert weiter.

Stand: **28.12.2026** – Das Hauptquartier ist der zentrale Hub zwischen Hauptmenü,
Kampagnenfortschritt, bestehender Planetenauswahl und den Hoth-Missionen. Es ist eine
eigenständige 3D-Szene (Low-Poly-Hangar mit eigenem Raumschiff, Strategietisch,
Missionsbesprechung, Einheitenpodest und Schiffsstation) mit 2D-Overlay. Das
Hauptquartier speichert nichts selbst und besitzt keine eigene Progression.

Leitregeln: `SaveManager` und `CampaignProgress` bleiben die einzigen Speicher- und
Fortschrittssysteme; die bestehende `GalaxySelection` bleibt die einzige Planetenauswahl;
der individuelle Skill Tree bleibt das einzige Upgrade-System. Das Hauptquartier fügt
keine Planeten, Level, Einheiten, Ressourcen, Schiffs- oder Einheiten-Upgrades hinzu.

## 1. Spielfluss

```
Hauptmenü → Spiel starten / Fortsetzen → Hauptquartier
Hauptquartier → Strategietisch → bestehende GalaxySelection → Hoth-Mission → Briefing → Start
Schlacht → Ergebnisbildschirm → „Hauptquartier“ → Hauptquartier (aktualisierter Fortschritt)
Hauptquartier → „Hauptmenü“ oder Esc → Hauptmenü
```

| Auslöser | Verhalten |
|---|---|
| Hauptmenü „Spiel starten“ | Legt bei Bedarf eine neue Kampagne im ersten freien Slot an (wie bisher) und öffnet das Hauptquartier. |
| Hauptmenü „Fortsetzen“ | Lädt den letzten gültigen Slot und öffnet immer das Hauptquartier. Ein aktiver Checkpoint erscheint als „Unterbrochener Einsatz“ in der Missionsbesprechung und wird über „Einsatz fortsetzen“ mit der bestehenden Checkpoint-Wiederaufnahme geladen. |
| Neue Kampagne im Speicherplatz-Panel | Öffnet das Hauptquartier (Slot ist aktiv, Fortschritt 0/6). |
| Strategietisch | Öffnet die bestehende `GalaxySelection` über dem Hauptquartier (`_galaxy_from_hq = true`). „Zurück“ in der Auswahl führt wieder ins Hauptquartier. |
| Mission in der Besprechung | „Mission starten“ nutzt die bestehende Freischaltungsprüfung und `start_new_game()` (nur freigeschaltete Missionen; gesperrte bleiben gesperrt). |
| Ergebnisbildschirm | Der bisherige Knopf „Kampagnenkarte“ heißt jetzt „Hauptquartier“ und führt zurück ins Hauptquartier; Fortschritt, Medaillen und Rekorde kommen aus `CampaignProgress`/Save. |
| „Hauptmenü“ / Esc im HQ | Schließt das Hauptquartier sauber (`close_instant`) und öffnet das Hauptmenü; Offen/Geöffnet-Zustände der Galaxy-Auswahl werden zurückgesetzt. |
| Einstellungen im HQ | Öffnet das bestehende `SettingsPanel`; HQ-Eingaben sind währenddessen gesperrt. Nach Übernehmen/Abbrechen/Display-Bestätigung ist das HQ wieder bedienbar. |

Der direkte Weg `Game._open_campaign()` (ohne `from_hq`) bleibt für bestehende Tests und
interne Aufrufe erhalten und verhält sich wie bisher (Zurück führt ins Hauptmenü).

## 2. Szenen- und Dateistruktur

| Datei | Aufgabe |
|---|---|
| `scenes/headquarters.tscn` | Szenenwurzel (`CanvasLayer`, Layer 31; Galaxy-Auswahl bleibt Layer 32). Hängt `scripts/ui/headquarters.gd` ein. |
| `scripts/ui/headquarters.gd` (`class_name Headquarters`) | 2D-Overlay und Ablauf: Top-Leiste, Hinweis-Leiste, vier Stations-Hotspots, rechtes Panel (Schiff, Besprechung, Einheiten), Auswahlzustände, Signale, Test-Getter. Baut die 3D-Welt erst beim ersten Öffnen. |
| `scripts/world/hq_hangar.gd` (`class_name HQHangar`) | Prozedurale 3D-Welt: Kamera, Environment, Hangar-Architektur, Strategietisch, Besprechungskonsole, Einheitenpodest, Schiffsstatus-Konsole, Maschinen/Deko, MultiMeshes, Lichter, Stationsmarker, Animationen. |
| `scripts/world/hq_ship.gd` (`class_name HQShip`) | Prozedurales Raumschiff „RRV Nordlicht“ (Halcyon-Klasse) mit Triebwerken, Cockpit, Flügeln, Fraktionsmarkierungen, Positionslichtern, Wartungsdrohnen und Dampfemitter-Anschlüssen. |

Geändert: `scripts/game/game.gd` (HQ-Instanz, Signalverbindungen, Flow-Handler,
`_apply_hq_settings`), `scripts/audio/audio_defs.gd`/`audio_manager.gd` (HQ-Ambience),
`scripts/ui/hud.gd` (End-Overlay-Knopf „Hauptquartier“).

Die HQ-Instanz wird in `Game._ready()` einmal erzeugt und mit `game.add_child()` unter dem
Namen `Headquarters` eingehängt. Es gibt keine Autoloads und keine zweiten Manager.

## 3. 3D-Welt, Kamera und Inszenierung

- **Kamera:** feste Perspektive (`CAMERA_POS (0, 6.15, 16.9)`, Blick auf
  `CAMERA_LOOK (0.15, 2.85, -3.1)`, FOV 52°). Keine freie Bewegung, kein Wandklipping;
  alle Stationen liegen dauerhaft im Blickfeld.
- **Renderweg:** eigenes `SubViewport` (1920×1080, `own_world_3d`, MSAA 2×, FXAA,
  Debanding) mit `UPDATE_DISABLED`, solange das HQ geschlossen oder von der
  Planetenauswahl verdeckt ist. Die 2D-Oberfläche nutzt das logische Raster 1280×720 und
  wird über `camera.unproject_position()` an die 3D-Anker gekoppelt.
- **Hangar 07:** Boden/Wände/Träger, Leuchten, Galerien, Pfeiler, Schleusentor mit
  Kraftfeldgitter, Außenkulisse mit Schneepartikeln, rotierender Wandlüfter, Wartungskran,
  Generatorblock, Kraftfeld-Pylone, Wandkonsolen, Bodenmarkierungen und Label
  „HANGAR 07 // ECHO-KOMMANDO“. Deko: 3 `MultiMeshInstance3D` (14 Kisten, 8 Kanister,
  26 Pfosten), 10 Lichter (1 DirectionalLight + Spots/Omnis), keine Physics-Körper.
- **Strategietisch:** großer Holo-Tisch mit rotierendem Holo-Planeten, Ringen,
  Orbit-Markern, Projektionskegel, Konsolen und Holo-Licht.
- **Missionsbesprechung:** Konsole, großes Wanddisplay mit stilisierter Kartengrafik und
  Holo-Karte.
- **Einheitenpodest:** vier `TowerVisual.build(type, 1)`-Modelle (Skalierung 1.5) in der
  Reihenfolge `ahsoka`, `anakin`, `clone_trooper`, `clone_heavy` auf Podesten mit
  Akzentringen. Die Figuren nutzen dieselben Low-Poly-Modelle wie im Spiel.
- **Animationen:** Holo-Planet/Ringe/Marker, Warnlichter, Lüfter, Schiffs-Triebwerkspuls,
  Positionslichter, Wartungsdrohnen und Dampf laufen über die `_process` des Hangars und
  werden mit `set_process_enabled(false)` gestoppt, sobald das HQ zu oder verdeckt ist.
  Reduzierte Bewegung (`reduce_motion`) stoppt Daueranimationen; Partikel werden bei
  Partikelqualität `low` sowie bei reduzierter Bewegung abgeschaltet; Glow folgt der
  Grafikeinstellung.

## 4. Raumschiff „RRV Nordlicht“

- Aufklärungs-Korvette der Halcyon-Klasse, `SHIP_POS (3.0, 0, -5.8)`, `SHIP_YAW 40°`,
  Skalierung 0.9. Nase zeigt nach links vorn, Heck mit Triebwerken nach rechts vorn, so
  dass die gesamte Silhouette inklusive Triebwerken bei 1920×1080 sichtbar ist (in der
  QA geprüft).
- **Rumpf:** gestufte, gefaste Segmente, Rückenkamm, Heckaufbau, Frachttor, Cockpitkanzel
  mit Rahmen und beleuchtetem Glas, Geschützblister (nur Optik), Antennen, Leitungen,
  Fahrwerk mit Pads, Energieleitungen.
- **Flügel:** abgewinkelte Flächen mit dunklen Vorderkanten, orangen Allianzstreifen,
  abstraktem Fraktionsemblem (Starbird-Flügel) und Flügelspitzen-Flossen.
- **Triebwerke:** 2 große Gondeln + 2 zentrale Heckdüsen; 4 leuchtende Glutscheiben
  (Glow-Meshes, Ring + heller Kern) und 2 Omni-Lichter; Puls in `advance(delta)`.
- **Lichter/Effekte:** blinkende Backbord-/Steuerbord-/Heckleuchten (rot/grün/weiß),
  zwei Wartungsdrohnen auf Umlaufbahnen, drei Dampfemitter (zwei an den Gondeln, einer am
  Bug) über `add_steam_emitter()`. Hover/Auswahl der Schiffsstation hebt die Triebwerke
  leicht an (`set_highlight`).
- **Materialien/Meshes:** Presets aus `SurfaceLibrary` (`hull_venator_lp`, `metal_lp`,
  `hull_sd_lp`, `hull_stripe_lp`), Glow-Meshes werden von je zwei Triebwerken geteilt.
- **Daten:** Name, Klasse, Status, Beschreibung und technische Eckdaten stehen als
  konstante Texte in `headquarters.gd` (`SHIP_FACTS`). Es gibt keine Schiffs-Upgrades,
  Ressourcen oder Gameplay-Werte.

## 5. Interaktionssystem und Stationen

Vier Hotspot-Buttons (`Hotspot_<id>`) schweben über den 3D-Ankern
(`HQHangar.get_station_anchor(id)`). Sie zeigen Eyebrow + Titel, reagieren auf Hover mit
Hervorhebung der Station (Ringmarker, Bodenring, verstärkte Stationslichter, bei Schiff
Triebwerks-Boost) und senden UI-Sounds. Überlappende Hotspots weichen in
`Headquarters._update_hotspots()` automatisch nach unten bzw. oben aus und bleiben im
sichtbaren Bereich. Tastenkürzel: `1` Strategietisch, `2` Besprechung, `3` Truppenroster,
`4` Schiff, `Esc` Panel schließen bzw. Hauptmenü.

| Station | Anzeige | Funktion |
|---|---|---|
| Strategietisch | Kein Panel; öffnet die bestehende `GalaxySelection` | Einzige Schnittstelle zur Planetenauswahl; Fortschritt und Freischaltungen kommen aus `CampaignProgress` (über `GalaxySelection.set_progress()`). |
| Missionsbesprechung | Panel „Kampagnenlage“: Missionliste (6 Hoth-Level mit Status FREI/SIEG/GESPERRT), Detail mit Name, Beschreibung, Status, Wellen, Stufe, Missionszielen (Primär + Optional), Freigabestatus, bei Abschluss Medaille, Wertung, Ziele, Medaillen, Bestzeit, Beste Leben, Versuche und Rekordzeile; Checkpoint-Box mit „Einsatz fortsetzen“ | „Mission starten“ nur bei freigeschalteter Mission (`_on_hq_mission_start_requested` prüft `HothLevels` und `CampaignProgress.is_unlocked`); „Planetenkarte“ öffnet den Strategietisch; „Schließen“. |
| Einheitenbereich | Panel „Einsatzteam“: 2×2-Karten mit `UnitPortrait` und Namen (Ahsoka Tano, Anakin Skywalker, Clone Trooper 501st, Clone Trooper 212th), Detail mit Fraktion, Beschreibung, Rolle im Kampf, aktiver Fähigkeit (aus `AbilityData`), Abklingzeit und Skill-Tree-Hinweis | Rein informativ; keine Progression, keine Speicherung, keine globale Einheitenstufe. |
| Schiffsstation | Panel „RRV Nordlicht“: Status-Chip EINSATZBEREIT, Klasse, Beschreibung, Einsatzstatus, technische Eckdaten (10 Zeilen) und Hinweis „keine Schiffs-Upgrades“ | Rein informativ. |

Alle Panels liegen rechts (`PANEL_WIDTH = 416`, `TOP_MARGIN = 82`, `BOTTOM_MARGIN = 50`),
scrollen bei Bedarf und lassen die linke Bildhälfte mit der 3D-Szene sichtbar. Die
Top-Leiste zeigt Hauptmenü-Knopf, Marke „HAUPTQUARTIER“, Kampagnenfortschritt
(`x / 6 MISSIONEN · n %`), Speicherplatz und bei Bedarf den Checkpoint-Chip sowie
„Einstellungen“. Die Hinweis-Leiste unten erklärt die verfügbaren Aktionen.

## 6. Strategietisch-Integration

- `Headquarters.strategy_table_requested` → `Game._on_hq_strategy_table_requested()` →
  `Game._open_campaign(true)`.
- `_open_campaign(true)` setzt `_galaxy_from_hq = true`, blendet das HQ aus
  (`Headquarters.set_galaxy_open(true)`: SubViewport aus, Hangar-Prozess aus, Hotspots aus)
  und öffnet die bestehende `GalaxySelection` mit `set_progress(_progress)`.
- `GalaxySelection.back_pressed` → `Game._on_campaign_back()`: bei `_galaxy_from_hq` wird
  die Auswahl geschlossen, `_galaxy_from_hq` zurückgesetzt, das HQ aktualisiert und wieder
  eingeblendet, HQ-Ambience/Musik wiederhergestellt. Ohne HQ-Herkunft bleibt das bisherige
  Verhalten (zurück ins Hauptmenü).
- Missionsstart aus der Auswahl läuft unverändert über `_on_campaign_mission_started` →
  `start_new_game(level_id)`; das HQ wird dabei geschlossen.
- Die beiden Platzhalterplaneten (`unknown_02`, `unknown_03`) bleiben reine Projektionen.

## 7. Kampagnen- und Save-Anbindung

- Das HQ speichert nichts. Alle Anzeigen kommen aus `CampaignProgress` (via
  `GalaxyPlanetData.mission_details("hoth", level_id, _progress)`) und aus dem
  HQ-Kontext, den `Game._hq_context()` aus `SaveManager.slot_info(active_slot)` und dem
  aktiven Checkpoint baut (`slot_label`, `has_checkpoint`, `checkpoint_level_id`,
  `checkpoint_level_name`, `checkpoint_wave`, `suggested_level_id`).
- „Fortsetzen“ (`_load_and_resume_slot`) öffnet immer das HQ; der Checkpoint wird in der
  Besprechung angezeigt und über `resume_checkpoint_requested` →
  `Game._on_hq_resume_checkpoint_requested()` → `_start_checkpoint_battle(checkpoint)`
  fortgesetzt. Die Checkpoint-Wiederherstellung selbst ist unverändert.
- Nach dem Ergebnisbildschirm setzt `_on_end_campaign_pressed()` den Missionshinweis
  zurück, öffnet das HQ und schlägt die nächste offene Mission vor; die Besprechung zeigt
  den aktualisierten Fortschritt und auf Wunsch die Rekordbox der abgeschlossenen Mission.
- Einstellungen: `_apply_hq_settings()` überträgt `reduce_motion`, `glow` und
  Partikelqualität (`particles != "low"`) auf das HQ und ist in `Game._apply_runtime()`
  eingebunden. Lautstärkeregelung läuft über die bestehenden Busse.

## 8. Audio

- Neue Ambience-Layer in `AudioDefs.ambience_layers()`/`AudioManager`: `hq_generator`
  (`amb_generator.wav`, -21 dB), `hq_radar` (`amb_radar.wav`, -25 dB), `hq_ship`
  (`amb_ship_far.wav`, -19 dB). Sie sind nur beim Zustand `"hq"` aktiv; bestehende
  Zustände (`menu`, `gameplay`, Kampfmodifikatoren) bleiben unverändert.
- Im HQ: `AudioManager.set_ambience_state("hq")`, Musikzustand `"campaign"`,
  Gameplay-Emitter aus. Beim Zurückkehren aus der Planetenauswahl werden HQ-Ambience und
  -Musik wieder gesetzt.
- Interaktionssounds laufen über `Headquarters.ui_sound_requested` → `Game` →
  `AudioManager.play()` mit bestehenden Ereignissen (`ui_hover`, `ui_open`, `ui_close`,
  `ui_back`, `ui_select`, `ui_confirm`, `ui_settings_open`, `ui_error`). Keine neuen
  WAV-Dateien.
- Die Audio-Pools bleiben fest: 6 UI + 24 Welt + 8 Loop + 2 Musik + 8 Umgebung + 3 Emitter
  = 51 Knoten (`test_audio_system.gd` angepasst). Master-/Musik-/SFX-/Ambience-Lautstärke
  wirken unverändert.

## 9. Performance

- Materialien und Meshes werden in `HQHangar` und `HQShip` einmalig gebaut und
  wiederverwendet (SurfaceTool-Batches je Material, geteilte Glow-Meshes).
- Wiederkehrende Deko nutzt drei `MultiMeshInstance3D`; es gibt keine Physics-Körper und
  keine pro-Frame-Allokationen in den Animationspfaden.
- 10 Lichter im Hangar (1 DirectionalLight, wenige Spots/Omnis an Stationen), 3 Partikel-
  systeme (Außenschnee + 3 Dampfemitter am Schiff).
- SubViewport rendert nur bei sichtbarem HQ (`UPDATE_ALWAYS`), sonst `UPDATE_DISABLED`;
  Hangar-`_process` ist nur bei sichtbarem HQ aktiv.
- Messwerte aus der Fenster-QA 1920×1080 (VSync aus, `Engine.max_fps = 0`, 100 Frames):
  `hq_idle` 110,0 fps / 9,09 ms avg / 9,24 ms p95 / 527 Draw Calls / 304.443 Primitives;
  `hq_nach_sieg` 110,0 fps / 9,09 ms avg / 9,19 ms p95 / 536 Draw Calls / 308.469
  Primitives. Geometrie: 18.796 statische Dreiecke im Hangar, 4.328 Dreiecke am Schiff
  (Modellwerte aus dem QA-Lauf).

## 10. Tests und Qualitätssicherung

### 10.1 Automatisierte Tests (`tests/test_headquarters.gd`, 8 Tests)

| Test | Inhalt |
|---|---|
| `test_hq_loads_world_ship_units_and_hotspots` | Start → HQ, Welt/Schiff/Einheiten/Hotspots, 3D-Anker, Stationspositionen, Animation, Licht/Glow. |
| `test_menu_hq_switch_back_and_esc_no_duplicates` | Hauptmenü ↔ HQ, Esc/Hauptmenü-Knopf, keine doppelten Manager/Instanzen/Signalverbindungen, SubViewport deaktiviert. |
| `test_strategy_table_opens_existing_galaxy_and_back_returns_to_hq` | Strategietisch öffnet dieselbe `GalaxySelection`, Fortschritt, Zurück ins HQ, Missionsstart über Auswahl, Fortschritt in der Besprechung. |
| `test_briefing_progress_records_and_locked_missions` | Besprechung mit Fortschritt/Rekorden/Medaillen, Freischaltung, gesperrte Mission nicht startbar, Start freier Mission über bestehende Logik. |
| `test_continue_and_checkpoint_resume_via_hq` | „Fortsetzen“ lädt Slot und öffnet HQ mit Checkpoint-Chip; „Einsatz fortsetzen“ stellt die Schlacht wieder her. |
| `test_return_to_hq_after_mission_result` | Sieg/Niederlage → Ergebnisbildschirm → „Hauptquartier“ → HQ mit aktualisiertem Stand, keine Duplikate. |
| `test_hq_units_panel_information_and_ship_panel` | Vier Einheiten mit Daten aus `GameData`/`AbilityData`, keine Progression; Schiffsdaten und Hinweis „keine Upgrades“. |
| `test_hq_audio_settings_and_cleanup` | HQ-Ambience/Musik, UI-Sounds, Einstellungen aus dem HQ (Grafik/A11y/Partikel), Cleanup ohne Doppelprozesse. |

Ergebnis: **8/8 grün** (~28 s). `test_headquarters` ist in `tests/test_profiles.json` bei
Integration, Modul `campaign`/`audio`/`ui` und den Dateiregeln für
`scripts/ui/headquarters.gd` und `scripts/world/hq_*.gd` eingetragen.

Angepasste Fenster-QA-Skripte (1920×1080): `qa_save` (92 Checks ok, 0 Fehler, 21
Screenshots) und `qa_campaign` (214 Checks ok, 0 Fehler, 37 Screenshots). Beide laufen mit
isoliertem Speicher und prüfen den neuen Flow (HQ nach Neue Kampagne/Fortsetzen,
Checkpoint über „Einsatz fortsetzen“, Rekorde in der Besprechung, Strategietisch →
Auswahl, „Zurück“ ins HQ, Rückkehr nach der Partie ins HQ).

Angepasste bestehende Suiten (neuer Flow, Assertions nicht abgeschwächt):
`test_campaign_screen.gd` (Start → HQ → Strategietisch; End-Knopf „Hauptquartier“),
`test_galaxy_selection.gd` (direkter Galaxy-Einstieg für Galaxy-Tests; Rückkehr nach
Partie über HQ), `test_save_system.gd` (Continue/Neue Kampagne/Slot → HQ, Checkpoint über
„Einsatz fortsetzen“, Fortschritt in Besprechung/Auswahl), `test_game_scene.gd` und
`test_phase4_4_qa.gd` (Start → HQ → Strategietisch → Auswahl → Schlacht),
`test_audio_system.gd` (51 Pool-Knoten inkl. 3 HQ-Ambience-Layer).

### 10.2 Fenster-QA 1920×1080 (`tools/qa/qa_hq.gd`, Szenario `hq`)

Aufruf: `powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/qa/run_qa.ps1 -Scenario hq -OutDir $TEMP\eb_hq_qa`

Ergebnis des letzten Laufs: **`QA_DONE failures=0`, 123 Checks ok, 0 Fehler, 14 Screenshots,
alle 1920×1080**, 2 Perfmessungen. Der Treiber nutzt echte Mausklicks auf Hotspots,
Panels und Galaxy-Knöpfe und prüft: HQ-Laden, 3D-Daten (Schiff, Einheiten, Lichter,
MultiMeshes, SubViewport), Hotspot-Lage im Bild, Hover-Hervorhebung, Strategietisch →
bestehende Auswahl, Fortschritt 0/6, Zurück ins HQ, Besprechung (frei/gesperrt, Start
gesperrt), Einheitenbereich (4 Karten, Detail 212th), Schiffsstation, Einstellungen aus
dem HQ, Rückkehr ins Hauptmenü ohne Duplikate, erneuter Start, Mission aus der
Besprechung, Ergebnisbildschirm mit „Hauptquartier“, Rückkehr ins HQ mit 1/6-Fortschritt,
Rekordbox (Medaille Bronze, Bestzeit 02:34) und Vorschlag der nächsten freien Mission.

Screenshots in `docs/screenshots/hq_1920x1080/`:

| Datei | Inhalt |
|---|---|
| `01_hq_gesamtansicht.png` | Hauptquartier Gesamtansicht mit Top-Leiste, Hotspots und Hinweis-Leiste |
| `02_hangar_mit_schiff.png` | Hangar mit Raumschiff, Hover-Hervorhebung der Schiffsstation |
| `03_strategietisch.png` | Strategietisch mit Hover-Hervorhebung |
| `04_planetenauswahl.png` | Geöffnete bestehende 3D-Planetenauswahl (0/6) |
| `05_missionsbesprechung.png` | Missionsbesprechung mit freier Mission Echo Base |
| `06_besprechung_gesperrt.png` | Besprechung mit gesperrter Mission Glacier Fortress |
| `07_einheitenbereich.png` | Einheiten-Informationsbereich mit vier Karten |
| `08_einheiten_212th.png` | Detailansicht Clone Trooper 212th |
| `09_schiffsstation.png` | Schiffsstation „RRV Nordlicht“ mit technischen Eckdaten |
| `10_hq_einstellungen.png` | Einstellungen über dem Hauptquartier |
| `11_mission_gestartet.png` | Übergang in die gestartete Echo-Base-Mission mit HUD |
| `12_ergebnis_nach_mission.png` | Ergebnisbildschirm mit Knopf „Hauptquartier“ |
| `13_hq_nach_mission.png` | Hauptquartier nach der Mission mit Fortschritt 1/6 |
| `14_hq_besprechung_nach_sieg.png` | Besprechung mit Rekordbox (Medaille, Bestzeit, Bestwerte) |

Im QA-Lauf gefundene und behobene Mängel:

- Hotspots „Missionsbesprechung“ und „Truppenroster“ überlappten sich links; der obere
  Button war nicht klickbar. Behoben durch versetzte 3D-Anker und automatische
  Überlappungsvermeidung in `_update_hotspots()`; Tooltips der Hotspots entfernt, damit
  nichts die Szene überdeckt.
- Das Schiff ragte mit Heck und Triebwerken aus dem rechten Bildrand (hinter Panel/UI).
  Behoben durch neue Position/Ausrichtung/Skalierung (`SHIP_POS`, `SHIP_YAW 40°`,
  `SHIP_SCALE 0.9`), angepasste Kabel, Bodenmarker und Schiffsstatus-Konsole.
- Triebwerks-Glutscheiben lagen innerhalb der Düsen und waren unsichtbar. Behoben durch
  Verschieben hinter die Düsenöffnung; Cockpitglas heller beleuchtet.
- Rekordbox der Besprechung lag unterhalb des sichtbaren Bereichs. Behoben: Freigabe-/
  Bestwerte-Box erscheint jetzt direkt unter der Statuszeile.
- Nach einer Mission schlug die Besprechung die zuletzt gespielte statt der nächsten
  offenen Mission vor. Behoben durch Zurücksetzen des Missionshinweises in
  `_on_end_campaign_pressed()`.

## 11. Bekannte Einschränkungen

- **Feste Kamera:** keine freie Bewegung; die Inszenierung ist auf 16:9 und das logische
  Raster 1280×720 ausgelegt (skaliert auf andere unterstützte Auflösungen). Visuelle QA
  wurde nur bei 1920×1080 durchgeführt.
- **Keine Persistenz im HQ:** Ausgewählte Mission/Einheit und Panelzustand werden nicht
  gespeichert; nach erneutem Öffnen schlägt das HQ die nächste offene Mission und Ahsoka
  vor.
- **Schiff/Einheiten sind rein informativ:** keine Schiffs- oder Einheiten-Upgrades,
  keine Ressourcen, keine globale Progression; die Einheitenmodelle sind statische
  `TowerVisual`-Darstellungen.
- **Sprache:** Die neue HQ-Oberfläche ist deutsch; die bestehenden englischen
  Modellbezeichnungen (z. B. „Echo Base Perimeter“) stammen aus den unveränderten
  Leveldaten.
- **Audio:** Die HQ-Atmosphäre nutzt vorhandene WAV-Dateien über drei neue Ambience-Layer;
  es gibt keine neuen Hologramm-/Konsolen-Sounds, die Interaktionen verwenden die
  bestehenden UI-Sounds. Die Audioqualität wurde nicht mit menschlichem Gehör, sondern
  über die Audio-Tests und QA-Zustände geprüft.
- **Performance:** Die Messwerte stammen aus dem QA-Lauf mit VSync aus; andere GPUs oder
  Auflösungen wurden nicht gemessen.
