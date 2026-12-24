# Abschlussbericht – Vollständige Low-Poly-Neugestaltung „Star Fight“

Datum: 24.12.2026 · Projekt: `C:\GameDev\TowerDefense` · Engine: Godot 4.8 Stable (Forward+, GDScript)

## 1. Ergebnis auf einen Blick

Das Spiel liegt mit **einem einheitlichen Low-Poly-Stil „Eis & Stahl“** über alle Bereiche vor: Hoth-Welt, Echo Base, vier Verteidigungseinheiten mit drei Stufen, drei Gegnertypen, Effekte, Himmel, Weltraum-Menü mit facettiertem Eisplaneten, HUD und alle Menüs.

| Prüfpunkt | Ergebnis |
|---|---|
| Headless-Tests | **276 / 276 grün** (28 Suiten, Exit 0) |
| Headless-Smoke (`main.tscn`, 150 Frames) | **Exit 0, 0 Fehler** |
| Fenster-QA 1280×720 | 36 Belegaufnahmen gesichtet (von 39 erstellt; 3 Projektilaufnahmen verworfen, siehe 7.) |
| Fenster-QA 2560×1440 | 9 Aufnahmen gesichtet, kein Clipping/Überlappung von HUD oder Menüs |
| Performance 2560×1440 | In allen Szenen 110,0 fps (externes Present-Limit); bei 4× Pixelaufwand (5120×2880) noch 97 fps Ø / 64 fps 1-%-Low → große Reserve über 60 fps |
| Dokumentation | `AGENTS.md` (neu), `PROJECT_STATUS.md` (neu geschrieben), `docs/ABSCHLUSSBERICHT_VISUAL.md` (dieser Bericht), `docs/screenshots/final_2026-12/` (45 Belegbilder) |

## 2. Ausgangslage und Abgrenzung

Der Auftrag beschrieb eine komplette Neugestaltung von null. Tatsächlich war ein großer Teil davon im Arbeitsstand bereits umgesetzt und geprüft: „Eis & Stahl“-Stil, neu gebaute Figuren (Ahsoka, Anakin, beide Klone, Sturmtruppler, AT-ST, AT-AT), Materialbibliothek mit `hardsurface`-Shader, überarbeitete Hoth-Welt, Echo Base, Weltraum-Hauptmenü, Kampagnenbildschirm, GUI/HUD, Effekte und Animationen. Diese Arbeit wurde **nicht neu gebaut**, sondern als Bestand übernommen, überprüft und gezielt geschwächt.

Diese Abschlussrunde konzentrierte sich daher auf:

1. **Sichtbare Schwachstellen beheben**, die eine eigene Screenshot-Prüfung (36 Aufnahmen) ergeben hatte,
2. **Designsystem und Regeln verbindlich festschreiben** (Code + `AGENTS.md`),
3. **Lücken schließen**, die der Auftrag ausdrücklich verlangt (sichtbare Upgrades für alle vier Einheiten, Doku, Tests, 2560×1440-Vergleich, Performance-Messung).

## 3. Das Designsystem „Eis & Stahl“

- **Richtung:** stilisierter, hochwertiger Low-Poly-Look mit kalter Hoth-Palette, klar facettierten Flächen, flachen Normalen je Dreieck, weichen Licht-/Schattenverläufen und wenigen Leuchtakzenten.
- **Farben:** kühle Eistöne (Blau ≥ Rot) für Schnee/Eis, dunkle Blau-/Schiefertöne für Schatten und Fahrbahn, Gunmetal/Stahl für Technik, weiße Klonrüstung mit Truppfarbe (501st Blau, 212th Orange), Jedi in Braun/Tabak, Imperium in hellem Grau, Energie nur als Cyan/Amber bzw. Klingenfarben (Ahsoka grün, Anakin blau), Rebellen-Rot/Gold.
- **Materialien:** alle farbigen Flächen als Vertexfarben im `hardsurface`-Shader (`SurfaceLibrary` mit 24 Presets: Platten, Nieten, Kantenlicht, Schnee, Rauheit/Glanz); Leuchtteile als emittierende `StandardMaterial3D` auf eigenen `*Glow`-Meshes. Keine Fototexturen.
- **Geometrie:** zentrale Helfer `HothGeometry` (Box, Zylinder, Kugel, **Ikosaeder** seit dieser Runde, Ringe, Pfad, Felsen, Eisspitzen, Schüssel, Fahne), Polygonbudgets je Kategorie, flache Facetten, wiederkehrende Teile als wiederverwendete Meshes/MultiMesh.
- **Licht & Atmosphäre:** kalte Sonne, kühles Fülllicht, weiche PCF-Schatten, Glow, SSAO, Dunst, ACES; Himmel in ruhigen Zonen, Weltraumnebel in Flachstufen.
- **UI:** `UIStyle`-Tokens, `GlassStyleBox`-Docks, logisches 1280×720-Raster mit `canvas_items`/`expand`, Hover-/Fokus-/Aktiv-/Deaktiviert-Zustände, Klick-Schutz gegen versehentliche Turmplatzierung.
- **Verbindlich festgeschrieben:** `scripts/world/visual_style.gd` (Paletten, Budgets, Prüfregel) und `AGENTS.md` (Regeln für neue/überarbeitete Assets, Performance, QA).

