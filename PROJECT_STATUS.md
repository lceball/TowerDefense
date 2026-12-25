# Projektstatus – Star Fight (Godot 4.8)

Stand: **25.12.2026** – Runde 10 **Qualitäts- und Designrunde: Audio-QA, visuelle Kontrolle, HUD 2.0, Skill-Tree-Überarbeitung, Performance** (§0.10, `docs/QUALITAETSRUNDE_2026-12.md`; verbindliche Testauflösung für alle visuellen Tests: 1920×1080), davor Runde 9 **Qualitätsrunde: Bugfixes, SSIL und Lebensbalken-Option, 4×-Starttempo, Gelände-/Eis-Oberflächenmuster, Performance-Messung, 30-Minuten-Stabilitätstest** (Details in §0.9 und `docs/FULL_GAME_QA.md`, `docs/PERFORMANCE_AUDIT.md` §7, `docs/VISUAL_QUALITY_AUDIT.md`, `docs/SETTINGS_REFERENCE.md`; Branch `qualitaetsrunde-2026-12-25`, Sicherungspunkt `a2c5902`), davor Runde **Skill-Tree 5.0 „Konstellation“: 120 Holo-Knoten, zwei Gabelungen, neue Angriffe (Lichtschwertwurf per Skill, Schockwelle/Nova), keine Ausbau-Stufen außerhalb des Skill Trees mehr** (§0.8 und `docs/UNIT_SKILL_TREES.md`: vier Bäume × drei Zweige × zehn Holo-Kristall-Knoten, drei Meisterpfade zu je 9 Punkten, Modell-Ausführung aus dem Skill Tree, Panel komplett neu gestaltet, Tests, Fenster-QA), davor Runde **Skill-Tree 4.0 „Abzweigungen“** (§0.7, historisch), **Skill-Tree 3.0 „Wolkenpfad“** (§0.6, historisch), **Skill-Tree 2.0: Meisterstufen und Holo-Konsole** (§0.5, historisch), **Individuelle Skill Trees** (§0.4: eigenes XP-/Skill-System je Einheit), **Texturen, Modelle und Leistung** (§0: Schnee, Eisstraße, Planet, Hangar-Rampe und Gletschertor neu, zwei neue Leistungsoptionen, Messungen) sowie die Runden **Oberflächen-Feinschliff: schlankeres, schärferes HUD, Menüs und Dialoge** (§0.2), **Pause per Esc, neue Eisstraße, lebendigeres Hauptmenü und Spielwelt** (§0.1) und davor **UI/UX-Overhaul** mit **Runde 2**, Sound- & Audio-Overhaul sowie Performance- und Einstellungs-Overhaul. **395/395 Tests grün** (36 Suiten), Headless-Smoke fehlerfrei (Exit 0), Fenster-QA in Runde 10 bei 1920×1080 durchgeführt (24 Aufnahmen, `docs/screenshots/runde10_1920x1080/`); ältere Fenster-QA Runde 9/6/5 bei 2560×1440 (Runde 6: 9 Aufnahmen, `docs/FULL_GAME_QA.md` §3.2; Runde 5: 7 Aufnahmen, §0.8/`docs/UNIT_SKILL_TREES.md` §7.2), Dokumentation fortgeschrieben.
Leitdokumente: `docs/FULL_GAME_QA.md` (Bugs, Funktionstests, offene Punkte),
`docs/SETTINGS_REFERENCE.md` (jede Option mit Default, Engine-Wirkung, Speicherung, Teststatus),
`docs/VISUAL_QUALITY_AUDIT.md` (Asset-Audit, visuelle Änderungen, Aufnahmen),
`docs/UNIT_SKILL_TREES.md` (Skill Trees, XP-System, Balancing, Tests, Fenster-QA),
`docs/UI_UX_OVERHAUL.md` (HUD, Einsatzrucksack, Designsystem, Tests, Fenster-QA),
`docs/AUDIO_SYSTEM.md` (Soundsystem, 109 Klänge, Ereignisse, Tests, QA),
`docs/GRAPHICS_AND_SETTINGS.md` (alle Optionen), `docs/PERFORMANCE_AUDIT.md` (Analyse,
Optimierungen, Messwerte), Regeln: `AGENTS.md`.
Frühere Runden (Game-Overhaul, Charakter-Overhaul, Visual-Runde, Multi-Planeten-Architektur,
Gegnerlauf) bleiben als Historie in `docs/ABSCHLUSSBERICHT_*.md` dokumentiert; Spielwerte,
Namen, Welten, Einheiten, Gegner und die 10 Originalwellen sind unverändert.

## 0.10 Runde 25.12.2026 (10) – Qualitäts- und Designrunde: Audio-QA, visuelle Kontrolle, HUD 2.0, Skill Trees, Performance

- **Verbindliche Testregel:** Alle visuellen Tests, Fenster-QA, Screenshots, UI-/HUD-Tests und Performance-Messungen mit gerendertem Spiel liefen ausschließlich bei **1920×1080** (rahmenlos, Profil Hoch). Andere Auflösungen bleiben Einstellungen und wurden nicht als Testreihe durchlaufen. Testregel in `AGENTS.md` §1.2 verankert (ersetzt die frühere 2560×1440-QA-Regel). Kein Commit/Push; alle Änderungen uncommitted.
- **Audio-QA (`docs/AUDIO_SYSTEM.md` §15):** 60/60 Ereignisse technisch nicht stumm, korrekt geroutet, keine Limitüberschreitung; 6 Musikzustände und Schleifen hörbar (gemessen); Slider Musik/Master sowie Persistenz (Musik 33 % / Master 65 %) verifiziert; Gameplay-Echtlauf mit 10 Türmen prüfte alle Hooks. **Behoben:** doppelter Klick-Sound auf Skill-Knoten (`eb_sfx_press`-Meta in `HoloNodeButton`, Early-Return in `AudioManager._on_control_pressed`); 2 neue Tests. `event_tower_upgrade` bleibt tote Definition. **Keine Hörkontrolle** (nur technische Messung).
- **Visuelle Kontrolle (`docs/VISUAL_QUALITY_AUDIT.md`, Runde 10):** Hauptmenü/Planet über 10 s, Welt, alle vier Einheiten, drei Gegner, Effekte, HUD, Pause, Sieg/Niederlage, Skill Trees bei 1920×1080 geprüft (24 PNG in `docs/screenshots/runde10_1920x1080/`, `.gdignore`). **Behoben:** Anakin-Kleidung zu dunkel → Farbwerte in `char_models.gd::build_anakin` aufgehellt; Skill-Tree-Zweigbeschriftung 1 lag unter der Detailkarte (Label auf (240, 4) verschoben, Geometrie-Test auf Canvas-Koordinaten korrigiert). Keine Textur-/Animations-/Umgebungsänderungen in dieser Runde.
- **HUD/UI „Einsatzzentrale 2.0“ (`docs/UI_UX_OVERHAUL.md` §14):** neues `HudChrome`-Control, neue `HUD2_*`-Tokens/Styleboxen; KPI-Kommandozeile + Werkzeugkapsel oben links, Phasen-Beacon oben Mitte, Missionskarte „Wellensteuerung“ und Trupp-Karte rechts, Rucksack-Tab unten links, Ansichtshinweis unten rechts, Eckrahmen; Boss-Leiste, Toasts, Pausenmenü, End-Overlay überarbeitet. Rucksack: Tab 68×92, Panel 640×256, Karten 146×190 mit Rollenzeile („Schwere Waffe“). **Behoben:** HUD-Tooltips blieben über modalen Overlays sichtbar → `HUD.set_modal_overlay()` + `Game._refresh_hud_modal_state()`; 2 neue Tests.
- **Skill Trees (`docs/UNIT_SKILL_TREES.md` §9):** radiale Struktur mit Startkern erhalten; `BranchPlate`, `DetailFrame`, blasse Sockel an allen 30 Slots, „START“-Marke, Zustandsmarken/Schriften, überarbeitete Legende/Tippzeile. `DETAIL_Y` 216, `BRANCH_LABEL_POS` [(8,4),(240,4),(30,490)]. Funktionen/Werte unverändert (120 Knoten, Gabelungen, Exklusivität, Reset 40 Credits, Auren). Kein getrenntes Ausbau-Upgrade (seit Runde 5); Skill Tree ist die Fortschrittsebene.
- **Performance (`docs/PERFORMANCE_AUDIT.md` §9, 1920×1080):** Skill Tree 42,8 → 11,3 ms/Frame (23 → 88 fps; Hover 11,4 ms, Freischalt-Burst 12,7 ms); Gameplay-HUD mit Welle 6,55 ms (153 fps), Rucksack offen 6,05 ms, Hauptmenü 5,08 ms, Gameplay nach Skill Tree 5,40 ms. Ursachen/Maßnahmen: `GradientTexture2D`-Quads statt vieler Kreise im `SpaceBackdrop`, schlankeres `TreeCanvas` (breite Scheinlinien ohne AA, weniger Striche/Staub/Ticks), Redraw-Drosselung (Hintergrund 12 Hz, Baum 20 Hz, Knoten 30 Hz; Eingaben sofort). Schleifen: Orphans ±0, Nodes +12 (End-Chips), RAM +2,7 MB.
- **Tests:** 4 neue Tests (`test_hud`, `test_ui_ux_overhaul`, 2× `test_audio_system`), Geometrie-Test in `test_skill_trees` korrigiert; vollständiger Headless-Lauf **395/395 grün** (36 Suiten, 0 Fehlschläge, Exit 0), Smoke-Test Exit 0 mit 0 Fehlerzeilen. Details, Testtabelle und offene Punkte: `docs/QUALITAETSRUNDE_2026-12.md`.

