# LOW-POLY VISUAL OVERHAUL – Premium Stylized Low-Poly Sci-Fi

Stand: 28.12.2026. Gültig für das gesamte Spiel (Hauptmenü, Planetenauswahl, alle sechs
Hoth-Level, Gebäude, Figuren, Gegner, Props, Effekte und Materialien).
Verbindliche Regelbasis: `scripts/world/visual_style.gd` und `AGENTS.md`
(„Low-Poly-Art-Direction“).

## 1. Ziel und Ausgangslage

Ziel war ein einheitlicher, hochwertiger Low-Poly-Stil, bei dem die **Geometrie** den Stil
trägt – nicht nur die Materialfarbe. Die Bestandsaufnahme (Smoke-Screenshots 1920×1080 und
Code-Prüfung) zeigte diese Schwächen:

| Bereich | Schwäche zu Beginn der Runde |
| --- | --- |
| Echo Base / Umgebung | Große, detailarme Quader als Felsen und Bergketten; Basis- und Deko-Flächen mit `base_metal`/`concrete`-Platten- und Körnungsshadern. |
| Hauptmenü | Schiffe mit feiner Körnung und glatten Rumpfflächen; Hüllen wirkten neben den facettierten Planeten wie normale 3D-Modelle. |
| Hologramm-Projektor | Glatte `StandardMaterial3D`-Flächen und `BoxMesh`-Bausteine am Sockel; passte nicht zu den facettierten Planeten. |
| Level 2–6 | Canyon-Wände wie hochkantige Türme; frei schwebende Schneescheiben auf Felsspitzen; gesperrte Bauflächen als weiße „Tischplatten“; verrauschte Fahrbahnränder. |
| Schneeverwehungen | Standard-`PrismMesh` bzw. plattgedrückte Kugeln; wirkten als helle Platten im Vordergrund. |
| Materialien | Mehrere parallele Materialstile (alte Presets, Low-Poly-Figurenpresets, glatte Standardmaterialien). |
| Effekte | Explosions-Trümmer als glatte `BoxMesh`-Splitter. |

## 2. Verbindliche Stilregeln

`scripts/world/visual_style.gd` definiert jetzt zusätzlich:

- `ART_DIRECTION = "Premium Stylized Low-Poly Sci-Fi"`.
- `MATERIAL_TYPES`: 18 Materialtypen, jeder verweist auf ein zentrales `SurfaceLibrary`-Preset.
- `FLAT_SHADING_RULES`: Facettenverfahren je Gruppe (Terrain, Figuren, Gegner, Gebäude, Deko,
  Projektor, Planeten, Shader).
- `STYLE_RULES`: verbindliche Regeln für Figuren, Gegner, Gebäude, Landschaft, Deko, Hauptmenü,
  Hologramme und Materialien.
- Erweiterte `POLY_BUDGET`-Werte (siehe §8).

Kernregeln:

1. **Geometrie statt Textur:** Jede sichtbare Form besteht aus bewusst gesetzten Dreiecken mit
   flachen Per-Face-Normalen (`HothGeometry.add_tri`, `add_quad`, `add_tri_verts`).
2. **Keine Fototexturen, keine starken Normalmaps, kein übermäßiger Glanz.** `bump_height = 0`,
   Körnung (`micro_amount`) 0 bis 0,035, Rauheit 0,36–0,92, Metallic 0,04–0,25 (Holo-Metall
   seidig). Ausnahme bleiben additive Leuchtkörper und Shader-Strahlen.
3. **Vertex Colors und Facettentöne** tragen Farbflächen und Schattierung (`facet_tint`,
   `facet_edge`, `facet_chip`).
4. **Zentrale Materialbibliothek:** Neue Assets wählen nur Presets aus `SurfaceLibrary`.
5. **Planetenlogik unangetastet:** Rotation, Marker am inneren Planeten, `HoloShell`-Blase,
   Kampagnenweg und Verbindungslinie wurden in dieser Runde nicht logisch verändert.

## 3. Neue und überarbeitete Geometrie-Bausteine (`HothGeometry`)

