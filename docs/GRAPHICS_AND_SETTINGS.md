# Grafik- und Einstellungsreferenz (Star Fight)

Stand: 24.12.2026, aktualisiert 25.12.2026 (Qualitätsrunde: SSIL, Lebensbalken an/aus,
4×-Starttempo, Oberflächenmuster auch für Gelände/Eis) · Godot 4.8 Stable · Forward+ ·
D3D12 · GDScript. Vollständige, maßgebliche Optionsreferenz mit Teststatus:
[`docs/SETTINGS_REFERENCE.md`](SETTINGS_REFERENCE.md); die Tabellen unten sind der
ältere Überblick und wurden an den geänderten Stellen nachgezogen.

Diese Referenz beschreibt **jede** Option des Einstellungsmenüs: Schlüssel, Standardwert,
erlaubte Werte, verwendete Engine-Eigenschaft, Wirkung zur Laufzeit (Live-Vorschau),
Neustartbedarf und bekannte Einschränkungen. Alle Optionen sind an echte Steuerelemente
und echte Engine-Eigenschaften gebunden; es gibt keine dekorativen Schalter.

---

## 1. Speicherung und Laden

- **Datei:** `user://settings.cfg` (ConfigFile). Für Tests/Messungen überschreibt die
  Umgebungsvariable `EB_SETTINGS_PATH` den Pfad; `user://settings.cfg` bleibt dabei unberührt.
- **Format:** fünf Sektionen mit je einem Dictionary-Eintrag:
  - `[graphics] values={...}`
  - `[sound] values={...}`
  - `[keys] keys={...}`
  - `[camera] values={...}`
  - `[gameplay] values={...}`
  - `[a11y] values={...}`
- **Laden:** `GameSettings.load_from_disk()` (in `Game._enter_tree()`, **vor** dem Erzeugen der
  Szene, damit die Anisotropie-Projekteinstellung vor den Materialien gesetzt ist).
  Fehlende, beschädigte oder unbekannte Werte werden von `GameSettings.sanitize()` durch
  Standardwerte ersetzt; eine kaputte Datei setzt auf die vollständigen Standardwerte zurück.
  Alte Spielstände (Kamera-Werte unter `gameplay`, SSAO als `true/false`, fehlende
  Einzeloptionen) werden automatisch migriert.
- **Speichern:** `settings.save_to_disk()` – bei „Übernehmen“ sofort, bei Anzeigeänderungen
  erst **nach Bestätigung** im Anzeige-Dialog.
- **Anwenden beim Start:** Nach dem Laden ruft `Game._ready()` `settings.apply_current()` auf;
  Fenster, FPS-Limit, V-Sync, Audio-Busse, InputMap und Anisotropie werden gesetzt und
  `changed` ausgelöst. `Game._apply_runtime()` wendet daraus alle Grafik-, Kamera-, Gameplay-,
  HUD- und Barrierefreiheits-Optionen an.
- **Zurücksetzen:** „Standardwerte“ im Panel lädt `GameSettings.defaults()` in den Entwurf
  (Vorschau sofort); „Anzeige auf Standard zurücksetzen“ setzt nur Auflösung,
  Darstellungsmodus, V-Sync und FPS-Limit zurück.
- **Live-Vorschau:** Jede Änderung im Panel sendet `preview_changed(draft)`; `Game` wendet
  den Entwurf über `_apply_runtime()` sofort an, ohne zu speichern. „Abbrechen“/Esc stellt
  den gespeicherten Zustand wieder her (inklusive Audio-Vorschau). Auflösung und
  Darstellungsmodus werden erst beim Übernehmen angewendet und danach bestätigt.
- **Neustart-Optionen:** Einzige Option mit Neustartbedarf ist die **Anisotropie-Stärke**
  (Kennzeichnung „(Neustart)“ im Auswahlfeld). Alle anderen Optionen wirken sofort.

### Übersicht der Sektionen

| Sektion | Inhalt |
|---|---|
| `graphics` | Anzeige (Auflösung, Modus, V-Sync, FPS-Limit), Grafikprofil, 12 Profilwerte, Anisotropie |
| `sound` | Master-, Musik-, Effektlautstärke (0–100 %), Stummschaltung |
| `keys` | 16 Tastenbelegungen (Keycodes) |
| `camera` | Empfindlichkeit, Trägheit, Rotations-/Zoomtempo, Achsen-Invertierung |
| `gameplay` | Starttempo, Autostart, Fokus-Pause, Lebensbalken, Schadenszahlen, Bildschirmwackeln, Tooltips, Hinweise, Bestätigungsdialoge |
| `a11y` | UI-Skalierung, reduzierte Bewegung, erhöhter Szenenkontrast |

---

## 2. Grafikprofile (Teil 4)

Profile setzen die 14 Schlüssel in `GameSettings.PRESET_KEYS` gleichzeitig. Weicht eine
Einzeloption ab (oder ändert man eine), wird `quality` automatisch zu `custom`
(„Benutzerdefiniert“) und die Einzeloptionen gelten. Die Auswahl eines Profils schreibt
alle 14 Werte wieder fest. **Nicht** Teil der Profile: Auflösung, Darstellungsmodus,
V-Sync, FPS-Limit (Anzeige), Anisotropie-Stärke (Neustart) und Barrierefreiheit.

