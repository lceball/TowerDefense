# Grafik- und Einstellungsreferenz (Star Fight)

Stand: 27.12.2026 · Godot 4.8 Stable · Forward+ · D3D12 · GDScript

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
| `graphics` | Anzeige (Auflösung, Modus, V-Sync, FPS-Limit), Grafikprofil, 16 Profilwerte, Anisotropie |
| `sound` | Master-, Musik-, Effektlautstärke (0–100 %), Stummschaltung |
| `keys` | 16 Tastenbelegungen (Keycodes) |
| `camera` | Empfindlichkeit, Trägheit, Rotations-/Zoomtempo, Achsen-Invertierung |
| `gameplay` | Starttempo, Autostart, Vorbereitungszeit (`prep_time`), Fokus-Pause, Lebensbalken, Schadenszahlen, Bildschirmwackeln, Tooltips, Hinweise, Bestätigungsdialoge |
| `a11y` | UI-Skalierung, reduzierte Bewegung, erhöhter Szenenkontrast |

---

## 2. Grafikprofile (Teil 4)

Profile setzen die 16 Schlüssel in `GameSettings.PRESET_KEYS` gleichzeitig. Weicht eine
Einzeloption ab (oder ändert man eine), wird `quality` automatisch zu `custom`
(„Benutzerdefiniert“) und die Einzeloptionen gelten. Die Auswahl eines Profils schreibt
alle 16 Werte wieder fest. **Nicht** Teil der Profile: Auflösung, Darstellungsmodus,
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
| `debanding` | false | false | true | true | true | Einzelwert |
| `tonemap` | aces | aces | aces | aces | aces | Einzelwert |
| `height_fog` | off | off | off | low | high | Einzelwert |
| `ssr` | off | off | off | low | high | Einzelwert |

**„Hoch“ (Standard)** liefert das bisherige Bild (FXAA, volle 3D-Auflösung, Schatten Hoch
mit 4 Stufen bis 95 m, SSAO aus, Glow an, Nebel wie bisher, Trilinear, volle Partikel,
Schnee Normal, volle Umgebungsdetails, Dekoration unbegrenzt) und ergänzt seit der
Grafik-Überholung (27.12.2026) die Banding-Glättung, leichten Bodendunst und leichte
Spiegelungen (SSR) auf dem Eis. Der Standardstart des Spiels ist unverändert „Hoch“.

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
- **GUI-Größe & Diagnose (Runde 4):** Im Reiter Anzeige skaliert der Regler „GUI-Größe (UI-Skalierung)“ die gesamte Oberfläche (`a11y.ui_scale`, 80–140 %); „FPS-Anzeige“ blendet ein kompaktes FPS-Modul in der HUD-Statusleiste ein (`gameplay.show_fps`).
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

## 5. Kantenglättung und Banding (Teil 5.3)

| Schlüssel | Standard | Werte | Engine-Eigenschaften |
|---|---|---|---|
| `aa` | `fxaa` | `off`, `fxaa`, `msaa2`, `msaa4`, `msaa8`, `taa` | `Viewport.msaa_3d` (`MSAA_DISABLED/2X/4X/8X`), `Viewport.screen_space_aa` (`SCREEN_SPACE_AA_DISABLED/FXAA`), `Viewport.use_taa` |
| `debanding` | `true` | bool | `Viewport.use_debanding` (Dithering gegen sichtbare Farbstufen in Himmels-, Nebel- und Glow-Verläufen; live, praktisch kostenlos) |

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
| `glow` | `true` | bool | `glow_enabled` |
| `tonemap` | `aces` | `aces`, `agx`, `filmic` | `tonemap_mode` = `TONE_MAPPER_ACES` (3) / `TONE_MAPPER_AGX` (4) / `TONE_MAPPER_FILMIC` (2); `tonemap_exposure`/`tonemap_white` bleiben unverändert |
| `fog` | `high` | `off`, `low`, `medium`, `high` | `fog_enabled`, `fog_density`, `fog_aerial_perspective`, `fog_sky_affect` |
| `height_fog` | `low` | `off`, `low`, `medium`, `high` | `fog_height`, `fog_height_density` (Bodendunst; nur Hoth, im Weltraum-Menü aus) |
| `ssr` | `low` | `off`, `low`, `medium`, `high` | `ssr_enabled`, `ssr_max_steps`, `ssr_fade_in`, `ssr_fade_out`, `ssr_depth_tolerance` |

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

**Glow:** `Environment.glow_enabled` (Parameter unverändert wie bisher).

**Farbwiedergabe (Tonemapping, `tonemap`):** ACES (Standard, kräftiger Kontrast), AgX
(weichere Lichter, geringere Übersättigung heller Schneeflächen) oder Filmic (flacherer
Kontrast). Wirkt live auf Hoth und im Weltraum-Hauptmenü (dieselbe Szene-Umgebung).

**Bodendunst (`height_fog`):** Höhennebel, der sich in Bodennähe staut. Stufen: `low`
Höhe 1,6 m / Dichte 0,030 · `medium` 2,2 m / 0,055 · `high` 2,8 m / 0,085 · `off` aus
(`fog_height_density = 0`). Wirkt nur auf Hoth (im Weltraum-Menü und im Hauptmenü aus)
und nur, wenn `fog` nicht `off` ist.

