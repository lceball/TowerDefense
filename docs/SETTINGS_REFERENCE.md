# Einstellungs-Referenz – Star Fight (Godot 4.8)

Stand: 25.12.2026 (Qualitätsrunde). Maßgebliche Quelle: `scripts/settings.gd`
(`GameSettings`), Oberfläche: `scripts/ui/settings_panel.gd`. Diese Referenz löst ältere
Teilbeschreibungen in `docs/GRAPHICS_AND_SETTINGS.md` wo nötig ab und nennt für jede
Option: Schlüssel, Standard, Werte, tatsächlich veränderte Variable/Engine-Eigenschaft,
Speicherung, ob ein Neustart nötig ist und wie sie getestet wird.

## 1. Speicherung und Laden

- Datei: `user://settings.cfg` (`ConfigFile`, Abschnitte `graphics/values`, `sound/values`,
  `keys/keys`, `camera/values`, `gameplay/values`, `a11y/values`).
  Tests/QA/Benchmarks setzen immer `EB_SETTINGS_PATH` auf eine eigene Datei
  (`GameSettings._init()`); die echte Datei des Nutzers bleibt unberührt.
- Laden: `load_from_disk()` → `sanitize(raw)`. Jeder fehlende/kaputte Wert fällt einzeln
  auf den Standard zurück (Whitelist je Schlüssel, Zahlen geklemmt/gerundet, Bool-Texte
  wie „true/false/0/1" akzeptiert). Ein gültiges Profil (`very_low … ultra`) setzt seine
  `PRESET_KEYS` beim Laden erneut; bei `custom` gelten die Einzelwerte.
- Speichern: `apply(next, save := true, apply_window := true)` bereinigt, speichert und
  wendet an. `save_to_disk()` schreibt alle sechs Abschnitte. Die Einstellungen werden nie
  beim Start überschrieben; nur „Übernehmen" (bzw. Anzeige-Bestätigung) schreibt.
- Live-Vorschau: `SettingsPanel` sendet `preview_changed(draft)` → `Game._on_settings_preview()`
  wendet `GameSettings.sanitize(draft)` an, ohne zu speichern; „Abbrechen" stellt Soundbusse
  und Laufzeitwerte aus `settings.data` wieder her.
- Anzeige (Auflösung, Fenstermodus): erst vorübergehend aktiv, dann `DisplayConfirmDialog`
  (10 s, „Behalten"/Enter, „Zurück"/Esc, automatische Rückkehr). **Solange der Dialog offen
  ist, ist die Schlacht pausiert** (`Game.is_display_confirm_open()` zählt in
  `is_paused()`/`is_game_paused()`, `Engine.time_scale = 0`) und Hotkeys sind gesperrt.
- Fensterlogik (`_apply_window()`) läuft nur bei Anzeige-Übernahme, Anzeige-Bestätigung/
  Rückkehr und beim Start. Ton-Stummschaltung (`_on_sound_pressed`) und reine
  Regler-Übernahmen rufen `apply(..., apply_window = false)` bzw. `apply_current(false)` auf
  – ein vom Spieler verschobenes Fenster springt nicht zurück.
- Neustart nötig: **nur** `graphics.aniso` (Label „(Neustart)" im Panel). Alle anderen
  Optionen wirken sofort zur Vorschau bzw. bei „Übernehmen".

## 2. Grafikprofile (`graphics.quality`)

Profile: Sehr niedrig (`very_low`), Niedrig (`low`), Mittel (`medium`), Hoch (`high`,
Standard), Ultra (`ultra`), Benutzerdefiniert (`custom`). Jedes Profil setzt alle 15
`PRESET_KEYS`; weicht ein Einzelwert ab, schaltet das Panel automatisch auf `custom`
(`GameSettings.preset_matches()`). Anzeige, Aniso und Barrierefreiheit gehören nicht zum
Profil.

| Schlüssel | Sehr niedrig | Niedrig | Mittel | Hoch (Standard) | Ultra |
|---|---|---|---|---|---|
| `aa` | off | off | fxaa | fxaa | msaa4 |
| `scaling` | 0.5 | 0.67 | 0.85 | 1.0 | 1.25 |
| `scaling_mode` | bilinear | bilinear | bilinear | bilinear | bilinear |
| `shadows` | off | low | medium | high | ultra |
| `ssao` | off | off | low | off | high |
| `ssil` *(neu)* | off | off | low | off | high |
| `glow` | false | true | true | true | true |
| `fog` | low | medium | high | high | high |
| `texture_filter` | bilinear | trilinear | trilinear | trilinear | aniso |
| `particles` | low | low | medium | high | ultra |
| `snow` | low | low | normal | normal | high |
| `env_detail` | low | low | medium | high | ultra |
| `decor` | low | low | medium | high | ultra |
| `enemy_anim` | minimal | reduced | reduced | full | full |
| `surface_detail` | low | low | high | high | high |

## 3. Anzeige und Fenster

| Schlüssel | Standard | Werte | Wirkung / Engine | Wirksam | Getestet |
|---|---|---|---|---|---|
| `graphics.resolution` | `1360x860` | verfügbare Auflösungen (`RESOLUTIONS` bis Bildschirmgröße + native + Standard) | `DisplayServer.window_set_size` + Zentrierung im nutzbaren Bereich (`_apply_window`) | nach Bestätigung | `test_display_change_requires_confirmation_with_automatic_revert`, `test_every_option_applies_after_restart` |
| `graphics.display_mode` | `window` | `window`, `borderless`, `full` | `window_set_mode(WINDOWED/EXCLUSIVE_FULLSCREEN)`, `WINDOW_FLAG_BORDERLESS`; randlos = nutzbarer Bildschirm | nach Bestätigung | wie oben + `test_graphics_profiles…` (Modus-Wiederherstellung) |
| `graphics.vsync` | `true` | bool | `DisplayServer.window_set_vsync_mode` (nicht headless) | sofort | `test_display_reset_and_display_options_without_dialog`, Neustart-Test |
| `graphics.fps_limit` | `0` | 0/30/60/90/120/144/165/240 | `Engine.max_fps` | sofort | alle Limits einzeln im Anzeige-Test |

## 4. Grafik: Bild, Kanten, Beleuchtung, Effekte

| Schlüssel | Standard | Werte | Wirkung / Engine | Wirksam | Getestet |
|---|---|---|---|---|---|
| `graphics.aa` | `fxaa` | `off`, `fxaa`, `msaa2`, `msaa4`, `msaa8`, `taa` | `Viewport.msaa_3d`, `screen_space_aa`, `use_taa` (gegenseitig ausschließlich) | sofort | `test_antialiasing_modes_are_exclusive`, Profilmatrix |
| `graphics.scaling` | `1.0` | 0.5/0.59/0.67/0.77/0.85/1.0/1.25/1.5 | `Viewport.scaling_3d_scale` (UI unberührt) | sofort | `test_rendering_scaling_levels_modes_and_supersampling` |
| `graphics.scaling_mode` | `bilinear` | `bilinear`, `fsr1`, `fsr2` | `Viewport.scaling_3d_mode` (`BILINEAR/FSR/FSR2`) | sofort | wie oben |
| `graphics.shadows` | `high` | `off`, `low`, `medium`, `high`, `ultra` | `sun.shadow_enabled`, Parallel-Splits (2/4), `directional_shadow_max_distance` 56/74/95/120 m, Atlas 2048/4096/8192 (`RenderingServer.directional_shadow_atlas_set_size`), Filter-Blur 1,5/2,0, Fade, Split-Blend, Fülllicht +0,12 bei „Aus" | sofort | Profilmatrix, Live-Vorschau/Abbrechen |
| `graphics.ssao` | `off` | `off`, `low`, `medium`, `high`, `ultra` | `Environment.ssao_enabled/radius/intensity/power/detail/horizon/light_affect` (1,2/1,4 … 1,9/2,3) | sofort | Profilmatrix, `test_hoth_world` |
| `graphics.ssil` *(neu)* | `off` | `off`, `low`, `medium`, `high` | `Environment.ssil_enabled/radius/intensity/sharpness/normal_rejection` (3,0/0,6/0,94/0,90 … 5,0/1,15/0,98/1,0) | sofort | `test_round_ssil_and_health_bar_toggles_live`, Neustart-Test, Profilmatrix |
| `graphics.glow` | `true` | bool | `Environment.glow_enabled` | sofort | Profilmatrix |
| `graphics.fog` | `high` | `off`, `low`, `medium`, `high` | `Environment.fog_enabled`, `fog_density` 0,0007/0,0009/0,0011, `fog_aerial_perspective`, `fog_sky_affect` (im Raum-Menü bleibt Raumzustand) | sofort | Profilmatrix |
| `graphics.texture_filter` | `trilinear` | `bilinear`, `trilinear`, `aniso` | `MaterialQuality.apply_texture_filter`: `BaseMaterial3D.texture_filter` aller Standard-Materialien (LINEAR / LINEAR_WITH_MIPMAPS / …_ANISOTROPIC) | sofort | Profilmatrix, Neustart-Test (Material der Karte) |
| `graphics.aniso` | `8x` | `2x`, `4x`, `8x`, `16x` | `ProjectSettings rendering/textures/default_filters/anisotropic_filtering_level` (Index 0–3), gesetzt vor dem Szenenaufbau | **Neustart** | `test_aniso_requires_restart_and_sets_project_setting`, Neustart-Test |
| `graphics.particles` | `high` | `low`, `medium`, `high`, `ultra` | `CombatFX.set_particle_quality` → Partikelmengen-Faktor 0,4/0,7/1,0/1,25 (Explosionen: Rauch, Glut, Funken, Trümmer; Treffer; Einschläge) | sofort | Profilmatrix, `test_performance_options…` |
| `graphics.snow` | `normal` | `off`, `low`, `normal`, `high` | 2D-Overlay `SnowOverlay`: 0/55/130/220 Flocken (× `env_detail`-Faktor); 3D `HothWeather`: 0/150/400/680 Partikel (× Faktor) | sofort | Profilmatrix (30/104/130/220 Flocken, 83/320/400/680 3D) |
| `graphics.env_detail` | `high` | `low`, `medium`, `high`, `ultra` | Faktor 0,55/0,8/1,0/1,0 auf 3D-Schnee, Eiskristallstaub und 2D-Schneemenge | sofort | `test_every_option_applies_after_restart` (176 Flocken, 544 3D) |
| `graphics.decor` | `high` | `low`, `medium`, `high`, `ultra` | `HothWorld.apply_decor_range`: `visibility_range_end` des fernen Sternenzerstörers 340/560/0/0 m; im Hauptmenü immer 0 (sichtbar) | sofort | Profilmatrix, Menü-Ausnahme |
| `graphics.enemy_anim` | `full` | `full`, `reduced`, `minimal` | `Enemy.set_anim_lod`: ferne Gegner (>22 m reduziert, >16 m sparsam) aktualisieren die Laufpose jeden 2./3. Tick; Bewegung/Treffer unverändert | sofort (aktive + neue) | `test_performance_options_enemy_anim_and_surface_detail` |
| `graphics.surface_detail` | `high` | `low`, `high` | `SurfaceLibrary.detail_level` + `MaterialQuality.apply_surface_detail`: Shader-Parameter `detail` (1/0) in hardsurface-, **hoth_snow-** und **hoth_ice**-Materialien | sofort | `test_performance_options…`, `test_round_terrain_and_ice_surface_detail` |

Hinweis `texture_filter`: ShaderMaterial-Sampler tragen ihre Filterhinweise fest im Shader
und werden von der Option nicht verändert; sie wirkt auf die Standard-Materialien
(Partikel, Glow, Label-/Hilfsflächen). Das Panel beschreibt das korrekt.

## 5. Sound

| Schlüssel | Standard | Werte | Wirkung | Wirksam | Getestet |
|---|---|---|---|---|---|
| `sound.master` | 80 | 0–100 % | Bus `Master` (`AudioServer.set_bus_volume_db` = `linear_to_db`; Master-Limiter) | live/sofort | `test_audio_sliders_control_real_buses_and_survive_restart`, `test_game_settings` |
| `sound.music` / `ambience` / `weapons` / `explosions` / `units` / `enemies` / `ui` | 45 / 70 / 80 / 85 / 80 / 75 / 70 | 0–100 % | jeweils Bus `Music`, `Ambience`, `Weapons`, `Explosions`, `Units`, `Enemies`, `UI` (Music/Ambience mit Amplify-Effekt für Ducking) | live/sofort | wie oben (echte Bus-Pegel geprüft) |
| `sound.mute` | `false` | bool | Bus `Master` stumm (`set_bus_mute`); HUD-Knopf/Taste M nutzt denselben Weg | sofort | Neustart-Test, `test_round_sound_mute_saves_without_window_reset` |
| `sound.mute_music` | `false` | bool | nur Bus `Music` stumm | sofort | Neustart-Test, Panel-Tests |
| `sound.mute_ambience` | `false` | bool | nur Bus `Ambience` stumm | sofort | Neustart-Test, Panel-Tests |

Bus `Events` ist fest auf 100 % (Ereignis-Stinger) und bewusst kein Regler. „Testton
abspielen" im Panel nutzt den Entwurf über den UI-Bus. Lautstärke-Vorschau ist live;
gespeichert wird erst mit „Übernehmen".

## 6. Steuerung

| Schlüssel | Standard | Wirkung | Getestet |
|---|---|---|---|
| `keys.<id>` für 15 Aktionen (`clone_trooper` 1, `clone_heavy` 2, `ahsoka` 3, `anakin` 4, `wave` Leertaste, `auto_start` A, `speed_up` =, `speed_down` -, `sound` M, `rotate_left` Q, `rotate_right` E, `tilt_up` R, `tilt_down` F, `reset_view` 0, `settings` P) | Originaltasten | `GameSettings.apply_keys()` → InputMap-Aktionen `eb_<id>` mit `InputEventKey` | `test_game_settings` (Konflikte, nicht belegbare Tasten, Labels), `test_settings_panel` (Aufnahme/Konflikt/Reset), Neustart-Test (`eb_wave` = W) |

Taste U („Turm verbessern") ist seit Skill-Tree 5.0 frei; Esc, Enter, Shift usw. sind nicht
belegbar. Konflikte werden im Panel gemeldet und nicht übernommen.

## 7. Kamera

| Schlüssel | Standard | Werte | Wirkung / Engine | Wirksam | Getestet |
|---|---|---|---|---|---|
| `camera.sensitivity` | 100 | 40–180 (5er) | `CameraRig.set_camera_options(sensitivity, inertia)` – Dreh-/Kipptempo mit Maus/Tasten | sofort | `test_camera_settings_apply_to_runtime_camera`, Neustart-Test |
| `camera.inertia` | `true` | bool | `CameraRig.set_camera_options` – Nachlaufen | sofort | wie oben |
| `camera.rotate_speed` | 100 | 50–200 | `CameraRig.set_advanced_options` – Rotation Q/E/R/F | sofort | wie oben |
| `camera.zoom_speed` | 100 | 50–200 | `CameraRig.set_advanced_options` – Mausradschritt | sofort | wie oben |
| `camera.invert_x` / `invert_y` | `false` | bool | `CameraRig.set_advanced_options` – Achsen umkehren | sofort | wie oben |

## 8. Gameplay

| Schlüssel | Standard | Werte | Wirkung | Wirksam | Getestet |
|---|---|---|---|---|---|
| `gameplay.default_speed` | 1 | **1, 2, 3, 4** (neu: 4×) | Starttempo neuer Partien (`Game.start_new_game` → `_speed`, `Engine.time_scale`; HUD bietet 1×–4×) | neue Partie | Neustart-Test (2×), `test_round_quality_speed…`, Panel-Test (4× wählbar) |
| `gameplay.auto_start_new` | `false` | bool | Neue Partien starten mit aktivem Autostart (2,5 s Countdown) | neue Partie | Neustart-Test, `test_game_scene` |
| `gameplay.pause_on_blur` | `true` | bool | `Game._on_focus_lost/_gained` pausieren bei Fokusverlust | sofort | `test_game_scene` |
| `gameplay.show_health_bars` *(neu)* | `true` | bool | `Enemy.set_show_health_bar`: Aus = keine Gegner-Lebensbalken (aktive + neue Gegner; Bossleiste bleibt); ausgeblendete Balken kosten keine Frame-Ausrichtung | sofort | `test_round_ssil_and_health_bar_toggles_live`, Neustart-Test, Save/Load |
| `gameplay.show_all_hp` | `false` | bool | `Enemy.set_always_show_health_bar`: Balken auch bei unverletzten Gegnern (nur mit `show_health_bars` an sichtbar) | sofort | `test_game_scene`, Neustart-Test, Panel-Test |
| `gameplay.show_damage_numbers` | `true` | bool | `CombatFX.play_damage_number` bei Treffern/Flächenschaden; reine Anzeige | sofort | `test_damage_numbers_toggle_is_display_only` |
| `gameplay.screen_shake` | `true` | bool | `CameraRig.set_shake_enabled` (Basisverlust, Einschläge, Boss-Tod); `reduce_motion` hat Vorrang | sofort | `test_shake_toggle_and_reduce_motion` |
| `gameplay.show_tooltips` | `true` | bool | HUD-Tooltips ein/aus (`HUD.set_show_tooltips`), Texte werden gesichert | sofort | `test_tooltips_and_hints_toggle_in_hud` |
| `gameplay.show_hints` | `true` | bool | Hilfetexte/Hinweise (`HUD.set_show_hints`, Hilfe-Overlay) | sofort | wie oben |
| `gameplay.confirm_dialogs` | `true` | bool | Rückfrage vor „Zurück zum Hauptmenü" aus der laufenden Schlacht | sofort | `test_confirm_dialogs_setting_controls_return_question` |

## 9. Barrierefreiheit

| Schlüssel | Standard | Werte | Wirkung | Wirksam | Getestet |
|---|---|---|---|---|---|
| `a11y.ui_scale` | 100 | 80–140 (5er) % | `Window.content_scale_factor = ui_scale/100` (alle Menüs, HUD, Einstellungen; 3D-Welt unverändert) | sofort | `test_accessibility_ui_scale_and_high_contrast`, Neustart-Test |
| `a11y.reduce_motion` | `false` | bool | `CameraRig.set_reduce_motion`: kein Menü-Drift, Kamerafahrten sofort, Bildschirmwackeln aus | sofort | `test_shake_toggle_and_reduce_motion` |
| `a11y.high_contrast` | `false` | bool | `HothEnvironment`: `adjustment_contrast` 1,24 statt 1,10, `adjustment_saturation` 1,20 statt 1,12 | sofort | `test_accessibility_ui_scale_and_high_contrast` |

## 10. Bewusst nicht angeboten

- **SSR (Bildschirmraumreflexionen):** keine spiegelnden Flächen, nicht konfiguriert.
- **Volumetrischer Nebel, Tiefenunschärfe (DoF), Bewegungsunschärfe:** nicht verwendet.
- **Modell-LOD-System:** nicht implementiert; `decor` (Sichtweite) und `enemy_anim`
  (Animationsdetail in der Ferne) übernehmen diese Aufgabe.
- **Separate Textgröße:** die vollständige Skalierung läuft über `a11y.ui_scale`.
- **Gamepad-/Maus-Empfindlichkeit getrennt:** eine gemeinsame `camera.sensitivity`.

## 11. Tests und Neuerungen dieser Runde

Automatisierte Abdeckung (Headless): `tests/test_game_settings.gd` (17 Tests: Defaults,
Listen, Sanitize, Speichern/Laden, Profile inkl. SSIL, `apply(..., apply_window = false)`),
`tests/test_settings_panel.gd` (19 Tests: alle 8 Tabs, neue Optionen, Vorschau, Reset,
Tasten, Rückfragen), `tests/test_graphics_and_settings_overhaul.gd` (23 Tests: jede Option
einzeln speichern/laden und nach Neustart mit neuer `Game`-Instanz prüfen, Profilmatrix,
Live-Vorschau/Abbrechen, Anzeige-Bestätigung inkl. Pause/Hotkey-Sperre, AA, Skalierung,
Aniso, Kamera, Wackeln, Schadenszahlen, Tooltips/Hinweise, UI-Skalierung/Kontrast, Audio,
Reset, Bestätigungsdialoge, Starttempo, nicht angebotene Effekte, SSIL-Stufen,
Lebensbalken-Schalter, Gelände-/Eis-Oberflächenmuster, Ton-Stummschaltung).
Gesamtlauf 25.12.2026: **391/391 Tests grün, 36 Suiten, Exit 0**.

Neuerungen der Qualitätsrunde 25.12.2026:
1. `graphics.ssil` (echte Environment-Option Aus/Niedrig/Mittel/Hoch; in Profilen Mittel =
   Niedrig, Ultra = Hoch).
2. `gameplay.show_health_bars` (Lebensbalken an/aus, Default an).
3. `gameplay.default_speed` erweitert auf 4× (wie im HUD).
4. `graphics.surface_detail` wirkt jetzt auch auf Gelände (`hoth_snow`) und Eis (`hoth_ice`).
5. Anzeige-Bestätigung pausiert die Schlacht und sperrt Hotkeys; Maus ist ohnehin durch
   den Vollflächen-Dialog blockiert.
6. Fenster wird bei Ton-Stummschaltung und Nicht-Anzeige-Übernahmen nicht mehr neu
   gesetzt/zentriert (`apply_window`-Flag).
