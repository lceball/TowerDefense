# Hoth-Planetenkampagne – sechs spielbare Level

Stand: 26.12.2026. Hoth ist der einzige spielbare Planet und besitzt sechs vollständig
spielbare Level (`echo_base`, `whiteout_canyon`, `frozen_lake`, `abandoned_iceworks`,
`shattered_ridge`, `glacier_fortress`). Alle Level nutzen dieselben globalen Systeme
(Game, WaveManager, EnemyManager, TowerPlacement, DynamicEventManager, MissionObjectives,
Skill Trees, Economy, HUD, CampaignScreen). Es gibt keine neuen Planeten, Einheiten,
Gegnertypen oder Upgrade-Systeme.

## 1. Architektur und Datenfluss

- **Einzige Level-Datenquelle:** `scripts/core/hoth_levels.gd` (`HothLevels`). Jedes Level
  ist ein Dictionary mit ID, Name, Beschreibung, Schwierigkeitsgrad, Thema/Style, Wegen,
  Wellen, Boss, Ereignissen, Missionszielen, Basissperre, Bau-Sperrflächen und Belohnungen.
- **Kampagnendaten:** `CampaignData.LEVELS` wird dynamisch aus `HothLevels.ORDER` gebaut
  (Levelkarten, Vorschau, Fortschritt, Freischaltung). Hoth bleibt der einzige Planet.
- **Themen und Umgebung:** `scripts/world/level_themes.gd` (`LevelThemes`) erzeugt pro Level
  eigene Low-Poly-Geometrie (Echo-Base-Außenposten, Canyonwände, Seeplatte mit Rissen und
  Stationen, Industrieanlagen, Gebirgsgrate, Gletscherfestung). `HothTerrain` variiert
  Höhenfeld/Relief über `terrain_seed` und `relief`; südlich bleibt ein Kamera-Korridor frei.
- **Routen und Straßen:** `scripts/core/route_data.gd` (`RouteData.apply_level(id)` setzt
  `ORDER`/`ROUTES`). Jedes Level definiert seine Wege als Waypoint-Listen; `HothWorld` baut
  daraus `Path3D`/`Curve3D`-Pfade. Jede Route besitzt zusätzlich einen Straßenstil
  (`road_style`), einen Starttyp (`start_kind`) und einen Endtyp (`end_kind`).
  `scripts/core/route_style_data.gd` (`RouteStyleData`) definiert 14 eigene Stile
  (Shader-Palette, Breite, Randlinien, Markierungen, Schneewälle; keine Pfosten/Laternen);
  `scripts/world/route_road_builder.gd` (`RouteRoadBuilder`) baut die Fahrbahn samt
  Anschlussstücken bis in die Portale; `scripts/world/route_terminals.gd` (`RouteTerminals`)
  baut 26 eigene Start-/Endbauwerke für Level 2–6 (Felsspalten, Eisspalten, Eisbogen,
  Uferstation, Sägezahnhalle, Rohrportal, Containerstapel, Felstor, Eishöhle, Stollenmundloch,
  Turmfestungstor, Gletschervault, Schützengraben; Enden u. a. Canyon-Bunker, Relaisstation,
  Habitatkapsel, Wetterhütte, Turbinenhalle, Laderampe, Lagerhaus, Bergredoute, Blockhaus,
  Reaktortor, Schleusen), jede mit eigener `landmark_family`. Starte sind geschlossene
  Tunnelhüllen (`_tunnel_shell`, Öffnung `half + 0,42` = 2,56 m, AT-AT-tauglich, ohne
  Leuchtkugeln am Mündungsrand), Enden rückseitig geschlossen (`_build_end_enclosure`).
  `RouteVisuals` ergänzt Straßenbelag und straßenintegrierte Bedrohungsindikatoren
  (`ThreatIndicators`: feine `ThreatEdges` + fünf flächige Doppel-`ThreatChevrons`); die
  früheren `AlertRing*`-Kreise, Laternen und `RouteEntryBeacon`/`RouteGoalBeacon` gibt es nicht
  mehr. Level 1 nutzt weiterhin die reparierte Gletscherhöhle (`CaveShellInner` +
  `CaveMountain`) und `HangarGate`. Die klassische Echo Base ist nur in Level 1 sichtbar;
  Level 2–6 nutzen `scripts/world/level_base_sites.gd` (`LevelBaseSites`) mit eigener
  Basisanlage an derselben Basisposition. `RouteData.reset()` stellt den Standardzustand
  wieder her.
- **Kurvenkorrektur:** `HothGeometry.round_polyline` verwendet den korrekten
  Mittelpunktabstand `r / cos(θ/2)` (vorher `r / sin(θ/2)`, was bei flachen Knicken weite
  Bögen erzeugte). Dadurch bleiben auch nicht-rechtwinklige Straßenkurven kompakt und die
  Routen eines Levels überlappen sich nicht.
- **Wellen:** `HothLevels` liefert zehn Wellen je Level; `WaveManager` verteilt Gruppen auf
  die Wege des Levels. Wellen 1–10 von Level 1 entsprechen in Anzahl, Typen, Intervall und
  Verzögerungen den Originalwellen (268 Gegner, nur Route `main`).
- **Boss:** Gemeinsames AT-AT-Bossphasensystem (Phasen 1–4); die Level skalieren über
  `boss.hp_mult`, `boss.shield_mult`, `boss.speed_mult` und Begleitzerzusammensetzung.
- **Ereignisse und Ziele:** `DynamicEventManager` und `MissionObjectives` bleiben die einzigen
  Systeme; Level konfigurieren erlaubte Ereignisse, Overrides (Name, Text, Werte), Zonen,
  Verstärkungsroute und Ziel-Overrides/Ausschlüsse.
- **Fortschritt:** `CampaignProgress` (`SAVE_VERSION = 3`) speichert `unlocked`, `completed`,
  beste Wertung, Medaillen, erfüllte optionale Ziele, Medaillenstufe, Bestzeit und
  Erfolgs-/Fehlerzähler pro Level; alte Spielstände werden migriert und behalten
  `hoth/echo_base`. Das Speichersystem mit drei Slots, Wellen-Checkpoints, Autosave und
  Backup/Migration ist in `docs/CAMPAIGN_SAVE_SYSTEM.md` dokumentiert.
- **Kampagnenmenü:** `CampaignScreen` zeigt sechs Hoth-Karten mit eigenem Namen, Kurzbeschreibung,
  Schwierigkeit, individuellem Vorschaubild, Fortschritt, Sperrstatus und Bestwertung.

## 2. Levelübersicht