| Baustein | Aufbau | Dreiecke | Verwendung |
| --- | --- | --- | --- |
| `add_chamfer_box_basis` | Quader mit abgeschrägten Kanten, flache Normalen | 44 | Basen, Deko, Tore, Türme, Projektor |
| `add_rock_chunk_basis` | unregelmäßiger Achtflächner mit verjüngter Oberseite, Flächenfarbtönung | 12 | Felsen, Felsriegel, Schneewehen-Sockel |
| `add_crag` | dreistufige, 6-seitige Felsspitze mit Versatz und Neigung | 30+ | Bergketten, Canyonwände, Klippen auf Sperrflächen |
| `build_snow_drift_mesh` | Dünenrücken aus 4 Querschnitten, spitze Enden, Vertexfarben (helle Nordflanke, blaue Südflanke) | 18 | `HothTerrain/SnowDrifts` (MultiMesh) |

Alle Bausteine schreiben Vertexfarben und flache Normalen. Der Test
`test_low_poly_geometry_helpers_create_faceted_parts` prüft Dreieckszahlen, flache Normalen und
nicht-entartete Facetten.

## 4. Figuren und Gegner

Die Figuren- und Gegnergeometrie wurde in der direkt vorangegangenen Character-Overhaul-Runde
als eigenständige Facettengeometrie aufgebaut (`tower_visual.gd`, `ahsoka_rig.gd`,
`anakin_rig.gd`, `enemy_models.gd`, `enemy_model_*.gd`, `EnemyGeo`). In dieser Runde wurde sie
vollständig in das gemeinsame Materialsystem übernommen und im 1920×1080-Fenster geprüft:

- **Ahsoka:** Montrals, Lekku, Wickelkleidung, Rüstungsteile, beide Lichtschwerter; Drehanimation
  und Bone-Weights unverändert. QA-Nahaufnahme: beide Klingen frei in den Händen, keine
  Überlappung mit dem Körper.
- **Anakin:** Facettenhaare, Robe, Tabard, Umhang mit geknickten Stoffbahnen, mechanischer Arm,
  Lichtschwert. Nahaufnahme ohne Verdeckung durch Nachbareinheiten.
- **Clone Trooper 501st:** Blauer Helmstreifen, Visier, Brust-/Schulterplatten, Armschienen,
  Beinschienen, Rucksack, Blaster. Klare Silhouette.
- **Clone Trooper 212th:** Orange Markierungen, schwere Schulterpanzer, Rucksack, Ionenkanone;
  deutlich vom 501st unterscheidbar.
- **Gegner:** Snowtrooper, Kommandant (Variante 1), schneller Aufklärer, Schildträger mit
  großem Facettenschild, Feldtechniker, AT-ST und AT-AT mit getrennten Beinen, Gelenken,
  Cockpit und Waffen. Keine sichtbaren Lücken zwischen Hals, Rumpf und Beinen des AT-AT.

Materialseitig nutzen alle Figuren die Low-Poly-Presets (`clone_armor_lp`, `trooper_lp`,
`walker_lp`, `jedi_cloth_lp`, `jedi_skin_lp`, `fig_metal_lp`) mit `panel_scale = 0` (Walker
behalten ihr grobes Panzerplattenraster), Facettentönen und Lackabplatzern. Skeletons,
Animationen, Kopf-/Waffen-APIs und Pool-Systeme blieben unverändert.
Dokumentierte Figurenwerte der vorangegangenen Runde: Klon-Soldat L1 8.944 Dreiecke, Schwerer
L1 11.852 / L3 12.528, Sturmtruppler 9.536, AT-ST/AT-AT erben über `EnemyGeo`.

## 5. Gebäude, Basen und Props

- **Echo Base (`echo_base.gd`):** Alle Bauteile auf `structure_lp`, `metal_lp`, `wood_lp`,
  `snow_lp`; Radar-Schüssel auf `holo_metal_lp`. Emissive Leuchtfelder behalten ihr
  Standardmaterial (Testverträge). Gemessen: 14.204 Dreiecke.
- **Level-Basen (`level_base_sites.gd`):** Baukörper, Rüstung, Holz, Schnee und Eis aus dem
  Low-Poly-Presetsatz; Wände als Chamfer-Quader, Rotor und Anbauteile facettiert. 2.272–3.244
  Dreiecke je Basis.
