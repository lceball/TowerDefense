# Holografische Planeten- und Levelauswahl (Holo-Projektor, Neubau)

Stand: 27.12.2026 (Nachträge §16 Halo-Ringe/Greif-Faktor, §17 Planetenbild/Randblende und §18
Marker am inneren Planeten, Hologramm-Blase als eigene Schicht; Details in
`docs/PLANET_ROTATION_AND_MISSION_ROUTES.md`). Der Bildschirm wurde vollständig neu gebaut: neues Sci-Fi-Kommando-Design,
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
  `CoreChamber`, `CoreLens` (Metall, dunkle Beschichtung, Cyan-Energiekammer). Alle Bausteine
  sind facettierte Low-Poly-Meshes mit flachen Normalen (`HothGeometry.build_cyl_mesh`,
  `build_torus_mesh`, `build_icosphere_mesh`): Sockel mit 10–12 Seiten, Torus-Körper mit
  kantigem Querschnitt (z. B. `DaisTrim` 28×4, `EnergyRing*` 24×4, `LensArray` 20×4),
  `CoreLens` als Ikosaeder (320 Dreiecke), Gantry-Ringe mit 28–44 Abschnitten.
- **Energie:** vier Energieringe (`EnergyRing0..3`), `LensArray`, sechs Emitter-Pylonen mit
  Linsenspitzen (`EmitterPylon*`, `EmitterTip*`), vier rotierende Gantry-Ringe
  (`GantryRing0..3`), 12 Leiterkanäle + Kontaktpads + 24 Deck-Klammern + 48 Rand-Ticks als
  MultiMesh, vier Stabilisierungspods (`Pod*`, `Cap*`, `Strip*`, zwei warm akzentuiert),
  12 Status-LEDs (`StatusLED00..11`, zwei warm).
- **Projektion:** drei additive Kegel (`ProjectionBeam`, `ProjectionCore`, `ProjectionHalo`,
  facettierte 16-Seiten-Zylinder mit flachen Normalen) mit `galaxy_projector_beam.gdshader`
  (weiche Ränder, Scanbänder, feine Streifen), 26 `EnergyMotes` (Ikosaeder, 20 Dreiecke je
  Mote) in einem Draw-Call, `CoreLight` als OmniLight. Die zwei Verbindungsstrahlen zu den
  Nebenplaneten sind 10-seitige facettierte Kegel.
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
  (Hoth 1280 Dreiecke, Platzhalter je 320), flache Facettennormalen, Vertexfarben je Fläche,
  **Reliefhöhe pro Ecke** (nicht pro Dreieck), damit benachbarte Dreiecke an gemeinsamen Kanten
  exakt schließen (keine dunklen Spalten). Marker nutzen denselben kontinuierlichen
  Reliefwert (`surface_radius_for_dir`).
- **Schalen:** `Clouds` (dezent, `opacity (0,028 + 0,052·Fokus + 0,022·Energie)·Reveal`),
  `Atmosphere` (additiver Fresnel-Saum, `strength (0,22 + 0,26·Fokus + 0,10·Energie)·Reveal`),
  `Clouds`, `Atmosphere` und `HoloGrid` sind facettierte Ikosaeder-Kugeln im selben
  Facettenraster wie die Oberfläche (Subdivisions 3 = 1280 Dreiecke, `build_icosphere_mesh`);
  `HoloGrid` ist **ausgeblendet** (das flächendeckende Raster wirkte wie Risse). Die Missionsmarker bestehen
  aus facettierten Low-Poly-Bausteinen (10-seitige Scheibe, Ikosaeder-Kern, Torus-Ringe mit
  12–16 Abschnitten und 3–4-kantigem Querschnitt). Zwei Orbit-Ringe (36/40 Abschnitte) +
  Aktivierungsring (`ActivateRing`, 40 Abschnitte) bilden einen **kamera-
  zugewandten Halo**: `OrbitRings` hängt direkt am Planeten-Pivot (ohne Rotation), und
  `_apply_rotation` setzt `_rings_root.transform = Transform3D(_halo_world_basis(), 0)`
  (lokale X-Achse = Bild-rechts, lokale Y-Achse = von der Kamera weg, lokale Z-Achse =
  Bild-hoch; Kamera-Basis aus `set_view_basis`). Die Ringe liegen dadurch immer kreisförmig
  **außerhalb der Planetenscheibe**, rotieren weder eigenständig noch mit dem Planeten und
  wandern bei keiner Maus-Drehung über die Oberfläche (Nachtrag §16; ersetzt die frühere
  Kopplung an die Planetenbasis). Wolken (`galaxy_clouds.gdshader`) sind ein statisches
  Muster im Planetenraum und drehen mit der Kugel mit.
- **Licht:** Key-Light 0,98, Fill 0,34, Ambient 0,40 (kühl), Filmic-Tonemapping, Exposure 0,98,
  Glow 0,44 / Strength 0,90 / Bloom 0,05 / HDR-Threshold 1,05. Oberflächen-Emission
  `(0,014 + 0,026·Energie + 0,016·Fokus)·(0,3 + 0,7·Reveal)`.
- **Posen:** Übersicht aktiv `(0, 1.24, 0.30)` mit Scale 0,90 (Hoth) / 0,74 / 0,72; Flanken
  links `(-2.22, 1.48, -0.85)` bzw. rechts `(2.22, 1.62, -0.95)` mit `overview_scale·0,68`.
  Fokus aktiv `(0, 0.92, 0)` mit `zoom_scale·zoom_display`, Flanken
  `(-2.34, 1.52, -1.25)` / `(2.14, 1.44, -1.20)` mit `overview_scale·0,46`.
  Die Plätze sind **zyklisch** vergeben (`_target_slot`: 0 = Zentrum, +1 = nächster Körper
  rechts, −1 = vorheriger links); `direction_to()` liefert die kürzeste Drehrichtung.
  `_pose_for_slot()` beschreibt den ganzen Ring: vorn linear zwischen Flanke und Zentrum
  (mit leichtem Bogen), auf der Rückseite (`|s| ∈ (1, 2]`) läuft der dritte Körper von einer
  Flanke zur anderen hinter dem Zentrum entlang (`OVERVIEW_WRAP_DEPTH 1,35` bzw.
  `ZOOM_WRAP_DEPTH 1,55`, Schrumpfung `WRAP_SHRINK 0,42`, Fokus/Energie gedimmt).
- **Kamera:** FOV 42°. Übersicht `(0.62, 1.62, 8.70)` → Ziel `(0.62, 0.62, 0)`; Fokus
  `(0.56, 2.02, 7.15)` → Ziel `(0.56, 0.54, 0)`. Projektor `(0, -1.98, 0)` bzw.
  `(0, -1.94, 0)`.

## 4. Auswahl, Wechsel und Zoom

Zustände: `CLOSED, ACTIVATING, OVERVIEW, ZOOMING, ZOOMED, SWITCHING, RETURNING, DEACTIVATING,
STARTING`. `complete_transition_now()` springt für Tests/QA in den Endzustand.

- **Systemansicht (`OVERVIEW`):** Klick auf den aktiven Körper, den Aktionsknopf
  („HOTH ÖFFNEN“ / „PROJEKTION ANSEHEN“) oder den Eintrag des aktiven Körpers zoomt hinein.
  Klick auf eine Flanke, den Wähler-Eintrag eines anderen Körpers, `VORIGER/NÄCHSTER`,
  Pfeiltasten, Mausrad oder `←/→/A/D` wechselt den aktiven Körper in der Systemansicht
  (`SWITCHING`) und dreht das Karussell in die Richtung der Aktion; `1/2/3` wählen Hoth/02/03
  über den kürzesten Weg. Der Planet dreht sich in der Systemansicht per Drag um den eigenen
  Mittelpunkt. Unter den beiden Nebenplaneten zeichnet `CarouselHintLayer` dezente
  Richtungslabels (`‹ SYSTEM 03` links, `SYSTEM 02 ›` rechts), die bei Wechseln ausblenden.
- **Fokusansicht (`ZOOMED`):** Wähler-Eintrag, Flanke, Pfeiltasten oder `←/→` wechseln direkt
  über die Karussell-Drehung (§4). Auf Hoth zoomen Mausrad (1,0–1,28, Schritt 0,065), `+`/`-` oder
  Tasten; auf Platzhaltern ebenso. Mausrad in der Systemansicht wechselt den Körper.
