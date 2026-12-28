# Hoth-Kampagne – Level- und Balanceübersicht

Stand: 26.12.2026. Datenquelle: `scripts/core/hoth_levels.gd`, `scripts/core/game_data.gd`,
`scripts/core/mission_objectives.gd`, `scripts/core/dynamic_event_manager.gd`. Die
Levelbeschreibungen stehen in `docs/HOTH_PLANET_CAMPAIGN.md`.

## 1. Schwierigkeitskurve

| Level | Name | Rang | Wege | Gegner | Startcredits | Basisleben | HP-Mult | Tempo-Mult | Boss-HP-Mult | Boss-Schild-Mult | Boss-Tempo-Mult |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | Echo Base Perimeter | Leicht | 1 | 268 | 200 | 20 | 1,00 | 1,00 | 1,00 | 1,00 | 1,00 |
| 2 | Whiteout Canyon | Leicht bis mittel | 2 | 305 | 215 | 18 | 1,05 | 1,03 | 1,10 | 1,05 | 1,03 |
| 3 | Frozen Lake Crossing | Mittel | 2 | 325 | 235 | 18 | 1,12 | 1,06 | 1,25 | 1,15 | 1,06 |
| 4 | Abandoned Iceworks | Mittel bis schwer | 3 | 345 | 250 | 16 | 1,20 | 1,10 | 1,40 | 1,25 | 1,10 |
| 5 | Shattered Ridge | Schwer | 3 | 365 | 265 | 16 | 1,30 | 1,15 | 1,60 | 1,40 | 1,15 |
| 6 | Glacier Fortress | Sehr schwer | 3 | 385 | 285 | 14 | 1,42 | 1,22 | 1,85 | 1,60 | 1,20 |

Die Steigerung erfolgt nicht nur über die Gegnerzahl, sondern über das Zusammenspiel aus
HP-/Tempo-Multiplikatoren, Routenanzahl und -zuschnitt, Bauflächen, Gegnermix, Basisleben,
Bossmultiplikatoren, Ereignisdichte und schärferen optionalen Zielen. Alle sechs Level nutzen
dieselben vier Einheiten und dieselben sechs Gegnertypen; Startcredits steigen leicht
(200 → 285), um die längeren Wege und teureren Konter bezahlbar zu halten.

## 2. Gegnerzahlen je Level

| Level | Gesamt | Sturmtruppler | Späher | Schildträger | Techniker | AT-ST | AT-AT | Schwere gesamt (AT-ST + AT-AT) |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 268 | 144 | 58 | 22 | 15 | 28 | 1 | 29 |
| 2 | 305 | 207 | 49 | 17 | 12 | 19 | 1 | 20 |
| 3 | 325 | 193 | 73 | 25 | 14 | 19 | 1 | 20 |
| 4 | 345 | 230 | 53 | 22 | 19 | 20 | 1 | 21 |
| 5 | 365 | 120 | 186 | 22 | 16 | 20 | 1 | 21 |
| 6 | 385 | 216 | 80 | 41 | 22 | 25 | 1 | 26 |

Beobachtungen:

- **Level 1** bleibt die Originalwellenfolge (268 Gegner, Hauptweg) und führt Späher (W2),
  AT-ST (W3), Schildträger (W4), Techniker (W5) und AT-AT (W10) schrittweise ein.
- **Level 2** erhöht die Gegnerzahl und öffnet die zweite Route; der Nordplateau-Pfad nimmt
  früh Späher und Sturmtruppler auf, während die Hauptroute die schweren Einheiten trägt.
- **Level 3** verteilt beide Seerouten nahezu gleichmäßig und erhöht Gegnermix, Techniker- und
  Schildträgeranteil; alle Wellen nutzen beide Routen.
- **Level 4** aktiviert drei Werkszugänge mit kombinierten Schildträger-/Technikergruppen und
  dem höchsten Startcreditpolster (250) für die breitere Verteidigung.
