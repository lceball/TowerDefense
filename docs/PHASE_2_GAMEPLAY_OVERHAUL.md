# Phase 2 – Advanced Gameplay Variety, Multiple Enemy Routes, Dynamic Events & Mission Objectives

> **Hinweis zur Hoth-Kampagne (26.12.2026):** Hoth besitzt inzwischen sechs Level. Die
> Beschreibungen der drei Originalrouten und der Originalwellen in diesem Dokument gelten
> für Level 1 (`echo_base`, Einzelroute `main`). Die sechs Level, ihre Routen, Bauflächen,
> Wellen, Bosse, Ereignisse und Ziele stehen in `docs/HOTH_PLANET_CAMPAIGN.md` und
> `docs/LEVEL_BALANCE.md`.

Stand: **26.12.2026** · Godot 4.8 · Projekt „Star Fight“ (Hoth / Echo Base)
Leitdokument für die vier Phase-2-Systeme: **drei Angriffsrouten**, **dynamische
Schlachtenereignisse**, **taktisches Vorbereitungsfenster** und **optionale
Missionsziele**. Alle vier Systeme sind vollständig implementiert, datengetrieben
und in die bestehenden Systeme (PathFollow3D, NodePool, WaveManager, Economy,
Skill Trees, Synergien, CampaignProgress, HUD, Audio) integriert. Keine neuen
Planeten, Level, Gegnertypen, Einheiten oder Credit-Upgrades.

Teststand nach der Runde: **47 Testdateien (Suiten), 465/465 Tests grün** (Headless, Exit 0,
0 `SCRIPT ERROR`), Fenster-QA bei **1920×1080** mit 11 geprüften Screenshots in
`docs/screenshots/phase2_gameplay_1920x1080/`. Kein Git-Commit.

## Dateiübersicht

| Datei | Rolle |
|---|---|
| `scripts/core/route_data.gd` (neu) | Routen-Stammdaten (`main`, `north`, `south`), Farben, Bedrohungsstufen, deterministische Gruppenzuordnung (`route`/`routes`), Wellen- und Gruppenverteilung |
| `scripts/core/dynamic_event_manager.gd` (neu) | Zentraler Event-Manager: Definitionen (`DEFS`), Phasen `idle → warning → active → idle`, Fairness-Regeln, Seed, Signale, `force_trigger`/`reset`/`set_seed` |
| `scripts/core/mission_objectives.gd` (neu) | Datengetriebene Missionsziele (`DEFS`), ereignisbasierte Zustände/Fortschritt, einmalige Belohnungen, Wertung, Medaillen |
| `scripts/world/route_visuals.gd` (neu) | Routenmarkierungen (Farbcodierung, Pfosten, Schilder, Pfeile), Straßenbelag je Stil; Bedrohungsindikatoren (`ThreatIndicators`: gestrichelte `ThreatEdges` + Doppel-`ThreatChevrons`, 27.12.2026 statt der früheren `AlertRing*`-Kreise) |
| `scripts/world/event_visuals.gd` (neu) | Versorgungsschiff (Anflug, Schweben, Beam, Abflug, Pool/Idle), Eisflächen-Visual (Ring, Kristalle, Schollen) |
| `scripts/core/wave_manager.gd` | Routen je Spawn-Eintrag (`_last_spawn_route`, `get_last_spawn_route()`), `queue_reinforcements(route, entries)`, `route_counts_for_wave()` |
| `scripts/entities/enemy.gd` | `route_id`/`get_route_id()`, `deactivate()` (setzt `route_id` zurück), Wiederverwendung über Pool ohne falsche Pfadreferenz |
| `scripts/core/node_pool.gd` | `acquire_in(parent)` – Gegner werden direktes Kind ihrer Route (`Path3D`) |
| `scripts/entities/tower.gd` | `event_range_mult`, `set_event_range_mult()`, `get_event_range_mult()` für Sturm-Reichweite (wirkt auf `attack_range`) |
| `scripts/core/game_data.gd` | Wellen-Spawn-Gruppen mit `route`/`routes`; Zahlen, Zeiten und Gegnertypen unverändert (268 Gegner) |
| `scripts/world/hoth_world.gd` | Drei Path3D-Routen (`Route_Main`, `Route_North`, `Route_South`), gemeinsamer Endabschnitt vor dem Hangartor, Markierungen |
| `scripts/world/hoth_weather.gd`, `hoth_environment.gd` | Sturmmodus (Schneefall, Wind, Licht, Sicht), Eisflächen-/Routen-Visual-Anbindung |
| `scripts/game/game.gd` | Integration aller vier Systeme, Prep-Zustand, Autostart, Wellenvorschau, Einsatzlage, Event-Effekte, Ziel-Signale, End-Overlay-Daten |
| `scripts/ui/hud.gd`, `scripts/ui/ui_style.gd` | Einsatzlage-Panel, Vorbereitungsfenster, Event-Banner, Routenvorschau, Phasen-Badge (`phase_badge_box`), Toast-Position, End-Overlay-Chips + Zielraster |
| `scripts/settings.gd`, `scripts/ui/settings_panel.gd` | Option `gameplay.prep_time` (5/10/15/20 s, Standard 10 s) |
| `scripts/core/campaign_progress.gd` | Speicherung je Level: `objectives`, `medals`, `rating`, `rating_score` (Bestwerte, alte Spielstände kompatibel) |
| Neue Tests | `tests/test_routes_system.gd`, `tests/test_dynamic_events.gd`, `tests/test_mission_objectives.gd`, `tests/test_prep_window.gd`, `tests/test_phase2_integration.gd` |

---

## 1. Mehrere Angriffswege

### 1.1 Routenstruktur

Drei Path3D-Routen durchqueren die bestehende Hoth-Karte und treffen sich auf dem
gemeinsamen Endabschnitt vor dem Hangartor. Die bestehende PathFollow3D-Architektur
bleibt erhalten: Jeder Gegner ist ein `Enemy` (`PathFollow3D`), direktes Kind seiner
Route, und wird ausschließlich über den bestehenden `NodePool` erzeugt und
freigegeben.

