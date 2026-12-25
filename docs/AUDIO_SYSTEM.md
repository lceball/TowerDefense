# Soundsystem – Star Fight (Godot 4.8)

Stand: **24.12.2026** – vollständiger Sound- und Audio-Überarbeitungslauf.
Alle Klänge sind Eigenproduktionen (prozedurale Synthese, keine Fremd-Assets, keine externen
Dienste oder Soundbibliotheken). Spielwerte, Gegner, Türme, Wellen, Modelle, Animationen,
Menüs und Layout sind unverändert; das Soundsystem ist nur an bestehende Ereignisse gekoppelt.

## 1. Überblick

| Baustein | Datei / Ort |
|---|---|
| Definitionen (60 Ereignisse, 4 Schleifen, 7 Musikstücke, 5 Umgebungsschichten, 3 Emitter) | `scripts/audio/audio_defs.gd` (`AudioDefs`) |
| Zentrale Verwaltung (Pools, Prioritäten, 3D, Ducking, Musik-Crossfade, Umgebung, UI-Automatik) | `scripts/audio/audio_manager.gd` (`AudioManager`) |
| Klangbibliothek (109 WAV, 16 Bit PCM, 44,1 kHz, stereo, 73 MB) | `assets/audio/{ui,events,weapons,enemies,ambience,music}/` (+ `.import`) |
| Synthesizer (C#-Quellcode, erzeugt alle WAVs deterministisch neu) | `tools/audio_synth/{Dsp,Sfx,Ambience,Music,Program}.cs` |
| Einstellungen (8 Regler, 3 Schalter, Speichern/Laden, Busse, Effekte) | `scripts/settings.gd`, `scripts/ui/settings_panel.gd` |
| Einbindung ins Spiel | `scripts/game/game.gd`, `scripts/entities/enemy.gd`, `enemy_visual.gd`, `scripts/ui/confirm_dialog.gd`, `display_confirm.gd` |
| Tests | `tests/test_audio_system.gd` (17 Tests) + angepasste Settings-Tests |
| Belegbilder 2560×1440 | `docs/screenshots/audio_overhaul_2560x1440/` (7 PNG) |

`AudioManager` ist **kein Autoload**: `Game` erzeugt ihn in `_enter_tree` als Kind `Audio`.
`AudioManager.instance` (statisch) und die statischen Helfer (`play_ui`, `play_event`,
`duck_mix`, `switch_music`) sind ohne Manager sichere No-ops, damit einzelne Panels/Tests
ohne Spiel laufen. Der Manager hängt seine UI-Automatik über `get_tree().node_added` an
neue Bedienelemente (kein Per-Frame-Polling); `_process` des Managers läuft nur, solange
Fades, Ducking, verzögerte Sounds oder Umgebungsblenden aktiv sind.

## 2. Audio-Busse

`GameSettings.ensure_audio_buses()` legt die Busse idempotent an (Master existiert immer):

| Index | Bus | Sendet an | Regler-Schlüssel | Standard | Effekte |
|---|---|---|---|---|---|
| 0 | `Master` | – | `sound.master` | 80 % | `AudioEffectHardLimiter` (per ClassDB, falls verfügbar) + `AudioEffectLimiter` |
| 1 | `Music` | Master | `sound.music` | 45 % | 1 × `AudioEffectAmplify` (Ducking) |
| 2 | `Ambience` | Master | `sound.ambience` | 70 % | 1 × `AudioEffectAmplify` (Ducking) |
| 3 | `Weapons` | Master | `sound.weapons` | 80 % | – |
| 4 | `Explosions` | Master | `sound.explosions` | 85 % | – |
| 5 | `Units` | Master | `sound.units` | 80 % | – |
| 6 | `Enemies` | Master | `sound.enemies` | 75 % | – |
| 7 | `UI` | Master | `sound.ui` | 70 % | – |
| 8 | `Events` | Master | (kein Regler, 0 dB) | – | – |

- Bus-Lautstärke: `linear_to_db(prozent / 100)`, bei 0 % −80 dB; Master zusätzlich
  `set_bus_mute` über `sound.mute`. `sound.mute_music` / `sound.mute_ambience` schalten nur
  `Music` bzw. `Ambience` stumm. `get_bus_volume_percent(bus)` meldet 0 %, wenn der Bus
  stumm geschaltet ist, und sonst den Reglerwert (bleibt auch bei stummem Master lesbar).
- Das Ducking senkt **nur** die Amplify-Effekte auf `Music`/`Ambience`, nie die
  Bus-Regler – Musik- und Umgebungsregler bleiben dadurch unabhängig und korrekt.

## 3. Klangbibliothek

| Ordner | Dateien | Inhalt |
|---|---|---|
| `assets/audio/ui/` | 21 | Hover, Klick, Bestätigen, Zurück, Öffnen/Schließen, Einstellungen, Schalter, Slider, Dropdown, Fehler, Dialog, Auswahl, Start, Beenden, Pause, Fortsetzen, Neustart, Testton, Credits ± |
| `assets/audio/events/` | 11 | Wellenstart/-klar, Autostart, Boss erscheint, Boss-Schaden, Basis-Durchbruch, Sieg, Niederlage, Bau, Aufwertung, Verkauf |
| `assets/audio/weapons/` | 37 | Blaster (3 Varianten), Schwerblaster (3), Ion (3), Lichtschwert-Schwünge Ahsoka/Anakin (je 3), Würfe, Zünden/Einfahren (je 2), Treffer (Lichtschwert, Blaster ×3 Gegnertypen, Ion), Explosionen (Lichtschwert, Artillerie; je 2), 2 Brumm-Schleifen |
| `assets/audio/enemies/` | 22 | Sturmtruppler-Explosion/Tod (je 2), AT-ST-Explosion/Tod (je 2), AT-AT-Tod (2), Schneeschritte (4), Rüstungsklappern (2), AT-ST-/AT-AT-Schritte (je 2), Motoren AT-ST/AT-AT (je 1 Schleife) |
| `assets/audio/ambience/` | 11 | Wind ruhig (24 s), Böen (16 s), Schneesturm (16 s), Tiefe (20 s), Weltraum (20 s), Generator (8 s), Radar (6 s), fernes Schiff (12 s), Eis-Knacken (3) |
| `assets/audio/music/` | 7 | Menü (48 s), Kampagne (36 s), ruhig (40 s), Kampf (40 s), Boss (40 s), Sieg (14 s), Niederlage (12 s) – bis auf Sieg/Niederlage nahtlos loopend |
| **Summe** | **109** | 73 MB, 16 Bit PCM, 44,1 kHz, Stereo |

### 3.1 Analyse der Quelldateien (alle 109 WAV)

Gemessen mit einem eigenen Analysewerkzeug (Pegel, Spitze, Crest-Faktor, Bass/Mitte/Höhen
0–200/200–2000/>2000 Hz, Clipping, DC-Anteil, Loop-Naht):

- **0 Clipping** in allen 109 Dateien, kein Sample bei ≥ 0,9995; Laufzeitfehler 0.
- Spitzenpegel der Einzelklänge und Musik −0,4 bis −6,5 dBFS; absichtlich leiser sind nur
  `amb_deep` (−7,1 dBFS), `amb_wind_calm`/`amb_wind_gust` (je −6,3 dBFS) als Kopfraum.
- DC-Anteil ≤ 0,0172 (AT-AT-Motor); drei Explosions-Oneshots (`explosion_atst_1`,
  `explosion_artillery_2`, `enemy_death_atat_1`) haben einen kurzzeitigen DC-Offset von
  −0,059…+0,024 durch asymmetrische Bass-Transienten (kein Clipping; Einzelklänge).
- **Loop-Nähte** (Sprung letztes → erstes Sample im Verhältnis zum mittleren Sample-Schritt;
  ≤ 1 entspricht einem normalen Schritt): `sabre_hum_anakin` 0,12×, `sabre_hum_ahsoka`
  0,22×, `music_menu` 0,30×, `music_calm` 0,35×, `amb_space` 0,38×, `music_combat` 0,46×,
  `amb_wind_calm` 0,46×, `amb_blizzard` 0,52×, `amb_wind_gust` 0,71×, `amb_deep` 0,78×,
  `amb_ship_far` 1,00×, `music_boss` 1,03×, `amb_generator` 1,09×, `enemy_motor_atst` 2,01×,
  `music_campaign` 2,79×, `amb_radar` 2,91×, `enemy_motor_atat` 3,03×.
  Die vier Werte über 2× sind niederfrequente Schleifen mit sehr kleinen Sample-Schritten;
  der Sprung bleibt absolut winzig (kein Klick-Pegel, kein Clipping). Eine Prüfung mit
  menschlichem Gehör fand nicht statt (siehe Abschnitt 11).
- Musikstücke: Bass/Mitte/Höhen-Verteilung z. B. Menü 0,70/0,69/0,19, Kampf 0,89/0,45/0,12,
  Boss 0,92/0,38/0,12, Sieg 0,67/0,70/0,25, Niederlage 0,85/0,53/0,09 (jeweils normiert).

### 3.2 Synthesizer und Regeneration

`tools/audio_synth/` ist ein eigenständiger C#-Synthesizer (C# 5, gebaut mit dem
Windows-`csc.exe`, keine externen Pakete): `Dsp.cs` (Oszillatoren, Filter, Hüllkurven,
Rauschen, Hall), `Sfx.cs` (UI, Events, Waffen, Gegner), `Ambience.cs` (Wind, Tiefe,
Weltraum, Generator, Radar, Schiff, Eis), `Music.cs` (7 Kompositionen mit Themen,
Instrumentenlayern und nahtlosen Schleifen über Vorlauf/periodische Erzeugung),
`Program.cs` (schreibt alle WAVs). Alle Werte sind deterministisch (feste Seeds).

