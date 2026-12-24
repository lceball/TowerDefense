# AGENTS.md – Star Fight (Godot 4.8)

Verbindliche Leitlinien für alle Änderungen an „Star Fight“ (vormals „Echo Base – Schlacht von Hoth“).
Kurzfassung: **Gameplay bleibt, Optik folgt dem globalen Stil „Stylized Low-Poly Sci-Fi“ (jeder Planet mit eigener Palette; die Eiswelt Hoth behält ihre Eistöne), jede Änderung wird getestet und im echten Fenster geprüft.**

## 1. Technische Rahmenbedingungen

- Engine: **Godot 4.8 Stable**, Sprache **GDScript**, Renderer **Forward+**, native Godot-Systeme (Controls, Node3D, SurfaceTool, GPUParticles3D, Shader). Keine Fremd-Engines, keine Plugins, keine externen Assets.
- Zielplattform: Windows-Desktop. `project.godot`: 1280×720 Fensterbasis, Stretch `canvas_items` / `expand` (logisches UI-Raster 1280×720, skaliert auf 1920×1080, 2560×1440 …).
- Projektstruktur:
  - `scripts/core/` – Spielwerte und Regeln (`game_data.gd`, `combat.gd`, `economy.gd`, `targeting.gd`, `placement_rules.gd`, `wave_manager.gd`, `node_pool.gd`, `projectile_pool.gd`) sowie die Multi-Planeten-Architektur (`campaign_data.gd` = `CampaignData` mit Registrierung von Planeten/Leveln, globalen Einheiten, Gegnerzuordnungen, Kosmetik-Slots; `campaign_progress.gd` = `CampaignProgress`). **Werte, Wellen, Formeln und Platzierungsregeln nur ändern, wenn es der Auftrag ausdrücklich verlangt.**
  - `scripts/audio/` – Soundsystem (`audio_defs.gd` = Busse, 60 Ereignisse, Schleifen, Musik, Umgebung; `audio_manager.gd` = Pools, Prioritäten, 3D, Ducking, Crossfade, UI-Automatik). Alle 109 Klänge unter `assets/audio/` sind Eigenproduktionen aus `tools/audio_synth/` (C#-Synthesizer, keine Fremd-Assets); Regeln und Nachweise: `docs/AUDIO_SYSTEM.md`.
  - `scripts/game/` – `game.gd` (Zustände, Eingabe, Dialoge), `camera_rig.gd` (Menü-, Orbit- und Kampfkamera).
  - `scripts/entities/` – Türme (`tower.gd`, `tower_visual.gd`, `ahsoka_rig.gd`), Figuren-Rig und Modelle (`character_rig.gd` = `CharacterRig`, `char_models.gd` = `CharModels`, `character_anim.gd` = `CharacterAnim`), Gegner (`enemy.gd`, `enemy_visual.gd`, `enemy_model_*.gd`), Projektile, Effekte (`combat_fx.gd`, `fx_*.gd`).
  - `scripts/world/` – Hoth-Welt (`hoth_world.gd`, `hoth_terrain.gd`, `echo_base.gd`, `sky_speeder.gd`, `hoth_weather.gd`), Weltraum-Menü (`space_backdrop.gd`, `space_fighter.gd`, `star_destroyer.gd`), Bausteine (`hoth_geometry.gd`, `surface_library.gd`, `visual_style.gd`).
  - `scripts/ui/` – Menüs, HUD, Handbuch, Pausenmenü, Kampagnenbildschirm (`campaign_screen.gd`), Design-Tokens (`ui_style.gd`).
  - `shaders/` – `hoth_sky.gdshader`, `hoth_snow.gdshader`, `hoth_ice.gdshader`, `space_planet.gdshader`, `hardsurface*.gdshader`, `hardsurface.gdshaderinc`, `flag.gdshader`, `shield*.gdshader`.
  - `tests/` – Headless-Testsuiten (`test_runner.gd` sammelt automatisch alle `tests/test_*.gd` außer `test_case.gd`/`test_runner.gd`).
  - `scenes/` – `main.tscn`, Welt-, Turm-, Gegner-, Projektilszenen.
  - `docs/screenshots/` – historische und aktuelle Belegbilder.
- Spielfiguren: **vier Einheiten** `clone_trooper`, `clone_heavy`, `ahsoka`, `anakin` (`GameData.TOWER_ORDER`), je drei Stufen. Gegner: `stormtrooper` (Variante 1 = Kommandant), `atSt`, `atAt`. Zehn Originalwellen.
- Einstellungen liegen in `user://settings.cfg`. **Tests, Aufnahmen und Benchmarks setzen immer `EB_SETTINGS_PATH`** auf eine eigene Datei und fassen die echte Datei des Nutzers nicht an.

### Befehle (Git Bash, Godot-Pfad ggf. anpassen)

```bash
GODOT="/c/Users/FynnKubat/Downloads/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe"

# Vollständiger Headless-Testlauf (Exit 0 = alle grün)
EB_SETTINGS_PATH="$TEMP/eb_settings_test.cfg" "$GODOT" --headless --path . --script res://tests/test_runner.gd

# Headless-Smoke-Test der Hauptszene (150 Frames, 0 Fehler erwartet)
EB_SETTINGS_PATH="$TEMP/eb_settings_smoke.cfg" "$GODOT" --headless --path . --quit-after 150 res://scenes/main.tscn

# Fensterlauf
"$GODOT" --path . res://scenes/main.tscn
```

- Keine `git commit`/`push` ohne ausdrücklichen Auftrag. Temporäre Skripte/Aufnahmen gehören in einen Temp-Ordner (z. B. `tmp_work/`, das unter `res://` liegt und deshalb am Ende **komplett** gelöscht wird, inklusive `.import`-Dateien).
- Godot-Prozesse, die hängen, nur gezielt beenden (`taskkill //F //IM "Godot_v4.8-stable_win64.exe"`).

## 2. Verbindlicher Grafikstil: „Stylized Low-Poly Sci-Fi“

Globaler Stil des gesamten Spiels: hochwertige, stilisierte Low-Poly-Geometrie mit bewussten Silhouetten, sauberen Proportionen, sichtbaren Facetten, einheitlicher Material- und Lichtqualität und guten Leuchtakzenten. „Eis & Stahl“ ist **kein** globaler Stilbegriff mehr, sondern nur die visuelle Ausprägung der ersten Eiswelt (Hoth).

- **Ein Stil, viele Planeten:** Alle Planeten gehören zur selben Designsprache (Modellqualität, Formensprache, Facetten, Materiallogik). Jeder Planet erhält später eigene Palette, Materialien, Licht, Himmel, Atmosphäre, Gelände, Objekte, Architektur und Deko. Keine fest codierten Schnee-/Eis-Annahmen in globalen Systemen; keine Welt darf wie eine Kopie der Eiswelt aussehen.
- **Eiswelt Hoth:** kalte, helle Eistöne (Blau ≥ Rot) für Schnee/Eis, dunkle Blau-/Schiefertöne für Schatten und Fahrbahnen; bleibt die einzige aktuell registrierte und spielbare Welt.
- **Multi-Planeten-Registrierung:** Planeten und Level werden ausschließlich in `CampaignData` registriert (Planet: `id, name, biome, subtitle, seed, icon_kind, palette, lighting, atmosphere, weather, enemy_types, levels, cosmetic_theme`; Level: `id, name, subtitle, seed, biome, map, waves, objectives`). `CampaignData.validate()` prüft die Verweise (Planet→Level, Wellen, Gegnertypen).
- **Kampagnenoberfläche:** zeigt **nur** registrierte, spielbare Inhalte. Keine Platzhalter, keine gesperrten Karten, keine „Coming Soon“- oder „freigeschaltet“-Texte, keine nicht vorhandenen Planeten (Tests: `tests/test_campaign_architecture.gd`, `tests/test_campaign_screen.gd`).

### 2.1 Globale Einheiten, planetenspezifische Gegner, Kosmetik

1. **Globale spielbare Einheiten:** `clone_trooper`, `clone_heavy`, `ahsoka`, `anakin` (`CampaignData.GLOBAL_UNITS = GameData.TOWER_ORDER`). Identität, Mechanik, Angriff, Fähigkeiten, Werte, Kosten, Upgrades und Zielauswahl sind global und auf allen Planeten gleich. Für neue Planeten keine spielmechanischen Kopien bauen.
2. **Kosmetische Varianten (nur vorbereitet, nicht erzeugt):** `CampaignData.unit_cosmetic(planet, unit)` / `cosmetic_theme(planet)` liefern den Platzhalter-Slot für planetenspezifische Anpassungen (z. B. Farben, Ausrüstungsdetails). Die aktuelle Eiswelt nutzt überall leere Themes = bestehende vier Charakterdesigns.
3. **Planetenspezifische Gegner:** `CampaignData.enemy_types_for(planet, level)` / `waves_for(...)` / `objective_for(...)` liefern die Gegner und Wellen je Level. Neue Gegner erfordern einen ausdrücklichen Auftrag und werden nur über diese Zuordnung eingebunden.
4. **Grenzen:** Ohne ausdrücklichen Auftrag **keine neuen Planeten, keine neuen Level/Karten, keine zusätzlichen Gegner, keine neuen Einheiten oder Einheitenvarianten**. Die bestehende Eiswelt bleibt die einzige vollständige Welt; Gegner der Eiswelt bleiben Sturmtruppler (inkl. Kommandant), AT-ST, AT-AT.

### 2.2 Stiltypische Gestaltungsregeln (Hoth)

- **Formensprache:** Jedes Modell hat eine erkennbare Silhouette, bewusste Proportionen und eine Hierarchie aus Kernform, Sekundärform (Panzerplatten, Rucksäcke, Schilde, Stiefel, Helmkämme) und Kleinteilen (Riemen, Antennen, Leuchten, Nieten). Keine zufällig zusammengesetzten Würfel/Kugel/Zylinder-Stapel.
- **Facetten:** Flache Normalen je Dreieck, sichtbare Kanten durch Licht/Schatten. Große Flächen werden in mehrere Facetten oder Platten gegliedert.
- **Kugeln & Rundungen:** Kuppeln, Helme, Deko-Kugeln über `add_sphere` (segmentiert). **Planeten und Monde** über `add_icosphere` (gleichmäßige Dreiecke, keine Längen-/Breitengrad-Streifen). Kampagnen-Planetenbilder zeichnen dieselbe Ikosaeder-Geometrie als flache Dreiecksfacetten.
- **Farbpalette (Eiswelt Hoth):** Kühle, helle Eistöne (Blau ≥ Rot) für Schnee/Eis, dunkle Blau-/Schiefertöne für Schatten und Fahrbahnen, Gunmetal/Stahl für Technik, weiße Klonrüstung mit Truppfarbe (501st Blau, 212th Orange), Jedi in Braun/Tabak, Imperium in hellem Grau. Akzente nur als Energie-/Lichtfarben (Cyan, Amber, Klingenfarben) und Fraktionsfarben (Rebellen-Rot/Gold). Keine Bonbon-Farben, keine fotorealistischen Texturen. Andere Biome nutzen eigene, dokumentierte Paletten im selben Stil.
- **Materialien:** Alles Farbige läuft über Vertexfarben im `hardsurface`-Shader (`SurfaceLibrary.create(preset, overrides)`), der Platten, Nieten, Kantenlicht, Schnee auf Oberseiten und prozedurale Farbvariation liefert. Presets: `tower walker trooper clone_armor jedi_cloth jedi_skin concrete base_metal wood snow snow_bank rock mountain ice_chunk ice_trim post hull_sd hull_venator hull_stripe fighter speeder shell`. Leuchtteile (Klingen, Statuslichter, Mündungsfeuer) sind eigene `StandardMaterial3D` mit Emission auf eigenem Mesh (`*Glow`).
- **Beleuchtung & Atmosphäre:** Kalte Sonne + kühles Fülllicht, weiche PCF-Schatten, Glow, SSAO, Dunst, ACES-Tonemapping. Himmel in ruhigen Farbzonen mit weichen Übergängen (keine harten „Decken“-Kanten), Weltraum-Nebel in klaren Flachstufen, Sterne rund und winkeltreu.
- **Effekte:** Stilisierte, kurze Blitze/Funken/Explosionen mit klarer Farblogik (Blaster bernstein/rot, Ionenschuss cyan, Ahsoka grün, Anakin blau), Schneestaub und Rauch als weiche, aber begrenzte Low-Poly-Partikel.
- **Verboten:** Platzhaltermodelle, einfarbige „Plastik“-Flächen, unpassende Farben, Mischung aus Fototextur und Stilgrafik, übertriebene Details ohne Silhouettenwirkung.

## 3. Zentrales Designsystem im Code

| Baustein | Datei | Zweck |
|---|---|---|
| Farb- & Regelwerk | `scripts/world/visual_style.gd` | Palettenkonstanten, `palette()`, `POLY_BUDGET`, `is_cool_ice()`. Neue Assets nutzen diese Farben (oder eine bewusste, dokumentierte Ableitung). |
| Geometrie-Werkzeuge | `scripts/world/hoth_geometry.gd` | `begin()`, `commit()`, `add_tri`, `add_quad`, `add_box`, `add_box_basis`, `add_cyl`, `add_sphere`, `add_icosphere`, `icosphere_triangles`, Spezial-Meshes (Ring, Pfad, Felsen, Eisspitze, Schüssel, Fahne); `active_bone` schreibt Knochenindex/Gewicht je Vertex für geskinnte Figuren. Alle Helfer erzeugen **flache Normalen** und korrekte Wicklung. |
| Figuren-Rig & Animation | `scripts/entities/character_rig.gd`, `char_models.gd`, `character_anim.gd` | `CharacterRig`: `Skeleton3D` + Rigid-Skinning, 20 Standardknochen + Extras, `apply()`, `attach_mesh()`. `CharModels`: Baupläne für Klone (501st/212th, Stufe 1–3), Anakin (Stufe 1–3) und Lichtschwertgriff. `CharacterAnim`: Posen für Klone und Anakin (Hiebe, Wurf, Rückstoß). Ahsoka nutzt weiter `ahsoka_rig.gd`. |
| Materialbibliothek | `scripts/world/surface_library.gd` | Shader-Materialien mit Presets (Platten, Schnee, Rauheit, Glanz). Materialien werden geteilt, nicht pro Instanz neu gebaut. |
| UI-Tokens | `scripts/ui/ui_style.gd` | Farben (`BG`, `PANEL`, `ACCENT`, `CREDITS`, `LIVES`, `WAVE`, …), Schriften, Abstände, `build_theme()`, `attach_motion()`. |
| Himmel/Weltraum | `shaders/hoth_sky.gdshader`, `shaders/space_planet.gdshader` | Hoth- und Weltraumhimmel, Eisplanet. **Planetenflächen dürfen nie aus zeitabhängigen Größen (z. B. `TIME` in einer Facetten-ID oder in einem Hash) berechnet werden** – Facettenfarbe, Polkappen und Wolken hängen nur von objektfester Normale/Position ab; `TIME` darf nur weich und stetig pulsieren. Sonst springt die Oberfläche bei jeder Drehung (Flacker-Bug, behoben). |
| Kampagne / Architektur | `scripts/core/campaign_data.gd`, `scripts/core/campaign_progress.gd` | Registrierung von Planeten/Leveln, globalen Einheiten, Gegner-/Wellenzuordnung, Kosmetik-Slots, Fortschritt. `CampaignScreen` liest ausschließlich hieraus. |

### Geometrie-Regeln

- Polsterwerte (Dreiecke, gesamt): Figur ≤ 9 000, AT-ST ≤ 12 000, AT-AT ≤ 20 000, Großschiff ≤ 30 000, Jäger ≤ 5 000, Requisite ≤ 2 500, Planet 1 280 (Eisplanet) / 320 (Mond). Siehe `VisualStyle.POLY_BUDGET`.
- Figuren werden prozedural in `HothGeometry.begin()`-Streams gebaut (ein Solid-Stream je Material, ein Glow-Stream) und als `Head/HeadSolid`, `Head/DetailSolid`, `Head/HeadGlow` (Jedi zusätzlich `Head/SkinSolid`, Klone ohne Haut-Mesh) montiert. Klone und Anakin sind geskinnte `CharacterRig`-Figuren (`Head/Rig0..2` bzw. `Head/Rig`, Meshes mit `skin` und `skeleton`-Pfad am Skelett; Sichtbarkeit/Testnamen bleiben erhalten), Ahsoka bleibt beim eigenen Rig. Waffen stecken in `Head/BarrelN` mit `Rifle`, `RifleGlow`, `Muzzle` und `Muzzle/MuzzleFlash`; Klingen in `Blade` (Jedi zusätzlich `Hilt`).
- Prozedurale Animationen laufen in `advance(delta)`/`_process` über die Posen von `CharacterAnim` bzw. `ahsoka_rig.gd`/`enemy_visual.gd`: bildratenunabhängig, weiche Blends zwischen Zuständen, in Idle ruhen die Beine des Sturmtrupplers (`LegL.rotation.x = 0`). Gameplay-Positionen werden nie durch Posen verändert.
- **Gegnerlauf (Compass-Gang mit 3-Gelenk-Bein und Bodenkontakt):** Jedes Bein besteht aus Hüfte → Knie/Schienbein → eigenem Fußteil mit Knöcheldrehpunkt (`FootL/FootR` beim Sturmtruppler und AT-ST, `FootFL/FR/BL/BR` beim AT-AT; als eigenes Teil unter dem Knie/Schienbein gebaut, Vertexversatz über `EnemyGeo.part_shifted()`). Das Standbein bleibt gestreckt, der Standfuß liegt flach (Neigung ≈ 0 im Mittelteil der Standphase); nur Aufsetzen (Ferse) und Abstoßen (Spitze) rollen über die Fußkante (`GAIT_HEEL_STRIKE`, `GAIT_TOE_OFF`, `GAIT_ROLL_LEAD`). Im Schwung beugt das Knie (`GAIT_KNEE_LIFT`) und der Knöchel gleicht so aus, dass der Fuß waagerecht bleibt. Nach jeder Pose setzt `_apply_ground_contact()` die Wurzelhöhe so, dass der tiefste Punkt aller Fuß-Mesh-Ecken exakt auf y = 0 liegt – kein Fuß dringt in den Boden ein, in jedem Frame steht ein Fuß auf dem Boden. Hüftamplituden `GAIT_HIP_AMP` / `GAIT_HIP_THIRD`; `MOVE_BLEND_RATES` blendet Idle↔Lauf typabhängig. AT-AT läuft als Diagonaltrott (Paar A vorn links/hinten rechts, Paar B gegenphasig). Neue Fußteile immer in `_setup_foot_contacts()` und `LEG_CHAINS` der Tests eintragen; Änderungen an der Laufmechanik immer über `tests/test_enemy_gait_and_atat_neck.gd` absichern (u. a. `test_all_enemy_feet_never_sink_and_stay_in_contact_while_walking` mit echten Mesh-Vertices).
- **AT-AT-Hals:** Kopf, Hals und Kragen sind so gebaut, dass der Hals im Rumpfkragen wurzelt, tief in den Kopfkörper reicht und an jeder erlaubten Kopfdrehung (`NECK_PITCH_LIMIT 0.15`, `NECK_YAW_LIMIT 0.14`, `NECK_ROLL_LIMIT 0.03` in `enemy_model_atat.gd`) die dunkle Blende im Kragenmund abdeckt. Keine Animation darf diese Grenzen überschreiten (auch nicht im Tod); die Animations-Konstanten in `enemy_visual.gd` leiten sich aus den Modellkonstanten ab.
- Lokale Achsen: Figur schaut nach **−Z**, oben ist **+Y**, Figuren stehen auf y = 0 der Plattform.
- Upgrades müssen **sichtbar** sein: Stufe 2 und 3 ergänzen Geometrie oder Ausrüstung (nie nur Farbe). Für jede Einheit gilt: Vertexzahl Stufe 3 > Stufe 2 > Stufe 1 (`tests/test_visual_design.gd`).
- Wiederkehrende Teile (Ringe, Felsen, Eisspitzen, Schüssel, Fahne) kommen aus wiederverwendeten Mesh-Buildern bzw. MultiMesh, nicht aus Einzelanfertigungen je Instanz.

## 4. Anforderungen an neue oder überarbeitete Assets

1. **Erst analysieren:** bestehendes Modell, Maße, Pivot, Material, Animation und Tests lesen.
2. **Bauen:** mit `HothGeometry`-Helfern und `SurfaceLibrary`-Presets; Farben aus `VisualStyle`; Details nur, wo sie die Silhouette oder aus der Spielkamera lesbar sind.
3. **Animieren:** prozedural in der Figurenklasse (`advance(delta)`/`_process`), bildratenunabhängig, mit klaren Zuständen (Idle, Lauf, Angriff, Treffer, Tod) und fließenden Übergängen. Keine Gliedmaßen im Boden, keine Positionssprünge, keine `create_timer`-Ketten für Kernanimationen (Pausen-Timer mit `ignore_time_scale = true`).
4. **Einbauen:** Pool-/Knotenstruktur und öffentliche API (`configure`, `get_barrels`, `get_visual`, `play_fire`, …) erhalten.
5. **Prüfen:** Tests ergänzen/anpassen, Screenshot im echten Fenster bei 2560×1440 (Gameplay-Kamera und Nahaufnahme), bei größeren Änderungen Performance messen. Neue Figurenteile hängen an `CharacterRig` (bzw. Ahsokas Rig) und werden über `CharModels`/`CharacterAnim` gebaut und bewegt.
6. **Dokumentieren:** `PROJECT_STATUS.md` fortschreiben.

## 5. UI-Regeln

- Nur native Godot-Controls mit `UIStyle`-Theme und `GlassStyleBox`-Docks (dunkles Glas, feine Rahmen, oberer Akzentbalken, weiche Schatten). Farben und Formen aus `UIStyle`, keine Einzel-Farbwerte im UI-Code.
- Logisches Raster 1280×720; Docks nutzen Anker und feste Maximalbreiten. Bei 1280×720, 1920×1080 und 2560×1440 dürfen Elemente weder überlappen noch abgeschnitten werden oder das Spielfeld unnötig verdecken.
- Jeder Button hat Hover-, Fokus-, Gedrückt- und Deaktiviert-Zustand; Bewegung über `UIStyle.attach_motion` (dezent, achsenparallel).
- Klick-Schutz: `HUD.is_pointer_over_ui` muss in Eingabepfaden respektiert werden – UI-Klicks dürfen nie Türme platzieren, die Kamera ziehen oder Credits kosten.
- Schriftgrößen: Fließtext ≥ 13 px (bei 1280×720), Beschriftungen ≥ 11 px, Werte 18–20 px. Kontrast: heller Text auf dunklem Glas, Zustände zusätzlich über Farbe + Symbol/Text.
- Icons werden prozedural gezeichnet (Image/`_draw`), niemals als unscharfe Fotodateien. Für das HUD gelten `UIIcon` (`scripts/ui/ui_icon.gd`, 24 Vektor-Icons) und `UnitPortrait` (`scripts/ui/unit_portrait.gd`); keine Unicode-Symbole als Ersatz.

### 5a. UI/UX-Regeln (Overhaul 12/2026)

- **Einsatzrucksack (Hover-Menü, Runde 2):** Geschlossen ist nur der kompakte Tab (70×96) sichtbar; das Panel (576×225, vier Karten 132×156) öffnet per Hover und heftet sich per Klick auf den Tab an (`is_backpack_pinned()`; zweiter Klick löst die Anheftung). Der Hover-Bereich ist die Vereinigung aus sichtbarem Tab und sichtbarem Panel, je 8 px Toleranz; die Schließverzögerung beträgt 190 ms (`HUD.BACKPACK_CLOSE_DELAY_MS`, Vorgabe 150–250 ms) und wird bei Wiedereintritt abgebrochen. Eine aktive Auswahl (`placing`/`placed`) oder Anheftung sperrt das Schließen; Esc, Rechtsklick oder der Kopfknopf „Abbrechen“ heben die Auswahl auf, „Schließen“ schließt sofort und unterdrückt Hover-Wiederöffnen im alten Panelbereich. Details: `docs/UI_UX_OVERHAUL.md` §5/§13.
- **Karten nie deaktivieren:** Einheitenkarten bleiben immer anklickbar (auch bei zu wenig Credits) und zeigen ihren Zustand als Text plus Farbe/Symbol: „Bereit“, „Fehlt N“, „Gesperrt“ oder „Aktiv“. Die Fehlermeldung und die Kostenlogik bleiben in `Game`.
- **Zustandsmaschine:** `closed → open → unit_selected → placing → placed → cancelled`; Historie über `HUD.get_backpack_state_history()`. Pro Frame höchstens zwei Rechteck-Tests (Tab, ggf. Panel), keine Dauer-Tweens; der Tab hat keinen Tooltip. Die Status-Pille im Panel-Kopf und die Hinweiszeile (`get_backpack_status_text()`, `get_backpack_hint_text()`) zeigen den Zustand mit Farbe und Text; „PLATZIERT · NAME“ bleibt während der 420-ms-Bestätigung sichtbar.
- **Kein Einstellungsrad im HUD:** Die Einstellungen laufen im Spiel über das Pausenmenü (Pause-Knopf oben links), P oder Esc ohne Auswahl; `HUD.settings_pressed` gibt es nicht mehr, `get_icon_button("settings")` ist `null`. Die Icon-Leiste enthält nur Ton, Ansicht zurücksetzen, Pause und Hilfe.
- **Trupp-Panel:** Upgrade- und Verkaufsknopf sind nur bei ausgewählter Einheit sichtbar (`_tower_buttons_box`); im Leerzustand bleibt das Panel kompakt und zeigt „Kein Trupp gewählt“ mit `TOWER_IDLE_TEXT`. Hilfe-Panel (392 px, y = 76) und offener Rucksack (ab y = 478) dürfen sich nicht überlappen.
- **HUD-Vertrag zu `Game`:** `HUD.notify_tower_placed()` nach erfolgreichem Bau, `HUD.show_tower_selection(info, upgrade_text, upgrade_enabled, sell_text, sell_enabled)` mit strukturiertem Info-Dictionary (das alte HTML bleibt unter `info["html"]`), `HUD.show_end_overlay(victory, wave, lives, stats)` mit `{credits_earned, kills, towers}`, `HUD.show_boss_bar/update_boss_bar/hide_boss_bar`. Neue HUD-Daten kommen aus echten Spielwerten, nie aus erfundenen Zahlen.
- **Test-Overrides nur in Tests:** `HUD.set_backpack_pointer_override`/`debug_update_pointer` dürfen in Tests genutzt werden, in der echten Fenster-QA nicht.
- **Fenster-QA-Steuerung:** Skriptgesteuerte Maus nur mit `Input.warp_mouse(pos * 2.0)` (2560×1440-Fenster) plus `root.push_input(event, true)` (logische Koordinaten) und Warten, bis `root.get_mouse_position()` am Ziel steht; ohne Warp bleiben Hover und Platzierungsvorschau an der alten Position. Auflösung über `EB_SETTINGS_PATH` und QA-Einstellungsdatei setzen; `user://settings.cfg` bleibt unberührt.

## 6. Performance-Anforderungen

- Bestehende Optimierungen erhalten: Node-Pools (`node_pool.gd`, `projectile_pool.gd`), MultiMesh für Massen-Deko (Verwehungen, Felsen, Eisspitzen, Schneeflocken), geteilte Materialien, Sichtweiten-LOD der Deko.
- Pro Frame keine neuen Meshes/Materialien erzeugen; keine `String`-/Array-Allokationen in Hot Loops (Projektilflug, Turmzielsuche, Animationen).
- Partikelmengen über Einstellungen begrenzt (Schneefaktor, Qualitätsstufe), Partikel mit begrenzter Lebensdauer.
- Schatten nur für nahe, silhouettegebende Objekte; große Kulissen (Sterne, Planet, Hintergrundgipfel) ohne Schattenwurf.
- **Messen statt raten:** Bei sichtbaren oder vermuteten Einbrüchen im echten Fenster bei 2560×1440 messen (FPS, P99-Framezeit, Draw Calls, Primitive). Ziel: stabile 60 FPS im regulären Spielbetrieb; VSync ist standardmäßig aktiv.
- Bekannte Messwerte und Engpässe stehen in `PROJECT_STATUS.md`.

## 7. Qualitätssicherung

- **Tests:** `TestCase`-Basis (`tests/test_case.gd`), eine Suite je System, `before_each`/`after_each` räumen auf (Knoten `free`, `EB_SETTINGS_PATH` zurücksetzen, `Engine.time_scale = 1.0`). Keine Tests entfernen oder aufweichen, um grün zu werden. Neue visuelle Systeme bekommen Prüfungen (Geometrie geschlossen/gleichmäßig, Materialwerte, Upgrade-Sichtbarkeit, Shader-Regressionen, UI-Zustände).
- **Headless-Lauf:** kompletter Testlauf + Smoke-Test müssen fehlerfrei durchlaufen (Exit 0, 0 Fehler im Log).
- **Fensterlauf:** Hauptszene starten, Menüs, Einstellungen, Kampagne, Spielstart, Bauen, alle vier Einheiten, alle Gegnertypen, Welle, Pause, Sieg/Niederlage, Performance. Aufnahmen als echte `get_texture().get_image()`-Screenshots bei 2560×1440 (visuelle QA nur diese Auflösung); Aufnahmen aus dem Editor zählen nicht.
- **Sichtprüfung:** Screenshots wirklich ansehen (Modelle in Gameplay-Kamera und Nahaufnahme, HUD auf Überlappung). Gefundene Mängel beheben und erneut prüfen. Bei bewegten Oberflächen (Planet im Hauptmenü) mehrere Frames im echten Fenster prüfen, nicht nur ein Standbild. Neue oder geänderte Darstellungen immer gegen die Testliste prüfen (u. a. keine Lücke zwischen AT-AT-Kopf, Hals und Rumpf in Idle, Lauf, Treffer und Tod).
- **Ehrlichkeit:** Berichte nur, was tatsächlich ausgeführt wurde. Nicht Geprüftes wird ausdrücklich als solches benannt.
- **Aufräumen:** Temporäre Skripte, Logs, Screenshot-Zwischenstände und `$TEMP`-Testdateien am Ende entfernen; `user://settings.cfg` bleibt unberührt.

## 8. Einstellungs- und Grafik-Regeln (Overhaul 12/2026)

- **Ein Ort für Optionen:** Alle Schlüssel, Standardwerte, erlaubten Werte und die Validierung/Migration stehen in `scripts/settings.gd` (`GameSettings`: `defaults()`, `sanitize()`, `PRESET_KEYS`, `QUALITY_PRESETS`, `load_from_disk()`, `save_to_disk()`, `apply()`, `apply_current()`). Das Panel (`scripts/ui/settings_panel.gd`) hält nur einen Entwurf und sendet `preview_changed`; gespeichert wird ausschließlich in `Game` über `settings.apply(next)` bzw. nach Anzeige-Bestätigung über `settings.save_to_disk()`.
- **Neue Option nur mit allem:** eindeutiger Schlüssel + Standardwert in `defaults()`, Aufnahme in `sanitize()` (inkl. Rückfall bei Ungültigem), Steuerelement im passenden Tab (`OPTION_SETS`/`SWITCH_SECTION`/Slider), echte Anwendung in `Game._apply_runtime()` oder `settings.apply_current()`, Speichern/Laden, und ein Test in `tests/test_graphics_and_settings_overhaul.gd`. Keine dekorativen Schalter; nicht verwendete Effekte (SSIL, SSR, volumetrischer Nebel, DoF, LOD) werden nicht als Option angeboten, sondern im Panel erklärt.
- **Grafikprofile:** Jedes Profil setzt alle `PRESET_KEYS` gleichzeitig. „Hoch“ ist das bisherige Bild und bleibt Standard. Weicht eine Einzeloption ab, wird `quality` automatisch `custom` (`GameSettings.preset_matches`). Anzeige-Optionen und Anisotropie gehören nicht zu den Profilen.
- **Anzeige nur mit Bestätigung:** Auflösung und Darstellungsmodus nie direkt speichern – `Game._on_settings_applied()` aktiviert vorübergehend und öffnet `DisplayConfirmDialog` (10 s, Enter/Behalten, Esc/Zurück, automatische Rückkehr). Fenstergrößen/-positionen sind physische Pixel; `screen_get_usable_rect` ggf. über `GameSettings._physical_rect` umrechnen. UI-Skalierung läuft über `Window.content_scale_factor`, nie über `Viewport.scaling_3d_*` (3D-Renderauflösung).
- **Neustart-Optionen kennzeichnen:** Nur die Anisotropie-Stärke wirkt erst nach Neustart (Projekteinstellung `rendering/textures/default_filters/anisotropic_filtering_level`, gesetzt in `Game._enter_tree()` vor dem Szenenaufbau; Label „(Neustart)“). Andere Optionen wirken live zur Vorschau.
- **Keine Mechanik in Optik-Optionen:** Partikel-, Schnee-, Umgebungsdetail- und Dekorations-Optionen sowie Schadenszahlen/Lebensbalken/Tooltips/Hinweise dürfen Schaden, Treffererkennung, Belohnungen oder Wellen nicht verändern.

## 9. Performance-Regeln (Overhaul 12/2026)

- **Erhaltene Hot-Path-Optimierungen:** Frame-Cache in `Targeting.candidates(tree, group)` mit `Targeting.invalidate_cache()` bei Gegner-`_enter_tree`/`_exit_tree`; Dirty-Check/`pose_cache` in `CharacterRig`; parallele Fußketten-Arrays in `EnemyVisual` (Bodenkontakt affin, Idle-Kurzschluss); vorberechnete Tabellen in `SnowOverlay._build_tables`; Materialparameter nur bei Änderung schreiben. Wer diese Pfade ändert, muss die Mikro-Benchmarks bzw. die zugehörigen Tests (Bodenkontakt, Zielsuche, Snow, Effekte) prüfen.
- **Messen:** 2560×1440, VSync aus, `Engine.max_fps = 0`, 2,5 s Shader-Warmup, echte Hauptszene über `--script` (kein Editor), `RenderingServer.viewport_set_measure_render_time(root_vp_rid, true)` für GPU/CPU-Zeit, `EB_SETTINGS_PATH` für eine eigene Einstellungsdatei. Das Present-Limit der Referenzmaschine (~110 fps, p50 ≈ 9,09 ms) ausdrücklich von echter Rendering-Leistung trennen; leichte Szenarien sind present-limitiert.
- **Keine Allokationen in Hot Loops** (Projektilflug, Zielsuche, Animationen, Schnee-Zeichnen), keine neuen Materialien/Meshes pro Frame; Grafikeinstellungen wirken über die vorhandenen zentralen Wege (`Game.apply_graphics_settings`, `Game._apply_runtime`, `HothWorld.apply_graphics(graphics, high_contrast)`, `SnowOverlay.apply_graphics`).