| # | ID | Name | Schwierigkeit | Wege | Startcredits | Basisleben | Gegner gesamt |
|---:|---|---|---|---:|---:|---:|---:|
| 1 | `echo_base` | Echo Base Perimeter | Leicht | 1 | 200 | 20 | 268 |
| 2 | `whiteout_canyon` | Whiteout Canyon | Leicht bis mittel | 2 | 215 | 18 | 305 |
| 3 | `frozen_lake` | Frozen Lake Crossing | Mittel | 2 | 235 | 18 | 325 |
| 4 | `abandoned_iceworks` | Abandoned Iceworks | Mittel bis schwer | 3 | 250 | 16 | 345 |
| 5 | `shattered_ridge` | Shattered Ridge | Schwer | 3 | 265 | 16 | 365 |
| 6 | `glacier_fortress` | Glacier Fortress | Sehr schwer | 3 | 285 | 14 | 385 |

Alle Level nutzen dieselben vier platzierbaren Einheiten (Ahsoka, Anakin, Clone Trooper 501st,
Clone Trooper 212th) und dieselben sechs Hoth-Gegnertypen (Sturmtruppler, Späher, Schildträger,
Techniker, AT-ST, AT-AT). Alle Routen starten im westlichen Höhenband bei x ≈ −17,2, jede in
ihrem eigenen Starttyp (Höhle, Felsspalte, Eisspalte, Halle, Schacht, Pass, Festungstor). Die
Ziele sind je Route eigene Portale an der Basis bei x = 13,0–13,5; Wellen, Gegnerwerte und
Basisleben sind unverändert (Routenetails: `docs/PLANET_ROTATION_AND_MISSION_ROUTES.md`). Die Basissperre liegt bei `Rect2(13.1, 1.8, 2.8, 3.4)`
(Level 4 und 6 leicht verschoben: `Rect2(13.2, 1.4, 2.8, 3.2)` bzw. `Rect2(13.2, 1.6, 2.8, 3.4)`).

Gegnerkürzel in den Wellentabellen: **ST** Sturmtruppler, **SP** Späher, **SB** Schildträger,
**TE** Techniker, **AT-ST** Läufer, **AT-AT** Boss. Routenkürzel: `M` = `main`, `N` = `north`,
`S` = `south`. Die vollständige Gegneraufschlüsselung je Welle steht zusätzlich in
`docs/LEVEL_BALANCE.md`.

---

### Level 1 – Echo Base Perimeter

- **Schwierigkeit:** Leicht (Rang 1). **Startcredits:** 200, **Basisleben:** 20.
- **Beschreibung:** Der bisherige Außenposten von Echo Base ist der Einstieg in die
  Planetenkampagne. Große verschneite Freiflächen, Eisberge, Felsen, Schneeverwehungen und
  kleine technische Außenanlagen prägen das Vorfeld; der Schildgenerator der Basis wird verteidigt.
- **Gelände und Umgebung:** Relief `open`, Style `outpost`; Außenposten-Baracken, Außenanlagen,
  Eisformationen und Felsgruppen außerhalb des Wegs; südlicher Kamera-Korridor frei.
- **Gegnerwege (1):**
  - `main` – **Hauptweg** (14 Waypoints, Stil `echo_ice`, Start `glacier_gate`, Ende `hangar_gate`):
    startet im dunklen Gletschertor bei (−17,2 | −8,2), folgt der Vorfeldschneise über
    (−12,4 | −8,2), (−9,4 | −5,4), (−5,0 | −4,4), (−2,4 | −7,2), (1,4 | −7,2), zieht sich dann in
    einer weiten Südschleife über (4,0 | −4,2), (4,4 | −0,2), (2,2 | 2,8), (3,0 | 6,4), (6,4 | 7,0)
    und dem Basisvorfeld (9,2 | 4,6), (10,4 | 2,2) entlang zur Echo Base (13,2 | 3,5).
    Kurvenlänge ca. 47,6 m. Einziger Weg, keine Nebenrouten. Eisereignis-Zonen auf dem Verlauf:
    Vorfeld · Mittelkurve (−0,5 | −7,2) und Vorfeld · Südschleife (7,6 | 6,0).
- **Bauflächen:** Weite offene Freiflächen beiderseits des Hauptwegs. Zwei kleine Außenanlagen
  sperren Baufläche: `Rect2(-15.6, 5.6, 3.2, 2.4)` und `Rect2(8.2, 8.4, 3.2, 2.4)`.
  Kein Baufeld liegt auf dem Weg; alle vier Einheiten sind überall sinnvoll einsetzbar.
- **Gegnerverteilung:** Nur Hauptroute (`main`), 268 Gegner; schrittweise Einführung: Späher
  ab Welle 2, AT-ST ab Welle 3, Schildträger ab Welle 4, Techniker ab Welle 5, AT-AT in Welle 10.
- **Wellen (10):**

  | Welle | Name | Gegner | Route | Zusammensetzung |
  |---:|---|---:|---|---|
  | 1 | Aufklärung | 10 | M 10 | ST 10 |
  | 2 | Vorstoß | 16 | M 16 | ST 12, SP 4 |
  | 3 | Scout-Fahrzeuge | 17 | M 17 | ST 10, SP 6, AT-ST 1 |
  | 4 | Sturmangriff | 21 | M 21 | ST 12, SP 5, SB 2, AT-ST 2 |
  | 5 | Läuferangriff | 23 | M 23 | ST 12, SP 5, SB 2, TE 1, AT-ST 3 |
  | 6 | Zermürbung | 28 | M 28 | ST 14, SP 6, SB 3, TE 2, AT-ST 3 |
  | 7 | Schwere Kolonne | 32 | M 32 | ST 16, SP 6, SB 4, TE 2, AT-ST 4 |
  | 8 | Blitzvorstoß | 40 | M 40 | ST 18, SP 10, SB 4, TE 3, AT-ST 5 |
  | 9 | Letzte Welle vor dem Boss | 47 | M 47 | ST 22, SP 10, SB 5, TE 4, AT-ST 6 |
  | 10 | AT-AT | 34 | M 34 | AT-AT 1, ST 18, SP 6, SB 2, TE 3, AT-ST 4 |

- **Boss:** AT-AT mit Sturmtruppler-Begleitschutz auf dem Hauptweg. `hp_mult` 1,0,
  `shield_mult` 1,0, `speed_mult` 1,0 (3.600 LP, 300 Schild, Tempo 15).
- **Dynamische Ereignisse:** Alle vier erlaubt: `blizzard` (Schneefall, −20 % Reichweite),
  `supply_drop` (+75 Credits), `ice_instability` (zwei feste Eisfelder: „Vorfeld · Mittelkurve“
  (−0,1 | −3,4) und „Vorfeld · Südschleife“ (7,6 | 6,0)), `enemy_reinforcement` (5 Sturmtruppler +
  2 Späher über den Hauptweg). Seed 20261226.