## 0.9 Runde 25.12.2026 (9) – Qualitätsrunde: Bugfixes, SSIL & Lebensbalken-Option, 4×-Starttempo, Gelände-/Eis-Detail, Performance und Stabilität

- **Branch & Sicherung:** Branch `qualitaetsrunde-2026-12-25`, Sicherungspunkt `a2c5902` („Stand Skill-Tree 5.0“); alle Änderungen dieser Runde sind uncommittet auf dem Branch. Keine destruktiven Git-Befehle, kein Push. Spielwerte, Economy, Wellen, Balance, Einheiten, Gegner und Level unverändert.
- **Behobene Bugs (Details, Ursachen, Dateien: `docs/FULL_GAME_QA.md` §2):** (1) Hoch – Anzeige-Bestätigungsdialog pausierte die Schlacht nicht und sperrte keine Hotkeys (`Game.is_display_confirm_open()` jetzt in Pause-/Eingabepfaden, `_update_time_scale()` nach Öffnen/Bestätigen). (2) Hoch – Ton-Stummschaltung/Nicht-Anzeige-Übernahme setzte das Fenster zurück (`apply(next, save := true, apply_window := true)`, `apply_current(apply_window)`; `apply_window = false` in `_on_sound_pressed` und Nicht-Anzeige-Pfad). (3) Mittel – 4× fehlte als Starttempo (`GAMEPLAY_SPEEDS = [1, 2, 3, 4]`). (4) Mittel – neuer Schalter `gameplay.show_health_bars` (Default an; `Enemy.set_show_health_bar`, Bossleiste bleibt). (5) Mittel – `surface_detail` wirkte nicht auf Gelände/Eis (`uniform float detail` in `hoth_snow`/`hoth_ice`, `MaterialQuality` angepasst). (6) Mittel – SSIL fehlte (neue echte Option `graphics.ssil`). (7) Niedrig – veraltete Upgrade-Kommentare in `tower.gd`. (8) Niedrig – Profilhinweis „Hoch“ um SSIL ergänzt. Geprüft und ohne Befund: Schadens-/Belohnungspfade, tote Ziele, Pools/Projektile, Verkauf/Auswahl, Wellen/Sieg/Niederlage, UI-Eingaben, Soundbusse; Benchmark-Orphans sind Poolvorrat (0 nach Spielabbau).
- **Visuell (`docs/VISUAL_QUALITY_AUDIT.md`):** SSIL in drei Stufen (Mittel = Niedrig, Ultra = Hoch, Hoch = Aus; Standardbild unverändert), Gelände-/Eis-Shader mit schaltbarer zweiter Detailstufe, ungenutzte `hash21` im Eis-Shader entfernt, Panel um SSIL-Zeile/„Lebensbalken anzeigen“/4× erweitert. Keine Modelle neu gebaut (Bestand geprüft, Tests grün), keine neuen Texturen/Planeten. Fenster-QA 2560×1440: 9 Aufnahmen (Hauptmenü, Gameplay, Mischkampf, AT-AT-Boss, 3 Einstellungs-Tabs, Niederlage, Sieg) angesehen, keine Layoutfehler.
- **Einstellungen (`docs/SETTINGS_REFERENCE.md`):** vollständige Referenz aller Schlüssel mit Default, Werten, Engine-Eigenschaft, Live/Neustart (nur `aniso`) und Teststatus; neue/geänderte Optionen: `graphics.ssil`, `gameplay.show_health_bars`, `gameplay.default_speed` 1–4, `surface_detail` für Gelände/Eis; Anzeige-Bestätigung pausiert; `apply_window`-Semantik.
- **Tests:** erweitert `tests/test_game_settings.gd` (17), `tests/test_settings_panel.gd` (19), `tests/test_hoth_world.gd` (12), `tests/test_graphics_and_settings_overhaul.gd` (23; u. a. `test_round_ssil_and_health_bar_toggles_live`, `test_round_terrain_and_ice_surface_detail`, `test_round_sound_mute_saves_without_window_reset`). Vollständiger Headless-Lauf: **391/391 grün** (36 Suiten, Exit 0); nach der letzten Textänderung (Profilhinweis „Hoch“) gezielte Nachprüfung `test_graphics_and_settings_overhaul` 23/23 und `test_settings_panel` 19/19 grün, Headless-Smoke 150 Frames fehlerfrei (Exit 0, 0 Fehler-/Warnzeilen).
- **Performance (`docs/PERFORMANCE_AUDIT.md` §7):** 18 Szenarien bei 2560×1440, VSync aus, Profil Hoch; Baseline am Sicherungspunkt, Nachher in zwei Läufen (Lauf 1 und Lauf 2 stimmen meist < 2 % überein). Profil Hoch: Hauptmenü 178–188 fps, leere Schlacht 232–239, 100 Sturmtruppler 122–147, 16 Türme 125–126, 32 Türme 87–91, Stressmix 48, Ultra 57 (jeweils Lauf 1/2); 300 Sturmtruppler 26,5 (Physik 15,9 ms). Gegenüber Baseline sind GPU-gebundene Szenarien und Hoch-GPU (4,99 → 4,91 ms) unverändert; Mittel/Ultra kosten durch SSIL mehr GPU/VRAM (Mittel GPU 4,21 → 5,45 ms, VRAM 748 → 810 MB; Ultra GPU 14,07 → 17,11 ms, VRAM 1430 → 1567 MB); CPU-gebundene Szenarien liegen in beiden Nachher-Läufen 4–14 % unter Baseline, ohne belegte Mehrarbeit im Code (offener Messpunkt, vermutlich System-/Taktzustand). Optimierung: Lebensbalken-Ausrichtung nur bei sichtbarem Balken (Mikro-Benchmark 37,758 → 31,363 µs pro Gegner/Frame, −16,9 %, ca. −1,9 ms bei 300 Gegnern). Benchmark-Orphans = Poolvorrat (0 nach `game.queue_free()`).
- **Stabilität:** 30-Minuten-Test (1800 s, 2560×1440, 16 Türme, Dauerstrom Sturmtruppler bis 90 aktive, AT-ST + AT-AT alle 20 s, Wellenstart alle 30 s, künstliche Überlast → 10 reguläre Niederlagen in Welle 6–7 mit je einem Neustart über `start_new_game`) ohne Absturz/Fehlerzeilen (Exit 0): 47,5–72,0 fps, Ø 13,9–21,0 ms, p99 23,8–35,7 ms, GPU 4,1–6,2 ms, RAM statisch 276,3 → 287,2 MB (ab t = 300 s flach bei 286,5–287,2), VRAM 680 → max. 704 MB, Nodes 3182–5625, Orphans 264–2722 ohne Trend. Einmalige Spitze bis ~0,47 s beim erzwungenen Neustart unter Pool-Last dokumentiert (nicht optimiert).


