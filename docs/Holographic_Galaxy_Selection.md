# Holografische Planeten- und Levelauswahl (Holo-Projektor, Neubau)

Stand: 26.12.2026. Der Bildschirm wurde vollständig neu gebaut: neues Sci-Fi-Kommando-Design,
neue Projektionskonsole, drei 3D-Planeten als zusammenhängendes System (Hoth + zwei
Platzhalter), neue quaternionenbasierte Globus-Rotation, neu inszenierter Planetenwechsel,
überarbeitete Marker, Verbindungslinie und Detailkarte. „Spielen“ öffnet
`scenes/galaxy_selection.tscn` (`GalaxySelection`). Kampagnendaten, Fortschritt, Gameplay,
Einheiten, Gegner, Skill Trees, Economy, WaveManager, Audio und Einstellungen sind unverändert.
Die frühere Implementierung (`campaign_screen.gd`) bleibt gelöscht; es gibt keine zweite
Planetenauswahl.

## 1. Designkonzept

- **Rolle:** Planetennavigationssystem eines Kommandostands, kein Menü mit Kugeln. Der aktive
  Planet ist das optische Zentrum, der Projektionschip sitzt unten und speist die Planeten über
  einen sichtbaren Strahl (Hauptplanet) bzw. zwei schmale Projektions-Verbindungen (Flanken).
- **Ebenen:** (1) tiefe, ruhige 2D-Weltraumkulisse mit Scanlines und Vignette
  (`galaxy_backdrop.gdshader`), (2) gerenderte 3D-Szene im eigenen `SubViewport`
  (1920×1080, `own_world_3d`, `transparent_bg`, MSAA 4×, FXAA), (3) 2D-Holo-Overlay
  (`GalaxyConnector`: Linie, Retikel, Tooltips), (4) UI-Platten (`galaxy_ui_kit.gd`:
  dunkle Navy-Platten, feine Cyan-Kanten, weiße Infos, Cyan/Eisblau als Primär-, warme
  Orange-/Bernstein-Akzente für Platzhalter und Gefahren, Grün für Fortschritt).
- **Szenenaufbau:** Top-Bar `(20,14)` 1240×56 mit Zurück, Systemname, Status „PROJEKTOR ONLINE“
  und Körperzähler; Planetenwähler links `(20,82)` 228 px mit drei Einträgen (Name, Swatch,
  Status, Aktivbalken), Pfeiltasten und „SYSTEMANSICHT“; rechte Spalte x=986, 274 px für
  Übersichts-, Missionskontroll- und Platzhalterpanel; Rückseitenhinweis `(986,190)`;
  Detailkarte `(864,76)`, 396×632; Hint-Bar unten mittig. Logische Bühne 1280×720, im
  echten Fenster 1920×1080.
- **Ruhe:** keine Dauerpartikelwolken,   nur 26 aufsteigende Projektionsmoten (ein MultiMesh),
  dezente Ringrotation und weiche Planetenbewegung. `a11y.reduce_motion` verkürzt Übergänge
  auf 35 %, deaktiviert Trägheit und Ruherotation; `graphics.glow` steuert die Kulisse.

## 2. Projektionskonsole (`hologram_projector.gd`)

- **Körper:** `OuterDais`, `DaisTrim`, `BaseRing`, `StepPlate`, `InnerDeck`, `EmitterWell`,
  `CoreChamber`, `CoreLens` (Metall, dunkle Beschichtung, Cyan-Energiekammer).
- **Energie:** vier Energieringe (`EnergyRing0..3`), `LensArray`, sechs Emitter-Pylonen mit
  Linsenspitzen (`EmitterPylon*`, `EmitterTip*`), vier rotierende Gantry-Ringe
  (`GantryRing0..3`), 12 Leiterkanäle + Kontaktpads + 24 Deck-Klammern + 48 Rand-Ticks als
  MultiMesh, vier Stabilisierungspods (`Pod*`, `Cap*`, `Strip*`, zwei warm akzentuiert),
  12 Status-LEDs (`StatusLED00..11`, zwei warm).
- **Projektion:** drei additive Kegel (`ProjectionBeam`, `ProjectionCore`, `ProjectionHalo`)
  mit `galaxy_projector_beam.gdshader` (weiche Ränder, Scanbänder, feine Streifen), 26
  `EnergyMotes` in einem Draw-Call, `CoreLight` als OmniLight.