**Spiegelungen (SSR, `ssr`):** Bildschirmraumreflexionen auf blankem Eis
(Gletscher, gefrorene Seen) und in den Fahrspuren der Straße. Stufen:

| Stufe | Schritte (`ssr_max_steps`) | Fade-In | Fade-Out | Tiefentoleranz |
|---|---|---|---|---|
| `low` | 24 | 0,20 | 2,4 | 0,16 |
| `medium` | 40 | 0,14 | 2,0 | 0,24 |
| `high` | 64 | 0,10 | 1,8 | 0,32 |

**Bewusst nicht als Option eingebaut** (Teil 5.7: „Nicht verwendete Effekte sollen nicht
künstlich als Optionen eingebaut werden“) – im Panel auf dem Tab „Erweiterte Grafik“
erklärt:
- **SSIL** – von keiner Szene genutzt, nicht konfiguriert.
- **Volumetrischer Nebel** – die Szenen nutzen exponentiellen Tiefennebel, kein
  `volumetric_fog_enabled`.
- **Tiefenunschärfe (DoF)** – nicht verwendet.
- **Bewegungsunschärfe** – nicht verwendet.
- **LOD-System** – nicht implementiert; die Dekorationssichtweite (§9) übernimmt diese
  Aufgabe. Daher gibt es keine LOD-Option.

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
| `camera.invert_zoom` | `false` | bool | Mausrad-Richtung umkehren: positiver Schritt zoomt heraus (`zoom_at`) |

- Standardwerte (100 %, Trägheit an, keine Invertierung) entsprechen exakt dem bisherigen
  Spielgefühl. Alle Werte wirken sofort zur Vorschau.
- Alte Spielstände mit `gameplay.camera_sensitivity` / `gameplay.camera_inertia` werden
  automatisch in den Abschnitt `camera` übernommen.
- Bildschirmwackeln und reduzierte Bewegung siehe §13/§14.

---

## 13. Gameplay (Teil 6.3) – reine Anzeige-/Bedienoptionen

| Schlüssel | Standard | Werte | Wirkung |
|---|---|---|---|
| `gameplay.default_speed` | 1 | 1, 2, 3, 4 | Starttempo einer neuen Schlacht (`Game.start_new_game` → `_speed`, `Engine.time_scale`, HUD-Tempo 1×–4×). Im Spiel jederzeit änderbar. |
| `gameplay.auto_start_new` | `false` | bool | Neue Partien starten mit aktivem Autostart (2,5 s Countdown, wie HUD-Knopf A). |
| `gameplay.prep_time` | 10 | 5, 10, 15, 20 (Sekunden) | Dauer des Autostart-Countdowns im Vorbereitungsfenster nach einer abgeschlossenen Welle 1–9 (Phase 2; manueller Start jederzeit möglich, vor Welle 1 weiter 2,5 s). Ungültige Werte fallen beim Laden auf 10 s zurück. |
| `gameplay.pause_on_blur` | `true` | bool | Pausiert bei Fokusverlust des Fensters. |
| `gameplay.show_all_hp` | `false` | bool | `Enemy.set_always_show_health_bar`: Lebensbalken auch bei unverletzten Gegnern (bestehende und neue). |
| `gameplay.show_damage_numbers` | `true` | bool | `CombatFX.play_damage_number` bei Treffern (`Game._on_projectile_hit` und Flächenschaden in `_on_projectile_exploded`, nur wenn aktiv): aufsteigende Zahl über dem Gegner, Flächenschaden mit „!“. Reine Anzeige. |
| `gameplay.screen_shake` | `true` | bool | `CameraRig.set_shake_enabled`: kurzes Wackeln bei Basisverlust (0,16 m / 0,3 s), Sabre-Einschlag (0,05/0,2), Artillerie (0,07/0,22), AT-ST-Tod (0,06/0,24), Boss-Tod (0,30/0,55). Aus = kein Wackeln, laufendes wird sofort gestoppt. |
| `gameplay.show_tooltips` | `true` | bool | HUD-Tooltips ein/aus (`HUD.set_show_tooltips`); Texte werden gespeichert (Meta `_eb_tooltip`) und beim Wieder-Einschalten exakt wiederhergestellt. |
| `gameplay.show_hints` | `true` | bool | Hilfetexte, Bau-/Sicht-Hinweise und Hilfe-Overlay aus (`HUD.set_show_hints`, `set_help_visible`). |
| `gameplay.confirm_dialogs` | `true` | bool | Sicherheitsabfrage vor „Zurück zum Hauptmenü“ aus der laufenden Schlacht (Tab Gameplay). Der Anzeige-Bestätigungsdialog für Auflösung/Modus bleibt davon unberührt. |
| `gameplay.show_fps` | `false` | bool | Blendet in der HUD-Statusleiste ein kompaktes FPS-Modul ein (`HUD.set_show_fps`, Aktualisierung 4×/s). Reine Anzeige. |
| `gameplay.situation_expanded` | `false` | bool | Einsatzlage (Ziele, Routen, Ereignis) startet in jeder neuen Schlacht ausgeklappt (`HUD.set_situation_expanded` in `start_new_game` und nach „Übernehmen“). Im Spiel jederzeit über „Details“ umschaltbar. |

