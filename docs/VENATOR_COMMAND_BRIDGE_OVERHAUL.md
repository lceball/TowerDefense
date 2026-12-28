# Venator-Kommandobrücke – Komplettumbau (Phase 5)

Stand: 28.12.2026. Geltungsbereich: gemeinsame 3D-Brückenwelt für Hauptmenü und
HQ-Hub, Kamerafahrten zu den Menüstationen, Integration der bestehenden Panels,
Tests, QA 1920×1080 und Dokumentation. Kein Git-Commit, kein Push.

## 1. Ziel und Ergebnis

Die Kommandobrücke wurde nicht mehrfach nachgebessert, sondern als eigene
gemeinsame Welt **`VenatorWindow`** vollständig neu modelliert. Hauptmenü und
Hauptquartier sind jetzt zwei Zustände derselben Szene:

- **Startzustand (Hauptmenü):** Die Kamera steht in der Brückenübersicht. Die
  Brückenkonsole ist in die Brücke integriert (Titel links, Kommandozentrale
  rechts). Jeder Menüklick fährt die Kamera sichtbar zu einer Brückenstation.
- **Hub-Zustand (Hauptquartier):** Dieselbe Brücke, dieselbe Besatzung, derselbe
  Venator. `HQHangar` ist nur noch eine dünne Hülle um `VenatorWindow` und setzt
  die vier bestehenden `TowerVisual`-Einheitenmodelle auf die Einheitensockel.

`scenes/headquarters.tscn`, `Headquarters`-Overlay, `GalaxySelection`,
`SaveManager`, `CampaignProgress`, die drei Speicherplätze, die sechs
Hoth-Level, die vier Einheiten und alle Skill-/Audio-/Grafiksysteme bleiben
erhalten und wurden nicht doppelt implementiert.

## 2. Architektur der Brücke

`scripts/world/venator_window.gd` (~1555 Zeilen) baut die komplette Welt
prozedural aus Low-Poly-Geometrie (`ArrayMesh`/`SurfaceTool`, keine Texturen,
keine Physik):

| Bereich | Umsetzung |
|---|---|
| Raum | Ca. 21,7 m breit, 21,0 m tief, 6,5 m hoch; abgesetzte Bodenebenen, integrierte Bodenschienen und Lichtleisten |
| Frontfenster | Durchgehende Panoramafront über die gesamte Breite, durch fünf markante, geneigte Verstrebungen und Rahmen in Segmente geteilt; Glas mit eigenem MeshBasicMaterial, dahinter der Weltraum |
| Kommandoplattform | Runde, mehrstufige erhöhte Plattform im Zentrum (Sechseck-Basis, Lichtringe, Geländerpfosten), Zugang über Stufen |
| Kommandositz | Hochwertig modellierter Sessel mit Sitzschale, Rückenlehne, Armlehnen, Konsole, Fuß, Zyan-/Bernstein-Akzenten; thront hinter dem Holo-Tisch |
| Holo-Strategietisch | Runder Tisch mit mehreren Ringen, Projektor, animiertem holografischem Planetensystem (Hoth, Wüste, Ozean, Gasriese, Mond, Mini-Venator, Sternkarten- und Orbitringe, Marker, Projektionskegel; siehe Abschnitt 13.2) und eigenem Licht |
| Konsolenreihen | Neun verschieden ausgerichtete Arbeitsplätze entlang der Seitenwände und Fensterfront (Navigations-, Taktik-, Waffen-, Kommunikations-, Technik- und Archivkonsolen) mit eigenständigen Silhouetten, Schrägen, Tastaturfeldern, Displays, Statusleisten und Projektoren |
| Briefing-Station | Eigener Konsolenaufbau mit großem Schirm und Stuhl links vorn |
| Einheitenpodest | Sechseckiges Podest rechts mit vier Sockeln, Nummernschildern, Lichtringen und Holo-Datenwand |
| Venator-Konsole | Statuskonsole vor dem Fenster rechts mit holografischem Schiffsmodell |
| Daten-/Technikterminals | Eigene Wandkonsolen für Speicherplätze (Archiv) und Einstellungen (Technik) |
| Wände und Schleusen | Geometrisch verkleidete Seitenwände, Pilaster, Wandbänder, beleuchtete Schleusen, Lichtschlitze |
| Rückwand | Zwei Turbolifte, Republikanisches Emblem, vertikale Lamellen und Lichtakzente |
| Decke | Breite Dachkonstruktion mit Querträgern, Längsträgern, Lichtleisten und Technikbahnen; ein Teil der Träger läuft als MultiMesh |

Damit hebt sich der Raum klar von einem einfachen Rechteckraum ab: klare
Blickachse vom Kommandositz durch den Holo-Tisch zum Panoramafenster, seitliche
Konsolenreihen, Höhenversatz der Plattform, Übergänge und Tiefenstaffelung.

## 3. Charakteristische Venator-Elemente

