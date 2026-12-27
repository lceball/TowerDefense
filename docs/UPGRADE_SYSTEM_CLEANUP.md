# Upgrade-System-Aufräumung – Star Fight (Stand 26.12.2026)

Dieses Dokument beschreibt, wie das separate, kaufbare Credit-Upgrade-System für
Einheiten vollständig entfernt und durch den individuellen Skill Tree als **einziges**
Verbesserungssystem ersetzt wurde. Es ergänzt `docs/UNIT_SKILL_TREES.md`.

**Ergebnis in einem Satz:** Platzierte Einheiten werden nur noch über ihren eigenen
Skill Tree verbessert (XP → Level → Skillpunkte → Knoten). Credits kaufen nur noch
Einheiten (Platzierung) und bezahlen das Zurücksetzen von Skills (40 Credits). Es gibt
keinen Upgrade-Knopf, keine Upgrade-Kosten, keine Upgrade-Stufe und keinen
Kauf-Callback mehr.

## 1. Bestand vor dem Umbau

Vor dem Umbau existierten parallel:

1. **Alt-Phase-1-Skill-Tree** (`scripts/core/skill_tree_data.gd`): acht Knoten je Einheit
   (Startknoten, drei innere, vier äußere Knoten), Mods als `*_mult`-Faktoren
   (`damage_mult`, `ability_power_mult`, …).
2. **Kaufbares Credit-Upgrade-System** (2 Ausbaustufen je Einheit, `MAX_LEVEL = 3`) mit
   eigenen Upgrade-Namen, Kosten, Buttons und Modifikatoren.
3. Die Phase-1-Kampfsysteme (vier aktive Spezialfähigkeiten, vier Synergien, neue Gegner,
   Bossphasen). Deren aktive Fähigkeiten und Synergien waren im Alt-Skill-Tree nur als
   Multiplikatoren vorhanden.

### 1.1 Alte kaufbare Upgrades und ihre tatsächliche Wirkung

| Einheit | Altes Upgrade | Kosten | Wirkung je Ausbaustufe (k = 1, 2) |
|---|---|---|---|
| Clone Trooper 501st | Doppelschütze (Stufe 2), Veteranen-Trupp (Stufe 3) | 70, 120 | Schaden ×1,5; Feuertempo ×1,15; Reichweite +14 px (0,14 m) |
| Clone Trooper 212th | Ionenwerfer (Stufe 2), Schwerer Ionenblaster (Stufe 3) | 110, 180 | Schaden ×1,5; Feuertempo ×1,15; Reichweite +0,14 m; Ionenbonus ×1,5 (2,0 → 3,0 → 4,5); Verlangsamung −0,06 (Minimum 0,15) und +0,3 s Dauer |
| Ahsoka Tano | Lichtschwertwurf (Stufe 2), Meisterin der Klingen (Stufe 3) | 140, 230 | wie oben allgemein; zusätzlich Lichtschwertwurf erst ab Stufe 2 (Wurfradius ×1,15 je Wurfstufe) |
| Anakin Skywalker | Lichtschwertwurf (Stufe 2), Auserwählter (Stufe 3) | 160, 250 | wie oben allgemein; Lichtschwertwurf erst ab Stufe 2 |

Quelle: `git show HEAD:scripts/core/game_data.gd` (Konstanten `MAX_LEVEL`,
`UPGRADE_DAMAGE_MULT = 1.5`, `UPGRADE_FIRE_RATE_MULT = 1.15`,
`UPGRADE_RANGE_BONUS_PX = 14.0`, `UPGRADE_SPLASH_MULT = 1.15`,
`UPGRADE_SLOW_BONUS = 0.06`, `UPGRADE_SLOW_DURATION_BONUS = 0.3`,
`UPGRADE_ION_BONUS_MULT = 1.5`, `tower_stats(type, level)`, `upgrade_info()`).
Diese Effekte waren **multiplikativ über Ausbaustufen** und dadurch doppelt zu
Skillpunkten und Fähigkeiten wirksam.

## 2. Entfernte Bestandteile des Kauf-Upgrade-Systems

