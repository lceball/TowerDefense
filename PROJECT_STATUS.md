# Projektstatus – Star Fight (Godot 4.8)

Stand: **24.12.2026** – **UI/UX-Overhaul** abgeschlossen, inklusive **Runde 2** (Einstellungsrad
aus dem HUD entfernt, HUD und Rucksack benutzerfreundlicher und intuitiver gestaltet; nach
Sound- & Audio-Overhaul sowie Performance- und Einstellungs-Overhaul). **365/365 Tests grün**
(34 Suiten), Headless-Smoke fehlerfrei (Exit 0), Fenster-QA bei 2560×1440 (26 Screenshots,
0 Fehler im QA-Treiber), Dokumentation vollständig.
Leitdokumente: `docs/UI_UX_OVERHAUL.md` (HUD, Einsatzrucksack, Designsystem, Tests, Fenster-QA),
`docs/AUDIO_SYSTEM.md` (Soundsystem, 109 Klänge, Ereignisse, Tests, QA),
`docs/GRAPHICS_AND_SETTINGS.md` (alle Optionen), `docs/PERFORMANCE_AUDIT.md` (Analyse,
Optimierungen, Messwerte), Regeln: `AGENTS.md`.
Frühere Runden (Game-Overhaul, Charakter-Overhaul, Visual-Runde, Multi-Planeten-Architektur,
Gegnerlauf) bleiben als Historie in `docs/ABSCHLUSSBERICHT_*.md` dokumentiert; Spielwerte,
Namen, Welten, Einheiten, Gegner und die 10 Originalwellen sind unverändert.

## 1. Aktueller Projektzustand

| Bereich | Stand |
|---|---|
| Engine / Technik | Godot 4.8 Stable, GDScript, Forward+, D3D12; `window/stretch`: `canvas_items` / `expand`, Basis 1280×720 |
| Spielmodus | Einzelspieler-Tower-Defense, 4 Einheiten (je 3 Stufen), 3 Gegnertypen, 10 Originalwellen, nur Hoth/Echo Base (unverändert) |
| Tests | 34 Suiten, **365 Tests, alle grün** (headless, Exit 0, Lauf vom 24.12.2026); vorher 34 Suiten / 362 Tests, davor 33 Suiten / 349 Tests |
| Smoke-Test | `scenes/main.tscn`, 150 Frames headless, Exit 0, 0 Fehlerzeilen im Log; bei hartem `--quit-after` ggf. ObjectDB-Warnung (6 Audio-Playbacks), siehe `docs/AUDIO_SYSTEM.md` §11 |
| Ingame-UI | Neues HUD ohne Einstellungsrad (Einstellungen über Pausenmenü, P oder Esc), interaktiver Einsatzrucksack (Hover öffnet, Klick heftet an, 190 ms Schließverzögerung, 4 Karten 132×156, Status-Pille, „Abbrechen“/„Schließen“, Hinweiszeile), strukturiertes Trupp-Panel (Aktionsknöpfe nur bei Auswahl), neue Boss-Leiste, neues Pausenmenü inkl. „Spiel verlassen“, Sieg-/Niederlage-Overlay mit Statistiken; Designsystem mit 24 Vektor-Icons und 4 Vektorporträts (`docs/UI_UX_OVERHAUL.md` §6/§13) |
| Fenster-QA UI | `docs/screenshots/ui_ux_overhaul_2560x1440/` – 26 PNG, 2560×1440; echter Fensterlauf mit skriptgesteuerter Maus (Warp + Viewport-Ereignisse), 0 Fehler, 49,9 s (Details `docs/UI_UX_OVERHAUL.md` §10) |
| Fenster-QA | `docs/screenshots/settings_overhaul_2560x1440/` – 19 PNG, 2560×1440 (Hauptmenü, Kampagne, alle 8 Einstellungs-Tabs, Anzeige-Bestätigung, Vollbild, Gameplay Hoch/Niedrig/Ultra, pausierte Einstellungen, Hilfe) |
| Fenster-QA Sound | `docs/screenshots/audio_overhaul_2560x1440/` – 7 PNG, 2560×1440 (Menü, Sound-Tab, ruhiger Start, Kampf, Boss, Sieg, Niederlage) + Master-Audio-Mitschnitt (9 Segmente, 37,0 s) im echten Fensterlauf mit WASAPI |
| Soundsystem | 109 eigene WAVs (73 MB), 9 Busse, 60 Ereignisse, 7 Musikstücke, 5 Umgebungs-Schichten + 3 Emitter, 48 feste Pool-Player, Ducking, 8 Regler + 3 Schalter + Testton |
| Sicherungspunkte | `$TEMP/eb_backup_pre_ui_overhaul/` (Stand vor dem UI/UX-Overhaul), `$TEMP/eb_backup_pre_perf/` (Stand vor dem Performance-Overhaul); liegen außerhalb des Projekts in `%TEMP%` und können jederzeit gelöscht werden |
| Einstellungsdatei | `user://settings.cfg` (Tests/Messungen nutzen `EB_SETTINGS_PATH`; die echte Datei blieb unberührt) |

## 2. Performance (2560×1440, VSync aus, FPS-Limit aus, Present-Limit ≈ 110 Hz)

**Baseline (Originalstand, Profil Hoch, 60 s bzw. 20 s, Median aus 3 Läufen):**