- **Strahl:** `set_beam_span()` endet am **unteren Rand** der Planetenscheibe
  (`planet.y − scale·0,96`), nicht auf der Vorderseite; so bleiben Oberfläche, Marker und
  Karte frei von Überstrahlung. Die zwei Flankentether enden am unteren Rand der jeweiligen
  Kugel; Materialien und Energien sind gedimmt.
- **Aktivierung:** `activation` 0→1 zündet LEDs nacheinander, dann Kern, dann Strahl; parallel
  baut `PlanetCarousel.set_global_reveal()` die drei Planeten auf (Wachstum 0,86→1,0,
  Einblendung). Deaktivierung ist die Umkehrung; danach ist der SubViewport `UPDATE_DISABLED`.

## 3. Planetensystem (`planet_carousel.gd`, `planet_projection.gd`)

- **Genau drei Körper** in `GalaxyPlanetData.BODIES`:
  1. `hoth` – spielbar, Eiswelt, 6 Missionsmarker.
  2. `unknown_02` – „UNBEKANNTES SYSTEM 02“, Wüstenwelt (Ocker/Sand/Tafelberge), Subdivision 3,
     eigene Palette, eigene Atmosphäre, keine Level/Marker.
  3. `unknown_03` – „UNBEKANNTES SYSTEM 03“, Ozeanwelt (dunkle Ozeane, türkise Küsten, grüne
     Landmassen, Wolkenschleier), Subdivision 3, eigene Palette, eigene Atmosphäre, keine
     Level/Marker.
  Platzhalter stehen nicht in `CampaignData`; `future_slots()` liefert sie für
  Kompatibilität (`status: "PLATZHALTER"`).
- **Darstellung:** prozedurale Low-Poly-Kugel aus `HothGeometry.icosphere_triangles()`
  (Hoth 5120 Dreiecke, Platzhalter je 1280), flache Facettennormalen, Vertexfarben je Fläche,
  **Reliefhöhe pro Ecke** (nicht pro Dreieck), damit benachbarte Dreiecke an gemeinsamen Kanten
  exakt schließen (keine dunklen Spalten). Marker nutzen denselben kontinuierlichen
  Reliefwert (`surface_radius_for_dir`).
- **Schalen:** `Clouds` (dezent, `opacity (0,028 + 0,052·Fokus + 0,022·Energie)·Reveal`),
  `Atmosphere` (additiver Fresnel-Saum, `strength (0,22 + 0,26·Fokus + 0,10·Energie)·Reveal`),
  `HoloGrid` bleibt vorhanden, ist aber **ausgeblendet** (das flächendeckende Raster wirkte
  wie Risse). Zwei Orbit-Ringe + Aktivierungsring (`ActivateRing`) liegen außerhalb der Kugel.
- **Licht:** Key-Light 0,98, Fill 0,34, Ambient 0,40 (kühl), Filmic-Tonemapping, Exposure 0,98,
  Glow 0,44 / Strength 0,90 / Bloom 0,05 / HDR-Threshold 1,05. Oberflächen-Emission
  `(0,014 + 0,026·Energie + 0,016·Fokus)·(0,3 + 0,7·Reveal)`.
- **Posen:** Übersicht aktiv `(0, 1.24, 0.30)` mit Scale 0,90 (Hoth) / 0,74 / 0,72; Flanken
  links `(-2.22, 1.48, -0.85)` bzw. rechts `(2.22, 1.62, -0.95)` mit `overview_scale·0,82`.
  Fokus aktiv `(0, 0.92, 0)` mit `zoom_scale·zoom_display`, Flanken
  `(-2.34, 1.52, -1.25)` / `(2.14, 1.44, -1.20)` mit `overview_scale·0,46`.
  `flank_index` zählt nur nicht-aktive Körper: die beiden Nebenplaneten liegen immer links
  und rechts, nie übereinander.
- **Kamera:** FOV 42°. Übersicht `(0.62, 1.62, 8.70)` → Ziel `(0.62, 0.62, 0)`; Fokus
  `(0.56, 2.02, 7.15)` → Ziel `(0.56, 0.54, 0)`. Projektor `(0, -1.98, 0)` bzw.
  `(0, -1.94, 0)`.

## 4. Auswahl, Wechsel und Zoom

Zustände: `CLOSED, ACTIVATING, OVERVIEW, ZOOMING, ZOOMED, SWITCHING, RETURNING, DEACTIVATING,
STARTING`. `complete_transition_now()` springt für Tests/QA in den Endzustand.

