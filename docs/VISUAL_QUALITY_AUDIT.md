# Visual-Quality-Audit – Star Fight (Qualitätsrunde 25.12.2026)

Stand: 25.12.2026. Globaler Stil unverändert: **Stylized Low-Poly Sci-Fi**, einzige
spielbare Welt bleibt die Eiswelt Hoth. Keine neuen Planeten, Level, Einheiten oder
Gegner; keine Gameplay-/Balance-Änderungen. Diese Runde prüft den vorhandenen
Asset-Bestand, verbessert gezielt die Beleuchtungs- und Oberflächenqualität und behebt
die in `docs/FULL_GAME_QA.md` genannten Darstellungs-/Settings-Lücken.

## 1. Bestandsaufnahme

Das Spiel nutzt **keine Bildtexturen und keine externen Modelle**. Alle Flächen sind
prozedural:

| Bereich | Träger im Code | Bewertung |
|---|---|---|
| Farbige Oberflächen (Türme, Figuren, Gegner, Echo Base, Felsen, Fahrzeuge, Schiffe) | Vertexfarben im `hardsurface`-Shader (`SurfaceLibrary.PRESETS`: `tower walker trooper clone_armor jedi_cloth jedi_skin concrete base_metal wood snow snow_bank rock mountain ice_chunk ice_trim post hull_sd hull_venator hull_stripe fighter speeder shell`), liefert Platten, Fugen, Nieten, Kantenlicht, Schnee auf Oberseiten, Abnutzung/Frost/Funken | gut; einheitliche Materiallogik, Detailgrad über `detail` schaltbar |
| Schnee-Gelände | `hoth_snow.gdshader`: weiche Windwehen (2 Rauschfelder), Malstufen, Kamm-Lichter, blaue Eiskrusten | gut; zweite Rauschstufe und Eiskrusten-Detail waren nicht abschaltbar → behoben |
| Gletscher/Eisspitzen | `hoth_ice.gdshader`: 4 Eisschichten, Reifspitze, harter Fresnel-Rand, Rücklicht | gut; tote `hash21`-Hilfsfunktion entfernt, Randstufe über `detail` schaltbar |
| Straße | `hoth_road.gdshader`: matte Fahrbahn, eingelassene Leuchtbänder | unverändert, unauffällig |
| Himmel/Weltraum | `hoth_sky.gdshader`, `space_planet.gdshader` (objektfeste Facetten, kein `TIME` in Hash – Flacker-Regel) | unverändert; Planet in der Aufnahme stabil |
| Licht/Atmosphäre | `HothEnvironment`: kalte Sonne, Fülllicht, ACES, Kontrast 1,10/Sättigung 1,12, Glow, exponentieller Dunst, SSAO; **neu: SSIL** | Beleuchtung war der schwächste Punkt (kein indirektes Streulicht) → SSIL ergänzt |
| Figuren | `CharacterRig`-Skelett + `CharModels`/`CharacterAnim` (Klone, Anakin), `ahsoka_rig.gd`; Stufenmodelle aus dem Skill Tree | unverändert; Tests `test_tower_models`, `test_character_overhaul`, `test_visual_design` grün |
| Gegner | Sturmtruppler/Kommandant, AT-ST, AT-AT (`enemy_model_*.gd`, `EnemyVisual`)-Compass-Gang mit Bodenkontakt, AT-AT-Hals/Kragen | unverändert; Tests `test_enemy_models`, `test_enemy_gait_and_atat_neck` grün |
| Echo Base / Umgebung | `echo_base.gd`, `hoth_terrain.gd` (Gelände, Felsen, Eiskristalle, Schneewehen), `hoth_world.gd` (Straße, Gletschertor, Sternenzerstörer, Snowspeeder, Himmelsgefecht) | unverändert; in den Aufnahmen sauber |
| Effekte | `combat_fx.gd`, `fx_explosion`, `fx_hit`, `fx_scorch`, Projektile, Lichtschwerter, SnowOverlay | unverändert; Mengen über Partikel-/Schnee-Optionen steuerbar |

Die vorhandenen Belege und Budgets (Dreiecke, Silhouetten, Materiallogik) stehen in
`docs/ABSCHLUSSBERICHT_VISUAL.md` und `docs/ABSCHLUSSBERICHT_CHARACTER_OVERHAUL.md`; die
zugehörigen Tests sind Teil des Gesamtlaufs (391/391 grün). Hochwertige Modelle wurden
nicht grundlos neu gebaut.

## 2. Verbesserungen in dieser Runde