| Szenario | Ø FPS | p99 ms | Worst ms | 1 %-Low | CPU Phys ms | GPU ms | Draw Calls |
|---|---|---|---|---|---|---|---|
| Hauptmenü | 110,0 | 9,26 | 9,89 | 107,9 | 0,04 | 1,72 | 273 |
| Leere Szene | 110,0 | 9,22 | 9,68 | 108,5 | 0,04 | 2,05 | 1 160 |
| Normal (8 Türme, 22 Gegner) | 110,0 | 11,25 | 13,55 | 88,9 | 2,38 | 2,14 | 2 117 |
| Originalwelle 1 | 110,0 | 10,08 | 24,53 | 99,2 | 2,58 | 2,08 | 1 459 |
| Original-Bosswelle (Welle 10) | 109,9 | 10,87 | 24,77 | 92,0 | 3,01 | 2,18 | 1 554 |
| Kamerarotation | 110,0 | 11,32 | 13,68 | 88,3 | 2,44 | 2,15 | 1 970 |
| 100 Gegner (Stress) | 99,9 | 15,14 | 17,19 | 66,0 | 6,49 | 2,45 | 4 549 |
| 300 Gegner (Stress) | 23,2 | 54,37 | 58,62 | 18,4 | 15,21 | 4,38 | 10 749 |
| Mischlast 24 Türme + 80 Gegner (Stress) | 74,8 | 23,22 | 39,20 | 43,1 | 11,34 | 3,14 | 4 613 |

- **Present-Limit:** Alle regulären Szenarien liegen bei ~110 fps (p50 ≈ 9,09 ms) – das ist
  das Present-Limit der Messmaschine, keine GPU-/CPU-Grenze (GPU 1,7–2,2 ms). Das Ziel
  „stabil ≥ 60 FPS bei 2560×1440“ wird im regulären Spiel deutlich erreicht.
- **Engpass:** CPU/Physik bei extremen Gegnerzahlen (300 Gegner = 23 fps, GPU nur 4,4 ms);
  Skalierung über Draw Calls (10 749) und Physik (15,2 ms).
- **Nachmessung:** Die vollständige Nachmessreihe, die Profil-Matrix und der
  30-Minuten-Stabilitätstest wurden auf Wunsch des Auftraggebers vor dem Start beendet.
  Gemessen und dokumentiert sind: Baseline (oben), Mikro-Benchmarks vor/nach jeder
  Optimierung und ein 4-s-Kontrolllauf (`normal` 110,0 fps; `enemies100` 94,9 fps – im
  Baseline-Streubereich, kein Regress). Details und Ehrlichkeitseinordnung:
  `docs/PERFORMANCE_AUDIT.md`.

### Neue Optimierungen (alle per Mikro-Benchmark belegt)

| Optimierung | Vorher | Nachher |
|---|---|---|
| `CharacterRig.apply()` Dirty-Check + `pose_cache`; `CharacterAnim.clone_pose` schneller Pfad | `clone_visual` 59,6 µs | **19,2 µs (−68 %)** |
| `Tower.advance` gesamt | 54,8 µs | **33,1 µs (−40 %)** |
| `Targeting.candidates` Frame-Cache + Fortschritts-Vorprüfung in `Tower.find_target` | 1 Gruppenabfrage je Turm und Frame (~60 µs/Suche) | 1 Abfrage je Frame für alle Türme |
| `EnemyVisual` Bodenkontakt: Parallel-Arrays + affine Winkelformel, Idle-Kurzschluss, Slow-Ring-Guard | AT-AT 13,8 µs | **8,9 µs (−36 %)** |
| `Enemy.advance` gesamt | 32,5 µs | **22–27 µs (−17…−32 %)** |
| `EnemyVisual._update_materials` nur bei Änderung; Lebensbalken-Kamerabasis gecacht | Schreibzugriff je Gegner/Frame | nur bei Änderung |
| `SnowOverlay`: vorberechnete Tabellen | 186 / 372 µs | **37 / 61 µs (−80 / −84 %)** |

Alle Optimierungen sind reine Rechen-/Cache-Änderungen ohne Bildänderung. Details zu
Dateien, Nebenwirkungen und Grenzen: `docs/PERFORMANCE_AUDIT.md`.

## 3. Grafikmenü – alle neuen Optionen (Kurzfassung)

Vollständige Referenz mit Schlüsseln, Standardwerten, Engine-Eigenschaften, Neustartbedarf
und Einschränkungen: **`docs/GRAPHICS_AND_SETTINGS.md`**.

- **Grafikprofile:** Sehr niedrig, Niedrig, Mittel, **Hoch (Standard = bisheriges Bild)**,
  Ultra, Benutzerdefiniert. Jedes Profil setzt 12 Werte gleichzeitig (`aa`, `scaling`,
  `scaling_mode`, `shadows`, `ssao`, `glow`, `fog`, `texture_filter`, `particles`, `snow`,
  `env_detail`, `decor`); manuelle Änderung schaltet automatisch auf „Benutzerdefiniert“.
- **Anzeige:** Auflösung (aus tatsächlich verfügbaren Modi bis zur physischen
  Bildschirmgröße + native + Standard), Fenster/Randloses Fenster/Vollbild, V-Sync,
  FPS-Limit 0/30/60/90/120/144/165/240, „Anzeige auf Standard zurücksetzen“.