- **Systemansicht (`OVERVIEW`):** Klick auf den aktiven Körper, den Aktionsknopf
  („HOTH ÖFFNEN“ / „PROJEKTION ANSEHEN“) oder den Eintrag des aktiven Körpers zoomt hinein.
  Klick auf eine Flanke, den Wähler-Eintrag eines anderen Körpers, Pfeiltasten, Mausrad oder
  `←/→/A/D` wechselt den aktiven Körper in der Systemansicht (`SWITCHING`); `1/2/3` wählen
  Hoth/02/03. Der Planet dreht sich in der Systemansicht per Drag um den eigenen Mittelpunkt.
- **Fokusansicht (`ZOOMED`):** Wähler-Eintrag, Flanke, Pfeiltasten oder `←/→` wechseln direkt
  mit Austauschanimation. Auf Hoth zoomen Mausrad (1,0–1,28, Schritt 0,065), `+`/`-` oder
  Tasten; auf Platzhaltern ebenso. Mausrad in der Systemansicht wechselt den Körper.
- **Wechselanimation:** Dauer 0,95 s (`PlanetCarousel.set_layout`), weiche Überblendung mit
  Bogen: der alte Aktive sinkt zurück (y −0,20·sin, z −0,34·sin), der neue Aktive steigt aus
  der Tiefe (y +0,26, z +0,30), wächst auf Zielgröße und erhält volle Energie; parallel
  pulsiert der Strahl (`sin(v·π)·0,22`), die Zielprojektion wird verstärkt, Panels blenden
  aus, danach erscheinen die neuen Panels/Marker. Kein harter Schnitt.
- **Zoom (`ZOOMED`):** weiche Skalierung des aktiven Planeten `zoom_scale·zoom_display`
  (`_update_zoom_display`: `1 − e^(−11·dt)`), Mittelpunkt bleibt `ZOOM_ACTIVE_POS`; Projektor
  erhält `zoom_boost = 1 + 0,20·norm`. Marker, Atlas, Linie und Karte hängen im selben Pivot
  bzw. werden aus der Kameraprojektion berechnet und folgen ohne Versatz.
- **Rückkehr:** `Esc` schließt zuerst Karte/Hinweis, dann `ZOOMED → RETURNING → OVERVIEW`,
  dann `DEACTIVATING → CLOSED` (Signal `back_pressed`). „Zurück“ in der Top-Bar folgt
  demselben Schema. Beim Rückwechsel zu Hoth werden Ausrichtung, Markerstatus und
  Freischaltungen aus `CampaignProgress` wiederhergestellt.

## 5. Rotation (`planet_rotation_controller.gd`)

- **Mathematik:** Ausrichtung `Q = Qy(yaw) · Qx(pitch) · Basis`. `Qy` dreht ausschließlich um
  die senkrechte Weltachse (+Y), `Qx` um die waagerechte Achse (+X); die Ruhelage (Yaw/Pitch/Roll
  aus dem Profil) steckt in `base_basis()`. Es werden keine Euler-Winkel aufsummiert und keine
  Elternknoten gekippt: horizontal bleibt horizontal, vertikal bleibt vertikal, auch nach
  starkem Kippen; kein Rollen, kein Achsenwechsel. Pivot ist der Planetenmittelpunkt
  (`Orientation.basis`, Position unverändert).
- **Maussteuerung:** linke Maustaste, `YAW_PER_PIXEL = 0,0072 rad/px`,
  `PITCH_PER_PIXEL = 0,0052 rad/px`; Neigung auf ±1,12 rad (ca. ±64°) begrenzt.
  Klick-vs-Drag-Schwelle `DRAG_THRESHOLD = 5 px`. Ein Druck auf einen Missionsmarker startet
  nie einen Drag; UI-Platten (`STOP`) schlucken Ereignisse, nur die freie Leinwand dreht.
  Ein Drag startet niemals eine Mission.
- **Trägheit:** Winkelgeschwindigkeit in rad/s, `release_with_velocity()` skaliert die letzte
  Ziehgeschwindigkeit mit `INERTIA_SCALE = 0,42`, begrenzt auf `MAX_ANGULAR_SPEED = 4,2 rad/s`;
  `advance()` integriert mit exponentiellem Abklingen `INERTIA_DECAY = 3,4/s` und fester
  Ruheschwelle `INERTIA_STOP = 0,04 rad/s` (danach exakt null, kein Dauerlauf, keine
  Beschleunigung, am Neigungsanschlag stoppt die Pitch-Komponente). Ein typischer Zug läuft
  ca. 20° nach; ein maximaler Flick ist nach ca. 1,4 s und höchstens ca. 70° still.
  Bei `reduce_motion` ist die Trägheit aus.