- Panoramafenster mit geneigten Verstrebungen als dominantes Architekturelement.
- Zentrale Kommandoplattform mit Holo-Tisch und Kommandositz in der Mittelachse.
- Republikanisches Emblem an der Rückwand, zwei Turbolifte, republikanische
  Farbwelt (dunkles Schiffsblau/-grau, Zyan als Holo-/Displaysfarbe, Bernstein
  als Warmakzent).
- Klonkriegs-Besatzung: republikanische Offiziere (m/w), Navigationsoffizier,
  Pilot, Techniker, Kommunikationsoffizier, Klonkrieger der 501st (blau) und
  212th (orange).
- Blick aus der Brücke auf den eigenen Venator (`BridgeVenator`, `HQShip`-Modell,
  Scale 2,35, bei `(7.2, 3.4, -88)`), zwei weitere Venatoren der Flotte und sechs
  kleinere Keil-Begleitschiffe in unterschiedlichen Entfernungen sowie Hoth.

## 4. Low-Poly-Umsetzung und Materialbibliothek

Alle sichtbaren Objekte sind prozedurale, bewusst facettierte Mesh-Gruppen mit
klaren Polygonflächen, harten Kanten und abgeschrägten Bauteilen. Es gibt keine
externen Bilddateien oder fotorealistischen PBR-Textursätze; die Flächen tragen
prozedurale, aus `SurfaceTextureLibrary` erzeugte Low-Poly-Texturen (triplanar,
mit Abrieb, Plattenfugen, Nieten, Riffelblech, Stoff-Webung, Display-Daten und
Hoth-Eisflächen; siehe Abschnitt 12). Farbe und Oberfläche kommen aus einer
zentralen Materialbibliothek (`_build_materials`):

- **Rumpf dunkel / hell, Panzerplatten:** Metallische Blautöne mit abgestufter
  Roughness für dunkles Schiffsmetall, helle Verkleidungen und verstärkte Panzer.
- **Boden / Boden alternativ:** Matt, mit leichtem Glanz für die Laufwege.
- **Rahmen / Zierlinien:** Zyan, Weiß, Bernstein, Rot für Markierungen.
- **Displays / Hologramme:** Emissive Flächen (Zyan, Bernstein, Holo-Töne) für
  Konsolenschirme, Anzeigen, Holo-Projektionen und Lichtleisten.
- **Texturen:** `scripts/world/surface_texture_library.gd` erzeugt und cacht
gemeinsam genutzte ImageTextures für Hülle, Panzer, Boden, Rahmen, Stoff, Klon-
rüstung, Details, Displays, Holo-Scanlinien, Hoth und die Venator-Außenhaut.
- **Glas:** Transparentes, leicht getöntes Material nur für die Fensterfront und
  Holo-Schalen (begrenzte transparente Fläche).
- **Licht:** Zehn feste `OmniLight3D`/`SpotLight3D` plus ein Tischlicht, sparsam
  und ohne Echtzeitschatten auf Deko; Schattenbildung übernimmt eine gerichtete
  Lichtquelle indirekt, die Brücke bleibt auch mit reduzierten Effekten lesbar.

Farbe, Glanz und Beleuchtung sind so abgestimmt, dass die Facetten und Kanten
sichtbar bleiben und die Brücke nicht wie ein glatter Raum wirkt.

## 5. Weltraumkulisse

- 520 Sterne in mehreren Tiefenebenen.
- Dezente Nebel-/Dunstschichten und Weltraumambiente.
- Hoth als Planet im Vordergrund des Fensterbilds.
- Eigener Venator sehr nah und groß (deutlich sichtbare Hülle, Brückenaufbau,
  Triebwerke), zwei Flotten-Venatoren in mittlerer Entfernung, sechs
  Begleitschiffe in der Ferne.
- Die Schiffe sind echte 3D-Modelle (`HQShip`) in unterschiedlichen Entfernungen
  und Größen, kein flaches Hintergrundbild.

## 6. Besatzung und Animationen

14 dekorative Crew-Figuren stehen an ihren Stationen: Offiziere, Navigator,
Pilot, Techniker, Funkoffizier, Klone der 501st und 212th. Jede Figur hat eine
dezent versetzte Idle-Animation (Oberkörper-Atmung/Wiegen, Kopf dreht sich
gelegentlich, kleine Arbeitsbewegungen an den Konsolen). Die Figuren sind rein
dekorativ, haben keine Physik und keine KI und stören die Menübedienung nicht.

Weitere Umgebungsanimationen in `_process`:

- Rotierendes Holo-Hologramm mit Ringbewegung, Schweben und Pulsen.
- Blinkende Konsolen-Statusleisten und Display-Pulsierung.
- Lichtimpulse an Tisch und Architektur.
- Dezente Kameradrift nur in der freien Übersicht (nicht während Fahrten).
- 24 Staubpartikel als einzelne `GPUParticles3D`-Gruppe, abschaltbar.
- `set_reduce_motion`, `set_glow`, `set_effects`, `set_particles_enabled`
  berücksichtigen die bestehenden Barrierefreiheits-/Grafikoptionen.