| Route | Name | Charakter | Farbe (HUD/Markierung) | Bevorzugte Gegner |
|---|---|---|---|---|
| `main` | Hauptweg | Bisherige Straße; direkter Weg, schwere Gegner | Orange `#ffb057` | AT-AT, AT-ST, Techniker, Schildträger |
| `north` | Nordrinne | Längerer, kurviger Nordweg; schnelle Späher | Hellblau `#6bccff` | Späher, Techniker |
| `south` | Südschneise | Weiter Außenbogen südlich; gemischte Gruppen | Violett `#bd94ff` | Sturmtruppler, Späher, Schildträger |

- Alle Routen haben `speed_mult = 1.0` (keine künstliche Tempoveränderung); die
  längeren Nord-/Südwege verzögern Gegner natürlich durch die Geometrie.
- Bauflächen und Platzierungsregeln bleiben unverändert (die Routen führen nicht
  durch bestehende Bauflächen; `PlacementRules` unverändert).
- Jeder Gegner erhält beim Spawn genau eine Route (`enemy.route_id`, Pfadparent);
  beim Tod/Durchbruch ruft `Game` vor der Pool-Freigabe `enemy.deactivate()` auf,
  das `route_id` leert. Beim erneuten `acquire_in(route_path)` wird der neue Pfad
  gesetzt – keine falschen Pfadreferenzen nach Pool-Wiederverwendung.
- Es werden keine PathFollow3D-/Node-Instanzen pro Frame erzeugt oder umgehängt.

### 1.2 Datengetriebene Gegnerzuordnung

Jede Spawn-Gruppe in `GameData.WAVES` hat entweder `"route": "<id>"` (feste Route)
oder `"routes": ["main", "south", ...]` (deterministisch reihum: Index `i` →
`routes[i % routes.size()]`, siehe `RouteData.route_for_group`). Die Zuordnung ist
vorhersehbar und nicht zufällig. `RouteData.ENEMY_PREFERENCE` dokumentiert die
Präferenz je Gegnertyp (Späher → Nordrinne, schwere Gegner/Techniker → Hauptweg,
Schildträger unterstützen Gruppen auf mehreren Wegen). Techniker bleiben auf dem
Hauptweg bei ihren mechanischen Einheiten (AT-ST/AT-AT).

Gegnerzahlen, Spawn-Zeiten und Gegnertypen der zehn Originalwellen sind unverändert
(268 Gegner gesamt, Welle 10 mit AT-AT-Boss). Wellen-Zuordnung:

| Welle | Label | Hauptweg | Nordrinne | Südschneise | Gesamt | Zuordnung der Gruppen |
|---|---|---|---|---|---|---|
| 1 | Aufklärung | 10 | 0 | 0 | 10 | Sturmtruppler fest `main` |
| 2 | Vorstoß | 6 | 4 | 6 | 16 | Sturmtruppler `[main, south]` (6/6), Späher fest `north` (4) |
| 3 | Scout-Fahrzeuge | 6 | 6 | 5 | 17 | Sturmtruppler `[main, south]` (5/5), Späher `north` (6), AT-ST `main` (1) |
| 4 | Sturmangriff | 9 | 6 | 6 | 21 | Sturmtruppler (6/6), Späher `north` (5), Schildträger `[main, north]` (1/1), AT-ST `main` (2) |
| 5 | Läuferangriff | 11 | 6 | 6 | 23 | Sturmtruppler (6/6), Späher `north` (5), Schildträger `[main, north, south]` (1/1/0), Techniker `main` (1), AT-ST `main` (3) |
| 6 | Zermürbung | 13 | 7 | 8 | 28 | Sturmtruppler (7/7), Späher `north` (6), Schildträger `[main, north, south]` (1/1/1), Techniker `main` (2), AT-ST `main` (3) |
| 7 | Schwere Kolonne | 16 | 7 | 9 | 32 | Sturmtruppler (8/8), Späher `north` (6), Schildträger `[main, north, south]` (2/1/1), Techniker `main` (2), AT-ST `main` (4) |
| 8 | Blitzvorstoß | 19 | 11 | 10 | 40 | Sturmtruppler (9/9), Späher `north` (10), Schildträger `[main, north, south]` (2/1/1), Techniker `main` (3), AT-ST `main` (5) |
| 9 | Letzte Welle vor dem Boss | 23 | 12 | 12 | 47 | Sturmtruppler (11/11), Späher `north` (10), Schildträger `[main, north, south]` (2/2/1), Techniker `main` (4), AT-ST `main` (6) |
| 10 | AT-AT | 18 | 7 | 9 | 34 | AT-AT `main` (1), Sturmtruppler (9/9), Späher `north` (6), Schildträger `[main, north]` (1/1), Techniker `main` (3), AT-ST `main` (4) |
| **Summe** | | **131** | **60** | **65** | **268** | |

Hinweis: Schildträger mit `routes`listen werden reihum verteilt, deshalb kann eine
Route mit 0 Anteil vorkommen (z. B. Welle 5 Südschneise). Ab Welle 2 greifen
mehrere Routen gleichzeitig an; Welle 6–9 verteilen Sturmtruppler, Späher,
Schildträger, Techniker und AT-ST gleichzeitig auf alle drei Wege (Techniker/AT-ST
bleiben am Hauptweg).

### 1.3 Gefährdungsanzeige und Wellenvorschau

- **Auf der Karte:** `RouteVisuals` markiert die drei Wege dauerhaft mit ihrer
  Routenfarbe (Pfosten, Pfeilmarkierungen, Schilder an den Zugängen). Bei aktiver
  bzw. kommender Welle zeigt `RouteVisuals` straßenintegrierte Bedrohungsindikatoren:
  gestrichelte Leuchtkanten an beiden Fahrbahnrändern (`ThreatEdges`, Abstand
  `half + 0,10`) und pulsierende Doppel-Chevrons in Fahrtrichtung (`ThreatChevrons`,
  zeitversetzt je Route); Farbe/Deckkraft folgen der Bedrohungsstufe. Die Indikatorzahl
  entspricht weiter der Gegnerzahl der Welle je Route (`get_alert_count`,
  Aufbau in `Game._refresh_route_display`). Die früheren flachen `AlertRing*`-Scheiben
  gibt es nicht mehr (Nachtrag 27.12.2026, siehe `PLANET_ROTATION_AND_MISSION_ROUTES.md`).