| Bestandteil | Ort (vorher) | Heute |
|---|---|---|
| Upgrade-Konstanten `MAX_LEVEL`, `UPGRADE_*` | `scripts/core/game_data.gd` | entfernt |
| `tower_max_upgrades()`, `max_level_for()`, `upgrade_info()`, `blaster_shot_count()` | `scripts/core/game_data.gd` | entfernt |
| Stufenabhängige Werte in `tower_stats(type, level)` | `scripts/core/game_data.gd` | `tower_stats(type, _level = 1)` liefert immer die Basisausführung; das zweite Argument ist ohne Wirkung |
| `upgrades`-Listen (Name, Kosten) in `GameData.TOWERS` | `scripts/core/game_data.gd` | entfernt; die Namen leben als Skill-Knoten weiter (§3) |
| `Tower.upgrade()`, `Tower.get_upgrade_info()`, `Tower.set_skill_modifiers()`, altes `level`-Feld | `scripts/entities/tower.gd` | entfernt; `Tower.get_level()` liefert jetzt das Charakterlevel aus `TowerProgress` |
| Upgrade-Knopf (`_upgrade_button`), `get_upgrade_button()`, `_tower_upgrade_label`, Signal `upgrade_pressed` | `scripts/ui/hud.gd` | entfernt; Ersatz ist der Skill-Tree-Knopf `_skill_button` („SKILL TREE · N“) |
| `show_tower_info(html, upgrade_text, upgrade_enabled, sell_text, sell_enabled)` und `show_tower_selection(info, upgrade_text, …)` | `scripts/ui/hud.gd` | `show_tower_info(html, sell_text, sell_enabled)`, `show_tower_selection(info, sell_text, sell_enabled)` |
| Upgrade-Kauf-Callback `_on_upgrade_pressed()`, Dock- und Auswahltexte mit Upgrade-Namen/Kosten, Upgrade-Zweig in `_handle_action()` | `scripts/game/game.gd` | entfernt |
| Einstellungs-Aktion `upgrade` (KEY_U) → `eb_upgrade` | `scripts/settings.gd` | entfernt; 15 Aktionen statt 16 |
| Modus `"upgrade"` in der HUD-Aktionsleiste | `scripts/ui/hud.gd` | entfernt (der `"upgrade"`-Match in `_make_action_button` bleibt nur als generisches Stil-Primitive für `UIStyle`/`UIIcon`, geprüft von `tests/test_ui_style.gd`) |
| Alter 8-Knoten-Skill-Tree | `scripts/core/skill_tree_data.gd` | gelöscht |
| Alter Skill-Tree-Kauf im Panel | `scripts/ui/skill_tree_panel.gd` | durch die radiale „Konstellation“ ersetzt (siehe `docs/UNIT_SKILL_TREES.md`) |

**Bewusst nicht entfernt (keine Gameplay-Wirkung):**
- `event_tower_upgrade` in `scripts/audio/audio_defs.gd`: Die Audio-Definition und die
  WAV-Datei bleiben registriert, weil `tests/test_audio_system.gd` prüft, dass alle 127
  Audiodateien registriert und geroutet sind. Das Ereignis wird nirgends mehr
  ausgelöst (kein Aufruf in `scripts/`).
- Namen wie `UpgradeRing`, `_upgrade_flash`, `play_upgrade()`, `_upgrade_timer` in
  `tower.gd`/`tower_visual.gd`/`tower_visual.gd` sind reine Effekt-Bezeichner für den
  Leuchtring und das Aufleuchten beim **Skill-Freischalten**. Sie bewirken keine Werte.

## 3. Übernommene Verbesserungen in Skill-Knoten

Die alten Upgrade-Namen sind als Fähigkeiten erhalten (jede Einheit hat ihren eigenen
Baum, siehe `docs/UNIT_SKILL_TREES.md` §3 mit allen 120 Knoten):

| Alter Upgrade-Name | Einheit | Heutiger Skill-Knoten |
|---|---|---|
| Doppelschütze | 501st | `ct501_b2` (Zusatzschuss +1 je Salve) |
| Veteranen-Trupp | 501st | `ct501_b8` (Zusatzschuss +1, Reichweite +6 %) |
| Ionenwerfer | 212th | `ct212_b6` (Ionenbonus +20 %, Schaden gegen Bosse +25 %) |
| Schwerer Ionenblaster | 212th | `ct212_c10` (Schaden, Feuertempo, Synergiebonus) |
| Lichtschwertwurf | Ahsoka | `ahsoka_b1` (Neuer Angriff Lichtschwertwurf) |
| Meisterin der Klingen | Ahsoka | `ahsoka_a7` (Konterhieb + Bosse +25 %) |
| Lichtschwertwurf | Anakin | `anakin_c1` „Klingenwurf“ (Neuer Angriff) |
| Auserwählter | Anakin | `anakin_a10` (Angriffe + Feuertempo) |