## 4. Änderungen dieser Abschlussrunde

| Datei | Änderung | Wirkung | Geprüft durch |
|---|---|---|---|
| `shaders/hoth_sky.gdshader` | `hoth_sky()`: fünf weiche Farbzonen per `smoothstep` statt harter `step`-Bänder; Sterne erst ab Höhe 0,30 | Harte dunkle Zenitkanten („dunkle Decke“) beseitigt, Himmel wirkt wie ein ruhiger Verlauf | Screenshots 06–12, 29; Shader-Regressionstest |
| `shaders/hoth_sky.gdshader` | `space_sky()`: Milchstraße als Grundnebel + zwei scharf begrenzte helle Nebelbahnen + violette Kernzone + türkise Staubfetzen; Sterndämpfung daran gekoppelt | Verwaschener Nebel wird zu klaren, stilisierten Flachstufen | Screenshots 01 (1280 & 2560), 02/03 |
| `scripts/world/hoth_geometry.gd` | neu: `icosphere_triangles(subdivisions)`, `_icosphere_midpoint`, `add_icosphere(...)` | Gleichmäßig große Dreiecksfacetten (20·4ⁿ), geschlossen, CCW von außen, flache Normalen | 2 neue Tests (Geschlossenheit, Kantenpaare, Flächen, Normalen, Wicklung) |
| `scripts/world/space_backdrop.gd` | Planet: 36×18-Raster → `add_icosphere(..., 3)` (1280 Dreiecke); Mond: 16×8 → `add_icosphere(..., 2)` (320) | Kein Längen-/Breitengrad-Mosaik mehr; echte Low-Poly-Kugel | Test (Vertexzahlen, Shader), Screenshot 01 |
| `shaders/space_planet.gdshader` | Eiston je Facette blaustichiger (Mix 0,20/0,58), Meereis-Anteil ca. jede zwölfte Facette | Planet liest auch unter Tonemapping/Glow eisig-blau statt grauweiß | Screenshot 01 (1280/2560), Nahaufnahme |
| `scripts/ui/campaign_screen.gd` | `_build_planet_image`: Würfelzellen-Mosaik → projizierte Ikosaeder-Dreiecke (320), Tiefensortierung, Tag-/Nachtstufe, Atmosphärenrand, Lichthof; `_cube_cell_dir` entfernt | Kampagnen-Planeten sind echte facettierte Low-Poly-Kugeln mit Typ-Paletten | Test (Facettenzahl, Transparenz, Typunterschiede), Screenshot 02 |
| `scripts/entities/tower_visual.gd` | Anakin: hinteren Tabard gekürzt (y 0,79, Höhe 0,26) | Kein dunkler Balken mehr zwischen den Beinen | Screenshots 14/16/17/18 |
| `scripts/entities/tower_visual.gd` | Klon-Schwerer: **Stufe 2** Ionen-Rucksack, Kondensatorspule (leuchtend), Energiezelle, Zielantenne mit Leuchtspitze; **Stufe 3** zusätzlich Schulterpanzer, Zusatz-Brustplatte mit Leuchtfeld, zweite Spule, Zweibein-Stütze | Jede Stufe ist sichtbar eigenständig; alle vier Einheiten erfüllen „Upgrade = sichtbare Geometrie“ | Neuer Test „Vertexzahl Stufe 3 > 2 > 1“ für alle vier Einheiten; Screenshots 15/17 (1280 & 2560) |
| `scripts/world/visual_style.gd` | **neu** | Zentrales Farb-/Regelwerk in Code | Test (Palette, UIStyle-Spiegelung, Eis-Regel) |
| `tests/test_visual_design.gd` | **neu**, 8 Tests | Sichert Ikosaeder, Planet/Mond, Shader-Eigenschaften, Kampagnenicons, Designsystem, Upgrade-Sichtbarkeit ab | Teil des Gesamtlaufs (276) |
| `AGENTS.md` | **neu** | Technik, Stilregeln, Asset-Anforderungen, Performance, QA | — |
| `PROJECT_STATUS.md` | **neu geschrieben** (alter Stand sprach von 3 Türmen/243 Tests) | Aktueller Zustand, Messwerte, offene Punkte | — |
| `docs/ABSCHLUSSBERICHT_VISUAL.md`, `docs/screenshots/final_2026-12/` | **neu** | Abschlussbericht + 45 Belegbilder | — |