- **Routentore (`route_terminals.gd`):** Gleiche Materialbasis und Chamfer-Geometrie;
  4.828–8.908 Dreiecke je Level.
- **Echo-Base-Tore (`hoth_world.gd`, GlacierGate/HangarGate):** Felstextur von starkem
  Strata-/Bump-Rauschen auf ruhige Facetten umgestellt (`strata 0,03`, `bump 0`,
  `micro 0,008`, `tint_variation 0,05`), Schneekappen auf `snow_lp`. Die Torpfeiler bleiben
  große, abgeschrägte Felsblöcke mit Eissäulen und Eiszapfen.
- **Gebäude-Deko in `level_themes.gd`:** Container, Kisten, Kräne, Rohre, Masten, Radare,
  Bojen, Windräder, Banner, Verladestationen und Außenposten bestehen jetzt aus Chamfer-Quadern
  und facettierten Zylindern/Prismen statt glatter Standardprimitive.

## 6. Landschaft aller sechs Hoth-Level

- **Himmel/Schnee (`shaders/hoth_snow.gdshader`):** hellere, weniger blaue Schneepalette
  (`snow_light 0,84/0,90/0,97`, `snow_shade 0,62/0,74/0,91`, `snow_valley 0,46/0,61/0,86`,
  `ice_color 0,54/0,73/0,93`, `rock_color 0,26/0,32/0,43`), `micro_strength 0,10`,
  `sparkle_strength 0,20`, größere Farbkacheln. Ergebnis: ruhige, große Facettenflächen.
- **Terrain (`hoth_terrain.gd`):** `SnowDrifts` als eigener 18-Dreiecke-Dünenrücken mit
  Vertexfarben und `snow_lp`; der Südstreifen vor dem Spielfeld (Kameralinie) bleibt frei,
  Skalierung flacher und schmaler. `SnowRocks` (54 + 9 Felsen, 80 Dreiecke je Felsen) und
  `IceClusters` bleiben MultiMeshes mit kantigen Facetten.
- **Eisdecke (`frozen_lake`):** facettierte Dreiecksringe (`_build_lake_facet_mesh`) mit
  Vertexfarben statt glatter Scheibe; die Südkulisse der Seeskyline ist niedrig und hält die
  Kameralinie frei.
- **Bergketten (`_frame_peaks`):** Schonbezirk um Echo Base und Kameralinie; niedrige
  Südfelsen, hohe Nordzacken; keine frei schwebenden Schneescheiben mehr – Schnee entsteht
  über Facettenfarbe und Shader.
- **Whiteout Canyon:** Wände als tief in den Boden eingelassene, breite Felsmassen mit
  aufgesetzten Crags und Eissäulen (keine hochkantigen Türme, keine Schneescheiben).
- **Sperrflächen (Level 2, 5, 6):** statt weißer Chamfer-Tischplatten schroffe Crag-Gruppen
  bzw. (Level 6) ein kleiner Felssockel mit Geschütz, flankiert von Zacken.
- **Schneeverwehungen der Level (`_snow_drift`):** flach gedrückte, unregelmäßige
  Facettenkörper mit Vertexfarben statt plattgedrückter UV-Kugeln.
- **Straßenränder:** `snow_bank`, `ice_trim`, `ice_chunk` ohne Bump/Körnung und mit ruhigen
  Facettenparametern; die stippige Textur an den Fahrbahnrändern ist entfernt.
- **Gletschertor:** ruhigere Felsflächen (siehe §5).

## 7. Hauptmenü und Planetenauswahl

### 7.1 Hauptmenü (`star_destroyer.gd`, `venator_star_destroyer.gd`, `escort_ship.gd`,
`space_fighter.gd`, `sky_speeder.gd`)

- Sternenzerstörer, Venator, drei Begleitschiffe, 14 Jäger und Snowspeeder nutzen die neuen
  Presets `hull_sd_lp`, `hull_venator_lp`, `hull_stripe_lp`, `fighter_lp`, `speeder_lp`.
- Rümpfe mit kräftigen Facettentönen und -kanten, grobem Plattenraster (0,10–0,12) und ohne
  Körnung (`micro_amount 0,0`); Metallic 0,16–0,22, Rauheit 0,56–0,62.
