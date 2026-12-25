# Full-Game-QA – Star Fight (Qualitätsrunde 25.12.2026)

Stand: 25.12.2026. Branch `qualitaetsrunde-2026-12-25` (Sicherungspunkt vor der Runde:
Commit `a2c5902`). Diese Datei hält gefundene und behobene Fehler, geprüfte Bereiche, den
Funktionstest und offene Punkte fest. Aussagen beruhen auf Code-Audit, automatisierten
Tests und echten Fensteraufnahmen bei 2560×1440.

## 1. Vorgehen

1. Bestandsaufnahme: Projektstruktur, Szenen, Skripte, Shader, Doku, 36 Testsuiten.
2. Drei unabhängige Code-Audits (nur lesend): Einstellungssystem, Gameplay/Pooling/Kampf,
   Visual/Performance-Pfade. Jeder Fund wurde am Code gegengeprüft.
3. Baseline: vollständiger Testlauf **387/387 grün** (36 Suiten) und Baseline-Benchmark
   (2560×1440, VSync aus, 18 Szenarien, `tmp_work/bench.gd`).
4. Änderungen mit neuen/erweiterten Tests, vollständiger Testlauf, Nachher-Benchmark,
   Fenster-QA, 30-Minuten-Stabilitätstest.

## 2. Befundliste (priorisiert)

