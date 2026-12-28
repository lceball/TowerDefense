# Planetenrotation, holografischer Missionsweg und Hoth-Levelüberarbeitung

Stand: 27.12.2026. Leitdokument für die Runde „Planet Rotation Fix + Holographic Mission
Route + Complete Six-Level Path and Environment Overhaul“. Alle Änderungen liegen uncommittet
im Arbeitsbaum (Basis `5c49bb9`); es gab keinen Commit und keinen Push.

## 1. Überblick

- **Rotation:** Die Planetenauswahl dreht alle drei Planeten (Hoth und die zwei Platzhalter)
  mit einer kameraausgerichteten Quaternionen-Akkumulation um den Kugelmittelpunkt. Horizontales
  Ziehen dreht immer um die Bild-Hochachse, vertikales Ziehen immer um die Bild-Rechtsachse, ohne
  Kippanschlag, Achsensprünge oder Rollen. Klick und Ziehen sind über 5 px getrennt.
- **Holografischer Missionsweg:** Die sechs Hoth-Marker liegen auf der Vorder- und Rückseite und
  sind durch fünf kreuzungsfreie Großkreisbögen verbunden, die als leuchtendes Holo-Band mit
  Energieimpulsen mit der Kugel rotieren und von ihr verdeckt werden.
- **Sechs Hoth-Level:** Alle 14 Gegnerrouten haben neue, weichere und je Route eigene Verläufe.
  Start- und Zielbereiche sind thematisch verschieden und als geschlossene Tunnel-/Hallenhüllen
  bzw. rückseitig geschlossene Zielanlagen ausgeführt.
- **Level-1-Höhle:** Die einseitigen Quads am Gletschertor sind durch eine vollständig
  geschlossene Innen- und Außengeometrie mit Beleuchtung ersetzt. Kein Durchblick von hinten.
- **Kreismarkierungen:** Die alten `AlertRing*`-Kreise auf den Wegen wurden durch straßen-
  integrierte Bedrohungsindikatoren (gestrichelte Leuchtkanten und Doppel-Chevrons) ersetzt;
  die Bedrohungs-API blieb unverändert.
- **Unverändert:** drei Planeten (nur Hoth spielbar), sechs Level, Freischaltungen, Fortschritt,
  sechs Gegnertypen, vier Einheiten, Skill Trees, Fähigkeiten, Synergien, zehn Wellen,
  Schwierigkeitskurve, Economy, Schaden, HUD-Aufbau, `Path3D`/`Curve3D`/`PathFollow3D`,
  `NodePool`, `WaveManager`.

## 2. Planetenrotation

### 2.1 Ursachen der alten Probleme

Die vorige Steuerung akkumulierte zwei feste Weltachsen (`Q = Qy(yaw)·Qx(pitch)·Basis`) mit
einem harten Pitch-Anschlag bei ±1,12 rad. Nach einer starken Vertikal-Drehung traf horizontales
Ziehen die Kugel nicht mehr entlang der Bild-Hochachse; das wirkte wie ein Achsenwechsel bzw.
Kippen. Der Anschlag bremste die Pitch-Komponente der Trägheit abrupt. Zusätzlich blockierte ein
Druck auf einen Marker den Drag-Start vollständig, sodass ein über den Marker begonnener Zug
nicht drehte.

### 2.2 Neue Mathematik (`scripts/ui/planet_rotation_controller.gd`)

Die Nutzerdrehung `D` ist ein Quaternion im **Kameraraum** (rechts = +X, oben = +Y, zum
Betrachter = +Z). Jede Mausbewegung wird linksmultipliziert:

```
Schritt        = Q(UP, dx·YAW_PER_PIXEL) · Q(RIGHT, dy·PITCH_PER_PIXEL)
D_neu          = normalize(Schritt · D_alt)
Weltdrehung    = V · D_neu · V⁻¹            (V = orthonormierte Kamera-Basis)
Planetenbasis  = normalize(Weltdrehung · Basis_Ruhelage)
```

- Die Kamera-Basis `V` wird jedes Frame über `set_view_basis()` aktuell gehalten; die
  akkumulierte Drehung bleibt erhalten und wird neu gerahmt.
- `yaw` und `pitch` dienen nur noch der Anzeige/Tests und werden aus `V⁻¹·D·V` zerlegt.
- Es gibt keinen Pitch-Clamp mehr; ein voller vertikaler Durchlauf ist möglich, die Kugel bleibt
  um ihren Mittelpunkt (`Orientation.basis`, Position unverändert) stabil. Kein Gimbal-Lock,
  kein Rollen um die Blickachse.
- Alle drei Planeten nutzen denselben Controller mit ihrer jeweiligen Ruhelage.

### 2.3 Parameter

| Konstante | Wert | Bedeutung |
|---|---|---|
| `YAW_PER_PIXEL` | 0,0072 rad/px | horizontal, um die Bild-Hochachse |
| `PITCH_PER_PIXEL` | 0,0052 rad/px | vertikal, um die Bild-Rechtsachse |
| `MAX_ANGULAR_SPEED` | 3,4 rad/s | Begrenzung der Trägheitsgeschwindigkeit |
| `INERTIA_SCALE` | 0,36 | Anteil der letzten Ziehgeschwindigkeit |
| `INERTIA_DECAY` | 3,4 /s | exponentielles Abklingen |
| `INERTIA_STOP` | 0,032 rad/s | Ruheschwelle, danach exakt null |

Die Trägheit ist eine Winkelgeschwindigkeit im Kameraraum (`release_with_velocity`, `advance`).
Sie beschleunigt nie. Typischer Zug (~3 rad/s): Nachlauf ≈ 18°, Stillstand nach ≈ 0,75 s.
Maximaler Flick (3,4 rad/s): Nachlauf ≈ 57°, Stillstand nach ≈ 1,37 s. Bei reduzierter Bewegung
ist die Trägheit aus.

### 2.4 Klick, Ziehen, Marker und Fokus (`scripts/ui/galaxy_selection.gd`)