- **Einsatzlage-Panel (links oben):** listet alle drei Routen mit Farbpunkt,
  Name, Gegnerzahl und Bedrohungsstufe: `hoch` ab 13, `mittel` ab 6, `gering` ab 1,
  `frei` bei 0 (`RouteData.THREAT_LEVELS`). Zusätzlich: Primärziel, Missionziele,
  Ereigniszeile.
- **Wellensteuerung (rechts oben):** `Routen: …` in Klartext + BBCode-Farben für
  die nächste/aktuelle Welle (`HUD.set_wave_preview`, `Game._routes_plain/_routes_bbcode`).
- **Vorbereitungsfenster:** zeigt die Routenverteilung der nächsten Welle farbig
  und die Besonderheiten der Welle.
- **Prepare-Zeitpunkt:** Die Routenanzeige wird ereignisgesteuert aktualisiert
  (Wellenstart, Wellenende, Prep-Start, Ereignis, Zieländerung) – nicht pro Frame.

---

## 2. Dynamische Ereignisse

### 2.1 DynamicEventManager

`DynamicEventManager` (Node, Kind von `Game`, Signale an `Game` angebunden) verwaltet
alle Ereignisse zentral und datengetrieben. Neues Ereignis = Eintrag in `DEFS`
(Werte + Payload) + Effekt-Handler in `Game` (`_on_event_warned/started/finished`,
`_on_event_reinforcements`, `_on_event_supply_arrival`, `_clear_dynamic_event_state`).

Zustandsmaschine: `idle → warning (Vorwarnung) → active (Wirkung) → idle`.
`get_current_info()` liefert `{id, name, desc, phase, time_left, route, …}`;
`get_def(id)`, `get_phase()`, `is_busy()`, `active_event_count()`,
`get_used_count(id)`, `force_trigger(id)`, `reset()`, `set_seed(seed)`.

Signale: `event_warned(id, def, payload)`, `event_started(id, def, payload)`,
`event_finished(id, def)`, `reinforcements_requested(route, entries)`,
`supply_arrival(credits)`.

Fairness-Regeln (Tests in `test_dynamic_events.gd`):

- **Höchstens ein aktives Ereignis** gleichzeitig (auch keine zweite Vorwarnung
  während Vorwarnung/Wirkung).
- **Kontrollierte Zufälligkeit:** Seed `20261226` je Schlacht, gewichtete Auswahl
  (`weight`), kein Ereignis direkt zweimal hintereinander, kein Versuch außerhalb
  laufender Wellen (Vorbereitung/Pause: Versuche ruhen; Vorwarnung pausiert außerhalb
  laufender Wellen). Bei Boss-Welle/-Anwesenheit/Sperre wird eine laufende Vorwarnung
  abgebrochen und die Nutzung erstattet.
- **Mindestabstände:** Versuchsintervall `ATTEMPT_MIN = 14 s` bis `ATTEMPT_MAX = 24 s`
  (Spielzeit in laufenden Wellen), zusätzlich `MIN_GAP_AFTER_EVENT = 12 s` nach
  Ereignisende, Abklingzeit je Ereignis (`cooldown`).
- **Wellenabhängige Freigabe:** `min_wave` je Ereignis; **keine Ereignisse in der
  Boss-Welle 10**, solange ein Boss auf dem Feld ist oder eine Bossphasen-Sperre
  läuft (`BOSS_PHASE_LOCK = 8 s` nach gemeldetem Bossphasenwechsel).
- **Begrenzte Nutzungen:** `max_per_battle = 2` je Ereignis (max. 8 Ereignisse je
  Partie), kein endloses Wiederholen.
- **Vorwarnung:** Jedes nachteilige Ereignis wird mit Namen, Beschreibung, Banner,
  Toast und Sound angekündigt; Versorgungsschiff ebenfalls (Ankündigung).
- **Neustart:** `start_new_game()` setzt Manager (`reset`), laufende Effekte,
  Visuals, Tower-Reichweitenfaktor, Eiszone und Banner zurück.

### 2.2 Implementierte Ereignisse

| ID | Name | Art | Vorwarnung | Wirkdauer | Abklingzeit | ab Welle | max./Partie | Gewicht | Wirkung |
|---|---|---|---|---|---|---|---|---|---|
| `blizzard` | Schwerer Schneesturm | nachteilig | 4,0 s | 18,0 s | 45 s | 2 | 2 | 3,0 | Sichtbarer Sturm (Schneefall, Wind, Licht, Sicht); Reichweite aller Einheiten (auch während des Sturms neu platzierter) × 0,8 (−20 %) |
| `supply_drop` | Versorgungsschiff | vorteilhaft | 3,0 s | 6,0 s | 55 s | 2 | 2 | 3,0 | Versorgungsschiff fliegt ein (Anflug 1,5 s, Schweben, Abflug 1,2 s), Beam auf Landepad `(-3.5, 0, 0)`, **+75 Credits** einmalig bei 45 % der Wirkdauer (2,7 s) |
| `ice_instability` | Instabile Eisfläche | nachteilig | 3,5 s | 10,0 s | 40 s | 3 | 2 | 3,0 | Festes Eisvisual (Ring + Kristalle) auf einer der Zonen je Level reihum (Radius 3,2; Level 1 seit 27.12.2026: Vorfeld · Mittelkurve `(-0,5, -7,2)`, Vorfeld · Südschleife `(7,6, 6,0)`; Level 5 u. a. Hauptpass · Windecke `(-7,7, -1,0)`; Level 6 u. a. Südlicher Zugang · Schneebecken `(-0,8, 8,8)`; übrige Zonen unverändert, siehe `HothLevels`); Gegner in der Zone −35 % Tempo (Faktor 0,65), 4-Hz-Tick, Slow 0,60 s; keine dauerhaften Hindernisse, Pfade unverändert |
| `enemy_reinforcement` | Feindliche Verstärkung | nachteilig | 5,0 s | 0 s (sofortige Welle) | 60 s | 4 | 2 | 2,0 | Über die **Nordrinne**: 5 Sturmtruppler (Intervall 0,6 s, ab 0 s) + 2 Späher (Intervall 0,8 s, ab 1,8 s) über die normale Spawn-Queue (`WaveManager.queue_reinforcements`) – keine Sondergegner außerhalb von Pool/Queue |