| # | Prio | Befund | Ursache | Betroffene Dateien | Korrektur | Nachweis |
|---|---|---|---|---|---|---|
| 1 | **Hoch** | Anzeige-Bestätigungsdialog (Auflösung/Modus) pausierte die Schlacht nicht und sperrte keine Hotkeys: 1–4, Leertaste, M, E/- usw. wirkten blind weiter, während die Anzeige bestätigt werden sollte. | `_unhandled_input`/`_input` prüften den Dialog nicht; `is_paused()`/`is_game_paused()` kannten ihn nicht; `_on_settings_applied` setzte `_paused_for_settings` vor dem Öffnen zurück. | `scripts/game/game.gd` | `is_display_confirm_open()` ergänzt; in `is_paused()`, `is_game_paused()`, `_update_pause_badge()` (kein „Pausiert"-Abzeichen hinter dem Dialog) und beiden Eingabepfaden berücksichtigt; nach `_display_confirm.open()` sowie in `_confirm_display_change()` `_update_time_scale()`. Maus war bereits durch den Vollflächen-Dialog blockiert. | `test_display_change_requires_confirmation_with_automatic_revert` (Pause `time_scale == 0`, Hotkey 1 blockiert, nach „Behalten" wieder wirksam, Fortsetzung `time_scale == 1`) |
| 2 | **Hoch** | Jede Ton-Stummschaltung (Taste M, HUD-Knopf) und jedes „Übernehmen" ohne Anzeigeänderung setzte Fenstergröße/-position neu und zentrierte das Fenster – ein vom Spieler verschobenes/vergrößertes Fenster sprang zurück. | `settings.apply()` rief immer `apply_current()` → `_apply_window()` auf. | `scripts/settings.gd`, `scripts/game/game.gd` | `apply(next, save := true, apply_window := true)` und `apply_current(apply_window := true)`; `_on_sound_pressed()` und Nicht-Anzeige-Pfad in `_on_settings_applied()` nutzen `apply_window = false`. Anzeige-Bestätigung/-Rückkehr rufen weiter `_apply_window()`. | `test_round_sound_mute_saves_without_window_reset`, `test_round_quality_speed_health_and_ssil_settings` (`apply(..., false)` speichert), Neustart-Test |
| 3 | **Mittel** | Startgeschwindigkeit 4× fehlte in den Einstellungen: `GAMEPLAY_SPEEDS = [1, 2, 3]`, `sanitize()` verwarf eine gespeicherte 4 still auf 1×, obwohl das HUD 1×–4× anbietet (`GameData.SPEEDS`). | Schlüssel war nie auf 4 erweitert worden. | `scripts/settings.gd`, `scripts/ui/settings_panel.gd` | `GAMEPLAY_SPEEDS = [1, 2, 3, 4]`, Auswahl um „4×" ergänzt. | `test_round_quality_speed_health_and_ssil_settings`, Panel-Test (`default_speed` 4×), Neustart-Test |
| 4 | **Mittel** | Kein Schalter „Lebensbalken aus": nur „immer anzeigen" existierte; unverletzte Gegner zeigen Balken nur bei Schaden, abschalten ließen sie sich nicht. | Schlüssel fehlte. | `scripts/settings.gd`, `scripts/ui/settings_panel.gd`, `scripts/entities/enemy.gd`, `scripts/game/game.gd` | Neuer Schlüssel `gameplay.show_health_bars` (Default `true`), `Enemy.set_show_health_bar()`, angewendet auf aktive und neue Gegner; Bossleiste im HUD bleibt bewusst unabhängig. | `test_round_ssil_and_health_bar_toggles_live` (aktive + neue Gegner, Sofortwirkung, wieder an), Neustart-/Speichertest |
| 5 | **Mittel** | „Oberflächenmuster: Niedrig" wirkte nur auf hardsurface-Materialien; das teuerste Fragment-Shader (Schnee-Gelände) und Eis blieben unberührt. | `MaterialQuality._set_surface_detail()` filterte nur auf `hardsurface`; `hoth_snow`/`hoth_ice` hatten kein `detail`-Uniform. | `shaders/hoth_snow.gdshader`, `shaders/hoth_ice.gdshader`, `scripts/core/material_quality.gd` | `uniform float detail` in beiden Shadern; Niedrig überspringt die zweite Rauschstufe der Schneewehen/Eiskrusten bzw. die harte Randstufe (Farben und Grundformen bleiben); `MaterialQuality` akzeptiert hardsurface, hoth_snow, hoth_ice. | `test_round_terrain_and_ice_surface_detail`, `test_performance_options…` |
| 6 | **Mittel** | SSIL war als „nicht verwendet" dokumentiert und nicht angeboten, obwohl Godot 4.8 `Environment.ssil_*` unterstützt und der Auftrag SSIL ausdrücklich nennt. | Nie umgesetzt. | `scripts/settings.gd`, `scripts/world/hoth_environment.gd`, `scripts/ui/settings_panel.gd` | Echte Option `graphics.ssil` (Aus/Niedrig/Mittel/Hoch, eigene Parameter), in Profilen Mittel = Niedrig, Ultra = Hoch, Hoch = Aus (bisheriges Bild bleibt Standard). Hinweisliste entsprechend bereinigt. | `test_round_ssil_and_health_bar_toggles_live` (alle Stufen, echte Environment-Werte), Profilmatrix, Neustart-Test, `test_hoth_world` |
| 7 | **Niedrig** | Veraltete Kommentare aus der Upgrade-Ära in `tower.gd` („bis Stufe 3", „Schüsse je Salve auf Stufe 1/2/3"). | Nicht mitgepflegt in Runde 5. | `scripts/entities/tower.gd` | Kommentare auf Skill-Tree-Stand gebracht. | Sichtprüfung |
| 8 | **Niedrig** | Im Profilhinweis „Hoch" fehlte SSIL („SSAO aus" statt „SSAO und SSIL aus"). | Text nach neuer Option nicht angepasst. | `scripts/ui/settings_panel.gd` | Profilhinweis ergänzt. | Code-Sichtprüfung; kein Test prüft den Hinweistext (Aufnahme `05_settings_quality` entstand davor) |

### Geprüft und ohne Befund (Auszug)

- **Doppelte Schadens-/Belohnungswege:** `Game._on_enemy_died` zahlt Credits und
  `notify_enemy_resolved()` genau einmal; Abschusspfade (Projektil, Nova, Durchschlag,
  Ionensplash, Kettenblitz, Hieb/Wirbel, Wurf-Einschlag) vergeben XP/Frenzy nur über
  `_credit_kill`, Primärziel ist in `_apply_nova` ausgenommen, tote/sterbende Gegner werden
  in allen Flächen-/Durchschlagspfaden übersprungen. Kein Doppel-Schaden gefunden.
- **Tote Gegner anvisierbar:** `is_alive()` wird in `Targeting`, `Tower._is_target_valid`,
  `find_target` und `Combat.splash_targets` geprüft; Projektile auf tote Ziele verfallen.