- `DRAG_THRESHOLD = 5 px`. Ein Druck auf freie Planetenfläche oder auf einen Marker startet einen
  gemeinsamen Kandidaten. Ab 5 px wird er zum Drag: der gemerkte Marker-Klick wird verworfen, die
  Trägheit sofort auf null gesetzt (`velocity = Vector2.ZERO`) und der Planet gedreht. Ein Drag
  wählt nie einen Marker und startet nie ein Level.
- Loslassen ohne Drag löst nur bei < 5 px den Marker-Klick (bzw. Fläche/Flanken-Klick) aus.
  Stand der Zeiger vor dem Loslassen > 110 ms still, gibt es keinen Nachlauf.
- Marker auf der Rückseite (`fade < 0.32`) sind nicht anklickbar; Hover, Tooltip und der
  Rückseitenhinweis bleiben funktionsfähig. UI-Platten schlucken Eingaben.
- Der Fokus-Knopf dreht den gewählten Marker per kürzestem Quaternionenbogen zur Kamera
  (`_focus_rotation_target`, Slerp-Tween).
- **Greif-Faktor (`_drag_radians_per_pixel`):** Die Pixelbewegung wird nicht mit festen
  Rad/px umgerechnet, sondern mit `gain = 1,03·(1 − R/(1,03·f))/R` (`R` = sichtbarer
  Planetenradius `_planet_screen_radius()`, `f` = Bildbrennweite in logischen Pixeln). Damit
  folgt ein Punkt vorne in der Planetenmitte (Perspektive eingerechnet) dem Zeiger 1:1:
  Übersicht ≈ 0,0089 rad/px, Zoom ≈ 0,0044 rad/px; Yaw und Pitch nutzen denselben Faktor.
  `YAW_PER_PIXEL`/`PITCH_PER_PIXEL` gelten weiter für `apply_drag_pixels()`.
- **Projektionsringe:** `OrbitRingA`, `OrbitRingB`, `ActivateRing` sind ein kamera-zugewandter
  Halo um die Planetenscheibe (Kreis in der Bildebene, außerhalb der Kugel). Sie hängen nicht
  an der Planetendrehung, drehen nicht eigenständig und überstreichen nie die Oberfläche
  (Nachtrag §14). Oberfläche, Marker und Weg liegen dagegen auf `Orientation` und rotieren
  starr mit; Wolken sind ein statisches Muster im Planetenraum.
- Die zwei Platzhalter drehen sich mit identischer Mathematik; ein Wechsel setzt die Ausrichtung
  von Hoth über die bestehende Reset-Logik zurück.

## 3. Hoth-Marker

Koordinaten: Länge 0° = +Z, Breite positiv = +Y (`GalaxyPlanetData.direction_from_angles`).
Die sechs Level-IDs und ihre Kampagnenreihenfolge bleiben unverändert.

| Nr. | Level-ID | Name | Länge | Breite | Seite | Abstand zum nächsten Routenmarker |
|---:|---|---|---:|---:|---|---:|
| 1 | `echo_base` | Echo Base Perimeter | −32° | +20° | vorn | 45,1° |
| 2 | `whiteout_canyon` | Whiteout Canyon | +16° | +38° | vorn | 52,9° |
| 3 | `frozen_lake` | Frozen Lake Crossing | +26° | −14° | vorn | 122,2° |
| 4 | `abandoned_iceworks` | Abandoned Iceworks | +146° | +16° | hinten | 43,6° |
| 5 | `shattered_ridge` | Shattered Ridge | +176° | −16° | hinten | 51,8° |
| 6 | `glacier_fortress` | Glacier Fortress | −140° | +12° | hinten | 102,3° (Lücke, kein Ringschluss) |

- Drei Marker liegen auf der Vorderseite, drei auf der Rückseite; der Spieler muss den Planeten
  drehen, um die hinteren zu erreichen. Kein Marker liegt in Polnähe (max. |Breite| 38°), der
  minimale Paarabstand beträgt 43,6° (Testgrenze > 8° zu nicht beteiligten Markern).
- Die Marker sitzen wie bisher als Kinder von `Orientation` auf `surface_radius_for_dir + 0,005`
  und rotieren mit der Kugel. Nur frontseitige Marker sind sichtbar und anklickbar.
  (Nachtrag 27.12.2026: `frozen_lake` von +32°/−22° auf +26°/−14° verschoben, damit der Marker
  in Ruhe sicher auf der Scheibe liegt; siehe `docs/Holographic_Galaxy_Selection.md` §17.)

## 4. Holografischer Kampagnenweg

### 4.1 Aufbau (`scripts/ui/planet_mission_route.gd`, `shaders/galaxy_route.gdshader`)

- Fünf Segmente in Kampagnenreihenfolge:
  0 Echo Base → Whiteout Canyon, 1 Whiteout → Frozen Lake, 2 Frozen Lake → Abandoned Iceworks,
  3 Iceworks → Shattered Ridge, 4 Shattered Ridge → Glacier Fortress. Kein Ringschluss.
- Jedes Segment ist ein per `Vector3.slerp` interpolierter Großkreisbogen (26 Stützpunkte) auf
  der Einheitskugel. Jeder Stützpunkt nutzt denselben Reliefradius wie die Marker
  (`surface_radius_for_dir`) plus `ROUTE_LIFT = 0,020`; die halbe Bandbreite beträgt
  `HALF_WIDTH = 0,019`. Dadurch liegt das Band auf der Oberfläche, ohne Z-Fighting.
- `MissionRoute` ist Kind von `Orientation` (Kinder `RouteSegments/Segment_i_von_nach`), rotiert
  also mit der Kugel. Jedes Segment trägt Metadaten `from_level`, `to_level`, `segment_index`.
- Darstellung: additives Material mit normalem Alpha-Blending, Tiefentest aktiv, kein
  Tiefenschreiben. Weiche Bandkanten, helle Kernlinie, laufende Energieimpulse und Dash-Marker
  entlang der UV-Längsachse (fließende Richtung vom Start zum Ziel), Phasenversatz je Segment.
- Zustände: abgeschlossen grün `(0,22; 1,0; 0,62)` Energie 1,0; nächster aktiver Abschnitt
  orange `(1,0; 0,58; 0,14)` Energie 0,92; gesperrt hellblau `(0,62; 0,78; 1,0)` Energie 0,72.
  `refresh_progress()` aktualisiert die Segmente zusammen mit den Markern.