- Kulissenpositionen, Testknoten (`Hull`, `Superstructure`, `Stripes`, `Windows`, `Engines`,
  3 Eskorten, 14 Jäger, 5 Hüllen), Absturzschiff, Meteore, Laser und Gefechtsblitze blieben
  unverändert. Planet und Mond bleiben Ikosaeder (1.280 / 320 Dreiecke).

### 7.2 Hologramm-Projektor und Planeten (`hologram_projector.gd`)

- Der Projektor besteht jetzt aus abgeschrägten Trommeln (`_beveled_cyl_mesh`, 8–12 Seiten),
  Prismen-Pylonen/Pods/Kappen (`_tapered_mesh`), gefasten Ringen und Chamfer-Boxen.
- MultiMeshes: Kanäle, Pads, Bolzen, Ticks, `DaisArmor` (12 Rippen) und `DaisBolts` (24 Bolzen)
  als Chamfer-Meshes; Materialien als `SurfaceLibrary.colored("holo_metal_lp", ...)`
  (Facetten, Kanten, seidige Metallic-Werte) statt glattem `StandardMaterial3D`.
- Gemessen: 7.652 Dreiecke (Budget 15.000).
- Planeten bleiben unverändert: Hoth 1.280, Platzhalter 02/03 je 320 Dreiecke mit
  Facetten-Shader. Die Platzhalter sind weiterhin reine Vorschauen ohne spielbare Level.
- **Nicht verändert:** Knotennamen (`OuterDais`, `CoreLight`, `EnergyMotes`, 12 `StatusLED*`),
  Ablauf `set_activation`, Strahlen (`_beam`, `_core_beam`, `_halo_beam`), Planetrotation,
  Marker am inneren Planeten, `HoloShell`-Blase, Verbindungslinie und Kampagnenweg.

## 8. Materialbibliothek und Texturen

Neue Presets in `scripts/world/surface_library.gd` (alle auf `hardsurface.gdshader`):

| Preset | Rolle | Besonderheiten |
| --- | --- | --- |
| `structure_lp` | Basen, Wände, Dächer | Vertexfarben, grobes Plattenraster 0,65, `micro 0,006`, Frost 0,16 |
| `metal_lp` | Metall, Rohre, Deko | Vertexfarben, kein Plattenraster, matte Facetten |
| `wood_lp` | Kisten, Geländer, Holz | Vertexfarben, matt |
| `snow_lp` | Schneekappen, Verwehungen | Vertexfarben-fähig, `bump 0`, Sparkle 0,2 |
| `ice_lp` | Eisspitzen, Eiskanten | Vertexfarben, leicht glänzend |
| `holo_metal_lp` | Projektor | hohe Facettenkanten (0,58), seidiges Metall |
| `hull_sd_lp`, `hull_venator_lp`, `hull_stripe_lp` | Großschiffe | grobes Plattenraster 0,10–0,12, `micro 0,0`, Facettenkanten |
| `fighter_lp`, `speeder_lp` | Jäger, Snowspeeder | kein Plattenraster, `micro 0,0` |

Überholte Bestandspresets: `snow_bank`, `ice_trim`, `ice_chunk` (Bump/Körnung entfernt),
`snow`/`rock` bei den Toren ruhiger gestellt.
Figuren- und Gegnerpresets (`clone_armor_lp`, `trooper_lp`, `walker_lp`, `jedi_cloth_lp`,
`jedi_skin_lp`, `fig_metal_lp`) bleiben Teil derselben Bibliothek.

**Shader-Wege:** `hardsurface.gdshader` (+ `_nofog`, `_double`), `hoth_snow.gdshader`,
`hoth_ice.gdshader`, `hoth_road.gdshader`, `hoth_sky.gdshader`, `space_planet.gdshader`.
Es gibt keine Fototexturen; alle Muster entstehen prozedural aus Facettennormale,
Vertexfarbe und Weltposition.

## 9. Effekte

- `fx_explosion.gd`: Trümmer sind facettierte Splitter aus `HothGeometry.add_tri` statt
  `BoxMesh`; Explosionskern, Schockringe, Funken und Rauch bleiben stilisiert.
- Projektile, Blaster, Ionenkugeln, Trefferblitze, Schildkuppel und Schneestaub waren bereits
  als Low-Poly-/Shader-Effekte umgesetzt und wurden im 1920×1080-QA gesichtet
  (Kampf, Fähigkeit, Explosion, Boss).