- **Keine Balance-Wirkung:** Schadenszahlen, Lebensbalken, Wackeln, Tooltips und Hinweise
  ändern weder Schaden noch Treffererkennung, Belohnungen oder Wellen. Tests prüfen, dass
  ein Turm mit und ohne Schadenszahlen identisch tötet und belohnt (+12 Credits).

---

## 14. Barrierefreiheit (Teil 6.4)

| Schlüssel | Standard | Werte | Wirkung |
|---|---|---|---|
| `a11y.ui_scale` | 100 | 80–140 (Schritt 5) % | **GUI-Größe:** Regler im Reiter Anzeige → Oberfläche. `Window.content_scale_factor = ui_scale/100` (Menü, HUD, Einstellungen; die 3D-Welt bleibt unverändert). Sofort live und im ganzen Spiel wirksam. |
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
  1. **Anzeige** – Auflösung, Darstellungsmodus, V-Sync, FPS-Limit, **GUI-Größe (UI-Skalierung 80–140 %)**, **FPS-Anzeige**, „Anzeige auf Standard zurücksetzen“
  2. **Grafikqualität** – Grafikprofil, Profilhinweis, 3D-Renderauflösung, Skalierungsmodus, Kantenglättung, Banding glätten (Debanding), Schattenqualität, SSAO, Spiegelungen (SSR)
  3. **Erweiterte Grafik** – Glow, Farbwiedergabe (Tonemapping), Nebel, Bodendunst (Höhennebel), Texturfilter, Anisotropie (Neustart), Partikelqualität, Schneefall, Umgebungsdetail, Dekorationssichtweite, Hinweis zu nicht verwendeten Effekten
  4. **Sound** – 8 Bus-Regler (Master, Musik, Umgebung, Waffen, Explosionen, Einheiten, Gegner, Benutzeroberfläche), 3 Schalter (Ton, Musik, Umgebung), Test-Sound
  5. **Steuerung** – 16 Tastenfelder, Konfliktmeldung, Standardbelegung
  6. **Kamera** – Empfindlichkeit, Rotationstempo, Zoomtempo, Trägheit, Achsen umkehren, Zoomrichtung umkehren
  7. **Gameplay** – Startgeschwindigkeit (1×–4×), Autostart, Vorbereitungszeit zwischen Wellen (5/10/15/20 s), Fokus-Pause, Lebensbalken, Schadenszahlen, Bildschirmwackeln, Tooltips, Hinweise, Einsatzlage ausgeklappt starten, Bestätigungsdialoge, „Aktuelle Schlacht verlassen“
  8. **Barrierefreiheit** – reduzierte Bewegung, erhöhter Szenenkontrast (Hinweis auf GUI-Größe im Reiter Anzeige)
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
| `graphics.glow` | `true` | bool | sofort | – |
| `graphics.fog` | `high` | off/low/medium/high | sofort | – |
| `graphics.texture_filter` | `trilinear` | bilinear/trilinear/aniso | sofort | – |
| `graphics.aniso` | `8x` | 2x/4x/8x/16x | Projekteinstellung sofort, Materialien beim Start | **ja** |
| `graphics.particles` | `high` | low/medium/high/ultra | sofort | – |
| `graphics.snow` | `normal` | off/low/normal/high | sofort | – |
| `graphics.env_detail` | `high` | low/medium/high/ultra | sofort | – |
| `graphics.decor` | `high` | low/medium/high/ultra | sofort | – |
| `graphics.debanding` | `true` | bool | sofort | – |
| `graphics.tonemap` | `aces` | aces/agx/filmic | sofort | – |
| `graphics.height_fog` | `low` | off/low/medium/high | sofort | – |
| `graphics.ssr` | `low` | off/low/medium/high | sofort | – |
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
| `keys.<16 Aktionen>` | Originaltasten | Keycode | sofort | – |
| `camera.sensitivity` | `100` | 40–180 | sofort | – |
| `camera.inertia` | `true` | bool | sofort | – |
| `camera.rotate_speed` | `100` | 50–200 | sofort | – |
| `camera.zoom_speed` | `100` | 50–200 | sofort | – |
| `camera.invert_x` | `false` | bool | sofort | – |
| `camera.invert_y` | `false` | bool | sofort | – |
| `camera.invert_zoom` | `false` | bool | sofort | – |
| `gameplay.default_speed` | `1` | 1/2/3/4 | neue Partie | – |
| `gameplay.auto_start_new` | `false` | bool | neue Partie | – |
| `gameplay.pause_on_blur` | `true` | bool | sofort | – |
| `gameplay.show_all_hp` | `false` | bool | sofort | – |
| `gameplay.show_damage_numbers` | `true` | bool | sofort | – |
| `gameplay.screen_shake` | `true` | bool | sofort | – |
| `gameplay.show_tooltips` | `true` | bool | sofort | – |
| `gameplay.show_hints` | `true` | bool | sofort | – |
| `gameplay.confirm_dialogs` | `true` | bool | sofort | – |
| `gameplay.show_fps` | `false` | bool | sofort | – |
| `gameplay.situation_expanded` | `false` | bool | ab Übernehmen / neuer Partie | – |
| `a11y.ui_scale` | `100` | 80–140 (5er-Schritte) | sofort (Reiter Anzeige → GUI-Größe) | – |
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
  (Viewport, Schatten, SSAO, Glow, Tonemapping, Nebel, Bodendunst, Spiegelungen (SSR),
  Banding-Glättung, Materialfilter, Schnee, Wetter, Dekor, Partikel),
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

