# Projektstatus – Echo Base: Schlacht von Hoth (Godot 4.8)

Stand: 22.12.2026 – **Schritte 1–3 und Schritt 4 sind abgeschlossen: Teilschritte 4.1 (Sonne im Standardblick, Turmmodelle, Turmauswahl, Upgrade/Verkauf), 4.2 (Gegnermodelle und Gegneranimationen), 4.3 (vollständiges Kampfsystem und Originalwellen) und 4.4 (Belastungstest, Performance-Optimierung, Abschluss-QA) sind erledigt. In Schritt 5 sind der Feinschliff an 3D-Welt und Türmen sowie die vollständige GUI- und HUD-Überarbeitung abgeschlossen (243/243 Tests grün).** Offen: weiterer Vergleich mit dem Original. Ausführlicher Bericht zu 4.4: `docs/ABSCHLUSSBERICHT_4_4.md`.

## Letzte Aktualisierung – Feinschliff und vollständige GUI-/HUD-Überarbeitung

- **Feinschliff 3D:** Echo-Base-Schüssel mit Stab-/Strebenverbindungen und Speiseleitungen; Turm-Zielausrichtung rechnet im gedrehten Stammraum (Kopf zielt exakt); Weg überarbeitet (dunkle Fahrbahn, Mittelstreifen, Spurrillen, Randlinien, Leitpfosten mit Lichtpunkten, Pfadfelsen).
- **GUI (einheitlich, Hoth-Stil, nur native Godot-Controls):** gemeinsames Theme (`UIStyle.build_theme()`) für Tooltips, Popup-Menüs, Scrollbars und Standardschrift auf allen UI-Wurzeln; `GlassStyleBox` mit Glas-Sheen und oberem Akzentbalken; dezente Hover-/Klick-Skalierung (`UIStyle.attach_motion`, max. 8 %, 0,12–0,14 s, achsenparallel).
- **Menüs:** Hauptmenü mit Merkmal-Chips, Icon-Plaketten, neuem Knopf „Hilfe & Anleitung“ (öffnet das Handbuch über der Menüszene); Einstellungen mit Kopfplakette, Eyebrow und Kontext; Bestätigungsdialog mit Warnplakette; neu **Pausenmenü** (Weiter, Einstellungen, Hilfe & Anleitung, Neue Schlacht, Zum Hauptmenü; Esc setzt fort) und neu **Handbuch** (Ziel, Türme, Gegner, aktuelle Tastenbelegung, Kamera, Tipps; scrollbar, Esc/„Schließen“, aus Haupt- und Pausenmenü).
- **HUD:** Status-Dock mit fünf Kennzahl-Kacheln (Credits, Leben, Welle, Gegner, Türme; Glyph, Beschriftung 11 px, Wert 20 px mit kurzem Puls bzw. rotem Impuls bei Schaden) und fünf Werkzeugknöpfen (Ton, Ansicht zurücksetzen, Pause „Ⅱ“, Hilfe, Einstellungen). Rechte Spalte mit Wellen-Dock (Status-Chip, Startknopf, Fortschrittsbalken, Info, Tempo 1×–4×, Autostart) über dem Turm-Dock. Bau-Dock mit drei Karten 204×104 (Name, Preis, Beschreibung, Tastenkappe, Werte), Kamera-Hinweis unten rechts, Toast oberhalb des Bau-Docks, Hilfe-Panel, Boss-Leiste mit „⚠ BOSS-KAMPF“ und Prozent, Phasen-Badge (bei Boss nach unten gerückt), Pausen-Badge in der freien Lücke zwischen Status-Dock und rechter Spalte. Sieg-/Niederlage-Overlay mit Emblem, Eyebrow, Kennzahlen-Chips.
- **Klick-Schutz:** `HUD.is_pointer_over_ui` über die STOP-Flächen der Docks, des Hilfe-Panels und des End-Overlays; `Game` prüft in `_unhandled_input`, `_input` (Loslassen über dem HUD bricht ein Ziehen ab) und `_handle_world_click`. Klicks auf das HUD platzieren nie einen Turm, starten kein Kameraziehen und kosten keine Credits; die freie Platzierung bleibt unverändert.
- **Steuerung:** Esc-Verhalten unverändert (Bauauswahl → Hilfe → Einstellungen); Pausenmenü über HUD-Knopf „Ⅱ“. Handbuch pausiert die Schlacht und kehrt danach in Pausenmenü bzw. Menü zurück. Einstellungen aus der Pause führen nach Abbrechen/Übernehmen zurück ins Spiel.
- **Responsiv:** `canvas_items`/`expand`, logisches Layout 1280×720; 16:9-Auflösungen skalieren automatisch. Geprüft bei 1280×720, 1920×1080 und 2560×1440: keine abgeschnittenen oder überlappenden Elemente.
- **Tests:** neue Suite `tests/test_ui_overhaul.gd` (9 Tests: Theme, Hover-/Klickbewegung, Handbuch aus dem Hauptmenü, Pausenmenü inkl. Einstellungen/Handbuch/Neue Schlacht/Hauptmenü, Klick-Schutz, Layout/Überlappungsfreiheit, HUD-Zustände und Rückmeldungen, Bestätigungsdialog). Angepasst: `tests/test_hud.gd` (Kartenmaß 204×104, Schriftgrößen Caption 11 / Wert 20 / Wellenknopf 15 / Kartenfuß 11). Gesamt **243/243 grün** (24 Suiten).
- **Screenshots (39 Bilder, `docs/screenshots/gui_*`):** `hauptmenue`, `hilfe_anleitung`, `einstellungen_grafik`, `einstellungen_tasten`, `einstellungen_sound`, `hud_spiel`, `hud_hilfe`, `hud_kampf`, `bestaetigung`, `pausenmenue`, `handbuch_pause`, `niederlage`, `sieg` – je in 1280×720, 1920×1080 und 2560×1440; gesichtet und auf Überlappung, Clipping und Lesbarkeit geprüft.

## Ziel

Das Godot-4.8-Projekt in `C:\GameDev\TowerDefense` bekommt das ursprüngliche visuelle Design des alten Spiels
„Echo Base – Schlacht von Hoth“ zurück. Die technische Basis (Godot 4.8, GDScript, Forward+, native Controls,
3D) bleibt. Das alte Backup unter `C:\Users\FynnKubat\Desktop\Tower Defense\TowerDefenseSTW` wird nur gelesen.

## Verifizierte Originaldaten (aus alter `config.js`, `spiel.js`, `render.js`, `index.html`)

- Das alte Projekt ist kein Rust-Projekt, sondern eine HTML/Canvas-JS-App. Es gibt **keine Bild-, Font- oder Texturdateien**; alle Grafik wird prozedural gezeichnet.
- **Turmtypen: 3** – `blaster` (Blaster, 60 Credits), `ion` (Ionenkanone, 110), `artillery` (Artillerie, 150). Keine weiteren Typen.
- **Gegnertypen: 3** – `stormtrooper` (Sturmtruppler, 34 LP), `atSt` (AT-ST, 150 LP), `atAt` (AT-AT, 3600 LP, Boss, 20 Schaden bei Durchbruch). Keine weiteren Typen.
- **Wellen: 10** benannte Wellen („Aufklärung“ … „AT-AT“) mit insgesamt 29 Gegnern in der Bosswelle.
- Start: 200 Credits, 20 Leben. Verkauf: 60 %. Maximal 3 Turmstufen (also 2 kaufbare Upgrades; der dritte Upgrade-Name der config.js bleibt wie im Original unerreichbar).
- Startbonus Welle n: `10 + 2·(n−1)`; Abschlussbonus: `25 + 5·n`; Autostart-Pause 2,5 s; Tempo 1×–4×.
- Karte: 960 × 640 alte Pixel, Kachel 40 px, 8 Pfadecken, Pfadlänge 2000 px. Umrechnung: **1 alter Pixel = 0,0375 m**, Spielfeld 36 m × 24 m, Godot-Koordinaten (x, z).
- Kamera-Startwerte: 44° Neigung, Zoom 1, Drehung 0. Wellenskalierung: +5 % Leben je Welle, Boss nie skaliert.

## Fortschritt

| Schritt | Inhalt | Status |
|---|---|---|
| 1 | Originaldaten, Theme-Bausteine, Platzierungsregeln, Kern-Erweiterungen | **Erledigt** – 90/90 Tests grün |
| 2 | Hauptmenü, Einstellungen, HUD im Original-Look | **Erledigt** – 151/151 Tests grün |
| 3 | Hoth-Welt: Himmel, Schnee, Echo Base, Deko, Orbitkamera | **Erledigt** – 171/171 Tests grün |
| 4.1 | Sonne im Standardblick, Turmmodelle (3 Typen, 3 Stufen), Auswahl, Reichweitenanzeige, Schussanimation, Upgrade/Verkauf | **Erledigt** – 186/186 Tests grün |
| 4.2 | Gegnermodelle und Gegneranimationen: 3 detaillierte Modelle, Idle/Bewegung/Treffer/Tod, Integration in PathFollow3D und NodePool, Boss-Leiste | **Erledigt** – 199/199 Tests grün |
| 4.3 | Vollständiges Kampfsystem und Originalwellen: Schaden/Panzerung/Ionenbonus, Verlangsamung, Flächenschaden, typspezifische Projektile, Todeseffekte, alle zehn Originalwellen, Boni, Autostart | **Erledigt** – 224/224 Tests grün |
| 4.4 | Belastungstests A/B/C, Performance-Messungen (720p/1440p), gezielte Optimierung (Schnee-MultiMesh), Funktionstest, 22 Abschluss-Screenshots, Doku | **Erledigt** – 233/233 Tests grün, Fenster-QA 45/45 |
| 5 | Feinschliff (3D: Schüssel, Turmzielausrichtung, Weg) und vollständige GUI-/HUD-Überarbeitung | **Weitgehend erledigt** – 243/243 Tests grün, 39 GUI-Screenshots |
| 5 | Vergleich mit dem Original, weitere Performance-Prüfung | Offen |

### Schritt 1 – Ergebnis

- Alle Originalwerte liegen in `scripts/core/game_data.gd` (3 Türme, 3 Gegner, 10 Wellen, Boni, Upgrades, Platzierung, Kartenlayout, Umrechnung).
- `scripts/core/placement_rules.gd`: freie Platzierung wie im Original (Abstand zu Pfad, Rand, Echo Base, anderen Türmen; Turmauswahl per Klick).
- `scripts/core/targeting.gd`: optionale Mindestreichweite (`min_range`) und `is_in_range()` ergänzt; bisheriges Verhalten bleibt Standard.
- `scripts/core/wave_manager.gd`: zweiter Modus für die Originalwellen (`set_wave_definitions`). Der bisherige Skalierungsmodus bleibt unverändert. Das Spiel nutzt vorerst weiter den Skalierungsmodus; die Umstellung auf die Originalwellen folgt in Schritt 4.
- `scripts/ui/glass_stylebox.gd` + `scripts/ui/ui_style.gd`: Farben, Schriften (SystemFont „Segoe UI“ / „Bahnschrift“) und Glas-StyleBoxen (Verlauf, runde Ecken, Rand, Schatten, Highlight, Glow, gelber Akzentbalken) als Grundlage für alle nativen Menüs und HUD-Docks.
- `project.godot`: Spielname auf „Echo Base – Schlacht von Hoth“ gesetzt.
- Screenshot: `docs/screenshots/phase1.png`.

### Schritt 2 – Ergebnis