| Schlüssel | Sehr niedrig `very_low` | Niedrig `low` | Mittel `medium` | **Hoch `high` (Standard)** | Ultra `ultra` | Benutzerdefiniert `custom` |
|---|---|---|---|---|---|---|
| `aa` | off | off | fxaa | fxaa | msaa4 | Einzelwert |
| `scaling` | 0.5 | 0.67 | 0.85 | 1.0 | 1.25 (Supersampling) | Einzelwert |
| `scaling_mode` | bilinear | bilinear | bilinear | bilinear | bilinear | Einzelwert |
| `shadows` | off | low | medium | high | ultra | Einzelwert |
| `ssao` | off | off | low | off | high | Einzelwert |
| `glow` | false | true | true | true | true | Einzelwert |
| `fog` | low | medium | high | high | high | Einzelwert |
| `texture_filter` | bilinear | trilinear | trilinear | trilinear | aniso | Einzelwert |
| `particles` | low | low | medium | high | ultra | Einzelwert |
| `snow` | low | low | normal | normal | high | Einzelwert |
| `env_detail` | low | low | medium | high | ultra | Einzelwert |
| `decor` | low | low | medium | high | ultra | Einzelwert |
| `enemy_anim` | minimal | reduced | reduced | full | full | Einzelwert |
| `surface_detail` | low | low | high | high | high | Einzelwert |

**„Hoch“ entspricht dem bisherigen Bild** (FXAA, volle 3D-Auflösung, Schatten Hoch mit
4 Stufen bis 95 m, SSAO aus, Glow an, Nebel wie bisher, Trilinear, volle Partikel,
Schnee Normal, volle Umgebungsdetails, Dekoration unbegrenzt, Animationen voll,
Oberflächenmuster hoch). Der Standardstart des Spiels ist unverändert „Hoch“.

Hinweise im Panel erklären jede Stufe (`SettingsPanel.QUALITY_HINTS`); das aktive Profil
steht im Auswahlfeld „Grafikprofil“ auf dem Tab **Grafikqualität**.

---

## 3. Anzeige und Fenster (Teil 5.1)

| Schlüssel | Standard | Werte | Engine / Wirkung | Sofort? |
|---|---|---|---|---|
| `graphics.resolution` | `1360x860` | `available_resolutions()` | `DisplayServer.window_set_size`, zentriert in `screen_get_usable_rect` (Fenstermodus) | Nein – Bestätigungsdialog |
| `graphics.display_mode` | `window` | `window`, `borderless`, `full` | `window`: `WINDOW_MODE_WINDOWED` + Rahmen; `borderless`: `WINDOW_FLAG_BORDERLESS` + Fenstergröße = nutzbarer Bildschirm; `full`: erst Borderless-Flag löschen, dann `WINDOW_MODE_EXCLUSIVE_FULLSCREEN` | Nein – Bestätigungsdialog |
| `graphics.vsync` | `true` | bool | `DisplayServer.window_set_vsync_mode(VSYNC_ENABLED / VSYNC_DISABLED)` | Ja |
| `graphics.fps_limit` | `0` | 0, 30, 60, 90, 120, 144, 165, 240 | `Engine.max_fps` (0 = unbegrenzt) | Ja |

- **Auflösungsliste:** Godot 4.8 liefert über `DisplayServer` keine Bildschirmmodi
  (`screen_get_all_refresh_rates`/Modusliste fehlen). `GameSettings.available_resolutions()`
  bietet daher die üblichen Modi (`1280x720`, `1366x768`, `1600x900`, `1920x1080`,
  `2560x1440`, `3840x2160`), die nicht über der **physischen** Bildschirmgröße liegen,
  plus die native physische Auflösung und immer die Standardgröße `1360x860`.
  Die physische Größe wird als `screen_get_size() × max(screen_get_scale(), 1)` bestimmt,
  weil Windows bei Skalierung (z. B. 133 %) die logische Größe meldet
  (auf dem Referenz-PC: gemeldet 1920×1080, physisch 2560×1440).
- **Sicherheit bei Anzeigeänderungen:** Ändert „Übernehmen“ Auflösung oder
  Darstellungsmodus, wird die neue Anzeige **vorübergehend** aktiviert und
  `DisplayConfirmDialog` erscheint (10 s Frist, „Behalten“ per Knopf oder Enter,
  „Zurück“ per Knopf oder Esc). Erst „Behalten“ speichert dauerhaft. Ohne Bestätigung
  (Zurück oder Zeitablauf) stellt `Game._revert_display_change()` die vorherigen Werte
  wieder her und wendet sie an. Andere Einstellungen (z. B. V-Sync, FPS-Limit) lösen keinen
  Dialog aus. Der Dialog ist auch im Hauptmenü aktiv.
- **Bekannte Einschränkung:** Exklusives Vollbild ist an die native Auflösung des Monitors
  gebunden; die Auflösungsauswahl wirkt im Fenster- und randlosen Modus. Unter Linux/Wayland
  kann exklusives Vollbild vom DisplayServer wie randlos behandelt werden (Godot-Verhalten).

---

## 4. Auflösungs- und Rendering-Skalierung (Teil 5.2)

| Schlüssel | Standard | Werte | Engine-Eigenschaft |
|---|---|---|---|
| `scaling` | `1.0` | 0.5, 0.59, 0.67, 0.77, 0.85, 1.0, 1.25, 1.5 | `Viewport.scaling_3d_scale` (gültig 0,25–2,0) |
| `scaling_mode` | `bilinear` | `bilinear`, `fsr1`, `fsr2` | `Viewport.scaling_3d_mode` = `SCALING_3D_MODE_BILINEAR` (0) / `SCALING_3D_MODE_FSR` (1, FSR 1.0) / `SCALING_3D_MODE_FSR2` (2, FSR 2.2) |

- 125 % und 150 % sind Supersampling (3D intern größer als das Fenster).
- Die 2D-Oberfläche (HUD, Menüs, Einstellungen) wird **nicht** mitskaliert: `scaling_3d_*`
  wirkt in Godot nur auf das 3D-Rendering; die UI bleibt in voller Fensterauflösung.