- **Missionsziele:** Standardziele aktiv (`base_defender` 16 von 20 Leben, `efficient_defense`
  max. 2 Durchbrüche, `tactical_specialist`, `heavy_threat` 12, `elite_hunter` 80 s,
  `synergy_expert` 3, `unit_master`). Keine Overrides/Ausschlüsse.
- **Belohnungen:** Schaltet Whiteout Canyon frei; Medaillen und Wertung aus optionalen Zielen.

---

### Level 2 – Whiteout Canyon

- **Schwierigkeit:** Leicht bis mittel (Rang 2). **Startcredits:** 215, **Basisleben:** 18.
- **Beschreibung:** Ein weitläufiger, enger Eis- und Gebirgspass mit hohen Canyonwänden,
  Schneeschluchten, gefrorenen Plateaus und einem verlassenen Außenposten. Erstmals müssen
  zwei Zugänge verteidigt werden.
- **Gelände und Umgebung:** Relief `canyon`, Style `canyon`; durchgehende Canyonwand im Norden,
  niedrige Felsriegel im Süden außerhalb der Kameralinie, Felsplateaus auf den Sperrflächen,
  Radiohütte auf dem Nordplateau, schmale vereiste Übergänge und Schneebrücken.
- **Gegnerwege (2):**
  - `main` – **Canyon-Hauptroute** (12 Waypoints, Stil `canyon_pack`, Start `canyon_tunnel`,
    Ende `canyon_bunker`): startet in der Felsspalte bei (−17,2 | 7,8), mäandert durch die
    südliche Schlucht über (−12,6 | 7,8), (−10,0 | 5,0), (−6,0 | 3,6), (−2,8 | 5,0), (0,2 | 7,4),
    (1,8 | 8,8), (4,0 | 6,4), (4,2 | 2,4), (6,6 | 2,0), (8,8 | 3,4) und endet am eigenen
    Steinbunker (13,0 | 3,5). Kurvenlänge ca. 37,7 m.
  - `north` – **Nordplateau-Pfad** (11 Waypoints, Stil `plateau_ice`, Start `ice_crevice`,
    Ende `north_service_hatch`): startet in der Eisspalte bei (−16,8 | −9,0), führt über das
    nördliche Eisplateau (−12,0 | −9,0), (−9,0 | −6,8), (−5,2 | −6,0), (−1,6 | −7,4), (2,2 | −7,4),
    (5,2 | −5,4), (8,6 | −4,4), (10,4 | −1,0), (11,0 | 0,4) und endet an der Nordwartung
    (13,5 | 0,4). Kurvenlänge ca. 34,7 m; kein gemeinsamer Merge-Abschnitt.
- **Bauflächen:** Schmale Plateauflächen zwischen den Schluchtwänden. Sechs Sperrflächen:
  `(-15.8,-2.6,2.6,3.0)`, `(-4.8,-3.4,2.4,2.8)`, `(9.8,-9.2,4.0,3.0)`,
  `(-11.4,8.8,4.0,1.8)`, `(2.0,8.8,4.4,1.8)`, `(11.4,8.0,3.6,2.6)`.
- **Gegnerverteilung:** 305 Gegner; Hauptroute 156, Nordroute 149. Späher früh über die
  Nebenroute, Sturmtruppler geteilt, schwere Einheiten zunächst auf der Hauptroute; erste
  gleichzeitige Angriffe ab Welle 2.
- **Wellen (10):**

  | Welle | Name | Gegner | Routen | Zusammensetzung |
  |---:|---|---:|---|---|
  | 1 | Schluchtspäher | 11 | M 10, N 1 | ST 11 |
  | 2 | Zwei Zugänge | 17 | M 11, N 6 | ST 13, SP 4 |
  | 3 | Plateauvorstoß | 22 | M 10, N 12 | ST 17, SP 4, AT-ST 1 |
  | 4 | Canyon-Sturm | 25 | M 11, N 14 | ST 18, SP 5, SB 1, AT-ST 1 |
  | 5 | Schildkolonne | 31 | M 15, N 16 | ST 21, SP 5, SB 2, TE 1, AT-ST 2 |
  | 6 | Engpass | 34 | M 16, N 18 | ST 22, SP 6, SB 2, TE 2, AT-ST 2 |
  | 7 | Whiteout | 39 | M 20, N 19 | ST 25, SP 6, SB 3, TE 2, AT-ST 3 |
  | 8 | Doppelangriff | 43 | M 21, N 22 | ST 28, SP 7, SB 3, TE 2, AT-ST 3 |
  | 9 | Letzte Schlucht | 49 | M 24, N 25 | ST 30, SP 8, SB 4, TE 3, AT-ST 4 |
  | 10 | AT-AT im Canyon | 34 | M 18, N 16 | AT-AT 1, ST 22, SP 4, SB 2, TE 2, AT-ST 3 |

- **Boss:** AT-AT auf der Hauptroute, Späher und Sturmtruppler teilen sich beide Zugänge.
  `hp_mult` 1,1, `shield_mult` 1,05, `speed_mult` 1,03 (3.960 LP, 315 Schild, Tempo 15,45).
- **Dynamische Ereignisse:** `blizzard` („Whiteout-Böen“), `supply_drop` (+75 Credits),
  `enemy_reinforcement` („Zusätzliche Gruppe über das Nordplateau“: 4 Sturmtruppler + 2 Späher
  über Route `north`). Seed 20261227.
- **Missionsziele:** `tactical_specialist` ausgeschlossen. Overrides: `base_defender`
  „Canyon-Wächter“ ≥ 14 von 18 Leben, `heavy_threat` „Schwere Kolonne zerschlagen“ 12,
  `elite_hunter` 75 s; übrige Ziele Standard.
- **Belohnungen:** Schaltet Frozen Lake Crossing frei.

---

### Level 3 – Frozen Lake Crossing

- **Schwierigkeit:** Mittel (Rang 3). **Startcredits:** 235, **Basisleben:** 18.
- **Beschreibung:** Eine große gefrorene Seenlandschaft mit sichtbaren Eisrissen, schneebedeckten
  Ufern, kleinen Eisinseln, verstreuten technischen Stationen und Gebirgskulisse. Zwei deutlich
  getrennte Seerouten besitzen unterschiedliche Längen, Kurven und Bauflächen.
- **Gelände und Umgebung:** Relief `lake`, Style `lake`; große Eisplatte (`FrozenLakeSheet`) mit
  dezenter heller Kante, 16 dekorative Eisrisse (rein visuell, keine Wegeschäden), drei
  verlassene Messstationen mit Solarpaneelen und Bojen, Eisinseln auf Sperrflächen,
  Schneeuferstreifen, Gipfel im Norden.