**Hauptmenü (`scripts/ui/main_menu.gd`, `GradientLabel`)**
- Über der laufenden 3D-Szene mit Abdunklung und Schnee-Overlay; Top-Leiste („REBELLEN-KOMMANDO · HOTH-SEKTOR“ / „ECHO BASE V1.0“), Marke links (ECHO / BASE mit Farbverlauf, „SCHLACHT VON HOTH“ in Gelb, Einleitungstext), Aktionsbuttons rechts (Spiel starten, Fortsetzen deaktiviert, Einstellungen, Spiel beenden), Fußzeile unten.
- Titel, Farben, Abstände, Rundungen, Rahmen, Schatten, Glow und gelber Akzentbalken aus den alten CSS-Tokens; Zeilenumbruch und Textidentisch zum Original.
- Saubere Übergänge: Einblenden beim Start, Ausblenden beim Spielstart, Hover- und Fokus-Zustände.

**Einstellungen (`scripts/ui/settings_panel.gd`, `scripts/settings.gd`, `ConfirmDialog`)**
- Modal mit vier Tabs: Grafik, Sound, Tastenbelegung, Spiel; Kontextzeile (Hauptmenü / Laufende Schlacht · pausiert), Hinweis- und Konfliktzeile, Standardwerte / Abbrechen / Übernehmen.
- **Grafik:** Auflösung, Darstellungsmodus (Fenster, randlos, Vollbild), Grafikqualität (MSAA, Schatten, Schneefaktor), Bildrate, Schneefall – wird sofort auf das Spielfenster angewandt.
- **Sound:** Master / Musik / Effekte (0–100 %) auf den Bussen Master/Music/SFX, Stummschaltung; Busse werden beim Start angelegt.
- **Tastenbelegung:** 15 Befehle frei belegbar (`eb_*` in der InputMap), Erkennung doppelter Belegungen, Esc bricht ab, Standardwerte setzen die Belegung zurück.
- **Spiel:** Kamera-Empfindlichkeit, Kamera-Trägheit, Autostart neuer Partien, Pause bei Fokusverlust, Lebensbalken immer anzeigen; im Spiel zusätzlich „Aktuelle Schlacht verlassen“ mit Bestätigungsdialog.
- Speicherung in `user://settings.cfg` (Test-Override über `EB_SETTINGS_PATH`); erst „Übernehmen“ speichert, Sound-Regler wirken sofort als Vorschau, Abbrechen stellt den alten Stand wieder her.
- Im Spiel pausiert das Öffnen der Einstellungen die Schlacht (`Engine.time_scale = 0`), die Pause-Badge bleibt sichtbar.

**HUD (`scripts/ui/hud.gd`, `HudProgressBar`, `SwitchButton`, `SnowOverlay`)**
- Stat-Dock oben links (Credits, Leben, Welle, Gegner, Türme + 4 runde Buttons: Ton, Kamera zurücksetzen, Hilfe, Einstellungen).
- Wellen-Dock oben rechts (Startknopf mit Zuständen bereit / läuft / abgeschlossen, Fortschrittsbalken, Infozeile, Tempo 1×–4×, Autostart).
- Bau-Dock unten links mit den 3 Originalkarten (Blaster, Ionenkanone, Artillerie; Preise, Beschreibungen, Tastenkürzel, Werte; nicht verfügbare oder zu teure Karten gedimmt; ausgewählte Karte mit Glow).
- Turm-Dock rechts (Leerzustand bzw. Turminfo mit Upgrade/Verkaufen), Hinweis-Pille unten mittig, Hilfe-Overlay, Toast, Status-Badge, Pause-Badge, Boss-Leiste (vorbereitet), End-Overlay (Sieg / Niederlage).
- Layout passt sich an die Fenstergröße an (Docks max. 356 / 300 / 232 / 600 px, Abstände 12 px wie im Original).
- In Schritt 2 ist nur der Blaster baubar (Startguthaben 200, Blaster 60); Ionenkanone und Artillerie melden „… wird in Schritt 4 freigeschaltet.“ Die Wellen laufen noch im bisherigen Skalierungsmodus (Schritt 4 stellt auf die Originalwellen um).

**Spielsteuerung (`scripts/game/game.gd`, `scripts/game/camera_rig.gd`)**
- Zustände Hauptmenü / laufende Schlacht; Start, Neustart, Rückkehr ins Menü mit Bestätigung; Pause bei offenen Einstellungen, Fokusverlust und im Hauptmenü; Tempo 1×–4×; Autostart-Countdown für neue Partien.
- Tastatur: Esc schließt der Reihe nach Bauauswahl, Hilfe, Einstellungen; alle 15 Belegungen aus den Einstellungen wirken (Bauen 1–3, Verbessern U, Welle Leertaste, Autostart A, Tempo +/−, Ton M, Pause P, Kamera WASD/Pfeile, Zoom +/−/Mausrad, Reset 0, Stumm M).
- Kamera: feste Orbitkamera mit Zoom, Verschieben, optionaler Trägheit und einstellbarer Empfindlichkeit; Drehen/Kippen bleiben bis Schritt 3 Platzhalter.
- Die Spiellogik aus Schritt 1 (Wellen, Wirtschaft, Projektile, Platzierung) ist unverändert; ergänzt wurden nur kleine Hilfsfunktionen (`reset`, `release`, `cancel`, `cancel_all`).

**Screenshots (1280×720, echter Fensterlauf)**
- `docs/screenshots/phase2_menu.png` – Hauptmenü
- `docs/screenshots/phase2_settings.png` – Einstellungen (Grafik-Tab)
- `docs/screenshots/phase2_hud.png` – Gameplay mit vollständigem HUD (2 Blaster gebaut, Welle 1 läuft)
- Zusätzlich: `docs/screenshots/phase2_settings_keys.png` (Tastenbelegung), `docs/screenshots/phase2_settings_ingame.png` (Spiel-Tab im pausierten Spiel)

### Schritt 3 – Ergebnis

**3.1 Hoth-Welt (`scripts/world/*`, `scenes/world/hoth_world.tscn`, `shaders/hoth_*.gdshader`)**
- **Himmel & Atmosphäre (`hoth_environment.gd`, `hoth_sky.gdshader`):** Dämmerungshimmel mit Farbverlauf (dunkler Zenit → heller Horizont), funkelnden Sternen, dünnen Eiskristall-Schleiern, Sonnenscheibe mit Korona/Hof im Nordosten. Environment mit ACES-Tonemapping, Glow, SSAO, Dunst und Farbanpassung; Sonne als DirectionalLight3D mit 4-fachem PCF-Schatten (weich, max. 95 m) plus kühlem Fülllicht `SkyFill`; passt sich der Grafikqualität an (SSAO/Schattenweite).
- **Sternenzerstörer (`star_destroyer.gd`):** prozeduraler Keil-Rumpf (260 m) mit Facetten, Aufbauten, Brückenturm, Kuppeln, Greebles, Fensterbändern und drei Triebwerken; steht als imposante Silhouette im Nordost-Himmel (ohne Nebel).
- **Gelände (`hoth_terrain.gd`, `hoth_snow.gdshader`, `hoth_ice.gdshader`):** Höhenfeld (114 × 106 Zellen, 286 × 266 m) mit ebenem Spielfeld, sanften Verwehungen am Rand, Hügeln, Nordwand und Beckenrand; Eisgebirgsring aus 160 Segmenten mit facettierten Gipfeln; 49 Schneeverwehungen, 63 Felsen und über 88 Eissplitter als MultiMesh-Instanzen (je ein Draw Call, Sichtweiten-LOD); Schnee-Shader mit Windkämmen, Rillen und Gletscherglitzer, Eis-Shader mit Rim/Backlight.
- **Pfad & Leuchtfeuer (`hoth_world.gd`):** Wegpunkte, Pfadlinie und 6 Bauplätze unverändert wie in Schritt 1/2. Pfad als Packeisfahrbahn mit Eisschimmer, zwei Spurrillen und aufgeworfenen Schneewällen (werfen Schatten), 6 pulsierende Leuchtfeuer (cyan/amber) an den Innenecken, 2 rote Eingangspfosten.
- **Echo Base (`echo_base.gd`):** 3D-Bunker mit Fundament, Hangartor mit Leuchtbalken und „ECHO BASE“-Schild, Wartungstür/Lüftung/Rohren, pulsierendem Schildgenerator, drehbarer großer Radarschüssel, kleiner Kommandoschüssel, Antennenmast mit blinkendem Warnlicht, Dachluken, Generatorenhof mit Kühltanks, Frachtkisten, wehender Fahne (Shader) und zwei günstigen Omni-Lichtern.
- **Deko & Wetter:** zwei kreisende Snowspeeder (`sky_speeder.gd`), 3D-Schneefall und feiner Eiskristallstaub (`hoth_weather.gd`, GPUParticles3D) zusätzlich zum bestehenden 2D-Overlay; reagieren auf Schneefall- und Qualitätseinstellung.

**3.2 Freie Orbitkamera (`scripts/game/camera_rig.gd`, `scripts/game/game.gd`)**
- Linksziehen dreht (Yaw) und kippt (Pitch 7,4°–70°), Rechts-/Mittelziehen oder Shift+Linksziehen verschiebt (begrenzt auf die Karte), Mausrad zoomt auf den Punkt unter dem Mauszeiger (0,55×–1,9×), Q/E/R/F drehen/kippen auch gedrückt, 0 oder Doppelklick (bei leerer Bauauswahl) setzen zurück. Empfindlichkeit und Trägheit (Nachlauf) aus den Einstellungen, bildratenunabhängige Glättung.
- Standardblick beim Schlachtstart: Dreiviertelblick auf das ganze Spielfeld mit Echo Base rechts; im Hauptmenü langsame Panoramafahrt auf Echo Base, Berge, Himmel und Sternenzerstörer; weiche Übergänge (Menü 1,15 s, Spiel 0,95 s), Höhenprüfung verhindert Blick unter das Gelände.
- Bauen bleibt unverändert: Linksklick (ohne Ziehen) auf Bauplatz/Turm, Rechtsklick hebt die Bauauswahl auf, Klick-Erkennung erst ab 5 px Bewegung.

**3.3 Feinschliff & Performance**
- Wicklung aller prozeduralen Meshes korrigiert (Godot-Frontflächen), dadurch sichtbare, sonnenbeschienene Schneefläche, Pfadbänder und Außenhaut von Sternenzerstörer und Eisspitzen; Höhennebel entfernt, der das Spielfeld blau verdeckte; Schattenwurf und Materialien abgestimmt.
- Messung im Fensterlauf (1280×720, Qualität Hoch, D3D12/Forward+): ca. **94–110 fps**, ca. 990–1145 Draw Calls, ca. 340.000–405.000 Dreiecke inkl. Schattendurchgang; Echo Base nah ca. 108 fps. MultiMesh-Instancing (Verwehungen, Felsen, Eissplitter) und Sichtweiten-LOD sind aktiv.
- Sichtprüfung der sechs Screenshots; dabei behoben: Kamera im Gelände, zu hoher Gebirgsring (verdeckte den Sternenzerstörer), zu große Schnee-Blobs an Echo Base, grelle Eissplitter, unsichtbarer Pfad, blaustichige Fläche.

**Screenshots (1280×720, echter Fensterlauf)**
- `docs/screenshots/phase3_menu.png` – Hauptmenü mit Panoramablick
- `docs/screenshots/phase3_gameplay.png` – Standardblick mit Echo Base, Pfad, Leuchtfeuern, Eisgipfeln
- `docs/screenshots/phase3_orbit.png` – frei gedrehte/gekippte Orbitansicht mit Himmel, Sternenzerstörer, Gebirge
- `docs/screenshots/phase3_echo_base.png` – Nahansicht Echo Base (Hangartor, Generator, Radarschüssel, Fahne)
- `docs/screenshots/phase3_battle.png` – laufende Welle mit gebautem Blaster und HUD
- `docs/screenshots/phase3_orbit_close.png` – gedrehte Aufsicht auf Pfad und Echo Base