- Rückseitige Segmente werden vom Tiefentest der Kugel verdeckt; die Route ist klar von den
  runden Missionsmarkern unterscheidbar.

### 4.2 Nachweis der Kreuzungsfreiheit

`GalaxyPlanetData.arc_intersection()` schneidet die Ebenen zweier Großkreise (Normalen
`a1×a2`, `b1×b2`), prüft beide Schnittpunkte der Schnittgeraden und akzeptiert nur Punkte, die
per Winkelprobe (`angle(a,p)+angle(p,b) ≈ angle(a,b)`) auf beiden kürzeren Bögen liegen.
`route_crossings("hoth")` prüft alle nicht benachbarten Segmentpaare (5 Segmente → Paare
(0,2), (0,3), (1,3), (1,4), (2,4)). Alle fünf Segmente sind kürzer als 180° und die Endpunkte
folgen in Längenreihenfolge (−32° → 16° → 32° → 146° → 176° → −140° ≡ 220°); die Bögen
überstreichen nacheinander die Längenbänder, ohne sich zu schneiden oder andere Marker zu
treffen. `route_crossings("hoth")` liefert eine leere Liste; `tests/test_galaxy_selection.gd`
prüft zusätzlich Großkreisbögen, 5 Segmente in `CampaignData`-Reihenfolge und > 8° Abstand zu
allen nicht beteiligten Markern.

## 5. Gegnerstrecken aller sechs Level

Alle 14 Routen in `scripts/core/hoth_levels.gd` wurden von dichten Spline-Punktfolgen auf
organische, individuell geformte Kontrollpunkte umgestellt. Die Routen bleiben vollständig in
`Path3D.curve` (`Curve3D`) gespeichert; `PathFollow3D`-Gegner, Spawn- und Pool-Logik sind
unverändert. Die gerundeten Ecken entstehen weiter über `HothGeometry.round_polyline()`.
In Level 2–6 münden die Routen nicht mehr in einen gemeinsamen Merge, sondern enden jeweils an
einem eigenen Zielportal an der Basis. Jede Route hat weiterhin einen eigenen Straßenstil
(14 weltweit einzigartige Stile), eigene Start-/Endtypen und eigene Wellenzuordnung.

| Level | Route | Kurvenlänge ca. | Stützpunkte | Start | Ende |
|---|---|---:|---:|---|---|
| 1 Echo Base | `main` Hauptweg | 47,6 m | 14 | `glacier_gate` (dunkle Eishöhle) | `hangar_gate` (Echo Base) |
| 2 Whiteout Canyon | `main` Canyon-Hauptroute | 37,7 m | 12 | `canyon_tunnel` (Felsspalte) | `canyon_bunker` (Canyon-Außenposten) |
| 2 | `north` Nordplateau-Pfad | 34,7 m | 11 | `ice_crevice` (Eisspalte) | `north_service_hatch` (Energieanlage) |
| 3 Frozen Lake | `main` Nordsee-Route | 37,1 m | 11 | `ice_arch` (aufgebrochener Eiszugang) | `lake_base_gate` (Uferstation) |
| 3 | `north` Südufer-Route | 32,6 m | 10 | `lake_station_gate` (Uferbereich) | `south_outpost_gate` (Außenposten) |
| 4 Abandoned Iceworks | `main` Haupteingang | 32,2 m | 10 | `factory_gate` (Industriehalle) | `factory_main_gate` (Energieanlage) |
| 4 | `north` Nordzufahrt | 34,8 m | 11 | `service_tunnel` (Versorgungsschacht) | `loading_dock` (Generator) |
| 4 | `south` Südlicher Containerweg | 33,2 m | 11 | `container_gate` (Containerhalle) | `cargo_shutter` (Verteilerebene) |
| 5 Shattered Ridge | `main` Breiter Gebirgspass | 33,9 m | 11 | `ridge_pass_arch` (offener Pass) | `ridge_base_gate` (militärischer Höhenstützpunkt) |
| 5 | `north` Gewundener Nordgrat | 35,5 m | 12 | `ice_cave` (Höhleneingang) | `ridge_north_door` (Stützpunkt-Nordtor) |
| 5 | `south` Schmaler Südgrat | 32,5 m | 11 | `rock_tunnel` (vereiste Schlucht) | `ridge_south_sally` (Stützpunkt-Südausfall) |
| 6 Glacier Fortress | `main` Festungs-Hauptkorridor | 32,3 m | 11 | `fortress_gate` (Festungstor) | `fortress_blast_gate` (Reaktorkomplex) |
| 6 | `north` Gletscherpass | 35,5 m | 12 | `glacier_cave` (Gletschertunnel) | `glacier_sally` (Festungsnebenausgang) |
| 6 | `south` Südlicher Zugangsweg | 32,2 m | 10 | `snow_trench` (verschneiter Zugang) | `basin_sally` (Reaktorkomplex-Süd) |

Weitere Anpassungen:

- **Level 5 Hauptpass:** Der frühere gerade Abschnitt wich einer weichen Schwingung über
  `(-9,8,-1,0) → (-5,6,-1,0) → (-2,8,1,8) → (0,6,2,0) → (3,2,-0,2)`.
- **Level 6 Nordpass:** Wegpunkt bei `(-5,8,-6,6)` lag in einer Bau-Sperrfläche und wurde nach
  `(-5,8,-9,0)` verlegt; das Segment umläuft die Sperrfläche jetzt südlich.
- **Level 6 Südweg:** auf zehn Stützpunkte gestrafft, damit alle sechs Level unterschiedliche
  Routenlayouts besitzen (`test_hoth_campaign`).
- **Ereigniszonen:** Die Eisflächen-Zentren in `hoth_levels.gd` wurden auf die neuen Wege
  gesetzt: Level 1 `(-0,5,-7,2)` (Vorfeld · Mittelkurve, bisher `(-7,0)`) und `(7,6;6,0)`
  (Vorfeld · Südschleife, bisher `(2;9,5)`), Level 5 `(-7,7;-1,0)` (Hauptpass · Windecke),
  Level 6 `(-0,8;8,8)` (Südlicher Zugang · Schneebecken); unverändert blieben L3 (3), L4 (1),
  L5 Nord/Süd und L6 Nord. Die angepassten Zonen liegen jetzt innerhalb von 1,6 m zur
  jeweiligen Route (vorher bis 4,4 m daneben); Radius, Slow-Faktor und Ereigniswerte blieben
  gleich.