- **Level 5** ist das Späher-Level: 186 Späher (51 % aller Gegner) über drei Routen, viele
  gleichzeitige Angriffe, hohe Bedrohung durch Tempo und Mehrfrontendruck.
- **Level 6** hat die meisten Gegner (385), den höchsten Spezialanteil (41 Schildträger,
  22 Techniker, 25 AT-ST) und die stärksten Bossmultiplikatoren.

## 3. Routenverteilung

| Level | Route `main` | Route `north` | Route `south` | Summe | Routen |
|---:|---:|---:|---:|---:|---|
| 1 | 268 (Hauptweg) | – | – | 268 | 1 |
| 2 | 156 (Canyon-Hauptroute) | 149 (Nordplateau-Pfad) | – | 305 | 2 |
| 3 | 184 (Nordsee-Route) | 141 (Südufer-Route) | – | 325 | 2 |
| 4 | 122 (Haupteingang) | 129 (Nordzufahrt) | 94 (Südlicher Containerweg) | 345 | 3 |
| 5 | 130 (Breiter Gebirgspass) | 127 (Gewundener Nordgrat) | 108 (Schmaler Südgrat) | 365 | 3 |
| 6 | 125 (Festungs-Hauptkorridor) | 138 (Gletscherpass) | 122 (Südlicher Zugangsweg) | 385 | 3 |

- Alle Routen beginnen bei x ≈ −17, laufen vollständig als `Path3D`/`Curve3D` innerhalb des
  Spielfelds, sind frei von Bau-Sperrflächen/Gebäuden und enden an der Basis (Level 2–6 an
  eigenen Endportalen; Level 1 an GlacierGate/HangarGate).
- `north` ist in allen Leveln die ID der nördlichen Route (L2 Nordplateau, L3 Südufer,
  L4 Nordzufahrt, L5 Nordgrat, L6 Gletscherpass); `south` existiert ab Level 4.
- Keine Route ist eine Kopie einer anderen: Verlauf, Länge, Straßenstil (14 eigene Stile),
  Start- und Endportal sind je Route eigen. Start- und Endpunkte sind in Levels mit 2–3 Routen
  getrennt; die Mittellinien überlappen sich nicht (Mindestabstand ≥ Summe der halben Breiten
  + 0,40 m). In Level 3 ist die Nordsee-Route (184 Gegner, mehr Stellfläche) der längere
  (ca. 57,8 m), die Südufer-Route (141 Gegner, wenig Baufläche) der kürzere (ca. 46,3 m) Weg.
  Routenlängen: L1 55,7 m; L2 51,5 / 45,7 m; L3 57,8 / 46,3 m; L4 48,4 / 46,1 / 51,1 m;
  L5 48,2 / 54,3 / 43,3 m; L6 40,4 / 52,6 / 45,9 m.

## 4. Wellenverlauf (Gesamtzahl je Welle)

| Welle | L1 | L2 | L3 | L4 | L5 | L6 |
|---:|---:|---:|---:|---:|---:|---:|
| 1 | 10 | 11 | 11 | 12 | 13 | 15 |
| 2 | 16 | 17 | 18 | 19 | 20 | 19 |
| 3 | 17 | 22 | 23 | 25 | 26 | 26 |
| 4 | 21 | 25 | 27 | 29 | 31 | 31 |
| 5 | 23 | 31 | 34 | 35 | 39 | 37 |
| 6 | 28 | 34 | 38 | 38 | 41 | 41 |
| 7 | 32 | 39 | 43 | 45 | 48 | 47 |
| 8 | 40 | 43 | 46 | 50 | 53 | 52 |
| 9 | 47 | 49 | 53 | 56 | 61 | 61 |
| 10 (Boss) | 34 | 34 | 32 | 36 | 33 | 56 |
| **Summe** | **268** | **305** | **325** | **345** | **365** | **385** |