## 7. Hauptmenü und Kamerafahrten

`scripts/ui/main_menu.gd` nutzt `VenatorWindow` im eigenen SubViewport als
Brückenkulisse. Die Kommandozentrale bleibt als Menü erhalten; die
Atmosphären-Ebene wurde abgeschwächt, damit die Brücke klar sichtbar bleibt.

### 7.1 Kamera-Anker (`VenatorWindow.ANCHORS`)

| Anker | Position | Blickziel | FOV | Verwendung |
|---|---|---|---|---|
| `overview` | `(0, 4.7, 9.9)` | `(0, 2.15, -5.0)` | 60° | Start, Rückkehr, HQ-Übersicht |
| `projector` | `(1.68, 3.02, 0.98)` | `(0.42, 2.38, -2.68)` | 40° | Spiel starten, Fortsetzen, Taktikstation (Zoom auf das Holo-Planetensystem) |
| `tactical` | `(3.2, 3.3, 2.2)` | `(-0.2, 2.05, -3.0)` | 50° | historischer Taktik-Anker (bleibt definiert, wird von der UI nicht mehr genutzt) |
| `command` | `(0, 3.35, 5.2)` | `(0, 2.6, -7.2)` | 52° | Beenden-Bestätigung |
| `archive` | `(3.4, 3.15, 6.3)` | `(8.4, 1.95, 2.8)` | 48° | Kampagne laden / Speicherplätze |
| `engineering` | `(-3.4, 3.15, 6.3)` | `(-8.4, 1.95, 2.8)` | 48° | Einstellungen |
| `communications` | `(-3.2, 3.05, 3.6)` | `(-8.2, 1.9, -0.6)` | 48° | Hilfe & Anleitung |
| `briefing` | `(-3.2, 3.1, 1.8)` | `(-8.0, 1.9, -4.4)` | 50° | HQ: Missionsbesprechung |
| `units` | `(3.2, 3.1, 1.6)` | `(8.2, 1.8, -3.4)` | 50° | HQ: Truppenroster |
| `ship` | `(1.8, 3.4, 1.2)` | `(4.4, 2.2, -8.0)` | 52° | HQ: Venator-Statuskonsole |

`fly_to(anchor, duration, animated)` interpoliert Position, Blickziel und FOV
gleichzeitig über einen Tween (`TRANS_CUBIC`, `EASE_IN_OUT`, ~0,95 s hin,
0,82 s zurück). Ein neuer Flug bricht einen laufenden sauber ab
(`cancel_flight`), es gibt nie parallele Kameratweens. Am Ende sendet die Welt
`camera_flight_finished(anchor_id)`.

### 7.2 Ablauf bei Menüklick

1. Klick wird registriert; `_flight_locked` sperrt jede weitere Navigation.
2. Marke und Kommandozentrale treten zurück, die Kamera fährt zur Station.
3. Nach Flugende wird die Eingabe freigegeben und das passende Panel geöffnet
   (Stationspanel für Start/Beenden, bestehende Panels für Einstellungen,
   Speicherplätze, Hilfe).
4. Beim Schließen eines Untermenüs oder mit „Zurück“ fährt die Kamera zurück
   zur Übersicht; das Menü ist wieder vollständig sichtbar.

Damit sind Doppelklicks, mehrfach ausgelöste Aktionen und parallele Fahrten
ausgeschlossen (im QA- und Unit-Test geprüft).

### 7.3 Zuordnung der Menüpunkte

| Menüpunkt | Kameraziel | Angezeigtes Panel / Ergebnis |
|---|---|---|
| Spiel starten | `projector` (Zoom auf den Holo-Projektor mit Planetensystem) | Stationspanel „Kampagne starten“ mit drei Speicherplatz-Karten (leer: „Neue Kampagne · Platz N“, belegt: „Fortsetzen“, beschädigt: „prüfen“), „Alle Speicherplätze verwalten“ und „Zurück zur Brückenübersicht“ |
| Fortsetzen | `projector` | bestehender Continue-Ablauf (letzter gültiger Spielstand) |
| Kampagne laden | `archive` (Datenkonsole) | bestehende `SaveSlotsPanel` (nahezu bildschirmfüllend, Brücke bleibt im Hintergrund aktiv) |
| Einstellungen | `engineering` (Technikstation) | bestehendes `SettingsPanel`; Schließen/Übernehmen führt zur Übersicht zurück |
| Hilfe & Anleitung | `communications` (Funkstation) | bestehendes `GuidePanel`; Schließen führt zur Übersicht zurück |
| Spiel beenden | `command` (Kommandositz) | Stationspanel „Spiel beenden?“ mit „An Bord bleiben“ und „Spiel beenden“ |

Neue Signale des Menüs: `slot_continue_requested(slot_id)` und
`slot_new_campaign_requested(slot_id)`. Sie werden in `Game` an die vorhandenen
Lade-/Neustartpfade angebunden; es gibt keine neue Speicherlogik.
`_refresh_menu_save_state()` füllt die Karten über `save_manager.list_slots()`.