- **Qualitätsverluste bei niedriger Renderauflösung:** unter 100 % wird das 3D-Bild weicher
  (Bilinear: verwaschen, Texturdetails und Kanten verlieren Schärfe; FSR 1.0/2.2
  rekonstruieren Kanten deutlich schärfer, FSR 2.2 nutzt zusätzlich Bewegungsvektoren und
  kann bei sehr schnellen Kameraschwenks leichte Geisterbilder erzeugen). Die UI bleibt
  scharf. In der Testreihe (siehe `docs/PERFORMANCE_AUDIT.md`) wurde FSR 2.2 bei 67 % und
  85 % gemessen.
- 3D-Skalierung verändert die UI-Skalierung (`a11y.ui_scale`) nicht.

---

## 5. Kantenglättung (Teil 5.3)

| Schlüssel | Standard | Werte | Engine-Eigenschaften |
|---|---|---|---|
| `aa` | `fxaa` | `off`, `fxaa`, `msaa2`, `msaa4`, `msaa8`, `taa` | `Viewport.msaa_3d` (`MSAA_DISABLED/2X/4X/8X`), `Viewport.screen_space_aa` (`SCREEN_SPACE_AA_DISABLED/FXAA`), `Viewport.use_taa` |

- Die Verfahren schließen sich aus: `Game.apply_graphics_settings()` setzt immer alle drei
  Eigenschaften zusammen (FXAA nur bei `fxaa`, MSAA nur bei `msaa2/4/8`, TAA nur bei `taa`).
  Ein Test prüft, dass nie zwei Verfahren gleichzeitig aktiv sind.
- MSAA 8× ist in Godot 4.8 Forward+ auf D3D12 unterstützt, kostet aber deutlich GPU-Zeit
  (Messwerte im Performance-Audit). TAA benötigt Bewegung; im Standbild ist es weicher.
- MSAA und TAA sind mit dem gewählten 3D-Skalierungsmodus kombinierbar; bei FSR 2.2
  arbeitet die Kantenglättung auf dem rekonstruierten Bild.

---

## 6. Texturen und Filterung (Teil 5.4)

| Schlüssel | Standard | Werte | Engine / Wirkung |
|---|---|---|---|
| `texture_filter` | `trilinear` | `bilinear`, `trilinear`, `aniso` | `MaterialQuality.apply_texture_filter(root, level)` setzt auf allen erreichbaren `BaseMaterial3D` (Material-Overrides und Mesh-Oberflächen) `texture_filter` = `TEXTURE_FILTER_LINEAR` (ohne Mipmaps) / `TEXTURE_FILTER_LINEAR_WITH_MIPMAPS` / `TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC`. Sofort, live. |
| `aniso` | `8x` | `2x`, `4x`, `8x`, `16x` | `ProjectSettings` `rendering/textures/default_filters/anisotropic_filtering_level` = 0/1/2/3. **Neustart nötig.** |

- **Anisotropie:** Godot liest die Stärke beim Anlegen der Materialien. `Game._enter_tree()`
  setzt die Projekteinstellung aus der gespeicherten Datei, bevor die Szene Materialien
  erzeugt; eine Änderung im Panel schreibt die Projekteinstellung sofort, wird aber erst
  nach dem Neustart für die Materialien wirksam. Deshalb ist die Auswahl mit
  „(Neustart)“ gekennzeichnet. Die An/Aus-Wahl der anisotropen Filterung steckt in
  `texture_filter = aniso`.
- **Grenzen:** `ShaderMaterial`-Sampler (Himmel, Schnee, einige Spezialeffekte) haben feste
  Filterhinweise im Shader und werden nicht verändert. Texturdateien selbst werden **nie**
  beschrieben oder verändert; die Option ändert nur Filtereinstellungen zur Laufzeit.
  Neu erzeugte Materialien (z. B. neue Türme/Gegner) übernehmen Trilinear/Aniso je nach
  Materialstandard; `MaterialQuality` wird bei jeder Einstellungsänderung erneut über den
  gesamten Baum angewendet.

---

## 7. Schatten (Teil 5.5)

| Schlüssel | Standard | Werte | Engine-Eigenschaften (`HothEnvironment._apply_light_graphics`) |
|---|---|---|---|
| `shadows` | `high` | `off`, `low`, `medium`, `high`, `ultra` | `sun.shadow_enabled`, `directional_shadow_mode`, `directional_shadow_max_distance`, `shadow_blur`, `directional_shadow_fade_start`, `directional_shadow_blend_splits`, `directional_shadow_split_1..3`, `RenderingServer.directional_shadow_atlas_set_size(atlas, true)`, Fülllicht `_fill.light_energy` |

| Stufe | Aktiv | Cascades | Reichweite | Atlas | Filter (Blur) | Fade-Start | Split-Blend | Fülllicht |
|---|---|---|---|---|---|---|---|---|
| `off` | nein | – | – | – | – | – | – | +0,12 |
| `low` | ja | 2 (`SHADOW_PARALLEL_2_SPLITS`) | 56 m | 2048 | 1,5 | 0,80 | aus | normal |
| `medium` | ja | 2 | 74 m | 4096 | 1,5 | 0,82 | an | normal |
| `high` (Standard) | ja | 4 (`SHADOW_PARALLEL_4_SPLITS`) | 95 m | 4096 | 1,5 | 0,85 | an | normal |
| `ultra` | ja | 4 | 120 m | 8192 | 2,0 | 0,90 | an | normal |

- Splits (Bruchstellen der Cascades): low 0,10/0,30/0,50 · medium 0,08/0,25/0,50 ·
  high 0,07/0,20/0,46 · ultra 0,06/0,17/0,40.
- Wirkt sofort zur Vorschau und in der Schlacht. Im Weltraum-Hauptmenü gilt die
  Schattenstufe ebenfalls (Sonne der Raumschiff-Kulisse), das Fülllicht nur auf Hoth.