## 0.8 Runde 25.12.2026 (8) – Skill-Tree 5.0 „Konstellation“: 120 Holo-Knoten, zwei Gabelungen, neue Angriffe, keine Ausbau-Stufen mehr

- **Skill Tree „Konstellation“ (Runde 5, 25.12.2026):** Die drei Ausbau-Stufen außerhalb des Skill Trees sind entfernt (`Tower.upgrade()`, `Tower.get_upgrade_info()`, `GameData.upgrade_info()`, `max_level_for()`, `tower_max_upgrades()`, `blaster_shot_count()`, `MAX_LEVEL`, `UPGRADE_*`; HUD-Upgrade-Knopf, `upgrade_pressed`, `_on_upgrade_pressed` und die Aktion `upgrade`/`U` gelöscht). Türme werden immer auf Basisstufe gebaut (`GameData.tower_stats(type, _level = 1)` liefert nur Basiswerte, Stufe 1). Die alten Upgrade-Namen sind jetzt Skill-Knoten: Doppelschütze (`ct501_b2`), Veteranen-Trupp (`ct501_b8`), Ionenwerfer (`ct212_b6`), Schwerer Ionenblaster (`ct212_c10`), Lichtschwertwurf (`ahsoka_b1`), Meisterin der Klingen (`ahsoka_a7`), Auserwählter (`anakin_a10`), Klingenwurf (`anakin_c1`).
- **Daten & Aufbau:** `scripts/core/skill_tree_defs.gd` (neu, `const TREES`), 4 Bäume × 3 Zweige × 10 Knoten `x1..x10` = **120 Fähigkeiten** (Namen, IDs, Beschreibungen eindeutig; alle Nachfolger bleiben in der Kategorie des Zweigs). Kosten/Stufen `[1, 1, 2, 3, 2]`, jeder Pfad kostet 9 Punkte (= alle 9 erreichbaren Punkte). Zwei Gabelungen je Zweig: `x2 → x3` (`x4→x5` oder `x6→x7`) und `x2 → x8 → x9 → x10`; drei Meisterpfade je Zweig (A x1–x5, B x1–x7, C x1–x10), 36 Meister. Exklusivität über `SkillTrees.exclusive_sibling_owned()` an beiden Gabelungen. Zweige: Ahsoka Shien-Klinge/Machtwurf/Machtband, Anakin Klingengewalt/Zornrausch/Machtbruch, 501st Jägerblick/Sturmfeuer/Kommando-Netz, 212th Sprenggeschütz/Ionensturm/Reaktor-Werkstatt.
- **Neue Angriffe:** (1) **Lichtschwertwurf** per Skill `unlock_throw` (Ahsoka b1, Anakin c1), Jedi sonst reiner Nahkampf (`weapon_kind = "melee"`). (2) **Schockwelle/Nova** (`nova_interval`, `nova_radius` Cap 3,5 m, `nova_frac` Cap 0,60, `nova_stun` Cap 0,8 s): Machtstoß/Machtkern (Ahsoka c4/c5), Machtbeben (Anakin c5), Schrapnellschuss/Elite der Republik (501st b9/b10), Flächenladung/Detonation (212th a9/a10), Ionen-Nova/Gewitterfront (212th b9/b10). `Tower._begin_attack()` setzt `_atk_nova`, `Projectile.is_nova()` trägt das Flag, `Game._apply_nova()` wirkt in Hieb (`_resolve_sabre_melee`), Projektil-Treffer (`_on_projectile_hit`) und Wurf-Einschlag (`_on_projectile_exploded`).
- **Modell-Ausführung aus dem Skill Tree:** `Tower.visual_tier()` = 1 Basis, 2 ab Capstone (Stufe 4), 3 ab Meister (Stufe 5); `_refresh_visual_tier()` baut `TowerVisual` neu (Upgrade-FX), `play_fire` wirft, sobald der Wurf freigeschaltet ist.
- **Panel „Konstellation“:** `HoloNodeButton` (Hex-Kristall 100 × 48 mit Glyphen-Wasserzeichen, Name, Kosten-Sockel, Stufen-Pips, Goldstern; Button-Name `Node_<id>`), 10 Slots je Zweig, Sektor-Schleier und Holo-Ringe im `TreeCanvas`, Detailkarte 300 × 404, Legende „KONSTELLATION“, alle Texte „Knoten“ statt „Wolke“, zwei Verbindungen an beiden Gabelungen. Layout ohne Überlappungen (Canvas, Kern, Detailkarte, Labels, 3 px Knotenabstand; Geometrie-Check 0 Fehler; Test `test_panel_constellation_layout_no_overlaps`).
- **HUD/Einstellungen:** Kein Upgrade-Knopf; `show_tower_info(html, sell_text, sell_enabled)` und `show_tower_selection(info, sell_text, sell_enabled)` ohne Upgrade-Argumente; Level-Zeile „★ Basisausführung · nur Skill Tree“, `_tower_spec_label` zeigt die Spezialisierung, `BACKPACK_CARD_H = 166` (Jedi-Beschreibungen mit Skill-Hinweis passen); `settings.ACTIONS` hat 15 Aktionen (U frei, kein `eb_upgrade`).
- **Tests:** `tests/test_skill_trees.gd` (14 Tests) und `tests/test_skill_master.gd` (5 Tests) neu geschrieben; GameData-, Combat-, Settings-, HUD-, UI-, Modell-, Audio-, Szenen- und QA-Tests an den neuen Vertrag angepasst. Vollständiger Headless-Lauf: **387/387 Tests grün** (36 Suiten, Exit 0, keine Fehler-/Warnzeilen), Smoke 150 Frames fehlerfrei, Fenster-QA bei 2560×1440 mit 7 Aufnahmen (Panel, Hover-Datenblatt, beide Gabelungen, Meister, 212th-Pfad mit Ionen-Nova, Spiel-Dock ohne Upgrade-Knopf).


## 0.7 Runde 25.12.2026 (7) – Skill-Tree 4.0 „Abzweigungen“: radialer Baum, 84 Fähigkeiten, Gabelung ab Stufe 3