- **Wechselanimation (Karussell-Drehung):** Dauer 0,95 s (`PlanetCarousel.set_layout` mit
  `direction`). Die Auswahl wird nicht getauscht, sondern dreht sich als Ganzes: bei
  Richtung +1 (Weiter/Nächster, `→`, `D`, Rad abwärts) rückt der rechte Nachbar ins Zentrum,
  der bisherige Aktive wandert auf die linke Flanke, der dritte Körper läuft über die
  Rückseite (hinten, kleiner, gedimmt) auf die rechte Flanke — bei Richtung −1 spiegelbildlich.
  Die Slots werden stetig von `_from_slot` nach `_to_slot = _from_slot − direction` gefahren
  und über `_pose_for_slot()` ausgewertet; `last_direction()` meldet die Richtung. Direkte
  Ziele (Flanken-Klick, Wähler-Eintrag, `1–3`) nehmen den kürzesten Weg (`direction_to`),
  `VORIGER`/`NÄCHSTER`, Pfeiltasten und Rad erzwingen die Richtung der Aktion (mit
  Wrap-around). Parallel pulsiert der Strahl (`sin(v·π)·0,22`), Panels blenden aus, danach
  erscheinen die neuen Panels/Marker. Zoom/Rückkehr wechseln weiterhin nur das Layout
  (gleiche Slots, alter Bogen-Effekt). Kein harter Schnitt.
- **Zoom (`ZOOMED`):** weiche Skalierung des aktiven Planeten `zoom_scale·zoom_display`
  (`_update_zoom_display`: `1 − e^(−11·dt)`), Mittelpunkt bleibt `ZOOM_ACTIVE_POS`; Projektor
  erhält `zoom_boost = 1 + 0,20·norm`. Marker, Atlas, Linie und Karte hängen im selben Pivot
  bzw. werden aus der Kameraprojektion berechnet und folgen ohne Versatz.
- **Rückkehr:** `Esc` schließt zuerst Karte/Hinweis, dann `ZOOMED → RETURNING → OVERVIEW`,
  dann `DEACTIVATING → CLOSED` (Signal `back_pressed`). „Zurück“ in der Top-Bar folgt
  demselben Schema. Beim Rückwechsel zu Hoth werden Ausrichtung, Markerstatus und
  Freischaltungen aus `CampaignProgress` wiederhergestellt.

## 5. Rotation (`planet_rotation_controller.gd`)

- **Mathematik:** Die Nutzerdrehung `D` wird als Quaternion im **Kameraraum** akkumuliert:
  `D_neu = Q(UP, dx·YAW_PER_PIXEL) · Q(RIGHT, dy·PITCH_PER_PIXEL) · D_alt`. Die Weltdrehung ist
  `V · D · V⁻¹` (V = orthonormierte Kamera-Basis), die Planetenbasis `V · D · V⁻¹ · Basis`.
  Dadurch dreht horizontal immer um die Bild-Hochachse und vertikal immer um die
  Bild-Rechtsachse, unabhängig von der vorherigen Ausrichtung; kein Euler-Aufsummieren, kein
  Kippanschlag, kein Rollen um die Blickachse. Pivot ist der Planetenmittelpunkt
  (`Orientation.basis`, Position unverändert). `yaw`/`pitch` sind nur Anzeige-/Testwerte.
- **Maussteuerung (Greif-Drehung):** linke Maustaste; Ziehen nach rechts bewegt die
  Vorderseite nach rechts, Ziehen nach unten nach unten. Der Rad-pro-Pixel-Faktor kommt aus
  `_drag_radians_per_pixel()` und richtet sich nach dem sichtbaren Planetenradius:
  `gain = 1,03 · (1 − R/(1,03·f)) / R` mit `R` = `_planet_screen_radius()` und `f` =
  Bildbrennweite in logischen Pixeln. Damit folgt ein Punkt vorne in der Planetenmitte
  (Perspektive eingerechnet) dem Zeiger 1:1 — in der Übersicht rund 0,0089 rad/px, im Zoom
  rund 0,0044 rad/px (vorher fest 0,0072/0,0052; im Zoom lief die Oberfläche dadurch ~1,6×
  schneller als der Zeiger). Kein Pitch-Clamp (voller vertikaler Durchlauf möglich).
  Oberfläche, Marker und Weg hängen an derselben Planetenbasis (`Orientation`) und bewegen
  sich starr; die Halo-Ringe bleiben fest um die Scheibe. `_apply_drag_to` und
  `_rot_tween_step` rufen `_sync_overlays_now()`, damit Retikel, Verbindungslinie und Karte im
  selben Schritt wie die 3D-Drehung aktualisiert werden. Die Konstanten `YAW_PER_PIXEL`/
  `PITCH_PER_PIXEL` bleiben für `apply_drag_pixels()` und Controller-Tests erhalten.
  Klick-vs-Drag-Schwelle `DRAG_THRESHOLD = 5 px`. Marker und freie Fläche teilen sich einen
  Drag-Kandidaten: Ab 5 px wird der Zug aktiv, der Marker-Klick verworfen und die Trägheit
  sofort gestoppt; ein Zug ab Marker dreht also, wählt aber nie aus und startet nie ein Level.
  UI-Platten (`STOP`) schlucken Ereignisse. Stand der Zeiger vor dem Loslassen > 110 ms still,
  gibt es keinen Nachlauf.
- **Trägheit:** Winkelgeschwindigkeit in rad/s im Kameraraum, `release_with_velocity()` skaliert
  die letzte Ziehgeschwindigkeit mit `INERTIA_SCALE = 0,36`, begrenzt auf
  `MAX_ANGULAR_SPEED = 3,4 rad/s`; `advance()` klingt exponentiell mit `INERTIA_DECAY = 3,4/s`
  ab, Ruheschwelle `INERTIA_STOP = 0,032 rad/s` (danach exakt null, kein Dauerlauf, keine
  Beschleunigung). Typischer Zug: ca. 18° Nachlauf, still nach ca. 0,75 s; maximaler Flick:
  ca. 57°, still nach ca. 1,37 s. Bei `reduce_motion` ist die Trägheit aus.
- **Planeten-Prioritäten:** Planeten `process_priority = -10`, Projektor `-5`; Rotation und
  Kameraposen sind im Frame der Markerauswertung damit bereits aktuell.

## 5a. Holografischer Missionsweg (`planet_mission_route.gd`, `galaxy_route.gdshader`)

- Fünf Segmente in Kampagnenreihenfolge verbinden die sechs Marker als Slerp-Großkreisbögen
  (`SAMPLES_PER_SEGMENT = 26`) auf der Oberfläche: Reliefradius + `ROUTE_LIFT = 0,020`, halbe
  Bandbreite `HALF_WIDTH = 0,019`. Die Segmente sind Kinder der `Orientation` (Pfad
  `Orientation/MissionRoute/RouteSegments/Segment_i_…`) und rotieren mit der Kugel.
- Shader mit Tiefentest, ohne Tiefenschreiben und mit Alpha-Blending: weiche Bandkanten, helle
  Kernlinie, laufende Energieimpulse/Dashes in Kampagnenrichtung, Phasenversatz je Segment.
  Zustände: abgeschlossen grün, nächster Abschnitt orange, gesperrt hellblau (Energie 1,0 /
  0,92 / 0,72). Der Weg erscheint und verschwindet gemeinsam mit den Markern
  (`set_marker_reveal` → `set_route_reveal`): in der Systemansicht und auf Platzhaltern ist er
  unsichtbar, in der Hoth-Fokusansicht blended er mit ihnen ein. Rückseitige Segmente verdeckt
  die Kugel. Kein Ringschluss; `route_crossings()`
  (Ebenenschnitt + Winkelprobe auf beiden kürzeren Bögen) liefert für alle nicht benachbarten
  Paare 0 Kreuzungen.

## 6. Hoth-Missionsmarker (`mission_marker.gd`)