- `Sun.shadow_enabled` wird zusätzlich in `Game.apply_graphics_settings()` gesetzt.

---

## 8. Ambient Occlusion, Beleuchtung, Post-Processing (Teile 5.6/5.7)

| Schlüssel | Standard | Werte | Engine-Eigenschaften (`Environment`) |
|---|---|---|---|
| `ssao` | `off` | `off`, `low`, `medium`, `high`, `ultra` | `ssao_enabled`, `ssao_radius`, `ssao_intensity`, `ssao_power`, `ssao_detail`, `ssao_horizon` (0,06), `ssao_light_affect` |
| `ssil` | `off` | `off`, `low`, `medium`, `high` | `ssil_enabled`, `ssil_radius`, `ssil_intensity`, `ssil_sharpness`, `ssil_normal_rejection` |
| `glow` | `true` | bool | `glow_enabled` |
| `fog` | `high` | `off`, `low`, `medium`, `high` | `fog_enabled`, `fog_density`, `fog_aerial_perspective`, `fog_sky_affect` |

**SSAO-Stufen** (echte Parameter der Umgebungsverdeckung):

| Stufe | Radius | Intensität | Power | Detail | Light Affect |
|---|---|---|---|---|---|
| `low` | 1,2 | 1,4 | 1,2 | 0,25 | 0,10 |
| `medium` | 1,5 | 1,8 | 1,4 | 0,40 | 0,14 |
| `high` | 1,7 | 2,1 | 1,5 | 0,50 | 0,16 |
| `ultra` | 1,9 | 2,3 | 1,6 | 0,60 | 0,20 |

*Standard bei `off` (ausgeschaltet): SSAO-Radius 1,7 / Intensität 2,1 / Power 1,5 /
Detail 0,5 / Light Affect 0,16.* Godot 4.8 hat keine eigene `ssao_quality`-Eigenschaft;
die Stufen bilden sich aus den obigen Qualitätsparametern.

**Nebel-Stufen:** `off` (deaktiviert) · `low` Dichte 0,0007 / Aerial 0,30 / Sky 0,02 ·
`medium` 0,0009 / 0,38 / 0,03 · `high` 0,0011 / 0,45 / 0,04 (bisheriges Bild).
Im Weltraum-Hauptmenü wird der Hoth-Dunst durch die Raumkulisse ersetzt und beim Verlassen
aus den gespeicherten Grafikwerten wiederhergestellt.

**SSIL-Stufen** (seit Qualitätsrunde 25.12.2026 echte Option; `HothEnvironment._apply_environment_graphics`):

| Stufe | Radius | Intensität | Schärfe | Normalenabweisung |
|---|---|---|---|---|
| `low` | 3,0 | 0,6 | 0,94 | 0,90 |
| `medium` | 4,0 | 0,9 | 0,96 | 0,95 |
| `high` | 5,0 | 1,15 | 0,98 | 1,00 |

*Standard bei `off`: `ssil_enabled = false`, Parameter auf Hoch-Werten.* In den Profilen:
Sehr niedrig/Niedrig/Hoch = Aus, Mittel = Niedrig, Ultra = Hoch. Wirkt im Hoth-Spiel
und (ohne Hoth-Dunst) auch im Weltraum-Menü; SSIL kostet eigene GPU-Zeit (Messwerte in
`docs/PERFORMANCE_AUDIT.md` §7).

**Glow:** `Environment.glow_enabled` (Parameter unverändert wie bisher).

**Bewusst nicht als Option eingebaut** (Teil 5.7: „Nicht verwendete Effekte sollen nicht
künstlich als Optionen eingebaut werden“) – im Panel auf dem Tab „Erweiterte Grafik“
erklärt:
- **SSR (Bildschirmraumreflexionen)** – keine spiegelnden Flächen / nicht konfiguriert.
- **Volumetrischer Nebel** – die Szenen nutzen exponentiellen Tiefennebel, kein
  `volumetric_fog_enabled`.
- **Tiefenunschärfe (DoF)** – nicht verwendet.
- **Bewegungsunschärfe** – nicht verwendet.
- **LOD-System** – nicht implementiert; die Dekorationssichtweite (§9) und die
  Gegner-Animationen in der Ferne (§9, Leistungsoptionen) übernehmen diese Aufgabe. Daher
  gibt es keine LOD-Option.

---

## 9. Effekte und Umgebungsqualität (Teil 5.8)

| Schlüssel | Standard | Werte | Wirkung / Engine | Rein optisch? |
|---|---|---|---|---|
| `particles` | `high` | `low`, `medium`, `high`, `ultra` | `CombatFX.set_particle_quality` → `FXExplosion.set_particle_scale` / `FXHit.set_particle_scale`: `amount` = round(Basis × Faktor); Faktoren 0,4 / 0,7 / 1,0 / 1,25. Betrifft Explosionen (Rauch, Glut, Funken, Trümmer), Trefferfunken und Sabre-/Artillerie-Einschläge. | Ja – Schaden, Treffererkennung,Flächenradius und Belohnungen unverändert. |
| `snow` | `normal` | `off`, `low`, `normal`, `high` | 2D-Overlay: `SnowOverlay.apply_graphics` → `MultiMesh.visible_instance_count` 0/55/130/220; 3D-Schnee `HothWeather`: `GPUParticles3D.amount` 0/150/400/680 (× Umgebungsdetail-Faktor). | Ja |
| `env_detail` | `high` | `low`, `medium`, `high`, `ultra` | Faktor 0,55 / 0,8 / 1,0 / 1,0 auf 3D-Schnee und Eiskristallstaub (`HothWeather.apply_settings(snow, env_detail)`) sowie auf die Schneemenge des 2D-Overlays (`GameSettings.snow_flake_count`). | Ja |
| `decor` | `high` | `low`, `medium`, `high`, `ultra` | `HothWorld.apply_decor_range`: `visibility_range_end` aller `GeometryInstance3D` des Sternenzerstörers = 340 m (`low`) / 560 m (`medium`) / 0 m = unbegrenzt (`high`, `ultra`). Im Weltraum-Hauptmenü immer 0. | Ja |