- **Pools:** `NodePool`/`ProjectilePool` verbinden Signale einmal je Pool-Instanz;
  `Projectile.launch_shot()` setzt alle Zustände je Schuss zurück (`_nova`, `_special`,
  Ziel, Turm, Flags); `EnemyVisual.build()` gibt alte Kinder frei; `release` idempotent.
- **Verkauf/Auswahl:** Auswahl wird vor dem Entfernen aufgehoben, Auren neu berechnet,
  fliegende Projektile prüfen `is_instance_valid(tower)`; kein Rest von Turmdaten im Dock.
- **Wellen/Autostart/Sieg/Niederlage:** Doppelzählung in `WaveManager` über `_alive` und
  `notify_enemy_resolved` abgesichert; `abort()`/`reset()` sauber; `_finish_battle` idempotent.
- **Eingabe/UI:** Weltklicks/Rad laufen über `hud.is_pointer_over_ui()`; alle Panels setzen
  den Zeigerzustand zurück; Esc-Reihenfolge (Handbuch/Pause → Bau abbrechen → Auswahl →
  Hilfe → Pause) schlüssig. Einzige Lücke war der Anzeige-Dialog (Befund 1).
- **Sound:** Busse/Regler korrekt auf `AudioServer`; Gegner-Schleifen werden bei Tod,
  Durchbruch, Reset und Niederlage freigegeben; UI-Ton nur wo vorgesehen.
- **Orphans im Benchmark:** Die hohen Orphan-Zahlen nach Szenarien mit vielen Gegnern sind
  der **Poolvorrat** (Nodes außerhalb des Szenenbaums), kein Leck. Probe: 300 Gegner → Reset
  → 8424 Orphans; `game.queue_free()` → **0 Orphans**. Kein Gegenstand einer Korrektur.
- **Bewusst nicht geändert:** `last_damage_taken` wird in `Enemy.deactivate()` vor
  `died.emit()` zurückgesetzt; das Feld wird derzeit nirgends nach dem Tod gelesen (nur
  `dealt` aus `take_damage`), daher ohne sichtbare Wirkung und ohne Änderung dokumentiert.
  `HothEnvironment.apply_quality()` bleibt als Kompatibilitäts-Wrapper (SSIL ergänzt),
  wird vom Spiel nicht mehr aufgerufen. Das HUD-Dock wird bei XP-Änderungen des
  ausgewählten Turms aktualisiert (pro Treffer, nicht pro Frame) – als möglicher
  Feinschliff notiert, nicht umgebaut.

## 3. Funktionstest

### 3.1 Automatisierte Tests (Headless)

- Erster Lauf (Ausgangsstand): **387/387 grün**, 36 Suiten, Exit 0.
- Endstand: **391/391 grün**, 36 Suiten, Exit 0, keine Fehler-/Warnzeilen.
- Neu/erweitert: `tests/test_game_settings.gd` (17), `tests/test_settings_panel.gd` (19),
  `tests/test_graphics_and_settings_overhaul.gd` (23, neue Tests für SSIL/Lebensbalken,
  Gelände-/Eis-Detail, Ton-Stummschaltung, Anzeige-Pause/Hotkey-Sperre),
  `tests/test_hoth_world.gd` (12, SSIL im Standardprofil aus).
- Bestehende Tests wurden nicht gelöscht oder abgeschwächt; zwei Erwartungen wurden an das
  neue, gewollte Verhalten angepasst (Anzeige-Dialog pausiert jetzt; SSIL ist jetzt Option
  statt „nicht verwendet"-Hinweis). Die 10 Originalwellen (Sieg, Niederlage, Neustart,
  Autostart, Tempo 4×, Boss) laufen in `tests/test_original_waves_game.gd` mit und sind im
  Gesamtlauf enthalten.