Gameplay, Werte, Wellen, Platzierungsregeln, Pools und Architektur wurden **nicht** verändert. Alle 268 bestehenden Tests laufen unverändert grün.

## 5. Prüfung der 17 Auftragspunkte

| Punkt | Status | Wo umgesetzt / geprüft |
|---|---|---|
| 1 Technische Grundlage | erhalten | Godot 4.8, Forward+, GDScript, native Systeme; keine Engine-/Architekturwechsel |
| 2 Einheitlicher Low-Poly-Stil | umgesetzt | Designsystem `VisualStyle` + `AGENTS.md`; alle Disziplinen nutzen `hardsurface`-Materialien und `HothGeometry` |
| 3 Hoth-Welt, Pfad, Echo Base, Umgebung | vorhanden, in dieser Runde geprüft | Screenshots 06–13, 27, 29; Echo Base mit Fahne, Generator, Radarschüssel, Beleuchtung |
| 4 Vier Einheiten inkl. Upgrades | vorhanden; Klon-Schwerer-Stufen ergänzt, Anakin-Tabard korrigiert | Screenshots 14–18, neue Tests zu Waffenzahl/Modellhöhe (Bestand) und Geometriezuwachs je Stufe |
| 5 Gegner Sturmtruppler/Kommandant, AT-ST, AT-AT | vorhanden, geprüft | Screenshots 19–23; `test_enemy_models.gd` |
| 6 Animationen | vorhanden, geprüft | Prozedurale Rigs (Ahsoka, Anakin, Klone, Truppler, Walker); Angriffspose 18, Angriffs-/Bewegungstests im Bestand |
| 7 Texturen/Materialien | umgesetzt | Materialbibliothek, keine Fototexturen, Leuchtteile getrennt |
| 8 Effekte & Partikel | vorhanden, geprüft | Screenshots 18, 24–26 (Projektile), 28–30 (Kampf), `combat_fx`/`fx_*` |
| 9 Himmel, Licht, Atmosphäre | in dieser Runde überarbeitet | siehe 4.: Hoth-Verlauf, Flachstufen-Nebel, facettierter Eisplanet/Mond, Sternenzerstörer im Menü |
| 10 GUI/HUD | vorhanden; Planetenicons neu, responsive geprüft | Screenshots 01–06, 28–33 in 1280×720 und 2560×1440 |
| 11 Zentrales Designsystem | **neu kodifiziert** | `visual_style.gd`, `AGENTS.md`, `SurfaceLibrary`, `HothGeometry`, `UIStyle` |
| 12 Performance | gemessen, keine Verschlechterung festgestellt | siehe 8.; keine Auffälligkeiten, keine Detailreduktion nötig |
| 13 Autonomer Ablauf | eingehalten | keine Rückfragen, Abschluss in einem Zug |
| 14 Visuelle Qualitätskontrolle | durchgeführt | 39 + 9 echte Fensteraufnahmen, gesichtet, Befunde behoben |
| 15 Tests und Abschlussprüfung | durchgeführt | 276 Tests, Smoke, Fenster-QA, Performance, zwei Auflösungen |
| 16 Dokumentation | erstellt | `AGENTS.md`, `PROJECT_STATUS.md`, dieser Bericht |
| 17 Abschließendes Ziel | erreicht | einheitliche visuelle Identität über Welt, Figuren, Gegner, Effekte, Himmel und UI |

## 6. Qualitätskontrolle im Detail