- **Planeten-Prioritäten:** Planeten `process_priority = -10`, Projektor `-5`; Rotation und
  Kameraposen sind im Frame der Markerauswertung damit bereits aktuell.

## 6. Hoth-Missionsmarker (`mission_marker.gd`)

- Sechs Marker aus `GalaxyPlanetData.markers_for("hoth")` (Länge/Breite → Einheitsvektor,
  `lon 0 = +Z`): `echo_base`, `whiteout_canyon`, `frozen_lake`, `abandoned_iceworks`,
  `shattered_ridge`, `glacier_fortress`. Sie sitzen als Kinder von `Orientation` exakt radial
  auf `surface_radius_for_dir + 0,005` und rotieren mit der Kugel.
- **Bausteine:** dunkle Kontaktscheibe `BasePlate` (Kontrast auf hellem Eis), Energiekern
  `Core`, Ring `Halo`, dünner Außenring `Tick` (bei gesperrten nur bei Auswahl), `Stem`,
  expandierender `Pulse` und Lichtsteg `LightColumn` (nicht bei gesperrten).
  `BASE_SCALE = 1,02`.
- **Zustände:** verfügbar cyan `(0,36; 0,92; 1,0)`, abgeschlossen grün `(0,40; 1,0; 0,66)`,
  gesperrt slate `(0,50; 0,62; 0,76)`; ausgewählt +34 % Weiß, Fokus 1,28, Hover 1,14.
  `GalaxyConnector` ergänzt Schloss-/Haken-Symbole, Auswahlretikel, Koordinatentag und
  Hover-Tooltip.
- **Sichtbarkeit:** `update_marker_views(camera)` prüft `outward_normal · to_camera`
  (weicher Fade 0→0,24; Rückseite 0 → `visible = false`). Kein Marker scheint durch die Kugel.
  `MARKER_PICK_RADIUS = 30 px`; Marker erscheinen gestaffelt nach dem Zoom
  (`marker_reveal_for`, Start 0,14 + i·0,10, Dauer 0,22).

## 7. Verbindungslinie (`galaxy_connector.gd`)

- Startet exakt am ausgewählten Marker (`path[0]`), läuft als kurze radiale Speiche auf die
  Orbit-Schiene (`RAIL_PAD = 34 px` außerhalb der Planetenscheibe), folgt einem Bogen entlang
  der Schiene und endet über eine weiche Bezier-Kurve am Kartenanker
  `(Karten-x, Karten-y + 96)`. Ab Pfadindex 2 bleibt jeder Punkt und jedes Segment außerhalb
  des Planetenradius; die Linie kreuzt die Kugel nie.
- Wird bei Rotation, Zoom und Wechsel jeden Frame aus der aktuellen Markerprojektion neu
  aufgebaut (`_update_markers_screen`, `_update_selection_view`), Aufbau über `set_reveal()`
  mit wachsender Prefix-Linie und laufenden Energieimpulsen.
- Rückseite: Marker unsichtbar, Linie aus (`reset_connector`), Karte ausgeblendet
  (`set_occluded(true)`), stattdessen der Rückseitenhinweis mit Missionsname und Button
  „ZUR MISSION DREHEN“ (`focus_selected_marker` dreht den Marker weich zur Kamera zurück).

## 8. Missionsdetailkarte (`mission_detail_card.gd`)

- 396×632 px, Heimatposition `(864, 76)`, öffnet mit Einblendung + 24-px-Einflug + Scan-Sweep
  über das Vorschaubild. Inhalte: Levelnummer „MISSION 01 / 06“, Name, echtes
  Level-Vorschaubild 640×360 (`assets/galaxy/previews/<id>.png`, Fallback
  `galaxy_preview_art.gd`), Beschreibung (bis 3 Zeilen), Schwierigkeitsgrad passend zu
  `HothLevels`, Status-Chip (VERFÜGBAR/GESPERRT/ABGESCHLOSSEN), Wege, Wellen, Gegner,
  Umgebung, Missionsziel, optionale Ziele, Abschluss-/Bestwertungszeile (Singular/Plural:
  „1 Ziel“, „4 Medaillen“) und Startknopf.
- „MISSION STARTEN“ ist nur bei freigeschalteten (auch abgeschlossenen) Leveln aktiv; gesperrte
  zeigen „MISSION GESPERRT“ und den Freischalthinweis („Schließe zuerst Mission 0X · … ab.“).
  Der Karteninhalt bleibt innerhalb der 632-px-Höhe (kein Überlauf).