- `tests/test_visual_warmup.gd` – Turmvorrat (12 Vorlagen, Kopien, Wiederverwendung), eigenständige
  animierte Materialien und Rigs der Kopien, Geister-Cache der Bauvorschau, Platzieren/Verkaufen
  mit Pool, 16 Warm-up-Aufträge inklusive Aufräumen und Kamera-Ebenentrennung, neues Warm-up nach
  Grafikwechsel.

## 18. Pipeline-Warm-up nach Grafikwechsel (27.12.2026)

- Nach einer Änderung an Qualität, MSAA, Kantenglättung, TAA, 3D-Skalierung, SSAO, SSR, Glow,
  Schatten, Nebel, Tonemapping oder Debanding ruft `Game._sync_warmup_signature()` das Warm-up
  (`scripts/game/visual_warmup.gd`) auf. Ein kurzer Sammel-Delay (0,10 s) fasst schnelle
  Änderungen zusammen.
- Das Warm-up rendert in einem kleinen Unter-Viewport mit denselben 3D-Einstellungen und derselben
  Welt nacheinander Vorschau-Ringe, die vier Baugeister, je Turmtyp die drei Ausführungen und alle
  Gegnertypen der Fraktion (inklusive Sturmtruppler-Variante) auf einer eigenen Render-Ebene
  (`1 << 19`), die die Spielkamera nicht sieht. Danach sind die Pipelines kompiliert und die
  Modelle stehen im Vorrat (`TowerVisualPool`: 12 Vorlagen; `PlacementPreview`: 4 Geister).
- Getter für Tests/Diagnose: `get_state()`, `get_generation()`, `get_completed_jobs()`,
  `get_planned_jobs()`, `get_job_labels()`, `get_last_reason()`, `get_last_duration_ms()`,
  `get_runs()`. Headless führt das Warm-up nur mit `force_headless_jobs = true` Aufträge aus.
- Messung (RTX 4070, 1920×1080, Ultra): Bauauswahl 9,2–9,8 ms, Platzieren 12,3–20,9 ms
  (Details in `docs/PERFORMANCE_AUDIT.md` §12).

## 19. Low-Poly-Figurenmaterialien: Facettentöne, Kanten, Lackabplatzer (27.12.2026)

- Der gemeinsame Oberflächen-Shader (`shaders/hardsurface.gdshaderinc`) hat vier neutrale
  Uniforms (Standard 0 = bisheriges Verhalten für Welt, Plattform und Effekte):
  - `facet_tint`: vier abgestufte Töne je Dreiecksfläche (fester Farbton pro Facette).
  - `facet_edge`: helle Kante an Facettengrenzen, blendet mit der Entfernung aus.
  - `facet_chip` / `facet_chip_color`: Lackabplatzer-Inseln in groben Weltzellen; Schnee deckt sie zu.
- Facettenkennung aus Normale und Ebenenabstand der Fläche (Bildschirmableitungen der
  Objektposition, unabhängig vom Modellmaßstab; seit §22 Objektraum statt Weltposition),
  quantisiert, damit die Kennung je Facette exakt konstant bleibt; ohne Quantisierung verstärkt
  der Hash Gleitkomma-Unterschiede zu Pixelrauschen.
- Neue Figuren-Presets in `scripts/world/surface_library.gd`: `clone_armor_lp`, `trooper_lp`,
  `walker_lp` (grobe Panzerplatten, `panel_scale` 0,95, harte Fugen), `jedi_cloth_lp`
  (`vertex_color_srgb: false`, matt, `roughness_base` 0,92), `jedi_skin_lp`, `fig_metal_lp`.
  Gemeinsam: `micro_amount` 0,03–0,04, `bump_height` 0, `wear` 0, `sparkle` 0, reduzierte
  Schneemengen (Rüstungen 0,26–0,40, Stoff 0,10). Welt-Presets (`tower`, `walker`, `trooper`, …)
  bleiben unverändert.
- `TowerVisual._create_materials()` nutzt die Jedi- bzw. Klon-/Metall-Presets;
  `EnemyVisual._create_materials()` bildet `trooper`/`walker` auf `trooper_lp`/`walker_lp` ab
  und deckelt Fraktions-Schneewerte (Hoth 0,85 → 0,48 Rüstung, 0,62 Läufer).
- Tests: `test_tower_models.gd` und `test_enemy_models.gd` prüfen das neue Material
  (Facettentöne, harte Kanten, körnungsfrei, keine feinen Paneele auf Rüstungen, grobe Platten
  auf Läufern, Schnee); Fraktionsdaten unverändert.
- Sichtprüfung (1920×1080, echtes Fenster): 10 Nahaufnahmen aller Figuren (Klon-Soldat,
  Klon-Schwerer, Ahsoka, Anakin, Sturmtruppler, Schneespäher, Schildträger, Feldtechniker,
  AT-ST, AT-AT) – saubere Facettentöne, keine Körnung, Lackschaden-Inseln, Schneekappen.
  Fenster-QA `smoke` 0 Fehler (4 Screenshots), `levels` 0 Fehler (97 Screenshots), 0 `SCRIPT ERROR`.