Ereignisdetails:

- **Schwerer Schneesturm:** `HothWeather`/`HothEnvironment` schalten in den
  Sturmmodus (verstärkter Schneefall, Windpartikel, angepasste Beleuchtung/Sicht,
  Umgebungsgeräusche). `Tower.event_range_mult` = 0,8 reduziert `attack_range`
  (und den Reichweitenring) für alle Einheiten; nach Ende exakt auf 1,0 zurück.
  Banner: „Schwerer Schneesturm · Sicht und Reichweite aller Einheiten −20 %“.
- **Versorgungsschiff:** `EventVisuals` bewegt das gepoolte Schiff von
  `SUPPLY_APPROACH (-25, 13, 16)` zum Pad `(-3.5, 0, 0)` auf 2,7 m Höhe, hält es
  mit Schwebe-Bob und Lichtstrahl, dann Abflug. Die Credits werden genau einmal
  über `supply_arrival` gutgeschrieben (auch bei Pause/Tempo korrekt, da an die
  Ereigniszeit gekoppelt). Nach Ablauf Zustand `out` → `idle` mit Pool-Freigabe.
- **Instabile Eisfläche:** Die drei Zonen sind feste, gut sichtbare Stellen auf
  den drei Routen (Index startet bei 0 = Hauptweg, dann reihum). Der 4-Hz-Tick
  prüft nur aktive Gegner gegen die feste Zone (kein vollständiger Gegnerdurchlauf
  pro Frame). Schaden an Gegnern/Pfaden: keiner.
- **Feindliche Verstärkung:** Vorwarnung 5 s (Banner „Warnung: Feindliche
  Verstärkung“, Toast mit Restzeit). Bei Aktivierung reiht `Game` die 7 Gegner über
  `queue_reinforcements("north", entries)` in die bestehende Spawn-Queue ein
  (`Welle 4+`: +7 Gegner, nur Nordrinne) und zeigt Toast „Feindliche Verstärkung:
  7 Gegner über die Nordrinne!“ + Sound. Sie laufen durch dieselben Spawn-,
  Pool-, PathFollow3D-, Tod-/Durchbruch- und Zielpfade wie reguläre Gegner.

### 2.3 Anzeige und Audio

- **Event-Banner** (oben mittig, y = 84 logisch): Icon, Titel, Beschreibung,
  Status `Warnung · x.x s` bzw. `Aktiv · x.x s`; Farben nachteilig rot, vorteilhaft
  grün; nach Ende ausgeblendet.
- **Einsatzlage:** Ereigniszeile „Kein aktives Ereignis.“ / „Warnung: … in x.x s“ /
  „<Name> aktiv (x.x s)“ / „Versorgungsschiff · noch x.x s“. Banner-Status und
  Einsatzlage werden gemeinsam im 0,1-s-Raster aktualisiert (nur bei Textänderung,
  kein Per-Frame-Label-Schreiben).
- **Toasts:** Ankündigung, Start, Verstärkung, Versorgung und Ende als kurze
  Meldungen; während des Vorbereitungsfensters unterhalb des Panels (y = 470), damit
  nichts überlappt.
- **Audio:** `event_autostart` (Vorwarnung), `event_wave_start` (Sturmstart/
  Verstärkung), `ui_confirm` (Versorgungsschiff), `amb_ice_creak` (Eisfläche, 3D an
  der Zone), `ui_credits_gain` (Versorgungsgutschrift).

---

## 3. Taktisches Vorbereitungsfenster

### 3.1 Ablauf

Nach Abschluss der Wellen 1–9 (Welle 10 endet mit dem Endbildschirm, kein Prep):

1. Welle wird als abgeschlossen markiert, Abschlussbonus gebucht, Zusammenfassung
   erstellt (`wave`, `label`, `credits`, `lives`, `max_lives`, `kills` = alle
   besiegten Gegner inkl. Durchbrüche).
2. Vorbereitungsfenster öffnet sich oben mittig (`PREP_WINDOW_WIDTH = 436`,
   `PREP_WINDOW_TOP = 74`); die Spielwelt bleibt sichtbar, kein Vollbildmenü.
3. Countdown läuft (Autostart) oder wartet auf manuellen Start; während der
   Vorbereitung sind alle Gegnerwellen-Effekte gestoppt, dynamische Ereignisse ruhen.
4. Spellzeit ist pausierbar (`P`, `Esc`), Tempo-Umschalter sind wirkungslos auf den
   Prep-Countdown (er läuft mit realer Delta-Zeit, nicht `Engine.time_scale`-abhängig
   doppelt); `Engine.time_scale` wird für Pause/Tempo korrekt berücksichtigt.