- **Balancing:** Gegnerzahlen, Wellen, LP-/Tempo-Multiplikatoren, Kosten, Schaden und Leben
  blieben unverändert. Kurvenlängen aller Routen liegen weiter zwischen ca. 32 und 48 m; die
  Tests prüfen > 32 m und > 2 m Längenunterschied zwischen mindestens zwei Routen je Level.

## 6. Start- und Endgeometrie (`scripts/world/route_terminals.gd`)

- **Startportale:** Jedes Startportal erhielt `_tunnel_shell()`: eine geschlossene Hülle um das
  Portal mit dunkler Innenauskleidung, Seitenwänden, Decke, Boden, Rückwand, Außenmasse
  (Felsblöcke mit Schneekappen bei `rock`, Stahl-/Betonhalle mit Dach, Rohren, Lüftung und
  Schnee bei `tech`, Festungsmasse bei `fortress`) und einem dezenten Innenstreifen. Auf
  Leuchten oder Leuchtkugeln am Mündungsrand wird verzichtet (siehe §12). Die lichte Öffnung
  ist exakt `half + 0,42` breit (Standard `0,86 + 0,42 = 1,28 m` halb, also 2,56 m) und
  4,6 m tief. Der größte Gegner (AT-AT, Radius `GameData.px(30) = 0,75 m`) passt
  mit > 0,35 m Luft je Seite hindurch; die QA prüft `max_radius + 0,15 ≤ 1,28`.
- **Zielportale:** `_build_end_enclosure()` schließt hinter der Tür bzw. dem Rolltor mit
  Fels-/Metallseitenwänden, Dach, Rückwand und Schnee ab; die Zielanlage ist von hinten und
  oben geschlossen. Die themenspezifischen Zielportale bleiben optisch verschieden; seit dem
  Nachtrag §12 hat jede Route in Level 2–6 ein eigenes Start- und ein eigenes Endbauwerk.
- **Pfadkopplung:** Start- und Endportale stehen exakt auf dem ersten bzw. letzten Wegpunkt,
  ausgerichtet an der ersten/letzten Fahrtrichtung. Spawnpunkte liegen im dunklen Tunnelmund
  bzw. unmittelbar davor; Ziele liegen an der Tür. `Path3D`-Kurve, `PathFollow3D`, Spawn,
  Bedrohungsindikatoren und Straßenanschlüsse (`RouteRoadBuilder.styled_points`) nutzen
  dieselben Wegpunkte. Die QA prüft Kurvenstart/-ende gegen ersten/letzten Wegpunkt,
  Spawnposition und Gegnerposition auf der Kurve.

## 7. Level-1-Höhle (Gletschertor)

- **Ursache:** Die alte Höhle bestand aus einseitigen Quads ohne Rückseiten und ohne
  Innenwände; aus Richtung Echo Base bzw. von oben fehlten Flächen, sodass man durch die
  Geometrie hindurchsah.
- **Reparatur (`scripts/world/hoth_world.gd`, `_build_glacier_gate`):**
  - `CaveShellInner`: geschlossene Innenauskleidung aus dicken Felsboxen (linke/rechte Wand,
    Decke, Boden, Rückwand), dunkles eigenes Höhlenmaterial, das echte Beleuchtung empfängt.
  - `CaveMountain`: geschlossene Außenmasse aus 17 großen Felsblöcken (Dach, Flanken,
    rückwärtiger Berg, Gipfel) plus 16 Schneekappen; schließt die Passage von hinten, oben und
    den Seiten vollständig ab.
  - `CaveLightStrips` (sechs Leuchtleisten an den Innenwänden) und zwei `OmniLight3D`
    (`CaveLight0`, `CaveLight1`) für räumliche Tiefe.
  - Der Spawnpunkt liegt bei `x ≈ −17,2` innerhalb der Passage; die Straße führt sichtbar aus
    der dunklen Öffnung auf das verschneite Vorfeld.
- **Prüfung:** `tools/qa/qa_levels.gd` fotografiert die Höhle von vorne, hinten (Frontal- und
  Schrägansicht), linke/rechte Flanke, Draufsicht, als Innenansicht mit Blick in die Passage
  sowie als echte Innenansicht aus der Passage zum Ausgang. Alle acht Ansichten wurden bei
  1920×1080 gesichtet; von keiner Seite ist ein Durchblick möglich, Wände/Decke/Boden sind
  geschlossen, Ausgang und Echo Base bleiben aus dem Inneren sichtbar.

## 8. Kreismarkierungen auf den Gegnerstrecken

- **Herkunft/Zweck:** `RouteVisuals` erzeugte für gefährdete Routen (`set_alert`) eine Kette
  gleichmäßiger, flacher additiver Scheiben mit den Namen `AlertRing0…n`. Sie waren keine
  Pfad- oder Debugpunkte, sondern die Bedrohungsanzeige der Wellenvorschau; die Anzahl entsprach
  der Gegnerzahl der Welle je Route (`get_alert_count`, `is_alert_visible`).
- **Ersatz:** Keine `AlertRing*`-Knoten mehr. Stattdessen baut `_add_threat_indicators()` je
  Route einen `ThreatIndicators`-Knoten mit `ThreatEdges` (gestrichelte Leuchtkanten an beiden
  Fahrbahnrändern, `half + 0,10`) und `ThreatChevrons` (seit §12 fünf flächige Doppel-Chevrons
  in Fahrtrichtung, `CHEVRON_FRACTIONS = [0,12, 0,31, 0,50, 0,69, 0,88]`, feine Randbänder
  mit `EDGE_WIDTH = 0,060`, `EDGE_GAP = 0,56`) auf. Das Material pulsiert zeitversetzt je
  Route, Farbe und Deckkraft folgen weiterhin der Bedrohungsstufe (`niedrig` 0,38, `mittel`
  0,60, `hoch` 0,82).