## 20. Figuren-Feinschliff (27.12.2026)

- **Facettenton (`shaders/hardsurface.gdshaderinc`):** Die vier Facettentöne sind um 0,10 nach
  unten versetzt (`lvl = floor(...) / 3.0 - 0.60` statt `- 0.50`). Helle Rüstungen brennen auf
  Schnee weniger aus, dunkle Facetten tragen die Form. Betrifft alle Figuren-Presets mit
  `facet_tint` (auch Jäger und Speeder, siehe §21).
- **Weiße Rüstungen (`scripts/world/surface_library.gd`):** `clone_armor_lp` (`facet_tint` 0,34,
  `base_color` 0,90/0,92/0,96) und `trooper_lp` (`facet_tint` 0,34, `base_color` 0,86/0,89/0,94)
  für mehr Kontrast auf Schnee.
- **Ahsoka (`scripts/entities/ahsoka_rig.gd`):** Montrals kürzer und weiter nach außen/hinten
  geneigt (Basen bei x ±0,070, y 0,246; Knicke bei x ±0,118, y 0,368; Spitzen bei x ±0,164,
  y 0,462; Spitzenkegel 0,058 statt 0,078; Radien und Farbringe angepasst).
- **Anakin (`scripts/entities/char_models.gd`, `_build_anakin_arms`):** linke Schulter als
  kleinere, runde Stoffkappe (Radius 0,082, flachere Panels, helle Kante, Lederriemen) statt
  großer Kugel; dunkler Brust-Einsatz schmaler (0,104 × 0,200).
- **Schildträger (`scripts/entities/enemy_model_shield_bearer.gd`, `enemy_visual.gd`):** Schild
  schmaler (0,40–0,56 breit, 0,58–1,80 hoch), seitlich versetzt (cx −0,33), kalte Stahlplatte
  (`SHIELD_PLATE` 0,62/0,72/0,86) mit blauem Winkel und hellem Akzentstreifen, kleinere
  Eckemitter und Statusleiste. Ruhepose schräg geneigt (`SHIELD_REST_YAW` −0,30,
  `SHIELD_REST_PITCH` 0,07, `SHIELD_REST_ROLL` −0,05), auch in „weakened“, „disabled“ und beim
  Sturz. Knotenname `Shield`, Schild-Dome und Testgrenzen bleiben.

## 21. Weltraum-Hauptbildschirm: mehr Schiffe, Gefecht, Absturz (27.12.2026)

- **Begleitschiffe (`scripts/world/escort_ship.gd`, `class_name EscortShip`):** `"consular"`
  (Republik-Fregatte: Rumpf aus Facettenkeilen, zwei Bug-Gabeln mit roten Spitzen, Brückenturm,
  drei Triebwerken) und `"gozanti"` (Imperium: Keilrumpf, vier Zylindertriebwerke an Pylonen,
  Brückenrücken, zwei ventrale Andockklammern). `setup(kind, damaged)`; `damaged` verrußt Hülle,
  Streifen und Triebwerke für das abstürzende Schiff. `Engines`-Knoten mit Glow, Halo und Fahne;
  `get_kind()`, `get_length()`, `get_rear_local()`, `get_engine_count()`.
- **Kulisse (`scripts/world/space_backdrop.gd`):** Sternenzerstörer (Maßstab 0,49) und Venator
  (0,47) neu postiert; drei Begleitschiffe (`ESCORT_DEFS`: Consular über dem Venator-Bug,
  Gozanti zwischen SD-Bug und Panel, Gozanti oben links); vier Jäger-Staffeln: TIE oben rechts,
  X-Flügler unten rechts, TIE vor der Planetenscheibe, X-Flügler als Geleitschutz der Consular
  (8 TIE + 6 X-Flügler = 14 Jäger, je 2,0 skaliert). Jäger-Laser (Pool 14, schneller) zielen
  auch auf gegnerische Jäger; Schiffstreffer erzeugen Impact-Blitz. Turbolaser-Salven
  (Pool 12) zwischen den Großschiffen und von Begleitschiffen (grün imperial, rot
  republikanisch), Einschlagsblitze (Pool 26; additiv für Schilde/Glut, Mix-Blend für satte
  Feuerbälle vor dem hellen Planeten). Abstürzendes Schiff: verrußte Consular
  (`MenuCrashShip`) stürzt in einer Schleife (2,5 s Start, 13 s Flug, 4,5 s Pause) auf einer
  Bézier-Bahn taumelnd hinter dem Venator vor die Planetenscheibe, mit Feuer- und Rauchfahne
  (Pools 26/30, Brennpunkte rund um den Rumpf) und Explosion am Planeten; bei t = 0 unsichtbar.
  Getter: `get_escorts()`, `get_crash_ship()`, `is_crash_active()`, `get_crash_runs()`,
  `get_crash_explosion_total()`, `get_spawned_turbo_laser_total()`, `get_spawned_flash_total()`.