```bash
# Neu erzeugen (Git Bash; schreibt direkt in assets/audio/<kategorie>/)
CSC=/c/Windows/Microsoft.NET/Framework64/v4.0.30319/csc.exe
"$CSC" -nologo -optimize+ -nowarn:0219,0414 "-out:$(cygpath -w "$PWD/tmp_audio_synth.exe")" \
  tools/audio_synth/Dsp.cs tools/audio_synth/Sfx.cs tools/audio_synth/Ambience.cs \
  tools/audio_synth/Music.cs tools/audio_synth/Program.cs
./tmp_audio_synth.exe "$(cygpath -w "$PWD")"            # alle Kategorien
./tmp_audio_synth.exe "$(cygpath -w "$PWD")" music      # nur eine Kategorie
# Godot-Import aktualisieren
"$GODOT" --headless --path . --import
```

## 4. Ereignisse, Busse, Prioritäten

Grundwerte je Ereignis: Bus, Pegel (dB), Priorität (10 = kritisch … 1 = Hintergrund),
max. gleichzeitige Instanzen, Cooldown (ms), Zufallsvarianten (ohne direkte Wiederholung),
Pitch-Streuung, 3D-Parameter (`unit_size`/`max_distance`) und optionales Ducking.

### 4.1 Benutzeroberfläche (2D, Bus `UI`)

| Ereignis | Pegel | Prio | Max | Cooldown | Besonderes |
|---|---|---|---|---|---|
| `ui_hover` | −14 dB | 2 | 3 | 32 ms | – |
| `ui_click` | −8 dB | 5 | 4 | 24 ms | – |
| `ui_confirm` | −6 dB | 6 | 3 | 40 ms | – |
| `ui_back` | −7 dB | 5 | 3 | 40 ms | – |
| `ui_open` / `ui_close` | −8 dB | 5 | 2 | 60 ms | – |
| `ui_settings_open` | −7 dB | 6 | 1 | 80 ms | – |
| `ui_toggle` | −8 dB | 5 | 3 | 35 ms | – |
| `ui_slider` | −16 dB | 2 | 2 | 45 ms | Pitch 0,96–1,04 |
| `ui_dropdown` | −9 dB | 5 | 2 | 50 ms | – |
| `ui_error` | −6 dB | 7 | 2 | 280 ms | – |
| `ui_dialog` | −7 dB | 6 | 2 | 120 ms | – |
| `ui_select` | −8 dB | 4 | 3 | 45 ms | – |
| `ui_start` | −4 dB | 9 | 1 | 300 ms | Ducking −3 dB / 700 ms |
| `ui_quit` | −5 dB | 7 | 1 | 300 ms | – |
| `ui_pause` / `ui_resume` | −7 dB | 6 | 1 | 100 ms | – |
| `ui_restart` | −5 dB | 7 | 1 | 200 ms | – |
| `ui_test` | −5 dB | 7 | 1 | 150 ms | Test-Sound im Panel |
| `ui_credits_gain` | −19 dB | 2 | 2 | 90 ms | Pitch 0,97–1,05 |
| `ui_credits_spend` | −13 dB | 3 | 2 | 60 ms | – |

### 4.2 Spielereignisse / Stinger (Bus `Events`, 3D wo sinnvoll)