Headless (Tests) bleiben die Übergänge sofort (`_instant_flight`), im echten
Fenster laufen die sichtbaren Kamerafahrten. Andere Auflösungen und
Skalierungsoptionen bleiben erhalten; die Stationspanel-Breite passt sich an
kleine Fenster an.

## 8. Brücke als Hauptquartier (Hub)

`scripts/world/hq_hangar.gd` ist jetzt ein Wrapper um `VenatorWindow` und hält
die bisherige API stabil (`CAMERA_POS`, `STATION_ANCHORS`, `STATION_IDS`,
`get_unit_models`, `get_station_anchor`, `set_hover_station`,
`set_active_station`, `set_process_enabled`, Hover-/Reduced-Motion-Flags).
Zusätzlich:

- `fly_to_station(station_id, animated, duration)` fährt die Hub-Kamera zur
  gewählten Station (`strategy_table`, `briefing`, `units`, `ship`, `overview`)
  bzw. zurück; `Headquarters._open_station_panel` und `_close_panel_internal`
  lösen die Fahrt aus. Die Übersicht `overview` entspricht exakt der
  Menü-Startperspektive.
- Die vier bestehenden Einheitenmodelle (`TowerVisual`) stehen auf den vier
  Sockeln des Einheitenpodests und bleiben voll funktional.
- Strategietisch, Planetenauswahl (`GalaxySelection` mit unveränderter
  Planetenkugel und Missionsmarkern), Briefing, Einheiten-, Schiffs- und
  Einstellungsfunktionen sind unverändert angebunden.

## 9. Sound

Es wurden keine neuen Audio-Assets erfunden. Das bestehende Audiosystem wird
weiterverwendet: UI-Sounds (`ui_hover`, `ui_click`, `ui_confirm`, `ui_open`,
`ui_back`, `ui_close`) für Menüklicks, Stationspanel und Schließen, der
Ambience-/Musikzustand „menu“ im Hauptmenü und „hq“ im Hub sowie die
bestehenden Lautstärkeeinstellungen.

## 10. Performance

- Wiederverwendete Materialien, gemeinsame Mesh-Bauhilfen, ein `SurfaceTool`
  je Materialgruppe.
- Drei MultiMeshes für häufige Deko: Deckenrippen, Konsolentasten, Geländerpfosten.
- Keine Physik für Dekoration; Interaktion rein über UI/Overlay.
- Begrenzte Transparenz (nur Fensterglas, Holo-Flächen, Atmosphären-Shader).
- Sparsame Beleuchtung (11 Lichter inkl. Tischlicht), keine Echtzeitschatten
  auf Deko, eine `GPUParticles3D`-Gruppe.
- Messung im Fenster-QA 1920×1080 (`QA_PERF`, 90 Frames):

| Zustand | FPS | Avg | P95 | Draw Calls | Primitives |
|---|---|---|---|---|---|
| Hauptmenü inkl. Brückenkulisse | 110,0 | 9,09 ms | 9,31 ms | 655 | 260.638 |
| Hub direkt nach Menüstart | 110,0 | 9,09 ms | 9,33 ms | 617 | 385.234 |
| Hub im Leerlauf (`hq`) | 110,0 | 9,09 ms | 9,28 ms | 595 | 380.816 |
| Hub nach Sieg (`hq`) | 110,0 | 9,09 ms | 9,24 ms | 613 | 385.915 |

Die Werte wurden nach der Detail- und Figurenüberarbeitung (Abschnitt 13) im
Fenster-QA gemessen. Die zusätzlichen Detail-Meshes und die 14 aufwendigeren
Besatzungsfiguren erhöhen Draw Calls und Primitives (statische Brücke 85.326
Dreiecke, Besatzung 63.140 Dreiecke, zusammen 148.466), die Bildrate bleibt
bei 110 fps (VSync-gebremst).

## 11. Tests und Qualitätssicherung

### 11.1 Modultests (Headless)

- `tests/test_main_menu.gd`: 12 Tests, darunter drei neue für Kamerafahrt zur
  Taktikstation mit drei Speicherplatz-Karten und Slot-Signalen,
  Beenden-Bestätigung mit Rückfahrt sowie beschädigten Slot.
- `tests/test_headquarters.gd`: Brückenkamera, Anker, Einheiten, Crew,
  MultiMeshes, Lichter, Dreiecksbudget, keine Physik.
- Fokussierte Gruppe (Hauptmenü, HQ, Game-Szene, Kampagne, Galaxy, Save-System,
  Audio, UI, Weltraummenü, Einstellungen, Workflow, Grafik, Phase-4-QA): 13 Suiten,
  166/166 Tests grün. `test_save_system.gd` 9/9 (Erwartung „Hauptmenü bleibt als
  Brückenkulisse sichtbar“ statt „ausgeblendet“ an den neuen Ablauf angepasst).
- Vollständige Regression (`tools/dev/full_test.ps1 -SkipImport`): 53 Suiten, 544/544 Tests
  bestanden, 0 fehlgeschlagen, Exit 0, 0 `SCRIPT ERROR`, 1 vorbestehende
  ObjectDB-Leakwarnung, 959 s.

