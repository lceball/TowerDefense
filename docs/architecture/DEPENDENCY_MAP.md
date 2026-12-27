# DEPENDENCY_MAP – Abhängigkeiten und Kommunikationswege

## 1. Überblick (Laufzeit)

```
MainMenu / CampaignScreen / SettingsPanel / SkillTreePanel / PauseMenu   (UI-Schicht)
        │  Signale (pressed, preview_changed, closed …)           ▲ Daten/Anzeige
        ▼                                                         │
Game (scripts/game/game.gd)  ── hält und vermittelt ───────────────┤
  ├─ GameSettings (scripts/settings.gd) ── Game.apply_graphics_settings/_apply_runtime
  ├─ Economy, WaveManager, RouteData, DynamicEventManager, MissionObjectives, CampaignProgress
  ├─ NodePool (Gegner) + ProjectilePool, Targeting, Combat, PlacementRules
  ├─ HUD (scripts/ui/hud.gd)  ── zeigt an, sendet Spieleraktionen als Signale an Game
  ├─ AudioManager (scripts/audio/audio_manager.gd) ── Ereignisse/Schleifen/Musik
  ├─ CameraRig, HothWorld (+ RouteVisuals, EventVisuals, HothWeather, SnowOverlay)
  └─ Tower-Instanzen (Tower + TowerProgress + TowerVisual) und Enemy-Instanzen (Enemy + EnemyVisual)
```

Es gibt **keine Autoloads**. `AudioManager` und `GameSettings` werden von `Game` erzeugt/gehalten; UI-Knoten sprechen `Game` über Signale und Methoden an. Daten fließen von `GameData`/`AbilityData`/`SynergyData`/`SkillTreeDefs`/`RouteData`/`EnemyFactionData`/`CampaignData` in die Systeme; diese statischen Datenklassen kennen kein `Game`.

## 2. Abhängigkeitsrichtung der Module

| Modul | Kennt | Wird genutzt von | Anmerkung |
|---|---|---|---|
| `scripts/core/game_data.gd` | nichts (nur Konstanten/Formeln) | fast alle | Single Source of Truth für Türme, Gegner, Wellen |
| `scripts/core/route_data.gd` | `GameData` (nur indirekt) | `WaveManager`, `WaveBriefing`, `HothWorld` (Pfade), `Game` | Routen-IDs, Namen, Farben, Bedrohung |
| `scripts/core/wave_manager.gd` | `GameData`, `RouteData` | `Game`, `WaveBriefing`, Tests | Signale für Spawn-Anfragen an `Game` |
| `scripts/core/dynamic_event_manager.gd` | `GameData` (min_wave), Timer | `Game`, `WaveBriefing`, HUD-Anzeige über `Game` | deterministisch (Seed), Fairnessregeln |
| `scripts/core/mission_objectives.gd` | `GameData` | `Game`, `CampaignProgress` | rein ereignisbasiert |
| `scripts/core/economy.gd` | `GameData` (Kosten/Erstattung) | `Game`, `Tower`, Tests | Credits, Leben, Einnahmen |
| `scripts/core/targeting.gd` | Szenenbaum-Gruppen | `Tower` | Kandidaten-Cache pro Physik-Frame |
| `scripts/core/combat.gd` | `GameData` | `Game`, `Tower`, Tests | Schadensarten, Rüstung, Boni |
| `scripts/core/ability_data.gd`, `synergy_data.gd` | `GameData` | `Game`, `Tower`, `SkillTrees`, HUD | nur Daten/Regeln |
| `scripts/core/skill_tree_defs.gd` / `skill_trees.gd` | `GameData` | `TowerProgress`, `Tower`, `SkillTreePanel`, `Game` | Defs = Daten, Trees = Regeln/Texte/Caps |
| `scripts/core/enemy_faction_data.gd` | – | `Enemy`, `EnemyVisual`/`EnemyModels`, `Game`, `CampaignData` | planetenspezifische Darstellung |
| `scripts/core/campaign_data.gd` / `campaign_progress.gd` | `GameData`, `RouteData`, `EnemyFactionData` | Menüs, `Game`, Tests | Multi-Planeten-Registrierung; Fortschritt nur Levelabschlüsse |
| `scripts/game/wave_briefing.gd` | `GameData`, `RouteData`, `DynamicEventManager` (nur lesend) | `Game` (Weiterleitungen), HUD-Vorschau | **neu:** reine Textaufbereitung ohne Spielzustand |
| `scripts/entities/tower.gd` | `GameData`, `TowerProgress`, `SkillTrees`, `Targeting`, `Combat` | `Game` | schießt über `Game`-Aufrufe (Schaden läuft zentral) |
| `scripts/entities/enemy.gd` | `GameData`, `RouteData`, `EnemyModels`, `EnemyVisual` | `Game`, `Tower` | `PathFollow3D`; Gameplay + Bewegungsfortschritt; Visual-LOD nur Darstellung |
| `scripts/entities/enemy_visual.gd` | `EnemyModels`, Materialien, `EnemyFactionData` | `Enemy` | Posen, Fußkontakt, Glow, Schatten-LOD |
| `scripts/audio/audio_manager.gd` | `AudioDefs` | `Game`, `Tower`, `Enemy` | über Instanz `AudioManager.instance` |
| `scripts/ui/hud.gd` | `UIStyle`, `GameData`, `AbilityData`, `SkillTree*` (Anzeige), `UnitPortrait`/`UIIcon` | `Game` | darf keine Gameplay-Regeln berechnen |
| `scripts/ui/skill_tree_panel.gd` | `SkillTrees`, `SkillTreeDefs`, `TowerProgress` (lesend) | `Game`/HUD | Freischalten über `Game`-Aufruf |
| `scripts/settings.gd` | nichts | `Game`, `SettingsPanel`, Menüs | alle Optionen/Defaults/Validierung an einem Ort |