- Schließen über X, Klick auf die freie Planetenfläche oder `Esc`; auf Platzhaltern erscheint
  nie eine Karte.

## 9. Platzhalterstatus

Beide Platzhalter sind vollständig auswählbar, zoombar, drehbar und wieder verlassbar. Im
Fokus erscheint das Panel „PLATZHALTERPROJEKTION“ mit Radar, Titel **PLANET NOCH NICHT
VERFÜGBAR**, Text „Dieses Planetensystem wurde noch nicht vollständig kartiert. Weitere
Missionen werden zu einem späteren Zeitpunkt verfügbar sein.“, Statuszeilen (Platzhalter-
projektion · visuell, Missionen: Keine, Freischaltung: Nicht verfügbar, Stabil · frei drehbar)
und „ZURÜCK ZU HOTH“. Es gibt keinen Startknopf, keine Karte, keine Marker, keine Level- oder
Gegnerdaten.

## 10. Kampagnenintegration und Kompatibilität

- `GalaxySelection` behält die öffentliche API: `get_hoth_button()` (Hoth-Eintrag im Wähler),
  `get_planet()` (aktiver Körper), `get_selected_planet()`, `get_active_planet_id()`,
  `select_planet`, `select_mission`, `return_to_overview`, `back_to_planet_overview`,
  `abort_start`, `close_instant`, `complete_transition_now`, `set_progress`, `refresh_progress`,
  `set_reduce_motion`, `set_glow_enabled`, `get_marker_meta`, `get_marker_screen_pos`,
  `get_visible_marker_ids`; Signale `planet_selected`, `mission_selected`, `mission_started`,
  `map_selected` (einmalig parallel), `back_pressed`.
- `Game` verbindet nur `mission_started` und `back_pressed`. Der Start prüft `_start_guard`,
  Zustand `ZOOMED`, Planet `hoth`, gewählte Mission und Freischaltung; doppelte Starts sind
  blockiert, `abort_start()` stellt den Zustand wieder her. Danach übernimmt die bestehende
  `Game._on_campaign_mission_started()`-Logik (Levelszene, Fraktion `hoth_arctic`, Economy 200
  Credits / 20 Leben). Das HUD-End-Overlay führt über „Kampagnenkarte“ zurück in die Auswahl;
  Fortschritt bleibt erhalten.

## 11. Performance

- Nur ein 3D-Viewport; im geschlossenen Zustand `UPDATE_DISABLED`, alle Prozesse aus. Platzhalter
  sind einfache Kugeln mit 1280 Dreiecken, teilen sich die Shader und erzeugen keine eigenen
  Materialduplikate pro Frame. Marker- und Ringrotation laufen nur bei Sichtbarkeit.
- Gemessen im Fenster-QA-Lauf (1920×1080, echtes Fenster):

| Szenario | fps | Ø ms | p95 ms | Draw Calls | Primitive |
|---|---|---|---|---|---|
| Systemübersicht (3 Planeten, Projektor) | 110,0 | 9,09 | 9,36 | 223 | 80 096 |
| Hoth im Fokus (6 Marker) | 110,0 | 9,09 | 9,31 | 296 | 88 638 |
| Karte + Verbindungslinie offen | 110,0 | 9,09 | 9,38 | 383 | 94 235 |

- Alle drei Planeten zusammen bleiben unter 400 Draw Calls und unter 100 000 Primitiven; die
  Level-Performance ist unberührt (keine Änderungen an Welt, Einheiten oder Gameplay).

## 12. Tests und Fenster-QA

- **Automatische Tests:** `tests/test_galaxy_selection.gd` neu (17 Tests: drei Körper/Profile/
  Platzhalter, Hoth-Marker & Missionsdetails, Karussell/Flanken, Zoom-Stabilität, Quaternionen-
  Achsen nach Kippen, Trägheit, Pointer-Drag/Schwelle/Pivot/UI-Blockade, Marker-Picking &
  Klick-vs-Drag, Rückseite & Fokus, Linienrouting, Karteninhalt/-geometrie/Sperrstatus/
  Abschluss, Platzhalter-Ablauf, Wechsel & Tastatur/Mausrad, Aktivierung/Deaktivierung,
  Startschutz & Kampagnenrückkehr, Lebenszyklus/Reduce-Motion, Szenenstruktur/Projektor/Mesh).
  `tests/test_campaign_screen.gd` auf den Neubau angepasst (10 Tests).