## 10. Polygonbudgets und Messung

`POLY_BUDGET` (Dreiecke):

| Kategorie | Budget |
| --- | --- |
| `deco_small` / `deco_prop` / `prop` | 120 / 600 / 2.500 |
| `emplacement` / `building` / `site_composite` | 4.000 / 16.000 / 60.000 |
| `character` / `walker` / `boss` | 13.000 / 15.000 / 22.000 |
| `capital_ship` / `fighter` / `background_prop` | 30.000 / 5.000 / 400 |
| `projector` / `hologram` / `planet` | 15.000 / 4.000 / 1.500 |

Messung 28.12.2026 (headless, Summe aller Dreiecke inkl. MultiMesh-Instanzen):

| Objekt / Szene | Gemessen | Budget / Anmerkung |
| --- | --- | --- |
| Hauptmenü-Kulisse gesamt | 106.020 | inkl. 3 Planetenkörper, Asteroiden, Trümmer |
| Sternenzerstörer | 11.071 | ≤ 30.000 |
| Venator | 12.581 | ≤ 30.000 |
| Begleitschiff (je) | 6.120 | 3 Stück |
| Jäger (je) | 1.880 | 14 Stück |
| Hologramm-Projektor | 7.652 | ≤ 15.000 |
| Echo Base | 14.204 | ≤ 16.000 |
| Level 1 Echo Base Perimeter | 79.868 | Theme 3.455, Terrain 37.826, Pfad 6.096 |
| Level 2 Whiteout Canyon | 68.520 | Theme 5.087, Tore 5.180, Basis 2.932 |
| Level 3 Frozen Lake Crossing | 67.136 | Theme 5.089, Tore 4.828, Basis 2.272 |
| Level 4 Abandoned Iceworks | 75.101 | Theme 9.036, Tore 8.300, Basis 3.244 |
| Level 5 Shattered Ridge | 69.801 | Theme 7.126, Tore 4.848, Basis 2.932 |
| Level 6 Glacier Fortress | 75.989 | Theme 9.098, Tore 8.908, Basis 3.096 |

Hinweis: Die Level-Summen für 2–6 sind ohne den im Standalone-Messlauf weiter vorhandenen
`EchoBase`-Knoten (14.204) gerechnet. Das Terrain bleibt mit 37.826 Dreiecken konstant.
Aufwertung der Bausteine: Die abgeschrägte Box kostet bewusst 44 statt 12 Dreiecke
(sichtbare Kanten), der Felsblock sinkt von 44 auf 12 Dreiecke, die Schneewehe ersetzt das
Standard-`PrismMesh` durch 18 eigene Dreiecke. Alle Szenen bleiben unter 100.000 statischen
Dreiecken.

## 11. Performance (Vorher/Nachher)

Werkzeug: `tools/performance/run_bench.ps1`, echtes Fenster 1920×1080, VSync aus,
`Engine.max_fps = 0`, Kurzlauf 4 s / Warmup 2 s, Szenarien `enemies100,combat,wave8`.
Vergleich mit dem letzten dokumentierten Kurzlauf derselben Szenarien (Grafikprofil „Hoch“,
`docs/PERFORMANCE_AUDIT.md` §10):

| Szenario | Referenz vorher | Nachher 28.12.2026 | p99 nachher | Draw Calls |
| --- | --- | --- | --- | --- |
| `enemies100` (100 Sturmtruppler) | 103,4 fps | **106,5 fps** | 14,83 ms | 3.034 |
| `combat` (8 Türme, 100 gemischte Gegner) | 100,5 fps | **103,3 fps** | 16,28 ms | 2.714 |
| `wave8` (40 Gegner, 8 Türme) | 110,1 fps | **109,7 fps** | 12,04 ms | 1.835 |

Die Werte liegen im Present-Limit-Bereich (ca. 110 fps) bzw. in der Streuung des Referenzlaufs.
Es gibt keinen messbaren Rückschritt. Die neuen Geometrien bleiben klein (Crags,
Chamfer-Boxen, Dünenrücken); Massenobjekte (Felsen, Eissplitter, Verwehungen, Projektor-Bolzen)
laufen weiter über MultiMeshes, und die Materialbibliothek erzeugt pro Objekt nur wenige
gemeinsame Shader-Materialien. Statische Geometrie wird weiterhin einmalig beim Levelaufbau
erzeugt.