- **Großschiffe (`star_destroyer.gd`, `venator_star_destroyer.gd`):** aufgehellte Rumpf- und
  Aufbaufarben, Triebwerksfahnen (eigene additive Materialien im `Engines`-Knoten),
  Leuchtstreifen der Hangarbuchten auf der Unterseite, Kiel-Lichterketten; Sternenzerstörer mit
  acht ventralen Turbolaser-Türmen (`_under_y`, `_add_frustum`), Venator mit acht Flankentürmen.
- **Jäger (`space_fighter.gd`):** Rumpf im Low-Poly-Malstil (`facet_tint` 0,20/0,22, `facet_edge`
  0,30/0,32, `facet_chip`, matte Werte `metallic_base` 0,14–0,16, `roughness_base` 0,68–0,74
  gegen weiße Glanzlichter), TIE-Rahmen dunkler. **Speeder (`sky_speeder.gd`):** Malstil-Overrides.
- **Tests (`tests/test_space_menu.gd`):** Begleitschiffe, Absturzschiff, verrußte Hülle,
  Facettentöne der Jäger, 14 Jäger in vier Staffeln, 5 Hüllen, Turbolaser, Blitze, Absturz und
  Explosion, Staffelzonen; Hüllenabstand (≥ 12 m) und Jägerabstand (≥ 12 m) bleiben über 1500
  Schritte geprüft.

## 22. Facetten im Objektraum, ruhige Truppen, neues Planetenbild (27.12.2026)

- **Flimmern laufender Truppen behoben (`shaders/hardsurface.gdshaderinc`):** Die
  Facettenkennung (`fh1`, `fh2`, `facet_chip`-Zone) und das Patch-Salz wurden aus
  Weltkoordinaten (`v_world_pos`, `an_world`) berechnet. Laufende oder drehende Truppen
  (`_root.rotation.y` in `enemy_visual.gd`, Pfadbewegung) ließen die Hash-Zellen pro Bild
  wandern; Facettenton und Lackabplatzer sprangen = Flimmern. Jetzt kommen Kennung, Salz und
  Abplatzer-Zellen aus dem Objektraum (`v_obj_pos`, `an_local`, `op = v_obj_pos * detail_scale`):
  `fn = normalize(cross(dFdx(op), dFdy(op)))`, `fplane = dot(op, fn)`, quantisiert auf 1/64
  bzw. 1/256, `fh1`/`fh2` daraus, `cq = floor(v_obj_pos * 1.4 + ...)`, `patch` mit
  `an_local`. Die Kennung hängt fest am Dreieck; `facet_tint`, `facet_chip` und die
  Lichtberechnung bleiben optisch wie in §19/§20. `facet_edge` erkennt Facettengrenzen
  weiterhin an der Normalen (konstant mit dem Modell). Welt-Presets mit `world_space = true`
  (Terrain, statische Bauten) verhalten sich wie bisher.
- **Prüfung:** Fenster-QA `-Scenario flicker` (temporär, 3 Nahaufnahmen laufender Truppen in
  0,16 s Abstand, 1920×1080): Sturmtruppler, Schildträger, Feldtechniker und Späher zeigen
  zwischen den Bildern denselben Facettenton je Fläche, keine springenden Abplatzer.
  `test_enemy_models`, `test_tower_models`, `test_character_overhaul` grün.
- **Planetenauswahl (`shaders/galaxy_planet.gdshader` neu, `shaders/galaxy_atmosphere.gdshader`,
  `planet_projection.gd`, `mission_marker.gd`, `galaxy_selection.gd`, `galaxy_connector.gd`,
  `galaxy_planet_data.gd`):** eigene Lichtrechnung für die Planetenoberfläche (Terminator,
  Hemisphere-Ambient, Rim, Glanz, Glow), Hoth mit hellen Schneefeldern, blauen
  Gletscherbecken und dunklen Hochgraten, kontrastreichere Wüste/Ozeanwelt, Platzhalter mit
  1280 Dreiecken; Atmosphäre als schmaler Saum (`ATMO_RADIUS` 1,085 statt 1,215). Marker sind
  kompakter (`BASE_SCALE` 0,88, `CORE_HEIGHT` 0,050) und blenden per Randblende der
  Planetenscheibe aus (`smoothstep(0, 0,20·R, R − Abstand)` seit §23), bevor sie den Planetenrand
  verlassen; 2D-Schloss und Beschriftung verschwinden noch früher. Details:
  `docs/Holographic_Galaxy_Selection.md` §17.

## 23. Marker am inneren Planeten, Hologramm-Blase als eigene Schicht (27.12.2026)

- **Hierarchie (`scripts/ui/planet_projection.gd`):** `Planet_<id>` (Pivot) →
  `Orientation` (Rotationsknoten des inneren Planeten, Basis aus `PlanetRotationController`):
  `Surface`, `Clouds`, `Markers` (Node3D mit Identitäts-Transform) → sechs `MissionMarker`,
  `MissionRoute` → `RouteSegments`; daneben `HoloShell` (kamera-zugewandt, dreht nicht mit):
  `Atmosphere` + `HoloGrid` (ausgeblendet), und `OrbitRings` → `OrbitRingA/B/ActivateRing`.
  `_apply_rotation` setzt `_holo_shell.transform = Transform3D(_halo_world_basis(), 0)` wie bei
  den Ringen. `_make_shell(..., parent)` nimmt das Elternnode; `_build_markers` füllt
  `_markers_root`.