- **Radialer Skill Tree („Wolkenkrone“):** Der Start liegt in der **Mitte** des Bildschirms – das
  Porträt der Einheit im leuchtenden Kern (64 × 64). Von dort gehen **drei Zweige** strahlenförmig
  nach außen (oben links, oben rechts, unten). Jeder Zweig ist eine Kette aus **sieben Wolken**
  (92 × 44): `x1` Einstieg, `x2` Fortschritt, `x3` Spezialisierung (Kosten 1/1/2), danach gabelt
  sich der Zweig in **Hauptpfad** (`x4` Capstone, `x5` Meister) und **Abzweig** (`x6` Capstone,
  `x7` Meister), Kosten je Pfad 9 Punkte. `x4` und `x6` sind **exklusiv**: mit dem einen wird der
  andere samt Meister gesperrt und ausgeblendet (`exclusive_sibling_owned`, Grund `exclusive`).
  Fenster 1200 × 672 logisch, Baumfläche 1160 × 528, Detailkarte 300 × 364 rechts unten;
  `scripts/ui/skill_tree_panel.gd` wurde dafür erneut komplett umgebaut. Neue Helfer u. a.
  `get_next_node_ids()`, `set_status_text()`, `SkillTrees.children_of()`, `branch_roots()`,
  `exclusive_sibling_owned()`, `branch_cost()`. Geometrie-Test: keine Überlappung von Wolken,
  Kern, Beschriftungen oder Detailkarte (2 px Mindestabstand, alle 84 Wolken je Turm).
- **84 unterschiedliche Fähigkeiten:** vier Bäume × drei Zweige × sieben Knoten = **84**;
  alle Namen, IDs und Beschreibungen sind eindeutig, alle 21 Schlüsselmengen je Baum verschieden.
  Jede Fähigkeit hat eigene Werte. Neue Mechaniken mit echter Wirkung: **Eröffnung**
  (`opening_pct`: Eröffnungshieb Ahsoka +30 %, Kopfschuss 501st +35 % gegen Ziele mit vollem
  Leben), **Jagd** (`vs_slowed_pct` +30 % gegen gebremste Gegner: Wirbeljäger, Zerschmetterer,
  Schwächenjäger/Beutegier), **Jähzorn** (`ramp_decay_add`: Wut verfällt 1,5 s später) und
  **Wutsturm** (`ramp_per_attack`: 2 Wutstapel je Angriff). Umgestaltete Meister: Kriegshammer
  (jeder 2. Angriff +75 % und +15 % gegen Bosse), Fokusschuss (Ionenbonus +20 %, Bosse +25 %)
  und Gewitterkern (jeder 3. Ionenschuss betäubt 0,5 s, Feuertempo +8 %). Neue Obergrenzen
  `opening_pct` 35 %, `vs_slowed_pct` 30 %, `ramp_per_attack` 2 Stapel. Eröffnung/Jagd/Finisher
  gelten auch für den Wurf-Einschlag, nicht für Durchschlagsnebenziele, Ionenentladung und
  Kettenblitz. Vollständige Tabellen, Summen und Regeln: `docs/UNIT_SKILL_TREES.md` §3–§4.
- **Tests & QA:** **391/391 Tests grün** (36 Suiten, Exit 0; `tests/test_skill_trees.gd` 18 Tests
  und `tests/test_skill_master.gd` 5 Tests für Runde 4 neu geschrieben, zusammen 23 statt vorher 26),
  Headless-Smoke Exit 0. Echter Fensterlauf bei 2560×1440 (eigene `EB_SETTINGS_PATH`-Datei,
  `user://settings.cfg` unberührt): **48 Prüfungen OK, 0 Fehler, 13 Aufnahmen**, Exit 0, 0 Fehler-/
  Warnzeilen im Log. Panel über den HUD-Knopf geöffnet, Hover über `hover_node()`, Wolken über
  `pressed.emit()`; keine synthetischen Maus-/Tastatur-Events. Sichtgeprüft: 7 der 13 Aufnahmen
  (Ahsoka Start/Gabelung/Meister/vollendet, Anakin Gabelung, 212th Gewitterkern-Hover,
  501st Gabelung); Kern mittig, Zweige klar getrennt, Gabelung als zwei Wolken mit Verbindungen
  lesbar, keine Überlappung oder abgeschnittenen Texte. Gefunden und behoben: Kern-/Detailkarten-
  Überlappung der alten Offsets (neue Offsets), Null-Zugriff beim ersten Panel-Refresh,
  fehlender Eröffnungs-/Jagdbonus im Wurf-Einschlag, vier Paare mit identischer Schlüsselmenge.
  Der Fensterlauf fand vor der letzten Wurf-Bonus-Änderung statt (nur Schadenslogik, danach keine
  neue Aufnahme). Nicht geprüft: 10-Wellen-Durchlauf mit ausgespielten Bäumen, 1280×720/1920×1080,
  Performance-Messung, Sichtung der übrigen 6 Aufnahmen.
- **Unverändert:** `GameData`, `Combat`, `WaveManager`, Gegner-, Upgrade- und Verkaufswerte;
  kein Speichersystem; keine Commits.

## 0.6 Runde 25.12.2026 (6) – Skill-Tree 3.0 „Wolkenpfad“: Weltraum-Fenster, Wolkenbaum, alle 60 Fähigkeiten neu, Jäger-Formationen

- **Skill-Tree als Fenster im Weltraum:** Ein Druck auf **SKILL TREE** (im Trupp-Panel) öffnet ein
  schwebendes Glasfenster (1160 × 640 logisch) vor einem vollflächigen prozeduralen Weltraum-
  Hintergrund (Sternenraum, Nebel in den Zweigfarben, Sternenstaub, Wolkenballen, Lichtteilchen).
  Die Schlacht pausiert, Schließen per ✕/Knopf/Esc, Reset mit Bestätigung (40 Credits) und Verkauf
  funktionieren wie bisher. `scripts/ui/skill_tree_panel.gd` wurde dafür komplett neu geschrieben
  („Wolkenpfad“); öffentliche API, Signale und Knotennamen bleiben erhalten, neue Helfer
  `get_visible_node_ids()`, `is_visible_node(id)`, `get_next_node_id(branch_index)`.
- **Wolken statt Karten:** Jede Fähigkeit ist eine prozedurale Leucht-Wolke (`CloudButton`,
  128 × 80, Puffs, Schatten, Glanzlichter, Funken, Kosten-Sterne, Zustandsring) in drei
  Zweigspalten, versetzt angeordnet. Geschwungene, animierte Energie-Verbindungen mit fließenden
  Funken und Pfeilspitze führen jeweils zur nächsten Wolke; die Verbindung zur nächsten Wolke
  pulsiert, besessene Verbindungen sind kräftig, nach der Meisterwolke endet die Kette.
- **Sichtbarkeitsregel:** Pro Zweig sieht man **nur die besessenen Wolken und genau die eine
  nächste Wolke** (mit Kosten und Zustand). Spätere Stufen existieren im Panel nicht (kein Button,
  kein Tooltip, kein Legendeneintrag; `node_state()` meldet `locked` und `get_node_button()` ist
  `null`); sie erscheinen erst nach dem Freischalten der nächsten Wolke. Nach dem Zurücksetzen sind
  wieder nur die drei Einstiegswolken sichtbar. Rechts stehen Legende bzw. Datenblatt („NÄCHSTE
  WOLKEN“, Zustände „Nächste Wolke · zu wenig Punkte“ / „Nächste Wolke · freischaltbar“ /
  „Freigeschaltet“ / „Vollständig ausgebaut“).