### Schritt 4 – Ergebnis (Teilschritt 4.1)

**Sonnendarstellung**
- Die sichtbare Sonne steht jetzt tief im Norden, 15° rechts von Norden (4,4° über dem Horizont) in einem neu modellierten Gebirgspass. Hügel, Nordwand und Gebirgsring (`hoth_terrain.gd`, `SUN_VIEW_REF`/`SUN_AZIMUTH`) werden in diesem Sektor abgesenkt; links und rechts rahmen hohe Gipfel den Pass.
- Der Standardblick der Kamera ist flacher und weiter (Neigung 14,3°, FOV 48°, Abstand 42 m), sodass Sonne, Himmel, Sternenzerstörer, Echo Base und das ganze Spielfeld im Bild liegen. Die Lichtrichtung (`HothEnvironment.SUN_DIRECTION`, 25° hoch, Energie 3,35) bleibt höher als die Scheibe, damit der Schnee so hell bleibt wie in Schritt 3. Sonnengröße und -helligkeit im Sky-Shader wurden feinjustiert (`sun_size` 0,030).
- Tests prüfen die Sonnenrichtung, die Lichtrichtung, die Projektion der Sonne in den Standardblick und den abgesenkten Gebirgspass.

**Turmmodelle (`scripts/entities/tower_visual.gd`, `tower.gd`, `hoth_geometry.gd`)**
- Drei eigenständige prozedurale 3D-Modelle aus gebündelten SurfaceTool-Meshes (Festkörper + pulsierende Leuchtteile) auf gemeinsamem, stufenabhängigem Sockel (drei achteckige/zwölfeckige Stufen, ein Akzentring je Stufe, Panzerplatten mit Bolzen, Lüftungsschlitze, Schneeklumpen, Turmdrum mit Stützstreben ab Stufe 2).
  - **Blaster (gelb/ocker):** Drehturm mit Dachpanzer, schräger Frontplatte, Heck-Energiepack, Kühlrippen, glühendem Energiekern, Sensorauge, Antenne mit Warnlicht; 1 / 2 / 3 Läufe je Stufe (ab Stufe 3 mit schwerer Panzerblende), je Lauf Kühlhülse, Mündungsring und Energiestreifen.
  - **Ionenkanone (blau/cyan):** Kühlblock mit Rippen, zwei Kondensatorsäulen mit Leuchtringen, Spulenstapel (3–5 Spulen mit glühenden Ringen), Emitterkugel mit schrägem Leuchtring, Sensorantenne; Lauf mit Kühlringen, Mündungsgabel, ab Stufe 3 zusätzlichen Strahlern.
  - **Artillerie (rostbraun/orange):** schwere Drehplattform, Lafette mit Seitenpanzerung, Heckkiste, Warnlicht, Munitionstrommeln (1 / 2 / 2 größere), Rückstoßdämpfer, langes geneigtes Rohr mit Verstärkungsbändern und Mündungsbremse; ab Stufe 2 Stabilisierungsstreben.
- **Schussanimation:** Lauf-Rückstoß (Blaster/Läufe einzeln abwechselnd, Artillerie mit Rohr-Hochschlag), leichter Turm-Kick, Mündungsfeuer in Typfarbe (gelb, cyan, orange), Aufglühen der Leuchtteile; Upgrade löst kurzes Aufleuchten aus.
- **Zielverfolgung:** Der Kopf schwenkt weich (exponentielle Glättung) zum Ziel; Artillerie beachtet die Mindestreichweite (60 px = 2,25 m) über `Targeting.select_first(..., min_range)`.
- **Reichweitenanzeige:** Bei Auswahl erscheinen gestrichelter Reichweitenring, dezente Flächenfüllung, Auswahlring und bei der Artillerie der Mindestreichweitenring; alles in Turmfarbe, Ringe wachsen mit Upgrades.

**Auswahl, Upgrade, Verkauf (`scripts/game/game.gd`, `scripts/world/build_spot.gd`, `scripts/ui/hud.gd`)**
- Alle drei Turmtypen sind über Karten und Tasten 1–3 baubar (Kosten 60 / 110 / 150). Ein Klick auf einen gebauten Turm (Bauplätze haben dafür eine höhere Klickfläche) wählt ihn aus; Turm-Dock zeigt Name, Sterne/Stufe, Upgrade-Name, Schaden, Reichweite (in Originalpixeln wie die Baukarten, bei Artillerie als Bereich), Feuerrate, Fläche, Verlangsamung, Ionenbonus, Abschüsse und Verkaufserlös.
- Upgrade-Knopf (und Taste U) kauft das nächste Upgrade aus `GameData` (Originalkosten, max. Stufe 3), spendet Credits, erhöht `spent`, baut das Modell neu und aktualisiert Ring und Dock. Verkauf erstattet 60 % von `spent` (abgerundet), entfernt den Turm, gibt den Bauplatz frei und zeigt den Original-Toast „Turm verkauft: +N Credits“. Esc, Bauauswahl und Neustart heben die Turmauswahl auf.
- **Hinweis:** Die Projektile sind in diesem Teilschritt noch der bisherige gelbe Bolzen für alle Typen; typspezifische Projektile, Flächenschaden, Verlangsamung, Ionenbonus und Todeseffekte folgen in 4.2/4.3.

**Screenshots (1280×720, echter Fensterlauf)**
- `docs/screenshots/phase4_1_sun_standard.png` – Standardblick mit sichtbarer Sonne im Gebirgspass, Sternenzerstörer, Echo Base, HUD
- `docs/screenshots/phase4_1_towers_gameplay.png` – sechs Türme (alle Typen, Stufen 1–3), ausgewählte Artillerie Stufe 3 mit Reichweiten- und Mindestreichweitenring
- `docs/screenshots/phase4_1_tower_dock_upgrade.png` – ausgewählte Ionenkanone Stufe 2 mit Turm-Dock, Upgrade- und Verkaufsknopf
- `docs/screenshots/phase4_1_tower_blaster_l1.png`, `phase4_1_tower_blaster_l3.png` – Blaster Stufe 1 und 3 (1 bzw. 3 Läufe)
- `docs/screenshots/phase4_1_tower_ion_l1.png`, `phase4_1_tower_ion_l3.png` – Ionenkanone Stufe 1 und 3
- `docs/screenshots/phase4_1_tower_artillery_l1.png`, `phase4_1_tower_artillery_l3.png` – Artillerie Stufe 1 und 3
- `docs/screenshots/phase4_1_tower_blaster_fire.png`, `phase4_1_tower_ion_fire.png`, `phase4_1_tower_artillery_fire.png` – Mündungsfeuer und Rückstoß

### Schritt 4 – Ergebnis (Teilschritt 4.2)

**Originaldaten (`config.js`)**
- Weiterhin genau **3 Gegnertypen**, Werte unverändert aus `GameData`: `stormtrooper` (Sturmtruppler: 34 LP, 46 px/s = 1,725 m/s, 12 Credits, Radius 11 px, Panzerung 0), `atSt` (AT-ST: 150 LP, 30 px/s = 1,125 m/s, 35 Credits, Radius 17 px, Panzerung 3) und `atAt` (AT-AT: 3600 LP, 15 px/s = 0,5625 m/s, 300 Credits, Radius 30 px, Panzerung 6, Boss, 20 Schaden bei Durchbruch).
- Keine neuen Typen, keine Wertänderungen. Panzerung und Boss-Kennzeichen werden gespeichert und abgefragt; ihre Wirkung auf den Schaden folgt in Teilschritt 4.3.

**3D-Modelle (`enemy_geo.gd`, `enemy_model_trooper.gd`, `enemy_model_atst.gd`, `enemy_model_atat.gd`, `enemy_models.gd`, `enemy_visual.gd`)**
- Jedes Modell besteht aus benannten beweglichen Teilen (z. B. `Torso`, `Head`, `ArmL`, `LegL/KneeL`; `Cockpit`, `LegL/ShinL`; `Body`, `Head`, `LegFL/ShinFL` …), jedes Teil aus einem Festkörper-Mesh und einem optionalen Leucht-Mesh. Alles wird prozedural mit SurfaceTool gebaut (Vertexfarben, individuelle Farbpalette je Typ) und pro Typ/Variante einmal zwischengespeichert (`EnemyModels.get_spec`, 4 Einträge: Truppler Variante 0/1, AT-ST, AT-AT).
- Materialien: matter Festkörper (Vertexfarbe als Albedo, metallic 0,22, roughness 0,52, Rim 0,22; Emission nur für den Trefferblitz) und unbeschattetes Leuchtmaterial (rote Augen, amber Düsen, cyan LEDs, Sensoren), das leicht pulsiert.
- **Sturmtruppler (1,87 m):** Helm mit Visier, Atemmaske und Ohren, Brustpanzer mit Bauchplatten und Gürtel, Rückpack, Schulterstücke, Arme mit Ellbogen, Beinschienen, Stiefel und E-11-Blaster. Variante 0 ist der weiße Truppler, Variante 1 der Kommandant mit orangem Schulterstück und Helmstreifen (jeder fünfte Truppler im Spiel).
- **AT-ST (2,42 m, mit Antenne 2,68 m):** kantiges Cockpit mit roten Augen, seitlichen Waffen, Kinnkanone, Raketenwerfer, Generator, Antenne und Vogelbeinen mit Knöchel, Schienbein und Fuß; Schneeflecken an den Füßen.
- **AT-AT (3,32 m hoch, 5,5 m lang):** langer Rumpf mit Schürzen, Lüftungsgittern und Düsen, Balghals, Kopf mit roten Augen und Kanonen, vier Beine mit Gelenken und Fußkrallen, Schneeflecken.

**Animationen (`EnemyVisual.advance`)**
- Zustände `idle`, `move`, `death`; die Trefferreaktion ist ein Overlay (0,24 s, davon 0,14 s hellblauer Blitz über Emission 0,42 und Glow-Boost 0,55, dazu Rückstoß und kurzes Stauchen).
- **Idle:** Atmung, Kopf- bzw. Cockpit-Scan, leichtes Schwanken der Wanne.
- **Bewegung:** Truppler mit Gehzyklus (Hüftwinkel ±0,62 rad, Kniebeugung, Armschwung, Blaster ruhig), AT-ST mit Vogelgang (Hüfte ±0,34 rad, beugendes Schienbein, wippendes und scanendes Cockpit), AT-AT als Vierbeiner mit diagonalen Beinpaaren (±0,27 rad, wankender Rumpf, nickender Kopf). Schrittfrequenz hängt von der Geschwindigkeit ab (Truppler > AT-ST > AT-AT); beim Laufen wirbelt Schneestaub (`CPUParticles3D`).
- **Tod:** Truppler fällt nach hinten (0,65 s, Arme und Knie knicken, Aufprall-Bounce), AT-ST kippt zur Seite und sackt zusammen (1,0 s, Cockpit kippt), AT-AT bricht zur Seite zusammen (1,55 s, Beine spreizen, Kopf fällt); Leuchten flackern. Danach wird das Modell zurückgesetzt.