## 12. Visuelle Qualitätssicherung 1920×1080

Alle Aufnahmen entstanden im echten Fenster mit `tools/qa/run_qa.ps1` (`QA_WINDOW
window=(1920, 1080)`), jede Datei wurde auf 1920×1080 geprüft und angesehen.
Ablage: `docs/screenshots/low_poly_overhaul_1920x1080/`.

### 12.1 Neues Szenario `tools/qa/qa_art.gd` (`-Scenario art`)

30 Screenshots, `QA_DONE failures=0`:

- **Hauptmenü:** Gesamtansicht, Kulisse ohne UI, Venator, Sternenzerstörer, Jäger-Staffel,
  Planet/Mond.
- **Charaktere:** Ahsoka, Anakin, 501st, 212th (Freikamera-Nahaufnahmen).
- **Gegner:** Infanterie-Reihe (Snowtrooper, Kommandant, Aufklärer, Schildträger, Techniker),
  Sturmtruppler/Schildträger-Nahaufnahme, AT-ST + AT-AT, AT-AT-Boss.
- **Level:** je Level eine Übersicht und eine Basis-Nahaufnahme (12 Bilder).
- **Gameplay:** Kampf mit 8 gemischten Gegnern, Ahsokas Spezialfähigkeit mit Leuchtring,
  Explosion + Lichtschwert-Schockwelle + Ionentreffer, AT-AT-Bosskampf mit Eskorte.

### 12.2 Kampagnen-/Planetenauswahl-QA (`-Scenario campaign`)

37 Screenshots, `QA_DONE failures=0`: Gesamtansicht mit Projektor, Hoth vergrößert,
Platzhalter 02/03 gezoomt, sechs Missionspunkte, holografischer Weg, Verbindungslinie zur
Detailkarte, gesperrte/abgeschlossene Level, Wechsel zwischen den Systemen. Alle bestehenden
Check-Anforderungen der Planetenauswahl (Rotation, Marker, Blase, Weg, Picker) sind grün.

### 12.3 Gefundene und behobene Mängel aus der Sichtprüfung

1. Bergketten blockierten Echo Base und die Kameralinie → Schonbezirk und niedrige Südfelsen.
2. Schneepalette wirkte zu blau/grau → hellere Palette, geringere Körnung.
3. Frei schwebende Schneescheiben auf Crags (Canyon, See, Ridge, Festung) → entfernt; Schnee
   über Facetten und Shader.
4. Canyon-Wände wirkten wie hochkantige Türme → breite, eingelassene Felsmassen mit Crags.
5. Seesüd-Kulisse lag als riesige Zacken im Vordergrund → niedrige Südkulisse, Kameralinie frei.
6. Gesperrte Bauflächen erschienen als weiße „Tischplatten“ → Crag-Gruppen (Level 2/5) bzw.
   Felssockel mit Geschütz und Flankenzacken (Level 6).
7. Helle Platten im Vordergrund aller Level → Ursache waren `SnowDrifts` im Süden; Südstreifen
   ausgespart, Driftengeometrie flacher/schmaler.
8. Schneeverwehungen der Level wirkten als flache Scheiben → facettierte Low-Poly-Körper.
9. Stippige/verrauschte Struktur an Fahrbahnrändern und Torwänden → Presets ohne Bump,
   ruhigere Strata-/Tint-Werte.
10. Feine Körnung auf Großschiffrümpfen → `micro_amount 0,0` für Hüllenpresets.
11. Anakin-Nahaufnahme war durch Nachbareinheiten verdeckt → Kameraposition korrigiert.
12. Weiße „Tischplatten“ auch nach Crag-Umbau sichtbar → Ursache war die Kameraperspektive auf
    `SnowDrifts`; nach Südstreifen-Fix endgültig behoben.

## 13. Tests