- **Alle 60 Fähigkeiten neu (Idee, Name, Symbol, Beschreibung, Werte):** gleiche Knoten-IDs,
  gleiche Kosten `[1, 1, 2, 3, 2]` = 9 Punkte je Zweig, 27 je Baum, 9 Punkte meistern genau einen
  Zweig. Neue Zweig-Identitäten: **Ahsoka „Klingen der Jedi“** (Shien-Klinge, Wirbelsturm,
  Machtband), **Anakin „Zorn eines Auserwählten“** (Klingengewalt, Zornrausch, Machtbruch),
  **501st „Elite der Republik“** (Jägerblick, Sturmfeuer, Kommando-Netz), **212th „Donner der
  212th“** (Sprenggeschütz, Ionensturm, Reaktor-Werkstatt). Neue Mechaniknamen: **Finisher**
  (Letzter Schnitt, Henkershieb, Tödlicher Winkel; +25/22/25 % unter 35 % Leben), **Sog des
  Sturms** (Wirbel-Bremse), **Kriegsrausch** (Anakin, Abschussrausch bis 5 Stapel, 4 s Verfall),
  **Lähmender Schlag** (Machtbruch), **Schockmunition**, **Kettenaufschaltung**, **Kettenblitz**
  sowie die reinen Stat-Meister **Machtfessel**, **Sprengladung**, **Kühlender Kern**. Alle
  übrigen Werte wurden neu abgestimmt; `SkillTrees.CAPS`, `GameData.tower_stats()` ohne Skills,
  Upgrade-System, Gegner- und Wellenwerte bleiben unverändert. Vollständige Tabellen, Summen und
  Mechanikregeln: `docs/UNIT_SKILL_TREES.md` §3–§4.
- **Hauptmenü: Schiffe fliegen nicht mehr ineinander:** In `scripts/world/space_backdrop.gd` fliegen
  die 3 TIE-Jäger als feste Echelon-Formation (gemeinsame Bahn und Phase, 24 m seitlicher
  Versatz, Höhenband über dem Bug des Sternenzerstörers zwischen Brücke und oberer Menüleiste)
  und die 3 X-Flügler gegenläufig als feste Formation unter dem Venator vor dem Eisplaneten.
  Über 150 s Menu-Zeit geprüft: TIE-Band ndc y 0,681–0,786, X-Flügler-Band −0,377 bis −0,290,
  kleinster Paarabstand 0,122 (TIE) bzw. 0,132 (X-Flügler), kleinster Weltabstand 24,1 m; kein
  Überlappen mit Großschiffen, Text oder Menüfläche (`test_menu_fighters_stay_separated_from_each_other_and_capital_ships`).
- **Tests & QA:** **394/394 Tests grün** (36 Suiten, Exit 0; `tests/test_skill_trees.gd` mit 18 und
  `tests/test_skill_master.gd` mit 8 Tests für die neue Sichtbarkeitsregel, alle 60 Fähigkeiten und
  zwölf Meistern neu geschrieben, `tests/test_space_menu.gd` +1 Test), Headless-Smoke Exit 0.
  Echter Fensterlauf bei 2560×1440 (nicht headless, eigene `EB_SETTINGS_PATH`-Dateien): 8 Panel-
  Aufnahmen (Initialzustand, Hover, Fortschritt mit „zu wenig Punkte“, Capstone, Meister-Hover,
  ausgebauter Zweig, Reset-Bestätigung, 212th-Panel) und 31 Menü-Aufnahmen (t = 0…60 s). Panel
  geöffnet über den HUD-Knopf, Hover über `hover_node()`, Klicks über `pressed.emit()`; **keine
  synthetischen Maus-/Tastatur-Events in Runde 3**. Exit 0, 0 Fehler-/Warnzeilen im Log.
  Sichtgeprüft: 5 der 8 Panel-Aufnahmen (Initialzustand, Fortschritt, Meister-Hover, ausgebauter
  Zweig, Reset-Bestätigung; 212th-Panel und Hover-Aufnahme nicht gesichtet) und 3 der 31
  Menü-Aufnahmen (t = 0, 10, 20 s; übrige nur geometrisch geprüft). Bei der Sichtprüfung gefunden
  und behoben: nach dem Freischalten der Meisterwolke zeigte das Datenblatt „Die nächste Wolke des
  Zweigs ist bereits sichtbar.“ statt „Diese Wolke ist aktiv. Der Zweig ist vollendet.“ (im Test
  abgesichert; danach nicht erneut aufgenommen). Nicht geprüft: 10-Wellen-Durchlauf mit
  ausgespielten Bäumen, 1280×720/1920×1080, Performance-Messung.
- **Unverändert:** `GameData`, `Combat`, `WaveManager`, Gegner-, Upgrade- und Verkaufswerte;
  kein Speichersystem; keine Commits.

## 0.5 Runde 25.12.2026 (5) – Skill-Tree 2.0: Meisterstufen und neue Holo-Konsole

- **60 Fähigkeiten statt 48:** Jeder der vier Skill Trees hat jetzt drei Zweige zu je **fünf Stufen**
  (Einstieg, Fortschritt, Spezialisierung, Capstone, **Meister**). Kosten je Stufe
  `[1, 1, 2, 3, 2]` = **9 Punkte je Zweig**, 27 je Baum; die 9 erreichbaren Punkte meistern genau
  einen Zweig. Die zwölf neuen Meisterknoten (`x5`, Kosten 2, setzen den Capstone voraus) und alle
  Effektwerte stehen in `docs/UNIT_SKILL_TREES.md` §3.
- **Neue Mechaniken mit echter Wirkung:** Gnadenstoß (Ahsoka/Anakin/501st: +25/20/25 % gegen
  Gegner unter 35 % Leben, Nahkampf/Wurf/Projektil), Wirbel-Bremse (Ahsoka: 4. Wirbelziel und
  15 % / 1 s Bremse auf alle Wirbelziele), Blutrausch (Anakin: +3 % je Abschuss, bis 5 Stapel,
  4 s Verfall, multiplikativ mit Wut), Machtbruch (Anakin: jeder 4. Nahkampfangriff lähmt 0,5 s),
  Betäubungsschuss (501st: jeder 4. Schuss betäubt 0,35 s), Kettenmarkierung (501st: markierter
  Gegner vererbt beim Tod die Markierung 3 m / 3 s weiter), Hohlladung/Reaktorkühlung (212th:
  Panzerbonus, Durchdringung +0,10, Schaden/Reichweite) und Kettenionisation (212th: Ionentreffer
  springt auf 1 Gegner außerhalb der Entladung, 25 % Schaden, 20 % / 1 s Bremse). Obergrenzen in
  `SkillTrees.CAPS` entsprechend erweitert; Basiswerte ohne Skills bleiben `GameData.tower_stats()`,
  das Upgrade-System bleibt getrennt.
- **Oberfläche komplett neu („Holo-Konsole“):** `scripts/ui/skill_tree_panel.gd` wurde von null neu
  geschrieben (1180×668 logisch): prozeduraler Holo-Hintergrund mit Lichtschächten, Sternen, Raster
  und Scanstrahl, Eckklammer-Rahmen, Kopf mit Porträt/Energie-XP-Leiste/Punkte-Rauten, drei
  Zweigspalten mit je fünf abgeschrägten Fähigkeitskarten (Kosten-Kerne, Zustands-Icon,
  Zustandszeile), leuchtende Verbindungen, Detailspalte mit Zustandslegende ohne Hover und
  Datenblatt („MEISTER · STUFE 5 / 5“, Aktuell/Nach Freischaltung, Obergrenzen, Status),
  Freischalt-Burst und Bestätigung für den 40-Credit-Reset. Öffentliche API, Signale und
  Knotennamen bleiben erhalten; Pause, Esc, Zurücksetzen und Verkauf funktionieren wie bisher.