**Integration (`scripts/entities/enemy.gd`, `scripts/game/game.gd`, `scenes/enemies/enemy_basic.tscn`)**
- `Enemy.configure(type, variant)` setzt alle Originalwerte, baut das zum Typ passende Modell und passt Lebensbalken (Höhe 2,08 / 2,98 / 3,75 m, Skalierung 0,82 / 1,15 / 1,70) sowie Radius an. `activate(death_event)` startet den Gegner im Pfad, `deactivate()` gibt ihn in den Pool zurück (unsichtbar, Modell zurückgesetzt).
- Pfadbewegung, Lebenspunkte-/Schadenssystem, `HealthBar`, `PathFollow3D` und `NodePool` bleiben erhalten. Bei tödlichem Schaden feuert `died` sofort (Belohnung und Wellenlogik unverändert); der Gegner bleibt bis zum Ende der Todesanimation als „dying“ im Pfad, ist nicht mehr anvisierbar und bewegt sich nicht mehr. `death_finished` gibt ihn danach in den Pool frei. Ein nicht konfigurierter Prototyp verhält sich wie bisher.
- Das Spiel spawnt im Skalierungsmodus jetzt konfigurierte Sturmtruppler (jeder fünfte als Kommandant). Anfragen über `enemy_type_spawn_requested` erzeugen echte Gegner mit Wellen-Lebensmultiplikator (Boss nie skaliert). Die vorbereitete Boss-Leiste des HUD erscheint beim AT-AT („AT-AT  ·  3600 / 3600“), folgt dem Leben, ignoriert andere Gegner und verschwindet bei Tod und Neustart. Turmmodelle und HUD-Layout sind unverändert (nur Getter für die Boss-Leiste ergänzt).
- **Noch nicht in 4.2 (folgt in 4.3):** Panzerungswirkung, Verlangsamung, Flächenschaden, Ionenbonus, typspezifische Projektile, Todeseffekte/Partikel, Originalwellen.

**Tests (`tests/test_enemy_models.gd`, 13 neue Tests)**
- Originaldaten aller drei Typen, Verhalten des unkonfigurierten Prototyps, Detailgrad und Unterschiede der Modelle (Teile, Dreiecke, Leuchtteile, Cache), Modellgrößen und Lebensbalken, Idle-Animation, unterschiedliche Gangarten, Bewegung entlang des Pfades, Trefferreaktion, Todesanimation je Typ (Ablauf, Signale, Anvisieren, Rückkehr in den Pool), Pooling und Wiederverwendung im Spiel, Typwechsel am selben Knoten, Skalierungsmodus mit Kommandanten-Variante, Boss-Leiste.

**Screenshots (1280×720, echter Fensterlauf)**
- `docs/screenshots/phase4_2_stormtrooper.png`, `phase4_2_atst.png`, `phase4_2_atat.png` – jeder Gegnertyp einzeln in Bewegung (AT-AT mit Boss-Leiste)
- `docs/screenshots/phase4_2_enemies_group.png` – alle Gegnertypen gemeinsam (zwei Truppler inkl. Kommandant, AT-ST, AT-AT)
- `docs/screenshots/phase4_2_enemies_moving.png` – dieselbe Gruppe während der Bewegung
- `docs/screenshots/phase4_2_hit_reaction.png` – Trefferblitz und Rückstoß bei Trupplern und AT-ST
- `docs/screenshots/phase4_2_death_animation.png` – Todesanimationen aller drei Typen
- `docs/screenshots/phase4_2_gameplay_battle.png`, `phase4_2_gameplay_close.png` – laufende Welle mit sechs Türmen, sieben Gegnern und Boss-Leiste (Übersicht und Nahaufnahme)

### Schritt 4 – Ergebnis (Teilschritt 4.3)

**Originalformeln (vollständig aus der alten `spiel.js`/`config.js` belegt – keine erfundenen Werte)**
- **Schaden/Panzerung (`damageEnemy`):** `Schaden = max(1, Basisschaden − Panzerung)`. Panzerung: Sturmtruppler 0, AT-ST 3, AT-AT 6. Schaden wird nie negativ oder null (Minimum 1).
- **Ionenbonus:** `Schaden = Basisschaden · ionBonus`, danach Panzerung. ionBonus = 2 · 1,5^(Stufe−1), also 2 / 3 / 4,5 (Schaden 8 / 12 / 18 → roh 16 / 36 / 81).
- **Blaster:** 1 / 2 / 3 Geschosse je Feuerstoß (Stufe 1/2/3, Streuung 0,07 rad), Schaden 9 / 13,5 / 20,25.
- **Artillerie:** Schaden 36 / 54 / 81, Splash-Radius 60 / 69 / 79,35 px (2,25 / 2,5875 / 2,976 m). Flugzeit `max(0,1 s, Entfernung/Geschwindigkeit)`; Vorhalt `min(Gegnergeschwindigkeit · Flugzeit, Pfadende − Fortschritt)` (mit aktueller, ggf. verlangsamter Geschwindigkeit); Einschlag trifft jeden lebenden Gegner mit Abstand ≤ Radius mit vollem Schaden (Panzerung je Gegner). Explosion 0,4 s mit Radius = Splash (`#ff7b4a`), Brandfleck 1,6 s mit 0,55 · Radius.
- **Verlangsamung:** Faktor 0,55 − 0,06/Stufe (min. 0,15), Dauer 2,0 + 0,3/Stufe. Kein Stapeln (erneutes Treffen frischt nur die Dauer auf und übernimmt einen stärkeren Faktor); im Original gibt es keinen Widerstand gegen Verlangsamung, daher gilt sie für alle Gegnertypen gleich (auch AT-AT).
- **Tod/Belohnung:** Boom-Effekt mit Dauer 0,38 s (Boss 0,9 s), Radius = Gegnerradius · 2,3 (Boss · 3), Farbe `#ff9a3c` (Boss `#ffb347`); Belohnungstext `+N` gelb (`#ffe37a`), Dauer 0,9 s. Belohnung 12 / 35 / 300 Credits.
- **Wellen:** Startbonus `10 + 2·(Welle−1)` sofort bei Wellenstart, Abschlussbonus `25 + 5·Welle` (auch nach Welle 10), Autostart-Pause 2,5 s, Boss-Durchbruch 20 Leben, Sieg nach Welle 10.

**Schadens- und Panzerungssystem (`scripts/core/game_data.gd`, `projectile.gd`, `game.gd`)**
- Zentrale Formel `GameData.hit_damage(basis, panzerung, ionenbonus)`; `blaster_shot_count(level)` und `enemy_death_fx(type)` ergänzt. Projektile berechnen den Schaden genau einmal und rufen `Enemy.take_damage` mit dem Endergebnis; `take_damage` bleibt roh und ignoriert tote/sterbende Gegner. `died` feuert einmal → Belohnung genau einmal; `tower.kills` wird jetzt befüllt (Abschüsse im Turm-Dock). Artillerie-Schaden läuft über `Combat.splash_targets` (nur lebende Gegner, keine Duplikate).

**Verlangsamung (`enemy.gd`, `enemy_visual.gd`)**
- `apply_slow(faktor, dauer)`, `is_slowed()`, `get_current_speed()`; Bewegung und Animation laufen mit der aktuellen Geschwindigkeit, die Dauer zählt in Spielzeit. Sichtbarer Effekt: dezenter eisiger Emissionsüberzug (0,055–0,09, dadurch bleibt die Modellstruktur erhalten) und ein pulsierender cyanfarbener `SlowRing` am Boden; beides endet mit der Dauer, bei Tod und beim Pool-Reset.
- Nebenbei behobener Darstellungsfehler: Der Lebensbalken zeigte bei gedrehter Kamera nur den dunklen Hintergrund (die Füllung lag hinter dem Hintergrund). `Enemy._update_health_bar_position` richtet den Balken jetzt zur Kamera aus; Füllung und Farben sind unverändert.

**Projektile (`scripts/entities/projectile.gd`, `scripts/core/projectile_pool.gd`, `scenes/projectiles/projectile_basic.tscn`)**
- Ein Pool/Scene-Knoten für alle Typen; die Darstellung baut `projectile.gd` je Typ: **Blaster** (gelber Bolzen mit Leuchthülle und Schweif, auf Stufe 3 kräftiger), **Ion** (cyanfarbene Energiekugel mit Kern und Ring), **Artillerie** (Granate mit Leuchtband und Schweif, Zielmarkierung am Boden, Bogenflug; Einschlag löst Explosion und Flächenschaden aus).
- `ProjectilePool.fire_typed(origin, target, damage, options)` mit Signalen `projectile_hit` und `projectile_exploded`; die alte Schnittstelle `fire()` bleibt für Tests erhalten. Blaster und Ion verfolgen ihr Ziel und verfallen ohne Schaden, wenn es vorher stirbt; Artillerie fliegt auf den vorhergesagten Zielpunkt (`Combat.artillery_aim`).
- `tower.gd`: Blaster feuert 1/2/3 Geschosse je Feuerstoß aus den Läufen mit leichter seitlicher Streuung; `set_think_phase` verteilt die Zielsuchläufe mehrerer Türme über die Frames.

**Effekte und Todeseffekte (`combat_fx.gd`, `fx_explosion.gd`, `fx_hit.gd`, `fx_scorch.gd`, `fx_util.gd`)**
- `CombatFX` (Kind von Main, `get_combat_fx()`): feste Pools mit 24 Explosionen, 28 Treffern, 10 Brandflecken und 12 Belohnungstexten, Round-Robin, keine Knoten zur Laufzeit; `_process` ist nur aktiv, solange Effekte laufen; `advance(delta)` läuft in Spielzeit (1×–4×) und `clear_all()` räumt bei Neustart/Niederlage auf.
- `FXExplosion`: Feuerball (Alpha-Blending, damit überlappende Explosionen ihre Orange-/Goldtöne behalten), Schockwellenring, Funken, Glut, Rauch, Trümmer. Sturmtruppler: kleine Explosion mit hellen Rüstungstrümmern; AT-ST: große Explosion mit Nachexplosion; AT-AT: Hauptexplosion (Radius 3,375 m, 0,9 s) plus vier zeitversetzte Sekundärexplosionen entlang des Rumpfes, viele Funken, Rauch, Glut und Trümmer. Die Todesanimationen aus 4.2 bleiben unverändert.
- Trefferblitze gelb (Blaster) bzw. cyan (Ion), Brandfleck am Artillerieschlag; Belohnungstexte steigen 0,9 s auf und werden bei mehreren Abschüssen dicht beieinander treppenförmig nach oben versetzt, damit sie lesbar bleiben.

**Originalwellen (`scripts/game/game.gd`, `wave_manager.gd`, HUD)**
- `wave_manager.set_wave_definitions(GameData.WAVES)` ist aktiv: zehn benannte Wellen („Aufklärung“ … „AT-AT“) mit exakter Zusammensetzung, Spawn-Reihenfolge, Intervallen und Verzögerungen (29 Gegner in der Bosswelle: 1 AT-AT, 24 Sturmtruppler, 4 AT-ST). HUD-Texte: „Nächste: <Label> · Startbonus <N> Credits“, „Bereit · Nächste Welle N: Label“, „Autostart: Welle N („Label“) beginnt in X s“, „Gegner erscheinen: X / Y · Label“.
- Startbonus, Abschlussbonus, Sieg nach Welle 10, Niederlage bei 0 Leben, Autostart mit 2,5 s, Tempo 1×–4× (Spielzeit), Boss-Leiste (aus bei Tod und Durchbruch), Neustart räumt Gegner, Projektile und Effekte auf. Boss-Durchbruch kostet exakt 20 Leben.
- **Hinweis:** Das HUD blieb unverändert (nur bestehende Funktionen und Getter).