- **Gegnerwege (2):**
  - `main` – **Nordsee-Route** (11 Waypoints, Stil `lake_ice`, Start `ice_arch`, Ende `lake_base_gate`):
    startet am aufgebrochenen Eiszugang bei (−17,2 | −7,8), zieht über das Nordeis (−12,2 | −7,8),
    (−9,0 | −5,2), (−4,8 | −5,0), (−1,6 | −7,2), (2,8 | −7,2), (5,6 | −4,6), (8,6 | −3,8),
    (10,4 | −1,0), (10,8 | 2,0) und endet am Uferstations-Tor (13,0 | 3,5). Kurvenlänge
    ca. 37,1 m; gute Stellungen entlang des Wegs.
  - `north` – **Südufer-Route** (10 Waypoints, Stil `shore_snow`, Start `lake_station_gate`,
    Ende `south_outpost_gate`): startet am Südufer bei (−17,2 | 8,6), kurzer Uferweg über
    (−12,4 | 8,6), (−9,8 | 6,2), (−5,6 | 6,0), (−2,6 | 8,2), (2,2 | 8,2), (5,2 | 6,4),
    (8,6 | 6,4), (11,0 | 6,4) und endet am Südufer-Außenposten (13,5 | 6,6). Kurvenlänge
    ca. 32,6 m; weniger Baufläche, höherer Druck.
- **Bauflächen:** Offene Eisflächen im Zentrum und an den Ufern; Eisinseln sperren kleinere
  Bereiche: `(-15.6,-0.2,2.4,3.0)`, `(-6.2,-1.8,3.0,2.2)`, `(-0.8,-1.6,2.6,2.0)`,
  `(4.2,-1.6,2.4,2.0)`, `(9.8,-9.2,3.8,2.8)`, `(12.6,8.8,3.0,2.4)`, `(-12.0,0.8,2.8,2.2)`.
- **Gegnerverteilung:** 325 Gegner; Nordsee 184, Südufer 141. Ab Welle 1 beide Routen aktiv,
  gemischte Gruppen, Schildträger ab Welle 4, Techniker ab Welle 5, schwere Einheiten auf beiden
  Routen, Boss auf der Nordsee-Route.
- **Wellen (10):**

  | Welle | Name | Gegner | Routen | Zusammensetzung |
  |---:|---|---:|---|---|
  | 1 | Über das Eis | 11 | M 6, N 5 | ST 11 |
  | 2 | Uferläufer | 18 | M 12, N 6 | ST 13, SP 5 |
  | 3 | Eisrisse | 23 | M 12, N 11 | ST 16, SP 6, AT-ST 1 |
  | 4 | Schildträger am Ufer | 27 | M 15, N 12 | ST 17, SP 6, SB 3, AT-ST 1 |
  | 5 | Gemischte Kolonnen | 34 | M 19, N 15 | ST 20, SP 8, SB 3, TE 1, AT-ST 2 |
  | 6 | Doppeldruck | 38 | M 21, N 17 | ST 23, SP 8, SB 3, TE 2, AT-ST 2 |
  | 7 | Bruchkante | 43 | M 23, N 20 | ST 24, SP 10, SB 4, TE 2, AT-ST 3 |
  | 8 | Eissturm | 46 | M 26, N 20 | ST 26, SP 10, SB 4, TE 3, AT-ST 3 |
  | 9 | Letzter Vorstoß über den See | 53 | M 30, N 23 | ST 29, SP 12, SB 5, TE 3, AT-ST 4 |
  | 10 | AT-AT über dem Eis | 32 | M 20, N 12 | AT-AT 1, ST 14, SP 8, SB 3, TE 3, AT-ST 3 |

- **Boss:** AT-AT über die Nordsee-Route, Begleitschutz auf beiden Seerouten. `hp_mult` 1,25,
  `shield_mult` 1,15, `speed_mult` 1,06 (4.500 LP, 345 Schild, Tempo 15,9).
- **Dynamische Ereignisse:** `ice_instability` („Eisinstabilität“: Radius 3,4, −30 % Tempo für
  10 s, drei feste Felder „Nordsee · Treibeis“ (−8,2 | −4,6), „Südufer · Bruchkante“ (−4,0 | 9,0),
  „Nordsee · Eisrinne“ (2,6 | −8,8)), `blizzard` („Schneetreiben über dem See“), `supply_drop`
  (+80 Credits). Keine Verstärkungen. Seed 20261228.
- **Missionsziele:** Alle aktiv. Overrides: `base_defender` „Seewache“ ≥ 14 von 18,
  `heavy_threat` 14, `elite_hunter` 75 s, `synergy_expert` „2 verschiedene Einheiten-Synergien
  am See aktivieren“.
- **Belohnungen:** Schaltet Abandoned Iceworks frei.

---

### Level 4 – Abandoned Iceworks

- **Schwierigkeit:** Mittel bis schwer (Rang 4). **Startcredits:** 250, **Basisleben:** 16.
- **Beschreibung:** Eine verlassene industrielle Eis- und Bergbauanlage mit großen Hallen,
  Tanks, Förderanlagen, Containerstapeln, Rohrbrücken und Generatoren. Drei Zugänge mit
  unterschiedlichen Verteidigungsprofilen führen in das Werksgelände.
- **Gelände und Umgebung:** Relief `industrial`, Style `industrial`; Hallen, Industrietanks
  und Containerstapel auf den Sperrflächen, Rohrleitungen, Förderbänder, Kräne und Generatoren,
  schneebedeckte Metallplattformen, niedrige Industrieanlagen im Süden außerhalb der Kameralinie.
- **Gegnerwege (3):**
  - `main` – **Haupteingang** (10 Waypoints, Stil `industrial_steel`, Start `factory_gate`,
    Ende `factory_main_gate`): startet in der Industriehalle bei (−17,2 | −1,2), zentraler Weg
    durch das Werksgelände über (−12,6 | −1,2), (−9,8 | 1,2), (−5,8 | 1,8), (−2,8 | −0,2),
    (0,6 | −0,2), (2,8 | 1,6), (6,2 | 2,2), (8,8 | 2,8) und endet an der zentralen Energieanlage
    (13,0 | 3,0); schwere Einheiten und Boss. Kurvenlänge ca. 32,2 m.
  - `north` – **Nordzufahrt** (11 Waypoints, Stil `service_grate`, Start `service_tunnel`,
    Ende `loading_dock`): startet im Versorgungsschacht bei (−16,8 | −9,4), schmaler
    Anlagenzugang über (−12,2 | −9,4), (−9,6 | −7,0), (−5,8 | −6,6), (−3,0 | −8,4), (0,2 | −8,4),
    (2,8 | −6,4), (6,6 | −5,8), (9,4 | −4,0), (10,6 | −1,0) und endet am Generator-/Verladedock
    (13,5 | 0,0). Kurvenlänge ca. 34,8 m; Späher und Techniker.
  - `south` – **Südlicher Containerweg** (11 Waypoints, Stil `container_rust`, Start
    `container_gate`, Ende `cargo_shutter`): startet an der Containerhalle bei (−17,2 | 9,6),
    Außenbogen zwischen Containern über (−12,6 | 9,6), (−9,8 | 7,4), (−5,8 | 7,0), (−3,2 | 8,8),
    (0,4 | 8,8), (3,0 | 7,0), (6,8 | 7,0), (9,4 | 8,2), (11,6 | 7,8) und endet am Fracht-Rolltor
    (13,5 | 6,2). Kurvenlänge ca. 33,2 m; Schildträger und Sturmtruppler.