- **Tests & QA:** **393/393 Tests grün** (36 Suiten, Exit 0; neu `tests/test_skill_master.gd` mit
  8 Tests für alle Meistermechaniken, `tests/test_skill_trees.gd` mit 18 Tests an fünf Stufen
  angepasst), Headless-Smoke Exit 0. Echter Fensterlauf bei 2560×1440 mit echten Maus-/Tastatur-
  Events: **124 Prüfungen, 0 Fehler**, Exit 0, 0 Fehler-/Warnzeilen im Log, 17 Aufnahmen gesichtet
  (Übersichten aller vier Türme, Meister-Tooltips, Freischalten, „★ AUSGEBAUT“-Zustand,
  Reset-Bestätigung, drei Kampfaufnahmen). Im Kampf beobachtet: alle vier Türme feuern, Markierung,
  Slow-Faktoren 0,85/0,80/0,65/0,51, Blutrausch bis 2 Stapel. Bei der Sichtprüfung gefunden und
  behoben: falsche Statuszeile im Datenblatt, Lambda-Capture-Fehler des Burst-Effekts,
  abgeschnittenes Icon bei langen Zustandszeilen, Rundung 0,3 statt 0,35 s, nicht erreichbare
  Legende, Fokus-Warnung. Betäubungsschuss wurde im Echtzeit-Smoke nicht erfasst (deterministisch
  getestet); kein 10-Wellen-Durchlauf, keine Prüfung bei 1280×720/1920×1080 (dokumentiert).
- **Unverändert:** `GameData`, `Combat`, `WaveManager`, Gegner-, Upgrade- und Verkaufswerte;
  kein Speichersystem; keine Commits.

## 0.4 Runde 25.12.2026 (4) – Individuelle Skill Trees (Grundsystem; durch §0.5 auf 60 Knoten/5 Stufen erweitert)

- **Eigenes Entwicklungssystem je platzierter Einheit:** Ahsoka, Anakin, Clone Trooper 501st und
  Clone Trooper 212th besitzen je einen eigenen Skill Tree mit drei Zweigen zu je vier Stufen
  (Einsteiger, Fortgeschritten, Spezialisierung, Capstone) und eigenen Icons, Farben und
  Mechaniken. Der Fortschritt (Instanz-ID, Stufe, XP, Punkte, freigeschaltete Fähigkeiten,
  Spezialisierung, Modifikatoren) hängt an der einzelnen platzierten Einheit (`TowerProgress`),
  nicht am Einheitentyp; drei Ahsokas können drei verschiedene Builds haben. Vollständige
  Beschreibung aller 48 Knoten, Kosten, Voraussetzungen und Effektwerte: `docs/UNIT_SKILL_TREES.md`.
- **Erfahrung und Level:** 1 Punkt je Charakterstufe, Höchststufe 10 (9 Punkte), Schwelle 1900 XP
  (`SkillTrees.XP_THRESHOLDS = [0, 60, 150, 280, 450, 660, 900, 1180, 1500, 1900]`). XP aus
  tatsächlich zugefügtem Schaden (0,10 je HP, kein Überkill, Bruchreste werden übertragen),
  Abschüssen (8 / 25 / 400 XP für Sturmtruppler / AT-ST / AT-AT) und Unterstützung (+2 je
  Markierung, +2 je Ionentreffer); jeder Treffer und Abschuss zählt genau einmal für den
  verursachenden Turm. Eine normale Welle 1 bringt 2873 Abschuss-XP auf alle Türme verteilt
  (Wellenübersicht in `docs/UNIT_SKILL_TREES.md` §2.2).
- **Fähigkeiten mit echter Wirkung:** u. a. Volltreffer-/Präzisions-/Feuerstoß-/Schwerer-Angriff-Serien,
  Rüstungsdurchdringung, Panzer-/Boss-Boni, Wutstapel, Durchschlag, Flächenschaden, Zielmarkierung
  mit blauem Ring und Bremse, Ionenentladung, Lähmung und Rückstoß auf dem Pfad, Ahsokas
  Wirbelwind mit Nachbarzielen, nicht stapelnde Unterstützungsauren (7 m). Obergrenzen in
  `SkillTrees.CAPS` (u. a. Schaden +30 %, Tempo +20 %, Wurfradius +50 %, Markierung +25 %)
  schützen die Balance; das bestehende Upgrade-System (Stufen 1–3) bleibt getrennt und erhalten,
  Basiswerte ohne Skills sind unverändert `GameData.tower_stats()`.
- **Oberfläche:** Im Trupp-Panel erscheint bei ausgewählter Einheit der Knopf **SKILL TREE**
  (bzw. „SKILL TREE · N“ bei verfügbaren Punkten) und die Zeile „Level x/10 · a / b XP ·
  n Skillpunkte“. Das Panel (`SkillTreePanel`, 1120×640 logisch) zeigt drei Zweigspalten mit
  Verbindungslinien, Knotenkarten mit Zuständen (gesperrt, erfüllt/zu wenig Punkte, freischaltbar,
  freigeschaltet, vollständig ausgebaut), XP-Balken, Punkteanzeige, Detail-Tooltip mit
  Aktuell-/Nach-Freischaltung-Werten und Obergrenzen, Bestätigung für **Skills zurücksetzen
  (40 Credits)** sowie Schließen per Knopf/Esc. Die Schlacht pausiert bei offenem Panel.
- **Zurücksetzen und Verkauf:** Zurücksetzen nur nach Bestätigung, kostet 40 Credits, gibt alle
  Punkte zurück, entfernt alle Effekte (Stats, Auren, Ring, Leuchten), lässt Stufe und andere
  Einheiten unberührt. Verkauf verwirft den Fortschritt vollständig; eine neue Einheit am selben
  Platz startet mit neuer Instanz-ID auf Level 1. Ein Spielstand-System existiert nicht und wurde
  nicht neu gebaut (dokumentiert).
- **Visuelle Wirkungen:** Sockelring in Zweigfarbe (ab Capstone kräftiger), verstärktes
  Modell-Leuchten, Volltreffer-/Sondertrefferblitze und goldene Zahlen, Markierungsring am
  Gegner, Flächenblitze für Wirbel/Ionenentladung/schwere Angriffe – dezent, an freigeschaltete
  Fähigkeiten gekoppelt, ohne neue Dauer-Emitter.
- **Tests & QA:** **385/385 Tests grün** (35 Suiten, Exit 0; neu `tests/test_skill_trees.gd`
  mit 18 Tests), Headless-Smoke Exit 0. Echter Fensterlauf bei 2560×1440 über `--script` mit
  echten Maus-/Tastatureingaben: **306 Prüfungen, 0 Fehler**, Exit 0, 26 Aufnahmen gesichtet;
  fünf Einheiten mit unterschiedlichen Builds gleichzeitig, echte Welle 1, natürlicher Aufstieg
  des frischen 212th im Kampf (Level 2), Panel/Freischalten/Hover/Levelupdate, Kampfwirkungen
  mit kontrollierten Gegnergruppen (Markierung, Ionenentladung, Lähmung/Rückstoß, Wirbelwind),
  Reset mit Bestätigung und Verkauf/Neubau ohne Übertragung. Bei der Sichtprüfung gefunden und
  behoben: ein mitten im Wort umbrechender Zweigname in der Panel-Kopfzeile. Kein vollständiger
  10-Wellen-Durchlauf mit Skill Trees und keine Prüfung bei 1280×720/1920×1080 (dokumentiert).
  Keine Spielwerte außerhalb der dokumentierten Skill-Effekte verändert.

## 0. Runde 25.12.2026 (3) – Texturen, Modelle und Leistung

- **Texturen sind prozedural:** Das Spiel nutzt keine Bildtexturen; „Texturen“ sind hier
  Shader und Materialparameter.
- **Schnee („Steppdecke“ behoben):** `shaders/hoth_snow.gdshader` neu geschrieben: weiche
  Winddünen aus Wertrauschen statt harter `floor(wp*0.85)`-Kacheln; der Farbton kommt aus
  Vertexfarbe (Gipfel/Flanke) plus Düne, eine feine Eiskruste aus einem organischen Rauschfeld
  statt Blockzellen. Hardsurface-„Schnee“ und Schneewehen (`SurfaceLibrary`-Presets `snow` und
  `snow_bank`, `HothTerrain._build_drifts`) mit ruhigerem `tint_variation` (0,10 → 0,025) und
  wenig Frost/Schmutz.