5. Manueller Start (Knopf „Welle N starten“, Leertaste oder `Game.start_wave()` bricht
   den Countdown sofort ab; Autostart startet nach Ablauf automatisch, sofern aktiv.
   Nach dem Start ist das Fenster zu, ein zweiter Start im selben Prep ist unmöglich
   (`start_wave()` prüft `is_wave_active()`/Prep-Zustand; Tests: keine Doppelstarts).

### 3.2 Inhalte

- Titel „Welle N: <Label> abgeschlossen“, Zusammenfassung „Abschlussbonus +X Credits ·
  Basis L / 20 Leben · Besiegte Gegner gesamt K“.
- „Nächste Welle N+1: <Label>“ mit Gegnerliste (`enemies_text`), Boss-/Elitezeile
  (`boss_text`, z. B. „Boss: AT-AT (4 Phasen, Schild in Phase 2) · Elite: AT-ST-Trupp“),
  Routenverteilung farbig (`routes_bbcode`), Besonderheiten (`specials_text`, z. B.
  Späher-Ausweichen, Schildträger-Tricks, Techniker-Reparatur, AT-ST/AT-AT-Panzerung).
- Startknopf (primäre Aktion, grün), Countdown-Anzeige „Start in x.x s“ bei
  Autostart bzw. „Manuell starten“; Hinweiszeile.
- Während der Vorbereitung voll nutzbar: Einheiten auswählen/platzieren/verkaufen,
  Skill Trees öffnen und Skillpunkte vergeben, Synergien und aktive Fähigkeiten
  prüfen, Routenverteilung ansehen. **Kein neues Kauf-Upgrade-System** – der Skill
  Tree bleibt das einzige Upgrade-System.

### 3.3 Dauer und Einstellung

- Neue Option `gameplay.prep_time` (Tab Gameplay): **5 / 10 / 15 / 20 s**, Standard
  **10 s** (`GameSettings.PREP_TIME_DEFAULT = 10`, `PREP_TIME_OPTIONS`). Beschriftung
  im Einstellungsdialog: „Vorbereitungszeit zwischen Wellen“.
- Vor Welle 1 bleibt es beim bisherigen kurzen Autostart von 2,5 s (kein Prep-Fenster
  vor der ersten Welle). Nach Wellenende gilt `prep_duration()` = Option (Standard 10 s).
- `Game.prep_duration()`, `is_prep_active()`, `get_prep_time_left()`;
  `HUD.get_prep_*`, `is_prep_window_visible()`, `get_prep_start_button()`,
  `get_autostart_button()`.
- Autostart bleibt jederzeit über HUD-Knopf/A umschaltbar; Standard in neuer Partie
  wie bisher `false` (`gameplay.auto_start_new` unverändert).

---

## 4. Optionale Missionsziele

### 4.1 System

`MissionObjectives` ist ein eigenes, datengetriebenes System mit sieben optionalen
Zielen (`DEFS`), die ausschließlich auf echten Gameplay-Signalen/Fortschritts-
ereignissen basieren (kein Per-Frame-Auswerten): Gegnerbesiegungen, Basisdurchbrüche,
Bossbesiegung/-erscheinen, Fähigkeitseinsatz, Synergieaktivierung, Einheitenlevel,
Wellenende/Sieg. Zustände: `pending`, `completed`, `failed`; jede Zustandsänderung
löst `changed` aus, Abschluss `objective_completed(id, def, credits)`, Fehlschlag
`objective_failed(id, def)`.

Das **primäre Ziel** bleibt unverändert: alle 10 Wellen überleben und den AT-AT-Boss
besiegen. Optionale Ziele blockieren den Sieg nie; man kann jederzeit gewinnen,
auch mit 0/7 Zielen. In der Einsatzlage werden primäres Ziel, alle optionalen Ziele
mit Fortschritt („0 / 16 Leben“, „4 / 12 schwere Gegner“ …), Haken `✓` (erfüllt),
Kreis `○` (offen) und Kreuz `✗` (verfehlt) angezeigt; Zähler „x / 7“.

### 4.2 Alle Missionsziele

| ID | Name | Bedingung | Zielwert | Belohnung | Zeitpunkt | Verfehlt wenn |
|---|---|---|---|---|---|---|
| `base_defender` | Basisverteidiger | Mission mit mindestens 80 % Basisleben abschließen | ≥ 16 von 20 Leben | Medaille | Sieg (Abschluss) | Sieg mit < 16 Leben |
| `efficient_defense` | Effiziente Verteidigung | Sieg mit höchstens 2 Basisdurchbrüchen | ≤ 2 Durchbrüche | Medaille | Sieg (Abschluss) | 3. Durchbruch |
| `tactical_specialist` | Taktischer Spezialist | 3 verschiedene aktive Spezialfähigkeiten erfolgreich einsetzen (Ahsoka, Anakin, 501st, 212th) | 3 verschiedene | **+60 Credits** + Medaille | während der Partie | – (bleibt offen, wenn nicht erreicht) |
| `heavy_threat` | Schwere Bedrohung | 12 schwere Gegner (AT-ST oder AT-AT) besiegen | 12 | **+50 Credits** + Medaille | während der Partie | – |
| `elite_hunter` | Elitejäger | AT-AT innerhalb von 80 s nach seinem Erscheinen besiegen | ≤ 80 s | Medaille | Boss-Tod / Abschluss | Boss lebt nach 80 s (bei Abschluss ohne rechtzeitigen Kill) |
| `synergy_expert` | Synergieexperte | 3 verschiedene Einheiten-Synergien während einer Partie aktivieren | 3 verschiedene | **+50 Credits** + Medaille | während der Partie | – |
| `unit_master` | Einheitenmeister | Mindestens eine platzierte Einheit auf Skill-Tree-Stufe 5 bringen | Level ≥ 5 | **+40 Credits** + Medaille | während der Partie | – |

- **Belohnungen:** insgesamt **200 Credits** (60 + 50 + 50 + 40) und **7 Medaillen**
  (eine je Ziel). Credits werden genau einmal je Ziel und Partie gutgeschrieben
  (`credits_rewarded_total()`); keine neue Währung, keine Skillpunkte, kein
  Skill-Tree-Fortschritt aus Zielen. Die Credits sind bewusst moderat (weniger als
  zwei Einheiten der Mittelklasse) und entwerten die Wirtschaft nicht; die Ziele
  sind optional.
- **Wertung:** `S` ab 6 erfüllten Zielen, `A` bei 5, `B` bei 3–4, `C` bei 0–2
  (`RATING_THRESHOLDS`, `get_rating()`); Medaillen = Anzahl erfüllter Ziele.
- **End-Overlay:** Chips „Ziele x / 7“, „Wertung S/A/B/C“, „Medaillen n“ zusätzlich
  zu Wellen, Leben, Credits, Abschüssen; darunter das Zielraster mit allen sieben
  Zielen (✓ erfüllt / ✗ verfehlt) und Titel „Missionsziele“.

### 4.3 Speicherung

`CampaignProgress` bleibt im bestehenden Format/Speicherort (`EB_PROGRESS_PATH` bzw.
`user://progress.json`); neue Schlüssel liegen ausschließlich im bestehenden
Level-Eintrag (`hoth/echo_base`):

- `objectives`: `{ziel_id: true}` der erreichten Ziele (nur bekannte IDs, gesammelt
  über Partien; `completed_objectives(planet, level)`),
- `medals`: beste Medaillenzahl (`best_medals`),
- `rating`, `rating_score`: beste Abschlusswertung (`best_rating`; nur ein höherer
  Wert ersetzt den alten, `RATING_THRESHOLDS.rank` als Vergleichswert).

Alte Spielstände ohne diese Felder bleiben lesbar; kaputte Zusatzfelder werden
ignoriert; abgeschlossene Level bleiben erhalten. Seit dem Speichersystem (28.12.2026)
ergänzt `CampaignProgress` je Level `medal_tier`, `best_time_seconds` sowie
`successes`/`failures`; die Ziele werden zusätzlich als Snapshot im sicheren
Wellen-Checkpoint gesichert. Laufende Wellen werden weiterhin nicht gespeichert
(Details `docs/CAMPAIGN_SAVE_SYSTEM.md`).

---

## 5. Zusammenspiel der Systeme

- **Vorbereitung → nächste Welle:** Das Prep-Fenster zeigt Gegner, Elite/Boss,
  Besonderheiten und die farbige Routenverteilung der nächsten Welle; die
  Wellensteuerung und die Einsatzlage zeigen dieselbe Verteilung. Der Spieler kann
  währenddessen Türme umstellen, verkaufen, Skillpunkte verteilen (Einheitenmeister)
  und Synergien herstellen (Synergieexperte).
- **Welle → Ereignisse:** Während der Welle können Sturm (Reichweitenmalus),
  Eisfläche (Slow auf einer Route), Versorgung (Credits) oder Verstärkung (Nordrinne)
  eintreten. Die Einsatzlage zeigt Routenbelastung und Ereignisstatus; das Banner
  nennt Wirkung und Restzeit. Ereignisse nutzen dieselben Gegner-/Pool-/Wellenpfade
  und dieselbe Wirtschaft (nur Credits, keine neue Währung).
- **Ziele ↔ Fähigkeiten/Synergien/Skill Trees:** Taktischer Spezialist, Schwere
  Bedrohung, Synergieexperte und Einheitenmeister werden direkt durch bestehende
  Gameplay-Ereignisse (`ability_used`, `synergy_activated`, `enemy_killed`,
  `unit_level`) gespeist; Basisverteidiger, Effiziente Verteidigung und Elitejäger
  hängen vom Wellen-/Bossverlauf ab und werden beim Sieg/Niederlage finalisiert.
- **Abschluss:** Der Endbildschirm fasst Wellen, Leben, Credits, Abschüsse sowie
  Ziele, Wertung und Medaillen zusammen und speichert die Bestwerte in
  `CampaignProgress`.

## 6. Balance-Tabelle (neue und geänderte Werte)

### 6.1 Gegner und Routen

| Wert | Wert | Anmerkung |
|---|---|---|
| Gegner gesamt (10 Wellen) | 268 (unverändert) | Keine Erhöhung der Gegnerzahl durch die Routen |
| Wellen-Zusammensetzung | unverändert | Typen, Anzahlen, Intervalle, Delays wie Phase 1 |
| Gegner-LP/Panzerung/Schaden | unverändert | Keine Stat-Änderungen |
| Routen-Geschwindigkeitsfaktor | 1,0 / 1,0 / 1,0 | Nord-/Südweg länger, keine Tempoboni |
| Routenverteilung gesamt | Hauptweg 131 · Nordrinne 60 · Südschneise 65 | 49 % / 22 % / 24 % aller Gegner |
| Verstärkung (Ereignis) | +7 Gegner je Auslösung (5 Sturmtruppler, 2 Späher), max. 2 × | Nur Nordrinne, Welle 4+ |
| Boss (AT-AT, Welle 10) | unverändert | 4 Phasen, Schild in Phase 2; keine Events in Welle 10 |

### 6.2 Dynamische Ereignisse

| Ereignis | Vorwarnung | Dauer | Abklingzeit | Versuche | ab Welle | max. | Gewicht | Stärke |
|---|---|---|---|---|---|---|---|---|
| Schwerer Schneesturm | 4,0 s | 18,0 s | 45 s | 14–24 s + 12 s Mindestabstand | 2 | 2 | 3,0 | Reichweite × 0,8 (−20 %) |
| Versorgungsschiff | 3,0 s | 6,0 s | 55 s | dito | 2 | 2 | 3,0 | +75 Credits einmalig (bei 2,7 s) |
| Instabile Eisfläche | 3,5 s | 10,0 s | 40 s | dito | 3 | 2 | 3,0 | Slow-Faktor 0,65 (−35 %), 4 Hz, Radius 3,2 |
| Feindliche Verstärkung | 5,0 s | 0 s | 60 s | dito | 4 | 2 | 2,0 | 5 Sturmtruppler + 2 Späher (Nordrinne) |

- Maximal 1 aktives Ereignis, max. 8 Ereignisse je Partie, Boss-Sperre 8 s nach
  Phasenwechsel, keine Versuche in Vorbereitung/Pause/Boss-Welle, Seed 20261226.
- Mögliche Zusatzgegner durch Verstärkung: max. 14 je Partie (2 × 7), nur ab Welle 4.
- Mögliche Zusatzcredits durch Versorgung: max. 150 je Partie (2 × 75).

### 6.3 Vorbereitung, Ziele und Wirtschaft

| Wert | Wert |
|---|---|
| Vorbereitungszeit (Standard) | 10 s (Optionen 5 / 10 / 15 / 20 s) |
| Autostart vor Welle 1 | 2,5 s (unverändert) |
| Prep nach Wellen | 1–9 (nach Welle 10 nur Endbildschirm) |
| Startguthaben / Basisleben | 200 Credits / 20 Leben (unverändert) |
| Einheitenkosten / Verkauf | 60 / 110 / 120 / 130 Credits, 60 % Erstattung (unverändert) |
| Skill-Tree-Reset | 40 Credits (unverändert) |
| Zielbelohnungen (Credits) | Taktischer Spezialist +60, Schwere Bedrohung +50, Synergieexperte +50, Einheitenmeister +40 = **200 Credits** max. |
| Medaillen | 7 (eine je Ziel) |
| Wertung | S ≥ 6, A = 5, B = 3–4, C = 0–2 erfüllte Ziele |
| Schwere Bedrohung | 12 schwere Gegner (AT-ST/AT-AT); W3 hat 1, W10 4 AT-ST + 1 AT-AT |
| Elitejäger | Boss-Kill ≤ 80 s nach Erscheinen |
| Wirtschaftlich max. Zusatzcredits | 200 (Ziele) + 150 (Versorgung) = 350 über die ganze Partie, an Bedingungen geknüpft |

Optionalziele sind nie Siegbedingung; Skillpunkte/XP bleiben ausschließlich XP- und
Skill-Tree-gebunden. Die zehn Originalwellen und der Boss bleiben der Kern.

## 7. Performance und technische Qualität

- **Ereignisgesteuert statt pro Frame:** Routenanzeige, Einsatzlage, Ziele und
  Banner werden bei Zustandswechsel aktualisiert. Während eines aktiven Ereignisses
  werden Banner-Status und Ereigniszeile im 0,1-s-Raster nur bei Textänderung
  geschrieben. Kein vollständiger Gegnerdurchlauf pro Frame; die Eisfläche prüft
  4-mal pro Sekunde nur aktive Gegner gegen eine feste Zone (Radius 3,2).
- **Keine neuen Timer:** Der Prep-Countdown läuft im bestehenden `Game._process`
  (Pause/Tempo über `Engine.time_scale`-Logik), der Event-Manager wird aus dem
  bestehenden Update-Pfad gespeist; keine doppelten Timer oder Signale.
- **Pooling:** Gegner bleiben im bestehenden `NodePool`   (Route als Parent über
  `acquire_in`), keine neuen PathFollow3D-Instanzen pro Frame, `deactivate()`
  verhindert falsche Pfadreferenzen. Versorgungsschiff, Eiszone, Banner, Prep-Panel
  und Einsatzlage werden einmal gebaut und nur ein-/ausgeblendet.
- **Gezielter Testlauf:** `run_selected.gd`-Temp-Werkzeug für betroffene Suiten;
  der vollständige Lauf wurde erst nach allen Änderungen einmal ausgeführt.
- **Aufräumen:** `_clear_dynamic_event_state()` setzt Sturm, Eiszone, Versorgungsschiff
  und Tower-Reichweitenfaktor zurück; Ereignisende stellt den Ausgangszustand exakt
  wieder her.
- **Gemessene Logikkosten (Headless, Release-Konsole, 26.12.2026):**

| Messung | Ergebnis |
|---|---|
| `DynamicEventManager.advance` (900 s Spielzeit, 9000 Schritte, Welle 6) | 9,51 ms gesamt = **1,06 µs/Schritt** |
| `RouteData.wave_route_counts` für alle 10 Wellen | **0,31 ms** (nur bei Anzeigeaufbau) |
| `Game._update_dynamic_events` im Leerlauf mit 40 aktiven Gegnern | **16 µs/Aufruf** |
| dito mit aktivem Sturm und 4 Türmen | **43 µs/Aufruf** |
| dito mit aktiver Eisfläche und 40 Gegnern (4-Hz-Tick) | **48 µs/Aufruf** |
| Vollständiges Einsatzlage-Refresh (`_refresh_situation`, ereignisgesteuert) | **0,87 ms** (nur bei Ziel-/Wellen-/Ereigniswechsel) |

- Die Fenster-QA lief bei 1920×1080 ohne sichtbare Ruckler; eine neue GPU-Frame-
  Benchmark-Messung wurde in dieser Runde nicht erhoben (die Werte oben sind
  Logik-Messungen, keine Bildraten).

## 8. Tests

- **Neue Suiten (29 Tests):** `test_routes_system.gd` (6: Routenpfade/-daten,
  Zuordnung, Verteilung, Bedrohungsstufen, Pool-Wiederverwendung ohne falsche
  Pfadreferenz, Gegner erreichen Basis/Tod auf allen Routen), `test_dynamic_events.gd`
  (9: Definitionen, Vorwarnung/Dauer/Ende, keine Doppelauslösung, Fairnessgrenzen,
  Seed-Reproduzierbarkeit, Blizzard-/Versorgungs-/Eis-/Verstärkungsanbindung inkl.
  Banner-/Einsatzlage-Konsistenz, Boss-Welle/Boss-Sperre, Neustart-Reset),
  `test_mission_objectives.gd` (4: Fortschritt/Abschluss ohne Doppelabschluss,
  Einmalbelohnungen, Finalisierung/Niederlage/Sieg ohne Blockade, Speichern/Laden
  und Altspielstand-Kompatibilität), `test_prep_window.gd` (6: Öffnen/Inhalte,
  manueller Start genau einmal, Autostart-Countdown/Pause/Tempo/Abbruch,
  `prep_time`-Option, Platzieren/Verkaufen/Skill Tree während Prep, HUD-Freiraum
  für Toasts und langes Phasen-Badge), `test_phase2_integration.gd` (4: alle Systeme
  in einer Partie, Niederlage/Sieg ohne Blockade, Boss-Welle ohne Events/Prep,
  Neustart mitten in der Vorbereitung).
- **Bestehende Tests angepasst (nicht gelöscht/aufgeweicht):** Erwartungen an die
  neue Realität — Prep-/Autostart-Zeit nach Welle 1 = 10 s, einmalige Zielprämien
  (+50 Synergieexperte, +40 Einheitenmeister) in Ressourcenprüfungen, Blockierzahl
  5 statt 4 (Einsatzlage-Panel), Pool-Helfer über alle drei Routenpfade, `prep_time`
  in Einstellungs-Abdeckung.
- **Vollständiger Regressionstest:** **47 Suiten, 465 Tests, 465 bestanden, 0
  fehlgeschlagen**, Exit 0, keine `SCRIPT ERROR` (Headless, `EB_SETTINGS_PATH` und
  `EB_PROGRESS_PATH` in Temp).

## 9. Visuelle Qualitätskontrolle (1920×1080)

Alle Aufnahmen wurden im echten Spielfenster bei exakt **1920×1080** erzeugt
(`DisplayServer.window_get_size() == (1920, 1080)`, Bildgröße je 1920×1080) und
anschließend gesichtet. Ablage: `docs/screenshots/phase2_gameplay_1920x1080/`.

| Bild | Inhalt | Geprüft |
|---|---|---|
| `01_gesamtkarte_routen.png` | Gesamtkarte mit drei Routen (HUD ausgeblendet) | Drei Wege und Markierungen klar erkennbar, gemeinsamer Endabschnitt |
| `02_gegner_auf_routen.png` | Welle 8: Gegner auf allen drei Routen, HUD mit Einsatzlage & Routenvorschau | Routen 19/11/10, Gegner auf allen Wegen, keine Überlappung |
| `03_vorbereitung_welle2.png` | Vorbereitungsfenster nach Welle 1 mit Autostart-Countdown | Zusammenfassung, nächste Welle, Routen, Countdown, Toast darunter |
| `04_vorbereitung_bossvorschau.png` | Vorbereitung vor Welle 10 (Boss-/Elitevorschau) | Gegner, Bosszeile, Besonderheiten, Routen vollständig lesbar |
| `05_schneesturm.png` | Aktiver Schwerer Schneesturm | Sturm-Atmosphäre, Banner, Einsatzlage mit gleicher Restzeit (17,5 s) |
| `06_versorgungsschiff.png` | Versorgungsschiff über dem Landepad | Schiff, Beam, Banner, +75 Credits, Einsatzlage 3,0 s |
| `07_eisfeld.png` | Instabile Eisfläche auf dem Hauptweg | Ring/Kristalle, Gegner im Feld, Banner/Einsatzlage 9,6 s |
| `08_verstaerkung_warnung.png` | Vorwarnung Feindliche Verstärkung | Banner, Toast mit 5,0 s, Einsatzlage 2,6 s, Routen 9/6/6 |
| `09_verstaerkung_nordrinne.png` | Verstärkung auf der Nordrinne | Toast „7 Gegner über die Nordrinne!“, Gruppe auf dem Nordweg |
| `10_missionziele_fortschritt.png` | Einsatzlage mit 3/7 Zielen, 4 Türmen, Fortschritt 4/12 | Haken/Kreise, Fortschritt, Synergie-/Fähigkeitsstatus, keine Überlappung |
| `11_abschluss_belohnungen.png` | Endbildschirm mit Zielen, Wertung, Medaillen | Chips „Ziele 7/7“, „Wertung S“, „Medaillen 7“, Zielraster, Buttons sichtbar |

**Bei der Sichtung gefunden und behoben:**

1. **Phasen-Badge oben mittig** (Autostart-/Bereit-Text) war über hellem Schnee
   fast unsichtbar (4,5-%-Hintergrund) und lange Texte ragten in die rechte Spalte.
   Fix: dunkler Badge-Hintergrund (`UIStyle.phase_badge_box()`, 86 % Deckkraft,
   Holo-Rahmen), automatische Schriftverkleinerung (12 → min. 9 px) auf die Lücke
   zwischen Kommandozeile und rechter Spalte; vollständiger Text bleibt für Tests
   erhalten (Regressionstest in `test_prep_window.gd`).
2. **Toast überlappte das Vorbereitungsfenster:** Ein laufender Toast-Tween zog die
   Position nach dem Öffnen wieder auf den alten Wert, und bei der hohen
   Boss-Vorschau reichte y = 330 nicht. Fix: Prep-Toasts laufen bei y = 470
   (unter dem Panel), ein laufender Toast wird beim Öffnen mit neuer Position neu
   gestartet (Regressionstest in `test_prep_window.gd`).
3. **Veraltete Restzeit in der Einsatzlage:** Banner zeigte 17,5 s, die Einsatzlage
   noch 18,0 s (nur bei Phasenwechsel aktualisiert). Fix: Banner-Status und
   Einsatzlage werden gemeinsam im 0,1-s-Raster bei Textänderung aktualisiert
   (Regressionstest in `test_dynamic_events.gd`).

## 10. Bekannte Einschränkungen

- **Kein Spielstand für laufende Schlachten:** Gespeichert werden nur sichere
  Checkpoints zwischen zwei Wellen und das Schlachtende (Sieg/Niederlage samt Zielen,
  Medaillen, Rekorden und Freischaltungen); Gegner, Projektile und Effekte einer laufenden
  Welle werden nicht serialisiert. Bestwerte zeigt das End-Overlay und die Rekordzeile im
  Missionsdetail der Planetenauswahl (`docs/CAMPAIGN_SAVE_SYSTEM.md`).
- **Ereigniszeit-Anzeige in 0,1-s-Schritten:** Banner und Einsatzlage zeigen
  dieselbe Restzeit, aktualisiert im 0,1-s-Raster (keine Frame-genaue Anzeige).
- **Eisflächen-Zonen:** drei feste, reihum verwendete Zonen (eine je Route), keine
  freie Zufallsplatzierung; Radius 3,2 symmetrisch um den Zonenmittelpunkt.
- **Verstärkung:** immer über die Nordrinne und mit fester Gruppenzusammensetzung
  (5 Sturmtruppler, 2 Späher); kein Angriff über andere Routen.
- **Routen-Charakteristik:** Derzeit unterscheiden sich die Routen durch Geometrie,
  Länge und Zuordnung, nicht durch eigene Geschwindigkeitsmultiplikatoren (alle 1,0).
  Schildträger-Listen verteilen reihum, wodurch einzelne Wellen auf einer Route
  keinen Schildträger haben (z. B. Welle 5 Südschneise).
- **QA-Staging:** Die Screenshots 03/04 (Prep nach Welle 1/9), 05–09 (Ereignisse),
  10/11 (Fortschritt/Abschluss mit 7/7 und Wertung S) wurden über echte Spiel-APIs
  im laufenden Fenster aufgebaut (Wellenabschluss, `force_trigger`, Zielereignisse,
  Wellenstart), nicht durch stundenlanges freies Spielen; Anzeigen und Abläufe sind
  dabei echt, die Abschlusszeit „Boss in 1 s“ ist ein Artefakt dieses Aufbaus.
- **Performance:** Neubewertung nur als Headless-Logikmessung (Tabelle §7), keine
  neue GPU-Frame-Messung; die frühere Frame-Messung (9,23 ms/Frame) stammt aus der
  Skill-Tree-Runde.
- **Kein Git-Commit/Push:** Alle Änderungen liegen uncommittet im Arbeitsbaum.