- **Bauflächen:** Beton-/Metallplattformen zwischen Förderanlagen, Containern und Rohren;
  Nordzugang mit weiten Sichtlinien, Süden eher für Spezialisierung. Sperrflächen:
  `(-15.4,-8.2,2.4,2.6)`, `(-11.4,4.4,1.8,1.4)`, `(-5.0,3.8,2.2,1.8)`,
  `(2.8,-9.2,2.6,1.6)`, `(9.6,-5.0,1.8,1.8)`, `(11.6,-5.6,3.2,2.8)`, `(-15.6,1.6,2.0,2.0)`.
- **Gegnerverteilung:** 345 Gegner; Haupteingang 122, Nordzufahrt 129, Containerweg 94.
  Schildträger und Techniker treten kombiniert auf; erste Welle nutzt Haupt- und Südweg,
  Nordzufahrt ab Welle 2, ab Welle 3 alle drei Wege.
- **Wellen (10):**

  | Welle | Name | Gegner | Routen | Zusammensetzung |
  |---:|---|---:|---|---|
  | 1 | Werksgelände | 12 | M 6, S 5, N 1 | ST 12 |
  | 2 | Seitenzugang | 19 | M 9, N 4, S 6 | ST 15, SP 4 |
  | 3 | Rohrbrücken | 25 | M 9, N 10, S 6 | ST 19, SP 4, SB 1, AT-ST 1 |
  | 4 | Schildtechnik | 29 | M 10, N 12, S 7 | ST 20, SP 5, SB 2, TE 1, AT-ST 1 |
  | 5 | Generatoren unter Druck | 35 | M 11, N 14, S 10 | ST 24, SP 5, SB 2, TE 2, AT-ST 2 |
  | 6 | Containerkolonne | 38 | M 12, N 16, S 10 | ST 25, SP 6, SB 3, TE 2, AT-ST 2 |
  | 7 | Werkssturm | 45 | M 14, N 19, S 12 | ST 29, SP 7, SB 3, TE 3, AT-ST 3 |
  | 8 | Eisverkrustete Maschinen | 50 | M 17, N 21, S 12 | ST 32, SP 8, SB 4, TE 3, AT-ST 3 |
  | 9 | Letzte Schicht | 56 | M 18, N 23, S 15 | ST 36, SP 8, SB 4, TE 4, AT-ST 4 |
  | 10 | AT-AT im Werk | 36 | M 16, N 9, S 11 | AT-AT 1, ST 18, SP 6, SB 3, TE 4, AT-ST 4 |

- **Boss:** AT-AT durch den Haupteingang, Schildträger und Techniker über Nord- und Südwege.
  `hp_mult` 1,4, `shield_mult` 1,25, `speed_mult` 1,1 (5.040 LP, 375 Schild, Tempo 16,5).
- **Dynamische Ereignisse:** `supply_drop` („Versorgungskonvoi“, +85 Credits), `ice_instability`
  („Kühlmittel-Leck“, −35 % Tempo, 10 s, Feld „Haupteingang · Kühlmittel“ (−3,0 | 0,2)),
  `blizzard` („Energieausfall“: Kontrollsysteme gestört, −20 % Sicht/Reichweite),
  `enemy_reinforcement` („Zusätzliche mechanische Gruppe über den Containerweg“: 3 Sturmtruppler
  + 2 Späher + 1 Schildträger über Route `south`). Seed 20261229.
- **Missionsziele:** `unit_master` ausgeschlossen. Overrides: `base_defender` „Werkschutz“
  ≥ 13 von 16, `heavy_threat` 16, `elite_hunter` 70 s, `synergy_expert` 2 Synergien im Werk.
- **Belohnungen:** Schaltet Shattered Ridge frei.

---

### Level 5 – Shattered Ridge

- **Schwierigkeit:** Schwer (Rang 5). **Startcredits:** 265, **Basisleben:** 16.
- **Beschreibung:** Ein anspruchsvolles Gebirgslevel mit hohen verschneiten Gebirgszügen im
  Norden, tiefen Schluchten, großen Eisformationen, vereisten Plateaus und drei deutlich
  unterschiedlichen Angriffswegen. Eine Konzentration aller Einheiten auf einen Punkt ist
  deutlich weniger effektiv.
- **Gelände und Umgebung:** Relief `ridge`, Style `ridge`; hohe Nordgipfel (Höhe 5–11),
  niedrige südliche Gratspitzen (Höhe 1,6–2,8) außerhalb der Kameralinie, hohe Eisformationen
  an den Flanken, kleine technische Außenstationen, Funk-/Beobachtungsposten.
- **Gegnerwege (3):**
  - `main` – **Breiter Gebirgspass** (11 Waypoints, Stil `ridge_snow`, Start `ridge_pass_arch`,
    Ende `ridge_base_gate`): startet am offenen Passbogen bei (−17,2 | 1,0), mittlerer Weg über
    den Hauptkamm (−12,4 | 1,0), (−9,8 | −1,0), (−5,6 | −1,0), (−2,8 | 1,8), (0,6 | 2,0),
    (3,2 | −0,2), (6,8 | −0,6), (9,0 | 1,4), (11,0 | 3,4) und endet am Höhenstützpunkt-Tor
    (13,0 | 3,5); gemischte Kolonnen und Boss. Kurvenlänge ca. 33,9 m.
  - `north` – **Gewundener Nordgrat** (12 Waypoints, Stil `ridge_ice`, Start `ice_cave`,
    Ende `ridge_north_door`): startet in der Eishöhle bei (−16,8 | −8,8), langer Höhenweg über
    (−12,0 | −8,8), (−9,4 | −6,6), (−5,4 | −6,4), (−2,6 | −8,4), (0,8 | −8,4), (3,6 | −6,2),
    (7,2 | −5,8), (9,8 | −4,0), (11,0 | −1,6), (11,6 | 0,4) und endet an der Nordgrat-Pforte
    (13,5 | 0,4). Kurvenlänge ca. 35,5 m; schnelle Späher und Techniker.
  - `south` – **Schmaler Südgrat** (11 Waypoints, Stil `ledge_rock`, Start `rock_tunnel`,
    Ende `ridge_south_sally`): startet im Felstunnel der vereisten Schlucht bei (−17,2 | 9,2),
    kurzer, enger Gratzugang über (−12,6 | 9,2), (−10,0 | 7,2), (−5,8 | 7,0), (−3,2 | 8,8),
    (0,4 | 8,8), (3,2 | 6,8), (7,2 | 6,8), (9,6 | 7,6), (11,8 | 6,9) und endet an der
    Südschleuse (13,5 | 6,6). Kurvenlänge ca. 32,5 m; hoher Druck durch Sturmtruppler, Späher, AT-ST.