- **Eisstraße (Blendung und Z-Flackern behoben):** `shaders/hoth_road.gdshader` kühler und
  dunkler (Blau-Packeis, Schnee blau statt creme), stark mattierte Rauheit (Spur 0,58, Platten
  0,66–0,78, Schnee 0,95) und Spekularanteil 0,16 statt 0,42 bei Rauheit 0,26. In der
  Gegenlicht-Zone bleibt die Fahrbahn dunkelblau statt weiß-cremefarben (vorher in
  `04_road_segment`, `05_road_junction`, `07_hangar_gate`, `08_echo_base`). Die Fahrbahnkante
  liegt auf y = 0,050 (+26 mm), die Schneewälle stecken mit der Innenkante 1 cm darunter
  (`build_road_banks`, Profil −0,10 … 0,42) – kein Sägen-Z-Flackern am Straßenrand mehr;
  Schneewälle kühler (`Color(0.70,0.80,0.93)` / `(0.52,0.66,0.85)`).
- **Planetenkugel:** `shaders/space_planet.gdshader` – zusammenhängende Zonen (Meer, Fels,
  Wolkenbänder) aus weichen Feldern der Facettennormale statt Salz-und-Pfeffer-Konfetti;
  die von Tests geprüften Zeichenketten bleiben erhalten.
- **Hangar-Rampe:** Warnstreifen kräftig amber (`Color(1.0,0.64,0.12)`, wenig Schmutz/Frost,
  `self_light` 0,16) statt olivgrün; die Rampe beginnt bei x = 13,44 unter dem Straßenende
  (kein Spalt, keine offene Kante); das Türlicht von Echo Base ist schwächer (Energie 0,55,
  Reichweite 5,5, Attenuation 1,8) – kein blauer Schleier über der Straße.
- **Gletschertor (schwarzes Rechteck → Eistunnel):** Die Passage in `_build_glacier_gate` ist
  jetzt ein sich verjüngender Eistunnel mit sieben Helligkeitsstufen von hell am Mund bis
  dunkel am Ende, Gewölbe, zwei Eisspangen und dunkler Rückwand (Vertexfarben wirken im
  Unshaded-Material direkt als Bildschirmfarben und sind entsprechend kräftig gewählt); zwei
  Eckblöcke brechen die obere Öffnung auf. Geprüft bei 2560×1440 und in der Nahaufnahme.
- **Modelle:** Alle Figuren (Klone L1–L3, Schwerer L2, Ahsoka L3, Anakin L1/L3,
  Sturmtruppler/Kommandant), Fahrzeuge (AT-ST, AT-AT im Stand und Lauf, Snowspeeder,
  Raumschiffe) und Echo Base wurden bei 2560×1440 gesichtet und teils isoliert geprüft:
  **keine** kaputten Glieder, Löcher oder verirrten Teile gefunden. Die „Punkte“ auf AT-AT und
  Eiskegeln sind Schneefall-Partikel, kein Modellfehler. Beschädigt wirkten Tor, Rampe und
  Fahrbahn (oben behoben); die Modelle selbst wurden daher nicht umgebaut.
- **Neue Leistungsoption `enemy_anim` („Gegner-Animationen“: Voll / Reduziert (Ferne) /
  Sparsam (Ferne)):** `Enemy.advance()` aktualisiert die Laufpose entfernter Gegner nur noch
  jeden 2./3. Tick mit aufsummierter Delta-Zeit (gleiche Gangphase, gleiche Schritte). Näher
  als 22 m (Reduziert) bzw. 16 m (Sparsam) an der Kamera und ohne Kamera (Tests/Headless)
  läuft jeder Tick. Bewegung, Treffer, Zielposition und Spielwerte bleiben unverändert.
  Headless-Mikrobenchmark (240 Gegner, 300 Ticks, Kamera fern): Voll 2924 ms / 40,6 µs je
  Gegner-Tick (72 000 Posen), Reduziert 1928 ms / 26,8 µs (−34 %, 36 000 Posen), Sparsam
  1414 ms / 19,6 µs (−52 %, 24 000 Posen).
- **Neue Leistungsoption `surface_detail` („Oberflächenmuster“: Niedrig (schneller) / Hoch):**
  `uniform float detail` in `shaders/hardsurface.gdshaderinc`; Niedrig (0) überspringt
  Farbkacheln, Fugen, Schichtung, Abnutzung, Schmutz, Frost, Boden-Schmutz,
  Rauheitsvariation und Funken, Farben, Schneekappen und Beleuchtung bleiben.
  `SurfaceLibrary.detail_level` wirkt auf neue Materialien, `MaterialQuality.apply_surface_detail()`
  auf alle vorhandenen (Meshes, Multimeshes, GPU-Partikel).
- **Fenster-Messung (2560×1440, volle Szene mit 240 Gegnern, VSync aus, RTX 4050 Laptop):**
  Muster Hoch/Animationen Voll 11,9 bzw. 11,5 ms Frame bei 3,3 ms GPU; Animationen Sparsam
  10,0 bzw. 8,5 ms Frame bei 2,9 ms GPU (Muster Hoch/Niedrig), also −13 bis −28 % Frame-Zeit.
  Oberflächenmuster Niedrig allein: 12,3 ms Frame / 3,8 ms GPU – im Rahmen der Schwankung, auf
  dieser GPU in dieser Szene kein messbarer Gewinn (GPU nicht der Engpass). Für schwache
  Grafikkarten ist der geringere Fragmentaufwand die Erwartung; das wurde nicht gemessen.
- **Profile:** `high`/`ultra` = `full`/`high` (bisheriges Bild, Standard), `medium` = `reduced`/`high`,
  `low` = `reduced`/`low`, `very_low` = `minimal`/`low`.
- **Tests & QA:** 367/367 Tests grün (34 Suiten; neu
  `test_performance_options_enemy_anim_and_surface_detail` plus erweiterte Optionstests),
  Headless-Smoke Exit 0, Fenster-QA bei 2560×1440 (25 + 7 Aufnahmen, Vergleich mit vorher,
  Nahaufnahmen von Tor, Rampe, Straßenrand, Basis). Keine Spielwerte verändert.

## 0.2 Runde 25.12.2026 (2) – Oberflächen-Feinschliff: schlanker, schärfer, hochwertiger

- **Ursache der „Bild“-Texte gefunden:** Kleine Beschriftungen (10–11 px, fett, mit
  Buchstabenabstand) liefen in Segoe UI über eine `FontVariation`. Bei Zwischenauflösungen
  (Standardfenster 1360×860 = 1,0625×) wurden diese Glyphen sichtbar weich und wirkten neben den
  scharfen Bahnschrift-Zahlen wie eingefügte Bilder. Jetzt nutzen alle Beschriftungen in
  Großbuchstaben, Buttons, Zahlen, Karten- und Dialogtitel die klare Bahnschrift (`UIStyle.eyebrow`,
  `apply_button` und die HUD-Labels); Segoe UI bleibt nur für Fließtext. Kleinste Schriftgröße ist
  11 px. Geprüft per 4×-Zoom auf echten 1360×860- und 2560×1440-Frames.
- **Schlankeres HUD (`scripts/ui/hud.gd`):** Kommandozeile ohne einzelne Kachel-Kästen (nur Icon,
  Beschriftung, Wert und feine Trennlinien, 26-px-Geister-Icon-Knöpfe), rechte Docks 272 statt
  304 px breit, flachere Knöpfe und Abstände, dünnere Balken (5 px), schmalere Randleisten,
  Rucksack-Tab 62×84 statt 70×96, Karten bleiben 132×156 (Tests), Hilfe- und Boss-Leiste sowie
  Endbildschirm kompakter. Akzentbalken oben entfallen auf den HUD-Flächen; Rahmen 1 px, Schatten
  deutlich weicher, Ecken kleiner abgeschrägt.