- **Effektqualität/Rauch/Trefferpartikel:** werden über `particles` gemeinsam gesteuert
  (Rauch, Glut, Funken, Trefferpartikel in `FXExplosion`/`FXHit`).
- **Sichtweite:** Snowspeeder kreisen in Kameranähe und bleiben unverändert; die
  Dekorationssichtweite betrifft den fernen Sternenzerstörer.
- `env_detail` senkt nur die Dichte der Partikel/Schnee; kein Gegner, Turm oder Schaden
  hängt davon ab.

### Leistungsoptionen (Runde 25.12.2026)

| Schlüssel | Standard | Werte | Wirkung / Engine | Rein optisch? |
|---|---|---|---|---|
| `enemy_anim` | `full` | `full`, `reduced`, `minimal` | `Enemy.advance()` → `_anim_should_update()`: Ferne Gegner aktualisieren ihre Laufpose nur jeden 2. (`reduced`) bzw. 3. (`minimal`) Physik-Tick; die Delta-Zeit wird angesammelt und an `EnemyVisual.advance()` übergeben (gleiche Gangphase, gleiche Schritte). Näher als 22 m / 16 m an der Kamera, ohne Kamera und bei `full` läuft jeder Tick. `Game.apply_graphics_settings` setzt die Stufe für aktive Gegner, `spawn_enemy` für neue. | Ja – Bewegung, Zielposition, Treffer, Schaden und Belohnungen bleiben unverändert. |
| `surface_detail` | `high` | `low`, `high` | `uniform float detail` in `shaders/hardsurface.gdshaderinc`: `low` (0) überspringt Farbkacheln, Plattenfugen, Schichtung, Abnutzung, Schmutz, Frost, Boden-Schmutz, Rauheitsvariation und Funken; Farben, Schneekappen und Beleuchtung bleiben. `SurfaceLibrary.detail_level` gilt für neue Materialien, `MaterialQuality.apply_surface_detail()` stellt alle vorhandenen um (MeshInstance3D, MultiMeshInstance3D, GPUParticles3D). | Ja |

Gemessen (Runde 25.12.2026, 2560×1440, volle Szene mit 240 Gegnern, VSync aus, RTX 4050
Laptop): `enemy_anim=minimal` senkte die Frame-Zeit von 11,9/11,5 ms auf 10,0/8,5 ms
(GPU-Zeit 3,3 → 2,9 ms); `surface_detail=low` allein ergab 12,3 ms / 3,8 ms GPU, also
keinen messbaren Gewinn in dieser Szene (im Rahmen der Schwankung). Headless-Mikrobenchmark
zu `Enemy.advance()` (240 Gegner, 300 Ticks, Kamera fern): voll 40,6 µs, reduziert 26,8 µs
(−34 %), sparsam 19,6 µs (−52 %) je Gegner-Tick. Details in `docs/PERFORMANCE_AUDIT.md`.

---

## 10. Sound (Teil 6.5)

Vollständige Beschreibung des Soundsystems (Busse, 109 Klangdateien, 60 Ereignisse, Musik,
Umgebung, Ducking, Spiel-Hooks, Tests, Fenster-QA): **`docs/AUDIO_SYSTEM.md`**.

| Schlüssel | Standard | Werte | Engine / Wirkung |
|---|---|---|---|
| `sound.master` | 80 | 0–100 % | Bus „Master“: `AudioServer.set_bus_volume_db(index, linear_to_db(%/100))`, bei 0 % −80 dB |
| `sound.music` | 45 | 0–100 % | Bus „Music“ (sendet an Master) |
| `sound.ambience` | 70 | 0–100 % | Bus „Ambience“ |
| `sound.weapons` | 80 | 0–100 % | Bus „Weapons“ |
| `sound.explosions` | 85 | 0–100 % | Bus „Explosions“ |
| `sound.units` | 80 | 0–100 % | Bus „Units“ |
| `sound.enemies` | 75 | 0–100 % | Bus „Enemies“ |
| `sound.ui` | 70 | 0–100 % | Bus „UI“ |
| `sound.mute` | `false` | bool | `AudioServer.set_bus_mute(Master, muted)` (HUD-Knopf und Taste M schalten denselben Wert) |
| `sound.mute_music` | `false` | bool | schaltet nur den Bus „Music“ stumm |
| `sound.mute_ambience` | `false` | bool | schaltet nur den Bus „Ambience“ stumm |

- `GameSettings.ensure_audio_buses()` legt Master + 8 Busse (`Music`, `Ambience`,
  `Weapons`, `Explosions`, `Units`, `Enemies`, `UI`, `Events`) idempotent an; Master trägt
  einen Limiter, `Music`/`Ambience` je ein `AudioEffectAmplify` für Ducking.
- Alte Spielstände mit `sound.effects` werden migriert (Wert gilt für `weapons`,
  `explosions`, `units`, `enemies`).
- Die Regler und Schalter wirken live zur Vorschau auf die **echten** Audio-Busse;
  „Abbrechen“ stellt die alten Werte wieder her. Der Test-Knopf spielt `ui_test` über den
  aktuellen Entwurf. Eine Prüfung, dass Wiedergabe tatsächlich gerendert wird, steht in
  `docs/AUDIO_SYSTEM.md` (Fensterlauf mit Master-Mitschnitt).

---

## 11. Steuerung (Teil 6.1)