- Sechs Marker aus `GalaxyPlanetData.markers_for("hoth")` (Länge/Breite → Einheitsvektor,
  `lon 0 = +Z`): `echo_base` (−32°/20°), `whiteout_canyon` (+16°/38°), `frozen_lake`
  (+26°/−14°, §17) auf der Vorderseite sowie `abandoned_iceworks` (+146°/16°), `shattered_ridge`
  (+176°/−16°), `glacier_fortress` (−140°/12°) auf der Rückseite. Sie sitzen als Kinder von
  `Orientation` exakt radial auf `surface_radius_for_dir + 0,005` und rotieren mit der Kugel.
  Paarabstand mindestens 43,6°, kein Marker in Polnähe.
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
  (`marker_reveal_for`, Start 0,14 + i·0,10, Dauer 0,22). Marker mit `fade < 0,32` sind nicht
  anklickbar; die drei hinteren Marker erreicht man durch Drehen der Kugel (oder den
  Fokus-Knopf, der den Marker per kürzestem Quaternionenbogen zur Kamera dreht).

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
  sind einfache Kugeln mit 320 Dreiecken (Hoth 1280), teilen sich die Shader und erzeugen keine eigenen
  Materialduplikate pro Frame. Marker- und Ringrotation laufen nur bei Sichtbarkeit.
- Gemessen im Fenster-QA-Lauf (1920×1080, echtes Fenster):

| Szenario | fps | Ø ms | p95 ms | Draw Calls | Primitive |
|---|---|---|---|---|---|
| Systemübersicht (3 Planeten, Projektor) | 110,0 | 9,09 | 9,32 | 231 | 80 756 |
| Hoth im Fokus (6 Marker, 5 Wegsegmente) | 110,0 | 9,09 | 9,34 | 265 | 85 998 |
| Karte + Verbindungslinie offen | 110,0 | 9,09 | 9,33 | 351 | 91 531 |

- Alle drei Planeten zusammen bleiben unter 400 Draw Calls und unter 100 000 Primitiven
  (Werte 27.12.2026, Lauf `eb_qa_campaign8`: 231/265/351 Draw Calls, 80 756/85 998/91 531
  Primitive; frühere Läufe schwankten mit der Kamera-Entfernung zwischen 82,7 und 110 fps
  im Kartenmodus). Die Level-QA lief mit HUD,
  allen Gegnern und dem Boss ohne Fehler; eine eigene Vorher-/Nachher-Messreihe der
  Level-Framerate wurde nicht durchgeführt.

## 12. Tests und Fenster-QA

- **Automatische Tests:** `tests/test_galaxy_selection.gd` (18 Tests: drei Körper/Profile/
  Platzhalter, Hoth-Marker & Missionsdetails, Karussell/Flanken, Zoom-Stabilität, Quaternionen-
  Achsen nach Kippen, Trägheit, Pointer-Drag/Schwelle/Pivot/UI-Blockade/Greif-Faktor,
  Starrheit von Markern und Weg, Halo-Ringe (kamera-zugewandt, außerhalb der Scheibe),
  Marker-Picking & Klick-vs-Drag, Rückseite & Fokus, Linienrouting,
  Karteninhalt/-geometrie/Sperrstatus/Abschluss, Platzhalter-Ablauf, Wechsel & Tastatur/Mausrad,
  Aktivierung/Deaktivierung, Startschutz & Kampagnenrückkehr, Lebenszyklus/Reduce-Motion,
  Szenenstruktur/Projektor/Mesh). `tests/test_campaign_screen.gd` auf den Neubau angepasst
  (10 Tests).
- **Fokussiert (27.12.2026, Runde §16):** 28/28 Tests grün (`test_galaxy_selection` 18,
  `test_campaign_screen` 10). Sie prüfen u. a. 3 vorn / 3 hinten, 5 Wegsegmente in
  Kampagnenreihenfolge, 0 Kreuzungen, Großkreisbögen, Oberflächenabstand, kameraausgerichtete
  Achsen nach Kippen, Trägheit/Stillstand, Drag ab Marker, Greif-Faktor 1:1, Quaternionen-
  Fokus, gerichtete Karussell-Drehung mit Rückseiten-Umlauf und Wrap-around, die Starrheit
  von Markern und Weg unter der Maus-Drehung sowie die Halo-Ringe (kamera-zugewandt, fest
  um die Scheibe, nie auf der Oberfläche).
- **Vollständige Regression:** siehe `PROJECT_STATUS.md` Abschnitt 0k (Ergebnis des
  abschließenden Gesamtlaufs).
- **Fenster-QA 1920×1080 (27.12.2026, Runde §16):** `tools/qa/qa_campaign.gd` mit echten
  Mausereignissen (`Input.parse_input_event`, Mausrad mit Press+Release): **210 `QA_CHECK ok`,
  0 Fehler, 37 Screenshots**, `exit=0`; Werte siehe §16. Geprüft: drei Planeten, Flanken, Auswahl, Wechsel (Übersicht und Fokus),
  Rückkehr, Zoom per Rad, Marker-Picking, 3 vorn / 3 hinten anfangs und nach Halbdrehung,
  fünf Wegsegmente mit Zuständen gesperrt/aktiv/abgeschlossen und Fortschrittsfarben,
  Drag ab Marker (dreht, wählt nicht, startet nicht), Rotation horizontal/vertikal inkl.
  Trägheit und Stillstand, Rückseitenhinweis + Fokus-Button, Linie/Karte, gesperrtes und
  abgeschlossenes Level, Platzhalterstatus ohne Start und Platzhalterrotation,
  Missionsstart, Rückkehr zur Kampagne, Wiederöffnen mit Fortschritt. Alle Screenshots wurden
  gesichtet; die in dieser Runde gefundenen Punkte (Holo-Weg zu dünn/ausbleichend, Marker zu
  nah am Rand) wurden behoben (Alpha-Blending, kräftigere Farben, Breite 0,019, neue
  Markerkoordinaten) und erneut geprüft.

## 13. Dateien

| Datei | Aufgabe |
|---|---|
| `scripts/ui/galaxy_selection.gd`, `scenes/galaxy_selection.tscn` | Hauptbildschirm: 3D-Welt, UI-Aufbau, Zustandsmaschine, Wechsel, Zoom, Eingabe, Layout |
| `scripts/ui/galaxy_planet_data.gd` | Drei Körper (`BODIES`), Profile/Paletten, Markerkoordinaten, Missionsdetails, Vorschau, `future_slots()` |
| `scripts/ui/planet_rotation_controller.gd` | kameraausgerichtete Quaternionen-Rotation `V·D·V⁻¹·Basis`, Trägheit |
| `scripts/ui/planet_mission_route.gd`, `shaders/galaxy_route.gdshader` | fünf Slerp-Wegsegmente auf der Oberfläche, Energieshader, Zustandsfarben |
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
| `tools/qa/qa_campaign.gd` | Fenster-QA 1920×1080 für die Planetenauswahl (Rotation, Marker, Weg, Fortschritt) |
| `tools/qa/qa_levels.gd` | Fenster-QA 1920×1080 für alle sechs Hoth-Level (Portale, Wege, Gameplay, Sieg/Niederlage/Neustart) |
| `docs/PLANET_ROTATION_AND_MISSION_ROUTES.md` | Leitdokument dieser Runde (Rotation, Marker, Weg, Routen, Portale, Höhle, Kreise, QA) |

`shaders/galaxy_ghost_planet.gdshader` wurde mit der Ablösung der Ghost-Slots gelöscht.

## 14. Grenzen und offene Punkte

- Visuell geprüft wurde ausschließlich 1920×1080 im echten Fenster; andere Auflösungen und
  Seitenverhältnisse sind nicht Teil dieses Auftrags (das Layout skaliert über die 16:9-Bühne).
- Hoth ist der einzige spielbare Planet; die Platzhalter besitzen bewusst keine Level, Gegner,
  Wellen oder Missionen.
- Der holografische Missionsweg ist eine offene Kette aus fünf Segmenten (kein Ringschluss);
  drei Marker liegen vorn, drei hinten und sind erst nach Drehung der Kugel anklickbar.
- Kein Git-Commit und kein Push; alle Änderungen liegen im Arbeitsbaum.

## 15. Nachtrag 27.12.2026 – Karussell-Drehung, starre Projektionsringe und aufgeräumtes UI

> Hinweis: Die Ring-Kopplung an die Planetenbasis aus §15.2/§15.3 ist durch **§16** ersetzt.
> Die Projektionsringe sind jetzt ein kamera-zugewandter Halo um die Planetenscheibe.

### 15.1 Anlass und Ursache der „entgegengesetzten“ Punkte