Welle 9 ist in jedem Level die größte Vor-Boss-Welle; Welle 10 enthält jeweils genau einen
AT-AT mit levelabhängigem Begleitschutz. Level 6 hat die zahlenmäßig größte Bossbegleitung
(55 Begleiter zusätzlich zum AT-AT). Die vollständige Zusammensetzung jeder einzelnen Welle
steht in `docs/HOTH_PLANET_CAMPAIGN.md` §2.

## 5. Bosswerte

Basis-AT-AT (`GameData.enemy("atAt")`): 3.600 LP, Tempo 15,0, Rüstung 6,0, Schildpool 300,
Durchbruchschaden 20, Kopfgeld 300. Effektivwerte je Level:

| Level | Boss | HP-Mult | Effektive LP | Schild-Mult | Effektiver Schildpool | Tempo-Mult | Effektives Tempo | Begleitschutz |
|---:|---|---:|---:|---:|---:|---:|---:|---|
| 1 | AT-AT | 1,00 | 3.600 | 1,00 | 300 | 1,00 | 15,00 | 4 AT-ST, 6 Späher, 2 Schildträger, 3 Techniker, 18 Sturmtruppler |
| 2 | AT-AT im Canyon | 1,10 | 3.960 | 1,05 | 315 | 1,03 | 15,45 | 3 AT-ST, 4 Späher, 2 Schildträger, 2 Techniker, 22 Sturmtruppler |
| 3 | AT-AT über dem Eis | 1,25 | 4.500 | 1,15 | 345 | 1,06 | 15,90 | 3 AT-ST, 8 Späher, 3 Schildträger, 3 Techniker, 14 Sturmtruppler |
| 4 | AT-AT im Werk | 1,40 | 5.040 | 1,25 | 375 | 1,10 | 16,50 | 4 AT-ST, 6 Späher, 3 Schildträger, 4 Techniker, 18 Sturmtruppler |
| 5 | AT-AT am Hauptkamm | 1,60 | 5.760 | 1,40 | 420 | 1,15 | 17,25 | 4 AT-ST, 10 Späher, 3 Schildträger, 3 Techniker, 12 Sturmtruppler |
| 6 | AT-AT vor der Festung | 1,85 | 6.660 | 1,60 | 480 | 1,20 | 18,30 | 5 AT-ST, 10 Späher, 7 Schildträger, 4 Techniker, 29 Sturmtruppler |

Phasen (alle Level gemeinsam): Phase 1 Vormarsch (100–66 %), Phase 2 Verteidigungsschild
(66–33 %, 45 % Schadensabsorption, Pool 300 × `shield_mult`, Bruch → 7,5 s Abklingzeit,
Wiederaufladung auf 190), Phase 3 kritischer Zustand (≤ 33 %, Schild aus, Tempo × 0,82),
Phase 4 Zerstörung. Während des Bossphasenwechsels sind dynamische Ereignisse für 8 s gesperrt.
Level 6 kombiniert den höchsten Boss-LP-Pool, den größten Schildpool, das höchste Tempo und
die stärkste Begleitung mit Schildträgern und Technikern auf allen drei Routen.

## 6. Wirtschaftsabstimmung

| Level | Startcredits | Basisleben | Wellenstart-Bonus (Summe W1–W10) | Wellenabschluss-Bonus (Summe W1–W10) | Supply-Drop | Credits bei Levelabschluss | Freischaltung |
|---:|---:|---:|---:|---:|---:|---:|---|
| 1 | 200 | 20 | 190 | 525 | +75 | 0 | Whiteout Canyon |
| 2 | 215 | 18 | 190 | 525 | +75 | 0 | Frozen Lake Crossing |
| 3 | 235 | 18 | 190 | 525 | +80 | 0 | Abandoned Iceworks |
| 4 | 250 | 16 | 190 | 525 | +85 | 0 | Shattered Ridge |
| 5 | 265 | 16 | 190 | 525 | +65 | 0 | Glacier Fortress |
| 6 | 285 | 14 | 190 | 525 | +60 | 0 | – (Finale) |