- **Bestätigung bei Anzeigeänderungen:** `DisplayConfirmDialog` (10 s, Behalten/Enter,
  Zurück/Esc, automatische Rückkehr zu den vorherigen Werten). Gespeichert wird erst nach
  Bestätigung.
- **Rendering:** 3D-Renderauflösung 50/59/67/77/85/100 % + Supersampling 125/150 %;
  Skalierungsmodus Bilinear / FSR 1.0 / FSR 2.2; UI bleibt in voller Auflösung.
- **Kantenglättung:** Aus, FXAA, MSAA 2×, 4×, 8×, TAA – gegenseitig ausschließend.
- **Texturen:** Texturfilter (Bilinear/Trilinear/Anisotrop, live auf alle `BaseMaterial3D`)
  und Anisotropie-Stärke 2×/4×/8×/16× (**Neustart**, gekennzeichnet).
- **Schatten:** Aus/Niedrig/Mittel/Hoch/Ultra mit Atlas 2048/4096/8192, 2 vs. 4 Cascades,
  Reichweite 56/74/95/120 m, Filter/Blend, Fülllicht-Ausgleich.
- **SSAO:** Aus/Niedrig/Mittel/Hoch/Ultra (echte Parameter Radius, Intensität, Power,
  Detail, Light Affect). **Glow** an/aus. **Nebel:** Aus/Niedrig/Mittel/Hoch.
- **Nicht verwendet und daher ohne Option (im Panel erklärt):** SSIL, SSR, volumetrischer
  Nebel, Tiefenunschärfe, Bewegungsunschärfe, LOD-System.
- **Effekte/Umgebung:** Partikelqualität (Niedrig/Mittel/Hoch/Ultra, nur Optik),
  Schneefall (Aus/Wenig/Normal/Viel), Umgebungsdetailqualität, Dekorationssichtweite
  (Sternenzerstörer 340/560/0 m; im Hauptmenü immer sichtbar). Keine Mechanik-Wirkung.

## 4. Allgemeine Einstellungen (Kurzfassung)

- **Sound:** 8 Bus-Regler (Master 80, Musik 45, Umgebung 70, Waffen 80, Explosionen 85,
  Einheiten 80, Gegner 75, UI 70), Mute gesamt (HUD/Taste M), Musik separat aus,
  Umgebung separat aus, Test-Sound; sofort live als Vorschau, dauerhaft in
  `user://settings.cfg`, Legacy `sound.effects` wird migriert. Vollständige Beschreibung:
  `docs/AUDIO_SYSTEM.md`.
- **Steuerung:** 16 Aktionen, Neuvergabe, Konfliktmeldung, Standardbelegung (erhalten und
  getestet), HUD zeigt neue Tasten.
- **Kamera:** Maus-Empfindlichkeit 40–180 %, Rotations- und Zoomtempo 50–200 %,
  Trägheit, horizontale/vertikale Achse umkehren; Standard = bisheriges Spielgefühl.
- **Gameplay (reine Anzeige/Bedienung):** Standard-Spielgeschwindigkeit (1×/2×/3×),
  Autostart für neue Partien, Pause bei Fokusverlust, Lebensbalken immer, Schadenszahlen
  (neu, Standard an; „!“ bei Flächenschaden), Bildschirmwackeln (Standard an; Aus =
  ruhiger), Tooltips, Hinweise, Bestätigungsdialoge.
- **Barrierefreiheit:** UI-Skalierung 80–140 % (5er-Schritte, `Window.content_scale_factor`),
  reduzierte Bewegung (Menü-Drift aus, Kamerafahrten sofort, Wackeln aus), erhöhter
  Szenenkontrast (Kontrast 1,24/Sättigung 1,20).
- **Speicherung:** alle Schlüssel in `user://settings.cfg` (`graphics`, `sound`, `keys`,
  `camera`, `gameplay`, `a11y`), Validierung/Standardrückfall, Migration alter Spielstände,
  Speichern/Laden/Neustart getestet. Einzige Neustart-Option: Anisotropie-Stärke.
- **Live-Vorschau:** jede Änderung im Panel wirkt sofort (ohne Speichern); „Abbrechen“/Esc
  stellt alles wieder her. „Standardwerte“ setzt den kompletten Entwurf zurück.

## 5. Sound-Overhaul (24.12.2026)

- **Architektur:** `scripts/audio/audio_defs.gd` (60 Ereignisse, 4 Schleifen, 7 Musikstücke,
  5 Umgebungs-Schichten, 3 Emitter) und `scripts/audio/audio_manager.gd` (feste Pools:
  6 UI-, 24 Welt-, 8 Loop-, 2 Musikstimmen, 5 + 3 Umgebung = 48 Kinder; Prioritäten,
  `max_instances`, Cooldowns, Anti-Wiederholung, Zufallsvarianten, Pitch-Streuung,
  räumliche 3D-Quellen mit Entfernungsabfall, verzögerte Sounds, Ducking, Musik-Crossfade,
  UI-Automatik). Kein Autoload; `Game` erzeugt den Manager. Kein Per-Frame-Trigger.