- **Bauflächen:** Terrasse zwischen Hauptpass und Nordgrat für zentrale Stellungen; Südgrat
  bietet nur schmale, nahe Positionen an der Basis. Sperrflächen: `(-15.6,2.4,2.4,2.4)`,
  `(-6.2,0.8,2.0,1.5)`, `(0.6,-4.6,2.2,2.0)`, `(5.4,-8.6,2.2,1.6)`, `(12.2,-7.8,3.4,2.4)`,
  `(14.4,8.0,2.8,2.4)`, `(-5.4,10.4,4.0,1.4)`.
- **Gegnerverteilung:** 365 Gegner; Hauptpass 130, Nordgrat 127, Südgrat 108. Alle drei Routen
  ab Welle 1/2 aktiv, hoher Späheranteil (186 Späher), gleichzeitige Angriffe über zwei oder drei
  Wege, Techniker über Nordgrat/Hauptpass, Boss über Hauptpass.
- **Wellen (10):**

  | Welle | Name | Gegner | Routen | Zusammensetzung |
  |---:|---|---:|---|---|
  | 1 | Gratwache | 13 | M 5, S 6, N 2 | ST 8, SP 5 |
  | 2 | Drei Kammpfade | 20 | M 5, N 9, S 6 | ST 8, SP 12 |
  | 3 | Windschneise | 26 | M 10, N 9, S 7 | ST 10, SP 14, SB 1, AT-ST 1 |
  | 4 | Doppelzange | 31 | M 12, N 11, S 8 | ST 10, SP 17, SB 2, TE 1, AT-ST 1 |
  | 5 | Gratsturm | 39 | M 15, N 14, S 10 | ST 12, SP 21, SB 2, TE 2, AT-ST 2 |
  | 6 | Eisformationen | 41 | M 15, N 15, S 11 | ST 12, SP 22, SB 3, TE 2, AT-ST 2 |
  | 7 | Gleichzeitiger Ansturm | 48 | M 19, N 17, S 12 | ST 14, SP 26, SB 3, TE 2, AT-ST 3 |
  | 8 | Sturmboen | 53 | M 19, N 18, S 16 | ST 16, SP 27, SB 4, TE 3, AT-ST 3 |
  | 9 | Zerklüftete Linien | 61 | M 21, N 20, S 20 | ST 18, SP 32, SB 4, TE 3, AT-ST 4 |
  | 10 | AT-AT am Hauptkamm | 33 | M 9, N 12, S 12 | AT-AT 1, ST 12, SP 10, SB 3, TE 3, AT-ST 4 |

- **Boss:** AT-AT über den Hauptpass, schnelle Späher über Nord- und Südgrat, Techniker über den
  Nordgrat. `hp_mult` 1,6, `shield_mult` 1,4, `speed_mult` 1,15 (5.760 LP, 420 Schild, Tempo 17,25).
- **Dynamische Ereignisse:** `blizzard` („Starke Windböen“, Gewicht 4,0 – häufiger),
  `supply_drop` (+65 Credits), `ice_instability` (drei Felder: „Hauptpass · Windecke“ (−8,0 | 3,4),
  „Südgrat · Eisplatte“ (−4,0 | 6,6), „Nordgrat · Gratkehre“ (3,4 | −5,8)),
  `enemy_reinforcement` (4 Sturmtruppler + 3 Späher + 1 Schildträger über Route `north`).
  Seed 20261230.
- **Missionsziele:** Alle aktiv. Overrides: `base_defender` „Kammhalter“ ≥ 13 von 16,
  `heavy_threat` 20, `elite_hunter` 60 s.
- **Belohnungen:** Schaltet Glacier Fortress frei.

---

### Level 6 – Glacier Fortress

- **Schwierigkeit:** Sehr schwer (Rang 6). **Startcredits:** 285, **Basisleben:** 14.
- **Beschreibung:** Das Finale und der Höhepunkt der Hoth-Kampagne: eine große militärische
  Festungsanlage, tief in einen gewaltigen Gletscher integriert, mit massiven Befestigungen,
  vereisten Mauern, tief liegenden Schneebecken, mehreren technischen Gebäuden und einem
  imposanten Verteidigungszentrum (Echo-Base-Modell um Faktor 1,14 vergrößert).
- **Gelände und Umgebung:** Relief `fortress`, Style `fortress`; hohe Gletscherwand und
  Bergfestung im Norden (Höhe 10–16), vereiste Befestigungsmauern mit Türmen nur nördlich der
  Basis, großer Keep und Wachtürme, Gletscherspalten und Eiszapfen, tiefe Schneebecken und
  niedrige Vorhügel im Süden außerhalb der Kameralinie.
- **Gegnerwege (3):**
  - `main` – **Festungs-Hauptkorridor** (11 Waypoints, Stil `fortress_ice`, Start `fortress_gate`,
    Ende `fortress_blast_gate`): startet am Festungstor bei (−17,2 | −0,8), zentraler Korridor
    durch die Vorwerke über (−12,4 | −0,8), (−9,6 | 1,0), (−5,8 | 1,4), (−3,0 | −0,6), (0,4 | −0,8),
    (2,8 | 0,8), (6,2 | 1,6), (8,8 | 1,4), (10,8 | 2,8) und endet am Reaktorkomplex
    (13,0 | 3,5). Kurvenlänge ca. 32,3 m; schwere Kolonnen und Boss.
  - `north` – **Gletscherpass** (12 Waypoints, Stil `glacier_ice`, Start `glacier_cave`,
    Ende `glacier_sally`): startet im Gletschertunnel bei (−16,8 | −9,4), langer Weg entlang
    der Gletscherwand über (−12,2 | −9,4), (−9,6 | −7,0), (−5,8 | −9,0) [umläuft die
    Bau-Sperrfläche südlich], (−3,0 | −8,6), (0,6 | −8,6), (3,4 | −6,6), (7,2 | −6,0),
    (10,0 | −4,2), (11,0 | −2,0), (11,8 | −0,6) und endet am Festungsnebenausgang (13,5 | 0,4).
    Kurvenlänge ca. 35,5 m; Späher und Schildträger.
  - `south` – **Südlicher Zugangsweg** (10 Waypoints, Stil `snow_basin`, Start `snow_trench`,
    Ende `basin_sally`): startet im verschneiten Zugang bei (−17,2 | 9,4), gewundener Weg durch
    das tiefe Schneebecken über (−12,6 | 9,4), (−9,8 | 7,4), (−5,8 | 7,0), (−3,2 | 8,8),
    (0,4 | 8,8), (3,2 | 6,8), (9,4 | 7,6), (11,6 | 7,0) und endet an der Schleuse des
    Reaktorkomplexes (13,5 | 6,6). Kurvenlänge ca. 32,2 m; gemischte Gruppen.