- **Wellenboni:** Startbonus `10 + 2 × (Welle − 1)` (10 … 28, Summe 190); Abschlussbonus
  `25 + 5 × Welle` (30 … 75, Summe 525). Diese Boni sind in allen Leveln identisch.
- **Kopfgeld:** Gegnerbelohnungen bleiben unverändert aus `GameData` (z. B. AT-AT 300);
  `reward_mult` ist in allen Leveln 1,0. Kein zusätzliches Abschlussgeld (`credits_on_clear` 0);
  die Belohnung ist die Freischaltung des nächsten Levels sowie Medaillen/Wertung aus optionalen
  Zielen.
- **Startcredits:** +15 je Levelstufe (200 → 285) gleichen die längeren Wege, mehr Bauflächen
  und höhere Gegnerdichte aus. Die Wirtschaft startet pro Level neu; es gibt keine Übertragung
  von Credits zwischen Leveln.
- **Leben:** 20 → 18 → 18 → 16 → 16 → 14. Ein AT-AT-Durchbruch kostet 20 Leben und beendet in
  jedem Level die Mission sofort; die Leben sind damit ein zusätzlicher Schwierigkeitshebel.
- **Ereignis-Credits:** Supply-Drop-Werte sinken ab Level 4 wieder (85 → 65 → 60), um die
  Wirtschaft trotz höherer Startcredits nicht ausufern zu lassen.

## 7. Optionale Missionsziele und Ereignisse

### 7.1 Missionsziele je Level

„Aktiv“ ohne Klammer = Standardwert aus `MissionObjectives.DEFS`. Zahlen in Klammern sind
Level-Overrides (Zielwert). Ausgeschlossene Ziele sind mit „–“ markiert.

| Ziel | Standard | L1 | L2 | L3 | L4 | L5 | L6 |
|---|---|---|---|---|---|---|---|
| `base_defender` (Basisleben bei Sieg) | 16 von 20 | 16/20 | 14/18 | 14/18 | 13/16 | 13/16 | 11/14 |
| `efficient_defense` (max. Durchbrüche) | 2 | 2 | 2 | 2 | 2 | 2 | 2 |
| `tactical_specialist` (aktive Spezialfähigkeiten) | 3 | 3 | – | 3 | 3 | 3 | 3 |
| `heavy_threat` (schwere Gegner besiegen) | 12 | 12 | 12 | 14 | 16 | 20 | 24 |
| `elite_hunter` (AT-AT-Besiegungszeit) | 80 s | 80 s | 75 s | 75 s | 70 s | 60 s | 55 s |
| `synergy_expert` (verschiedene Synergien) | 3 | 3 | 3 | 2 | 2 | 3 | 3 |
| `unit_master` (Einheit auf Skill-Tree-Stufe 5) | ja | ja | ja | ja | – | ja | ja |

- In Level 1 sind alle sieben Standardziele aktiv; Level 2 schließt `tactical_specialist` aus
  (Fokus auf die erste Zwei-Routen-Verteidigung), Level 4 schließt `unit_master` aus (Fokus auf
  Industrie-Kombinationen). Alle übrigen Level haben alle sieben Ziele.
- Standard-Credits für erfüllte Ziele (aus `DEFS`, sofern nicht überschrieben): `tactical_specialist`
  +60, `heavy_threat` +50, `synergy_expert` +50, `unit_master` +40; die übrigen Ziele geben
  Medaille/Wertung ohne Creditbonus. Overrides in den Leveln ändern Zielwerte/Texte, nicht die
  Creditwerte.
- Die Zielzeit für `elite_hunter` sinkt von 80 s auf 55 s, die geforderte schwere Abschusszahl
  steigt von 12 auf 24, die erlaubten Durchbrüche bleiben bei 2, relativ gesehen sinken die
  erlaubten Leben (80 % der Basisleben, in Level 6 11/14).

### 7.2 Dynamische Ereignisse je Level