### 11.2 Fenster-QA 1920×1080 (echtes Fenster, Maus/Tastatur)

- `menu` (überarbeitet): 60 Checks, 10 Screenshots, 0 Fehler. Geprüft werden Übersicht,
  Hover, Tastaturfokus, Kamerafahrt zur Technikstation + Einstellungen +
  Rückfahrt, Archiv + Speicherplatz-Auswahl + Rückfahrt, Funkstation + Hilfe +
  Rückfahrt, Kommandositz + Beenden-Bestätigung + Abbrechen, Doppelklick-Sperre,
  Projektor-Zoom (Anker `projector`, Holo-Planetensystem) + drei Speicherplätze,
  neue Kampagne in Slot 1 → HQ auf derselben Brücke, Rückkehr ins Hauptmenü,
  Performance.
- `hq`: 123 Checks, 14 Screenshots, 0 Fehler; Kamera, Hotspots, Strategietisch,
  Planetenauswahl, Besprechung, Einheiten, Venator-Konsole, Einstellungen,
  Missionsstart, Ergebnis, Rückkehr, Performance.
- `save`: 92 Checks, 21 Screenshots, 0 Fehler; Speicherplatz-Auswahl, drei Slots,
  Checkpoint, Neustart, Fortsetzen, Bestätigungen, Sicherung (Wartezeiten an
  Kamerafahrten angepasst).
- `campaign`: 217 Checks, 37 Screenshots, 0 Fehler; Start über Menü → Taktikstation →
  Speicherplatz 1 → HQ → Strategietisch → Planetenauswahl → Hoth-Missionen (unverändert).

Screenshots 1920×1080 liegen in `docs/screenshots/main_menu_1920x1080/` und
`docs/screenshots/venator_bridge_1920x1080/` (aus den finalen QA-Läufen
übernommen) und wurden visuell gesichtet.

### 11.3 Sichtprüfung

Gesichtet wurden Brückenübersicht, alle erreichbaren Stationsperspektiven
(Taktik, Kommando, Archiv, Technik, Funk), Hub-Übersicht, Strategietisch,
Missionsbesprechung, Einheitenpodest, Venator-Konsole und die Panels. Nach der
Sichtprüfung korrigiert: zu dunkle Menü-Überlagerung, abgeschnittene
Stationspanel-Texte, überlappte Kommandozentrale bei der Rückkehr (Tween auf
Container-Position), Kamerahöhe der Übersicht, Abstand der Einheitensockel und
Kürzel im Stationskopf.

### 11.4 Bekannte Einschränkungen

- Die Texturen sind rein prozedural erzeugt (keine externen Bilddateien, keine
  Normal-/Rauheitskarten); Farbe, Fugen und Muster liegen als Albedo-/Emissionstextur
  auf den Flächen (bewusst für den Low-Poly-Stil, siehe Abschnitt 12).
- Echtzeitschatten der Brückenarchitektur sind aus Performancegründen
  deaktiviert; Licht- und Schattenwirkung entsteht über Materialien, Lichter
  und gerichtetes Licht.
- Besatzung und Holo-Elemente sind dekorativ und ohne Physik/Kollision.
- Kein Git-Commit, kein Push.

## 12. Nachbesserung: Texturen, Besatzung und Darstellungsfehler

Nach der ersten Sichtprüfung wurden Materialien und mehrere Darstellungsfehler
gezielt nachgebessert.

### 12.1 Prozedurale Oberflächentexturen

Neu: `scripts/world/surface_texture_library.gd` (Klasse `SurfaceTextureLibrary`).
Die Bibliothek erzeugt pro Oberflächentyp einmalig eine kleine `ImageTexture`
(64–128 px, Hoth 256×128), speichert sie statisch und wendet sie triplanar auf
`StandardMaterial3D` an. Dadurch erhalten auch prozedurale Meshes ohne UV-Karten
echte Flächenstruktur, ohne dass interne Meshes oder externe Assets nötig sind.

| Oberfläche | Texturinhalt | Verwendung |
|---|---|---|
| Hülle dunkel | Versetzte Platten mit Fugen, Nieten, Gebrauchsspuren | Wände, Konsolengehäuse, Architektur |
| Hülle hell | Größere Verkleidungen mit Fugen und Nieten | Konsolen, Verkleidungen, Deckenbänder |
| Panzer | Große Platten, Bolzen, Schrägroppung | Sockel, Rahmen, technische Aufbauten |
| Boden | Riffelblech-Rauten, Plattenfugen, Laufspuren | Haupt- und Nebenebenen |
| Boden alternativ | Gitterrost mit Stegen | Laufwege, Podestflächen |
| Rahmen | Gebürstetes Metall mit Streifen und Nieten | Fensterrahmen, Holme, Pfosten |
| Stoff | Feine Webung mit Fadenmuster | Offiziers-, Techniker- und Pilotenuniformen |
| Klonrüstung | Helle Platten mit Fugen, Abschürfungen, Schrammen | Rüstungsteile der Klonkrieger |
| Dunkle Details | Genarbtes Leder/Gummi | Stiefel, Handschuhe, Mützen, Haare |
| Display A/B | Kopfzeile, Datenzeilen, Raster, Balkendiagramm, Scanlinien | Alle Monitore, als Albedo- und Emissionstextur |
| Holo-Scan | Feine Scanlinien | Hologramme und Holo-Lichtflächen |
| Hoth | Eisflächen, dunkle Becken, Grate, Wolken, Polkappen | Planet im Panoramafenster |
| Venator-Außenhaut | Große Hüllenplatten, helle Verkleidungen, Rahmen | `HQShip` (eigener Venator und Flotte) |