| Ereignis | Pegel | Prio | Max | Cooldown | 3D | Ducking |
|---|---|---|---|---|---|---|
| `event_wave_start` | −4 dB | 10 | 1 | 800 ms | – | −5 dB / 1,6 s |
| `event_wave_clear` | −6 dB | 8 | 1 | 600 ms | – | −3 dB / 1,3 s |
| `event_autostart` | −10 dB | 4 | 1 | 150 ms | – | – |
| `event_boss_appear` | −2,5 dB | 10 | 1 | 1500 ms | – | −5,5 dB / 2,4 s |
| `event_boss_damage` | −3 dB | 8 | 1 | 700 ms | – | −3,5 dB / 0,9 s |
| `event_base_breach` | −3 dB | 10 | 1 | 350 ms | – | −4 dB / 1,0 s |
| `event_victory` / `event_defeat` | −3 dB | 10 | 1 | 1000 ms | – | – |
| `event_build_tower` | −5 dB | 8 | 3 | 150 ms | 9 m / 42 m | – |
| `event_tower_upgrade` | −4 dB | 8 | 2 | 200 ms | 10 m / 46 m | – |
| `event_tower_sell` | −6 dB | 6 | 2 | 150 ms | 9 m / 40 m | – |

### 4.3 Waffen (3D)

| Ereignis | Bus | Pegel | Prio | Max | Cooldown | Varianten | 3D (unit/max) |
|---|---|---|---|---|---|---|---|
| `blaster_shot` | Weapons | −6 | 5 | 8 | 16 ms | 3 (Pitch 0,94–1,06) | 15 / 58 m |
| `blaster_heavy_shot` | Weapons | −3,5 | 6 | 5 | 35 ms | 3 (0,95–1,05) | 20 / 66 m |
| `ion_shot` | Weapons | −3 | 6 | 5 | 45 ms | 3 (0,96–1,05) | 20 / 66 m |
| `sabre_swing_ahsoka` | Weapons | −4 | 6 | 4 | 55 ms | 3 (0,96–1,06) | 13 / 44 m |
| `sabre_swing_anakin` | Weapons | −3,5 | 6 | 4 | 55 ms | 3 (0,95–1,05) | 13 / 44 m |
| `sabre_throw_ahsoka` / `_anakin` | Weapons | −2,5 / −2 | 7 | 2 | 140 ms | 1 | 17 / 55 m |
| `sabre_ignite_ahsoka` / `_anakin` | Weapons | −4 / −3,5 | 8 | 2 | 140 ms | 1 | 13 / 44 m |
| `sabre_retract_ahsoka` / `_anakin` | Weapons | −6 / −5,5 | 5 | 2 | 140 ms | 1 | 13 / 44 m |
| `hit_sabre` | Weapons | −4 | 6 | 4 | 40 ms | 2 | 13 / 44 m |
| `hit_blaster_trooper` | Weapons | −8 | 4 | 5 | 22 ms | 2 (Pitch 0,92–1,08) | 11 / 38 m |
| `hit_blaster_atst` | Weapons | −5 | 5 | 4 | 28 ms | 2 | 15 / 48 m |
| `hit_blaster_atat` | Weapons | −3,5 | 6 | 4 | 28 ms | 2 | 20 / 58 m |
| `hit_ion` | Weapons | −4 | 5 | 4 | 32 ms | 2 | 15 / 48 m |
| `explosion_sabre` | Explosions | −3 | 8 | 4 | 45 ms | 2 | 22 / 68 m, Duck −1,5 dB / 450 ms |
| `explosion_artillery` | Explosions | −1 | 10 | 3 | 70 ms | 2 | 28 / 82 m, Duck −2,5 dB / 600 ms |

### 4.4 Gegner und Umgebungsdetail (3D)

| Ereignis | Bus | Pegel | Prio | Max | Cooldown | Varianten | 3D (unit/max) | Ducking |
|---|---|---|---|---|---|---|---|---|
| `explosion_trooper` | Explosions | −6 | 6 | 5 | 35 ms | 2 (Pitch 0,94–1,06) | 13 / 42 m | – |
| `enemy_death_trooper` | Enemies | −5 | 6 | 5 | 40 ms | 2 (0,94–1,06) | 12 / 40 m | – |
| `explosion_atst` | Explosions | −2,5 | 8 | 3 | 55 ms | 2 | 20 / 62 m | −2 dB / 500 ms |
| `enemy_death_atst` | Enemies | −3 | 9 | 3 | 70 ms | 2 | 22 / 66 m | – |
| `enemy_death_atat` | Enemies | +0,5 | 10 | 2 | 400 ms | 2 | 34 / 100 m | −5 dB / 2,2 s |
| `step_snow` | Enemies | −13 | 2 | 4 | 65 ms | 4 (Pitch 0,90–1,10) | 7 / 26 m | – |
| `armor_clank` | Enemies | −19 | 1 | 2 | 420 ms | 2 (0,90–1,10) | 7 / 22 m | – |
| `step_atst` | Enemies | −4 | 7 | 2 | 160 ms | 2 (0,94–1,05) | 13 / 46 m | – |
| `step_atat` | Enemies | +1 | 9 | 2 | 320 ms | 2 (0,95–1,03) | 26 / 92 m | – |
| `amb_ice_creak` | Ambience | −14 | 2 | 2 | 1500 ms | 3 (0,92–1,06) | 9 / 40 m | – |

### 4.5 Endlos-Schleifen (`loops()`, 8 Stimmen im Loop-Pool)

| Schleife | Bus | Pegel | unit_size / max_distance |
|---|---|---|---|
| `sabre_hum_ahsoka` | Units | −15 dB | 5 / 22 m |
| `sabre_hum_anakin` | Units | −14 dB | 5 / 22 m |
| `enemy_motor_atst` | Enemies | −10 dB | 9 / 36 m |
| `enemy_motor_atat` | Enemies | −5 dB | 18 / 62 m |

Schleifen werden über Schlüssel verwaltet (`tower_<id>`, `enemy_<id>`):
`acquire_loop`, `update_loop(key, position, pitch, volume_offset_db)`, `release_loop`,
`release_loops_with_prefix`, `release_all_loops`. Positions-/Pitch-Updates laufen nur bei
Änderung (kein Schreibzugriff pro Frame). Beim Tod/Einschlag/Restart werden die Schleifen
freigegeben; ein voller Loop-Pool überspringt weitere Schleifen sauber.

## 5. Musik