| Level | Erlaubte Ereignisse | Overrides | Feste Zonen | Verstärkungsroute/-gruppe |
|---:|---|---|---:|---|
| 1 | `blizzard`, `supply_drop`, `ice_instability`, `enemy_reinforcement` | – | 2 | `main`: 5 Sturmtruppler + 2 Späher |
| 2 | `blizzard`, `supply_drop`, `enemy_reinforcement` | „Whiteout-Böen“, Nordplateau-Verstärkung | 0 | `north`: 4 Sturmtruppler + 2 Späher |
| 3 | `ice_instability`, `blizzard`, `supply_drop` | „Eisinstabilität“ (Radius 3,4, −30 % Tempo), „Schneetreiben über dem See“, +80 Credits | 3 | – |
| 4 | `supply_drop`, `enemy_reinforcement`, `ice_instability`, `blizzard` | „Versorgungskonvoi“ +85, „Kühlmittel-Leck“ (−35 % Tempo), „Energieausfall“ | 1 | `south`: 3 Sturmtruppler + 2 Späher + 1 Schildträger |
| 5 | `blizzard`, `supply_drop`, `ice_instability`, `enemy_reinforcement` | „Starke Windböen“ (Gewicht 4,0), +65 Credits | 3 | `north`: 4 Sturmtruppler + 3 Späher + 1 Schildträger |
| 6 | `blizzard`, `supply_drop`, `ice_instability`, `enemy_reinforcement` | „Gletschersturm“ (Gewicht 4,0, max. 3), +60 Credits, Versuche alle 10–18 s | 3 | `north`: 4 Sturmtruppler + 2 Schildträger + 2 Späher + 1 Techniker |

Alle negativen Ereignisse laufen über den bestehenden Ablauf `idle → warning → active → idle`
mit Vorwarnung; keine Ereignisse in Welle 10, bei anwesendem Boss oder während der 8-Sekunden-
Bossphasensperre. Seeds: 20261226, 20261227, 20261228, 20261229, 20261230, 20261231.

## 8. Tests und Ergebnisse

### 8.1 Automatisierte Tests (Headless, Godot 4.8)

- **Neue Kampagnensuite `tests/test_hoth_campaign.gd` (12 Tests):** Registrierung/Validierung
  aller sechs Level; Vollständigkeit der Routen innerhalb des Spielfelds und frei von
  Bau-Sperren; Laden von Pfaden, Spawns und Zielfluss je Level; Platzierbarkeit aller vier
  Einheiten und Blockade der Routen; Wirtschaft, Wellen, Boss, Sieg, Niederlage und Neustart je
  Level; Bossstatistiken laut Levelkonfiguration; Routen-Stresstest mit gleichzeitiger Bewegung
  auf allen Routen, Tod/Freigabe und Pool-Wiederverwendung auf neuer Route; Ereignisse und
  Missionsziele je Level; Fortschritt, Freischaltungskette, Speichern/Laden und Migration alter
  Stände; kompletter Kampagnenspielablauf inklusive gesperrter Auswahl; Kampagnenmenü mit sechs
  Karten, Sperrstatus, Fortschritt und unterschiedlichen Vorschaubildern; monotone
  Schwierigkeitskurve (Gegnerzahl, Bedrohungswert, Boss-HP-Multiplikator, Routen, Basisleben).
  Ergebnis im Abschlusslauf: **12/12 bestanden**.