Die Albedofarben der Brückenmaterialien wurden auf die mittlere Texturhelligkeit
angehoben; die Farbwelt bleibt unverändert. Displays und Hologramme bleiben
animiert (Pulsieren/Scanlinien), die Texturen sind statisch und teilen sich
beide Brückeninstanzen (Menü und Hub).

### 12.2 Kopflose Besatzung (Ursache und Fix)

Ursache: Die Kopfgeometrie wurde zwar korrekt modelliert, landete aber in
denselben SurfaceTools wie der Oberkörper und damit unter dem Oberkörper-Pivot.
Die Kopfteile lagen dadurch auf Höhe des Brustkorbs (in der Uniform versteckt),
während der leere Kopf-Pivot animiert wurde.

Fix: Der Kopfbereich nutzt eigene SurfaceTools (Haut, Helm/Rüstung, Details,
Akzente), die als eigene Meshes unter dem Kopf-Pivot `Head` hängen. Jede Figur
sitzt jetzt korrekt auf dem Hals, und die Idle-Bewegung dreht den tatsächlichen
Kopf mit (Umsehen, Nicken). Neuer Test-Getter
`VenatorWindow.get_crew_with_head_mesh_count()` prüft, dass jede Figur sichtbare
Kopfgeometrie am Kopf-Pivot besitzt.

### 12.3 Weitere Korrekturen

- **Einheitenpodest:** Die vier Einheiten standen in einer Linie in Blickrichtung
  der Kamera und überlappten sich stark; ein Klonkrieger stand direkt vor der
  Kamera. Die Sockel stehen jetzt quer zur Kamera (alle vier nebeneinander),
  die Modelle sind auf 0,82 skaliert, der Kamera-Anker `units` rahmt die Reihe
  links neben dem Panel ein, und der 501st-Wächter steht an der rechten Wand.
- **Offizier am Kommandositz:** Stand vorher direkt neben dem Sessel und wurde
  in der Taktikstation-Perspektive angeschnitten; er steht jetzt links hinter
  dem Sessel und bleibt in Übersicht und Taktikansicht vollständig sichtbar.
- **Darstellung allgemein:** Texturen brechen die großen einfarbigen Flächen auf
  (Boden, Wände, Konsolen, Displays, Außenhaut); die Fenster- und Holo-Silhouette
  bleibt unverändert.

### 12.4 Prüfung der Nachbesserung

- Modultests: `test_main_menu.gd` 12/12 (zusätzliche Prüfung auf Kopfgeometrie
  und Texturen), `test_headquarters.gd` 8/8 (zusätzliche Prüfungen für
  Kopfgeometrie aller Figuren, Texturen auf Hülle/Boden/Uniform und
  Venator-Außenhaut), `test_space_menu.gd` 7/7.
- Fenster-QA 1920×1080: `menu` 59 Checks / 10 Shots / 0 Fehler, `hq` 123 Checks /
  14 Shots / 0 Fehler, `save` 92 Checks / 21 Shots / 0 Fehler. Screenshots
  gesichtet (Übersicht, Taktik-, Kommando-, Briefing-, Einheiten- und
  Schiffsansicht).
- Performance nach der Nachbesserung: siehe Tabelle in Abschnitt 10.
- Vollständige Regression (`tools/dev/full_test.ps1 -SkipImport`): 53 Suiten, 544/544 Tests
  bestanden, 0 fehlgeschlagen, Exit 0, 0 `SCRIPT ERROR`, 1 vorbestehende
  ObjectDB-Leakwarnung, 961 s.

## 13. Tiefenüberarbeitung: Texturen, Holo-Projektor, Besatzung und Brückendetails (Phase 7)

Nach der Sichtprüfung von Phase 6 wurden Textur-Bibliothek, Holo-Projektor
(inkl. neuem Kamera-Zoom im Hauptmenü), alle Besatzungsfiguren, die
Brückenarchitektur und die Venator-Außenhaut deutlich detaillierter neu gebaut.

### 13.1 Textur-Bibliothek 2.0 (`surface_texture_library.gd`, 769 Zeilen)

- Größere Texturen: 256×256 px für Hülle, helle Verkleidung, Panzer, Boden,
  weiße Klonrüstung, Displays und Außenhaut; Hoth 384×192; 128 px für Rahmen,
  Stoff, dunkle Details, Gitterrost, Holo-Scan und die drei neuen Planetentypen.