Drei Punkte aus der Rückmeldung: (1) die Planetenauswahl klarer und übersichtlicher gestalten,
(2) Planetenwechsel als gerichtete Drehung des Karussells statt als Tausch, (3) die Punkte
müssen bei der Maus-Drehung starr auf dem Planeten bleiben. Die Marker auf der Oberfläche und
der Missionsweg waren mathematisch bereits starr (Kinder von `Orientation`); **entgegengesetzt
drehten sich die Punkte der Orbit-Ringe** (`OrbitRingA`, `OrbitRingB`, `ActivateRing` unter
`OrbitRings` am Planetenknoten): `PlanetProjection._process` rief `rotate_y(+0,085·dt)`,
`rotate_y(-0,06·dt)` und `rotate_y(+0,03·dt)` auf und ließ sie relativ zum Planeten entgegen
der Planetenrotation laufen.

### 15.2 Gerichtete Karussell-Drehung (`scripts/ui/planet_carousel.gd`)

- **Zyklische Slots:** 0 = Zentrum, +1 = nächster Körper rechts, −1 = vorheriger links.
  `_target_slot(id)` und `slot_of(id)` rechnen zyklisch; `direction_to(id)` liefert die kürzeste
  Richtung (−1/0/+1).
- **Richtung je Aktion:** `NÄCHSTER`/`→`/`D`/Mausrad abwärts = +1, `VORIGER`/`←`/`A`/Mausrad
  aufwärts = −1 (`_cycle_planet(step)` → `signi(step)`). Direkte Ziele (Flanken-Klick,
  Wähler-Eintrag, `1–3`) nehmen den kürzesten Weg. `set_layout(active, zoomed, duration,
  reduce_motion, direction := 0)` fährt die Slots von `_from_slot` stetig nach
  `_to_slot = _from_slot − direction`; `snap()` normalisiert auf `wrapi(i − a, −1, 2)`.
- **Ringbahn `_pose_for_slot(id, s)`:** vorn (|s| ≤ 1) linear zwischen Flanke und Zentrum mit
  leichtem Bogen (`FRONT_ARC_LIFT 0,10`), auf der Rückseite (|s| ∈ (1, 2]) läuft der dritte
  Körper hinter dem Zentrum von einer Flanke zur anderen (`OVERVIEW_WRAP_DEPTH 1,35`,
  `ZOOM_WRAP_DEPTH 1,55`, `WRAP_SHRINK 0,42`, `WRAP_ARC_LIFT 0,14`, gedimmte Energie).
  `last_direction()` meldet die letzte Wechselrichtung; `advance()` bleibt für Tests erhalten.
- **Flankenskala Übersicht:** 0,68 statt 0,82 — die Nebenplaneten lassen dem Zentrum und den
  Richtungslabels mehr Raum.

### 15.3 Starre Projektion (`planet_projection.gd`, `planet_mission_route.gd`, `galaxy_selection.gd`)

- `_process` dreht keine Ringe mehr; `_apply_rotation` setzt `_rings_root.transform =
  Transform3D(controller.basis(), Vector3.ZERO)`. Oberfläche, Marker, Weg und alle drei Ringe
  hängen damit an derselben Planetenbasis und bewegen sich in jeder Maus-Drehung, im
  Nachlauf-Tween und im Idle-Spin gleichsinnig.
- **Overlay ohne Nachlauf:** `_sync_overlays_now()` wird am Ende von `_apply_drag_to` und in
  jedem Schritt von `_rot_tween_step` aufgerufen (Retikel, Verbindungslinie, Tooltip sitzen im
  selben Bild auf dem Marker wie die 3D-Drehung).
- **Weg an Marker gekoppelt:** `set_marker_reveal` ruft zusätzlich
  `mission_route.set_route_reveal(_marker_reveal)`; `PlanetMissionRoute` blendet Segmente
  passend zur Sichtbarkeit ein/aus (`_apply_segment`, `visible = _reveal > 0,004`) und merkt
  sich die Segment-Energie. In der Systemübersicht und auf Platzhaltern ist der Weg unsichtbar,
  in der Hoth-Fokusansicht erscheint er mit den Markern.

### 15.4 Aufgeräumtes UI (`galaxy_selection.gd`)

- **Bühne frei:** Die Steuerungshinweise sind jetzt eine kompakte Karte unten links
  (`STEUERUNG`, `_build_hint_bar`/`_place_hint_bar` mit dynamischer Höhe); Text passend zum
  Zustand (Übersicht: Klick/Rad/Pfeile/Esc; Fokus: Ziehen/Rad/Marker/Pfeile/Esc; Aktivierung:
  „PROJEKTOR WIRD AKTIVIERT“ — der Hinweis wird in `_on_activation_finished` über
  `_update_hint()` zurückgesetzt und bleibt nicht mehr stehen).
- **Richtungslabels an den Flanken:** `CarouselHintLayer` zeigt `‹ SYSTEM 03` links und
  `SYSTEM 02 ›` rechts dezent unter den Nebenplaneten (sofort sichtbar, Abbau 8/s bei Wechseln).
- **Wähler links:** Karten 66 px hoch, Swatch 48 px (aktiv 64 px), Name 13 px, Unterzeile
  „SPIELBAR · x/6“ (nur Hoth, `_hoth_row_sub.visible = playable`) bzw. „PLATZHALTER“;
  darunter „AUSWAHL DREHEN“ mit `‹ VORIGER` / `NÄCHSTER ›`.
- **Top-Bar:** Brand 9 px, Titel 19 px, Untertitel 9 px, Online-Status 9 px, Zähler 14 px.
- **Panels:** `SYSTEMDATEN` (Titel, Untertitel, Badge, Beschreibung, Kampagnenfortschritt mit
  Balken, Faktenzeilen, Primärknopf), Missionskarte (Mission 01/06, Badge, Titel, Vorschau,
  Schwierigkeit, Kennzahlen, Gegner/Umgebung/Missionsziel, Statusfeld, „MISSION STARTEN“) und
  Platzhalterpanel (gekürzte Fakten, „PROJEKTION ANSEHEN“) neu gesetzt.
- **Eine Systemansicht-Schaltfläche:** `‹ SYSTEMANSICHT` liegt jetzt im Zoom-Panel
  (`_system_view_button`); der separate Zurück-Knopf (`_zoom_back_button`) ist entfernt.

### 15.5 Tests und QA

- `tests/test_galaxy_selection.gd`: Karussell-Test auf zyklische Reihenfolge, Richtungen,
  Wrap-around und Rückseiten-Umlauf umgestellt; neuer Test
  `test_planet_drag_keeps_markers_route_and_rings_rigid` (Ringe starr, kein Eigenlauf,
  Ring + Marker gleichsinnig bei Rechts-/Rechts-/Runter-Drag, lokale Koordinaten invariant,
  Overlay ohne Nachlauf, Weg in der Übersicht unsichtbar) → **18 Tests**; mit
  `test_campaign_screen` (10) **28/28 grün**.
- `tools/qa/qa_campaign.gd`: Checks für Karussell-Reihenfolge/Richtungen, Weg-Reveal,
  Ring-Starrheit (Probepunkt, Basis, Zwischenbild `07e_drag_zwischenbild.png`) und
  Zwischenzustände der Drehungen (Hoth→02, 02→03 im Zoom, 02→03→Hoth in der Übersicht,
  Gegenrichtung per `VORIGER` mit `06f_drehung_gegenrichtung.png`).
- **Vollständige Regression (`tools/dev/full_test.ps1`): 50 Suiten, 509/509 Tests bestanden,
  0 Fehler, 581 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende
  ObjectDB-Leakwarnung beim Beenden.** Details siehe `PROJECT_STATUS.md` Abschnitt 0j.

### 15.6 Fenster-QA 1920×1080 (`-Scenario campaign`)

- **208 `QA_CHECK ok`, 0 Fehler, 37 Screenshots**, `exit=0` (Lauf `eb_qa_campaign5`).
- **Performance:** Übersicht 110 fps / 9,09 ms (p95 9,15 ms, 232 Draw Calls, 80 779 Primitive);
  Hoth-Fokus 110 fps / 9,09 ms (p95 9,17 ms, 265 Draw Calls, 86 006 Primitive); Karte + Linie
  110 fps / 9,09 ms (p95 9,16 ms, 352 Draw Calls, 91 568 Primitive).