Die alten Effekte (Schaden, Feuertempo, Reichweite, Flächenschaden, Verlangsamung,
Ionenbonus) stecken in den bestehenden Bäumen in den Zweigen „Schaden/Feuertempo/
Reichweite“, „gegen gepanzerte Gegner“, „Ionen“ und „Verlangsamung“ (Details je Knoten:
`scripts/core/skill_tree_defs.gd`, Tabellen in `docs/UNIT_SKILL_TREES.md` §3). Die
multiplikativen Ausbaustufen (×1,5 Schaden, ×1,15 Tempo je Stufe) wurden **nicht**
1:1 übernommen: Der Skill Tree arbeitet mit additiven Prozentwerten und
Obergrenzen (`SkillTrees.CAPS`, z. B. `damage_pct` 0,30, `fire_rate_pct` 0,20,
`range_pct` 0,20), damit die Balance im Rahmen des bisherigen Skill-Systems bleibt.

## 4. Aktive Spezialfähigkeiten und Synergien im Skill Tree

Damit die Phase-1-Fähigkeiten nicht neben dem Skill Tree „herlaufen“, sondern mit ihm
wachsen, wurden fünf additive Modifikator-Schlüssel ergänzt (`SkillTrees.CAPS`):

| Schlüssel | Obergrenze | Wirkung im Spiel |
|---|---|---|
| `ability_power_pct` | 0,40 | Fähigkeitenschaden ×(1 + Wert) in `Tower.get_ability_power()` |
| `ability_radius_pct` | 0,30 | Fähigkeitsradius ×(1 + Wert) in `Tower.get_ability_radius()` |
| `ability_cooldown_pct` | 0,35 | Abklingzeit ×(1 − Wert), zusätzlich auf 45–100 % begrenzt in `Tower.get_ability_cooldown()` |
| `ability_shots` | 2 | Zusätzliche Trefferwellen/Schüsse der Fähigkeit (`Tower.get_ability_shots()`); Wirbel (Ahsoka): weitere Trefferwelle (`ahsoka_b9`), Präzisionssalve (501st): weiterer Schuss je Salve (`ct501_b7`) |
| `synergy_pct` | 0,40 | Synergieboni ×(1 + Wert) in `Game._recompute_synergies()` (`_tower_synergy_power`, Grenze 1,0–1,7) |

Diese Schlüssel stehen in **23 Knoten** (alle vier Einheiten, vor allem Capstones und
Meister):

- **Ahsoka:** `ahsoka_b7` (Abklingzeit −15 %), `ahsoka_b9` (+1 Trefferwelle), `ahsoka_b10` (Fähigkeitenschaden +20 %, Radius +15 %), `ahsoka_c5` (Synergie +10 %), `ahsoka_c7` (Synergie +10 %), `ahsoka_c10` (Synergie +10 %).
- **Anakin:** `anakin_c4` (Fähigkeitenschaden +15 %), `anakin_c5` (Radius +15 %, Schaden +10 %), `anakin_c6` (Abklingzeit −15 %), `anakin_c7` (Synergie +15 %), `anakin_c10` (Synergie +15 %).
- **501st:** `ct501_b5` (Fähigkeitenschaden +15 %), `ct501_b7` (+1 Trefferwelle), `ct501_b10` (Fähigkeitenschaden +15 %, Abklingzeit −15 %), `ct501_c5` (Synergie +15 %), `ct501_c7` (Synergie +15 %), `ct501_c10` (Synergie +15 %).
- **212th:** `ct212_b4` (Radius +15 %), `ct212_b5` (Fähigkeitenschaden +15 %), `ct212_b7` (Abklingzeit −15 %), `ct212_b10` (Fähigkeitenschaden +15 %, Radius +10 %), `ct212_c5` (Abklingzeit −10 %, Synergie +15 %), `ct212_c10` (Synergie +20 %).