**Tests (`tests/test_combat_system.gd`, `tests/test_original_waves_game.gd`)**
- Neu: `test_combat_system.gd` (19 Tests): Schadensformel mit Panzerung und Ionenbonus (inkl. Minimum 1), Ionenbonus je Stufe, Blaster-/Ionenprojektil mit Panzerung und Einmal-Schaden, Verlangsamung (Dauer, Auffrischen statt Stapeln, Ende, Sichtbarkeit, kein Effekt auf sterbende Gegner), Artillerie-Vorhersage (Bewegung, Verlangsamung, Pfadende, Mindestflugzeit), Bogenflug/Zielmarkierung/Einschlag, Flächenschaden (Radius, Rand, Panzerung, kein Schaden für sterbende Gegner, keine doppelte Belohnung), Stufe-3-Radius, Projektrouting aller drei Türme, Treffereffekte und Abschusszuordnung, Todeseffekte aller Typen inkl. Boss-Kette, Belohnungstext, Treppenversatz, Boss-Durchbruch 20 Leben, Poolgrenzen und Aufräumen beim Neustart.
- Neu: `test_original_waves_game.gd` (6 Tests): Originaldefinitionen und HUD-Texte, kompletter Durchlauf aller zehn Wellen (Zusammensetzung, Spawn-Reihenfolge, Lebensskalierung, Boss-Leiste, Start-/Abschlussboni, Belohnungen, Sieg nach Welle 10, Gesamtsummen), Autostart mit Originalnamen, Tempo 1×–4×, Niederlage durch Boss-Durchbruch mit Neustart und Gegner-Pool-Wiederverwendung, Neustart während der Bosswelle.
- Angepasst an Originalwellen/Mehrfachschuss: `test_game_scene.gd` (Welleninhalte, HUD-Texte, Boni, 10 statt 6 Gegner in Welle 1, 9 verbleibende), `test_tower_models.gd` (Blaster Stufe 3: drei Geschosse je Feuerstoß), `test_enemy_models.gd` (Originalwellen aktiv).

**Performance**
- Projektile, Gegner, Türme und Effekte kommen aus festen Pools; keine Knoten zur Laufzeit. Flächenschaden prüft nur lebende Gegner in einer Schleife (ein Durchlauf, keine Duplikate). Zielsuchläufe der Türme sind über die Frames versetzt; Effekt-Pools schlafen ohne aktive Effekte (`_process` aus) und werden per Round-Robin wiederverwendet.

**Screenshots (1280×720, echter Fensterlauf, 10 Bilder)**
- `docs/screenshots/phase4_3_normaler_kampf.png` – Blastergefecht (Stufe 3, mehrere Läufe) gegen Sturmtruppler
- `docs/screenshots/phase4_3_ionenangriff.png` – Ionenangriff auf AT-ST (cyanfarbenes Projektil, Trefferblitz, verlangsamter AT-ST mit Eisring)
- `docs/screenshots/phase4_3_artillerieexplosion.png` – Artillerieexplosion im Gegnercluster (Feuerball, Schockwelle, Brandfleck)
- `docs/screenshots/phase4_3_flaechenschaden_mehrere_gegner.png` – mehrere gleichzeitig getroffene Gegner mit gestaffelten Belohnungstexten
- `docs/screenshots/phase4_3_atst_kampf.png` – AT-ST-Kampf mit Todesexplosion („+35“)
- `docs/screenshots/phase4_3_atat_bosskampf.png` – AT-AT-Bosskampf mit Boss-Leiste, Ionenverlangsamung und Artillerie
- `docs/screenshots/phase4_3_atat_explosion.png` – Explosionskette beim AT-AT-Tod („+300“)
- `docs/screenshots/phase4_3_welle_aufklaerung.png` – Originalwelle 1 „Aufklärung“ im Standardblick
- `docs/screenshots/phase4_3_welle_scout_fahrzeuge.png` – Originalwelle 3 „Scout-Fahrzeuge“ mit AT-ST
- `docs/screenshots/phase4_3_autostart_welle.png` – Autostart-Countdown für Welle 4 „Sturmangriff“
- Bei der Sichtprüfung nachgebessert: Feuerbälle von additiv auf Alpha-Blending umgestellt (kein Weißausbrennen der Boss-Kette), Rauch weicher und heller, Verlangsamungsglühen reduziert (Modell bleibt erkennbar), Belohnungstexte tiefer angesetzt und treppenförmig versetzt, Lebensbalken-Ausrichtung zur Kamera.

### Schritt 4 – Ergebnis (Teilschritt 4.4)

**Ziel und Vorgehen:** technische Stabilisierung ohne neue Spielmechaniken und ohne Änderung der Spielbalance. Erst vollständige Projektanalyse (40 GDScript-Dateien, 8 Szenen, 4 Shader, alle Signale, Pools, Systeme, Menüs, Welt), dann reproduzierbare Belastungstests und Messungen im echten Fenster (1280×720 und 2560×1440, je 3 Wiederholungen, Warmlauf ≥ 5 s, 62 s Messfenster, VSync aus, Qualität Hoch).

**Gefundene und behobene Probleme:**
- **Schnee-Overlay (Performance):** zeichnete 55–220 kantengeglättete Kreise je Frame (130–220 Draw Calls, unter Last ca. 7 ms CPU). Jetzt ein MultiMesh mit radialer Gradient-Textur (1 Draw Call, weichere Flocken, gleiche Bewegung/Dichte). Gewinn in Szenario C (2560×1440, 200 Gegner): 35,4 → 52,2 FPS, 150 Gegner: 42,5 → 68,3 FPS, 100 Gegner: 54,3 → 88,0 FPS, 50 Gegner: 66,6 → 105,7 FPS. Draw Calls der leeren Szene 1223 → 964.
- **EnemyVisual (Rechenlast):** Basisgeschwindigkeit wird einmal gecacht; Schnee-Emission nur noch beim Zustandswechsel (vorher je Gegner je Frame gesetzt und Dict-Zugriffe wiederholt).
- **Tote/veraltete Stellen:** Turmtext „wird in Schritt 4 freigeschaltet“ → „Dieser Turmtyp ist nicht verfügbar.“ (+ Guard auf unbekannte Typen), veralteter Kommentar in `_on_enemy_spawn_requested`, doppelter Aufruf `hud.set_enemies_remaining` in `_on_enemy_reached_goal`, Tooltip-Fallback im HUD vereinheitlicht.
- **Vollbild aus randlosem Fenster (QA-Fund im echten Fenster):** Der Wechsel „Randloses Fenster → Vollbild“ aktivierte kein Vollbild. `scripts/settings.gd` löscht jetzt zuerst das Randlos-Flag; anschließend bestätigt (Modus 4, 2560×1440).
- **SnowOverlay ohne Control-Größe:** Fallback auf die Viewport-Größe; Flockenposition als prüfbare Funktion `_flake_position(i, t, view)`.
- Bewusst nicht geändert: Schatten, MSAA 4×, SSAO, Modelle und Effekte (visuelle Qualität bleibt); ungenutzte Prototyp-Karte bleibt als dokumentierter Altbestand liegen.

**Messergebnisse (Median aus 3 Läufen, 2560×1440):**
- Szenario A (Normalbetrieb, Wellen 3+4, 4 Türme Stufe 2): 110,0 FPS (am Systemdeckel von 110 FPS, auch leere Szene), 1%-Low 86,7, Frame ø 9,09 ms, p95 9,57 ms, **0 Frames > 16,7 ms** von 6822, GPU 6,58 ms, CPU 2,37 %, VRAM 867 MB, Draws 1053.
- Szenario B (Welle 10 mit AT-AT, 6 Türme Stufe 3): 109,3 FPS, p95 9,91 ms, p99 11,40 ms, 1%-Low 59,9; 20 Frames > 16,7 ms, davon die einzige Spitze > 25 ms (194 ms) exakt am künstlichen Wellen-Neustart des Messwerkzeugs (185 ms Neuaufbau). Kein Speicherwachstum.
- Szenario C (50/100/150/200 gleichzeitig aktive Gegner, erzwungene Effekte): 105,7 / 88,0 / 68,3 / 52,2 FPS; p95 12,1 / 14,6 / 18,9 / 26,0 ms; max. Draw Calls 6820, Nodes 6945; FX-Pools voll ausgelastet (24/28/10/12, Round-Robin), Gegnerpool wächst bis 225, Projektile bleiben 24; keine Abstürze, kein Speicherleck. Engpass: CPU/Draw Calls (≈ 1 Kern, CPU-Frame-Zeit 17,5 ms bei 200 Gegnern; GPU nur 9,4 ms).
- 1280×720: A 110,0 FPS und B 110,0 FPS (je 0 bzw. 3 Frames > 16,7 ms), GPU-Zeit nur 2,8–3,1 ms. Szenario C bei 720p wurde in der Endkampagne nicht gemessen (Abbruch; Baseline zeigte 720p ≈ 1440p, CPU-gebunden).
- Alle Details, Tabellen und Einschränkungen: `docs/ABSCHLUSSBERICHT_4_4.md`.

**Funktionstest und QA:** Neue Testsuite `tests/test_phase4_4_qa.gd` (9 Tests) für Menü/Einstellungen/Hilfe, alle Turmtypen mit Upgrade und Verkauf, alle Gegnertypen mit Todeseffekt, Kamera, Fehleingaben, Sieg/Neustart/Pooling und Schnee-MultiMesh. Zusätzlich echter Fenster-Funktionstest (45/45 Prüfungen): Auflösungs-/Moduswechsel über den Einstellungsdialog, Fenstergrößen 1600×900/1400×900/1024×768/1280×720, HUD ohne Überlappung, echte Maus-/Tastatureingaben (Welle starten, bauen, auswählen, aufwerten, verkaufen, Kamera), Niederlage, Neustart und Pooling.

**Screenshots (2560×1440 und 1280×720, echter Fensterlauf):** `phase4_4_hauptmenue`, `_einstellungen`, `_normales_gameplay`, `_alle_turmtypen`, `_alle_gegner`, `_artillerieexplosion`, `_ionenangriff`, `_atat_bosskampf`, `_hoth_welt`, `_sieg`, `_niederlage` – je als `_2560x1440.png` und `_1280x720.png` in `docs/screenshots/` (22 Bilder). Geprüft auf Überlappungen, Clipping, Skalierung, Ausrichtung, Beleuchtung und Texturen; keine Fehler gefunden.

### Feinschliff und GUI-/HUD-Überarbeitung (Schritt 5, Dezember 2026)

**Feinschliff 3D**
- `scripts/world/echo_base.gd`: Schüsselhalter, Stab- und Speiseleitungen zwischen Schüssel, Mast und Generatorhaus, Streben an der großen und der kleinen Schüssel; Test in `test_tower_models.gd` (`test_tower_head_aims_correctly_with_rotated_root`) und `test_hoth_world.gd` erweitert.
- `scripts/entities/tower.gd`: `_aim_at` rechnet den Zielvektor mit `global_transform.basis.inverse()` in den gedrehten Stammraum; Turmköpfe zielen dadurch auch auf gedrehten Bauplätzen exakt.
- `scripts/world/hoth_world.gd` + `hoth_geometry.gd`: Straße neu aufgebaut. `round_polyline` ersetzt jede 90°-Ecke durch einen Kreisbogen (Tangentenabstand 2,0 m, 10 Schritte); Gegnerpfad (`Path3D`) folgt derselben gerundeten Mittellinie. `build_road_strip` erzeugt ein durchgehendes Straßenband mit UVs (keine Lücken an Kurven), `build_banks` durchgehende Schneewälle mit weichen Normalen entlang der Kurven. Neues Straßen-Shader `shaders/hoth_road.gdshader` (festgefahrener, schneebedeckter Packeis-Asphalt in kühlen Blaugrautönen, zwei blank gefahrene Radspuren mit Glatteis und Eiskratzern, Schneerücken zwischen den Spuren, Windverwehungen, Schneekanten) und `shaders/hoth_road_drift.gdshader` (dünner Schneeschleier). Feine Eisränder, dezente Mittellinien-Markierung (0,50/0,57/0,66), Leitpfosten (Abstand 3,2 m, Versatz 1,26 m) und Pfadfelsen als MultiMesh; Leuchtfeuer stehen mit 2,65 m Abstand außerhalb von Rundung und Schneewall. Screenshots: `docs/screenshots/phase5_strasse_1280x720.png`, `phase5_strasse_nah_1280x720.png`. Tests: `test_hoth_world.gd` prüft Shader, UVs, runde Ecken (Mittellinie und Gegnerpfad meiden die scharfen Wegpunkte), lückenlose Wälle; `test_combat_system.gd` bestimmt die Gegnerpositionen für die Flächenschaden-Tests jetzt aus der Kartenpfadlänge statt aus festen Zahlen.