## 3. Zentrale Datenflüsse

- **Schaden/Treffer:** `Tower` (Timer/Zielwahl) → `Game`-Aufruf (Projektil oder Direktschaden) → `Projectile` → `Game._apply_damage(enemy, base, kind, tower, opts)` → `Enemy.take_damage` → Rückgabe tatsächlicher LP-Verlust → XP an `TowerProgress`, `combat_fx`, Tod → `_credit_kill` (Kill-XP, Credits, Ziele, Ereignisse). Sekundärschaden nutzt denselben Pfad mit `opts.secondary = true`.
- **Welle:** `WaveManager` (Definitionsmodus) sendet Spawn-Anfragen → `Game` erzeugt via `NodePool.acquire_in(route_path)` (`Enemy.activate`) → Wellenfortschritt → Sieg/Niederlage/Prep-Fenster. Boss-Spawn setzt Boss-Sperre für Ereignisse und aktiviert Bossphasen in `Enemy`.
- **Fähigkeiten:** HUD-Signal → `Game` startet Fähigkeit (Ziel/Radius) → Tick/Impuls über `Game._apply_ability_*` → Schaden über `_apply_damage`, visuelle Effekte über `CombatFx` und `AbilityData`.
- **Skill Tree:** `SkillTreePanel` → `Game` (Kostenprüfung, Reset, Freischalten über `SkillTrees`) → `TowerProgress.unlocked` → `Tower._recompute_stats()` (Skill-Mods + Aura + Synergie) → `HUD` liest Werte über `Game`/`Tower`.
- **Einstellungen:** `SettingsPanel` (Entwurf, `preview_changed`) → `Game._on_settings_preview`/`_on_settings_applied` → `GameSettings.apply()` → `Game.apply_graphics_settings`, `HothWorld.apply_graphics`, `HUD`-Layout; Anzeigeoptionen mit Bestätigungsdialog.
- **Ereignisse:** `DynamicEventManager.advance(delta)` (in `Game._update_dynamic_events`) → Signale `warned/started/finished` → `Game._on_event_*` (Effekte, Visuals, HUD-Banner, Musik) → `EventVisuals`/`HothWorld`. HUD-Status wird nur bei Schlüsseländerung (0,1-s-Raster) aktualisiert.
- **Ziele:** `Game` meldet Ereignisse an `MissionObjectives` (nur Signale/Aufrufe bei Abschluss, Tod, Boss, Wellenende, Schaden durch Einheitentyp) → Belohnungen über `Economy`, Bestwerte über `CampaignProgress`.
- **Audio:** Ereignisse direkt über `AudioManager.play()`; Motor-Schleifen nur AT-ST/AT-AT in `Game._enemy_loops`; `_update_audio_loops` läuft nur über diese Einträge; Musikzustand aus Menü/Welle/Boss/Pause.

## 4. Bekannte Kopplungen und Regeln dagegen

- `Game` bleibt zentraler Vermittler; neue Systeme sprechen `Game` über klar benannte Methoden an, nicht direkt in fremde Felder. `WaveBriefing` zeigt den Zielzustand: abgeschlossene, zustandslose Logik in eigene Dateien, `Game` nur als Weiterleitung.
- `Enemy.advance` treibt `EnemyVisual`; Darstellung darf niemals Gameplay-Position, Fortschritt (`progress`, `distance_to_goal`) oder Schaden verändern. LOD blendet nur Modelle aus, nie Logik.
- HUD liest Daten und sendet Signale; keine Schadens-, Kosten- oder Wellenlogik im HUD.
- Datenänderungen (Werte, Knoten, Ereignisse, Ziele, Routen) nur in den jeweiligen `*_data.gd`/`DEFS`, nicht verstreut in `Game`/UI.
- Tests nutzen private Felder von `Game`/`HUD` (historisch). Deshalb keine riskanten Feldverschiebungen ohne Test-Fassade.
- Keine neuen Autoloads/Manager, solange Szenenbaum-Referenzen und Signale ausreichen.