- **Fokussiert:** 27/27 Tests grün (17 + 10).
- **Vollständige Regression:** siehe `PROJECT_STATUS.md` Abschnitt 0g (Ergebnis des
  abschließenden Gesamtlaufs).
- **Fenster-QA 1920×1080:** `tools/qa/qa_campaign.gd` mit echten Mausereignissen
  (`Input.parse_input_event`, Mausrad mit Press+Release): **142 `QA_CHECK ok`, 0 Fehler,
  26 Screenshots**. Geprüft: drei Planeten, Flanken, Auswahl, Wechsel (Übersicht und Fokus),
  Rückkehr, Zoom per Rad, Marker-Picking, Rotation horizontal/vertikal inkl. Trägheit und
  Stillstand, Rückseitenhinweis + Fokus-Button, Linie/Karte, alle sechs Marker, gesperrtes und
  abgeschlossenes Level, Platzhalterstatus ohne Start, Missionsstart, Rückkehr zur Kampagne,
  Wiederöffnen mit Fortschritt. Alle Screenshots wurden gesichtet; sichtbare Fehler
  (überbelichteter Planet, Strahl auf der Vorderseite, Raster-Risse, zu große Marker,
  überlappende Flanken, abgeschnittene Beschreibung, falsche Hint-Umlaute) wurden behoben und
  erneut geprüft.

## 13. Dateien

| Datei | Aufgabe |
|---|---|
| `scripts/ui/galaxy_selection.gd`, `scenes/galaxy_selection.tscn` | Hauptbildschirm: 3D-Welt, UI-Aufbau, Zustandsmaschine, Wechsel, Zoom, Eingabe, Layout |
| `scripts/ui/galaxy_planet_data.gd` | Drei Körper (`BODIES`), Profile/Paletten, Markerkoordinaten, Missionsdetails, Vorschau, `future_slots()` |
| `scripts/ui/planet_rotation_controller.gd` | Quaternionen-Rotation `Qy·Qx·Basis`, Begrenzung, Trägheit |
| `scripts/ui/planet_carousel.gd` | Drei Planeten, Posen für Übersicht/Fokus, Flankenlogik, Wechselanimation |
| `scripts/ui/planet_projection.gd`, `scenes/galaxy/planet_projection.tscn` | Kugelmesh (verlustfrei reliefbasiert), Schalen, Ringe, Relief/Farben, Schatten |
| `scripts/ui/hologram_projector.gd`, `scenes/galaxy/hologram_projector.tscn` | Projektionschip, LEDs, Ringe, Gantries, Strahl, Moten, Licht |
| `scripts/ui/mission_marker.gd`, `scenes/galaxy/mission_marker.tscn` | Marker mit Kontaktscheibe, Kern, Ringen, Puls, Lichtsteg, Zuständen |
| `scripts/ui/mission_detail_card.gd`, `scenes/galaxy/mission_detail_card.tscn` | Detailkarte, Vorschau, Status, Startknopf |
| `scripts/ui/galaxy_connector.gd` | Linienrouting, Retikel, Tooltip, Schloss/Haken, Rückseiten-/Hover-Overlay |
| `scripts/ui/galaxy_ui_kit.gd` | Einheitliches UI-Kit (Platten, Buttons, Labels, Chips, Icons) |
| `scripts/ui/galaxy_preview_art.gd` | Prozeduraler Vorschau-Fallback |
| `shaders/galaxy_{backdrop,holo_grid,clouds,atmosphere,projector_beam}.gdshader` | Kulisse, (deaktiviertes) Raster, Wolken, Atmosphäre, Strahl |
| `assets/galaxy/previews/<level_id>.png` | Sechs echte Levelaufnahmen 640×360 |
| `tools/qa/qa_campaign.gd` | Fenster-QA 1920×1080 für die Planetenauswahl |

`shaders/galaxy_ghost_planet.gdshader` wurde mit der Ablösung der Ghost-Slots gelöscht.

## 14. Grenzen und offene Punkte

- Visuell geprüft wurde ausschließlich 1920×1080 im echten Fenster; andere Auflösungen und
  Seitenverhältnisse sind nicht Teil dieses Auftrags (das Layout skaliert über die 16:9-Bühne).
- Hoth ist der einzige spielbare Planet; die Platzhalter besitzen bewusst keine Level, Gegner,
  Wellen oder Missionen.
- Kein Git-Commit und kein Push; alle Änderungen liegen im Arbeitsbaum.