### 2.1 Indirektes Licht (SSIL) – neue Beleuchtungsqualität
- `HothEnvironment._apply_environment_graphics()` setzt `Environment.ssil_enabled` sowie
  `ssil_radius`, `ssil_intensity`, `ssil_sharpness`, `ssil_normal_rejection` je Stufe
  (Niedrig 3,0 / 0,6 / 0,94 / 0,90 · Mittel 4,0 / 0,9 / 0,96 / 0,95 · Hoch 5,0 / 1,15 /
  0,98 / 1,0).
- Profile: Mittel = Niedrig, Ultra = Hoch; Sehr niedrig/Niedrig/Hoch = Aus. **Hoch bleibt
  das bisherige Bild** (Standard unverändert), Ultra gewinnt weiches Streulicht in
  Schattenbereichen hinzu, Mittel bekommt eine leichte Portion.
- Abschaltbar über „Indirektes Licht (SSIL)" im Tab Grafikqualität; Kosten: siehe
  `docs/PERFORMANCE_AUDIT.md` §7.3.

### 2.2 Gelände- und Eis-Oberflächenmuster
- `hoth_snow.gdshader`: neues `uniform float detail = 1.0`. Bei 1 (Hoch) exakt bisheriges
  Ergebnis (zwei Wehen-Rauschfelder, Eiskrusten aus zwei Feldern). Bei 0 (Niedrig) nur ein
  Wehenfeld und eine einzelne Krustenabfrage mit Mittelwert-Ausgleich (0,175): Farben,
  Malstufen, Kämme und Grundformen bleiben, eine komplette `vnoise`-Auswertung (4 Hashes)
  entfällt pro Pixel.
- `hoth_ice.gdshader`: `uniform float detail = 1.0`; Hoch = harter Facetten-Rand wie
  bisher, Niedrig = weicherer, günstigerer Rand (`fres * 0,75`). Ungenutzte `hash21`-
  Funktion entfernt.
- `scripts/core/material_quality.gd`: `apply_surface_detail()` fasst jetzt hardsurface-,
  `hoth_snow`- und `hoth_ice`-Materialien (MeshInstance3D, MultiMeshInstance3D,
  GPUParticles3D). Damit wirkt „Oberflächenmuster: Niedrig" (Profil Sehr niedrig/Niedrig)
  auch auf das Gelände und die Eiskristalle – wie im Panel beschrieben.

### 2.3 Einstellungsoberfläche (visuell geprüft)
- Neues Auswahlfeld SSIL im Tab Grafikqualität, neuer Schalter „Lebensbalken anzeigen" im
  Tab Gameplay, 4× im Starttempo; Profilhinweise angepasst; Hinweisliste „Nicht verwendet"
  nennt nur noch SSR, volumetrischen Nebel, DoF und LOD.
- Aufnahmen `05`–`07` bei 2560×1440 angesehen: keine abgeschnittenen Texte, keine
  Überlappungen, Scrollliste funktioniert wie zuvor.

### 2.4 Nicht geänderte, bewusst geprüfte Bereiche
- Hauptmenü-Kulisse (Sternenzerstörer, Venator, Jäger-Echelon, Planet): unverändert; in
  der Aufnahme sauber, keine Z-Fighting-/Transparenz-Auffälligkeiten im Standbild.
- Hoth-Welt (Schnee, Eiskristalle, Felsen, Straße, Echo Base, Gletschertor), Figuren,
  Gegner inkl. AT-AT, Effekte: keine Modell-/Shader-Änderung nötig; die Aufnahmen `02`–`04`
  zeigen ein stimmiges Bild ohne sichtbare Lücken oder Artefakte.
- Partikelmengen, Schneefall, Glow, Nebel: bereits über echte Optionen steuerbar
  (`docs/SETTINGS_REFERENCE.md`), keine neuen Partikelsysteme nötig.

## 3. Visuelle Prüfung (2560×1440, echtes Fenster)

Aufgenommen mit `tmp_work/qa_shots.gd` (Hauptszene, Fenster 2560×1440, Profil Hoch,
`get_texture().get_image()`) und `tmp_work/qa_victory.gd` (Sieg-Overlay), alle neun Bilder
angesehen:

| Aufnahme | Geprüft | Befund |
|---|---|---|
| `01_main_menu` | Planet, Schiffe, Jäger-Formationen, Menü-Dock, Schriften | stabil, scharf, keine Artefakte |
| `02_gameplay_wave` | Schnee/Eis, Echo Base, 8 Türme, Lauf-Figuren, HUD, Docks | sauber, keine Überlappung |
| `03_battle_mixed` | 16 Türme, 44 Gegner, AT-ST, HUD | sauber, Effekte verdecken das Feld nicht |
| `04_boss_wave` | Bossleiste, AT-AT, Welle 10, HUD | Bossleiste korrekt, AT-AT vollständig |
| `05_settings_quality` | Profil, Hinweis, Regler, neues SSIL-Feld (gescrollt) | kein Text abgeschnitten |
| `06_settings_advanced` | Glow, Nebel, Textur, Aniso, Partikel, Schnee | sauber |
| `08_defeat` | Niederlage-Overlay, Statistik, Knöpfe | sauber, lesbar |
| `07_settings_gameplay` | neuer Lebensbalken-Schalter, 4×-Auswahl | sauber, kein Überlapp |
| `09_victory` | Sieg-Overlay „Echo Base hält!“, Statistik, HUD, AT-AT im Hintergrund | sauber, gut lesbar |

## 4. Bekannte visuelle Einschränkungen

- **Keine neuen Modelle/Texturen:** Der Auftrag verlangt Verbesserung der vorhandenen
  Identität, keine Neuerstellung; die vorhandenen Modelle sind bereits durch frühere
  Runden und Tests abgesichert. In dieser Runde wurden daher gezielt Beleuchtung und
  Oberflächen-Detailpfade verbessert statt Modelle umzubauen.
- **`texture_filter`** wirkt nur auf `BaseMaterial3D`-Materialien (Partikel, Glow,
  Hilfsflächen); Shader-Sampler (hardsurface, Gelände, Eis, Himmel) tragen feste
  Filterhinweise im Shader und bleiben unverändert.
- **SSIL** ist bildschirmbasiert und damit von der Kameraansicht abhängig (typisch für
  SSIL); es ersetzt keine echte globale Beleuchtung.
- **Niedriges Oberflächenmuster** ist eine bewusste Vereinfachung (keine zweite
  Rauschstufe/Kantenstufe); es wurde über Shader-Parameter und Tests belegt, aber nicht
  pixelweise gegen Hoch gedifft.
- **Mehr-Frame-Prüfung des Hauptmenü-Planeten** und **Nahaufnahmen** fanden in dieser
  Runde nicht erneut statt (Shader/Modelle unverändert; frühere Runden haben beides
  dokumentiert geprüft).

## Runde 10 (25.12.2026) – erneute Sichtprüfung bei 1920 × 1080

- **Hauptmenü/Planet:** über 10 s im Fenster beobachtet, Aufnahme `01_hauptmenue_planet.png`;
  keine Flackern-/Pop-in-/Shader-Artefakte im Screenshot-Verlauf gefunden.
- **Einheiten:** alle vier als Nahaufnahme geprüft (`04_…`–`07_…`). Anakin-Kleidung war
  fast schwarz und wurde in `char_models.gd` (`build_anakin`) aufgehellt (Robe 0.155/0.105/0.065,
  Tunika 0.31/0.225/0.135, Tabard 0.25/0.18/0.105, Hose 0.075/0.066/0.064) und neu
  aufgenommen. Keine Modelllücken/Clippings an Rüstung oder Waffen in den Aufnahmen.
- **Gegner:** Sturmtruppler, AT-ST, AT-AT in Gameplay-Szene geprüft (`08_…`–`10_…`);
  Gelenke/Größenverhältnisse unauffällig, AT-ST/AT-AT stehen korrekt auf dem Gelände.
- **Welt/Effekte:** Echo-Base-Übersicht (`02_…`), Artillerie-Explosion mit Treffer und
  Schadenszahl (`11_…`), laufende Welle (`16_…`, `17_…`); konsistenter Stil, keine
  schwachen oder unfertigen Bereiche gefunden, daher keine Material-/Deko-Änderungen.
- **UI/Skill Tree:** neu gestaltetes HUD, Rucksack, Platzierung, Auswahl, Pause, Sieg,
  Niederlage und fünf Skill-Tree-Aufnahmen angesehen (Details: `docs/QUALITAETSRUNDE_2026-12.md`).
  Dabei wurde die von der Detailkarte verdeckte Zweigbeschriftung gefunden und behoben.
- **Belegbilder:** `docs/screenshots/runde10_1920x1080/` (24 PNG, alle 1920×1080, `.gdignore`).
- **Grenzen:** Nahaufnahmen zeigen die Einheiten in der Spielwelt (kein Studio-Hintergrund);
  Animationen wurden nicht als Video, sondern über Screenshots/Standbilder beurteilt.