- Neue Tests in `tests/test_visual_design.gd`:
  `test_art_direction_defines_low_poly_rules_and_budgets` (Stilregeln, Materialtypen →
  Presets, Facettenparameter, Budgets) und
  `test_low_poly_geometry_helpers_create_faceted_parts` (Chamfer 44, Felsblock 12, Crag mit
  Spitze, Schneewehe 18 Dreiecke, flache Normalen, Vertexfarben). Suite 10/10 grün.
- Fokussierte Suite-Gruppe (11 Suiten): `test_visual_design`, `test_space_menu`,
  `test_hoth_world`, `test_tower_models`, `test_enemy_models`, `test_character_overhaul`,
  `test_campaign_screen`, `test_galaxy_selection`, `test_main_menu`, `test_new_enemies`,
  `test_enemy_factions` → **125/125 Tests grün**. Danach `test_visual_design` mit den zwei
  neuen Tests erneut: 10/10 grün. `test_hoth_world` nach Anpassung der Schneewehen-Prüfung
  (Material über `ArrayMesh.surface_get_material(0)` statt `.material`): 12/12 grün, kein
  `SCRIPT ERROR`.
- Bestehende Verträge blieben erhalten: Echo-Base-MainBlock mit Plattenraster, Venator/Escort-
  Hüllen mit `panel_scale > 0`, Crash-Schiff `grime > 0.5`, `hardsurface_nofog`-Schiffsmaterial,
  Projektor-Ablauf, Galaxy-Marker/Picking, Skill-Tree-Sichtgeometrie.
- **Vollständige Regression (`tools/dev/full_test.ps1 -SkipImport`):** **51 Suiten, 522/522 Tests
  bestanden, 0 Fehler**, 742 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende
  ObjectDB-Leakwarnung beim Beenden (Details `PROJECT_STATUS.md` §0t).

## 14. Bekannte Einschränkungen

- Die Figuren- und Gegnergrundmodelle stammen aus der vorangegangenen Character-Overhaul-Runde
  und wurden in dieser Runde nicht erneut geometrisch umgebaut (nur Materialvereinheitlichung,
  Budgets, Sichtprüfung), um Skeletons, Bone-Weights und Animationen nicht zu gefährden.
- Die Level-Summen in §10 sind headless gemessene statische Dreieckszahlen. Dynamische
  Gegner, Türme, Partikel und der Himmel-Shader zählen nicht dazu.
- Der Gletschertor-Fels bleibt eine Gruppe großer Facettenblöcke mit hohem Schneeanteil; das
  ist bewusst low-poly, wirkt in Nahaufnahme aber grob.
- Das Höhenfeld des Terrains bleibt ein gleichmäßiges Facettenraster (Vorgabe aus der
  Terrain-Architektur); die Landschaftsform entsteht über Höhenprofil, `SnowRocks`,
  `IceClusters`, Verwehungen und Levelthemen.
- Planeten 02/03 bleiben Platzhalter ohne Level; die sechs Hoth-Level und alle Gegner- und
  Einheitentypen sind unverändert vorhanden.
- Mikrokörnung ist auf 0 gesetzt; falls später wieder feine Oberflächendetails gewünscht sind,
  muss das über Facettenfarben statt über Bump/Normalmaps gelöst werden.

## 15. Geänderte / neue Dateien dieser Runde

- Designsystem: `scripts/world/visual_style.gd`, `AGENTS.md`, diese Datei.
- Geometrie/Material: `scripts/world/hoth_geometry.gd`, `scripts/world/surface_library.gd`.
- Welt: `scripts/world/level_themes.gd`, `scripts/world/level_base_sites.gd`,
  `scripts/world/echo_base.gd`, `scripts/world/route_terminals.gd`, `scripts/world/hoth_world.gd`,
  `scripts/world/hoth_terrain.gd`, `shaders/hoth_snow.gdshader`.
- Menü/Schiffe: `scripts/world/star_destroyer.gd`, `scripts/world/venator_star_destroyer.gd`,
  `scripts/world/escort_ship.gd`, `scripts/world/space_fighter.gd`, `scripts/world/sky_speeder.gd`.
- Planetenauswahl: `scripts/ui/hologram_projector.gd`.
- Effekte: `scripts/entities/fx_explosion.gd`.
- Tests/QA: `tests/test_visual_design.gd`, `tools/qa/qa_art.gd`,
  `docs/screenshots/low_poly_overhaul_1920x1080/`.