- **API erhalten:** `set_alert(route_id, count)`, `is_alert_visible`, `get_alert_count`,
  `clear_alerts`, `HothWorld.set_route_alert(s)`, `clear_route_alerts`. Im Ruhezustand bleibt
  der Indikator unsichtbar. Die übrige Fahrbahnoptik (Schneespur, Eiskanten, Reifenspuren,
  Kompressionsstreifen) bleibt unverändert.

## 9. Tests und Qualitätssicherung

### 9.1 Automatische Tests

- **Betroffene Module zuerst:** `test_galaxy_selection` (17), `test_campaign_screen` (10),
  `test_hoth_campaign` (12), `test_routes_system` (8), `test_hoth_world` (12),
  `test_dynamic_events` (9), `test_phase2_integration` (4), `test_campaign_architecture` (6),
  `test_game_data` (12) – fokussierte Läufe alle grün.
- **Angepasste Erwartungen:** `test_galaxy_selection` und `test_campaign_screen` prüfen die neue
  Rotation (kameraausgerichtete Achsen, Trägheit, Fokus per Quaternion), 3 vorn / 3 hinten und
  5 Wegsegmente mit 0 Kreuzungen. `test_hoth_campaign` wählt für die Info-Karte eine gesperrte
  Mission auf der Vorderseite (`frozen_lake`), da `glacier_fortress` jetzt hinten liegt und
  erst nach Drehung anklickbar ist. `test_phase2_integration` und `test_dynamic_events` nutzen
  die neue Eiszonenposition in Level 1 (`(-0,5,-7,2)` bzw. `(7,6;6,0)`). `test_hoth_world`
  toleriert die weicheren Kurven bei Rundungs- und Beleuchtungsprüfungen.
- **An die neue L1-Route angepasste Testkoordinaten** (die Tests lagen auf dem alten
  Zickzack-Hauptweg; Schaden, Reichweiten und Synergieregeln sind unverändert, nur die
  Testpunkte wurden auf das neue gerade Weststück `z = −8,2`, `x = −17,2…−12,4` bzw. freie
  Flächen daneben gesetzt): `test_combat_system` (Explosionszentrum `(−15|−8,2)` statt
  `(1,5|−3,5)`), `test_placement_preview` (`ROAD_POINT (−0,2|−7,2)`), `test_game_scene`
  (`_nearest_free_to_spawn (−15|−4,6)`), `test_graphics_and_settings_overhaul` (Turm bei
  `(−15|−4,6)`), `test_skill_trees` (`TOWER_POINT (−14,2|−5,6)`, `PATH_Z = −8,2`, weit
  entfernter Gegner über `_spawn_far`), `test_synergies` (`PE (−2|5,8)` statt `(2|4,5)`),
  `test_tower_models` (Wurf-Testgegner bei Bogenlänge 6,8 statt 10,5). Fokussierte Suite:
  `test_combat_system, test_game_scene, test_graphics_and_settings_overhaul,
  test_placement_preview, test_skill_trees, test_synergies, test_tower_models` → 110 Tests
  grün, danach `test_placement_preview, test_skill_trees` → 18/18 grün.
- **Vollständige Regression (`tools/dev/full_test.ps1`):** **50 Suiten, 507/507 Tests
  bestanden, 0 Fehler**, 525 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende
  ObjectDB-Leakwarnung beim Beenden (1 Instanz, wie in früheren Läufen). Import/Syntaxprüfung
  nach dem Entfernen des ungenutzten `_spline`-Helfers: Exit 0, keine Fehler. Log: `PROJECT_STATUS.md`
  Abschnitt 0h.

### 9.2 Fenster-QA 1920×1080

Alle Aufnahmen wurden mit `tools/qa/run_qa.ps1` im echten Fenster bei 1920×1080 erzeugt und
gesichtet.

- **Planetenauswahl (`-Scenario campaign`, `tools/qa/qa_campaign.gd`):** **180 Checks ok,
  0 Fehler, 35 Screenshots**. Neu geprüft: 3 vorn / 3 hinten (anfangs und nach Halbdrehung),
  5 Wegsegmente an der Orientation, Kampagnenreihenfolge, Segmentzustände (gesperrt → aktiv →
  abgeschlossen), Oberflächenabstand der Route, Drag ab Marker dreht ohne Auswahl/Start, volle
  Rotationsfälle inklusive Trägheit/Stillstand, Fokus per Quaternion, Platzhalterrotation,
  Wechsel und Rückkehr mit erhaltenem Wegfortschritt. Performance im QA-Lauf: Übersicht
  110 fps / 9,09 ms (p95 9,21 ms, 229 Draw Calls, 80 689 Primitive); Hoth-Fokus 110 fps /
  9,09 ms (p95 9,38 ms, 262 Draw Calls, 85 390 Primitive); Karte + Linie 82,7 fps / 12,09 ms
  (p95 17,92 ms, 349 Draw Calls, 91 096 Primitive).
- **Alle sechs Level (`-Scenario levels`, `tools/qa/qa_levels.gd`):** **465 Checks ok,
  0 Fehler, 97 Screenshots** (Übersicht, jede Route mit Start, Start-Rückseite und Ende,
  L1-Höhle in acht Ansichten, Gegner/Bedrohung, Angriff, Welle 1, Boss, Sieg, Niederlage,
  Neustart). Je Level geprüft: geschlossene Portale, keine `AlertRing`-Knoten,
  `ThreatIndicators` vorhanden, `Curve3D`-Start/-Ende = Wegpunkte, Spawnposition, Kurvenlänge,
  richtiger `Path3D`-Parent jedes Gegners, Position auf der Kurve, Bewegung ohne Hänger,
  Öffnungsbreite für AT-AT, alle sechs Gegnertypen je Route, Turmangriff, Tod, Durchbruch mit
  Lebensverlust, echte Welle 1 bis zum Abschluss, finale Welle 10 mit AT-AT-Boss und
  Boss-Leiste, Sieg-Overlay, Neustart (Wellen/Gegner/Türme zurückgesetzt) sowie Niederlage
  bei null Leben mit Niederlage-Overlay.