- Neue/überarbeitete Erzeuger: `_hull_light`, `_armor_heavy`, `_floor_tiles`
  (Platten, Fugen, Laufspuren), `_grate_tiles`, `_brushed` (Rahmen), `_fabric`
  (Webung), `_armor_white` (Klonrüstung mit Abschürfungen), `_grain`
  (Leder/Gummi), `_screen` (Kopfzeile, Datenzeilen, Raster, Balken), `_holo`
  (Scanlinien), `_planet_hoth`, `_planet_desert` (Dünen, Krater),
  `_planet_verdant` (Ozeane, Landmassen, Wolken), `_planet_gas` (Bänder,
  Stürme), `_ship_panels` (Außenhaut), `_panels` mit Lüftungsanteil.
- Rauheitskarten: `apply_triplanar(..., use_roughness=true)` legt zusätzlich
  eine Roughness-Textur auf Hülle, helle Verkleidung, Panzer, Boden, Boden
  alternativ und Rahmen.
- Albedofarben der Brücke moderat angehoben (Hülle 0,27/0,38/0,52; Rahmen
  0,43/0,53/0,65) und Umgebungslicht auf 0,76 erhöht, damit die feineren
  Texturen in der Übersicht lesbar bleiben.

### 13.2 Holo-Projektor und Kamera-Zoom auf das Planetensystem

- Neuer Kamera-Anker `projector` (Position `(1.68, 3.02, 0.98)`, Blickziel
  `(0.42, 2.38, -2.68)`, FOV 40°) – ein enger Zoom auf den Holo-Tisch wie bei
  der Planetenauswahl. `MainMenu.ACTION_ANCHORS` für „Spiel starten“ und
  „Fortsetzen“ sowie `HQHangar.fly_to_station("strategy_table")` zeigen auf
  diesen Anker; der alte Anker `tactical` bleibt definiert.
- Der Projektor zeigt jetzt ein vollständiges Planetensystem: zentraler
  Hoth-Planet (r 0,36, 2 Subdivisions, mit Zielring, Marker und Mond),
  Wüstenplanet, Ozeanplanet und Gasriese auf animierten Orbitbahnen
  (`_holo_planets`, `_holo_orbits`), ein Mini-Venator als Flaggschiff,
  Sternkarten- und Orbitringe, Skalenstriche, Zielmarker und ein dezenter
  Projektionskegel. `_process` animiert Rotation, Bahnen, Schweben und Puls.
- Planetenmaterialien: `_holo_planet_mat()` nutzt klare, unshaded
  Alpha-Blending-Materialien mit den neuen Planetentexturen (kein additives
  Auswaschen mehr); der Glow liegt in separaten, additiven Shells
  (`_mat_holo_soft`). Die große gefüllte Sternkarten-Scheibe, der helle
  Beam-Kern und die zusätzliche Lichtsäule wurden entfernt, damit die
  Planeten im Zoom klar lesbar sind. Auch die drei störenden Querrohre im
  Vordergrund der Übersicht hinten/über der Kamera wurden entfernt.
- Neue Getter: `get_holo_planet_count()` (4), `get_crew_triangle_count()`.

### 13.3 Besatzungs-Figuren: Low-Poly mit deutlich mehr Details

Alle 14 Figuren in `_add_crew` wurden neu modelliert (weiterhin prozedurale
Low-Poly-Meshes, keine externen Modelle; zusammen 63.140 Dreiecke, im Schnitt
rund 4.500 pro Figur). Gemeinsame neue Bausteine: `_crew_segment`
(Kapsel-Röhren für Schläuche, Arme, Stiefel usw.), Posen `console` /
`datapad` / `guard`, Haut- und Haarvarianten, neue Materialien `_mat_seat`,
`_mat_skin_dark`, `_mat_hair_brown`, `_mat_tool_metal`.

| Figur | Detailausbau |
|---|---|
| Klonkrieger (501st/212th) | Bein- und Stiefelplatten, Knieschoner, Beinschienen, Hüft-/Brust-/Rückenplatten, 212th-Schulterkama, Gürtel mit Magazintaschen und Holster, Handschuhe, Phase-II-Helm mit Dome, Finne, Braue, T-Visor, Wangenbelüftung, Atemrohren, Ohrenkapseln, Atmer-Gitter, Einheitsstreifen (501st blau, 212th orange mit Entfernungsmesser und Wangenplatte), DC-15-Blaster in Guard-Pose |
| Offiziere (m/w) | Uniform mit Nähten, Knöpfen, Kragen, Epauletten, Rangplakette, Codezylinder, Taschen, Seitenstreifen, Stiefel mit Stulpe/Schnalle/Sohle, Handschuhe, Dienstmütze mit Band, Krone, Schirm, Kokarde; Offizierinnen mit Dutt, Haarspange, Ohrsteckern |
| Techniker | Weste mit Taschen, Rückenmodul mit Radio/Antenne/Werkzeug, Hydrospanner, Knieschoner, Werkzeuggürtel, Schirmmütze, Schutzbrille, Headset mit Mikrofon |
| Piloten | Fliegerhelm mit Visier, Atemmaske, Schläuchen zum Torso, Kommsonde, Zierstreifen, gepolsterte Weste, Rückenkapseln, Brustkonsole |
| Kommunikationsoffizierin | Headset mit Bügel, Ohrenkapseln, Mikrofon, Dutt |