- **Klänge:** 109 WAVs (16 Bit, 44,1 kHz, stereo, 73 MB) in `assets/audio/` – komplett
  prozedural mit `tools/audio_synth/` (C#-Synthesizer, `csc.exe`) erzeugt: 21 UI, 11 Events,
  37 Waffen, 22 Gegner, 11 Umgebung, 7 Musikstücke (Menü 48 s, Kampagne 36 s, ruhig/Kampf/Boss
  je 40 s loopend; Sieg 14 s, Niederlage 12 s). Analyse: 0 Clipping, Loop-Nähte 0,12–3,03×
  eines normalen Sample-Schritts.
- **Busse:** Master + Music, Ambience, Weapons, Explosions, Units, Enemies, UI, Events;
  Limiter auf Master, Amplify auf Music/Ambience für Ducking (Bus-Regler bleiben unabhängig).
- **Musikzustände:** Menü, Kampagne, ruhig, Kampf, Boss, Sieg, Niederlage; Regel
  Boss > Kampf > ruhig; Crossfade 700–1600 ms; Sieg/Niederlage als Einmalstücke.
- **Umgebung:** 5 2D-Schichten (Wind, Böen, Schneesturm, Tiefe, Weltraum) + Generator,
  Radar und fernes Schiff an der Basis; Schneefall-Stufe und Kameradistanz beeinflussen
  Böen/Schneesturm; Eis-Knacken zufällig alle 8–18 s.
- **Hooks:** Turmbau/-aufwertung/-verkauf, Klon-Soldat, Klon-Schwerer, Ahsoka/Anakin
  (Hiebe, Würfe, Zünden/Einfahren, Brummschleifen, Aufwertungs-Pitch), Projektiltreffer,
  Explosionen, Gegner-Tod (Sturmtruppler/AT-ST/AT-AT), Schritte aus der Ganganimation,
  Gegner-Motoren, Boss-Erscheinen, Boss-Schadensstufen (< 75/50/25 %), Basis-Durchbruch,
  Wellenstart/-klar, Autostart, Credits ±, Pause/Fortsetzen, Einstellungen, Dialoge,
  Sieg/Niederlage, Neustart, Beenden (`ui_quit`, geordnete Quellfreigabe, Fensterkreuz).
- **Tests:** 349/349 grün; neu `tests/test_audio_system.gd` (17 Tests), Settings-Tests auf
  neue Busse/Schlüssel angepasst.
- **Fenster-QA 2560×1440:** echter Fensterlauf (WASAPI, 44,1 kHz, 10 ms Latenz, 9 Busse,
  48 Manager-Kinder). Master-Mitschnitt über `AudioEffectCapture` vor dem Limiter:
  9 Segmente (Menü, Sound-Tab mit Testton/Regler 65 % → Bus −3,7 dB/Übernehmen mit Datei
  `master=65`, ruhiger Start, Bau/Aufwertung, Kampf, Boss, Boss-Tod, Sieg, Niederlage),
  37,0 s Nutzsignal, RMS −23,1…−15,4 dBFS, Spitzen −10,3…−2,0 dBFS, 0 Clipping, 0 DC-
  Auffälligkeiten; 190 Wiedergaben, 6 Cooldown-Skips, 1 Verdrängung. Capture-Eigenheit auf
  Surround-System (4 Stereopaare → 4×512-Frames je Mischschritt) dokumentiert und dezimiert.
  Details, Segmenttabelle und Grenzen: `docs/AUDIO_SYSTEM.md` §12.

---

## 6. UI/UX-Overhaul (24.12.2026)

Vollständiger Neuaufbau der Ingame-Oberfläche; Konzept, Designsystem, Tests und Fenster-QA
im Detail: **`docs/UI_UX_OVERHAUL.md`**. Gameplay, Einheiten, Gegner, Modelle, Animationen,
Werte, Wellen, Türme, Platzierungsregeln, Economy und Balance blieben unverändert.

- **Designsystem:** Sci-Fi-Tokens und Stylebox-Funktionen in `UIStyle` (`HOLO`, `AMBER`, `ROSE`,
  `MINT`, HUD-Flächen, `hud_panel_box`, `holo_button_box`, `unit_card_box`, `end_stat_box`,
  `holo_sheet_box`, `holo_boss_box` …), abgeschrägte Ecken in `GlassStyleBox` (`chamfer`,
  `chamfer_mask`), 24 prozedurale Vektor-Icons (`UIIcon`, `scripts/ui/ui_icon.gd`) und vier
  Vektorporträts (`UnitPortrait`, `scripts/ui/unit_portrait.gd`). Alte Tokens bleiben gültig.
- **HUD (`scripts/ui/hud.gd`, neu geschrieben):** Kommandozeile oben links (Credits, Leben,
  Welle, Gegner, Türme + Icon-Leiste mit Trennlinie: Ton, Ansicht zurücksetzen, Pause, Hilfe;
  **kein Einstellungsrad** mehr), dynamischer Phasen-Chip, rechte Spalte mit Wellensteuerung
  (Start mit Tooltip „Welle starten (Leertaste)“, Fortschritt, Tempo 1×–4×, Autostart) und
  Trupp-Panel (Porträt, Stufe, echte Werte; Upgrade/Verkaufen nur bei ausgewählter Einheit,
  Leerzustand kompakt mit 109 px ohne tote Knöpfe), Hilfe-Panel (392 px, vier Abschnitte,
  überlappt auch bei offenem Rucksack nicht), ein Toast, dunkle Kamera-Hinweis-Pille,
  Boss-Leiste mit Schadensschatten, Sieg-/Niederlage-Overlay mit Statistik-Chips (inkl.
  „Erhaltene Credits +N“). Öffentliche Getter und Texte blieben erhalten.
- **Einsatzrucksack (Runde 2):** geschlossen nur kompakter Tab (70×96) unten links; öffnet per
  Hover (Hover-Bereich = Tab ∪ Panel, je 8 px Toleranz), Schließverzögerung 190 ms
  (`BACKPACK_CLOSE_DELAY_MS`), Abbruch bei Wiedereintritt; Klick auf den Tab heftet an
  (zweiter Klick löst), aktive Auswahl sperrt Schließen, Esc/Rechtsklick oder der
  Kopfknopf „Abbrechen“ heben die Auswahl auf, „Schließen“ schließt sofort (ohne
  Sofort-Wiederöffnen durch Hover im alten Panelbereich). Panel 576×225 mit Status-Pille
  („BEREIT · EINHEIT WÄHLEN“, „AKTIV · NAME“, „PLATZIERT · NAME“, „AUSWAHL AUFGEHOBEN“,
  „ANGEHEFTET · BLEIBT OFFEN“) und Hinweiszeile; vier Karten (132×156, Porträt 38 px, Kosten
  14 px, Beschreibung 12 px) für genau die bestehenden Einheiten `clone_trooper`,
  `clone_heavy`, `ahsoka`, `anakin`; Karten sind nie deaktiviert, sondern zeigen „Bereit“ /
  „Fehlt N“ / „Gesperrt“ / „Aktiv“. Zustände `closed/open/unit_selected/placing/placed/
  cancelled` mit Historie; zwei Rechteck-Tests pro Frame, keine Dauer-Tweens.
- **Pausenmenü (`scripts/ui/pause_menu.gd`, neu):** „Weiter“, „Einstellungen“,
  „Hilfe & Anleitung“, „Neue Schlacht“, „Zum Hauptmenü“ und neu „Spiel verlassen“
  (geordnetes Beenden). Einstellungen, Handbuch, Hauptmenü und Kampagne blieben unverändert.
- **Integration (`scripts/game/game.gd`):** Schlachtstatistik (`credits_earned` = Summe aller
  positiven Guthabenänderungen seit Schlachtstart, `kills`, `towers`), `notify_tower_placed()`,
  strukturiertes `show_tower_selection(info, …)` (altes HTML bleibt unter `info["html"]`),
  Pause-Quit, sofortiges Ausblenden der Platzierungsvorschau beim Abwählen.
- **Tests:** neue Suite `tests/test_ui_ux_overhaul.gd` (Runde 1: 13 Tests, Runde 2: 16 Tests);
  `test_hud.gd`, `test_game_scene.gd`, `test_ui_overhaul.gd` gezielt an das ersetzte UI
  angepasst (keine Prüfung gelöscht oder abgeschwächt). **365/365 Tests in 34 Suiten grün**
  (Headless, Exit 0); Headless-Smoke Exit 0.
- **Fenster-QA 2560×1440:** echter Fensterlauf über `scenes/main.tscn`, gesteuert per
  `Input.warp_mouse(pos * 2.0)` + `root.push_input(event, true)` mit Positionsprüfung;
  Auflösung über `EB_SETTINGS_PATH` und QA-Einstellungsdatei, `user://settings.cfg` unberührt.
  **0 Fehler im QA-Treiber**, 49,9 s, 26 Screenshots unter
  `docs/screenshots/ui_ux_overhaul_2560x1440/`: Hauptmenü, HUD (ohne Einstellungsrad, kompakter
  Trupp-Leerzustand), Rucksack-Zustände inkl. angeheftet (neu `03b_rucksack_angeheftet`), alle
  vier Einheiten, grüne/rote Vorschau, Trupp-Panel, Welle/Tempo, Boss-Leiste, überarbeitetes
  Hilfe-Panel, Pause, Einstellungen (per Klick aus dem Pausenmenü), Neustart, echte Welle 1,
  Sieg, Niederlage, zurück im Menü. Sichtprüfung der Motive; drei UI-Mängel aus Runde 1
  behoben (kontrastarmer Kamera-Hinweis, Tab-Tooltip über dem Panel, Anakin-Namensumbruch),
  in Runde 2 ein Fehler im ersten Lauf gefunden und behoben (Status-Pille zeigte nach der
  Platzierung kurz „AKTIV“ statt „PLATZIERT“). Boss-Leiste und Niederlage-Overlay wurden für
  die Screenshots per HUD-API mit Beispielwerten eingeblendet; der Sieg entstand nach einer
  echten Welle 1 (per `_finish_battle(true)` ausgelöst). Kein Gameplay-Clip (kein ffmpeg).

---

## 7. Verwendete Godot-Einstellungen / Engine-Eigenschaften

- Fenster: `DisplayServer.window_set_mode`, `window_set_flag(WINDOW_FLAG_BORDERLESS)`,
  `window_set_size`, `window_set_position`, `window_set_vsync_mode`,
  `screen_get_size`, `screen_get_scale`, `screen_get_usable_rect` (logisch → physisch
  umgerechnet in `GameSettings._physical_rect`).
- Bildrate: `Engine.max_fps`.
- Viewport: `msaa_3d`, `screen_space_aa`, `use_taa`, `scaling_3d_scale`, `scaling_3d_mode`.
- Licht/Schatten: `DirectionalLight3D.shadow_enabled`, `directional_shadow_mode`,
  `directional_shadow_max_distance`, `shadow_blur`, `directional_shadow_fade_start`,
  `directional_shadow_blend_splits`, `directional_shadow_split_1..3`,
  `RenderingServer.directional_shadow_atlas_set_size`.
- Environment: `ssao_enabled/radius/intensity/power/detail/horizon/light_affect`,
  `glow_enabled`, `fog_enabled/fog_density/fog_aerial_perspective/fog_sky_affect`,
  `adjustment_enabled/contrast/saturation/brightness`.
- Materialien: `BaseMaterial3D.texture_filter` (Bilinear/Trilinear/Anisotrop),
  `ProjectSettings` `rendering/textures/default_filters/anisotropic_filtering_level` (0–3).
- Geometrie: `GeometryInstance3D.visibility_range_end` (Dekor), `GPUParticles3D.amount/
  emitting/visible`, `MultiMesh.visible_instance_count` (Schnee-Overlay).
- Audio: `AudioServer.add_bus/set_bus_name/set_bus_send/set_bus_volume_db/set_bus_mute`,
  `add_bus_effect` (`AudioEffectAmplify`, `AudioEffectLimiter`, `AudioEffectHardLimiter`
  per ClassDB, `AudioEffectCapture` nur für die QA), `AudioStreamPlayer`,
  `AudioStreamPlayer3D` (Inverse-Distance, `unit_size`, `max_distance`), `AudioStreamWAV`
  (`loop_mode`, `loop_begin`, `loop_end`).
- Eingabe/UI: `InputMap` (`eb_*`), `Window.content_scale_factor`.
- Kamera: Rotation/Zoom/Trägheit/Invertierung/Wackeln/Bewegungsreduktion direkt in
  `CameraRig` (Basiswerte unverändert).

## 8. Tests und Qualitätssicherung

- **Vollständige Testsuite (UI/UX-Overhaul inkl. Runde 2):** 34 Suiten, **365 Tests, 365
  bestanden, 0 fehlgeschlagen** (Headless, Exit 0).
  - **Neu:** `tests/test_ui_ux_overhaul.gd` (16 Tests): kompakter geschlossener Rucksack,
    Öffnen per Hover, Wechsel Tab → Lücke → Panel ohne Flattern, Schließverzögerung/Abbruch,
    Auswahl aller vier Einheiten per Karte und Hotkey, zu wenig Credits, Platzierungsmodus,
    erfolgreiche Platzierung (inkl. „PLATZIERT“-Pille), Trupp-Panel mit echten Werten und
    Verkauf, Boss-Leiste, Sieg/Niederlage-Statistiken, Wellen-/Tempo-/Autostart-Steuerung,
    Icons/Porträts/Styles; aus Runde 2: Einstellungsrad entfernt und Einstellungen über das
    Pausenmenü, Anheften/„Schließen“/„Abbrechen“/Status-Pille/Hinweiszeile, Layout und
    Führung (Hilfe + Rucksack ohne Überlappung, Karten 132×156, kompakter Trupp-Leerzustand).
  - Angepasst an das absichtlich ersetzte UI: `test_hud.gd`, `test_game_scene.gd`,
    `test_ui_overhaul.gd` (Icon-Prüfungen statt Unicode, Kartengröße 132×156,
    Status „Bereit“/„Fehlt N“ statt Deaktivierung, 4/5 Blocker, Pause-Quit; in Runde 2:
    Einstellungsrad-Prüfung durch „entfernt“ ersetzt, Pause-Tooltip, Einstellungen über
    Pause-Knopf → Pausenmenü); keine Prüfung gelöscht oder abgeschwächt.
- **Fenster-QA 2560×1440 (UI):** 26 Screenshots, 0 Fehler im QA-Treiber; Einordnung als
  skriptgesteuerte Maus und Beispielwerte für zwei Sichtprüfungen: `docs/UI_UX_OVERHAUL.md`
  §10/§11.
- **Vollständige Testsuite (Sound-Stand, Historie):** 33 Suiten, **349 Tests, 349 bestanden, 0 fehlgeschlagen**.
  - Bestehende 31 Suiten behalten (304 Tests), Erwartungen an das neue Einstellungsmodell
    angepasst und erweitert (u. a. `test_game_settings.gd`, `test_settings_panel.gd`,
    `test_hoth_world.gd`, `test_snow_overlay.gd`, `test_game_scene.gd`,
    `test_combat_system.gd`, `test_phase4_4_qa.gd`) – keine Testfunktion gelöscht oder
    abgeschwächt.
  - **Neu:** `tests/test_graphics_and_settings_overhaul.gd` (19 Tests): Speichern/Laden
    **jeder** Option, Neustart mit neuer `Game`-Instanz und Prüfung der Engine-Wirkung,
    Profil-Matrix aller fünf Profile, Live-Vorschau + Abbrechen, Anzeige-Bestätigung
    (Behalten, Zeitablauf, Zurück), Anzeige-Reset, alle FPS-Limits, AA-Ausschließlichkeit,
    Skalierungsstufen/-modi/Supersampling, Aniso-Neustartkennzeichnung, Kamera-Optionen
    inkl. Invertierung/Zoom/Rotation, Bildschirmwackeln + reduzierte Bewegung,
    Schadenszahlen (reine Anzeige, Belohnung bleibt +12), Tooltips/Hinweise,
    UI-Skalierung/Kontrast, Audio-Busse inkl. Neustart, Reset, Bestätigungsdialoge,
    Starttempo/Autostart, nicht angebotene Effekte, unveränderte Originaldaten.
- **Neu (Sound):** `tests/test_audio_system.gd` (17 Tests): alle 109 Dateien laden und
  Bussen zuordnen, Pools/Busse (48 Kinder), Routing/Position/Cooldown, Zufallsvarianten,
  verzögerte Sounds + Ducking-Rampe, Prioritätsschutz + `max_instances`, Musik-Crossfade +
  Loop/One-Shot, Schleifenpool, Umgebungszustände/Schnee/Kamera, UI-Hooks, Menü/Kampagne/
  Spiel, Turmbau/-aufwertung/-verkauf/Fehler, Waffen-/Treffer-Hooks, Jedi-Hiebe/Würfe/
  Schritte, Gegnertod/Basis/Boss, Pause/Einstellungen/Sieg/Niederlage/Neustart, Massenkampf
  innerhalb der Grenzen. Alte Keys `sound.effects` werden migriert.
- **Headless-Smoke:** 150 Frames, 0 Fehler (Exit 0); bei hartem `--quit-after` kann Godot
  „6 ObjectDB instances were leaked“ melden (noch nicht freigegebene Audio-Playbacks);
  geordnete Freigabe/Beenden ist warnungsfrei (siehe `docs/AUDIO_SYSTEM.md` §11).
- **Fenster-QA 2560×1440:** echte Hauptszene im Fenster, per Skript bedient; 19 Aufnahmen.
  Beim ersten Lauf wurde ein Anzeige-Detail gefunden: Randlos/Vollbild erschienen auf dem
  zweiten Monitor (1920×1080) korrekt, aber das QA-Fenster lag zunächst dort; nach
  Positionierung auf dem WQHD-Monitor: Fenster 2560×1440, randlos 2560×1392 (nutzbarer
  Bereich ohne Taskleiste), Vollbild 2560×1440 – jeweils mit Bestätigungsdialog und
  gespeicherter Einstellung. Sichtprüfung aller Aufnahmen: Panel sauber, keine Überläufe,
  HUD/Menü intakt, Profilunterschiede (Hoch/Niedrig/Ultra) klar sichtbar, UI bleibt scharf.
- **Fenster-QA 2560×1440 (Sound):** echter Fensterlauf mit WASAPI; 7 Screenshots unter
  `docs/screenshots/audio_overhaul_2560x1440/` (Sichtprüfung: Panel sauber, HUD/Menüs
  unverändert) und Master-Mitschnitt (9 Segmente, 37,0 s Nutzsignal, 0 Clipping, 190
  Wiedergaben). Kein menschliches Anhören; Capture auf Surround-System dezimiert.
  Details/Ehrlichkeitseinordnung: `docs/AUDIO_SYSTEM.md` §12/§13.
- **Dokumentation:** `docs/UI_UX_OVERHAUL.md`, `docs/AUDIO_SYSTEM.md`, `docs/GRAPHICS_AND_SETTINGS.md`,
  `docs/PERFORMANCE_AUDIT.md`, `PROJECT_STATUS.md`, `AGENTS.md` (dauerhafte Regeln ergänzt).

## 9. Bekannte Einschränkungen

- **UI/UX-Overhaul:** kein Gameplay-Clip (kein ffmpeg/Screencapture-Werkzeug; Movie-Writer nicht
genutzt); Sichtprüfung nur bei 2560×1440; Fenster-QA mit skriptgesteuerter Maus (OS-Warp +
Viewport-Ereignisse), nicht mit physischer Hand; Boss-Leiste und Niederlage-Overlay für die
Screenshots per HUD-API mit Beispielwerten eingeblendet. Runde 2: Der erste Fensterlauf hatte
1 Fehler (Status-Pille nach Platzierung), behoben in `hud.gd`; der finale Lauf hatte
0 Fehler und lieferte alle 26 Screenshots. Anheften/„Schließen“/„Abbrechen“ wurden je einmal
im echten Fenster per Maus geprüft (nicht mehrfach wiederholt). Details:
`docs/UI_UX_OVERHAUL.md` §11/§13.

- **Nachmessung unvollständig (auf Wunsch beendet):** kein vollständiger Nachlauf der
  Szenarioreihe, keine gemessene Profil-/Einzeloptions-Matrix, kein 30-Minuten-Test, keine
  Feinsweep-Szenarien (`towers4…32`, `enemies10…200` außer 100/300). Vorhandene Werte:
  Baseline, Mikro-Benchmarks, 4-s-Kontrolllauf.
- **Anisotropie-Stärke** wirkt erst nach Neustart (Godot liest die Projekteinstellung beim
  Anlegen der Materialien); im Panel gekennzeichnet.
- **Texturfilter** betrifft nur `BaseMaterial3D`; `ShaderMaterial`-Sampler haben feste
  Filterhinweise.
- **Auflösungsliste:** Godot 4.8 liefert keine Bildschirmmodi; Liste wird aus üblichen
  Modi bis zur gemessenen physischen Bildschirmgröße abgeleitet. Exklusives Vollbild nutzt
  die native Auflösung.
- **Randloses Fenster** füllt den nutzbaren Bildschirmbereich (ohne Taskleiste), nicht die
  volle physische Auflösung.
- **Sound:** kein menschliches Anhören der QA (nur Masterschnitt-Analyse: Pegel, Spitzen,
  Bänder, Clipping, DC); subjektiver Klangeindruck und Hörbarkeit der vier Loop-Nähte über
  2× ist nicht mit Ohren geprüft. Lautsprecher-/Kopfhörer-Endausgabe nicht messtechnisch
  erfasst. Test-Sound ist ein kurzer UI-Ton (`ui_test`), keine Musikvorschau. Keine
  Textgrößen-Option (stattdessen UI-Skalierung), keine optionalen visuellen Hervorhebungen.
- **Nicht verwendete Effekte** (SSIL, SSR, volumetrischer Nebel, DoF, LOD) sind bewusst
  keine Optionen und im Panel erklärt.
- **Mehrere Monitore / DPI:** Fensterpositionen in physischen Pixeln; der QA-Aufbau nutzt
  den WQHD-Monitor bei virtuellem Ursprung (1920,0), Zweitmonitor 1920×1080 bei (0,0).
- Performance-Extremlast (300 Gegner) bleibt CPU-/Physik-gebunden (~23 fps), läuft aber
  kontrolliert; Draw-Call-Reduktion/PathFollow-Umbau wurden nicht durchgeführt.
- Nicht geprüft: andere GPUs/Treiber, andere Bildschirmauflösungen (visuelle QA nur
  2560×1440), manuelle Bedienung mit echter Maus/Tastatur über alle Pfade, menschliches
  Anhören der Audioausgabe (nur gerenderter Masterschnitt analysiert).

## 10. Dateien dieser Runde (Auszug)

**UI/UX-Overhaul inkl. Runde 2 (24.12.2026):**

- Neu: `scripts/ui/ui_icon.gd`, `scripts/ui/unit_portrait.gd`, `tests/test_ui_ux_overhaul.gd`,
  `docs/UI_UX_OVERHAUL.md`, `docs/screenshots/ui_ux_overhaul_2560x1440/` (26 PNG, Runde 2 neu
  aufgenommen).
- Neu geschrieben: `scripts/ui/hud.gd`, `scripts/ui/pause_menu.gd`.
- Geändert: `scripts/ui/ui_style.gd`, `scripts/ui/glass_stylebox.gd`, `scripts/game/game.gd`,
  `tests/test_hud.gd`, `tests/test_game_scene.gd`, `tests/test_ui_overhaul.gd`, `AGENTS.md`
  (UI/UX-Regeln §5/§5a), `PROJECT_STATUS.md`.

**Sound-Overhaul (24.12.2026):**

- Neu: `scripts/audio/audio_defs.gd`, `scripts/audio/audio_manager.gd`,
  `tools/audio_synth/{Dsp,Sfx,Ambience,Music,Program}.cs`, `assets/audio/**` (109 WAV),
  `tests/test_audio_system.gd`, `docs/AUDIO_SYSTEM.md`,
  `docs/screenshots/audio_overhaul_2560x1440/` (7 PNG).
- Geändert: `scripts/settings.gd`, `scripts/ui/settings_panel.gd`,
  `scripts/game/game.gd`, `scripts/entities/enemy.gd`, `scripts/entities/enemy_visual.gd`,
  `scripts/ui/confirm_dialog.gd`, `scripts/ui/display_confirm.gd`,
  `tests/test_game_settings.gd`, `tests/test_settings_panel.gd`,
  `tests/test_graphics_and_settings_overhaul.gd`, `docs/GRAPHICS_AND_SETTINGS.md`,
  `AGENTS.md`.

**Performance-/Einstellungs-Overhaul (vorherige Runde):**

- Neu: `scripts/ui/display_confirm.gd` (`DisplayConfirmDialog`),
  `scripts/core/material_quality.gd` (`MaterialQuality`),
  `tests/test_graphics_and_settings_overhaul.gd`, `docs/GRAPHICS_AND_SETTINGS.md`,
  `docs/PERFORMANCE_AUDIT.md`, `docs/screenshots/settings_overhaul_2560x1440/` (19 PNG).
- Neu geschrieben: `scripts/settings.gd`, `scripts/ui/settings_panel.gd`.
- Erweitert: `scripts/game/game.gd`, `scripts/game/camera_rig.gd`,
  `scripts/world/hoth_environment.gd`, `hoth_weather.gd`, `hoth_world.gd`,
  `scripts/ui/hud.gd`, `scripts/ui/snow_overlay.gd`, `scripts/entities/combat_fx.gd`,
  `fx_explosion.gd`, `fx_hit.gd`, `character_rig.gd`, `character_anim.gd`,
  `enemy_visual.gd`, `enemy.gd`, `tower.gd`, `scripts/core/targeting.gd`.
- Tests angepasst: `test_game_settings.gd`, `test_settings_panel.gd`, `test_snow_overlay.gd`,
  `test_hoth_world.gd`, `test_game_scene.gd`, `test_combat_system.gd`, `test_phase4_4_qa.gd`.