Die vier Fähigkeiten (`ability_data.gd`) und vier Synergien (`synergy_data.gd`, z. B.
`jedi_bond` Schaden +15 %/Tempo +8 %, `clone_coordination` Markierung +25 %,
`support_link` Reichweite +12 %/Markierung +15 %, `controlled_attack` Markierung +30 %/
Machtstoß +25 %) behalten ihre Grundwerte; die Skill-Mods multiplizieren sie einmal.
Details und Testfälle stehen in `docs/UNIT_SKILL_TREES.md` §4.4 und §7.

## 5. Zentraler Schadens- und Wertpfad (keine doppelten Modifikatoren)

### 5.1 Einheitenwerte

1. `GameData.tower_stats(type, 1)` liefert die **reine Basisausführung** (Schaden,
   Feuertempo, Reichweite, Ionenbonus, Verlangsamung, Panzerung, Wurfwerte der Jedi).
2. `Tower._recompute_stats()` berechnet alle Werte neu aus Basis + Skill-Mods + Aura +
   Synergie:
   - `_mods = _compute_mods()` = `progress.mods()` (Summe der freigeschalteten Knoten
     über `SkillTrees.modifiers_for()`, gedeckelt mit `SkillTrees.CAPS`) und optional
     `SkillTrees.merge_mods(own, aura_mods)` (stärkster Aura-Wert je Schlüssel,
     Spenderturm ausgenommen).
   - `damage = Basis × (1 + damage_pct) × (1 + Synergiefaktor)`
   - `fire_rate = Basis × (1 + fire_rate_pct) × (1 + Synergiefaktor)`
   - `range = Basis × (1 + range_pct) × (1 + Synergiefaktor)`; Jedi ohne
     `unlock_throw` nutzen `melee_range` als `range`/`min_range`, mit `unlock_throw`
     `throw_range` und `throw_splash × (1 + splash_pct)`.
   - 212th: `ion_bonus = Basis × (1 + ion_pct)`, `slow = max(0,15; Basis − slow_add)`,
     `slow_duration = Basis + slow_duration_add`.
   - `armor_pierce = clamp(Basis + armor_pierce_add, 0, 1)`; `get_shot_count() = 1 + extra_shots` (Cap 2).
3. Es gibt **keinen** zweiten Pfad: `Tower.level` bleibt 1, `GameData` kennt keine
   Stufen-Multiplikatoren, und `Tower._recompute_stats()` ist die einzige Stelle, die
   Kampfwerte setzt (aufgerufen bei `configure()`, Freischalten, Zurücksetzen,
   Aura-Änderung).
4. Fähigkeiten: `get_ability_power()` = `AbilityData.power_for(type, {ability_power_mult: 1 + ability_power_pct})`,
   `get_ability_radius()` analog, `get_ability_cooldown()` =
   `AbilityData.cooldown_for(type, {ability_cooldown_mult: clamp(1 − ability_cooldown_pct, 0.45, 1)})`,
   `get_ability_shots()` = gerundeter `ability_shots`-Wert. Jede Mod wirkt genau einmal.

### 5.2 Schaden, XP und Belohnungen

- Jeder Schaden (Direkttreffer, Fläche, Wirbel, Nova, Fähigkeits-Tick) läuft durch
  `Game._apply_damage(enemy, base, kind, tower, opts)`. Dort werden Ionenbonus,
  Synergie-Markierungen, bedingte Mods (`vs_armored_pct`, `vs_boss_pct`,
  `execute_pct`, `opening_pct`, `vs_slowed_pct`), Panzerung, Schildträger-Aura,
  Persönlich- und Boss-Schild einmal angewendet.
- `Enemy.take_damage()` wendet die Zielmarkierung an und liefert den **tatsächlichen
  LP-Verlust** (kein Überkill). `_apply_damage()` bucht darauf genau einmal
  `tower.add_xp(dealt * SkillTrees.XP_PER_DAMAGE)` (0,10 XP je LP).
- Sekundärschaden (`opts.secondary = true`, z. B. Durchschlag, Flächenladung,
  Nova-Zusatzziele) vergibt XP über denselben Pfad, aber keine neuen Markierungen,
  Ionen-Schwächen oder Techniker-Unterbrechungen.