- Abgedeckt durch Suiten: Hauptmenü/Kampagnenmenü, neues Spiel, alle vier Einheiten, alle
  Gegnertypen (inkl. Gait/Bodenkontakt/AT-AT-Hals), Rucksack/Auswahl, Skill Trees
  (120 Knoten, 36 Meister), Platzierung, Verkauf, Wirtschaft, Schaden/Panzerung/Ionenbonus/
  Verlangsamung/Flächenschaden, Projektile, Effekte, Wellen 1–10, Autostart, Tempo,
  Boss, Sieg/Niederlage, Neustart, Pause, Einstellungen (Speichern/Laden/Neustart), Audio.

### 3.2 Echter Fensterlauf 2560×1440

`tmp_work/qa_shots.gd` startete die Hauptszene im Fenster (2560×1440, Profil Hoch) und
nahm mit `get_texture().get_image()` auf; alle 9 Bilder (inkl. `tmp_work/qa_victory.gd`
für den Sieg) wurden angesehen:

1. `01_main_menu` – Hauptmenü mit Sternenzerstörer, Venator, TIE-/X-Flügler-Formationen,
   Eisplanet (stabil gezeichnet, keine Artefakte im Bild).
2. `02_gameplay_wave` – Profil Hoch, Welle 1 mit 8 Türmen, Schnee, Eiskristalle, Echo Base,
   HUD/Docks, Tempo-Leiste 1×–4×, ohne Überlappung/abgeschnittene Texte.
3. `03_battle_mixed` – 16 Türme, 44 Gegner (Sturmtruppler + AT-ST), Wellensteuerung, HUD.
4. `04_boss_wave` – Welle 10 „AT-AT", Bossleiste (AT-AT 3443/3600), AT-AT im Bild,
   Turmstellung; keine sichtbare Lücke zwischen Kopf, Hals und Rumpf im Standbild.
5. `05_settings_quality` – Tab Grafikqualität mit Profilhinweis, Renderauflösung,
   Skalierung, Kantenglättung, Schatten, SSAO/SSIL (Scrollliste, kein Text abgeschnitten).
6. `06_settings_advanced` – Tab Erweiterte Grafik (Glow, Nebel, Texturfilter, Aniso,
   Partikel, Schnee).
7. `07_settings_gameplay` – Tab Gameplay mit neuem Schalter „Lebensbalken anzeigen" und
   „Lebensbalken immer anzeigen", Starttempo 1×–4×.
8. `08_defeat` – Niederlage-Overlay „Echo Base gefallen" mit Statistik und Knöpfen.
9. `09_victory` – Sieg-Overlay „Echo Base hält!": 10/10 Wellen, 20 Leben, +200028 Credits,
   8 Türme; HUD zeigt „Alle Wellen abgeschlossen", AT-AT im Hintergrund; kein Layoutfehler.

Nicht als eigene Aufnahmen geprüft:
Nahaufnahmen von Figuren/AT-AT in dieser Runde (Modelle wurden nicht verändert; frühere
Runden haben sie dokumentiert geprüft), Mehr-Frame-Reihe des Planeten (Shader in dieser
Runde nicht angefasst; Flacker-Regel aus `AGENTS.md` weiter eingehalten).

## 4. Offene Punkte und Grenzen

- **Audio:** Busse, Regler und Ereignis-Hooks sind automatisiert geprüft; ein manuelles
  Abhören am Audiogerät fand in dieser Runde nicht statt.
- **Gameplay-Gefühl:** Wurf/Nova/Skill-Pfade sind über Tests belegt; ein manueller
  Spieldurchlauf mit Maus/Tastatur wurde nicht durchgeführt (QA-Aufnahmen steuern das Spiel
  über die öffentlichen Spiel-APIs).
- **Langzeit:** 30-Minuten-Stabilitätstest bestanden (1800 s, Exit 0, keine Fehlerzeilen,
  RAM/VRAM nach Warmlauf flach, 10 Runden mit Niederlage und Neustart unter Last); Details
  in `docs/PERFORMANCE_AUDIT.md` §7.4. Einmalige Spitze ~0,47 s beim erzwungenen Neustart
  (`start_new_game`) ist dokumentiert und nicht optimiert.
- **Bekannte Einschränkungen:** siehe `docs/SETTINGS_REFERENCE.md` §10 (SSR, volumetrischer
  Nebel, DoF, LOD, Textgröße nicht angeboten) und `docs/VISUAL_QUALITY_AUDIT.md` §6.