- **Sichtbefund und Behebung:** Zu helle/offene Höhle → Innenauskleidung, Bergmasse,
  Beleuchtung; alte Kreisreihen → Kanten/Chevrons; zu dünner/ausbleichender Holo-Weg →
  Alpha-Blending, kräftigere Farben, Breite 0,019; Marker zu nah am Rand → neue Längen/Breiten;
  Startportale zu uniform → Tunnelhüllen mit drei Baustilen.
- **Leistung:** Keine neuen permanenten Update-Schleifen; die Route nutzt fünf Mesh-Instanzen
  mit einem gemeinsamen Shader und statischen Materialien. Die Level-QA lief mit HUD und allen
  Gegnern ohne Fehler; die Planetenauswahl bleibt im QA-Lauf bei 110 fps in Übersicht und Fokus.

## 10. Dateien

| Datei | Änderung |
|---|---|
| `scripts/ui/planet_rotation_controller.gd` | kameraausgerichtete Quaternionen-Akkumulation, Trägheit, Achsen-API |
| `scripts/ui/galaxy_selection.gd` | Kamera-Basis-Sync, Pointer-/Drag-Ablauf, Marker-Drag, Quaternionen-Fokus |
| `scripts/ui/planet_projection.gd` | `set_view_basis`, `mission_route`, Routen-Refresh |
| `scripts/ui/planet_mission_route.gd` (neu) | fünf Holo-Segmente aus Slerp-Bögen, Zustände, Metadaten |
| `shaders/galaxy_route.gdshader` (neu) | Holo-Band mit Impulsen, Tiefentest, Alpha-Blending |
| `scripts/ui/galaxy_planet_data.gd` | neue Markerkoordinaten, `route_arc_points`, `arc_intersection`, `route_crossings` |
| `scripts/world/route_visuals.gd` | `ThreatIndicators`/`ThreatEdges`/`ThreatChevrons` statt `AlertRing*` |
| `scripts/world/route_terminals.gd` | `_tunnel_shell`, `_build_end_enclosure`, Öffnungsmaße |
| `scripts/world/hoth_world.gd` | L1-Höhle (`CaveShellInner`, `CaveMountain`, `CaveLightStrips`, Lichter) |
| `scripts/core/hoth_levels.gd` | alle 14 Routen, L6-Nordweg an Sperrfläche vorbei, L6-Südweg gestrafft, Ereigniszonen; ungenutzter `_spline`-Helfer entfernt |
| `tools/qa/qa_campaign.gd` | neue Rotation/Marker/Weg/Fortschrittsprüfungen und Screenshots |
| `tools/qa/qa_levels.gd` (neu) | Sechs-Level-QA inklusive Gameplay, Boss, Sieg, Niederlage, Neustart |
| `tools/qa/qa_base.gd` | `expect(condition, message)` ergänzt |
| `tests/test_galaxy_selection.gd`, `test_campaign_screen.gd`, `test_hoth_world.gd`, `test_hoth_campaign.gd`, `test_phase2_integration.gd`, `test_dynamic_events.gd` | Erwartungen an neue Rotation, Marker, Routen, Zonen |
| `tests/test_combat_system.gd`, `test_game_scene.gd`, `test_graphics_and_settings_overhaul.gd`, `test_placement_preview.gd`, `test_skill_trees.gd`, `test_synergies.gd`, `test_tower_models.gd` | Testkoordinaten auf die neue L1-Route verlegt (keine Gameplay-/Schadensänderung) |

## 11. Bekannte Einschränkungen

- Visuell geprüft wurde ausschließlich 1920×1080 im echten Fenster; andere Auflösungen und
  Seitenverhältnisse wurden nicht bewertet.
- Der Kampagnenweg ist eine offene Kette aus fünf Segmenten (kein Ringschluss); die Lücke
  zwischen Glacier Fortress und Echo Base ist bewusst frei.
- Die Level-QA nutzt für die exakten Höhlen-/Portalaufnahmen feste QA-Kameraposen (Fokus-
  begrenzung der Gameplay-Kamera kurz umgangen) und für Welle 1/Welle 10 den echten
  `WaveManager` mit vorgespultem Spawn-Zeitplan (`advance()`), um die Laufzeit zu begrenzen;
  Bewegung, Türme, Tod, Durchbruch, Sieg, Niederlage und Neustart laufen über die echten
  Spielpfade.
- Der Gletscherberg bleibt bewusst Low-Poly/blockig (Spielstil); die Rückseite ist geschlossen,
  aber keine organisch modellierte Felswand.
- Die Platzhalterplaneten besitzen weiterhin keine Level, Gegner oder Missionen; Hoth bleibt
  der einzige spielbare Planet.

## 12. Nachtrag 27.12.2026 – Levelspezifische Bauwerke, Basisanlagen, lebendigere Karten

### 12.1 Start- und Endbauwerke je Level (`scripts/world/route_terminals.gd`)

- **26 eigene Landmarken für Level 2–6** (13 Start-, 13 Endbauwerke) statt der bisherigen
  wiederverwendeten Stein-/Technik-Portale. Jede Route besitzt eine eigene `landmark_family`
  (`set_meta("landmark_family", ...)`), die weltweit eindeutig ist; die QA prüft alle 26.
- **Startbauwerke:** L2 `canyon_tunnel` (Felsspalte) / `ice_crevice` (Eisspalt); L3 `ice_arch`
  (Eisbogen) / `lake_station_gate` (Uferstation mit Steg); L4 `factory_gate` (Sägezahnhalle) /
  `service_tunnel` (Rohrportal) / `container_gate` (Containerstapel); L5 `ridge_pass_arch`
  (Felstor mit Bannern) / `ice_cave` (Eishöhle) / `rock_tunnel` (Stollenmundloch mit Lore);
  L6 `fortress_gate` (Turmfestungstor) / `glacier_cave` (Gletschervault) / `snow_trench`
  (Schützengraben).
- **Endbauwerke:** L2 `canyon_bunker` / `north_service_hatch` (Relaisstation mit Tank); L3
  `lake_base_gate` (Habitatkapsel mit Kuppel und Portholes) / `south_outpost_gate`
  (Wetterhütte); L4 `factory_main_gate` (Turbinenhalle) / `loading_dock` (Laderampe) /
  `cargo_shutter` (Container-Lagerhaus); L5 `ridge_base_gate` (Bergredoute) / `ridge_north_door`
  (Blockhaus) / `ridge_south_sally` (Felsschleuse); L6 `fortress_blast_gate` (Reaktortor) /
  `glacier_sally` / `basin_sally` (Schleusen).