- **Sichtprüfung:** Übersicht und Fokus zeigen klare Panels, Richtungslabels unter den Flanken,
  die Steuerungskarte unten links und freie Bühne; Zwischenbilder der Wechsel zeigen die
  Drehung mit Umlauf hinter dem Zentrum; die Übersicht zeigt keinen Missionsweg; geöffnete
  Missionskarte und Wiedereröffnung mit Fortschritt 1/6 stimmen.

## 16. Nachtrag 27.12.2026 – Halo-Ringe, Greif-Faktor 1:1 und statische Wolken

### 16.1 Anlass

Rückmeldung: „Wenn man den planeten dreht, drehen sich die punkte auf dem planeten in eine
andere richtung und sind nicht am planeten fixiert.“ Die Untersuchung (Code, Test- und
Fensterläufe mit Zwischenbildern) zeigte: Oberfläche, Marker und Weg sind konstruktiv starr
(alle Kinder von `Orientation`, dieselbe Basis). Die sichtbaren „Punkte“, die beim Drehen über
die Planetenscheibe wanderten, waren die **gekippten Orbit-Ringe** (`OrbitRingA` 14°,
`OrbitRingB` −20°, Radius 1,26–1,52 R): Ihre vorderen Bogen liegen vor der Kugel, kreuzten
die Planetenfläche und wanderten beim Ziehen schräg über die Oberfläche. Dazu kamen zwei
weitere Effekte: Der feste Rad-pro-Pixel-Faktor ließ die Oberfläche im Zoom ~1,6× schneller
laufen als den Zeiger, und der Wolken-Shader driftete mit `TIME` über die Kugel.

### 16.2 Änderungen

- **`planet_projection.gd`:** `OrbitRingA/B/ActivateRing` ohne Neigung, `_rings_root` direkt
  am Planeten-Pivot; `set_view_basis` speichert die Kamera-Basis; `_apply_rotation` setzt
  `_rings_root.transform = Transform3D(_halo_world_basis(), 0)`. Die Ringe sind ein
  **kamera-zugewandter Halo**: Kreis in der Bildebene um den Planetenmittelpunkt, immer
  außerhalb der Scheibe, kein Eigenlauf, keine Kopplung an die Planetendrehung. Knotennamen
  und Getter bleiben erhalten.
- **`galaxy_selection.gd`:** `_drag_radians_per_pixel()` liefert den Greif-Faktor, bei dem ein
  Punkt vorne in der Planetenmitte (Perspektive eingerechnet) dem Zeiger 1:1 folgt:
  `1,03·(1 − R/(1,03·f))/R` → Übersicht ≈ 0,0089 rad/px, Zoom ≈ 0,0044 rad/px (vorher fest
  0,0072/0,0052). Er gilt für Yaw und Pitch in `_apply_drag_to`. Hinweistext im Zoom-Panel:
  „Ziehen dreht den Planeten – Marker und Weg bleiben fest auf der Oberfläche.“
- **`shaders/galaxy_clouds.gdshader`:** Muster statisch im Planetenraum (`swirl(d, 0.0)`
  statt `TIME`) — die Wolken drehen starr mit der Kugel.
- **`tests/test_galaxy_selection.gd`:** Test umbenannt in
  `test_planet_drag_keeps_markers_route_rigid_and_rings_as_halo` (Halo kamera-zugewandt,
  außerhalb der Scheibe, unbewegt bei Planetendrehung; Marker starr; Greif-Faktor 1:1 im
  Zoom); die Pointer-Drag-Erwartungen nutzen `_drag_radians_per_pixel()`; Controller-Tests
  unverändert.
- **`tools/qa/qa_campaign.gd`:** Halo-Checks (kamera-zugewandt, außerhalb der Scheibe, steht
  während Zug und Zwischenbild still, überstreicht nie die Scheibe), Marker-Starrheit mit
  Vorher-Wert, Drag ab Marker mit 15-px-Schritten.

### 16.3 Ergebnis

- **Fokussierte Tests:** 28/28 grün (`test_galaxy_selection` 18, `test_campaign_screen` 10).
- **Fenster-QA 1920×1080 (`-Scenario campaign`, Lauf `eb_qa_campaign8`):** **210 `QA_CHECK ok`,
  0 Fehler, 37 Screenshots**, Exit 0. Performance: Übersicht 110 fps / 9,09 ms (p95 9,32 ms,
  231 Draw Calls, 80 756 Primitive); Hoth-Fokus 110 fps / 9,09 ms (p95 9,34 ms, 265 Draw
  Calls, 85 998 Primitive); Karte + Linie 110 fps / 9,09 ms (p95 9,33 ms, 351 Draw Calls,
  91 531 Primitive).
- **Sichtprüfung:** Planetenscheibe frei von Ringpunkten; Halo als sauberer Kreis um den
  Planeten (Übersicht, Zoom, gekippt, Zoom-Übergang, Karussell-Zwischenbild); Marker wandern
  mit der Oberfläche; Greif-Drehung im Zoom deutlich ruhiger (90 px Zug ≈ 22,6° statt ≈ 37°).
- **Vollständige Regression (`tools/dev/full_test.ps1`): 50 Suiten, 509/509 Tests bestanden,
  0 Fehler, 596 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende
  ObjectDB-Leakwarnung beim Beenden.** Details siehe `PROJECT_STATUS.md` Abschnitt 0k.

## 17. Nachtrag 27.12.2026 – Schöneres Planetenbild, schmale Atmosphäre, Marker bleiben auf der Scheibe

### 17.1 Anlass

Rückmeldung: „Planetenauswahl schöner machen“ und „wenn man die Planeten dreht, sind die
Levelpunkte nicht auf dem Planeten fixiert, sondern auf irgendetwas Durchsichtigem außen rum“.
Die Analyse (QA-Läufe mit vollen Auflösungen, Marker-Diagnose, Vergrößerungen) zeigte drei
Ursachen: (1) Die Oberfläche war ein `StandardMaterial3D` mit starkem Umgebungslicht im
SubViewport; Hoth wirkte als blasse Scheibe ohne plastische Facetten, die Platzhalter waren
grober (Subdivision 2, 320 Dreiecke). (2) `update_marker_views` blendete Marker erst ab
`facing < 0.24` aus, während der Anker (Kernspitze) die Planetenscheibe schon bei
`facing ≈ 0.55` verlässt: Marker blieben sichtbar, nachdem sie die Kugel verlassen hatten, und
schienen auf dem durchsichtigen Halo zu schweben; `frozen_lake` lag in Ruhe dicht am Rand.
(3) Die Atmosphärenkugel (`ATMO_RADIUS 1.215`) lag als großer transparenter Ballon um die
Kugel. Das 2D-Schloss am Marker hing zudem über den Rand, wenn der Marker am Limb stand.

### 17.2 Änderungen

- **Oberflächen-Shader (`shaders/galaxy_planet.gdshader`, neu):** eigener `ShaderMaterial`
  (`_surface_mat` in `planet_projection.gd`) mit eigener Lichtrechnung: Tag/Nacht-Terminator
  mit schrägem Licht von links oben (`light_dir` (−0,72, 0,50, 0,44)), Hemisphere-Ambient,
  kühle Schattenseite, Fresnel-Rim in Atmosphärenfarbe, Glanz (`spec_strength`: Eis 0,46,
  Ozean 0,34, Wüste 0,10), Hologramm-Glow, `brightness`; Vertexfarben sRGB→linear.
  `_apply_visuals` setzt `rim_strength`, `glow = (0,02 + 0,05·Energie + 0,035·Fokus)·Reveal`,
  `brightness = (0,64 + 0,20·Energie + 0,18·Fokus)·(0,25 + 0,75·Reveal)`.
- **Farben und Relief (`planet_projection.gd`):** Hoth klar als Schnee-/Eiswelt: helle
  Schneefelder (Blauweiß), leuchtende Gletscherbecken ab h < −0,010, dunkle Becken ab
  h < −0,030, slate-blaue Hochgrate ab h > 0,014, helle Polkappen ab |lat| 0,80–0,95,
  Jitter ±0,02; Relief-Amplitude leicht erhöht (Grenzen −0,058…0,054); Wüste (tiefere Becken,
  klarere Tafelberge, hellere Dünenfirsten) und Ozeanwelt (tiefere Ozeane, kräftigere Küsten
  und Hochländer) kontrastreicher. Platzhalter `subdivisions` 2→3 in `GalaxyPlanetData.BODIES`
  (beide 1280 Dreiecke).