**GUI-Bausteine**
- `scripts/ui/ui_style.gd`: neue Tokens (Kacheln, Chips, Guide, Tooltip, Toast, End-Overlay, Erfolg/Gefahr hell), `stat_tile_box`, `icon_badge_box`, `chip_box`, `end_overlay_box`, `sheet_box`, `toast_box`, `build_theme()` (Tooltips, PopupMenu, Scrollbars, Standardschrift) und `attach_motion()` (Hover-/Klick-Skalierung mit Tween, achsenparallel, `ignore_time_scale`).
- `scripts/ui/glass_stylebox.gd`: Glas-Sheen-Band, kräftigere Oberkante und optionaler oberer Akzentbalken.
- `scripts/ui/pause_menu.gd` (neu, `PauseMenu`): Layer 55, Signale `resume`, `settings`, `guide`, `new_game`, `main_menu_pressed`; Esc setzt fort.
- `scripts/ui/guide_panel.gd` (neu, `GuidePanel`): Layer 65, Handbuch mit ScrollContainer, max. 880×664, aktueller Tastenbelegung aus `GameSettings.ACTIONS`, Esc/„Schließen“.
- `scripts/ui/main_menu.gd`: Merkmal-Chips, Icon-Plaketten, Knopf „Hilfe & Anleitung“ (Signal `help_pressed`), Motion, Theme.
- `scripts/ui/settings_panel.gd`, `scripts/ui/confirm_dialog.gd`: Theme, Kopf mit Icon-Plakette und Eyebrow, Kontextanzeige, Motion.
- `scripts/ui/hud.gd`: neu aufgebaut (Status-Dock, rechte Spalte, Bau-Dock, Kamera-Hinweis, Hilfe, Phasen-/Pausen-Badge, Boss-Leiste, Toast, End-Overlay); öffentliche API und Textformate erhalten, neu `pause_pressed`, `is_pointer_over_ui`, `get_blocker_rects`, Icon „pause“; Wert-Puls und Schadensimpuls.
- `scripts/game/game.gd`: erzeugt und verdrahtet Pausenmenü und Handbuch, Flags `_paused_for_menu`/`_paused_for_guide`, Methoden `open_pause_menu`, `close_pause_menu`, `is_pause_menu_open`, `_on_pause_settings`, `open_guide_from_menu`, `open_guide`, `is_guide_open`, `_on_guide_closed`; erweitertes `is_game_paused()`; Klick-Schutz über `HUD.is_pointer_over_ui`; Pause-Badge versteckt bei offenem Pausenmenü/Handbuch.
- Hinweis: Neue `class_name`-Skripte werden in `game.gd` über `preload` geladen, damit der Headless-Testlauf ohne vorherigen Editor-Import funktioniert.

**Layout (logisch 1280×720)**
- Status-Dock oben links (12 px Rand, 600 px breit), Wellen-Dock 304 px oben rechts, Turm-Dock 304 px darunter, Bau-Dock 652 px unten links, Kamera-Hinweis unten rechts, Toast bei y = 544 (über dem Bau-Dock), Hilfe-Panel 360 px breit ab y = 86, Phasen-Badge mittig y = 82 (mit Boss y = 174), Boss-Leiste 520 px mittig ab y = 82, Pausen-Badge in der Lücke zwischen Status-Dock und rechter Spalte.

**Tests (`tests/test_ui_overhaul.gd`, 9 Tests)**
- Gemeinsames Theme (Tooltip, PopupMenu, Scrollbars, alle Wurzeln), Hover-/Klickbewegung der Buttons, Handbuch aus dem Hauptmenü, Pausenmenü (öffnen, Esc, Tempo bleibt erhalten, Einstellungen, Handbuch, Neue Schlacht, Hauptmenü), Klick-Schutz über dem HUD (Baukarte, Drücken im Feld + Loslassen über dem HUD, direkter Welt-Klick), Layout und Überlappungsfreiheit (Docks, Karteninhalt, Hinweis, Toast, Boss-Leiste, Badges, Hilfe, Turm-Dock), HUD-Zustände und Rückmeldungen, Bestätigungsdialog.
- Bestehende Tests: `test_hud.gd` an das neue Design angepasst (Kartenmaß 204×104; Schriftgrößen der Karte 14/12/11, Stat-Kachel 11/20, Wellenknopf 15); alle Funktions-Asserts blieben erhalten.

**Qualitätssicherung im echten Fenster**
- 39 Screenshots (13 Motive × 3 Auflösungen: 1280×720, 1920×1080, 2560×1440) mit temporärem Aufnahmeskript erstellt; bei 2560×1440 und 1920×1080 volle 16:9-Skalierung ohne Beschnitt. Beim Sichten behoben: Preisüberlauf in der Ionenkanone-Karte (Preis jetzt unter dem Namen), Pausen-Badge überlappte das Status-Dock (jetzt in der freien Lücke), Phasen-Badge überlappte bei aktivem Boss die Boss-Leiste (jetzt y = 174).
- Aufgeräumt: temporäre Skripte (`tests/_gui_capture.gd`, `_dbg.gd`, `_crop.ps1`, `_resize.ps1`), Prüfbilder und Test-Einstellungsdateien entfernt; `user://settings.cfg` unberührt.

## Architektur (Ist-Stand)

| Datei / Bereich | Aufgabe |
|---|---|
| `scripts/core/*` | Originaldaten, Wirtschaft, Pools, Wellen (Original- + Altmodus), Zielauswahl, Platzierungsregeln; `combat.gd` (Artillerie-Vorhalt, Flächenschadenauswahl); `projectile_pool.gd` (typisierte Schüsse, Treffer-/Einschlag-Signale) |
| `scripts/settings.gd` | `GameSettings`: Laden/Speichern, Prüfen der Werte, Anwenden auf Fenster/Audio/InputMap, Tastenkonflikte |
| `scripts/game/game.gd` | Ablaufsteuerung: Menü, Schlacht, Pause, Tempo, Einstellungen, Bauauswahl, Tastatur |
| `scripts/game/camera_rig.gd` | Freie Orbitkamera (Drehen, Kippen, Zoom auf Mauszeiger, Verschieben, Trägheit, Tastatur, Reset, Menü-/Spielübergänge, Geländehöhen-Schutz) |
| `scripts/ui/ui_style.gd` | Designtokens (Farben, Größen), Schriften, Icons, StyleBox-Bauer, Label-/Button-Helfer, gemeinsames Theme (`build_theme`), Hover-/Klickbewegung (`attach_motion`) |
| `scripts/ui/glass_stylebox.gd` | Eigene StyleBox: Glas-Verlauf, Sheen, Ecken, Rand, Schatten, Glow, Akzentbalken |
| `scripts/ui/main_menu.gd`, `gradient_label.gd` | Hauptmenü (mit Hilfe-Knopf), Farbverlaufs-Titel |
| `scripts/ui/settings_panel.gd`, `confirm_dialog.gd`, `switch_button.gd` | Einstellungsfenster, Bestätigungsdialog, Schalter |
| `scripts/ui/pause_menu.gd`, `guide_panel.gd` | Pausenmenü und Handbuch „Hilfe & Anleitung“ (nativ, über Haupt- und Pausenmenü) |
| `scripts/ui/hud.gd`, `hud_progress_bar.gd` | HUD mit Status-Dock, rechter Spalte, Bau-Dock, Hinweis, Hilfe, Badges, Boss-Leiste, Toast, End-Overlay und Fortschrittsbalken |
| `scripts/ui/snow_overlay.gd` | Schneefall-Overlay vor der Szene (hinter dem HUD); seit 4.4 ein MultiMesh mit Gradient-Textur (1 Draw Call) |
| `scripts/world/hoth_world.gd`, `hoth_terrain.gd`, `hoth_environment.gd`, `echo_base.gd`, `star_destroyer.gd`, `sky_speeder.gd`, `hoth_weather.gd`, `hoth_geometry.gd` | Hoth-Welt: Pfad, Leuchtfeuer, Gelände, Eisberge, Echo Base, Sternenzerstörer, Snowspeeder, Partikel, Beleuchtung, prozedurale Mesh-Helfer |
| `shaders/hoth_sky.gdshader`, `hoth_snow.gdshader`, `hoth_ice.gdshader`, `hoth_flag.gdshader` | Himmel, Schnee, Eis, Fahne |
| `scenes/world/hoth_world.tscn`, `scenes/props/build_spot.tscn` | Karte mit Pfad und 6 Bauplätzen; Bauplätze als schneebedeckte Eisflächen mit Leuchtring |
| `scripts/world/prototype_map.gd`, `scenes/maps/prototype_map.tscn` | Alte Prototyp-Karte aus Schritt 1; ungenutzt, bleibt als dokumentierter Altbestand liegen |
| `scripts/entities/tower.gd`, `tower_visual.gd` | Turm: Typ/Stufe/Werte aus GameData, Zielsuche mit Mindestreichweite, weiche Zielverfolgung, Schussanfrage (Blaster 1/2/3 Geschosse je Feuerstoß, gestreute Zielsuchphasen), Auswahl-/Reichweitenringe, Upgrade; prozedurale 3D-Modelle für Blaster, Ionenkanone und Artillerie (Stufen 1–3) mit Schussanimation |
| `scripts/entities/enemy.gd`, `enemy_visual.gd`, `enemy_models.gd`, `enemy_geo.gd`, `enemy_model_trooper.gd`, `enemy_model_atst.gd`, `enemy_model_atat.gd` | Gegner: Originalwerte, konfigurierbare Typen/Varianten, prozedurale 3D-Modelle (SurfaceTool, gecacht), prozedurale Animationen (Idle, Bewegung, Treffer, Tod), Verlangsamung (Faktor/Dauer, Auffrischen statt Stapeln, Eisring + eisiger Überzug), Schneestaub, Lebensbalken (zur Kamera ausgerichtet), Pooling |
| `scripts/entities/projectile.gd`, `scripts/core/projectile_pool.gd` | Projektile: Blaster (gelber Bolzen), Ion (cyanfarbene Energiekugel, Verlangsamung), Artillerie (Bogenflug auf vorhergesagten Zielpunkt, Zielmarkierung, Flächenschaden); Pooling und Signale |
| `scripts/entities/combat_fx.gd`, `fx_explosion.gd`, `fx_hit.gd`, `fx_scorch.gd`, `fx_util.gd` | Gepoolte Kampfeffekte (24 Explosionen, 28 Treffer, 10 Brandflecken, 12 Belohnungstexte): Originalfarben/-radien, Trefferblitze, Todeseffekte je Gegnertyp inkl. Boss-Kette, Brandflecken, aufsteigende Belohnungstexte, `_process` nur bei aktiven Effekten |
| `tests/` | Eigener Headless-Test-Runner mit 24 Suiten (243 Tests) |

## Technische Entscheidungen