- **Öffnungen:** Alle Startöffnungen bleiben mindestens 3,45 m hoch und `half + 0,42` breit
  (AT-AT-tauglich); Starte nutzen weiter `_tunnel_shell()` (geschlossene Rückseite), Enden
  `_door_panel()` + `_build_end_enclosure()`. Die alten Tabellen `ROCK_KINDS`/`TECH_KINDS`
  sind entfernt.
- **Echo Base nur noch Level 1:** `echo_base` bleibt als Knoten und für Spiel-/Testlogik
  erhalten, ist aber nur in Level 1 (`level_id == "echo_base"`) sichtbar. Level 2–6 erhalten
  eine eigene Basisanlage.

### 12.2 Eigene Basisanlagen (`scripts/world/level_base_sites.gd`, neu)

- `LevelBaseSites` sitzt an derselben `base_position` wie zuvor die Echo Base (Rotation
  `-PI/2`, lokale +Z-Richtung zeigt zur Fahrbahn), das Modell ist per `MODEL_SHIFT` 1,55 m
  nach hinten gerückt, damit die Endtore frei davor stehen. Fünf eigene Bauwerkstypen:
  - `whiteout_canyon`: Betonbunker im Fels mit Radar und Antenne.
  - `frozen_lake`: runde Habitatkapsel auf Stelzen mit Kuppel, Portholes, Sonnensegel und Windrad.
  - `abandoned_iceworks`: Turbinenhalle mit Sägezahndach, liegendem Kessel mit Kühlringen,
    zwei Kaminen und Transformatoren.
  - `shattered_ridge`: Steinbastion mit Zinnen, Radar, Antenne, Flagge und Felssockel.
  - `glacier_fortress`: Reaktortrommel mit glühenden Bändern, Strebepfeilern, Eiszapfen,
    Zinnen, Spitzturm und Blasttor.
- Pulsierende Glow-Materialien (`_glow_mats`) und drehende Radar-/Windrad-Rotoren (`_rotors`)
  werden in `_process` animiert; `BaseRotor*`-Knoten sind einzeln benannt.

### 12.3 Keine Laternen mehr an der Strecke

- Entfernt wurden: `RouteRoadBuilder._build_posts()`, `RouteEntryBeacon`/`RouteGoalBeacon` in
  `route_visuals.gd`, `GuidePosts`/`GuidePostLights` sowie `Beacons`/`EntryPosts` (inkl.
  `_make_beacon`, `_build_beacons`, `_build_entry_posts`, `_build_path_posts`, pulsierender
  Lichter) in `hoth_world.gd` und die `post_kind`/`post_color`/`post_spacing`-Daten in
  `route_style_data.gd`. `HothWorld.get_beacon_count()` bleibt als API und liefert `0`.
- Auch die neuen Portalbauwerke tragen keine Leuchtkugeln am Mündungsrand; Licht sitzt nur
  als schmale Akzent-/Warnleiste an Türen, Fenstern und Innenstreifen.

### 12.4 Fahrbahn und Pfeile

- **Markierungen:** `RouteRoadBuilder` legt alle Markierungen als flache Quads mit
  Vertexfarben auf die Fahrbahn (statt erhabener `chevron`-Kästen, `hazard`-Blöcken und
  gestrichelter Pfosten): `add_chevron()` zeichnet flächige V-Chevrons, `add_marking_quad()`
  ruhige Mittelstriche, Noppen, Reifenspuren; die Hazard-Mittelspur alterniert dezent.
  Markierungsabstände in `route_style_data.gd` angepasst (Chevrons 4,6–4,8 m, Hazard 0,61 m,
  Noppen 1,8 m, Spuren 1,3 m, Dash 2,6–3,0 m).
- **L1-Fahrbahn:** `_build_path_markings()` in `hoth_world.gd` nutzt dieselben flachen Quads.
- **Bedrohungspfeile:** `ThreatChevrons` bestehen aus fünf sauberen Doppel-Chevrons je Route
  (halbe Breite `min(0,54, half * 0,62)`), die Randlinien sind feinere Bänder.

### 12.5 Lebendigere Karten (`scripts/world/level_themes.gd`)

- `_build_atmosphere(level_def)` je Stil: Dampf-/Schneeschwaden (`AtmoPuff<n>`) steigen,
  wachsen und blenden weich ein/aus; Windräder/Radare (`AtmoRotor<n>`) drehen.
- Zusätzliche Kulissen: L1 Funkmaste, Frachtkapseln, Dünen; L2 Felsbögen, Eisfälle, Findlinge;
  L3 Eisschollen, Bojen, Windrad, Funkmast; L4 Laufkrane, Tanklager, Erz-Förderband,
  Kistenstapel, Container; L5 Bannerreihen, Cairns, Eisfälle, Windrad, Dünen; L6 Banner,
  Eisfälle, Felsbögen an der Nordmauer. Alle Elemente stehen abseits der Fahrbahn.

### 12.6 Tests, QA und Grenzen

- `tests/test_hoth_world.gd`: Laternen-Erwartungen durch Abwesenheitsprüfungen ersetzt
  (`GuidePosts`/`GuidePostLights`/`RoutePosts`/`RoutePostLights` fehlen, `get_beacon_count()
  == 0`, keine `Beacons`/`EntryPosts`, keine `RouteEntryBeacon`/`RouteGoalBeacon`);
  Materialprüfung über `RoadMarkings`.
- `tests/test_routes_system.gd`: neuer Test `test_level_specific_landmarks_and_base_sites`
  (Echo Base nur L1 sichtbar, `BaseSite` in L2–6 mit passendem `base_site_style` an der
  Basisposition, 26 eindeutige `landmark_family`-Werte, Markierungen und `ThreatChevrons`
  vorhanden, keine Laternenknoten).