- 16 Aktionen (`GameSettings.ACTIONS`), Standardbelegung unverändert:
  `1` Klon-Soldat, `2` Klon-Schwerer, `3` Ahsoka, `4` Anakin, `U` Verbessern,
  `Leertaste` Welle, `A` Autostart, `+` Tempo hoch, `-` Tempo runter, `M` Ton,
  `Q`/`E` Kamera links/rechts, `R`/`F` Kamera flach/steil, `0` Ansicht zurücksetzen,
  `P` Einstellungen.
- Tastenaufnahme im Tab „Steuerung“: Klick auf die Taste, neue Taste drücken; Esc bricht ab;
  Modifikatoren (Shift/Strg/Alt/Tab …) und Esc sind nicht belegbar; Konflikte werden
  gemeldet (`GameSettings.find_key_conflict`) und nicht doppelt vergeben.
- „Standardbelegung wiederherstellen“ setzt alle 16 Tasten auf die Originalwerte.
- Angewendet über `InputMap` (`eb_<id>`), sofort live; das HUD zeigt die aktuelle Taste
  (Baukarten-Tooltip, Hotkey-Labels). Pfeiltasten bleiben zusätzlich für die Kamera belegt.
- Doppelte oder fehlende Tasten in einer geladenen Datei verwerfen die ganze Belegung
  (Rückfall auf Standard), damit keine Aktion unbedienbar wird.

---

## 12. Kamera (Teil 6.2)

| Schlüssel | Standard | Werte | Engine / Wirkung (`CameraRig`) |
|---|---|---|---|
| `camera.sensitivity` | 100 | 40–180 (Schritt 5) % | Maus-Drag (`drag_rotate`) und Tastenrotation (`_handle_held_keys`): Faktor `sens/100` |
| `camera.inertia` | `true` | bool | Nachlauf nach dem Ziehen (`_apply_inertia`); aus = sofortiger Stopp |
| `camera.rotate_speed` | 100 | 50–200 (Schritt 5) % | Multiplikator für Dreh-/Kipptempo (Drag und Q/E/R/F) |
| `camera.zoom_speed` | 100 | 50–200 (Schritt 5) % | Mausrad-Schrittweite `pow(1.145, -steps × zoom_speed/100)` |
| `camera.invert_x` | `false` | bool | Drehrichtung umkehren (Drag und Q/E) |
| `camera.invert_y` | `false` | bool | Kipprichtung umkehren (Drag und R/F) |

- Standardwerte (100 %, Trägheit an, keine Invertierung) entsprechen exakt dem bisherigen
  Spielgefühl. Alle Werte wirken sofort zur Vorschau.
- Alte Spielstände mit `gameplay.camera_sensitivity` / `gameplay.camera_inertia` werden
  automatisch in den Abschnitt `camera` übernommen.
- Bildschirmwackeln und reduzierte Bewegung siehe §13/§14.

---

## 13. Gameplay (Teil 6.3) – reine Anzeige-/Bedienoptionen

| Schlüssel | Standard | Werte | Wirkung |
|---|---|---|---|
| `gameplay.default_speed` | 1 | 1, 2, 3, 4 | Starttempo einer neuen Schlacht (`Game.start_new_game` → `_speed`, `Engine.time_scale`, HUD-Tempo). Im Spiel jederzeit änderbar. Seit Qualitätsrunde 25.12.2026 auch 4× (wie im HUD). |
| `gameplay.auto_start_new` | `false` | bool | Neue Partien starten mit aktivem Autostart (2,5 s Countdown, wie HUD-Knopf A). |
| `gameplay.pause_on_blur` | `true` | bool | Pausiert bei Fokusverlust des Fensters. |
| `gameplay.show_health_bars` | `true` | bool | `Enemy.set_show_health_bar`: Aus blendet alle Gegner-Lebensbalken aus (aktive und neue Gegner; die Bossleiste im HUD bleibt). Standard = an (verletzte Gegner zeigen ihren Balken). |
| `gameplay.show_all_hp` | `false` | bool | `Enemy.set_always_show_health_bar`: Lebensbalken auch bei unverletzten Gegnern (bestehende und neue; nur sichtbar, wenn `show_health_bars` an ist). |
| `gameplay.show_damage_numbers` | `true` | bool | `CombatFX.play_damage_number` bei Treffern (`Game._on_projectile_hit` und Flächenschaden in `_on_projectile_exploded`, nur wenn aktiv): aufsteigende Zahl über dem Gegner, Flächenschaden mit „!“. Reine Anzeige. |
| `gameplay.screen_shake` | `true` | bool | `CameraRig.set_shake_enabled`: kurzes Wackeln bei Basisverlust (0,16 m / 0,3 s), Sabre-Einschlag (0,05/0,2), Artillerie (0,07/0,22), AT-ST-Tod (0,06/0,24), Boss-Tod (0,30/0,55). Aus = kein Wackeln, laufendes wird sofort gestoppt. |
| `gameplay.show_tooltips` | `true` | bool | HUD-Tooltips ein/aus (`HUD.set_show_tooltips`); Texte werden gespeichert (Meta `_eb_tooltip`) und beim Wieder-Einschalten exakt wiederhergestellt. |
| `gameplay.show_hints` | `true` | bool | Hilfetexte, Bau-/Sicht-Hinweise und Hilfe-Overlay aus (`HUD.set_show_hints`, `set_help_visible`). |
| `gameplay.confirm_dialogs` | `true` | bool | Sicherheitsabfrage vor „Zurück zum Hauptmenü“ aus der laufenden Schlacht (Tab Gameplay). Der Anzeige-Bestätigungsdialog für Auflösung/Modus bleibt davon unberührt. |