- **Maßstab:** 1 alter Pixel = 0,0375 m. Alte Werte bleiben in `GameData` in Pixeln lesbar; `GameData.px()` und `px_from_world()` rechnen um.
- **UI:** Native Godot-Controls. Docks und Buttons nutzen die eigene `GlassStyleBox` (zeichnet Verläufe, runde Ecken, weiche Schatten, Innen-Highlight und Glow prozedural). `StyleBoxFlat` allein kann diese CSS-Optik nicht abbilden. Keine Texturen, kein HTML/WebView.
- **Schriften:** `SystemFont` mit „Segoe UI“ (UI), „Bahnschrift“ (Titel) und „Segoe UI Symbol“ (Icons); Buchstabenabstand über `FontVariation.spacing_glyph`. Keine Font-Dateien nötig.
- **Titel:** „ECHO“ und „BASE“ werden über die Schriftmetrik ausgerichtet (Zeilenhöhen 1 und 0,8 wie im CSS); der Verlauf von „BASE“ läuft über die Tintenfläche der Glyphen.
- **Wellen:** `WaveManager` kann beide Modi. Seit Teilschritt 4.3 nutzt das Spiel die zehn Originalwellen aus `GameData` (`set_wave_definitions`); der bisherige Skalierungsmodus bleibt für Tests erhalten.
- **Kampfsystem:** Die Originalformeln stehen vollständig in der alten `spiel.js` und wurden unverändert übernommen (`GameData.hit_damage`, Ionenbonus vor Panzerung, Minimum 1, Artillerie-Vorhalt und Splash, Verlangsamung ohne Widerstand). Schaden wird genau einmal je Projektil angewendet; `Enemy.take_damage` bleibt roh. `CombatFX` arbeitet mit festen Pools ohne Laufzeit-Knoten; Feuerbälle nutzen Alpha-Blending, damit Explosionsketten nicht weiß ausbrennen.
- **Upgrades:** Maximal 3 Stufen; kaufbar sind die Upgrades 1 und 2 (Doppelblaster, Schwerblaster usw.), wie in der alten Logik.
- **Platzierung:** Fehlermeldung im HUD nutzt den Originaltext „Dort ist kein Platz zum Bauen.“; `PlacementRules.check()` liefert für Tests und Vorschau genauere Gründe.
- **Einstellungen:** Wirken sofort nach „Übernehmen“ (Fenster, Grafik, Audio-Busse, InputMap, Kamera, Spielverhalten) und werden in `user://settings.cfg` gespeichert. Im Hauptmenü gibt es keinen Toast (der Toast lebt im HUD); die Hinweiszeile im Panel bestätigt das Übernehmen.
- **3D-Modelle:** Primitiven sind nur technische Basis. Die Modelle werden mehrteilig und detailliert aufgebaut (Sockel, Ringe, Rohre, Spulen, Panzerplatten, Schneekappen, Leuchtstreifen) und an den Original-Silhouetten und -Farben ausgerichtet. Komplexe Formen (Gebirge, Eisspitzen, Sternenzerstörer, Echo-Base-Schüssel, Fahne, Pfad, Schneewälle) entstehen prozedural über `HothGeometry` (SurfaceTool); Achtung: Godot-Frontflächen laufen im Uhrzeigersinn, `add_tri`/`add_tri_verts` drehen die Wicklung entsprechend.
- **Hoth-Welt & Kamera:** Eigenständige Welt-Szene `hoth_world.tscn` mit identischem Pfad/Bauplätzen; `HothEnvironment` konfiguriert Himmel, Licht, SSAO und Nebel und reagiert auf die Grafikqualität. Die Orbitkamera hat zwei Posen (Standardblick, Menü-Panorama), weiche Übergänge und eine Geländehöhen-Abfrage gegen Kamerabodenkontakt.
- **Phasen:** Jeder Schritt wird erst getestet (Headless-Tests, Headless-Start, Fensterlauf mit Screenshots), bevor der nächste beginnt.

## Tests und Prüfungen

```
Godot: C:\Users\FynnKubat\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe

"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --script res://tests/test_runner.gd
"$GODOT" --headless --path . --quit-after 180
```

Ergebnis nach der GUI- und HUD-Überarbeitung:

- **243 Tests, 243 bestanden, 0 fehlgeschlagen** (24 Suiten, Exit 0, keine Fehler in der Ausgabe).
  - Neu: `test_ui_overhaul.gd` (9 Tests, siehe oben). Angepasst: `test_hud.gd` (Kartenmaß und Schriftgrößen des neuen Designs).
- Fensterlauf: 39 GUI-Screenshots (13 Motive × 1280×720, 1920×1080, 2560×1440) erstellt und gesichtet; dabei drei Layoutfehler behoben (Preisüberlauf, Pausen-Badge, Phasen-Badge bei Boss).
- Headless-Start und Testlauf ohne Editor-Import lauffähig (Pausenmenü und Handbuch per `preload` geladen); `user://settings.cfg` unberührt.

Ergebnis nach Teilschritt 4.4:

- **233 Tests, 233 bestanden, 0 fehlgeschlagen** (23 Suiten, Exit 0, keine Fehler/Warnungen in der Ausgabe).
  - Neu: `test_phase4_4_qa.gd` (9 Tests, siehe oben). Alle 224 Tests aus 4.1–4.3 bleiben unverändert grün; angepasst nur die Tooltip-Erwartung in `test_hud.gd`.
- Headless-Start (`--quit-after 120`): Exit 0, keine Fehler oder Warnungen.
- Fensterlauf: 22 Abschluss-Screenshots (11 Motive × 2 Auflösungen) erstellt und gesichtet; separater Funktions-QA-Lauf im echten Fenster 45/45 bestanden.
- Belastungsmessung: 2560×1440 A/B/C × 3 Wiederholungen vollständig; 1280×720 A × 3 und B × 1 (Endkampagne auf Wunsch abgebrochen).
- Aufgeräumt: temporäre Werkzeuge (`tests/_bench.gd`, `_profile.gd`, `_sampler.ps1`, `_capture.gd`, `_qa_window.gd`) und Arbeitsordner entfernt.

Ergebnis nach Teilschritt 4.3:

- **224 Tests, 224 bestanden, 0 fehlgeschlagen** (22 Suiten, Exit 0, keine Fehler/Warnungen in der Ausgabe).
  - Neu: `test_combat_system.gd` (19 Tests) und `test_original_waves_game.gd` (6 Tests, siehe oben). Angepasst: `test_game_scene.gd`, `test_tower_models.gd`, `test_enemy_models.gd`; alle übrigen Suiten bleiben unverändert grün.
- Headless-Start (`--quit-after 180`): Exit 0, keine Fehler oder Warnungen.
- Fensterlauf (1280×720, Hoch, D3D12/Forward+): echter Spiellauf mit temporärem Aufnahmehelfer (deterministisch getaktete Kämpfe); 10 Screenshots erstellt und gesichtet. Nachbesserungen nach Sichtprüfung: Lebensbalken-Ausrichtung zur Kamera, Alpha-Blending für Feuerbälle, weicherer Rauch, reduziertes Verlangsamungsglühen, tiefere und treppenförmig versetzte Belohnungstexte.
- Aufgeräumt: `tests/_capture.gd` und temporäre Bilder entfernt.

Ergebnis nach Teilschritt 4.2:

- **199 Tests, 199 bestanden, 0 fehlgeschlagen** (20 Suiten, Exit 0, keine Fehler/Warnungen in der Ausgabe).
  - Neu: `test_enemy_models.gd` (13 Tests, siehe oben). Alle 186 Tests aus Schritt 1 bis 4.1 bleiben unverändert grün.
- Headless-Start (`--quit-after 180`): Exit 0, keine Fehler.
- Fensterlauf (1280×720, Hoch, D3D12/Forward+): 9 Screenshots erstellt und gesichtet (einzeln, Gruppe, Bewegung, Treffer, Tod, Gameplay). Dabei nachgebessert: Trefferblitz zuerst zu hell (auf Emission 0,42 und Glow-Boost 0,55 reduziert), Gruppenkamera weiter weg und ohne HUD-Überdeckung.

Ergebnis nach Teilschritt 4.1:

- **186 Tests, 186 bestanden, 0 fehlgeschlagen** (19 Suiten, Exit 0, keine Fehler/Warnungen in der Ausgabe).
  - Angepasst an die Sonnenkorrektur: `test_orbit_camera.gd` (Flachblick-Schwelle), `test_hoth_world.gd` (Sichtbare-Sonne-Richtung, Lichtrichtung; neuer Test: Sonne im Standardblick sichtbar + Gebirgspass), `test_game_scene.gd` (alle drei Turmtypen wählbar, Standardblick-Höhe/Neigung).
  - Neu: `test_tower_models.gd` (15 Tests: Originalwerte je Typ, unterschiedliche Modelle und Leuchtteile, Upgrade-Stufen/Stufenringe/Läufe, Mindestreichweite der Artillerie, weiche Zielverfolgung, Rückstoß und Mündungsfeuer, Original-Feuerraten mit mehreren Läufen, Reichweiten-/Mindestreichweiten-/Auswahlring, Bauen aller Typen mit Originalkosten, Klick-Auswahl und Dock-Inhalte, Upgrade-Knopf mit Kosten/Toast/Modell/Ring, Verkauf mit 60 %-Erstattung und freiem Bauplatz, Bauauswahl/Esc, Neustart).
- Headless-Start (`--quit-after 180`): Exit 0, keine Fehler.
- Fensterlauf (1280×720, Hoch, D3D12/Forward+): 12 Screenshots erstellt; Standardblick, Turm-Dock, alle Modelle und Schussaufnahmen gesichtet.

Ergebnis nach Schritt 3:

- **171 Tests, 171 bestanden, 0 fehlgeschlagen** (18 Suiten, Exit 0, keine Fehler/Warnungen in der Ausgabe).
  - Alle 151 Tests aus Schritt 1/2 weiter grün; Kamera-Erwartungen in `test_game_scene.gd` an die neue Standardansicht angepasst.
  - Neu: `test_orbit_camera.gd` (11 Tests: Standardblick, Drehen/Kippen mit Grenzen, Drag & Trägheit, Empfindlichkeit, Trägheit aus, Bildratenunabhängigkeit, Verschieben mit Grenzen, Zoom auf Mauszeiger mit Grenzen, Tastatur, Reset, Menü-/Spielübergänge, Abbruch durch Eingabe) und `test_hoth_world.gd` (9 Tests: Pfad/Bauplätze/Ebenheit, Gelände & Instancing, Echo Base & Animationen, Himmel/Sonne/SSAO/Nebel, Sternenzerstörer, Pfad/Leuchtfeuer/Snowspeeder, Wetterpartikel & Einstellungen inkl. Qualität, Spielstart & Bauen).
- Headless-Start (`--quit-after 180`): Exit 0, keine Fehler.
- Fensterlauf (1280×720, Hoch): 6 Screenshots ohne Fehler, ca. 94–110 fps (Menü-Erstmessung durch Shader-Kompilierung niedriger).

Ergebnis nach Schritt 2:

- **151 Tests, 151 bestanden, 0 fehlgeschlagen** (16 Suiten, Exit 0, keine Fehler in der Ausgabe).
  - Unveränderte Suiten aus Schritt 1 grün (78 Tests): economy 8, enemy 7, game_data 12, node_pool 6, placement_rules 7, projectile_pool 5, targeting 5, tower 7, ui_style 6, wave_manager 15.
  - Neu/erweitert (73 Tests): `test_game_settings` 11, `test_main_menu` 6, `test_settings_panel` 14, `test_hud` 13, `test_snow_overlay` 4, `test_game_scene` 25 (ersetzt die bisherigen 12 Szenentests).