- **Bauflächen:** Mehrere getrennte Plattformen zwischen Vorwerken und Gletscherwänden;
  zentrale Stellungen decken zwei Routen ab, kosten aber Flexibilität. Sperrflächen:
  `(-16.2,3.0,2.2,2.2)`, `(-10.4,4.4,2.2,1.6)`, `(-5.6,-4.8,2.4,1.8)`, `(2.8,-4.4,2.2,1.6)`,
  `(12.4,-8.8,3.4,3.0)`, `(14.4,8.2,2.6,2.2)`, `(-6.4,-7.4,2.0,1.6)`.
- **Gegnerverteilung:** 385 Gegner; Hauptkorridor 125, Gletscherpass 138, südlicher Zugang 122.
  Alle drei Routen ab Welle 1 aktiv. Höchster Schildträgeranteil (41), 22 Techniker, 25 AT-ST;
  gezielter Einsatz aller besonderen Gegnermechaniken, schnellere Späher auf dem Gletscherpass,
  mehrphasiger Boss in Welle 10 mit Schild-Begleitschutz über alle drei Routen.
- **Wellen (10):**

  | Welle | Name | Gegner | Routen | Zusammensetzung |
  |---:|---|---:|---|---|
  | 1 | Vorwerk-Aufklärung | 15 | M 5, N 5, S 5 | ST 11, SP 4 |
  | 2 | Drei Tore | 19 | M 5, N 7, S 7 | ST 13, SP 6 |
  | 3 | Schildwälle | 26 | M 11, N 7, S 8 | ST 17, SP 6, SB 2, AT-ST 1 |
  | 4 | Techniker-Kolonne | 31 | M 11, N 11, S 9 | ST 18, SP 6, SB 3, TE 2, AT-ST 2 |
  | 5 | Gletscherfront | 37 | M 11, N 14, S 12 | ST 21, SP 8, SB 4, TE 2, AT-ST 2 |
  | 6 | Eisbarrikade | 41 | M 13, N 15, S 13 | ST 22, SP 8, SB 5, TE 3, AT-ST 3 |
  | 7 | Festungssturm | 47 | M 16, N 17, S 14 | ST 25, SP 10, SB 6, TE 3, AT-ST 3 |
  | 8 | Gletscherwand unter Druck | 52 | M 17, N 19, S 16 | ST 28, SP 10, SB 6, TE 4, AT-ST 4 |
  | 9 | Letzte Verteidigungslinie | 61 | M 19, N 22, S 20 | ST 32, SP 12, SB 8, TE 4, AT-ST 5 |
  | 10 | AT-AT vor der Festung | 56 | M 17, N 21, S 18 | AT-AT 1, ST 29, SP 10, SB 7, TE 4, AT-ST 5 |

- **Boss:** Finaler AT-AT mit verstärktem Schild, schnellerem Sturm und Begleitschutz über alle
  drei Routen. `hp_mult` 1,85, `shield_mult` 1,6, `speed_mult` 1,2 (6.660 LP, 480 Schild,
  Tempo 18,3). Mehrphasig über das gemeinsame Bossphasensystem (Phasen 2 Schild, 3 kritischer
  Zustand mit 0,82× Tempo, 4 Zerstörung).
- **Dynamische Ereignisse:** Alle vier erlaubt, mehrere aufeinanderfolgende Ereignisse mit
  kürzeren Versuchen (10–18 s): `blizzard` („Gletschersturm“, Gewicht 4,0, max. 3 pro Schlacht),
  `supply_drop` (+60 Credits), `ice_instability` (drei Felder: „Hauptkorridor · Eisdecke“
  (−6,0 | 1,2), „Gletscherpass · Pressung“ (1,8 | −6,2), „Südlicher Zugang · Schneebecken“
  (−0,8 | 6,4)), `enemy_reinforcement` („Zusätzliche Schildgruppe über den Gletscherpass“:
  4 Sturmtruppler + 2 Schildträger + 2 Späher + 1 Techniker über Route `north`). Seed 20261231.
- **Missionsziele:** Alle aktiv. Overrides: `base_defender` „Festungskommandant“ ≥ 11 von 14,
  `efficient_defense` max. 2 Basisdurchbrüche, `heavy_threat` 24, `elite_hunter` 55 s.
- **Belohnungen:** Finale der Hoth-Kampagne; höchste Medaillen- und Wertungsstufe, keine weitere
  Freischaltung.

---

## 2.7 Straßenstile und Portale (Überarbeitung)

Jede der 14 Routen besitzt einen weltweit eigenen Straßenstil (`RouteStyleData`) und ein
paar aus Start- und Endportal (`RouteTerminals`), das zum Levelthema passt. Die Fahrbahn
reicht über 1,75 m (Start) bzw. 1,45 m (Ende) Anschlussstück in das Portal hinein; die
Portale stehen exakt auf dem ersten/letzten Wegpunkt und sind entlang der Fahrtrichtung
ausgerichtet. In Level 2–6 enden die Routen an getrennten Toren statt an einem gemeinsamen
Merge-Punkt; die Straßen überlappen sich nicht (geprüft mit Mindestabstand ≥ Summe der
halben Breiten + 0,40 m).