- **Schalen:** `shaders/galaxy_atmosphere.gdshader` als schmaler Saum (`rim³·1,15 + halo`,
  Tagseiten-Faktor), `ATMO_RADIUS` 1,215 → 1,085; Wolken kräftiger
  (`opacity (0,085 + 0,20·Fokus + 0,075·Energie)·Reveal`), Atmosphären-Strength
  `(0,42 + 0,34·Fokus + 0,16·Energie)·Reveal` (max 1,0), Halo-Ringe kräftiger
  (`alpha (0,08 + 0,20·Fokus + 0,08·Energie)·Reveal`, max 0,48; Aktivierungsring
  `(0,05 + 0,26·Fokus)`, max 0,50). Radien und Lagen der Orbit-Ringe sind unverändert.
- **Marker kompakter (`mission_marker.gd`):** `BASE_SCALE` 1,02 → 0,88, `CORE_HEIGHT` 0,068 →
  0,050, Scheibe 0,100/0,112, Lichtsäule 0,18 hoch (Radius 0,005/0,032, Position
  `CORE_HEIGHT + 0,09·scale.y`). Bausteine, Anker (`anchor_world`) und Tests bleiben.
- **Randblende (`galaxy_selection.gd`):** In `_update_markers_screen` wird der Marker vor dem
  Verlassen der Scheide weich ausgeblendet:
  `edge_margin = radius − pos.distance_to(center)`,
  `edge_fade = smoothstep(0, 0,14·radius, edge_margin)`, `fade = min(facing_fade, edge_fade)`.
  Dasselbe `fade` geht an das 3D-Modell (`marker.apply_view`) und in den Overlay-Eintrag
  (Auswahl, Hover, `get_visible_marker_ids`). Scheibenmitte und -radius stehen als
  `_disc_center`/`_disc_radius` für das Overlay bereit.
- **2D-Akzente (`galaxy_connector.gd`):** Ring, Schloss und Koordinaten-Tag blenden früher aus
  (`limb = smoothstep(0,02·R, 0,18·R, margin)`), damit Schloss und Beschriftung nie über den
  Planetenrand hängen; `set_marker_entries(..., disc_center, disc_radius)` ist optional.
- **Markerlage (`galaxy_planet_data.gd`):** `frozen_lake` von lon 32°/lat −22° auf lon 26°/lat
  −14° verschoben; in Ruhe liegt der Marker sicher auf der Scheibe (Rand ~49 px).
- **Betroffene Dateien:** `shaders/hardsurface.gdshaderinc` (Facetten im Objektraum, siehe
  `docs/GRAPHICS_AND_SETTINGS.md` §22), `shaders/galaxy_planet.gdshader` (neu),
  `shaders/galaxy_atmosphere.gdshader`, `scripts/ui/planet_projection.gd`,
  `scripts/ui/mission_marker.gd`, `scripts/ui/galaxy_selection.gd`,
  `scripts/ui/galaxy_connector.gd`, `scripts/ui/galaxy_planet_data.gd`.

### 17.3 Ergebnis

- **Fokussierte Tests:** `test_galaxy_selection` 18/18, `test_campaign_screen` 10/10,
  `test_enemy_models` 14/14, `test_tower_models` 18/18, `test_character_overhaul` 13/13,
  `test_hoth_world` 12/12, `test_space_menu` 7/7, `test_main_menu` 7/7, `test_visual_design`
  8/8 → **107/107 grün** (ohne Abschwächung bestehender Erwartungen).
- **Fenster-QA 1920×1080 (`-Scenario galaxycheck`, Lauf `eb_qa_galaxycheck`):** 13 Screenshots,
  0 Fehler, Exit 0. Sichtprüfung: Hoth als helle, facettierte Eiswelt mit blauen
  Gletscherbecken und hellen Polkappen; Wüste goldocker mit klaren Tafelbergen, Ozeanwelt
  smaragdgrün; alle drei Planeten mit 1280 Dreiecken; schmaler Atmosphärensaum statt Ballon;
  Wolken als weiche Schleier; Halo-Ringe kräftiger. In Übersicht, Zoom, Drag-Zwischenbild,
  Rückseite und Auswahl sitzen alle Marker auf der Scheibe; beim Drehen blenden Marker am
  Limb weich aus (z. B. `frozen_lake` bei 0,61), das Schloss verschwindet vorher; keine
  Marker auf dem Halo.
- **Truppen-Flimmern:** Fenster-QA `-Scenario flicker` (3 Nahaufnahmen laufender Truppen,
  0,16 s Abstand): Facettenton je Fläche bleibt zwischen den Bildern stabil; der Shader
  berechnet Facettenkennung und Abplatzer jetzt im Objektraum.
- **Fenster-QA 1920×1080 (`-Scenario campaign`, Lauf `eb_qa_campaign_r`):** **210 `QA_CHECK ok`**,
  0 Fehler, 37 Screenshots, Exit 0; Sichtprüfung von Drag-Zwischenbild, Rückseite,
  Ozeanwelt-Zoom und Auswahl mit Karte/Linie bestätigt die Marker auf der Scheibe.
- **Vollständige Regression (`tools/dev/full_test.ps1`): 51 Suiten, 519/519 Tests bestanden,
  0 Fehler, 867 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende
  ObjectDB-Leakwarnung beim Beenden.** Details siehe `PROJECT_STATUS.md` Abschnitt 0q.

## 18. Nachtrag 27.12.2026 – Marker fest am inneren Planeten, Hologramm-Blase als eigene Schicht

### 18.1 Befund: Node-Hierarchie und Transformationen

Der Meldung „die Levelpunkte hängen an der äußeren Blase und drehen gegen den Planeten“ wurde
zuerst mit einer vollständigen Hierarchie- und Transformationsprüfung nachgegangen (temporäres
Fenster-QA `planetmarker`, 1920×1080, Hierarchie-Dump, Koordinatenvergleich je Bild):

- **Vorher:** `Planet_<id>` (Pivot, Position/Skalierung aus `PlanetCarousel`) →
  `Orientation` (Node3D, `basis = PlanetRotationController.basis()`) → `Surface` (innerer
  Planet), `HoloGrid` (ausgeblendet), `Clouds`, `Atmosphere`, `MissionMarker` ×6 (direkte
  Kinder), `MissionRoute` → `RouteSegments` → `Segment_*`; daneben `OrbitRings` →
  `OrbitRingA/B/ActivateRing` (kamera-zugewandt).
- **Messung:** Der Marker sitzt als Kind von `Orientation` in derselben Basis wie `Surface`;
  sein lokales `position` bleibt über alle Züge konstant (`echo_base` (−0,5127, 0,3521,
  0,8205) …), die Bildschirmposition aus dem Overlay entspricht exakt `unproject(anchor)`
  (Abstand 0,00 px; im schnellen Nachlauf ≤ 0,13 px durch einen Frame Versatz). Es gab keine
  gegenläufige Rotation, keinen Marker-Parent an einer Blase und keine doppelte oder inverse
  Transformation. Die Drehung ist kameragerahmt (`V·D·V⁻¹·Basis`, `planet_rotation_controller.gd`),
  Oberfläche, Wolken, Marker und Weg teilen genau diese Basis.
- **Tatsächliche Ursache des Eindrucks:** Die transparenten Schalen lagen im selben
  Rotationsrahmen wie der Planet, und die Marker ragten sichtbar über sie hinaus: Kern + Halo
  bis ≈ 1,08 R, die additive Lichtsäule in Ruhe bis ≈ 1,16 R und ausgewählt bis ≈ 1,34 R — also
  über Wolken (1,058 R) und Blase (1,085 R), ausgewählt sogar über den Halo-Ring (1,26 R).
  Am Limb wurden Marker noch bis 14 % des Scheibenradius voll deckend gezeichnet. Dadurch
  lagen sie genau im leuchtenden Glasrand der Blase und wirkten wie Punkte auf der äußeren Hülle.

### 18.2 Änderungen

- **Eigene Marker-Gruppe am inneren Planeten (`planet_projection.gd`):**
  `Orientation/Markers` (Node3D, Identitäts-Transform, keine eigene Drehung) trägt die sechs
  `MissionMarker`; `Orientation` ist der Rotationsknoten des inneren Planeten, `Surface`,
  `Clouds` und `MissionRoute` bleiben darin. Es gibt keinen zusätzlichen Versatz und keine
  inverse oder doppelte Rotation.