| Zustand | Datei | Länge | Loop | Pegel |
|---|---|---|---|---|
| `menu` | `music_menu.wav` | 48 s | ja | −2,0 dB |
| `campaign` | `music_campaign.wav` | 36 s | ja | −2,5 dB |
| `calm` | `music_calm.wav` | 40 s | ja | −2,0 dB |
| `combat` | `music_combat.wav` | 40 s | ja | −1,5 dB |
| `boss` | `music_boss.wav` | 40 s | ja | −1,2 dB |
| `victory` | `music_victory.wav` | 14 s | nein (Einmalstück) | −1,0 dB |
| `defeat` | `music_defeat.wav` | 12 s | nein (Einmalstück) | −1,0 dB |

- Zwei Musikstimmen (A/B) für Crossfades: alter Zustand blendet linear aus (`stop` am Ende),
  neuer blendet ein (Einblenddauer max. 1100 ms). Standarddauer: nach `boss` 900 ms,
  nach `victory`/`defeat` 700 ms, nach `menu` 1500 ms, von `boss` weg 1200 ms, von
  `menu`/`campaign`/`victory`/`defeat` 1600 ms, sonst 1400 ms. `play_music(zustand)`
  startet einen bereits laufenden Zustand nicht neu; `stop_music(fade_ms)` blendet aus.
- Zustandswahl im Spiel (`Game._update_music_state`): **Boss > Kampf > ruhig** –
  Bossgegner aktiv → `boss`; Welle läuft → `combat`; Partie läuft ohne Welle → `calm`.
  Hauptmenü → `menu`, Kampagnenbildschirm → `campaign`, Sieg/Niederlage → `victory`/`defeat`.
- Musikdateien sind nahtlos geloopt (Schleifenflag wird beim Laden auf `LOOP_FORWARD` mit
  `loop_end` = Dateilänge gesetzt; die WAVs selbst enthalten keine Loop-Chunks).

## 6. Umgebung

- **5 zweidimensionale Schichten** (Bus `Ambience`), weich geblendet mit Zeitkonstante
  0,7 s (`AMBIENCE_TAU_SEC`), Pegel = Basis-dB + `linear_to_db(mix)`:

| Schicht | Datei | Basisträger | Menü | Gameplay |
|---|---|---|---|---|
| `wind_calm` | `amb_wind_calm.wav` | −13 dB | 0 | 1,0 |
| `wind_gust` | `amb_wind_gust.wav` | −12,5 dB | 0 | 0,72 × Kamerafaktor |
| `blizzard` | `amb_blizzard.wav` | −17 dB | 0 | 0,5 × Schneefaktor × Kamerafaktor |
| `deep` | `amb_deep.wav` | −9 dB | 0,7 | 0,8 |
| `space` | `amb_space.wav` | −10 dB | 1,0 | 0 |

- **3 räumliche Emitter** der Echo Base (nur im Gameplay): Generator (17,2 / 1,0 / 3,4 |
  5 m / 30 m | −13 dB), Radar (15,4 / 5,6 / −2,0 | 6,5 m / 36 m | −17 dB), fernes Schiff
  (34 / 26 / −38 | 26 m / 150 m | −10 dB).
- **Schneefall-Einstellung** (`graphics.snow`): Faktor aus 0,25 / 0,6 / 1,0 / 1,45 für
  aus / wenig / normal / viel – wirkt nur auf die Schneesturm-Lautstärke (keine Mechanik).
- **Kamera:** Faktor `clamp(0,72 + (horizontaler Abstand − 26) × 0,012 + max(0, y − 30) × 0,005, 0,5, 1,3)`
  hebt Böen und Schneesturm bei weiterer/höherer Kamera leicht an.
- **Eis-Knacken** (`amb_ice_creak`): zufällig im Gameplay alle 8–18 s (erster nach 7–13 s)
  an einer zufälligen Position nahe der Basis.
- `set_ambience_state("menu" | "gameplay" | "off")`; nicht benötigte Schichten werden
  gestoppt (keine stummen Dauerläufer).

## 7. Ducking

- `duck(db, seconds)` senkt Musik und Umgebung kurzzeitig ab; stärkere Absenkungen haben
  Vorrang, längere Laufzeiten werden verlängert. Rampe runter 120 ms linear, halten, Rampe
  hoch über 0,38 s (Rate `max(|Spitze|, 3 dB) / 0,38 s`). Angewendet wird der Wert auf den
  `AudioEffectAmplify` von `Music` (voll) und `Ambience` (0,55-fach).
- Automatisch über `duck_db`/`duck_ms` der Ereignisse (Tabellen oben): z. B. Wellenstart
  −5 dB / 1,6 s, Boss-Erscheinen −5,5 dB / 2,4 s, Boss-Tod −5 dB / 2,2 s, Artillerie
  −2,5 dB / 0,6 s, AT-ST-Explosion −2 dB / 0,5 s, UI-Start −3 dB / 0,7 s.
- Zeitbasis ist `Time.get_ticks_msec()`; Fades/Ducking/verzögerte Sounds laufen auch bei
  `Engine.time_scale = 0` (Pause) weiter.

## 8. Pools, Prioritäten, Grenzen, 3D

- **48 feste Kind-Player** (keine Nodes je Sound): 6 UI (`AudioStreamPlayer`, 2D),
  24 Welt (`AudioStreamPlayer3D`), 8 Loop (`AudioStreamPlayer3D`), 2 Musik (`AudioStreamPlayer`),
  5 Umgebungs-Schichten (`AudioStreamPlayer`) + 3 Umgebungs-Emitter (`AudioStreamPlayer3D`).
- **Stimmenwahl** (`_pick_voice`): Freie Stimme zuerst. Sind alle belegt, wird nur eine
  Stimme mit **niedrigerer oder gleicher Priorität** verdrängt (bei Gleichstand die älteste);
  höher priorisierte Sounds werden nie verdrängt – das neue Ereignis wird dann übersprungen.
  Erreicht ein Ereignis `max_instances`, weicht seine älteste eigene Stimme.
- **Cooldown** je Ereignis (Tabelle) verhindert Stapelung bei Sofort-Wiederholung; die
  Option `ignore_cooldown: true` existiert nur für Tests/QA.
- **Zufallsvarianten**: zufällige Datei je Ereignis, nie dieselbe wie beim vorherigen Mal
  (`_last_variant`); zusätzlich Pitch-Streuung, wo definiert (Tabelle).
- **Verzögerte Sounds**: `play_delayed` (Echtzeit-Warteschlange, max. 48 Einträge) für
  Anakins Hieb (+80 ms) und Gegner-Tod-Sounds (+60/+110 ms).
- **3D**: `ATTENUATION_INVERSE_DISTANCE`, `max_db = 0`, `panning_strength = 0.5`,
  Tiefenfilter ab 9 kHz (−9 dB), kein Doppler; `unit_size`/`max_distance` je Ereignis.
  Positionslose Ereignisse laufen 2D über ihren Bus.