- Köpfe: Schädel, Wangen, Kinn, Nase, Lippen, Brauen, Augen, Ohren,
  Halsdichtung – jeweils in eigenen SurfaceTools unter dem Kopf-Pivot `Head`
  (`HeadSkin`, `HeadHair`, `HeadUniform`, `HeadArmor`, `HeadDetails`,
  `HeadAccent`, `HeadAccent2`); jede Figur besitzt weiterhin Kopfgeometrie.
- Beine, Stiefel, Rüstung, Akzente und Ausrüstung liegen als eigene Surfaces
  unter `root`, Oberkörper und Arme unter `upper`.

### 13.4 Brücke, Kommandozentrale und Venator-Außenhaut

- Neuer Detail-Pass `_build_detail_pass` in `_build_interior`:
  - Decke: zusätzliche Leitungen, Klemmen, Lüftungsschächte, Deckenstrahler,
    Kabeltrassen an den Lichtleisten.
  - Wände: vertikale Leitungen, Wanddisplays, Lüftungen, Notleuchten,
    Sockelleisten.
  - Boden: Wartungsluken, Kabelrampen, Bodenroste, Gefahrenstreifen am Lift,
    radiale Lichtstreifen am Podest, Poller, Kisten.
  - Fenster: Fensterbänke, Strebenleuchten, Sturzrollo; Rückwand: Liftlamellen,
    Schalttafeln, Tanks, zentrale Statusanzeige.
- Konsolen (`_add_console`): Frontlüftungen, Kniestützen, Seitengriffe,
  Kabelkanäle mit Schellen, kleine Nebendisplays, Schrauben, zusätzliche
  Tastenkörper, Hebelbank, Rückwandlamellen.
- Kommandositz (`_build_chair`): Polster, Armlehnenauflagen, Joystick, Tasten,
  Antennenmasten, Sockellüftungen, Ringe, Fußstütze, Rückenstrebe.
- Venator-Außenhaut (`HQShip`, `_build_geometry`): Turbolaser-Türme auf den
  Flügelschultern, Rumpfseiten mit Längsträgern, Luken, Belüftungen und
  Fensterbändern, Querruder-Rippen, Bugrillen, Turmfenster, Radarspiegel,
  Flugdeck-Leitlinien, Container, Hangartorrahmen und Heckkanzel.

### 13.5 Prüfung

- Modultests: `test_main_menu.gd` 12/12 und `test_headquarters.gd` 8/8 mit
  neuen Prüfungen auf Projektor-Anker (`projector`, Nähe zum Holo-Projektor,
  FOV < 46°), Holo-Planetenzahl (≥ 4), Besatzungs-Dreieckszahl (≥ 30.000),
  Planetentexturen (`planet_desert`, `planet_verdant`, `planet_gas`),
  `test_space_menu.gd` 7/7.
- Fenster-QA 1920×1080 (gesichtet): `menu` 60 Checks / 10 Shots / 0 Fehler,
  `hq` 123 Checks / 14 Shots / 0 Fehler, `save` 92 Checks / 21 Shots / 0 Fehler.
- Vollständige Regression (`tools/dev/full_test.ps1 -SkipImport`): 53 Suiten, 544/544 Tests
  bestanden, 0 fehlgeschlagen, Exit 0, 0 `SCRIPT ERROR`, 1 vorbestehende
  ObjectDB-Leakwarnung, 1081 s.
- Audit (Headless, 28.12.2026): 292 Brücken-Meshes, 179.434 Dreiecke,
  0 ungültige Vertices, 0 leere Meshes, 0 fehlende Materialien; 14 Figuren mit
  12–15 Meshes (Standhöhe 0,0 m), `HQShip` 8.868 Dreiecke; alle 18 Texturarten
  mit gültigen Größen und Helligkeitswerten; nicht texturierte Materialien sind
  beabsichtigt (Leuchten, Glas, Haut, Akzente, Weltraum). Leeres
  Platzhalter-Mesh `WindowFrameHeavy` samt leerer Funktion
  `_build_window_frame_extra` entfernt.
- Fenster-QA erneut (28.12.2026): `menu` 60/10, `hq` 123/14, `save` 92/21,
  `campaign` 217/37, `smoke` 4 Shots – 0 Fehler, 0 Engine-Fehler/-Warnungen;
  `--import` fehlerfrei.
- Screenshots aktualisiert in `docs/screenshots/main_menu_1920x1080/`,
  `venator_bridge_1920x1080/` und `campaign_save_1920x1080/`.