- Abschluss-XP wird genau einmal beim Tod über `Game._credit_kill()` gebucht
  (`KILL_XP`: Sturmtruppler 8, Späher 5, Schildträger 12, Techniker 10, AT-ST 25,
  AT-AT 400). Ein Gegner, der durch Sekundärschaden stirbt, wird nur einmal belohnt.
- Schadenszahlen über dem Gegner zeigen den tatsächlichen LP-Verlust (z. B. „34!“ bei
  34 LP Restleben), nicht den Bruttoschaden.

## 6. Individuelle Einheitenentwicklung

- `TowerProgress` (`scripts/entities/tower_progress.gd`) gehört zu genau einer
  platzierten Einheit und hat eine eindeutige `uid` (statischer Zähler `_next_uid`),
  `tower_type`, `level`, `xp` (mit Nachkommaanteil `_xp_carry`), `unlocked` (Liste der
  Knoten-IDs), `available_points()` = `level − 1 − spent_points()`.
- `Tower.add_xp()` → `progress.add_xp()` → Signale `progress_changed`, `skills_changed`,
  `level_up` (Toast „… erreicht Level N – +1 Skillpunkt!“). Maximalstufe 10 deckelt XP
  auf `max_xp()`.
- `Tower.unlock_skill(node_id)` prüft `progress.unlock()` (Voraussetzung, Exklusivität,
  Punkte) und berechnet Stats, Modell-Ausführung (`visual_tier()`: 1 Basis, 2 ab
  Capstone, 3 ab Meister), Skill-Ring und Auren/Synergien neu.
- `Tower.reset_skills()` kostet 40 Credits (`SkillTrees.RESET_COST`, über
  `Game._on_skill_reset_requested()`), gibt alle Punkte zurück und setzt Stats und
  Modell auf die Basisausführung zurück.
- **Verkauf:** `Game._on_sell_pressed()` erstattet 60 % der Ausgaben
  (`GameData.sell_refund`, `SELL_RATIO = 0.6`), entfernt den Turm, seine Auren und
  Synergien (`_refresh_support_auras()`, `_recompute_synergies()`); mit dem Turm
  verschwindet sein `TowerProgress` (inkl. `uid`). Ein Neubau an derselben Stelle
  beginnt wieder bei Level 1 mit 0 XP; Fortschritt wird nie auf eine andere Einheit
  übertragen.
- **Kein globaler Fortschritt:** Es gibt keine globalen Unlocks oder Skillpunkte.
  `CampaignProgress` (SAVE_VERSION 2) speichert nur abgeschlossene Level; alte Felder
  `skills`/`skill_points` werden ignoriert. Beim Wellenstart oder Sieg gibt es keine
  Skillpunkte.

## 7. Auswahlpanel und HUD

- Das Trupp-Panel zeigt Porträt, Name, Level-Zeile „★ Basisausführung · nur Skill
  Tree“, Fortschritt (`Level X/10 · a / b XP · N Skillpunkt(e) · Spezialisierung: …`),
  Werte, aktive Spezialfähigkeit, aktive Synergien, den Knopf „SKILL TREE · N“ (N =
  freie Punkte; öffnet den Skill Tree, auch bei 0 Punkten) und „Verkaufen (+N)“.
- Es gibt keinen Upgrade-Knopf, keine Upgrade-Kosten, keine Upgrade-Karten und keine
  Upgrade-Tooltips mehr. Die Kartenbeschreibungen der Jedi sind auf drei Zeilen
  gekürzt („… Wurf per Skill Tree.“), weil der Kauf-Upgrade-Text entfallen ist.
- Tastatur/Einstellungen: `U`/`eb_upgrade` existiert nicht mehr; 15 Aktionen
  (`GameSettings.ACTIONS`).

## 8. Geänderte Dateien (Überblick)

**Neu:** `scripts/core/skill_tree_defs.gd` (120 Knoten), `scripts/core/skill_trees.gd`
(Regeln, Caps, Tooltip-Texte, XP), `scripts/entities/tower_progress.gd`,
`scripts/ui/skill_tree_panel.gd` (radiales Panel „Konstellation“),
`tests/test_skill_master.gd`, `tests/test_skill_tree_integration.gd`.

**Gelöscht:** `scripts/core/skill_tree_data.gd` (alter 8-Knoten-Tree).