- **Statistik** (Tests/QA): `played_counts`, `skipped_counts`, `total_played`,
  `total_skipped`, `total_stolen`, `reset_stats()`.

## 9. Zuordnung zu Spielereignissen

| Spielereignis | Sound |
|---|---|
| Menü betreten (`_enter_menu`) | `set_ambience_state("menu")`, Musik `menu`, alle Loops frei |
| Kampagnenbildschirm | Musik `campaign`; Zurück → `menu` |
| Partie starten / neu starten | `ui_start` bzw. `ui_restart`, Umgebung `gameplay`, Musik `calm`; `_reset_world` setzt Ressourcen-Guard zurück |
| Welle starten / Autostart | `event_wave_start` (+ Ducking), Musik `combat`; Autostart-Schalter `event_autostart` |
| Welle abgeschlossen | `event_wave_clear`; Musik zurück auf `calm` |
| Boss erscheint (AT-AT) | `event_boss_appear`, Musik `boss`, Motor-Loop `enemy_motor_atat` |
| Boss-Schaden | Schadensstufen `< 75 / 50 / 25 %` (`ceil(ratio×4)`) → je einmal `event_boss_damage` |
| Basis-Durchbruch | `event_base_breach` |
| Sieg / Niederlage (`_finish_battle`) | `event_victory`/`event_defeat` + Musik `victory`/`defeat`; bei Niederlage Loops frei |
| Turm bauen | `event_build_tower`; Jedi: `sabre_ignite_*` + Brumm-Loop `tower_<id>` |
| Turm auswählen | `ui_select` |
| Turm aufwerten | `event_tower_upgrade`, Loop-Pitch `1,0 + 0,05 × (Stufe − 1)`, `sabre_ignite_*` |
| Turm verkaufen | `event_tower_sell`, `sabre_retract_*`, Loop frei |
| Bau/Aufwertung nicht möglich | `ui_error` (+ HUD-Toast wie bisher) |
| Klon-Soldat schießt | `blaster_shot` (3 Varianten) |
| Klon-Schwerer schießt | `ion_shot` + `blaster_heavy_shot` (−4 dB) |
| Ahsoka Nahkampf | `sabre_swing_ahsoka` sofort; Treffer `hit_sabre` |
| Anakin Nahkampf | `sabre_swing_anakin` +80 ms verzögert (synchron zum Hieb); Treffer `hit_sabre` |
| Lichtschwert-Wurf (Stufe 2) | `sabre_throw_ahsoka` / `sabre_throw_anakin` |
| Projekttreffer | `hit_sabre`, `hit_ion`, `hit_blaster_trooper` / `hit_blaster_atst` / `hit_blaster_atat` |
| Projektilexplosion | `explosion_sabre` / `explosion_artillery` |
| Sturmtruppler stirbt | `explosion_trooper` + nach 60 ms `enemy_death_trooper` (−3 dB) |
| AT-ST stirbt | `explosion_atst` + nach 110 ms `enemy_death_atst` |
| AT-AT (Boss) stirbt | `enemy_death_atat` (3-s-Mehrstufenexplosion), Boss-Leiste aus, Musik → `calm`/`combat` |
| Schritte | über `EnemyVisual`-Schrittphase (jede halbe Gangperiode π ein Fußkontakt): Sturmtruppler `step_snow` + 22 % `armor_clank`, AT-ST `step_atst`, AT-AT `step_atat` |
| Gegner-Motoren | Loops `enemy_<id>` (`enemy_motor_atst`/`enemy_motor_atat`) bei Spawn, Tod, Durchbruch, Reset frei |
| Credits erhalten / ausgeben | `ui_credits_gain` / `ui_credits_spend` (Guard `_last_resources_audio`, kein Dauerfeuer) |
| Pause / Fortsetzen | `ui_pause` / `ui_resume` |
| Einstellungen / Handbuch / Dialoge | `ui_settings_open`, `ui_open`/`ui_close`/`ui_back`, `ui_confirm`, `ui_select`, `ui_dialog` (Bestätigungs- und Anzeige-Dialog), `ui_error` |
| Beenden | `ui_quit`; Quellfreigabe + geordnetes Fensterschließen (auch über das Fensterkreuz) |
| UI-Bedienung allgemein | Auto-Hooks: `BaseButton` Hover `ui_hover` / Klick `ui_click`, `OptionButton`-Popup `ui_dropdown`, `HSlider` `ui_slider`, `SwitchButton` `ui_toggle`/`ui_hover` |

Alle Hooks hängen an echten Ereignissen/Signalen (Turm abgefeuert, Projektil getroffen,
Gegner gestorben, Knopf gedrückt …), nicht an Per-Frame-Abfragen. Die Schrittauslösung ist
Teil der bestehenden Ganganimation (kein neuer Timer).

## 10. Einstellungen (Sound)

| Schlüssel | Standard | Typ | Wirkung |
|---|---|---|---|
| `sound.master` | 80 | 0–100 % | Bus `Master` |
| `sound.music` | 45 | 0–100 % | Bus `Music` |
| `sound.ambience` | 70 | 0–100 % | Bus `Ambience` |
| `sound.weapons` | 80 | 0–100 % | Bus `Weapons` |
| `sound.explosions` | 85 | 0–100 % | Bus `Explosions` |
| `sound.units` | 80 | 0–100 % | Bus `Units` |
| `sound.enemies` | 75 | 0–100 % | Bus `Enemies` |
| `sound.ui` | 70 | 0–100 % | Bus `UI` |
| `sound.mute` | `false` | bool | Master stumm (HUD-Tonknopf, Taste M) |
| `sound.mute_music` | `false` | bool | nur Musik stumm |
| `sound.mute_ambience` | `false` | bool | nur Umgebung stumm |

- Gespeichert in `user://settings.cfg` (Sektion `[sound]`, Schlüssel `values` als Dictionary;
  Tests/QA nutzen `EB_SETTINGS_PATH`, die echte Nutzerdatei bleibt unberührt).
- Alte Spielstände mit `sound.effects` werden migriert: der Wert gilt für `weapons`,
  `explosions`, `units`, `enemies`; unbekannte/ungültige Werte fallen auf den Standard zurück.