- **Transparente Blase als eigene Schicht (`planet_projection.gd`):** neues Node `HoloShell`
  direkt unter dem Planeten-Pivot (nicht unter `Orientation`) mit `Atmosphere` und dem
  ausgeblendeten `HoloGrid`. `_apply_rotation` richtet `HoloShell` wie `OrbitRings`
  kamera-zugewandt aus (`_halo_world_basis()`); die Blase liegt ruhig um die Scheibe und dreht
  nicht mit dem inneren Planeten. Sie trägt keine Marker. Unverändert: `ATMO_RADIUS` 1,085,
  `galaxy_atmosphere.gdshader` (schmaler Saum), `strength (0,42 + 0,34·Fokus + 0,16·Energie)·
  Reveal`, Material, Transparenz, Position, Abstand, Ringradien 1,26/1,40/1,52 und die
  Wolken (`Orientation/Clouds`, 1,058 R, drehen mit der Oberfläche). Die Fresnel-Blase einer
  Kugel ist drehsymmetrisch; die Sichtprüfung Vorher/Nachher zeigt sie unverändert.
- **Marker flacher (`mission_marker.gd`):** `BASE_SCALE` 0,88 → 0,80; Lichtsäule 0,18 → 0,10
  hoch, Position `CORE_HEIGHT + 0,05·scale.y`. In Ruhe endet die Säule jetzt bei ≈ 1,09–1,11 R
  statt ≈ 1,14–1,17 R (ausgewählt ≈ 1,21 R statt ≈ 1,34 R). Sitz, Anker und Bausteine bleiben.
- **Frühere Randblende (`galaxy_selection.gd`):** Band `0,14` → `0,20` des Scheibenradius
  (`edge_fade = smoothstep(0, 0,20·R, R − Abstand)`); Marker sind jetzt schon vor dem
  leuchtenden Rand der Blase unsichtbar. In Ruhe bleiben alle drei vorderen Marker voll sichtbar
  (`echo_base` 0,70 R, `frozen_lake` 0,74 R, `whiteout_canyon` 0,50 R); `get_visible_marker_ids`
  liefert 3, Picking, Hover, Auswahl, Karte und Verbindungslinie bleiben.
- **Unverändert:** alle geografischen Markerpositionen (lon/lat), Reihenfolge und Route
  (`PlanetMissionRoute`, `ROUTE_LIFT` 0,020, kreuzungsfrei), Kampagnenlogik, UI-Design,
  Planetenfarben, Platzhalter `unknown_02`/`unknown_03` (gleiches System, keine Marker/Level).
- **Tests (`tests/test_galaxy_selection.gd`):** Pfade der Schalen auf `HoloShell/Atmosphere`
  und `HoloShell/HoloGrid` umgestellt (Wolken bleiben `Orientation/Clouds`); neu geprüft:
  `HoloShell` vorhanden, Blase sichtbar, `ATMO_RADIUS` 1,085; jeder Marker hängt an
  `Orientation/Markers` (Kind von `Orientation`) und nicht an der Blase; `HoloShell` ist
  kamera-zugewandt, läuft nicht eigenständig und bleibt beim Drehen unverändert. Keine
  Erwartung abgeschwächt.

### 18.3 Ergebnis

- **Fokussierte Tests:** `galaxy_selection` 18, `campaign_screen` 10, `hoth_campaign` 12,
  `hoth_world` 12, `main_menu` 7, `space_menu` 7, `visual_design` 8 → **74/74 grün**.
- **Fenster-QA 1920×1080 `planetmarker` (Lauf `eb_qa_planetmarker` vorher / `eb_qa_planetmarker_after`
  nachher, je 15–18 Screenshots, 0 Fehler, Exit 0):** Ruhe, Zug links (Zwischenbild), Zug rechts,
  Zug oben, Zug unten, schneller Wisch mit Trägheit (Nachlauf yaw 0,705 → 1,727 rad, 3 Bilder),
  Richtungswechsel, Rückseite (yaw π), Hover, Auswahl mit Karte und Verbindungslinie, System 02,
  System 03, Rückkehr zu Hoth. Sichtprüfung: in jedem Bild sitzen alle sichtbaren Marker auf der
  Schneeoberfläche; am Limb blenden sie vor dem Glasrand aus (z. B. `echo_base` fade 0,60 bei
  168 px, 0,32 bei 175 px, 0 bei 196 px von 190 px Radius); `HoloShell/Atmosphere` und die
  Halo-Ringe sind in allen Bildern unverändert sichtbar. Vorher/Nachher-Vergrößerungen bei Ruhe
  und Zug-Mitte: Blase identisch, Marker etwas kompakter und am Rand sauber ausgeblendet.
- **Fenster-QA 1920×1080 `campaign` (Lauf `eb_qa_campaign_r`):** **210 `QA_CHECK ok`**, 0 Fehler,
  37 Screenshots, Exit 0; Übersicht, Zoom, Planetwechsel, Rückseite, Auswahl mit Karte/Linie und
  alle drei Planeten gesichtet.
- **Vollständige Regression:** siehe `PROJECT_STATUS.md` Abschnitt 0r.

## 19. Nachtrag 28.12.2026 – Echte Ursache: Planetenoberfläche war innen-außen gewickelt

### 19.1 Befund

Der zweite Report („die Missionsmarker rotieren gegen die sichtbare Planetendrehung und sind
nicht am inneren Planeten befestigt“) wurde erneut mit einer Sichtprobe geprüft. Die Hierarchie
aus Abschnitt 18 war korrekt. Die Ursache lag im Oberflächen-Mesh selbst.

- **Korrekte Teile (wiederholt geprüft):** `Surface`, `Clouds`, `Markers` → 6 `MissionMarker`
  und `MissionRoute` hängen an `Orientation`. `Orientation.basis` = `PlanetRotationController.basis()`;
  die Blase (`HoloShell/Atmosphere`, `ATMO_RADIUS` 1,085) hängt am Pivot und nicht an
  `Orientation`. Die Overlay-Position der Marker entsprach genau `unproject(anchor_world())`.
- **Sichtprobe (temporäres `qa_rigidprobe`, echtes Fenster 1920×1080):** Ein Diagnose-Shader
  färbte die sechs Modellachsen ±X (rot/grün), ±Y (blau/cyan), ±Z (gelb/magenta) als Farbpunkte
  auf die Oberfläche (Ersatz für `galaxy_planet.gdshader`, gleicher `cull_back`-Zustand).
  Vorhersage je Achse: `Surface.global_transform.basis` · Achse → Kamera-Projektion. Gewertet:
  voll sichtbar bei Blickrichtung > 0,68, verdeckt bei < −0,32.
  - **Vorher, yaw 0:** Sichtbar war nur der −Z-Punkt (Rückseite, ferner Pol). Der +Z-Punkt
    (Vorderseite, Kamera zugewandt) fehlte. +X und +Y waren sichtbar, aber nicht an ihrer
    Vorderseitenposition.
  - **Vorher, yaw 0,26 / 0,52 / 0,90:** Der sichtbare −Z-Punkt wanderte im Bild nach links,
    während der Knoten `Orientation` und die Marker nach rechts drehten. +X und +Y verschwanden.
    Das ist genau das gemeldete Gegenläufen (Bilder: `docs/screenshots/planet_marker_fix_1920x1080/vorher_03…05_sichtprobe_*.png`).
  - **Ursache:** `PlanetProjection._build_surface_mesh()` übernahm die Dreiecke aus
    `HothGeometry.icosphere_triangles()` roh. Diese Dreiecke sind von außen gegen den
    Uhrzeigersinn (CCW) gewickelt; in Godot ist das die Rückseite. `galaxy_planet.gdshader` nutzt
    `cull_back`. Die vordere Halbkugel wird von außen gesehen und deshalb verworfen. Gezeichnet
    wurde die Rückseite der fernen Halbkugel, also die Kugel von innen. Die ferne Halbkugel
    wandert bei positiver yaw-Drehung optisch nach links, die Vorderseite (Marker, Route,
    Wolken) nach rechts. Das alte Bild („überall Nacht + Rim“, §17) verbarg den Fehler.
  - **Vergleich:** Wolken und alle anderen Kugeln entstehen über `HothGeometry.add_tri` /
    `build_icosphere_mesh`; diese Funktionen drehen die Wicklung auf die Godot-Vorderseite (im
    Uhrzeigersinn von außen). Nur die Oberfläche fehlte.