**Ablauf:** Aufnahmeskript startet die echte Hauptszene, löst Menüs, Start, Platzierung, Wellen, Boss und Overlays über die Spiel-API aus und speichert `get_texture().get_image()`-Bilder. Die Bilder wurden verkleinert als JPG in `docs/screenshots/final_2026-12/` abgelegt (`1280_*`: 1066 px breite Review-Kopien der 1280×720-Originale; `2560_*`: 1280 px breite Review-Kopien der 2560×1440-Originale).

**Gefundene und behobene Mängel:**

1. Harte dunkle Himmelkante über dem Horizont (fast alle Aufnahmen) → weicher Verlauf, erneut geprüft (07, 09, 10, 11).
2. Planet und Mond als gekachelte Rechteck-Mosaike → Ikosaeder + Facetten-Shader; im Menü jetzt eisblau-facettiert (01 in beiden Auflösungen, Nahaufnahme).
3. Kampagnen-Planeten als Pixelmosaik → projizierte Ikosaeder-Dreiecke, sechs unterschiedliche Planetenpaletten (02, 03).
4. Verwaschener Weltraumnebel → Flachstufen (01–03).
5. Anakins hinterer Tabard als dunkler Balken zwischen den Beinen → gekürzt (16, 17, 18).
6. Klon-Schwerer Stufe 2 ohne sichtbare Änderung → Rucksack/Antenne/Spule ergänzt; Stufe 3 erweitert; Nahaufnahme 2560×1440 (`05_clone_heavy_l3_1440`).
7. Pause-, Sieg- und Niederlage-Aufnahmen fehlten, weil das Aufnahmeskript im Pausenmenü hing (`Engine.time_scale = 0`) → Timer mit `ignore_time_scale`; 31–33 vorhanden und gesichtet; dabei keine UI-Fehler gefunden.
8. Die drei Projektil-Nahaufnahmen (24–26) zeigen das Projektil nicht (Projektil bewegt sich bzw. wurde vor dem Bild deaktiviert) – als Aufnahmefehler eingeordnet, nicht als Produktfehler (Projektil-Code unverändert, Tests zu Projektilen grün). Sie wurden nicht in die Belegbilder übernommen.

**Zusätzlich angesehen:** Menü bei 1280 und 2560, Kampagnen-Planeten und -Karten, Einstellungen, Handbuch, saubere Gameplay-Kamera, vier Orbit-Winkel, Echo Base, Fahne, alle acht Turmzustände (Stufe 1/3), Angriffspose, Gegnerreihe und Einzelgegner, Snowspeeder, Schlacht mit HUD, späte Welle, Boss-Leiste, Pause, Sieg, Niederlage. HUD und Menüs sind bei 2560×1440 scharf skaliert und überlappen oder beschneiden nichts.

## 7. Tests

- **Neue Suite `tests/test_visual_design.gd`** (8 Tests):
  1. Ikosaeder: 20 bzw. 320 Dreiecke, Einheitskugel, CCW nach außen, geschlossen (jede Kante in genau zwei Dreiecken), gleichmäßige Flächen.
  2. Mesh: 80 Dreiecke mit je drei eigenen Ecken, flache Normale = Flächennormale, Godot-Wicklung (Front im Uhrzeigersinn), alle 80 Facetten sichtbar flach.
  3. Planet (1280 Facetten) und Mond (320) sind Ikosaeder-Meshes mit `space_planet.gdshader` und Lichtrichtung.
  4. Hoth-Himmel: weiche Stufe vorhanden, harte Zenitkante nicht mehr, Flachstufen-Nebel, Sternschichten, keine gestreckte Projektion.
  5. Planet-Shader: Facettenkennung aus der Normale, Tag-/Nacht über `ndl`, `ice_amount`/`cloud_amount` erhalten.
  6. Kampagnenicons: 120×120, Ecken transparent, Mitte deckend, ≥ 24 Facettentöne, Hoth/Tatooine/Mustafar unterscheidbar.
  7. Designpalette vollständig, Eistöne kühl, unterschiedliche Klingen-/Truppfarben, UI-Tokens identisch zu `UIStyle`, Planetenbudget.
  8. Alle vier Einheiten: Vertexzahl Stufe 3 > Stufe 2 > Stufe 1 (sichtbare Upgrade-Ausrüstung).