- Panel-Tab **Sound**: 8 Regler (Werte 0–100 %, Anzeige in %), Abschnitt Stummschaltung mit
  3 Schaltern, Abschnitt Test mit Knopf „Testton abspielen“ (`get_sound_test_button()`).
  Regler und Schalter wirken live als Vorschau über den Entwurf; „Übernehmen“ speichert und
  wendet an, „Abbrechen“ stellt die alten Werte wieder her, „Standardwerte“ setzt den
  Entwurf zurück. Der Testton (`ui_test`, −5 dB, Bus `UI`) nutzt den aktuellen Entwurf.

## 11. Tests

- **Gesamtlauf:** `349 Tests, 349 bestanden, 0 fehlgeschlagen` (33 Suiten, Exit 0),
  Befehl: `EB_SETTINGS_PATH="$TEMP/eb_settings_test.cfg" "$GODOT" --headless --path . --script res://tests/test_runner.gd`.
- **Neu `tests/test_audio_system.gd` (17 Tests):**
  1. `test_all_audio_files_exist_load_and_are_routed` – alle 109 Dateien laden, Bus-Zuordnung,
     Ereignis-/Musik-/Schleifen-Definitionen vollständig.
  2. `test_audio_manager_pools_and_buses` – 48 Kinder, Poolgrößen, Bus-Setup, Effekte.
  3. `test_play_routes_to_bus_position_and_cooldown` – 2D/3D-Routing, Bus, Cooldown.
  4. `test_random_variants_never_repeat_directly` – Zufallsvarianten ohne direkte Wiederholung.
  5. `test_delayed_sound_and_ducking_curve` – verzögerte Sounds und Ducking-Rampe (−6 dB).
  6. `test_priority_protection_and_instance_limits` – Verdrängungsregeln, Schutz hoher
     Prioritäten, `max_instances`, Statistik.
  7. `test_music_crossfade_loops_and_oneshots` – alle 7 Zustände, Crossfade, Loop/One-Shot.
  8. `test_loop_pool_acquire_update_release` – Schleifenpool, Update, Prefix-Freigabe, Poolgrenze.
  9. `test_ambience_states_snow_and_camera` – Menü/Gameplay/Off, Schnee- und Kamerafaktor,
     Emitter, Eis-Knacken.
  10. `test_ui_hooks_play_hover_click_slider_dropdown_toggle` – UI-Automatik.
  11. `test_game_menu_campaign_battle_music_and_ambience` – Menü/Kampagne/Spiel, Musikzustände.
  12. `test_game_tower_build_upgrade_sell_and_error_sounds` – Bau, Auswahl, Aufwertung,
     Verkauf, Fehler, Loops.
  13. `test_game_weapon_and_hit_sound_hooks` – Blaster, Ion, Lichtschwert, Treffer, Explosionen.
  14. `test_game_jedi_swings_throws_and_footsteps_are_synced` – Hiebe, Würfe, Schritte.
  15. `test_game_enemy_death_breach_and_boss_events` – Tod, Basis, Boss erscheinen/Schaden.
  16. `test_game_pause_settings_victory_defeat_restart_audio` – Pause, Einstellungen, Sieg,
     Niederlage, Neustart, Beenden.
  17. `test_mass_battle_respects_voice_and_instance_limits` – Massenkampf innerhalb der Grenzen.
- **Angepasste bestehende Tests:** `test_game_settings.gd`, `test_settings_panel.gd`,
  `test_graphics_and_settings_overhaul.gd` (neue Busse/Schlüssel, 8 Regler, 3 Schalter,
  Test-Sound, Legacy-Migration `effects`; keine Testfunktion gelöscht oder abgeschwächt).
- **Headless-Smoke:** `scenes/main.tscn`, 150 Frames, Exit 0, 0 Fehler. Godot meldet beim
  harten `--quit-after`-Abbruch teilweise „6 ObjectDB instances were leaked at exit“ – das
  sind noch nicht vom Audio-Thread freigegebene Stream-Playbacks, weil die Engine unmittelbar
  nach Frame 150 beendet wird. Gibt man das Spiel frei (oder beendet es über den geordneten
  Pfad, siehe unten), verschwindet die Meldung (geprüft: Freigabe + 5 Frames → keine Meldung).

## 12. Echter Fensterlauf 2560×1440 und Audio-Nachweis

Durchgeführt mit der echten Hauptszene im Fenster (nicht headless), gesteuert über ein
QA-Skript (`tmp_work/`, nach der Runde gelöscht), auf dem QA-Rechner:

- **Fenster/Viewport:** 2560×1440 (Bildschirm 2560×1440, NVIDIA RTX 4070, D3D12 Forward+).
  Das Spiel startet mit seiner gespeicherten Standardauflösung 1360×860; für die QA wurde
  wie im Einstellungsmenü auf `2560x1440` umgestellt (QA-eigene Einstellungsdatei unter
  `user://`, am Ende gelöscht).
- **Audio-Ausgabe:** Treiber **WASAPI**, Gerät „Default“, Mixrate 44100 Hz, gemeldete
  Ausgangslatenz 10 ms. Kein Dummy-Treiber.
- **Busse im Lauf:** 9 Busse mit den Standardwerten (Master −1,9 dB, Music −6,9 dB,
  Ambience −3,1 dB, Weapons −1,9 dB, Explosions −1,4 dB, Units −1,9 dB, Enemies −2,5 dB,
  UI −3,1 dB, Events 0,0 dB); Master 2 Effekte (Limiter + QA-Capture), Music/Ambience je
  1 Amplify. AudioManager mit 48 Kindern (6 UI, 24 Welt, 8 Loop, 2 Musik, 5 + 3 Umgebung).
- **Mitschnitt:** `AudioEffectCapture` als Insert-Effekt auf `Master` **vor** dem Limiter,
  jeder Frame gepuffert und segmentweise als 16-Bit-Stereo-WAV geschrieben
  (`tmp_work/qa_capture/`, 9 Segmente, nach der Runde gelöscht).