- **Routensuite `tests/test_routes_system.gd` (8 Tests, überarbeitet):** einzelner Hauptweg in
  Level 1; gültige, unterschiedliche Routen und Visuals aller Level; **neuer Test
  `test_route_styles_terminals_and_non_overlapping_roads`:** 14 weltweit eindeutige
  Straßenstile, je Level eindeutige Start-/Endtypen, vorhandene und ausgerichtete
  Start-/Endportale mit eigenen Meshes, Fahrbahn-Mesh bis in die Portale, getrennte Endpunkte
  und Nicht-Überlappung aller Straßen (Mindestabstand ≥ halbe Breiten + 0,40 m);
  Routenverteilung der Wellen inklusive HUD-Vorschau; Spawns auf den zugewiesenen Routen;
  Besiegen/Zielerreichung auf allen Routen und Pool-Bereinigung; Pool-Wiederverwendung löscht
  die alte Routenreferenz; Platzierung blockiert jede Route und Routenwarnungen werden
  zurückgesetzt. Ergebnis im Abschlusslauf: **8/8 bestanden**.
- **Angepasste bestehende Suiten** (sechs Level, Einzelroute in Level 1, neue Wellenzahlen):
  `test_campaign_architecture`, `test_campaign_screen`, `test_game_scene`,
  `test_hoth_world`, `test_prep_window`, `test_phase2_integration`, `test_dynamic_events`,
  `test_mission_objectives`, `test_phase4_4_qa`, `test_skill_trees`, `test_hud`,
  `test_original_waves_game`, `test_wave_manager`, `test_ui_ux_overhaul`.
- **Testprofil:** `tests/test_profiles.json` enthält `test_hoth_campaign` in den Modulen
  `core`, `campaign`, `progression`, `waves`, `routes`, `events`, `objectives`, `world`, `ui`
  sowie in der Integrationsgruppe; Dateiregeln für `hoth_levels.gd`, `level_themes.gd`,
  `campaign_*.gd`, `campaign_screen.gd`, `hud.gd`, `hoth_world.gd`, `route_visuals.gd` und
  Welt-Fallback sind ergänzt.

**Abschlussläufe:**

- Modultests (Module `campaign, core, waves, routes, events, objectives, world, progression, ui, placement`):
  **33 Suiten, 296/296 Tests bestanden**, 346 s (Wrapper, ohne Import), Exit 0.
- Integrationstests (`module_test.ps1 -Module campaign -Tier integration`, 14 Suiten inkl. `test_hoth_campaign`):
  **14 Suiten, 127/127 Tests bestanden**, 285 s (Wrapper, ohne Import), Exit 0
  (`test_abilities`, `test_campaign_architecture`, `test_campaign_screen`, `test_dynamic_events`,
  `test_game_scene`, `test_hoth_campaign`, `test_original_waves_game`, `test_phase2_integration`,
  `test_phase4_4_qa`, `test_prep_window`, `test_routes_system`, `test_skill_tree_integration`,
  `test_synergies`, `test_ui_style`).
- Vollständige Regression (`tools/dev/full_test.ps1`, alle Suiten in `tests/test_*.gd`):
  **49 Suiten, 487/487 Tests bestanden**, 551 s, Exit 0, 0 `SCRIPT ERROR`/Parse Error;
  eine vorbestehende ObjectDB-Leakwarnung beim Beenden (1 Instanz, bereits im
  Architektur-Lauf dokumentiert).
- **Runde 27.12.2026 (Rotation, Holo-Weg, Levelüberholung):** vollständige Regression
  `tools/dev/full_test.ps1`: **50 Suiten, 507/507 Tests bestanden, 0 Fehler**, 525 s, Exit 0,
  0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende ObjectDB-Leakwarnung. Die Balancewerte (Wellen, Gegnerzahlen,
  LP-/Tempo-Multiplikatoren, Kosten, Schaden, Basisleben) blieben unverändert; nur die
  L1-Eisereigniszonen und die Routenverläufe wurden angepasst (Details:
  `docs/PLANET_ROTATION_AND_MISSION_ROUTES.md`).

### 8.2 Visuelle QA bei 1920 × 1080

- Szenario `campaign` in `tools/qa/qa_campaign.gd`, gestartet über
  `tools/qa/run_qa.ps1 -Scenario campaign`: **38 Screenshots**, Auflösung **1920 × 1080**,
  `QA_DONE failures=0`, Exit 0.