- `tools/qa/qa_levels.gd`: neue Checks für `get_beacon_count() == 0`, eigene Basisanlage,
  Dampf-/Schneeschwaden (≥ 3 `AtmoPuff*`), Rotor (≥ 1 `AtmoRotor*`/`BaseRotor*`), fehlende
  Laternenknoten je Route und eindeutige Landmark-Familien je Level.
- **Fenster-QA 1920×1080 (`-Scenario levels`): 610 Checks ok, 0 Fehler, 97 Screenshots**,
  `exit=0`; alle Übersichten, Start-/Endansichten und Gameplay-Aufnahmen gesichtet. Befund:
  keine Laternen/Pfosten mehr an der Strecke, saubere flache Chevrons, eigenständige
  Bauwerke und Basisanlagen, lebendige Kulissen. Die Endtore liegen in L4–L6 wie zuvor dicht
  am Basishof (3,0–3,2 m Abstand); in der Spielkamera wirkt das als geschlossener Komplex.
- **Fokussierte Tests:** `test_hoth_world,test_routes_system,test_hoth_campaign` → 33/33 grün.
- **Vollständige Regression (`tools/dev/full_test.ps1`): 50 Suiten, 508/508 Tests bestanden,
  0 Fehler, 605 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende
  ObjectDB-Leakwarnung beim Beenden.** Details siehe `PROJECT_STATUS.md` Abschnitt 0i.
- Kein Git-Commit, kein Push; alle Änderungen liegen im Arbeitsbaum.

## 13. Nachtrag 27.12.2026 – Karussell-Drehung, starre Projektionsringe, aufgeräumtes UI

> Hinweis: Die Ring-Kopplung an die Planetenbasis aus diesem Abschnitt ist durch **§14**
> ersetzt (kamera-zugewandter Halo).

- **Ringe starr:** `PlanetProjection._process` dreht `OrbitRingA/B/ActivateRing` nicht mehr
  eigenständig (`rotate_y` entfernt); `_apply_rotation` setzt `_rings_root.transform =
  Transform3D(controller.basis(), Vector3.ZERO)`. Die Ringe laufen jetzt gleichsinnig mit
  Oberfläche, Markern und Weg — die zuvor entgegengesetzte Ringdrehung war die Ursache der
  Rückmeldung „Punkte drehen sich entgegengesetzt“.
- **Overlay-Sync:** `GalaxySelection._sync_overlays_now()` wird nach jedem Drag-Update und in
  jedem Tween-Schritt der Drehung aufgerufen.
- **Weg-Reveal:** `PlanetProjection.set_marker_reveal` koppelt `mission_route.set_route_reveal`
  an die Marker-Sichtbarkeit; in der Übersicht ist der Weg unsichtbar.
- **Karussell:** `PlanetCarousel` ordnet die drei Körper auf einem zyklischen Ring an
  (`_pose_for_slot`, `direction_to`, `last_direction`, `slot_of`); Wechsel drehen die Auswahl
  gerichtet nach links/rechts mit Umlauf hinter dem Zentrum und Wrap-around. Details:
  `docs/Holographic_Galaxy_Selection.md` §4 und §15.
- **Tests/QA:** `test_galaxy_selection` 18 Tests (neu:
  `test_planet_drag_keeps_markers_route_and_rings_rigid`), fokussiert 28/28 grün; Fenster-QA
  `-Scenario campaign`: 208 Checks ok, 0 Fehler, 37 Screenshots; vollständige Regression:
  50 Suiten, 509/509 Tests bestanden, 0 Fehler, 581 s, Exit 0. Details in `PROJECT_STATUS.md`
  Abschnitt 0j.

## 14. Nachtrag 27.12.2026 – Halo-Ringe, Greif-Faktor 1:1, statische Wolken

- **Ursache der „wandernden Punkte“:** Oberfläche, Marker und Weg sind starr auf `Orientation`.
  Die sichtbaren Punkte, die beim Drehen über die Planetenscheibe liefen, waren die gekippten
  Orbit-Ringe (14°/−20°, Radius 1,26–1,52 R): Ihre vorderen Bogen lagen vor der Kugel,
  kreuzten die Planetenfläche und wanderten beim Ziehen schräg über die Oberfläche.
- **Halo-Ringe (`planet_projection.gd`):** Ringe ohne Neigung, `_rings_root` direkt am Pivot;
  `set_view_basis` speichert die Kamera-Basis; `_apply_rotation` setzt
  `_rings_root.transform = Transform3D(_halo_world_basis(), 0)` (X = Bild-rechts, Y = von der
  Kamera weg, Z = Bild-hoch). Die Ringe bilden einen Kreis um die Planetenscheibe, immer
  außerhalb der Kugel, ohne Eigenlauf und ohne Kopplung an die Planetendrehung. Namen
  (`OrbitRings/OrbitRingA`, `OrbitRingB`, `ActivateRing`) bleiben erhalten.
- **Greif-Faktor (`galaxy_selection.gd`):** `_drag_radians_per_pixel()` ersetzt die festen
  Rad/px im Pointer-Drag (Details §2.4): Der gegriffene Punkt folgt dem Zeiger in Übersicht
  und Zoom 1:1 (vorher lief die Oberfläche im Zoom ~1,6× schneller als der Zeiger).
- **Wolken (`shaders/galaxy_clouds.gdshader`):** `swirl(d, 0.0)` statt `TIME` — das Muster ist
  statisch im Planetenraum und dreht starr mit.
- **Tests/QA:** `test_galaxy_selection` 18 Tests, neu
  `test_planet_drag_keeps_markers_route_rigid_and_rings_as_halo` (Halo kamera-zugewandt,
  außerhalb der Scheibe, unbewegt bei Drehung; Marker starr; Greif-Faktor 1:1), fokussiert
  28/28 grün. Fenster-QA `-Scenario campaign` (Lauf `eb_qa_campaign8`): 210 Checks ok,
  0 Fehler, 37 Screenshots, Exit 0; Performance 110 fps (231/265/351 Draw Calls).
  Vollständige Regression: 50 Suiten, 509/509 Tests bestanden, 0 Fehler, 596 s, Exit 0.
  Details in `PROJECT_STATUS.md` Abschnitt 0k
  und `docs/Holographic_Galaxy_Selection.md` §16.