**Geändert (Kern):** `scripts/core/game_data.gd`, `scripts/core/campaign_progress.gd`,
`scripts/entities/tower.gd`, `scripts/entities/tower_visual.gd`,
`scripts/entities/enemy.gd`, `scripts/entities/projectile.gd`,
`scripts/audio/audio_manager.gd`, `scripts/game/game.gd`, `scripts/ui/hud.gd`,
`scripts/ui/ui_icon.gd`, `scripts/ui/ui_style.gd`, `scripts/settings.gd`.

**Geänderte Tests (migriert, nicht gelöscht):** `test_skill_trees.gd` (ersetzt),
`test_audio_system.gd`, `test_combat_system.gd`, `test_game_data.gd`,
`test_game_scene.gd`, `test_game_settings.gd`, `test_graphics_and_settings_overhaul.gd`,
`test_hud.gd`, `test_phase4_4_qa.gd`, `test_settings_panel.gd`,
`test_tower_models.gd`, `test_ui_overhaul.gd`, `test_ui_ux_overhaul.gd`,
`test_visual_design.gd`.

**Nicht angefasst:** Gegner-, Boss-, Wellen-, Audio-, Hoth- und Synergie-Grundlogik
(außer den genannten Mod-Hooks für Fähigkeiten/Synergien), Wirtschaft (Startguthaben,
Kosten, 60 %-Erstattung), Platzierungsregeln.

## 9. Tests und Qualitätssicherung

### 9.1 Automatische Tests (Headless)

- Vollständiger Lauf: `EB_SETTINGS_PATH=… EB_PROGRESS_PATH=… Godot --headless --path . --script res://tests/test_runner.gd`.
  Ergebnis: **436 Tests, 436 bestanden, 0 fehlgeschlagen**, Exit 0, keine `SCRIPT ERROR`
  (Details: `PROJECT_STATUS.md` §0 und §8).
- Neue Suite `tests/test_skill_tree_integration.gd` (10 Tests):
  1. Alt-System vollständig entfernt (Laufzeit-API, Szenen-/HUD-Prüfung, statischer
     Code-Scan über `game.gd`, `tower.gd`, `hud.gd`, `game_data.gd`, `settings.gd` auf
     `_on_upgrade_pressed`, `get_upgrade_button`, `tower.upgrade(`, `get_upgrade_info`,
     `UPGRADE_DAMAGE_MULT`).
  2. `CampaignProgress` speichert nur Level und ignoriert alte Skill-Felder.
  3. Drei Ahsokas mit getrenntem Fortschritt; Verkauf/Neubau ohne Übertrag.
  4. Stats ergeben sich nur aus Basis + Skill-Mods (kein Doppel-Modifikator, exakt
     `GameData.tower_stats(type, 1)` ohne Skills, `get_level()` = Charakterlevel).
  5. XP einmalig für Schaden und Kills (kein Überkill, kein Doppel-Kill-XP).
  6. Ahsoka-Wirbel: `ability_shots`, `ability_power_pct`, `ability_radius_pct` im Kampf.
  7. Anakin-Machtstoß: Macht + Radius.
  8. 501st-Salve: `ability_shots` (+2), Elite-Pfad (Macht, Abklingzeit).
  9. 212th-EMP: Macht, Radius, Slow-Adds, Abklingzeit.
  10. `synergy_pct` verstärkt „Kontrollierter Angriff“ und verschwindet beim Reset.
- Bestehende Suiten `tests/test_skill_trees.gd` (14) und
  `tests/test_skill_master.gd` (5) prüfen Datenstruktur, 120 Fähigkeiten, Gabelungen,
  Tooltips, Panel-Zustände, Layout und Gameplay-Pfade; die Legacy-Tests wurden auf die
  Skill-Tree-API migriert (z. B. `test_tower_models.gd`,
  `test_combat_system.gd`, `test_audio_system.gd`, `test_ui_ux_overhaul.gd`).

### 9.2 Echter Fensterlauf 1920 × 1080