- **Blase unverändert:** `ATMO_RADIUS` 1,085, `galaxy_atmosphere.gdshader`, `strength (0,42 +
  0,34·Fokus + 0,16·Energie)·Reveal`, Material, Transparenz, Position und Abstand bleiben;
  Wolken (`Orientation/Clouds`, 1,058 R) drehen weiter mit der Oberfläche; Ringradien
  1,26/1,40/1,52 unverändert. Die Fresnel-Kugel ist drehsymmetrisch — die Kameraausrichtung
  ändert nichts am Bild (Vorher/Nachher-Vergleich identisch).
- **Marker flacher (`scripts/ui/mission_marker.gd`):** `BASE_SCALE` 0,88 → 0,80, Lichtsäule
  0,18 → 0,10 hoch (`_column.position.y = CORE_HEIGHT + 0,05·scale.y`); Kern + Halo + Säule
  bleiben damit in Ruhe dicht an der Oberfläche (≈ 1,09–1,11 R statt ≈ 1,14–1,17 R; ausgewählt
  ≈ 1,21 R statt ≈ 1,34 R).
- **Randblende (`scripts/ui/galaxy_selection.gd`):** Band 0,14 → 0,20 des Scheibenradius; Marker
  verschwinden, bevor sie den leuchtenden Rand der Blase erreichen. In Ruhe bleiben drei Marker
  sichtbar; Picking (fade > 0,32), Hover, Auswahl, Karte und Verbindungslinie unverändert.
- **Tests (`tests/test_galaxy_selection.gd`):** Schalenpfade `HoloShell/Atmosphere` und
  `HoloShell/HoloGrid` (Wolken `Orientation/Clouds`); neu: jeder Marker hängt an
  `Orientation/Markers` (Kind von `Orientation`) und nicht an der Blase; `HoloShell` vorhanden,
  kamera-zugewandt, läuft nicht eigenständig und bleibt beim Drehen unverändert;
  `ATMO_RADIUS` 1,085.
- **QA 1920×1080 (echtes Fenster):** `planetmarker` vorher/nachher (Ruhe, Züge in alle
  Richtungen, Trägheit, Rückseite, Hover, Auswahl, alle drei Planeten) 0 Fehler; `campaign`
  210 Checks ok, 0 Fehler, 37 Screenshots. Details: `docs/Holographic_Galaxy_Selection.md` §18.

## 24. Planetenoberfläche außen-orientiert: Wicklung korrigiert, Eis-Belichtung (28.12.2026)

- **Ursache (`scripts/ui/planet_projection.gd`, `_build_surface_mesh`):** Die Oberfläche
  übernahm die Dreiecke aus `HothGeometry.icosphere_triangles()` roh (CCW von außen = in Godot
  Rückseite). `shaders/galaxy_planet.gdshader` nutzt `cull_back`; dadurch wurde die vordere
  Halbkugel verworfen und die Kugel von innen (Rückseite der fernen Halbkugel) gezeichnet. Die
  sichtbare Oberfläche lief optisch gegen die Node-Drehung; Marker, Route und Wolken (Kinder von
  `Orientation`, korrekt gewickelt) liefen mit. Sichtprobe mit Farbpunkten an ±X/±Y/±Z:
  vorher war bei yaw 0 nur der −Z-Punkt (Rückseite) sichtbar, +Z fehlte.
- **Fix:** In `_build_surface_mesh` werden `vb` und `vc` getauscht, wenn
  `(vb − va) × (vc − va) · centroid > 0` ist (mathematische Normale zeigt nach außen = falsche
  Godot-Front). Vertex-Normalen bleiben außen, `cull_back` bleibt, Geometrie/Punkte/Relief
  unverändert. Andere Kugeln (`HothGeometry.add_tri`, `build_icosphere_mesh`) waren schon
  korrekt.
- **Eis-Belichtung:** Seit die Vorderseite gezeichnet wird, trifft Hoth das Tageslicht. Hoth
  (`style "ice"`) lief ohne Korrektur weiß zu: Mittelwert Luma 0,913, 34,6 % Pixel > 0,96.
  `_apply_palette_to_materials()` setzt `set_meta("exposure", 0.78 if _style == "ice" else 1.0)`,
  `_apply_visuals()` multipliziert `brightness` damit. Ergebnis: Mittelwert 0,875, 11,5 % > 0,96,
  Kontrast 0,0258 (vorher 0,736 / 1,0 % / 0,0273; ohne Korrektur 0,0232). Wüste/Ozean bleiben 1,0.
- **Unverändert:** Blase (`HoloShell/Atmosphere`, `ATMO_RADIUS` 1,085, Strength, kamera-zugewandt),
  Ringe, Wolken, Kamera, Marker-/Routen-Geometrie, Picking, Karte, UI, Level, Freischaltung.
- **Nachweise:** `qa_rigidprobe` (Farbpunkte an Modellachsen im `cull_back`-Zustand) nach dem Fix
  `failures=0`: sichtbare Achsen 1,9–11,0 px an der Knotenvorhersage, rückseitige Achsen 0 px.
  `qa_markersync` `failures=0`: Marker-Differenz 0,7–4,1 px, Picking 36/36, Bildfit starr vor
  statisch/gegenläufig (z. B. Zug-Mitte 0,831 / 0,054 / 0,092), Route 19/19, Hover 3/3,
  Platzhalter 02/03 ohne Marker. Bilder: `docs/screenshots/planet_marker_fix_1920x1080/`.
  Details: `docs/Holographic_Galaxy_Selection.md` §19.