- **Eigenheit der Capture-Schnittstelle auf diesem System:** Die Ausgabe ist auf 4
  Stereopaare (Surround) konfiguriert. Godot 4.8 hängt deshalb je Mischschritt 4 × 512
  Frames an den Capture-Ringpuffer: Block 0 = vorderes Stereopaar (Nutzsignal), Blöcke 1–3
  = stumme Surround-Paare (bekanntes Godot-Verhalten, vgl. Issue #91133 / PR #92532). Roh
  ergab das 6 529 024 Frames (148,05 s bei 44100) für 37,01 s Echtzeit; nach Verwerfen der
  Stille-Blöcke bleiben 1 632 256 Frames = 37,01 s bei 44100 Hz, 0 Pufferüberläufe.
  Gegenprobe mit 1000-Hz-Testsinus: die Nutzblöcke ergeben 2000 Nulldurchgänge/s bei
  44100 Hz (korrekte Tonhöhe); die Wiedergabegeschwindigkeit wurde separat über die
  Stream-Endzeit geprüft (`music_victory.wav`, 14,0 s → `finished` nach 14 009 ms).
  Die Capture-Schnittstelle wird **nur** für die QA benutzt, nicht vom Spiel.
- **Bedienung im Lauf:** Menü (3,4 s) → Einstellungen/Sound-Tab (Screenshot, Testton,
  Master-Regler auf 65 % → Bus live −3,7 dB) → „Übernehmen“ (Datei geschrieben,
  `sound.values.master=65`, Bus −3,7 dB, Panel zu) → Master zurück auf 80 % → neue Partie
  (2,6 s ruhig) → 4 Türme bauen (Ahsoka, Klon-Soldat, Klon-Schwerer, Anakin), Ahsoka auf
  Stufe 3 → Welle 1 starten (8,4 s Kampf) → AT-ST und AT-AT rufen (Bossmusik, Bossbalken)
  → AT-AT töten (3,6 s Mehrstufenexplosion) → Sieg auslösen (3,4 s) → Neustart → Niederlage
  auslösen (3,4 s). Screenshots nach jedem Abschnitt.

### 12.1 Segmentanalyse (Mitschnitt auf Master vor Limiter)

| Segment | Dauer | RMS | Spitze | Crest | Bass/Mitte/Höhen | Clipping | DC |
|---|---|---|---|---|---|---|---|
| 01 Menü (Menümusik + Raum + UI) | 3,41 s | −20,4 dBFS | −8,7 dBFS | 11,3 dB | 0,80 / 0,59 / 0,14 | 0 | 0,0002 |
| 02 Sound-Tab (Testton, Regler, Übernehmen) | 1,95 s | −19,2 dBFS | −4,1 dBFS | 14,1 dB | 0,58 / 0,77 / 0,25 | 0 | −0,0002 |
| 03 Ruhiger Spielstart (Kampagnenmusik + Hoth) | 2,60 s | −22,2 dBFS | −8,4 dBFS | 14,3 dB | 0,78 / 0,61 / 0,13 | 0 | −0,0001 |
| 04 Bau & Aufwertung | 1,46 s | −21,5 dBFS | −7,8 dBFS | 12,7 dB | 0,78 / 0,61 / 0,14 | 0 | 0,0003 |
| 05 Kampf (Welle 1) | 8,35 s | −19,2 dBFS | −4,3 dBFS | 15,5 dB | 0,90 / 0,42 / 0,09 | 0 | 0,0001 |
| 06 Boss (AT-AT, Bossmusik) | 3,34 s | −18,4 dBFS | −3,6 dBFS | 15,0 dB | 0,81 / 0,58 / 0,12 | 0 | −0,0002 |
| 07 Boss-Tod (Mehrstufenexplosion) | 3,61 s | −23,1 dBFS | −10,3 dBFS | 12,0 dB | 0,86 / 0,49 / 0,10 | 0 | 0,0025 |
| 08 Sieg (Stinger + Siegmusik) | 3,41 s | −15,9 dBFS | −2,4 dBFS | 13,8 dB | 0,64 / 0,73 / 0,25 | 0 | 0,0002 |
| 09 Niederlage (Stinger + Niederlagemusik) | 3,41 s | −15,4 dBFS | −2,0 dBFS | 13,6 dB | 0,87 / 0,49 / 0,07 | 0 | 0,0007 |

(RMS/Spitze aus der 16-Bit-Mitschrift; Crest/Frequenzbänder/DC aus der Mono-Mischung des
Analysewerkzeugs. Das Werkzeug meldet „PROBLEME=5“, weil seine Asset-Regel „Spitze ≥ −6 dBFS“
für normalisierte Quelldateien gilt – die Mischsegmente haben bewusst Kopfraum; Clipping = 0
in allen Segmenten, Spitzen nie über 0 dBFS, auch vor dem Limiter.)

### 12.2 Wiedergabezähler des Laufs

- 190 Wiedergaben, 6 wegen Cooldown übersprungen, 1 Stimme verdrängt – Grenzen und
  Prioritäten greifen also auch im echten Lauf, ohne Aussetzer.
- Ausgelöste Ereignisse (Auszug): `blaster_shot` 20, `blaster_heavy_shot` 11, `ion_shot` 10,
  `sabre_throw_ahsoka` 22, `explosion_sabre` 22, `hit_ion` 9, `hit_blaster_trooper` 7,
  `hit_blaster_atat` 6, `hit_blaster_atst` 1, `step_snow` 6, `step_atst` 3, `step_atat` 3,
  `armor_clank` 2, `enemy_death_trooper` 10, `enemy_death_atst` 1, `enemy_death_atat` 1,
  `enemy_motor_atst` 1, `enemy_motor_atat` 1, `event_boss_appear` 1, `event_wave_start` 1,
  `event_wave_clear` 1, `event_victory` 1, `event_defeat` 1, `event_tower_upgrade` 2,
  `event_build_tower` 1, `sabre_ignite_ahsoka` 3, `sabre_ignite_anakin` 1,
  `sabre_hum_ahsoka` 1, `sabre_hum_anakin` 1, `ui_test` 1, `ui_start` 2, `ui_hover` 3,
  `ui_click` 1, `ui_confirm` 1, `ui_select` 1, `ui_settings_open` 1, `ui_restart` 1,
  `ui_credits_gain` 14, `ui_credits_spend` 4, `amb_ice_creak` 1.
- Musikzustände im Lauf: `menu` → `calm` → `combat` → `boss` → nach Boss-Tod `calm` →
  `victory`; nach Neustart `calm` → `defeat`.
- Einstellungs-Persistenz im Lauf: Regler 65 % → Bus sofort −3,7 dB; nach „Übernehmen“
  Datei geschrieben (`sound.values.master=65`), Bus −3,7 dB, Panel geschlossen.

### 12.3 Belegbilder (`docs/screenshots/audio_overhaul_2560x1440/`)

| Datei | Inhalt |
|---|---|
| `01_main_menu.png` | Hauptmenü (Menümusik + Raum-Ambiente aktiv) |
| `02_sound_settings.png` | Einstellungen → Sound-Tab: 8 Regler, Schalter, Test-Knopf |
| `03_calm_gameplay.png` | Ruhiger Spielstart auf Hoth |
| `04_battle_combat.png` | Welle 1 im Kampf (Türme, Gegner, Treffer) |
| `05_boss_atat.png` | AT-AT-Boss mit Boss-Leiste |
| `06_victory.png` | Sieg-Overlay |
| `07_defeat.png` | Niederlage-Overlay |

Sichtprüfung aller sieben Aufnahmen (2560×1440): Panel sauber und vollständig lesbar
(Regler mit Prozentwerten, Erklärtexte, Schalter, Fußleiste), HUD/Menüs unverändert,
Szenen wie im Ausgangszustand (keine Grafik-/Gameplay-Änderung durch das Soundsystem).

## 13. Ehrliche Grenzen und nicht Geprüfte Dinge

- **Kein menschliches Anhören:** Die QA-Maschine wurde nicht von einer Person beschallt;
  alle Aussagen zur Wiedergabe beruhen auf dem gerenderten Master-Mitschnitt (Pegel,
  Spitzen, Bänder, Clipping, DC) und den Messwerten. Ob die Klänge subjektiv gefallen,
  wie gut die Musikstücke komponiert wirken oder ob ein Loop-Naht bei einem der vier
  Schleifen mit Naht > 2× hörbar ist, wurde **nicht** mit Ohren geprüft.
- **Lautsprecher-/Kopfhörerausgabe:** Geprüft wurde, dass WASAPI mit echtem Gerät und
  korrekter Echtzeit-Geschwindigkeit rendert; die elektroakustische Ausgabe an Lautsprechern
  oder Kopfhörern (Raumakustik, Geräte-Lautstärke, Kanalzuordnung am Endgerät) wurde nicht
  messtechnisch erfasst. Die Surround-Capture-Eigenheit (4 Stereopaare) betrifft nur das
  QA-Werkzeug, nicht die im Spiel gerenderten Busse.
- **Testabdeckung:** Die 17 Audio-Tests prüfen Definitionen, Routing, Grenzen, Ducking,
  Musikzustände, Umgebung und die Spiel-Hooks; sie ersetzen kein subjektives Mischen.
- **`--quit-after`-Smoke:** kann die oben beschriebene ObjectDB-Warnung (6 Playbacks) beim
  harten Abbruch ausgeben; kein Fehler, Exit 0. Der geordnete Beenden-Pfad (Menü „Spiel
  beenden“ oder Fensterkreuz) spielt `ui_quit`, stoppt alle Quellen, löst Streams und
  beendet dann das Fenster.
- **Nicht geändert:** Spielwerte, Wellen, Gegner, Türme, Modelle, Animationen, Menüaufbau,
  Grafikeinstellungen. Die einzige sichtbare Änderung außerhalb des Sounds ist der
  Sound-Tab im Einstellungsfenster (8 Regler, 3 Schalter, Test-Knopf statt zuvor 3 Regler
  mit Hinweis „keine Wiedergabe“).

## 14. Dateien dieser Runde

- **Neu:** `scripts/audio/audio_defs.gd`, `scripts/audio/audio_manager.gd`,
  `tools/audio_synth/{Dsp,Sfx,Ambience,Music,Program}.cs`, `assets/audio/**` (109 WAV +
  `.import`), `tests/test_audio_system.gd`, `docs/AUDIO_SYSTEM.md`,
  `docs/screenshots/audio_overhaul_2560x1440/` (7 PNG).
- **Geändert:** `scripts/settings.gd`, `scripts/ui/settings_panel.gd`,
  `scripts/game/game.gd`, `scripts/entities/enemy.gd`, `scripts/entities/enemy_visual.gd`,
  `scripts/ui/confirm_dialog.gd`, `scripts/ui/display_confirm.gd`,
  `tests/test_game_settings.gd`, `tests/test_settings_panel.gd`,
  `tests/test_graphics_and_settings_overhaul.gd`, `docs/GRAPHICS_AND_SETTINGS.md`,
  `PROJECT_STATUS.md`, `AGENTS.md`.
- **Nicht angefasst:** `user://settings.cfg` des Nutzers; temporäre QA-/Build-Dateien lagen
  in `tmp_work/` bzw. unter `user://qa_*` und wurden entfernt.

## 15. Qualitätsrunde 10 (25.12.2026)

- **Behobener Doppel-Sound:** `HoloNodeButton` löste beim Drücken `ui_click` (Control-Hook)
  und zusätzlich `ui_confirm`/`ui_error` aus. `HoloNodeButton` setzt jetzt
  `set_meta("eb_sfx_press", "")`; `AudioManager._on_control_pressed` kehrt bei leerem
  Meta-Wert früh zurück. Eigene Meta-Werte ersetzen den Klick weiterhin. Tests:
  `test_control_press_meta_can_delegate_or_replace_the_click_sound`,
  `test_skill_node_press_plays_exactly_one_feedback_sound`.
- **Technische Audio-QA (Fenster 1920×1080, `EB_SETTINGS_PATH`, Master-Capture):**
  60/60 Ereignisse nicht stumm, keine Instanzlimit-Überschreitung; 6 Musikzustände hörbar
  (Music RMS −22…−17 dB, Peak −5,3…−1,1 dB); Schleifen mit Kamera-Listener Units −20/−19,8 dB,
  Enemies −12/−4,3 dB, Ambience −27,5/−30,2 dB; Gameplay-Lauf mit 10 Türmen: Wellenstart 1,
  Bau 3, Blaster 33, Treffer 27, Tod/Explosion 20/10, Credits 12, Wellenende 1; Sieg/Pause
  spielen Events/Music. Einziger auffälliger Bus-Messwert (`explosion_artillery` −43,4 dB im
  falschen Mitschnitt) ist ein Ausklang-Artefakt desselben Busses, keine Fehlzuordnung.
- **Slider und Persistenz:** Musik 0 % senkt den Master-Mitschnitt um 3,1 dB RMS / 4,4 dB Peak
  (nur Musik); Master 20 % = −14,0 dB Bus (`linear_to_db(0.2)`); Master-Slider 0/70/100 % →
  Spitzen −10,3/−9,1/−6,1 dB. Musik 33 % / Master 65 % gespeichert und nach Neuladen exakt
  wieder angewendet. Messgrenze: Bus-Captures sind pre-fader und ändern sich nicht mit dem
  eigenen Bus-Regler.
- **Unverändert:** Bus-Layout (Master, Music, Ambience, Weapons, Explosions, Units,
  Enemies, UI, Events), 109 WAVs, Ducking, Schleifenpool. `event_tower_upgrade` bleibt tote
  Definition (Alt-Upgrade, Runde 5).
- **Ehrliche Grenze:** Keine Hörkontrolle; alle Aussagen sind technische Messungen
  (`docs/QUALITAETSRUNDE_2026-12.md` §1–§2).