### 19.2 Änderungen

- **Wicklung (`scripts/ui/planet_projection.gd`, `_build_surface_mesh`):** Nach der
  Normalenberechnung werden `vb` und `vc` getauscht, wenn `(vb − va) × (vc − va) · centroid > 0`
  ist. Danach zeigt die mathematische Normale jedes Dreiecks nach innen, die Godot-Frontnormale
  `−(vb − va) × (vc − va)` nach außen. Die gespeicherten Vertex-Normalen zeigen weiter nach
  außen. `cull_back` im Shader bleibt unverändert. Die Punkte selbst, die Reliefhöhe pro Ecke
  und die Dreiecksliste bleiben gleich; nur die Reihenfolge der beiden Ecken je Dreieck ändert
  sich. Kommentar im Code erklärt den Grund.
- **Belichtung nur für Eis (`planet_projection.gd`):** Vorher zeigte die Oberfläche die
  unbeleuchtete Rückseite; der Ton kam fast nur vom Rim. Jetzt trifft das Tageslicht die
  Vorderseite. Hoth (Stil `ice`, sehr helles Schnee-Albedo) lief ohne Korrektur weiß zu.
  `_apply_palette_to_materials()` setzt `_surface_mat.set_meta("exposure", 0.78 if _style == "ice"
  else 1.0)`; `_apply_visuals()` multipliziert `brightness` mit diesem Wert. Wüste und Ozean
  (Platzhalter 02/03) bleiben bei 1,0. Shader, Farbpaletten und Lichtrichtung sind unverändert.
- **Nicht geändert:** Blase (`HoloShell`: `Atmosphere` mit `ATMO_RADIUS` 1,085, Strength,
  Material, kamera-zugewandt; `HoloGrid` aus), Kamera, Planetpositionen, Markerpositionen,
  Marker- und Routengeometrie, Picking, Karte, Freischaltung, Level, UI-Design.

### 19.3 Nachweise (Fenster-QA 1920×1080, echtes Fenster)

- **Sichtprobe nach dem Fix (`qa_rigidprobe`, `failures=0`, Exit 0):** Jede Achse mit
  Blickrichtung > 0,68 lag an der Vorhersage aus der Knotenbasis: +Z bei yaw 0 (8,5 px), +Z bei
  yaw 0,45 (11,0 px), −X bei yaw 1,57 (3,4 px), −Z bei yaw 3,14 (8,5 px), +X bei yaw 4,71
  (1,9 px). Alle klar rückseitigen Achsen (< −0,32): 0 Pixel. Achsen nahe dem Rand wurden nicht
  gewertet. Bei yaw 0,90 und 2,36 liegt keine Achse im vollen Sichtbereich (nur Randlagen).
- **Marker-Synchronisation (`qa_markersync`, `failures=0`, Exit 0):**
  - 21 Marker-Differenzprüfungen (Marker an/aus, Schwerpunkt der gezeichneten Markerpixel gegen
    `unproject(anchor_world())`): Abstand 0,7–4,1 px.
  - 36 Picking-Prüfungen: Klick an der projizierten Sockelposition trifft den richtigen Marker;
    Abstand zum UI-Anker 2,5–10,0 px (Kernhöhen-Parallaxe).
  - Bild-Registrierung der sichtbaren Oberfläche (Rotationsfit um die Scheibenmitte,
    Luma + Blau-Rot + Grün-Mitte): starr (mit dem Knoten) klar vor statisch und gegenläufig.
    yaw 0,45: +0,742 / +0,200 / +0,135. Zug-Mitte yaw 0,33: +0,831 / +0,054 / +0,092.
    Nachlauf yaw 0,70–0,81: +0,584…+0,646 / +0,080…+0,121 / +0,226…+0,263.
    Richtungswechsel yaw −0,27: +0,860 / +0,195 / −0,025. Gemischte Achse (Zug vertikal):
    starr +0,816. Bester Bildfit = Knoten-Drehung (Zug +0,327 = dyaw; Nachlauf 1 +0,698 = 0,698;
    Richtungswechsel −0,266 = −0,266; Nachlauf 2/3 und yaw 0,45/0,90 weichen ≤ 0,06 rad ab,
    weil Knoten-Dump und Aufnahme nicht im selben Frame liegen).
  - Viertel-Drehungen (yaw 90/180/270/360°): `Orientation`-yaw 1,571 / 3,142 / 4,712 / 6,283,
    Basis-Delta je Vierteldrehung 1,571 rad (360°: 0,000 rad, gleiche Basis wie am Start);
    Sichtprobe/Basis-Dump statt Bildfit, weil das weltfeste Licht die Schattierung bei großen
    Winkeln ändert.
  - Route: 19/19 vorhergesagte sichtbare Wegpunkte im roten Routenbild getroffen (412 rote
    Pixel); 3 von 24 Rückseiten-Wegpunkten mit leichtem Leck innerhalb der Toleranz.
  - Hover: 3/3 richtig (`echo_base`, `whiteout_canyon`, `frozen_lake`). Auswahl mit Karte und
    Verbindungslinie, Drehung mit offener Karte, Rückseiten-Auswahl (`shattered_ridge`,
    `on_back=false`, `karte_occluded=false`), Platzhalter 02/03 (Blase sichtbar, 0 Marker,
    Drehung 1,048 rad, Blase unverändert), Rückkehr zu Hoth (3 sichtbare Marker) ohne Fehler.
- **Hoth-Helligkeit (Scheibe, Radius 270 px um (851, 467), 1920×1080, Ruhe):**

  | Stand | Mittelwert Luma | Pixel > 0,96 (R,G,B) | Kontrast |
  |---|---|---|---|
  | Vorher (Innenansicht) | 0,736 | 1,0 % | 0,0273 |
  | Nachher ohne Korrektur | 0,913 | 34,6 % | 0,0232 |
  | Nachher mit Exposure 0,78 | 0,875 | 11,5 % | 0,0258 |

  Kontrast = mittlere Luma-Differenz zu den Nachbarn +3 px rechts und +3 px unten.
- **Sichtprüfung:** `docs/screenshots/planet_marker_fix_1920x1080/` (Vorher: `vorher_01…05`,
  Nachher: `nachher_01…11`): Ruhe, Auswahl mit Karte, Drehung mit Karte, Rückseiten-Auswahl,
  Platzhalter 02/03, Rückkehr, 3D-Aufnahme yaw 90°. Marker sitzen in allen Bildern auf der
  sichtbaren Oberfläche; Blase und Ringe sind unverändert.
- **Tests (`tests/test_galaxy_selection.gd`):** neuer Test
  `test_surface_front_faces_outward_and_rotates_with_markers_and_route` mit Helfer
  `_surface_front_counts`: für alle drei Planeten zeigt jedes Oberflächen-Dreieck mit der
  Frontnormale nach außen, ebenso die Vertex-Normalen; Wolkenhülle außen-orientiert; Oberfläche,
  Markergruppe und Route hängen an `Orientation`, Blase und Atmosphäre nicht; nach Drehung
  (0,62 / 0,18 rad) ist die Oberflächenrotation gleich `Orientation` gleich
  `PlanetRotationController.basis()`, alle 6 Marker und ein Routen-Wegpunkt bleiben im
  Rotationsraum an derselben Stelle. Suite `test_galaxy_selection`: 19/19 grün.
- **Headless-Smoke (`run_qa.ps1 -Scenario smoke`, 1920×1080):** `QA_DONE failures=0`, Exit 0.
- **Vollständige Regression:** siehe `PROJECT_STATUS.md` Abschnitt 0s.

### 19.4 Hinweise

- Hoth sieht jetzt heller aus als vor dem Fix (Tageslicht auf der Vorderseite, Mittelwert 0,875
  statt 0,736). Das ist die Folge der korrekten Außenseite, keine Designänderung; die
  Exposure-Korrektur 0,78 hält das Ausbrennen klein. Wer den alten dunkleren Ton will, ändert
  nur den Wert in `_apply_palette_to_materials()`.
- Die Sichtprobe- und Synchronisations-Skripte (`qa_rigidprobe.gd`, `qa_markersync.gd`) und die
  Hilfsskripte `eb_*.gd` waren temporär und wurden nach dem Lauf entfernt. Die Bilder liegen in
  `docs/screenshots/planet_marker_fix_1920x1080/`.