- Headless-Start: Exit 0, keine Fehler.
- Fensterlauf (D3D12/Forward+, 1280×720): 5 Screenshots erstellt, keine Fehler in der Ausgabe.
- Sichtprüfung der Screenshots gegen die alten Referenzaufnahmen: Titel, Menübuttons, Einstellungsfenster, HUD-Docks und Hinweis-Pille stimmen in Aufbau, Farben und Abständen überein; behoben wurden Titelüberlappung, fehlende Fußzeile und eine Triangulationswarnung bei kreisrunden Buttons.

## Offene Aufgaben

1. **Schritt 5:** Feinschliff, Vergleich mit dem Original, gezielte Performance bei sehr großen Gegnerzahlen (ab ca. 150 Gegnern CPU-/Draw-Call-gebunden; Modelle bündeln wäre ein größerer Render-Umbau).
2. **Offen / nicht implementiert:** Spielsound (es gibt nur Audio-Busse, Lautstärkeregler, Mute und den HUD-Ton-Knopf; keine Klänge), Speichern/Laden eines Spielstands („Fortsetzen“ bleibt deaktiviert; gespeichert werden nur Einstellungen in `user://settings.cfg`).
3. **Vorhanden:** Freie Tastenbelegung mit 15 Aktionen (im Einstellungsdialog; Konfliktprüfung, Esc-Abbruch, Zurücksetzen getestet).

## Geänderte / neue Dateien (Feinschliff und GUI-Überarbeitung)

- Neu: `scripts/ui/pause_menu.gd`, `scripts/ui/guide_panel.gd`, `shaders/hoth_road.gdshader`, `shaders/hoth_road_drift.gdshader`, `tests/test_ui_overhaul.gd`, 39 Screenshots `docs/screenshots/gui_<motiv>_<auflösung>.png`, 2 Straßen-Screenshots `docs/screenshots/phase5_strasse*.png`
- Geändert: `scripts/ui/hud.gd` (neu aufgebaut, Klick-Schutz, Pause-Knopf, Wert-Rückmeldungen), `scripts/ui/ui_style.gd` (Theme, StyleBoxen, Motion), `scripts/ui/glass_stylebox.gd` (Sheen, Akzentbalken), `scripts/ui/main_menu.gd`, `scripts/ui/settings_panel.gd`, `scripts/ui/confirm_dialog.gd` (überarbeitet), `scripts/game/game.gd` (Pausenmenü, Handbuch, Klick-Schutz, Pause-Badge), `scripts/entities/tower.gd` (Zielausrichtung im Stammraum), `scripts/world/echo_base.gd` (Schüsselverbindungen), `scripts/world/hoth_world.gd` + `scripts/world/hoth_geometry.gd` (Straße mit runden Ecken und neuem Shader), `tests/test_hud.gd`, `tests/test_tower_models.gd`, `tests/test_hoth_world.gd`, `tests/test_combat_system.gd`, `PROJECT_STATUS.md`
- Temporär erstellt und wieder entfernt: `tests/_gui_capture.gd`, `tests/_dbg.gd`, `tests/_crop.ps1`, `tests/_resize.ps1`, Prüfbilder, Test-Einstellungsdateien

## Geänderte / neue Dateien (Teilschritt 4.4)

- Geändert: `scripts/ui/snow_overlay.gd` (MultiMesh mit Gradient-Textur, Viewport-Fallback, `_flake_position`), `scripts/entities/enemy_visual.gd` (Basisgeschwindigkeit gecacht, Schnee-Emission nur bei Wechsel), `scripts/game/game.gd` (Turmtext + Guard, Kommentar, doppelter HUD-Aufruf), `scripts/ui/hud.gd` (Tooltip-Fallback), `scripts/settings.gd` (Randlos-Flag vor Vollbild löschen), `tests/test_hud.gd` (Tooltip-Erwartung), `PROJECT_STATUS.md`
- Neu: `tests/test_phase4_4_qa.gd`, `docs/ABSCHLUSSBERICHT_4_4.md`, 22 Screenshots `docs/screenshots/phase4_4_*_2560x1440.png` und `*_1280x720.png`
- Temporär erstellt und wieder entfernt: `tests/_bench.gd`, `tests/_profile.gd`, `tests/_sampler.ps1`, `tests/_capture.gd`, `tests/_qa_window.gd`, Arbeitsordner mit Messrohdaten

## Geänderte / neue Dateien (Teilschritt 4.3)

- Neu: `scripts/core/combat.gd`, `scripts/entities/fx_util.gd`, `fx_scorch.gd`, `fx_hit.gd`, `fx_explosion.gd`, `combat_fx.gd`, `tests/test_combat_system.gd`, `tests/test_original_waves_game.gd`
- Geändert: `scripts/core/game_data.gd` (Kampfkonstanten, `hit_damage`, `blaster_shot_count`, `enemy_death_fx`), `scripts/core/projectile_pool.gd` (`fire_typed`, Signale), `scripts/entities/projectile.gd` (drei Projektiltypen, Ballistik, Schaden/Verlangsamung, Darstellung), `scenes/projectiles/projectile_basic.tscn` (nur Root + Skript), `scripts/entities/tower.gd` (Mehrfachschuss, Zielsuchphase), `scripts/entities/enemy.gd` (Verlangsamung, Pfadhelfer, Lebensbalken-Ausrichtung), `scripts/entities/enemy_visual.gd` (Eisring, eisiger Überzug), `scripts/game/game.gd` (Originalwellen, CombatFX, Boni, Projektilsignale, Todeseffekte, Boss-Leiste, Aufräumen), `tests/test_game_scene.gd`, `tests/test_tower_models.gd`, `tests/test_enemy_models.gd`, `PROJECT_STATUS.md`
- Screenshots: `docs/screenshots/phase4_3_*.png` (10 Dateien)
- Temporär für den Fensterlauf erstellt und wieder entfernt: `tests/_capture.gd`

## Geänderte / neue Dateien (Teilschritt 4.2)

- Neu: `scripts/entities/enemy_geo.gd`, `enemy_model_trooper.gd`, `enemy_model_atst.gd`, `enemy_model_atat.gd`, `enemy_models.gd`, `enemy_visual.gd`, `tests/test_enemy_models.gd`
- Geändert: `scripts/entities/enemy.gd` (Konfiguration, Modell-/Animationseinbindung, Tod mit Animation, Pooling, Signale, Getter), `scenes/enemies/enemy_basic.tscn` (Kinder `Visual` und `HealthBar`), `scripts/game/game.gd` (Spawning konfigurierter Gegner, Boss-Leiste, Pool-Statistik-Getter), `scripts/ui/hud.gd` (Getter für Boss-Leiste), `PROJECT_STATUS.md`
- Screenshots: `docs/screenshots/phase4_2_*.png` (9 Dateien)
- Temporär für die Aufnahmen erstellt und wieder entfernt: `tests/_capture.gd`, Debug-Bilder `docs/screenshots/_dbg_e_*.png`

## Geänderte / neue Dateien (Teilschritt 4.1)

- Neu: `scripts/entities/tower_visual.gd`, `tests/test_tower_models.gd`
- Geändert: `scripts/entities/tower.gd` (Typ/Stufe/Werte, Auswahl- und Reichweitenringe, Upgrade, Schussanimation), `scenes/towers/tower_basic.tscn` (prozedurales Modell statt Primitiv-Baum), `scripts/world/hoth_geometry.gd` (Zylinder, Kugel, gedrehte Quader, Ring-/Scheiben-Meshes), `scripts/world/hoth_terrain.gd` (Gebirgspass für die Sonne), `scripts/world/hoth_environment.gd` (Licht- und sichtbare Sonnenrichtung, Energie), `shaders/hoth_sky.gdshader` (Sonnengröße/-helligkeit), `scripts/game/camera_rig.gd` (flacherer Standardblick mit Himmel), `scripts/game/game.gd` (alle Turmtypen, Auswahl, Upgrade, Verkauf, Turm-Dock), `scripts/world/build_spot.gd` + `scenes/props/build_spot.tscn` (Klickfläche für Türme, Highlight nur auf freien Plätzen), `scripts/ui/hud.gd` (Getter für Upgrade-/Verkaufsknopf), `tests/test_orbit_camera.gd`, `tests/test_hoth_world.gd`, `tests/test_game_scene.gd`, `PROJECT_STATUS.md`
- Screenshots: `docs/screenshots/phase4_1_*.png` (12 Dateien)

## Geänderte / neue Dateien (Schritt 3)

- Neu: `scripts/world/hoth_world.gd`, `hoth_terrain.gd`, `hoth_environment.gd`, `hoth_geometry.gd`, `echo_base.gd`, `star_destroyer.gd`, `sky_speeder.gd`, `hoth_weather.gd`, `shaders/hoth_sky.gdshader`, `shaders/hoth_snow.gdshader`, `shaders/hoth_ice.gdshader`, `shaders/hoth_flag.gdshader`, `scenes/world/hoth_world.tscn`
- Neu (Tests): `tests/test_orbit_camera.gd`, `tests/test_hoth_world.gd`
- Geändert: `scripts/game/camera_rig.gd` (frei steuerbare Orbitkamera), `scripts/game/game.gd` (Hoth-Welt, Kameraübergänge, Maus-Drag-Steuerung, Qualität/Schnee an Welt), `scenes/main.tscn` (HothWorld, HothEnvironment, SkyFill, Kamera-Fernbereich), `scenes/props/build_spot.tscn` (Eisfläche mit Leuchtring), `tests/test_game_scene.gd` (Kamera-Erwartungen), `PROJECT_STATUS.md`
- Screenshots: `docs/screenshots/phase3_menu.png`, `phase3_gameplay.png`, `phase3_orbit.png`, `phase3_echo_base.png`, `phase3_battle.png`, `phase3_orbit_close.png`

## Geänderte / neue Dateien (Schritt 2)

- Neu: `scripts/settings.gd`, `scripts/ui/main_menu.gd`, `scripts/ui/settings_panel.gd`, `scripts/ui/confirm_dialog.gd`, `scripts/ui/switch_button.gd`, `scripts/ui/hud_progress_bar.gd`, `scripts/ui/gradient_label.gd`, `scripts/ui/snow_overlay.gd`
- Neu (Tests): `tests/test_game_settings.gd`, `tests/test_main_menu.gd`, `tests/test_settings_panel.gd`, `tests/test_hud.gd`, `tests/test_snow_overlay.gd`
- Geändert: `scripts/ui/hud.gd` (neu aufgebaut), `scripts/game/game.gd` (neu aufgebaut), `scripts/ui/ui_style.gd`, `scripts/ui/glass_stylebox.gd`, `scripts/game/camera_rig.gd`, `scripts/entities/enemy.gd`, `scripts/core/economy.gd`, `scripts/world/build_spot.gd`, `scripts/entities/projectile.gd`, `scripts/core/projectile_pool.gd`, `scenes/main.tscn`, `tests/test_game_scene.gd`, `tests/test_case.gd`
- Screenshots: `docs/screenshots/phase2_menu.png`, `phase2_settings.png`, `phase2_hud.png`, `phase2_settings_keys.png`, `phase2_settings_ingame.png`
- Doku: `PROJECT_STATUS.md`

## Geänderte / neue Dateien (Schritt 1)

- Neu: `scripts/core/game_data.gd`, `scripts/core/placement_rules.gd`, `scripts/ui/glass_stylebox.gd`, `scripts/ui/ui_style.gd`
- Neu (Tests): `tests/test_game_data.gd`, `tests/test_placement_rules.gd`, `tests/test_targeting.gd`, `tests/test_ui_style.gd`
- Neu (Doku): `PROJECT_STATUS.md`, `docs/screenshots/phase1.png`
- Geändert: `scripts/core/targeting.gd`, `scripts/core/wave_manager.gd`, `tests/test_wave_manager.gd`, `project.godot`