- **Keine Balance-Wirkung:** Schadenszahlen, Lebensbalken, Wackeln, Tooltips und Hinweise
  ändern weder Schaden noch Treffererkennung, Belohnungen oder Wellen. Tests prüfen, dass
  ein Turm mit und ohne Schadenszahlen identisch tötet und belohnt (+12 Credits).

---

## 14. Barrierefreiheit (Teil 6.4)

| Schlüssel | Standard | Werte | Wirkung |
|---|---|---|---|
| `a11y.ui_scale` | 100 | 80–140 (Schritt 5) % | `Window.content_scale_factor = ui_scale/100` (Menü, HUD, Einstellungen; die 3D-Welt bleibt unverändert). Sofort live und im ganzen Spiel wirksam. |
| `a11y.reduce_motion` | `false` | bool | `CameraRig.set_reduce_motion`: stoppt den Kamera-Drift im Hauptmenü, überspringt Kamerafahrten sofort (`go_to_gameplay`/`go_to_menu` ohne Animation) und schaltet das Bildschirmwackeln ab. |
| `a11y.high_contrast` | `false` | bool | `HothEnvironment._apply_environment_graphics`: `adjustment_contrast` 1,24 statt 1,10 und `adjustment_saturation` 1,20 statt 1,12 (Szenenkontrast; UI-Farben unverändert). |

- **Textgröße:** Das Layout skaliert vollständig über `ui_scale` (alle Schriften, Abstände,
  Bedienelemente); eine separate Textgröße gibt es nicht, um kein inkonsistentes Layout zu
  erzeugen.
- **Optionale visuelle Hervorhebungen:** nicht umgesetzt – es gibt kein zuverlässig
  funktionierendes, ins bestehende Design passendes System dafür; stattdessen wirken
  UI-Skalierung und Kontrast zuverlässig.
- **Grenze:** `reduce_motion` stoppt das Kamerawackeln auch dann, wenn
  `gameplay.screen_shake` an ist (Reduzierte Bewegung hat Vorrang).

---

## 15. Einstellungsoberfläche (Teil 7.3)

- Panel `SettingsPanel` (Layer 62), max. 980 × 820 px, links 8 Registerkarten:
  1. **Anzeige** – Auflösung, Darstellungsmodus, V-Sync, FPS-Limit, „Anzeige auf Standard zurücksetzen“
  2. **Grafikqualität** – Grafikprofil, Profilhinweis, 3D-Renderauflösung, Skalierungsmodus, Kantenglättung, Schattenqualität, SSAO, SSIL (Qualitätsrunde 25.12.2026)
  3. **Erweiterte Grafik** – Glow, Nebel, Texturfilter, Anisotropie (Neustart), Partikelqualität, Schneefall, Umgebungsdetail, Dekorationssichtweite, Leistung (Gegner-Animationen, Oberflächenmuster), Hinweis zu nicht verwendeten Effekten (SSR, volumetrischer Nebel, DoF, LOD)
  4. **Sound** – 8 Bus-Regler (Master, Musik, Umgebung, Waffen, Explosionen, Einheiten, Gegner, Benutzeroberfläche), 3 Schalter (Ton, Musik, Umgebung), Test-Sound
  5. **Steuerung** – 15 Tastenfelder, Konfliktmeldung, Standardbelegung
  6. **Kamera** – Empfindlichkeit, Rotationstempo, Zoomtempo, Trägheit, Achsen umkehren
  7. **Gameplay** – Startgeschwindigkeit, Autostart, Fokus-Pause, Lebensbalken, Schadenszahlen, Bildschirmwackeln, Tooltips, Hinweise, Bestätigungsdialoge, „Aktuelle Schlacht verlassen“
  8. **Barrierefreiheit** – UI-Skalierung, reduzierte Bewegung, erhöhter Szenenkontrast
- Steuerelemente: `OptionButton` für Stufen, `HSlider` für kontinuierliche Werte (Prozente),
  `SwitchButton` für Ein/Aus, Schaltflächen „Standardwerte“, „Abbrechen“, „Übernehmen“.
  Jede Zeile hat Titel, Erklärungstext und Tooltip.
- Hinweiszeile „Ungespeicherte Änderungen – mit ‚Übernehmen‘ anwenden.“ bzw.
  „Standardwerte geladen …“; im Spiel-Kontext „Laufende Schlacht · pausiert“ und
  Rückkehr-Box mit Rückfrage.
- Das Panel erhält `preview_changed` live; `Game` wendet den Entwurf an, speichert aber nur
  bei „Übernehmen“.

---

## 16. Optionen-Übersicht (alle Schlüssel)