- Abgedeckt: Hoth-Levelauswahl gesperrt (1/6 freigeschaltet, Sperrstatus sichtbar) und
  freigeschaltet (sechs Karten mit Wertung); je Level Gesamtansicht, Routenübersicht,
  Umgebungsansicht, typische Kampfaufnahme, Bosskampf mit Bossleiste, Missionsziele und
  Vorbereitungsfenster; zusätzlich die Levelkarten-Vorschauen.
- Alle Aufnahmen wurden über Kontaktbögen (Kampagne + je ein Bogen pro Level) tatsächlich
  angesehen. Gefundene und behobene Darstellungsfehler: zu hohe Gelände-/Deko-Objekte im Süden
  von Level 4–6 und im Canyon (Standardkamera verdeckt) → Höhen/Positionen reduziert bzw.
  Kamera-Korridor in `HothTerrain.height_at` freigehalten; Kampf-/Boss-Kameraposen zu weit
  entfernt → Staging in `qa_campaign.gd` näher an Kämpfe/Boss herangeführt; fehlende
  N/S-Routen-Zeilen im HUD bei Levelwechsel → `_ensure_situation_route_rows`; Eisrisse auf dem
  See warfen SurfaceTool-Fehler → `HothGeometry.begin()` ergänzt.
- **Straßen-/Portal-Review (Überarbeitung 26.12.2026):** eigenes temporäres QA-Szenario mit
  **40 Screenshots** bei 1920 × 1080 (`QA_DONE failures=0`, Exit 0): je Level Übersicht,
  Routenübersicht sowie jede Route als Start- und Endaufnahme. Alle sechs Kontaktbögen wurden
  angesehen: Fahrbahnen laufen bündig in die Portale, Start und Ende sind je Route und Level
  unterscheidbar, keine Überlappungen oder sichtbaren Geländeschnitte; kein Nachbesserungsbedarf.
  Das temporäre Szenario wurde nach der Prüfung entfernt.
- **Runde 27.12.2026 (Rotation, Holo-Weg, alle sechs Level):** Szenario `campaign`
  (`tools/qa/qa_campaign.gd`): **180 Checks ok, 0 Fehler, 35 Screenshots** (Rotation mit
  Trägheit/Stillstand, Drag ab Marker, 3 vorn/3 hinten, fünf Wegsegmente mit Fortschritt,
  Platzhalter, Karten, Performance). Szenario `levels` (`tools/qa/qa_levels.gd`): **465 Checks
  ok, 0 Fehler, 97 Screenshots** (je Level Übersicht, jede Route Start/Rückseite/Ende,
  L1-Höhle in acht Ansichten, Gegner/Bedrohungsindikatoren, Angriff, Welle 1, Boss, Sieg,
  Niederlage, Neustart; `Path3D`/`Curve3D`-Konsistenz, Öffnungsbreiten, alle sechs Gegnertypen
  je Route). Alle Aufnahmen bei 1920 × 1080 wurden gesichtet; Balance- und Wellendaten sind
  unverändert.
- Die übrigen Spielauflösungen bleiben unverändert; die vollständige visuelle Testreihe wurde
  ausschließlich bei 1920 × 1080 durchgeführt.

### 8.3 Grenzen der Aussage

- Die Automatik prüft Daten, Spiellogik, Routenbewegung, Pool-Wiederverwendung, Bosswerte,
  Ereignisse, Ziele, Freischaltung, Speicherung und die Monotonie der Schwierigkeitsparameter.
- Vollständige 10-Wellen-Durchläufe mit jeder möglichen Turmaufstellung und jedem Skill-Tree-Build
  wurden nicht automatisiert durchgespielt; die Balancewerte sind datengetrieben abgestimmt und
  über die Kurven-/Bedrohungsprüfung sowie die Einzel- und Integrationstests abgesichert.
- Die Fenster-QA prüft die Darstellung bei 1920 × 1080; andere Auflösungen wurden nicht erneut
  visuell getestet.