- Treiber: `tmp_work/qa_skilltree_1920.gd` (temporär, nach der QA gelöscht) startete das
  Hauptspiel im Fenster (1920 × 1080 auf einem 2560 × 1440-Bildschirm, eigene
  Einstellungs-/Fortschrittsdateien über `EB_SETTINGS_PATH`/`EB_PROGRESS_PATH`),
  platzierte alle vier Einheiten, spielte Fortschritt und Klicks über die echten
  UI-Pfade (HUD-Knopf → Panel → Knoten-Knopf) und speicherte 11 Aufnahmen mit
  `root.get_texture().get_image()` (alle 1920 × 1080):
  `01_skilltree_501st_start`, `02_skilltree_501st_tooltip`,
  `03_skilltree_reset_bestaetigung`, `04_skilltree_freischaltung`,
  `05_skilltree_501st_fortschritt`, `06_skilltree_501st_reset`,
  `07_skilltree_ahsoka`, `08_skilltree_anakin`, `09_skilltree_212th`,
  `10_hud_schlacht`, `11_hud_einheit_ausgewaehlt`.
  Ablage: `docs/screenshots/skilltree_overhaul_1920x1080/`.
- Geprüft: radialer Baum mit zentralem START-Kern, Zweigplatten, Holo-Knoten mit
  Kosten-Sockel/Pips/Schloss/Stern, Verbindungslinien, Legende, Datenblatt, Reset-
  Bestätigung, Freischalt-Burst, alle vier Einheiten, Trupp-Panel ohne Upgrade-Knopf,
  HUD mit laufender Welle.
- **Dabei gefundene und behobene Mängel:**
  1. Datenblatt-Überlauf: Bei 11 von 120 Knoten (lange Meisterfähigkeiten mit neuen
     Fähigkeits-Mods, z. B. `ct212_b10`, `anakin_c5`) lief der Tooltip unten aus der
     Detailkarte in die Fußzeile. Behoben durch automatische Tooltip-Dichte im Panel
     (`_reset_tip_fit()`, `_tick_tip_fit()`, `_apply_tip_style(level)`): Schrift und
     Abstände werden schrittweise verkleinert (bis 10 px Fließtext / 9 px Nebentext);
     ab Stufe 2 entfällt die doppelte Statuszeile, ab Stufe 3 der Klick-Hinweis und die
     Zeile „Aktuell: keine Wirkung“. Nachmessung über alle 120 Knoten in den Zuständen
     „freischaltbar“ und „zu wenig Punkte“: alle Datenblätter passen (maximal 374 von
     382 logischen Pixeln, Dichte 0–2). `get_tooltip_text()` bleibt unverändert.
  2. Kürzere Wurf-Tooltips: Der Hover auf einen exklusiv blockierten Abzweig liefert
     bewusst keinen Tooltip (Knoten ist ausgeblendet); die QA prüft deshalb sichtbare
     nächste Knoten.
- Messung im selben Lauf (1920 × 1080, VSync aus, 80 Frames): Schlacht
  9,09 ms/Frame (110,0 fps), Skill Tree offen mit Hover 13,84 ms/Frame (72,2 fps).

## 10. Verbleibende Einschränkungen

- **Kein Speichern des individuellen Einheitenfortschritts:** Skill-Trees, XP und
  Skillpunkte leben nur während einer Schlacht. Ein vollständiges Spielstandsystem für
  laufende Schlachten gibt es nicht; `CampaignProgress` speichert nur abgeschlossene
  Level. Ein Neustart der Schlacht setzt alle Einheiten auf Level 1 zurück.
- **`event_tower_upgrade`** bleibt als registrierte, nie ausgelöste Audio-Definition
  bestehen (Begründung in §2).
- **Exklusive Abzweige** werden im Baum ausgeblendet statt als eigener Blockiert-Zustand
  gezeichnet (Statusmeldung im Panel: „Dieser Abzweig ist blockiert: …“); diese
  Darstellung ist durch die bestehenden Skill-Tree-Tests festgelegt.
- **Kartenbeschreibungen der Jedi** sind kürzer als früher, damit die Karte bei
  unveränderter Kartengröße (132 × 156) nicht überläuft.
- Die alten multiplikativen Ausbaustufen wurden nicht 1:1 übernommen (bewusste
  Balance-Entscheidung, §3); die neuen Fähigkeits-Mods sind additiv mit Obergrenzen.
- Die Balance der zehn Wellen wurde nicht verändert; die neuen Mods wurden nur in
  bestehende Knoten eingetragen.