| Schlüssel | Standard | Typ/Werte | Wirksam | Neustart |
|---|---|---|---|---|
| `graphics.resolution` | `1360x860` | verfügbare Auflösungen | nach Bestätigung | – |
| `graphics.display_mode` | `window` | window / borderless / full | nach Bestätigung | – |
| `graphics.vsync` | `true` | bool | sofort | – |
| `graphics.fps_limit` | `0` | 0/30/60/90/120/144/165/240 | sofort | – |
| `graphics.quality` | `high` | very_low/low/medium/high/ultra/custom | sofort | – |
| `graphics.aa` | `fxaa` | off/fxaa/msaa2/msaa4/msaa8/taa | sofort | – |
| `graphics.scaling` | `1.0` | 0.5–1.5 (8 Stufen) | sofort | – |
| `graphics.scaling_mode` | `bilinear` | bilinear/fsr1/fsr2 | sofort | – |
| `graphics.shadows` | `high` | off/low/medium/high/ultra | sofort | – |
| `graphics.ssao` | `off` | off/low/medium/high/ultra | sofort | – |
| `graphics.ssil` | `off` | off/low/medium/high | sofort | – |
| `graphics.glow` | `true` | bool | sofort | – |
| `graphics.fog` | `high` | off/low/medium/high | sofort | – |
| `graphics.texture_filter` | `trilinear` | bilinear/trilinear/aniso | sofort | – |
| `graphics.aniso` | `8x` | 2x/4x/8x/16x | Projekteinstellung sofort, Materialien beim Start | **ja** |
| `graphics.particles` | `high` | low/medium/high/ultra | sofort | – |
| `graphics.snow` | `normal` | off/low/normal/high | sofort | – |
| `graphics.env_detail` | `high` | low/medium/high/ultra | sofort | – |
| `graphics.decor` | `high` | low/medium/high/ultra | sofort | – |
| `graphics.enemy_anim` | `full` | full/reduced/minimal | sofort (aktive und neue Gegner) | – |
| `graphics.surface_detail` | `high` | low/high | sofort (hardsurface-, hoth_snow- und hoth_ice-Materialien) | – |
| `sound.master` | `80` | 0–100 | sofort | – |
| `sound.music` | `45` | 0–100 | sofort | – |
| `sound.ambience` | `70` | 0–100 | sofort | – |
| `sound.weapons` | `80` | 0–100 | sofort | – |
| `sound.explosions` | `85` | 0–100 | sofort | – |
| `sound.units` | `80` | 0–100 | sofort | – |
| `sound.enemies` | `75` | 0–100 | sofort | – |
| `sound.ui` | `70` | 0–100 | sofort | – |
| `sound.mute` | `false` | bool | sofort | – |
| `sound.mute_music` | `false` | bool | sofort | – |
| `sound.mute_ambience` | `false` | bool | sofort | – |
| `keys.<15 Aktionen>` | Originaltasten | Keycode | sofort | – |
| `camera.sensitivity` | `100` | 40–180 | sofort | – |
| `camera.inertia` | `true` | bool | sofort | – |
| `camera.rotate_speed` | `100` | 50–200 | sofort | – |
| `camera.zoom_speed` | `100` | 50–200 | sofort | – |
| `camera.invert_x` | `false` | bool | sofort | – |
| `camera.invert_y` | `false` | bool | sofort | – |
| `gameplay.default_speed` | `1` | 1/2/3/4 | neue Partie | – |
| `gameplay.auto_start_new` | `false` | bool | neue Partie | – |
| `gameplay.pause_on_blur` | `true` | bool | sofort | – |
| `gameplay.show_health_bars` | `true` | bool | sofort | – |
| `gameplay.show_all_hp` | `false` | bool | sofort | – |
| `gameplay.show_damage_numbers` | `true` | bool | sofort | – |
| `gameplay.screen_shake` | `true` | bool | sofort | – |
| `gameplay.show_tooltips` | `true` | bool | sofort | – |
| `gameplay.show_hints` | `true` | bool | sofort | – |
| `gameplay.confirm_dialogs` | `true` | bool | sofort | – |
| `a11y.ui_scale` | `100` | 80–140 (5er-Schritte) | sofort | – |
| `a11y.reduce_motion` | `false` | bool | sofort | – |
| `a11y.high_contrast` | `false` | bool | sofort | – |

---

## 17. Automatisierte Tests

- `tests/test_game_settings.gd` – Standardwerte, Listen, Validierung/Migration, Speichern/Laden,
  kaputte Datei, Anwenden (Audio-Busse, InputMap, Aniso-Projekteinstellung), Profile,
  Benutzerdefiniert, Schnee-/Partikelfaktoren, Tastenlabels/Konflikte.
- `tests/test_settings_panel.gd` – 8 Tabs, Entwurf, Live-Vorschau-Signal, Profil-Sync,
  erweiterte Optionen, Sound-Vorschau, Reset, Anzeige-Reset, Kamera/Gameplay/A11y,
  Tastenaufnahme/Konflikt, Rückfragen.
- `tests/test_graphics_and_settings_overhaul.gd` – **jede** Option: Speichern/Laden,
  Neustart mit neuer `Game`-Instanz und Prüfung der Engine-Wirkung, Profil-Matrix
  (Viewport, Schatten, SSAO, Glow, Nebel, Materialfilter, Schnee, Wetter, Dekor, Partikel),
  Live-Vorschau + Abbrechen, Anzeige-Bestätigung (Behalten, Zeitablauf, Zurück),
  Anzeige-Reset, alle FPS-Limits, AA-Ausschließlichkeit, Skalierungsstufen/-modi,
  Aniso-Neustart, Kamera (Empfindlichkeit, Invertierung, Zoom, Rotation), Bildschirmwackeln
  + reduzierte Bewegung, Schadenszahlen (reine Anzeige), Tooltips/Hinweise,
  UI-Skalierung/Kontrast, Audio-Busse inkl. Neustart, Reset, Bestätigungsdialoge,
  Starttempo/Autostart, nicht angebotene Effekte, unveränderte Originaldaten (10 Wellen,
  200 Credits, 20 Leben).
- `tests/test_audio_system.gd` – Soundsystem (17 Tests): alle 109 Dateien, Busse/Pools,
  Prioritäten/Cooldowns/Varianten, Ducking, Musik-Crossfade, Schleifen, Umgebung, UI-Hooks
  und die Spiel-Hooks (Türme, Waffen, Jedi, Gegner, Boss, Welle, Sieg/Niederlage); Details
  in `docs/AUDIO_SYSTEM.md`.
- Zugehörige bestehende Suiten: `test_hoth_world.gd` (Wetter/SSAO/Schatten/Dekor),
  `test_snow_overlay.gd`, `test_game_scene.gd`, `test_combat_system.gd`, `test_phase4_4_qa.gd`,
  `test_hud.gd`, `test_orbit_camera.gd`, `test_original_waves_game.gd` u. a.