| Level | Route | Stil | Startportal | Endportal | Länge |
| 1 | `main` | `echo_ice` | `glacier_gate` (Gletschertor mit geschlossener Höhle) | `hangar_gate` (Echo Base) | ca. 47,6 m |
| 2 | `main` | `canyon_pack` | `canyon_tunnel` (Felsspalte) | `canyon_bunker` (Canyon-Außenposten) | ca. 37,7 m |
| 2 | `north` | `plateau_ice` | `ice_crevice` (Eisspalte) | `north_service_hatch` (Energieanlage) | ca. 34,7 m |
| 3 | `main` | `lake_ice` | `ice_arch` (aufgebrochener Eiszugang) | `lake_base_gate` (Uferstation) | ca. 37,1 m |
| 3 | `north` | `shore_snow` | `lake_station_gate` (Uferbereich) | `south_outpost_gate` (Außenposten) | ca. 32,6 m |
| 4 | `main` | `industrial_steel` | `factory_gate` (Industriehalle) | `factory_main_gate` (Energieanlage) | ca. 32,2 m |
| 4 | `north` | `service_grate` | `service_tunnel` (Versorgungsschacht) | `loading_dock` (Generator/Verladedock) | ca. 34,8 m |
| 4 | `south` | `container_rust` | `container_gate` (Containerhalle) | `cargo_shutter` (Verteilerebene) | ca. 33,2 m |
| 5 | `main` | `ridge_snow` | `ridge_pass_arch` (offener Pass) | `ridge_base_gate` (Höhenstützpunkt) | ca. 33,9 m |
| 5 | `north` | `ridge_ice` | `ice_cave` (Höhleneingang) | `ridge_north_door` (Stützpunkt-Nordtor) | ca. 35,5 m |
| 5 | `south` | `ledge_rock` | `rock_tunnel` (vereiste Schlucht) | `ridge_south_sally` (Stützpunkt-Südausfall) | ca. 32,5 m |
| 6 | `main` | `fortress_ice` | `fortress_gate` (Festungstor) | `fortress_blast_gate` (Reaktorkomplex) | ca. 32,3 m |
| 6 | `north` | `glacier_ice` | `glacier_cave` (Gletschertunnel) | `glacier_sally` (Festungsnebenausgang) | ca. 35,5 m |
| 6 | `south` | `snow_basin` | `snow_trench` (verschneiter Zugang) | `basin_sally` (Reaktorkomplex-Süd) | ca. 32,2 m |

Alle Portale sind seit 27.12.2026 als geschlossene Baukörper ausgeführt (Start: Tunnelhülle mit
Öffnung 2,56 m; Ziel: rückseitig geschlossene Anlage). Die 14 Routen besitzen eigene, weiche
Kontrollpunktfolgen; Level 2–6 enden an getrennten Zielen. Details und Koordinaten der neuen
Starts/Enden: `docs/PLANET_ROTATION_AND_MISSION_ROUTES.md`.

## 3. Gemeinsames Bossphasensystem

Der AT-AT nutzt in allen Leveln dieselbe Mechanik aus `game_data.gd`/`enemy.gd`, nur die
Levelmultiplikatoren und die Begleitzusammensetzung ändern sich:

- **Phase 1 (100–66 % LP):** Vormarsch ohne Spezialschild.
- **Phase 2 (66–33 % LP):** Verteidigungsschild aktiv; absorbiert 45 % des Schadens, Pool
  300 × `shield_mult`; nach Bruch 7,5 s Abklingzeit, danach Wiederaufladung auf 190 (Ionen-EMP
  entzieht 1,6-fach). Keine dynamischen Ereignisse während des Phasenwechsels (Boss-Sperre 8 s).
- **Phase 3 (33–0 % LP):** Kritischer Zustand, Schild aus, Tempo × 0,82.
- **Phase 4:** Zerstörungsanimation.

## 4. Freischaltung, Fortschritt und Menü

- Reihenfolge: Level 1 ist frei; nach Sieg in Level n wird Level n+1 freigeschaltet
  (`whiteout_canyon`, `frozen_lake`, `abandoned_iceworks`, `shattered_ridge`, `glacier_fortress`).
- Freigeschaltete Level sind jederzeit erneut spielbar; gesperrte Level bleiben sichtbar und
  sind mit Schloss/Sperrstatus gekennzeichnet.
- `CampaignProgress` speichert pro Level: abgeschlossen, freigeschaltet, beste Wertung/Medaillen,
  erfüllte optionale Ziele, Medaillenstufe (Bronze/Silber/Gold nach festen Kriterien),
  Bestzeit, Bestwert Basisleben und Versuche. Alte Stände (vor Version 3) werden migriert
  und behalten den Fortschritt von `hoth/echo_base`.
- Drei unabhängige Speicherplätze unter `user://saves/` verwalten je Kampagne Fortschritt,
  Rekorde, Spielzeit und einen sicheren Checkpoint zwischen zwei Wellen (Einheiten mit
  individuellem Fortschritt, Credits, Leben, Ziele). „Fortsetzen“ im Hauptmenü lädt den
  zuletzt verwendeten Slot; „Kampagne laden“ öffnet die Speicherplatzwahl. Details:
  `docs/CAMPAIGN_SAVE_SYSTEM.md`.
- Das Kampagnenmenü zeigt sechs unterschiedliche Karten mit eigenem Vorschaubild, Name,
  Beschreibung, Schwierigkeitsgrad, Fortschritt, Sperrstatus und Bestwertung. Die
  holografische Planetenauswahl zeigt im Missionsdetail zusätzlich die Rekordzeile
  (Stufe, Bestwert Leben, Bestzeit).

## 5. Verifikation

Tests, Modul-/Integrationsläufe, vollständige Regression und 1920×1080-Fenster-QA sind in
`docs/LEVEL_BALANCE.md` §8, in `PROJECT_STATUS.md` (Abschnitt 0h) und im Leitdokument
`docs/PLANET_ROTATION_AND_MISSION_ROUTES.md` dokumentiert.

- **Runde 27.12.2026:** Fenster-QA 1920×1080 mit `tools/qa/qa_campaign.gd` (Szenario
  `campaign`): **180 Checks ok, 0 Fehler, 35 Screenshots** (Rotation, 3 vorn/3 hinten,
  fünf Holo-Wegsegmente mit Fortschritt, Platzhalter, Karten). Alle sechs Level mit
  `tools/qa/qa_levels.gd` (Szenario `levels`): **465 Checks ok, 0 Fehler, 97 Screenshots**
  (je Level Übersicht, jede Route mit Start/Rückseite/Ende, L1-Höhle in acht Ansichten,
  Gegner/Bedrohung, Angriff, Welle 1, Boss, Sieg, Niederlage, Neustart). Die Aufnahmen lagen
  im temporären QA-Ausgabeverzeichnis und wurden vollständig gesichtet.
- **Runde 28.12.2026 (Speichersystem):** `tests/test_save_system.gd` 9/9 grün (echte
  Dateien, Neustart über neue `Game`-Instanzen, alle sechs Level, drei Slots, Legacy- und
  v0-Migration); Fenster-QA 1920×1080 `-Scenario save`: 82 Checks, 0 Fehler, 18 Screenshots
  in `docs/screenshots/campaign_save_1920x1080/`; echte Legacy-Migration im Benutzerprofil
  geprüft (`settings.cfg` und alte `campaign_progress.json` per SHA1 unverändert). Details
  `docs/CAMPAIGN_SAVE_SYSTEM.md` §13/§16.