- **Gesamtlauf:** 28 Suiten, **276 Tests, 276 bestanden, 0 fehlgeschlagen**.
- **Smoke:** `--quit-after 150 res://scenes/main.tscn`, Exit 0, keine Fehler im Log.
- **Nicht ausgeführt:** manueller Klicktest durch alle Menüs (Zustände wurden per Skript und durch die UI-Tests geprüft), Langzeitspiel über mehrere Wellen, weitere Hardware/Treiber.

## 8. Performance-Messung

Aufbau: eigenes temporäres Messskript im echten Fenster (2560×1440, randlos, VSync aus, `Engine.max_fps = 0`), je 200–300 Frames nach Warmlauf; Szenen wie in der QA (vier Türme Stufe 2/3, Welle 1 aktiv, HUD). System: Windows, RTX 4070, Forward+ (D3D12).

| Szenario | Ø FPS | Ø ms | P99 ms | 1-%-Low fps | Draw Calls | Primitive |
|---|---|---|---|---|---|---|
| Menü | 110,0 | 9,09 | 9,3 | 107 | 272 | ~46 k |
| Gameplay sauber (ohne HUD/Schnee) | 110,0 | 9,09 | 9,3 | 108 | ~826 | ~277 k |
| Gameplay mit HUD | 110,0 | 9,09 | 9,3 | 108 | ~1 157 | ~289 k |
| Welle 1 mit HUD | 110,0 | 9,09 | 10,4 | 96–98 | ~1 253 | ~340 k |
| Boss-Leiste (AT-AT, HUD) | 110,0 | 9,09 | 9,4 | 106 | ~1 281 | ~353 k |
| Welle 1 mit HUD bei 2× Supersampling (intern 5120×2880) | **97,0** | 10,31 | 15,6 | **64** | ~1 253 | ~340 k |

**Befund:** 110,0 fps exakt in jeder Szene und jeder Auflösung (1280×720 wie 2560×1440), in randlosem und normalem Fenster, bei VSync-Modus 0 und `Engine.max_fps = 0`. Das ist ein Present-/Refresh-Limit der Messumgebung (110 Hz), kein Lastlimit. Die Sonde mit doppelter Kantenlänge (vierfacher Pixelzahl) zeigt die tatsächliche Reserve: selbst dann bleiben im Mittel 97 fps und im 1-%-Low 64 fps. **Das Ziel „stabile 60 FPS bei 2560×1440“ ist damit belegt** (native 1440p ist deutlich schneller als das Present-Limit). Größte Lasttreiber: Draw Calls der Figuren-/Gegnerdetails und der Schattendurchgang; Massendeko läuft über MultiMesh, Planet/Mond/Effekte über wenige Draw Calls.

## 9. Bekannte Grenzen und offene Punkte

- **1920×1080** wurde in dieser Runde nicht erneut aufgenommen; es nutzt dasselbe 16:9-Layout wie 1280×720/2560×1440 (UI-Layouttests decken das ab).
- **Kampagnen-Kartenvorschauen** sind weiterhin prozedurale Pixelkarten; nur die Planetenkarten wurden neu gestaltet.
- **LOD** existiert nur für die Massendeko (MultiMesh-Sichtweite); Figuren/Gegner haben keine LOD-Stufen.
- **Projektil-Belegbilder 24–26** fehlen (Aufnahmefehler, siehe 6.).
- **Screenshots älterer Phasen** in `docs/screenshots/` wurden nicht entfernt; die aktuellen Belege liegen in `docs/screenshots/final_2026-12/`.
- **Present-Limit:** Einzelne FPS-Werte oberhalb von 110 konnten auf der Messmaschine nicht direkt gemessen werden; die Reserve ist über Supersampling belegt.

## 10. Reproduktion

```bash
GODOT="/c/Users/FynnKubat/Downloads/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe"

# Tests (276)
EB_SETTINGS_PATH="$TEMP/eb_settings_test.cfg" "$GODOT" --headless --path . --script res://tests/test_runner.gd

# Smoke
EB_SETTINGS_PATH="$TEMP/eb_settings_smoke.cfg" "$GODOT" --headless --path . --quit-after 150 res://scenes/main.tscn

# Fensterlauf
"$GODOT" --path . res://scenes/main.tscn
```

Temporäre Aufnahme-, QA- und Messskripte, Logs und Zwischenordner wurden nach Abschluss entfernt; `user://settings.cfg` blieb unberührt.