- **Tests (`tests/test_galaxy_selection.gd`):** neuer Test
  `test_surface_front_faces_outward_and_rotates_with_markers_and_route` prüft für alle drei
  Planeten die Frontnormale jedes Oberflächendreiecks (nach außen), die Wolkenhülle und die
  gemeinsame Rotation von Oberfläche, Markern und Route an `Orientation`
  (`PlanetRotationController.basis()`), die Blase außerhalb dieses Knotens. Suite 19/19 grün.
  Vollständige Regression: `PROJECT_STATUS.md` §0s.

## 25. Low-Poly-Art-Direction-Overhaul (28.12.2026)

- **Designsystem:** `scripts/world/visual_style.gd` definiert `ART_DIRECTION`
  („Premium Stylized Low-Poly Sci-Fi“), `MATERIAL_TYPES` (18 Typen → Presets), `FLAT_SHADING_RULES`,
  `STYLE_RULES` je Asset-Gruppe und erweiterte `POLY_BUDGET` (Figur 13.000, Läufer 15.000, Boss
  22.000, Gebäude 16.000, Projektor 15.000, kleine Deko 120, mittlere Props 600, ferne Kulisse
  400). Verbindlich in `AGENTS.md` verankert; Details `docs/LOW_POLY_VISUAL_OVERHAUL.md`.
- **Materialbibliothek:** Neue Presets `structure_lp`, `metal_lp`, `wood_lp`, `snow_lp`, `ice_lp`,
  `holo_metal_lp`, `hull_sd_lp`, `hull_venator_lp`, `hull_stripe_lp`, `fighter_lp`, `speeder_lp`
  (Facetten, Vertexfarben, `bump_height 0`, Körnung 0–0,035, grobes Plattenraster nur für
  Struktur/Hüllen). `snow_bank`, `ice_trim`, `ice_chunk` ohne Bump/Körnung; Tor- und
  Echo-Base/Routen-Materialien auf die Presets umgestellt. Emissive Leuchtfelder behalten ihr
  Standardmaterial (Testverträge).
- **Geometrie:** `HothGeometry.add_chamfer_box_basis` (44 Dreiecke), `add_rock_chunk_basis`
  (12), `add_crag` (dreistufige Felsspitze), `build_snow_drift_mesh` (18, Dünenrücken mit
  Vertexfarben). Levelthemen: Crag-Gruppen statt weißer Plattformen auf Sperrflächen,
  Canyonmauern als eingelassene Felsmassen, keine schwebenden Schneescheiben, niedrige
  Südkulissen mit freier Kameralinie, `SnowDrifts` nur außerhalb des Südstreifens. Effekte:
  Explosions-Trümmer facettiert.
- **Hauptmenü/Projektor:** Schiffe auf `*_lp`-Presets ohne Körnung; Projektor aus abgeschrägten
  Trommeln, Prismen und Chamfer-Meshes mit MultiMeshes (`DaisArmor`, `DaisBolts`), Material
  `holo_metal_lp`. Hologramm-Logik, Planetenrotation, Marker, `HoloShell` und Kampagnenweg
  unverändert.
- **Messung (28.12.2026):** Menü 106.020 Dreiecke (SD 11.071, Venator 12.581, Eskorte 6.120,
  Jäger 1.880), Projektor 7.652, Echo Base 14.204, Level 67.136–79.868 statische Dreiecke.
  Benchmark-Kurzlauf 1920×1080: `enemies100` 106,5 fps, `combat` 103,3 fps, `wave8` 109,7 fps
  (Referenz 103,4 / 100,5 / 110,1 fps, im Present-Limit/Streubereich, kein Rückschritt).
- **QA 1920×1080:** neues Szenario `qa_art.gd` (30 Screenshots: Menü, Schiffe, Planet/Mond,
  4 Charaktere, Gegner inkl. AT-AT, 6 Level-Übersichten + 6 Basen, Kampf, Fähigkeit, Explosion,
  Boss) und `-Scenario campaign` (37 Screenshots, 0 Fehler). Sichtfehler behoben: Crags vor
  Echo Base, schwebende Schneescheiben, weiße Tischplatten, stippige Straßenränder,
  Hüllenkörnung, Bildkomposition Anakin. Ablage:
  `docs/screenshots/low_poly_overhaul_1920x1080/`.
- **Tests:** `test_visual_design.gd` um zwei Tests erweitert (Art-Direction/Presets/Budgets und
  Geometrie-Helfer mit flachen Normalen; 10/10 grün); fokussierte Gruppe 11 Suiten 125/125 grün;
  `test_hoth_world.gd` auf `ArrayMesh.surface_get_material(0)` für die Schneewehen-Prüfung
  umgestellt (12/12 grün, kein `SCRIPT ERROR`); vollständige Regression **51 Suiten, 522/522
  Tests bestanden, 0 Fehler**, 742 s, Exit 0, 0 `SCRIPT ERROR`, 1 vorbestehende ObjectDB-
  Leakwarnung (`PROJECT_STATUS.md` §0t).