- **Ruhigere Menüs und Dialoge:** Pausenmenü 404 px breit (vorher 440), Titel 30 px, Buttons
  42/36/34 px hoch; Hauptmenü-Aktionspanel 340 px breit mit 56-px-Buttons; Einstellungen
  936×776 (vorher 980×820); Handbuch 856×640 (vorher 880×664); Bestätigungsdialoge in Bahnschrift.
- **Designsystem (`scripts/ui/ui_style.gd`):** `holo_button_box`, `hud_panel_box`, `hud_inset_box`,
  `unit_card_box`, `backpack_tab_box`, `backpack_drawer_box`, `holo_sheet_box`, `holo_boss_box`,
  `end_stat_box`, `dialog_box`, `sheet_box` mit dünneren Rändern, kleineren Schrägen und weicheren
  Schatten; der „ghost“-Button ist ohne Hover wirklich transparent (nur Symbol).
- **Tests & QA:** 366/366 Tests grün, Headless-Smoke Exit 0; Fenster-QA im echten Lauf
  (1360×860 nativ und 2560×1440): Hauptmenü, Handbuch, Einstellungen, Bestätigungsdialog, HUD,
  Rucksack, Hilfe, Pausenmenü, Endbildschirm. Keine Spielwerte oder Layout-Verträge verändert.

## 0.1 Runde 25.12.2026 – Pause per Esc, neue Eisstraße, lebendigere Menüs und Welt

- **Esc öffnet das Pausenmenü:** `Game._handle_escape()` öffnet ohne aktive Auswahl jetzt das
  Pausenmenü (`open_pause_menu()`) statt der Einstellungen. Reihenfolge bleibt: Bauauswahl →
  Turmauswahl → Hilfe → Pausenmenü. Das Pausenmenü bietet Weiter, Einstellungen, Hilfe & Anleitung,
  Neue Schlacht, **Zum Hauptmenü** (`_return_to_menu`) und Spiel verlassen; Esc im Pausenmenü setzt
  fort. Die Einstellungen bleiben direkt auf **P** und über den Pausenmenü-Knopf erreichbar.
  HUD-Hilfetext angepasst (`scripts/ui/hud.gd`), Test `test_help_popup_and_escape_order` neu.
- **Laternen neben der Straße entfernt:** Die Leuchtfeuer an den Pfadecken (`Beacons`), die roten
  Eingangsleuchten (`EntryPosts`), die Leitpfosten mit Warnkappen (`GuidePosts`/`GuidePostLights`),
  Markierungsplatten (`RoadMarkings`), losen Eisbrocken (`RoadIceChunks`) und Randfelsen (`PathRocks`)
  sind gelöscht. Neben der Strecke ist damit alles frei für Türme.
- **Eisstraße komplett neu gebaut:** `PathVisual` hat nur noch `IceRoad` (ein durchgehendes,
  quergewölbtes Band vom Gletschertor bis zum Hangartor, 1,90 m breit) und zwei flache, gerundete
  `SnowBank-1/+1` (0,13 m hoch, Außenkante 1,37 m neben der Mitte). Neues `shaders/hoth_road.gdshader`:
  dunkles Blau-Packeis mit Plattenfugen, zwei polierten Fahrspuren, Schneekruste/Flecken, schmaler
  Randlinie, gestrichelter Mittellinie und zwei pulsierenden Lichtbändern (`EMISSION`). Neubau der
  Geometrie über `HothGeometry.build_ice_road` und `HothGeometry.build_road_banks`; alte Straßen- und
  Drift-Funktionen sowie `hoth_road_drift.gdshader` sind entfernt. Gegnerpfad, Wegpunkte und
  Platzierungsregeln sind unverändert.
- **Hauptbildschirm lebendiger:** `SpaceBackdrop` zeigt jetzt Flak-Blitze zwischen den Schiffen
  (Pool aus 8, `shaders/fx_flak.gdshader`) und 30 funkelnde Eiskristalle auf einer Bahn um den
  Planeten (`IceSparkles`, MultiMesh). `MainMenu`: Titel-Schein atmet ruhig, `MenuDust` hat
  funkelnde Sternenkreuze und ab und zu eine kleine Sternschnuppe.
- **Spielwelt lebendiger:** `HothWorld` zeigt ein fernes Gefecht am Himmel (`SkyBattle`: sechs
  Leuchtspuren grün/rot, fünf Flak-Blitze; im Weltraum-Menü ausgeblendet). `HothWeather` hat
  zusätzlich niedriges Schneefegen dicht über dem Boden (`Spindrift`, folgt Schneefall- und
  Qualitätsfaktor, aus bei Schneefall „Aus“).
- **Tests:** 366 Tests (34 Suiten) grün, Headless-Smoke Exit 0; `tests/test_hoth_world.gd`,
  `tests/test_space_menu.gd`, `tests/test_game_scene.gd` angepasst/ergänzt; Fenster-QA 2560×1440:
  Hauptmenü, Gameplay mit/ohne HUD, Straßen-Nahaufnahme und -Übersicht, laufende Welle,
  Pausenmenü per echtem Esc-Tastendruck, Rückkehr ins Hauptmenü.

## 1. Aktueller Projektzustand

| Bereich | Stand |
|---|---|
| Engine / Technik | Godot 4.8 Stable, GDScript, Forward+, D3D12; `window/stretch`: `canvas_items` / `expand`, Basis 1280×720 |
| Spielmodus | Einzelspieler-Tower-Defense, 4 Einheiten (je 3 Stufen), 3 Gegnertypen, 10 Originalwellen, nur Hoth/Echo Base (unverändert) |
| Tests | 34 Suiten, **366 Tests, alle grün** (headless, Exit 0, Lauf vom 25.12.2026); vorher 365 Tests (24.12.), davor 362 und 349 Tests |
| Smoke-Test | `scenes/main.tscn`, 150 Frames headless, Exit 0, 0 Fehlerzeilen im Log; bei hartem `--quit-after` ggf. ObjectDB-Warnung (6 Audio-Playbacks), siehe `docs/AUDIO_SYSTEM.md` §11 |
| Ingame-UI | Schlankes HUD ohne Einstellungsrad (Esc öffnet das Pausenmenü, Einstellungen im Pausenmenü oder auf P): kastenlose Kommandozeile, 272-px-Seitendocks, 62×84-Rucksack-Tab, interaktiver Einsatzrucksack (Hover öffnet, Klick heftet an, 190 ms Schließverzögerung, 4 Karten 132×156, Status-Pille, „Abbrechen“/„Schließen“, Hinweiszeile), strukturiertes Trupp-Panel (Aktionsknöpfe nur bei Auswahl), schlanke Boss-Leiste, Pausenmenü (404 px) inkl. „Spiel verlassen“, Sieg-/Niederlage-Overlay mit Statistiken; Designsystem mit 24 Vektor-Icons und 4 Vektorporträts, durchgehend Bahnschrift für Beschriftungen/Buttons/Zahlen (`docs/UI_UX_OVERHAUL.md` §6/§13, PROJECT_STATUS §0) |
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
  Ultra, Benutzerdefiniert. Jedes Profil setzt 14 Werte gleichzeitig (`aa`, `scaling`,
  `scaling_mode`, `shadows`, `ssao`, `glow`, `fog`, `texture_filter`, `particles`, `snow`,
  `env_detail`, `decor`, `enemy_anim`, `surface_detail`); manuelle Änderung schaltet
  automatisch auf „Benutzerdefiniert“.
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
