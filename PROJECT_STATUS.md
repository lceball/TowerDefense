# Projektstatus – Star Fight (Godot 4.8)

Stand: **28.12.2026** – **Tiefenüberarbeitung der Venator-Kommandobrücke
(Phase 7)** (siehe Abschnitt 0z): Alle Brückenobjekte, die 14 Besatzungsfiguren,
die Textur-Bibliothek und die Venator-Außenhaut wurden mit deutlich mehr
Low-Poly-Details neu gebaut; der Holo-Projektor zeigt jetzt ein Planetensystem
(Hoth, Wüstenplanet, Ozeanplanet, Gasriese, Mond, Mini-Venator) und das
Hauptmenü zoomt bei „Spiel starten“/„Fortsetzen“ mit dem neuen Kamera-Anker
`projector` direkt darauf. Fenster-QA 1920×1080: `menu` 60 Checks / 10 Shots /
0 Fehler, `hq` 123 Checks / 14 Shots / 0 Fehler, `save` 92 Checks / 21 Shots /
0 Fehler; Shots gesichtet und aktualisiert. Details
`docs/VENATOR_COMMAND_BRIDGE_OVERHAUL.md` Abschnitt 13. Modultests
`test_main_menu` 12/12, `test_headquarters` 8/8, `test_space_menu` 7/7;
vollständige Regression: 53 Suiten, 544/544 Tests, 544 bestanden, 0 fehlgeschlagen
(Headless, Exit 0, 0 `SCRIPT ERROR`, 1 vorbestehende ObjectDB-Leakwarnung, 1081 s).
Kein Commit/Push.

Davor: **28.12.2026** – **Texturen, Besatzung und Darstellungsfehler nachgebessert
(Phase 6)** (siehe Abschnitt 0y): Neue prozedurale Oberflächentexturen
(`SurfaceTextureLibrary`, triplanar, gecacht) für Hülle, Panzer, Boden, Rahmen, Stoff,
Klonrüstung, Details, Displays (Albedo + Emission), Holo-Scanlinien, Hoth und die
Venator-Außenhaut – keine externen Bilddateien. Kopflose Besatzung behoben: Die
Kopfgeometrie lag auf Brusthöhe im Oberkörper; sie hängt jetzt als eigenes Surface
unter dem Kopf-Pivot `Head` und dreht sich mit der Idle-Animation. Außerdem:
Einheitensockel quer zur Kamera (alle vier Einheiten sichtbar, Scale 0,82, Kamera-Anker
`units` angepasst, 501st-Wächter verschoben) und Offizier am Kommandositz nach links
hinter den Sessel versetzt. Fenster-QA 1920×1080: `menu` 59 Checks / 10 Shots / 0 Fehler,
`hq` 123 Checks / 14 Shots / 0 Fehler, `save` 92 Checks / 21 Shots / 0 Fehler; Shots
gesichtet und aktualisiert. Details `docs/VENATOR_COMMAND_BRIDGE_OVERHAUL.md` Abschnitt 12.
Modultests `test_main_menu` 12/12, `test_headquarters` 8/8, `test_space_menu` 7/7;
vollständige Regression: 53 Suiten, 544 Tests, 544 bestanden, 0 fehlgeschlagen (Headless,
Exit 0, 0 `SCRIPT ERROR`, 1 vorbestehende ObjectDB-Leakwarnung, 961 s). Kein Commit/Push.

Davor: **28.12.2026** – **Venator-Kommandobrücke komplett neu gebaut und als gemeinsame
Brückenwelt für Hauptmenü und HQ-Hub (Phase 5)** (siehe Abschnitt 0x): Die Brücke wurde
vollständig neu modelliert (`scripts/world/venator_window.gd`), Hauptmenü und HQ sind zwei
Zustände derselben Welt mit Kamerafahrten zu jeder Station, Stationspanel für Start
(drei Speicherplätze) und Beenden; Fenster-QA `menu` 59/10, `hq` 123/14, `save` 92/21,
`campaign` 217/37 Checks/Shots, 0 Fehler; vollständige Regression 53 Suiten, 544/544 Tests
(959 s). Details `docs/VENATOR_COMMAND_BRIDGE_OVERHAUL.md`.

Davor: **28.12.2026** – **Hauptmenü-Überarbeitung, Design-System und Venator-Kommandobrücke
(Phase 4)** (siehe Abschnitt 0w): Das Hauptmenü rendert eine eigene 3D-Kulisse
(`VenatorWindow`: Venator vor Hoth, Brückenfenster, Konsolen, Besatzung) hinter der
überarbeiteten Brückenkonsole; zentrales Design-System `RepublicDesign`; der bisherige
Hangar-Hub wurde durch die interaktive Venator-Kommandobrücke ersetzt (`HQHangar`/
`HQShip` umgebaut). Fenster-QA `menu` 21 Checks/7 Shots, `hq` 123/14, `save` 92/21,
`campaign` 214/37; vollständige Regression 53 Suiten, 541/541 Tests (822 s). Details
`docs/VENATOR_BRIDGE_AND_DESIGN_SYSTEM.md`.

Davor: **28.12.2026** – **Interaktives 3D-Hauptquartier (Phase 3): Hangar, Raumschiff
„RRV Nordlicht“, Strategietisch, Missionsbesprechung, Einheiten- und Schiffsstation**
(siehe Abschnitt 0v): eigenständige 3D-Szene `scenes/headquarters.tscn` im SubViewport mit
fester Kamera und 2D-Overlay; Spielfluss Hauptmenü → HQ → Strategietisch → bestehende
`GalaxySelection` → Hoth-Mission → Ergebnisbildschirm → HQ sowie Fortsetzen/Checkpoint
über das HQ; neue Suite `tests/test_headquarters.gd` 8/8 grün; Fenster-QA 1920×1080 `hq`
(123 Checks, 0 Fehler, 14 Screenshots), `save` (92 Checks, 0 Fehler, 21 Screenshots) und
`campaign` (214 Checks, 0 Fehler, 37 Screenshots); Details `docs/HEADQUARTERS.md`.
Vollständige Regression: 53 Suiten, 539 Tests, 539 bestanden, 0 fehlgeschlagen (Headless, Exit 0, 0 `SCRIPT ERROR`, 1 vorbestehende ObjectDB-Leakwarnung wie in der Baseline, 804 s). Kein Commit/Push.

Davor: **28.12.2026** – **Kampagnen-Speichersystem (Phase 2): drei Spielstände,
versionierte Saves, sichere Wellen-Checkpoints, Autosave, Medaillen und Rekorde** (siehe
Abschnitt 0u): `SaveManager` unter `user://saves/` (`save_version = 1`), Einheiten mit
individuellem Fortschritt im Checkpoint, „Fortsetzen“ im Hauptmenü, Speicherplatz-Auswahl
mit Bestätigungen und Backup-Wiederherstellung, Legacy-Migration mit Sicherung (echte
Nutzerdaten geprüft, `settings.cfg` unverändert), Fenster-QA 1920×1080 `save` (82 Checks,
0 Fehler, 18 Screenshots), `test_save_system.gd` 9/9 grün, fokussierte Gruppe 49/49 grün.
Vollständige Regression: **52 Suiten, 531/531 Tests bestanden** (762 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende ObjectDB-Leakwarnung). Details `docs/CAMPAIGN_SAVE_SYSTEM.md`.
Kein Commit/Push.

Davor: **28.12.2026** – **Low-Poly-Art-Direction-Overhaul: gesamtes Spiel auf Premium Stylized
Low-Poly Sci-Fi umgestellt** (siehe Abschnitt 0t): Einheitliche Facettengeometrie und ein
zentrales Low-Poly-Materialsystem für Echo Base, alle sechs Hoth-Level, Deko, Schiffe,
Hologramm-Projektor und Effekte; `visual_style.gd` und `AGENTS.md` als verbindliche
Art-Direction. Sichtprüfung 1920×1080 mit neuem Szenario `art` (30 Screenshots, 0 Fehler) und
`campaign` (37 Screenshots, 0 Fehler); Messung: Menü 106.020, Projektor 7.652, Echo Base
14.204, Level 67.136–79.868 Dreiecke; Benchmark ohne Rückschritt (`enemies100` 106,5 fps,
`combat` 103,3 fps, `wave8` 109,7 fps). Details `docs/LOW_POLY_VISUAL_OVERHAUL.md`.
Fokussierte Tests 125/125 grün; vollständige Regression **51 Suiten, 522/522 Tests bestanden**
(742 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende ObjectDB-Leakwarnung).
Kein Commit/Push.

Davor: **28.12.2026** – **Marker am inneren Planeten verankert, Hologramm-Blase als eigene Schicht**
(siehe Abschnitt 0r): Hierarchie- und Transformationsprüfung der Planetenauswahl (Hierarchie-Dump,
Koordinatenvergleich je Bild): Marker, Oberfläche, Wolken und Kampagnenweg teilen bereits die
Basis von `Orientation`, keine gegenläufige Rotation. Ursache des Eindrucks „Punkte auf der
Blase": Die transparenten Schalen lagen im Rotationsrahmen und Marker ragten darüber hinaus;
am Limb blieben sie bis 14 % des Radius voll deckend im leuchtenden Glasrand. Neu:
`Orientation/Markers` als eigene Marker-Gruppe am inneren Planeten, `HoloShell` (Atmosphere +
ausgeblendetes HoloGrid) als kamera-zugewandte, nicht mitdrehende Blase mit unverändertem
Material, Radius 1,085 und Parametern; Marker flacher (`BASE_SCALE` 0,80, kürzere Lichtsäule),
frühere Randblende (0,20 R). Fenster-QA `planetmarker` vorher/nachher (18 Screenshots, 0 Fehler,
inkl. Trägheit yaw 0,705 → 1,727 rad) und `campaign` (210 Checks ok, 37 Screenshots) gesichtet;
fokussierte Tests 74/74 grün; vollständige Regression **51 Suiten, 519/519 Tests grün**
(854 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende ObjectDB-Leakwarnung). Kein Commit/Push.

Davor: **27.12.2026** – **Ruhige Truppen, schönere Planetenauswahl, Marker fest auf der Scheibe**
(siehe Abschnitt 0q): Truppen-Flimmern behoben (Facettenkennung, Patch-Salz und Lackabplatzer
im Objektraum statt in Weltkoordinaten; laufende und drehende Truppen behalten ihren
Facettenton je Fläche); Planetenauswahl mit neuem Oberflächen-Shader (Terminator, Hemisphere-
Ambient, Rim, Glanz), Hoth als helle Eiswelt mit blauen Gletscherbecken und dunklen Hochgraten,
kontrastreichere Wüste/Ozeanwelt, Platzhalter mit 1280 Dreiecken, Atmosphäre als schmaler Saum
(ATMO_RADIUS 1,085) statt großem Ballon; Marker kompakter und mit Randblende, die sie weich
ausblendet, bevor sie die Planetenscheibe verlassen (2D-Schloss und Beschriftung noch früher),
`frozen_lake` etwas weiter innen. Fenster-QA `galaxycheck` 0 Fehler (13 Screenshots), `flicker`
0 Fehler (3 Nahaufnahmen), fokussierte Tests 107/107 grün; vollständige Regression
**51 Suiten, 519/519 Tests grün** (867 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende
ObjectDB-Leakwarnung). Kein Commit/Push.

Davor: **27.12.2026** – **Figuren-Feinschliff und lebendigere Weltraum-Kulisse** (siehe
Abschnitt 0p): Alle zehn Figuren nachgeschärft (tieferer Facettenton, kräftigere Facettentöne
und leicht gedämpftes Weiß auf Klon- und Sturmtruppler-Rüstung, kürzere nach außen geneigte
Ahsoka-Montrals, runde Anakin-Schulterkappe mit Lederriemen, schmalerer schräger
Schildträger-Schild mit kalter Stahlplatte); Hauptmenü-Hintergrund mit drei neuen Begleitschiffen
(Consular-Fregatte, zwei Gozanti-Kreuzer), 14 Jägern in vier Staffeln, Turbolaser-Gefecht mit
Einschlagsblitzen und einem brennenden Schiff, das in Schleife rauchend in den Planeten stürzt
und explodiert; Sternenzerstörer, Venator, Jäger und Speeder überarbeitet. 10 Nahaufnahmen im
echten Fenster (1920×1080) gesichtet; Fenster-QA `smoke` 0 Fehler (4 Screenshots), `levels`
0 Fehler (97 Screenshots); vollständige Regression **51 Suiten, 519/519 Tests grün** (853 s,
Exit 0). Kein Commit/Push.

Davor: **27.12.2026** – **Low-Poly-Figurenmaterialien** (siehe Abschnitt 0o): Alle Figuren
(Klon-Soldat, Klon-Schwerer, Ahsoka, Anakin, Sturmtruppler, Schneespäher, Schildträger,
Feldtechniker, AT-ST, AT-AT) nutzen neue Low-Poly-Presets mit klaren Farbflächen, Facettentönen,
harten Facettenkanten, Lackschaden-Inseln, Schneekappen und ohne Körnung/Relief; Läufer tragen
grobe Panzerplatten. 10 Nahaufnahmen im echten Fenster (1920×1080) geprüft; Fenster-QA `smoke`
0 Fehler, `levels` 0 Fehler (97 Screenshots); vollständige Regression **51 Suiten, 519/519 Tests
grün** (804 s, Exit 0). Kein Commit/Push.

Davor: **27.12.2026** – **Ruckler beim Auswählen/Platzieren behoben, Hauptmenü, Flugstaffeln,
Low-Poly-Figuren** (siehe Abschnitt 0n): Turmvorrat mit Vorlagen + schnellen Kopien und
Pipeline-Warm-up nach Grafikwechsel (Bauauswahl 9–10 ms statt 33–66 ms, Platzieren 12–21 ms
statt 43–85 ms; Messung RTX 4070, 1920×1080); Hauptbildschirm mit neuem Overlay und neuen
UI-Bausteinen, Jäger in festen Staffeln mit Hüllenabstand; Klone, Anakin, Ahsoka, Gegner und
Schiffe/Requisiten als facettierte Low-Poly-Modelle. Neue Suite `test_visual_warmup.gd`
(8 Tests); vollständige Regression **51 Suiten, 519/519 Tests grün** (842 s, Exit 0). Kein Commit/Push.

Davor: **27.12.2026** – **Low-Poly-Pass für alle 3D-Objekte** (siehe Abschnitt 0m): Alle
restlichen glatten oder hoch aufgelösten Godot-Primitive sind durch facettierte Meshes mit
flachen Normalen ersetzt (Holo-Projektor, Planetenschalen, Missionsmarker, Schutzkuppel,
Partikel/Feuerbälle, Motorleuchten, Dampf, Sabre-Klingen, Strahlen); Planet Hoth 1280 statt
5120 Dreiecke, Platzhalter 320; Primitive in der Systemansicht −37 %; Fenster-QA 610 Checks
(Level) und 210 Checks (Kampagne) ohne Fehler; vollständige Regression **50 Suiten,
509/509 Tests grün** (524 s, Exit 0). Kein Commit/Push.

Davor: **27.12.2026** – **Grafik-Überholung und neue Grafikoptionen** (siehe Abschnitt 0l):
Hardsurface-, Schnee-, Eis-, Straßen- und Himmel-Shader überarbeitet, weiche Partikel und
HDR-Leuchten, Blitzlicht-Pool; vier neue Optionen (Debanding, Tonemapping, Bodendunst, SSR)
inklusive Profilen; vollständige Regression 50 Suiten, 509/509 Tests grün (586 s, Exit 0).
Kein Commit/Push.

Davor: **27.12.2026** – **Halo-Ringe, Greif-Faktor 1:1 und statische Wolken** (siehe
Abschnitt 0k): Oberfläche, Marker und Weg sind starr; die gekippten Orbit-Ringe, die beim
Maus-Drehen über die Planetenscheibe wanderten, sind jetzt ein kamera-zugewandter Halo
außerhalb der Scheibe; die Greif-Drehung folgt dem Zeiger in Übersicht und Zoom 1:1; Wolken
drehen starr mit. Fenster-QA 1920×1080 mit 210 Checks/0 Fehlern/37 Screenshots (110 fps);
Regression 50 Suiten, 509/509 Tests grün (596 s, Exit 0). Kein Commit/Push.

Davor: **27.12.2026** – **Karussell-Drehung und aufgeräumte Planetenauswahl** (siehe
Abschnitt 0j): die drei Planeten liegen auf einem zyklischen Ring und wechseln als gerichtete
Drehung nach links/rechts mit Umlauf hinter dem Zentrum und Wrap-around; Overlays synchron
nach jedem Drag-Schritt; Missionsweg an Marker-Reveal gekoppelt; Wähler, Panels,
Steuerungskarte und Richtungslabels neu gesetzt; Fenster-QA 208 Checks/37 Screenshots;
Regression 50 Suiten, 509/509 Tests grün (581 s, Exit 0). Kein Commit/Push.

Davor: **27.12.2026** – **Levelspezifische Start-/Endbauwerke, eigene Basisanlagen, lebendigere
Karten ohne Laternen** (siehe Abschnitt 0i): 26 eigene Landmarken für Level 2–6, fünf eigene
Basisanlagen statt der nur in Level 1 sichtbaren Echo Base, flache Fahrbahn-Chevrons,
animierte Dampf-/Schneeschwaden und Rotoren, alle Laternen/Leuchtfeuer entlang der Strecke
entfernt; Fenster-QA 1920×1080 mit 610 Checks/97 Screenshots (alle sechs Level), vollständige
Regression **50 Suiten, 508/508 Tests grün** (605 s, Exit 0). Kein Commit/Push.

Davor: **27.12.2026** – **Planetenrotation, holografischer Missionsweg und Hoth-Levelüberholung**
(siehe Abschnitt 0h): kameraausgerichtete Quaternionen-Rotation mit Trägheit, sechs Marker auf
Vorder-/Rückseite mit kreuzungsfreiem Holo-Weg, 14 neu geformte Gegnerrouten, geschlossene
Start-/Zielportale, reparierte Level-1-Höhle, Bedrohungskanten/Chevrons statt Kreisen;
Fenster-QA 1920×1080 mit 180 Checks/35 Screenshots (Planetenauswahl) und 465 Checks/97
Screenshots (alle sechs Level), vollständige Regression siehe Abschnitt 0h. Kein Commit/Push.

Früherer Stand: **26.12.2026** – **Phase 2: Advanced Gameplay Variety** plus **Architektur-, Workflow- und
Performance-Runde** (modulare Wellenvorschau, gestuftes Testsystem, Entwicklungswerkzeuge,
Gegner-Visual-LOD, Karten/Doku). **48 Suiten, 473/473 Tests grün** (Headless, Exit 0, keine
`SCRIPT ERROR`), Fenster-QA bei 1920×1080 (Phase-2-Belegbilder + neuer Smoke-Lauf),
Benchmark vorher/nachher dokumentiert. **Nachtrag 26.12.2026:** Hoth-Kampagne mit sechs
Leveln integriert, **49 Suiten, 486/486 Tests grün** (vollständige Regression, Exit 0,
0 `SCRIPT ERROR`, 1 vorbestehende ObjectDB-Leakwarnung), Modul- und Integrationstests grün,
Fenster-QA 1920×1080 mit 38 Screenshots (`docs/HOTH_PLANET_CAMPAIGN.md`,
`docs/LEVEL_BALANCE.md`). **Nachtrag 2 (26.12.2026):** Holografisches 3D-Planeten-Auswahlsystem
löst das alte Kampagnenmenü vollständig ab (`scenes/galaxy_selection.tscn`). **Nachtrag 3
(26.12.2026):** vollständiger Neubau dieses Bildschirms als holografisches
Planetennavigationssystem mit drei Planeten (Hoth + zwei Platzhalter), neuer
Projektionskonsole, Quaternionen-Rotation, cineastischem Wechsel und neuem UI; **50 Suiten,
507/507 Tests grün** (vollständige Regression, Exit 0, 0 `SCRIPT ERROR`, 1 vorbestehende
ObjectDB-Leakwarnung), Fenster-QA 1920×1080 mit 142 Checks und 26 Screenshots
(`docs/Holographic_Galaxy_Selection.md`). Kein Git-Commit (alle Änderungen im Arbeitsbaum).
Neue Leitdokumente: `docs/architecture/ARCHITECTURE_AUDIT.md`, `PROJECT_MAP.md`,
`TASK_MAP.md`, `DEPENDENCY_MAP.md`, `CODE_GUIDELINES.md`, `docs/development/AI_WORKFLOW.md`,
`TEST_WORKFLOW.md`; kompakte Regeln in `AGENTS.md`.
Leitdokumente: `docs/PHASE_2_GAMEPLAY_OVERHAUL.md` (Routen, Ereignisse, Vorbereitung,
Missionsziele, Balance, Performance, Tests, Fenster-QA, Einschränkungen),
`docs/UNIT_SKILL_TREES.md` (Skill Trees, XP, Fähigkeiten, Synergien, Tests, Fenster-QA),
`docs/UPGRADE_SYSTEM_CLEANUP.md` (Entfernung des Kauf-Upgrade-Systems, Integration,
Dateien, Einschränkungen), `docs/UI_UX_OVERHAUL.md` (HUD, Einsatzrucksack, Designsystem,
Tests, Fenster-QA), `docs/AUDIO_SYSTEM.md` (Soundsystem, Ereignisse, Tests, QA),
`docs/GRAPHICS_AND_SETTINGS.md` (alle Optionen), `docs/PERFORMANCE_AUDIT.md` (Analyse,
Optimierungen, Messwerte), Regeln: `AGENTS.md`.
Frühere Runden (Game-Overhaul, Charakter-Overhaul, Visual-Runde, Multi-Planeten-Architektur,
Gegnerlauf, UI/UX- und Sound-Overhaul) bleiben als Historie in `docs/ABSCHLUSSBERICHT_*.md`
und den Leitdokumenten dokumentiert; die 10 Originalwellen und die Spielbalance außerhalb
der Skill-Tree-Integration sind unverändert.

## 0z. Runde 28.12.2026 – Venator-Brücke, Figuren, Texturen und Holo-Projektor tiefenüberarbeitet (Phase 7)

- **Textur-Bibliothek 2.0 (`scripts/world/surface_texture_library.gd`, 769 Zeilen):**
  256-px-Texturen (Hoth 384×192), überarbeitete Erzeuger für Hülle, helle
  Verkleidung, Panzer, Boden, Rahmen, Stoff, Klonrüstung, Details, Displays,
  Holo-Scan und Außenhaut; neue Planetentexturen `planet_desert`,
  `planet_verdant`, `planet_gas`; Roughness-Karten für Hülle, Verkleidung,
  Panzer, Boden und Rahmen. Brücken-Albedos moderat angehoben, Umgebungslicht
  auf 0,76 erhöht.
- **Holo-Projektor & Kamera-Zoom:** Neuer Anker `projector`
  (`(1.68, 3.02, 0.98)` → `(0.42, 2.38, -2.68)`, FOV 40°) für „Spiel starten“
  und „Fortsetzen“ im Hauptmenü sowie `fly_to_station("strategy_table")` im HQ.
  Der Projektor zeigt ein animiertes Planetensystem (Hoth, Wüste, Ozean,
  Gasriese, Mond, Mini-Venator, Sternkartenringe, Marker, Kegel) mit klaren,
  nicht-additiven Planetenmaterialien; Getter `get_holo_planet_count()`.
- **Besatzung (`VenatorWindow._add_crew`):** Alle 14 Figuren neu modelliert
  (63.140 Dreiecke, rund 4.500 pro Figur): Klonkrieger mit Phase-II-Helm,
  Einheitsstreifen, Rüstungsteilen, Kama und DC-15-Blaster; Offiziere mit
  Uniformdetails (Nähte, Epauletten, Rangplakette, Codezylinder, Stiefel,
  Dienstmütze mit Kokarde); Techniker mit Rucksack, Brille, Headset und
  Hydrospanner; Piloten mit Helm, Maske und Schläuchen; Offizierinnen mit
  Dutt und Headset. Posen `console`/`datapad`/`guard`, Haut- und
  Haarvarianten. Getter `get_crew_triangle_count()`.
- **Brücke & Venator:** Neuer Detail-Pass `_build_detail_pass` (Deckenleitungen,
  Lüftungen, Deckenstrahler, Wanddisplays, Notleuchten, Bodenluken, Roste,
  Lichtstreifen, Kisten, Fensterbänke, Rückwanddetails), Konsolen- und
  Sessel-Details, drei störende Vordergrund-Querrohre entfernt;
  `HQShip`-Außenhaut mit Turbolaser-Türmen, Luken, Rippen, Radarspiegeln,
  Flugdeckmarkierungen und Hangartor-Details.
- **Tests:** `test_main_menu.gd` 12/12, `test_headquarters.gd` 8/8 (neue
  Prüfungen: Projektor-Anker/-Nähe/FOV < 46°, ≥ 4 Holo-Planeten,
  Besatzungs-Dreiecke ≥ 30.000, Planetentexturen `planet_desert`,
  `planet_verdant`, `planet_gas`), `test_space_menu.gd` 7/7. Vollständige
  Regression: 53 Suiten, 544/544 Tests, 0 fehlgeschlagen, Exit 0, 0 `SCRIPT ERROR`,
  1 vorbestehende ObjectDB-Leakwarnung, 1081 s.
- **Fenster-QA 1920×1080 (gesichtet):** `menu` 60 Checks / 10 Shots /
  0 Fehler, `hq` 123 Checks / 14 Shots / 0 Fehler, `save` 92 Checks / 21 Shots /
  0 Fehler; Screenshots in `docs/screenshots/main_menu_1920x1080/`,
  `venator_bridge_1920x1080/` und `campaign_save_1920x1080/` aktualisiert.
- **Performance (`QA_PERF`):** Menü 110,0 fps / 655 Draw Calls / 260.638
  Primitives; Hub nach Menüstart 110,0 fps / 617 / 385.234; Hub `hq` 110,0 fps /
  595 / 380.816 (nach Sieg 613 / 385.915).
- **Fehlerprüfung (Audit, 28.12.2026):** Headless-Audit über alle Brücken-Meshes
  (292 Meshes, 179.434 Dreiecke, 0 ungültige Vertices, 0 leere Meshes,
  0 fehlende Materialien), 14 Figuren (12–15 Meshes, Standhöhe 0,0 m),
  `HQShip` 8.868 Dreiecke, 18 Texturarten mit gültigen Größen und
  Helligkeitswerten; leeres Platzhalter-Mesh `WindowFrameHeavy` und die leere
  Funktion `_build_window_frame_extra` entfernt. `--import` fehlerfrei.
  Fenster-QA erneut: `menu` 60/10, `hq` 123/14, `save` 92/21, `campaign`
  217/37, `smoke` 4 Shots – alle 0 Fehler und 0 Engine-Fehler/-Warnungen.
  Testzahlen in der Doku korrigiert (`test_headquarters` 8/8,
  `test_space_menu` 7/7).
- **Doku:** `docs/VENATOR_COMMAND_BRIDGE_OVERHAUL.md` Abschnitt 13 (neu),
  Ankertabelle, Performance-Tabelle und Ablauf; `AGENTS.md`,
  `CODE_GUIDELINES.md` §9, `TASK_MAP.md`, `TEST_WORKFLOW.md`, `PROJECT_MAP.md`
  aktualisiert. Kein Commit/Push.

## 0y. Runde 28.12.2026 – Texturen, Besatzung und Darstellungsfehler nachgebessert (Phase 6)

- **Prozedurale Oberflächentexturen (`scripts/world/surface_texture_library.gd`):**
  Neue Klasse `SurfaceTextureLibrary` erzeugt und cacht ImageTextures (64–128 px,
  Hoth 256×128) und legt sie triplanar auf die `StandardMaterial3D`-Bibliothek:
  Hüllenplatten mit Fugen/Nieten, helle Verkleidungen, Panzerplatten, Riffelblech-
  Boden, Gitterrost, gebürsteter Rahmen, Stoff-Webung für Uniformen, Klonrüstung
  mit Abschürfungen, dunkle Details, Display-Daten (Albedo + Emission), Holo-
  Scanlinien, Hoth-Eisflächen und Venator-Außenhaut (`HQShip`). Albedofarben der
  Brücke auf mittlere Texturhelligkeit angehoben; Farbwelt unverändert. Keine
  externen Bilddateien, Texturen werden von Menü und Hub geteilt.
- **Kopflose Besatzung behoben:** Kopfgeometrie lag in denselben SurfaceTools wie
  der Oberkörper und damit auf Brusthöhe (in der Uniform versteckt), während der
  leere Kopf-Pivot animiert wurde. Köpfe haben jetzt eigene Surfaces unter dem
  Kopf-Pivot `Head`; Idle-Animation dreht den echten Kopf. Neuer Getter
  `VenatorWindow.get_crew_with_head_mesh_count()`.
- **Weitere Korrekturen:** Einheitensockel quer zur Kamera (alle vier Einheiten
  nebeneinander, Scale 0,82, Kamera-Anker `units` rahmt sie links neben dem Panel
  ein, 501st-Wächter an die rechte Wand verschoben); Offizier am Kommandositz
  nach links hinter den Sessel versetzt (nicht mehr angeschnitten); Displays,
  Boden, Wände und Außenhaut deutlich detaillierter.
- **Tests:** `test_main_menu.gd` 12/12, `test_headquarters.gd` 8/8 (neue Prüfungen
  auf Kopfgeometrie aller Figuren sowie Texturen auf Hülle, Boden, Uniform und
  Venator-Außenhaut), `test_space_menu.gd` 7/7; Profil-Eintrag für
  `surface_texture_library.gd` ergänzt. Vollständige Regression: 53 Suiten, 544/544 Tests,
  0 fehlgeschlagen, Exit 0, 0 `SCRIPT ERROR`, 1 vorbestehende ObjectDB-Leakwarnung, 961 s.
- **Fenster-QA 1920×1080 (Screenshots gesichtet):** `menu` 59 Checks / 10 Shots /
  0 Fehler, `hq` 123 Checks / 14 Shots / 0 Fehler, `save` 92 Checks / 21 Shots /
  0 Fehler; Screenshots in `docs/screenshots/main_menu_1920x1080/`,
  `venator_bridge_1920x1080/` und `campaign_save_1920x1080/` aktualisiert.
- **Performance (`QA_PERF`):** Menü 110,0 fps / 589 Draw Calls / 155.830 Primitives;
  Hub nach Menüstart 110,0 fps / 543 / 278.851; Hub `hq` 110,0 fps / 536 / 278.065
  (nach Sieg 547 / 281.932).
- **Doku:** `docs/VENATOR_COMMAND_BRIDGE_OVERHAUL.md` Abschnitt 12 (Textur-,
  Besatzungs- und Fehlerkorrekturen); `AGENTS.md`, `CODE_GUIDELINES.md` §9,
  `TASK_MAP.md`, `PROJECT_MAP.md` aktualisiert. Kein Commit/Push.

## 0x. Runde 28.12.2026 – Venator-Kommandobrücke komplett neu, Kamerafahrten im Hauptmenü (Phase 5)

- **Gemeinsame Brückenwelt `VenatorWindow` (`scripts/world/venator_window.gd`, ~1555 Zeilen):**
  Die Brücke wurde vollständig neu modelliert statt nachgebessert – für Hauptmenü und
  HQ-Hub dieselbe 3D-Welt. Panoramafront mit fünf geneigten Verstrebungen und Blick auf
  eigenen Venator (Scale 2,35), zwei Flotten-Venatoren, sechs Begleitschiffe, Hoth, 520
  Sterne; zentrale erhöhte Kommandoplattform mit Holo-Strategietisch (animiertes
  Hologramm) und neuem Kommandositz; neun eigenständige Konsolen (Navigation, Taktik,
  Waffen, Kommunikation, Technik, Archiv), Briefing-, Einheiten- und Venator-Station,
  Daten-/Technikterminals, Schleusen, Rückwand mit Turboliften und Republikanischem
  Emblem, Deckenkonstruktion mit Trägern. Materialbibliothek (Rumpf dunkel/hell, Panzer,
  Boden, Rahmen, Displays, Holo, Glas), prozedurale Low-Poly-Facetten ohne Texturen,
  14 Crew-Figuren (Offiziere, Navigator, Pilot, Techniker, Funk, Klone 501st/212th) mit
  dezenten Idle-Animationen, 11 Lichter, 3 MultiMeshes (Deckenrippen, Konsolentasten,
  Geländerpfosten), 24 Staubpartikel, keine Physik.
- **Kamera-Anker und Kamerafahrten:** neun Anker in `VenatorWindow.ANCHORS` (`overview`,
  `tactical`, `command`, `archive`, `engineering`, `communications`, `briefing`, `units`,
  `ship`). `fly_to` interpoliert Position, Blickziel und FOV per Tween (CUBIC/EASE_IN_OUT,
  0,95 s hin / 0,82 s zurück) und bricht laufende Fahrten sauber ab.
- **Hauptmenü (`scripts/ui/main_menu.gd`):** Jeder Menüklick fährt zuerst sichtbar zur
  Station; `_flight_locked` verhindert Doppelklicks/parallele Aktionen. Danach öffnet das
  Menü das Stationspanel bzw. das bestehende Panel: Spiel starten → Taktikstation mit drei
  Speicherplatz-Karten (leer „Neue Kampagne · Platz N“, belegt „Fortsetzen“, beschädigt
  „prüfen“; neue Signale `slot_continue_requested`, `slot_new_campaign_requested`, gefüllt
  aus `save_manager.list_slots()`), Fortsetzen → Taktikstation, Kampagne laden → Archiv,
  Einstellungen → Technikstation, Hilfe → Funkstation, Beenden → Kommandositz mit
  Bestätigung. Schließen externer Panels fährt zurück zur Übersicht (`return_to_overview`).
  Brücken-Überlagerung abgeschwächt, Stationspanel-Texte gekürzt/geklippt, Container-
  Positions-Tween entfernt (Fix für überlappte Rückkehransicht). Headless bleibt der
  Ablauf sofort (`_instant_flight`), im echten Fenster fliegt die Kamera.
- **HQ-Hub (`scripts/world/hq_hangar.gd`):** dünne Hülle um `VenatorWindow` mit erhaltener
  API; vier bestehende `TowerVisual`-Einheiten auf den Einheitensockeln, `fly_to_station`
  für Stationen/Übersicht (aus `Headquarters._open_station_panel`/
  `_close_panel_internal`). `Game` verbindet neue Menüsignale und nutzt bestehende
  Save-/Progressionspfade; keine zweite Speicherlogik, keine neuen Planeten/Level/Einheiten.
- **Tests:** `test_main_menu.gd` 12/12 (neu: Kamerafahrt zur Taktikstation mit drei
  Speicherplatz-Karten und Slot-Signalen, Beenden-Bestätigung mit Rückfahrt,
  beschädigter Slot); `test_headquarters.gd` 8/8. Fokussierte Gruppe 13 Suiten, 166/166
  Tests grün; vollständige Regression 53 Suiten, 544/544 Tests, Exit 0, 0 `SCRIPT ERROR`,
  1 vorbestehende ObjectDB-Leakwarnung, 959 s.
- **Fenster-QA 1920×1080 (echtes Fenster, Maus/Tastatur):** `menu` 59 Checks, 10 Shots,
  0 Fehler (Übersicht, Hover, Tastaturfokus, alle fünf Stationsziele inkl. Rückfahrten,
  Doppelklick-Sperre, neue Kampagne → Hub → Menü, Performance); `hq` 123 Checks, 14 Shots,
  0 Fehler; `save` 92 Checks, 21 Shots, 0 Fehler; `campaign` 217 Checks, 37 Shots, 0 Fehler.
  Screenshots gesichtet und nach Korrekturen aktualisiert (`docs/screenshots/
  main_menu_1920x1080/`, `venator_bridge_1920x1080/`, `campaign_save_1920x1080/`).
- **Performance (`QA_PERF`):** Menü 110,0 fps / 557 Draw Calls / 156.346 Primitives; Hub nach
  Menüstart 110,0 fps / 512 / 279.106; Hub `hq` 110,0 fps / 504 / 278.674 (nach Sieg 514 /
  282.555). Keine neuen Audio-Assets; bestehende UI-Sounds, Ambience-/Musikzustände und
  Lautstärkeeinstellungen werden genutzt.
- **Doku:** `docs/VENATOR_COMMAND_BRIDGE_OVERHAUL.md`; aktualisiert `PROJECT_STATUS.md`,
  `docs/architecture/PROJECT_MAP.md` (inkl. `project_report.ps1 -Update`),
  `docs/architecture/TASK_MAP.md`, `docs/architecture/CODE_GUIDELINES.md` §9,
  `AGENTS.md`, `docs/development/TEST_WORKFLOW.md`. Kein Commit/Push.

## 0w. Runde 28.12.2026 – Hauptmenü, Design-System & Venator-Kommandobrücke (Phase 4)

- **Design-System:** neu `scripts/ui/republic_design.gd` (`RepublicDesign`): dunkle
  Stahlblau-/Glasflächen, Republikanisches Blau `#4a9fe0`, Holo-Cyan `#66d6ff`, Bernstein
  `#f5c04a` für Primäraktion/Aktives, Typografie `Bahnschrift`/`Segoe UI` mit
  Versalien-Tags, abgeschrägte Buttons/Panels mit linken Akzentkanten, Hover-/Fokus-/
  Pressed-/Disabled-Zustände, Abstände und Tempo (`T_FAST 0.12`, `T_UI 0.22`,
  `T_BRIDGE 0.45`). Wird von Menü, Brücke und Overlay gemeinsam genutzt.
- **Hauptmenü (`scripts/ui/main_menu.gd`):** neu aufgebaute Brückenkonsole rechts
  (Status-Chip, sechs Aktionen, Tipp), Titelblock links (Kicker, `STAR`/`FIGHT` mit
  erhaltenem Farbverlauf, Merkmals-Chips inkl. „Venator-Klasse“, Leittext), Flottenzeile,
  Sektor-Chip, Versionszeile, Bedienhinweis, Vignette/Scanlinien, Lichtschein, Partikel.
  Alle Aktionen und Abläufe (Neue Kampagne, Fortsetzen, Kampagne laden, Einstellungen,
  Hilfe, Beenden) unverändert; Fokusstart, Pfeiltasten-Navigation, Hover-/Klick-Sounds
  über neues Signal `ui_sound_requested` → `Game._on_menu_ui_sound_requested`,
  Kulisse rendert nur bei offenem Menü.
- **Menü-Kulisse:** neu `scripts/world/venator_window.gd` (`VenatorWindow`): eigener
  SubViewport (1920×1080, `own_world_3d`, MSAA 2×, FXAA), Venator (`HQShip`) und zweiter
  Venator im Verband, Hoth mit Atmosphärenring, Sternenfeld, Brückenfenster mit Rahmen,
  Konsolen-Silhouetten (Cyan/Amber), zwei Besatzungsfiguren, langsame Kamera-Drift;
  `set_reduce_motion`/`set_glow_enabled` aus den Einstellungen.
- **Venator-Brücke (`scripts/world/hq_hangar.gd`, `HQHangar`):** vollständiger Neubau;
  Kamera `(0, 4.9, 11.9)` → `(0, 2.7, -4.5)`, FOV 56°; Panoramafenster mit Blick auf
  Venator (Position `(4.2, 3.8, -62)`, Skalierung 1.22, Gieren −28°), Hoth und Sterne;
  zentrale Kommandoplattform mit Holo-Strategietisch (Planet, Ringe, Marker,
  Routen, Projektionskegel), Briefingpult links (Holo-Karte), Einheitenpodest rechts
  (4 bestehende `TowerVisual`-Modelle), Venator-Statuskonsole, Turbolift-Rückwand,
  Republikanisches Emblem, Deckenrippen, Lichtleisten, 8 Crew-Figuren (Offiziere,
  Techniker, 501st/212th) mit dezenter Idle-Animation, 10 Lichter, 3 MultiMeshes
  (9 Deckenrippen, 36 Konsolentasten, 24 Pfosten), 26 Partikel `BridgeDust`, keine
  Physics-Körper. API, Stationsanker und Getter kompatibel erweitert
  (`get_crew_count`).
- **Venator-Modell (`scripts/world/hq_ship.gd`, `HQShip`):** komplett neu als
  Venator-Klasse-Außenmodell (Keilrumpf, Brückenturm, offenes Flugdeck, Landescheinwerfer,
  Republikanische Kennungsstreifen, 4 Triebwerke, 4 Glow-Knoten mit geteiltem Mesh,
  2 Begleitdrohnen, 3 Navigationsmaterialien); Name „Venator“, Klasse „Venator-Klasse ·
  Kommandoschiff der Republik“; Getter-API erhalten.
- **HQ-Overlay (`scripts/ui/headquarters.gd`):** alle Panels, Signale, Hotspot- und
  Save-Logik unverändert; Texte auf Brücke umgestellt (Top-Leiste „KommandoBrücke“,
  Hotspots „Sternkarte“, „Missionsbriefing“, „Truppenroster“, „RSS Venator“), Panels mit
  RepublicDesign-Rahmen, `BridgeAtmosphere` (Vignette/Scanlinien) und `BridgeOpenFade`
  (0,45 s Schleier beim Öffnen, bei reduzierter Bewegung aus). Schiffsstation zeigt
  „RSS Venator“ mit Venator-Fakten, weiterhin ohne Schiffs-Upgrades.
- **Anbindung (`scripts/game/game.gd`):** Menü-Sound-Signal verbunden;
  `_apply_hq_settings()` überträgt `reduce_motion`/`glow` zusätzlich an das Hauptmenü.
  SaveManager, CampaignProgress, GalaxySelection, Skill Tree, Einheiten und Missionen
  unverändert.
- **Tests:** `tests/test_main_menu.gd` erweitert (Kulisse, RepublicDesign, UI-Sounds,
  Fokus, reduzierte Bewegung/Glow), `tests/test_headquarters.gd` an Venator-Texte/Crew/
  MultiMeshes angepasst; `tests/test_profiles.json` um Dateiregeln
  `republic_design.gd` und `venator_window.gd` ergänzt. Fokussierte Gruppe (13 Suiten:
  `test_main_menu`, `test_headquarters`, `test_game_scene`, `test_campaign_screen`,
  `test_galaxy_selection`, `test_save_system`, `test_phase4_4_qa`, `test_audio_system`,
  `test_ui_style`, `test_space_menu`, `test_game_settings`, `test_workflow_tools`,
  `test_graphics_and_settings_overhaul`): **163/163 Tests grün**, Exit 0,
  0 `SCRIPT ERROR`. Vollständige Regression (`tools/dev/full_test.ps1 -SkipImport`):
  **53 Suiten, 541 Tests, 541 bestanden, 0 fehlgeschlagen**, Exit 0, 0 `SCRIPT ERROR`,
  1 vorbestehende ObjectDB-Leakwarnung, 822 s.
- **Fenster-QA 1920×1080:** neues Szenario `menu` (`tools/qa/qa_menu.gd`): 21 Checks ok,
  0 Fehler, 7 Screenshots; `hq` (123 Checks, 0 Fehler, 14 Shots) an Venator angepasst;
  `save` (92 Checks, 0 Fehler, 21 Shots) und `campaign` (214 Checks, 0 Fehler, 37 Shots)
  erneut grün. Performance: Hauptmenü 110,0 fps / 9,09 ms avg / 9,21 ms p95 / 499 Draw
  Calls / 124.487 Primitives; Brücke `hq_idle` 110,0 fps / 9,20 ms p95 / 541 Draw Calls /
  270.147 Primitives, `hq_nach_sieg` 550 Draw Calls / 274.109 Primitives.
- **Sichtprüfung (1920×1080):** Screenshots gesichtet; behoben: Kamera lag anfangs
  hinter der Rückwand (schwarzes 3D-Bild) → in den Raum verlegt; Venator-Kulisse zu
  dunkel/zu groß → Frontlicht, Belichtung, Position/Skalierung angepasst;
  Menü-QA prüfte `CanvasLayer.visible` statt `is_open()`.
- **Doku:** neu `docs/VENATOR_BRIDGE_AND_DESIGN_SYSTEM.md`; aktualisiert
  `docs/architecture/TASK_MAP.md`, `CODE_GUIDELINES.md` (§9), `PROJECT_MAP.md`, `AGENTS.md`,
  `docs/HEADQUARTERS.md` (Hinweis auf Ablösung), `PROJECT_STATUS.md`,
  `docs/PERFORMANCE_AUDIT.md`; Screenshots `docs/screenshots/main_menu_1920x1080/` und
  `docs/screenshots/venator_bridge_1920x1080/`.

## 0v. Runde 28.12.2026 – Interaktives 3D-Hauptquartier & Raumschiff (Phase 3)

- **Neue 3D-Szene:** `scenes/headquarters.tscn` (`CanvasLayer` Layer 31, Galaxy bleibt 32)
  mit eigenem `SubViewport` (1920×1080, `own_world_3d`, MSAA 2×, FXAA, Debanding,
  `UPDATE_DISABLED` wenn zu/verdeckt). Die Welt wird prozedural und erst beim ersten Öffnen
  gebaut (kein Dauerprozess im Menü/Spiel).
- **Hangar 07 (`scripts/world/hq_hangar.gd`, `HQHangar`):** feste Kamera ohne Klipping
  (`CAMERA_POS (0, 6.15, 16.9)`, `CAMERA_LOOK (0.15, 2.85, -3.1)`, FOV 52°), große
  Hangar-Architektur (Boden/Wände/Träger/Leuchten/Galerien/Pfeiler, Schleusentor mit
  Kraftfeldgitter, Außenkulisse mit Schnee, Wandlüfter, Wartungskran, Generatorblock,
  Kraftfeld-Pylone, Konsolen, Bodenmarkierungen, Label „HANGAR 07 // ECHO-KOMMANDO“),
  Strategietisch mit animiertem Holo-Planeten/Ringen/Orbit-Markern/Projektionskegel,
  Besprechungskonsole mit Wanddisplay und Holo-Karte, Einheitenpodest mit vier
  `TowerVisual`-Modellen, Schiffsstatus-Konsole. Drei `MultiMeshInstance3D` (14 Kisten,
  8 Kanister, 26 Pfosten), 10 Lichter, keine Physics-Körper; 18.796 statische Dreiecke.
- **Raumschiff (`scripts/world/hq_ship.gd`, `HQShip`):** „RRV Nordlicht“
  (Aufklärungs-Korvette, Halcyon-Klasse), gestufte gefaste Rumpfsegmente, Cockpitkanzel mit
  beleuchtetem Glas, Flügel mit orangen Allianzstreifen und Fraktionsemblem, Fahrwerk,
  Antennen, Leitungen; 4 Triebwerke (2 Gondeln + 2 zentrale Düsen) mit sichtbaren
  Glutscheiben und 2 Omni-Lichtern, pulsierender Glow; blinkende Positionslichter
  (rot/grün/weiß), 2 Wartungsdrohnen, 3 Dampfemitter; 4.328 Dreiecke. Neue Inszenierung
  `SHIP_POS (3.0, 0, -5.8)`, `SHIP_YAW 40°`, `SHIP_SCALE 0.9`, damit die gesamte
  Silhouette inklusive Triebwerken bei 1920×1080 sichtbar ist.
- **Overlay (`scripts/ui/headquarters.gd`, `Headquarters`):** Top-Leiste (Hauptmenü-Knopf,
  Marke, Fortschritt, Speicherplatz, Checkpoint-Chip, Einstellungen), Hinweis-Leiste, vier
  Hotspots (`Hotspot_<id>`) über `camera.unproject_position()` mit automatischer
  Überlappungsvermeidung und Hover-Hervorhebung (Ring-/Bodenmarker, Lichtboost,
  Triebwerksboost), rechtes Panel (416 px logisch) für Schiffsstation, Besprechung und
  Einheiten; Tasten `1`–`4`, `Esc`. Signale `strategy_table_requested`,
  `mission_start_requested`, `resume_checkpoint_requested`, `main_menu_requested`,
  `settings_requested`, `mission_selected`, `ui_sound_requested`.
- **Stationen:** Strategietisch öffnet die bestehende `GalaxySelection` direkt (keine zweite
  Auswahl); Besprechung zeigt Missionliste (6 Hoth-Level, FREI/SIEG/GESPERRT), Detail mit
  Name, Beschreibung, Status, Wellen, Stufe, Zielen, Freigabestatus und bei Abschluss
  Medaille/Wertung/Bestzeit/Beste Leben/Versuche/Rekordzeile direkt unter der Statuszeile,
  Checkpoint-Box mit „Einsatz fortsetzen“; „Mission starten“ nur über bestehende
  Freischaltungsprüfung/`start_new_game()`. Einheitenbereich zeigt die vier Einheiten
  (Ahsoka Tano, Anakin Skywalker, Clone Trooper 501st, Clone Trooper 212th) mit Porträt,
  Fraktion, Beschreibung, Rolle, aktiver Fähigkeit und Skill-Tree-Hinweis, rein informativ.
  Schiffsstation zeigt Name, Klasse, Status, Beschreibung und 10 technische Eckdaten, rein
  informativ (keine Schiffs-/Einheiten-Upgrades, keine neue Progression).
- **Spielfluss (`scripts/game/game.gd`):** Hauptmenü „Spiel starten“, „Fortsetzen“ und
  neue Kampagne öffnen das HQ; Fortsetzen zeigt Checkpoints in der Besprechung und lädt sie
  über die bestehende Checkpoint-Wiederaufnahme; Ergebnisbildschirm-Knopf heißt jetzt
  „Hauptquartier“ (`scripts/ui/hud.gd`) und kehrt mit aktualisiertem Fortschritt ins HQ
  zurück; `_on_campaign_back()` führt bei `_galaxy_from_hq` zurück ins HQ, sonst wie bisher
  ins Hauptmenü; `_open_campaign()` ohne `from_hq` bleibt als direkter Galaxy-Einstieg.
  Einstellungen aus dem HQ sperren die HQ-Eingaben und übertragen nach Apply/Cancel wieder
  `reduce_motion`, Glow und Partikelqualität (`_apply_hq_settings()` in `_apply_runtime`).
- **Audio:** neuer Ambience-Zustand `"hq"` mit drei neuen Layern `hq_generator` (-21 dB),
  `hq_radar` (-25 dB), `hq_ship` (-19 dB) auf vorhandenen WAV-Dateien; HQ-Musik
  „campaign“; Interaktionssounds über bestehende UI-Events; Pools jetzt 51 Knoten.
- **Tests:** neu `tests/test_headquarters.gd` (8 Tests) in `tests/test_profiles.json`
  (Integration, Module `campaign`/`audio`/`ui`, Dateiregeln) eingetragen; angepasst an den
  neuen Flow: `test_campaign_screen.gd`, `test_galaxy_selection.gd`, `test_save_system.gd`,
  `test_game_scene.gd`, `test_phase4_4_qa.gd`, `test_audio_system.gd` (51 Pool-Knoten).
- **Fenster-QA 1920×1080:** neues Szenario `hq` (`tools/qa/qa_hq.gd`): 123 Checks ok,
  0 Fehler, 14 Screenshots; `save` (92 Checks, 0 Fehler, 21 Screenshots) und `campaign`
  (214 Checks, 0 Fehler, 37 Screenshots) auf den HQ-Flow angepasst. Messung `hq_idle`
  110,0 fps / 9,09 ms avg / 9,24 ms p95 / 527 Draw Calls / 304.443 Primitives; nach Sieg
  110,0 fps / 536 Draw Calls / 308.469 Primitives (VSync aus, 100 Frames).
- **Im QA-Lauf behoben:** überlappende Hotspots (Besprechung/Truppenroster) mit neuem
  Anker und Ausweichlogik, Hotspot-Tooltips entfernt; Schiff aus dem rechten Bildrand
  geholt (neue Position/Ausrichtung/Skalierung), Triebwerks-Glutscheiben aus dem Inneren
  der Düsen nach außen verschoben, Cockpitglas heller; Rekordbox der Besprechung direkt
  unter die Statuszeile verschoben; Missionshinweis nach Partie zurückgesetzt, damit die
  nächste offene Mission vorgeschlagen wird.
- **Doku:** neu `docs/HEADQUARTERS.md`; aktualisiert `docs/architecture/TASK_MAP.md`,
  `CODE_GUIDELINES.md` (§9), `PROJECT_MAP.md`, `AGENTS.md` (Regel 12),
  `docs/CAMPAIGN_SAVE_SYSTEM.md` (§7.1, QA-Nachtrag), `PROJECT_STATUS.md`.

## 0u. Runde 28.12.2026 – Kampagnen-Speichersystem: drei Spielstände, Checkpoints, Autosave, Rekorde

- **Architektur:** `scripts/core/save_manager.gd` (neu, `class_name SaveManager`) verwaltet
  Dateien, Validierung, Sanitizing, Migration, Backups und Slot-Metadaten unter
  `user://saves/` (`slot_1..3.json`, `.bak.json`, `.tmp.json`, `.corrupt.json`,
  `save_index.json`, `legacy_campaign_progress.backup.json`). `CampaignProgress` bleibt die
  Fortschrittslogik (`SAVE_VERSION = 3`, `to_dict()` unverändert dreischlüssig); neu darin:
  `medal_tier`, `best_time_seconds`, `successes`, `failures`, `mission_records()`,
  `apply_mission_records()`, `medal_tier_for()` (Bronze = Sieg; Silber = ≥ 60 % Basisleben
  und ≥ 30 % Ziele; Gold = Boss besiegt, ≥ 85 % Basisleben und ≥ 60 % Ziele), Bestwerte je
  Level. Datenformat `save_version = 1` mit `save_version`, `slot_id`, `created_at`,
  `last_saved_at`, `campaign_data`, `level_progress`, `active_checkpoint`, `mission_records`.
- **Sicheres Schreiben/Fehler:** Validierung → `tmp` schreiben → zurücklesen/prüfen →
  Back-up des vorherigen Stands → atomarer Ersatz → Kontrolle (bei Fehler Back-up
  zurück). Beschädigte Dateien: kein Absturz, verständliche Meldung, Backup-Prüfung,
  Wiederherstellung über die Speicherplatz-Karte (`slot_N.corrupt.json` beiseitegelegt).
  Logging über `print` (kein `push_warning`, das den fenstrierten QA-Lauf mit Umleitung
  hart beendete).
- **Checkpoints & Autosave:** Nach jeder abgeschlossenen Welle 1–9 erstellt
  `Game._on_wave_completed` einen Checkpoint (Level, Wellen, Credits, Leben, Basis,
  `battle_stats`, `battle_time`, Ziele-Snapshot inkl. Boss-Status, alle platzierten
  Einheiten mit `uid`, Typ, Position, Orientierung, `level`, `xp`, `xp_carry`, `unlocked`).
  Sieg/Niederlage speichern Kampagnenfortschritt, Medaillen, Rekorde und Freischaltungen
  und leeren den Checkpoint. Laufende Wellen werden nicht gespeichert; manuelles Speichern
  im Pausenmenü speichert im Prep-Fenster sofort, während einer Welle merkt es nur für
  das Wellenende vor („Speicherung vorgemerkt“), mit ehrlichem Statustext und letztem
  Speicherpunkt. HUD-Indikator („Spielstand gespeichert“, „Speicherung vorgemerkt“,
  „Speichern fehlgeschlagen“).
- **Fortsetzen & Einheiten:** „Fortsetzen“ lädt den zuletzt verwendeten gültigen Slot
  (Checkpoint → Prep-Fenster ohne Autostart, sonst Planetenauswahl); „Kampagne laden“
  öffnet die Speicherplatzwahl. Beim Checkpoint-Laden werden Einheiten neu instanziiert,
  Knoten geprüft (`sanitize_unlocked`), Skillpunkte aus Stufe minus Kosten berechnet und
  alle Werte über `Tower._recompute_stats()` frisch ermittelt (keine doppelte
  Modifikator-Anwendung); Auren/Synergien neu berechnet; `wave_manager.restore_completed_waves`;
  HUD-Wellen-Dock und Prep-Fenster zeigen den geladenen Stand („Checkpoint geladen“).
  Verkauf entfernt Fortschritt wie bisher; kein globales Charakterlevel.
- **UI:** Neues `scripts/ui/save_slots_panel.gd` (drei Karten mit Status-Chip, Fortschritt,
  Level, Medaillen, Spielzeit, Datum, Checkpoint-Zeile; Aktionen Neue Kampagne, Fortsetzen,
  Löschen, Sicherung wiederherstellen; Sicherheitsabfragen über `ConfirmDialog`; Banner).
  `main_menu.gd` mit Slot-Zeile und „Fortsetzen“ nur bei gültigem Stand; `pause_menu.gd` mit
  „Speichern“ und echtem Status; `hud.gd` mit Speicherindikator, Prep-Kennzeichnung und
  End-Chips „Medaillenstufe X“/„Neuer Rekord gespeichert“; `galaxy_planet_data.gd` mit
  Rekordzeile im Missionsdetail. Gefundene/behobene Mängel: `refresh()` gibt Karten per
  `queue_free` frei; Autowrap-Labels in Karten haben feste Mindestbreiten (verhinderte
  Panel-Höhe ~3950 px bei beschädigtem Slot); Wellen-Dock nach Checkpoint-Laden korrigiert.
- **Migration:** `migrate_legacy_if_needed()` kopiert die alte `campaign_progress.json`
  zuerst als Sicherung (`user://saves/legacy_campaign_progress.backup.json` und
  `.pre_save_system.bak`), übernimmt sie als Speicherplatz 1 (`migrated_from =
  campaign_progress_v3`, `last_slot = 1`) und lässt das Original unberührt; idempotent
  (`slots_exist`). Echte Migration im Benutzerprofil geprüft: alter Stand (Echo Base
  abgeschlossen, Wertung B, 3 Medaillen, 3 Ziele, 7 Leben; Whiteout Canyon frei) erhalten,
  SHA1 von `campaign_progress.json` und `settings.cfg` vorher/nachher identisch,
  „Fortsetzen“ aktiv. v0→v1-Migration und Ablehnung von v99 getestet.
- **Kompatibilität:** Nur `EB_PROGRESS_PATH` ohne `EB_SAVE_DIR` = Legacy-Modus für alte
  Tests/QA (Slotverwaltung aus, `save_slot` schreibt alte Datei); Headless ohne Env =
  Speichern aus; `EB_SAVE_DIR` = eigener Ordner für Tests/QA. Bestehende Tests und
  `settings.cfg` bleiben unberührt.
- **Tests:** neu `tests/test_save_system.gd` mit 9 Tests (Slots anlegen/speichern/laden/
  löschen/überschreiben; Korruption, Backup, Validierung, Schreibfehler; Legacy-Migration
  inkl. Idempotenz; v0/v99; Rekorde/Medaillen/3 Slots/6 Level; zwei Ahsokas mit eigenen
  Skill Trees und Modifikator-Prüfung; Checkpoint-Autosave, manuelles Vormerken, Neustart
  über neue `Game`-Instanz; Gesamtablauf Spielstart → Neustart → Fortsetzen → alle sechs
  Level; Panel/Bestätigungen/Backup/Fehler). **9/9 grün, 0 Engine-Fehler** (~23 s).
  Fokussierte Gruppe `test_save_system`, `test_galaxy_selection`, `test_main_menu`,
  `test_hud`: **49/49 Tests grün** (70,6 s, Exit 0).
- **Fenster-QA 1920×1080:** neues Szenario `save` (`tools/qa/qa_save.gd`, isoliert über
  `EB_SAVE_DIR`/`EB_PROGRESS_PATH`): **82 Checks ok, 0 Fehler, 18 Screenshots**, alle
  1920×1080 und gesichtet, Ablage `docs/screenshots/campaign_save_1920x1080/` (leeres Menü,
  leere/belegte/beschädigte Slots, Confirm-Dialoge, Backup-Wiederherstellung,
  Autosave/Prep, Pause-Status vorgemerkt/gespeichert, geladener Checkpoint mit Einheit
  Stufe 5/2 Skillpunkte, Sieg mit „Medaillenstufe Silber“ und „Neuer Rekord gespeichert“,
  Planetenauswahl mit Rekordzeile).
- **Vollständige Regression (`tools/dev/full_test.ps1 -SkipImport`):** **52 Suiten, 531/531 Tests bestanden, 0 Fehler**, 762 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende ObjectDB-Leakwarnung beim Beenden (vorher 51 Suiten / 522 Tests).
- **Doku:** neu `docs/CAMPAIGN_SAVE_SYSTEM.md`; aktualisiert `PROJECT_STATUS.md`,
  `docs/HOTH_PLANET_CAMPAIGN.md`, `docs/PHASE_2_GAMEPLAY_OVERHAUL.md` §4.3/§10,
  `docs/UNIT_SKILL_TREES.md` §8, `docs/architecture/TASK_MAP.md`,
  `docs/architecture/CODE_GUIDELINES.md` §1/§2/§3/§8, `docs/architecture/PROJECT_MAP.md`
  (Auto-Block). Kein Git-Commit, kein Push.
- **Bekannte Einschränkungen:** kein Speichern mitten in einer Welle (nur Vormerken);
  Vormerkung nur Sitzungszustand; Checkpoint nur zwischen Wellen 1–9; „Fortsetzen“ lädt
  nur den letzten Slot (andere über „Kampagne laden“); Legacy-Level ohne Medaillenstufe/
  Bestzeit; Spielzeit zählt nur aktive Schlachtzeit; Schreibfehler nur mit
  schreibgeschütztem Ziel getestet; lokale JSON-Dateien ohne Verschlüsselung/Cloud/Export;
  Fenster-QA mit skriptgesteuerten UI-Pfaden, keine physische Maus/Tastatur.

## 0t. Runde 28.12.2026 – Low-Poly-Art-Direction-Overhaul für das gesamte Spiel

- **Ausgangslage:** Echo Base und Bergketten mit großen, detailarmen Quadern; Canyon-Wände wie
  hochkantige Türme; frei schwebende Schneescheiben auf Crags; gesperrte Bauflächen und
  `SnowDrifts` als helle „Tischplatten“ im Vordergrund; stippige Fahrbahnränder und Torwände;
  Körnung auf Großschiffhüllen; Hologramm-Projektor mit glattem `StandardMaterial3D` und
  `BoxMesh`; Explosions-Trümmer als `BoxMesh`.
- **Designsystem:** `scripts/world/visual_style.gd` um `ART_DIRECTION` („Premium Stylized
  Low-Poly Sci-Fi“), `MATERIAL_TYPES` (18 Typen → `SurfaceLibrary`-Presets),
  `FLAT_SHADING_RULES`, `STYLE_RULES` und erweiterte `POLY_BUDGET` erweitert (Figur 13.000,
  Läufer 15.000, Boss 22.000, Gebäude 16.000, Projektor 15.000, Deko 120/600, ferne Kulisse
  400). `AGENTS.md` enthält die verbindliche Low-Poly-Art-Direction.
- **Geometrie:** `HothGeometry.add_chamfer_box_basis` (44 Dreiecke), `add_rock_chunk_basis`
  (12), `add_crag` (dreistufige Felsspitze), `build_snow_drift_mesh` (18, Dünenrücken mit
  Vertexfarben). `level_themes.gd`: Chamfer-Boxen/Facettenzylinder für Deko, Crag-Gruppen auf
  Sperrflächen (Level 2/5), Felssockel mit Geschütz und Flankenzacken (Level 6), Canyonmauern
  als eingelassene Felsmassen, Schonbezirk um Echo Base/Kameralinie, niedrige Südkulissen ohne
  schwebende Schneescheiben, `_snow_drift` als Facettenkörper. `hoth_world.gd`: Tor-Felsflächen
  ruhiger (`strata 0,03`, `bump 0`), Schneekappen auf `snow_lp`. `hoth_terrain.gd`: Driften
  flacher/schmaler und aus dem Südstreifen der Kameralinie entfernt. `hoth_snow.gdshader`:
  hellere, weniger blaue Palette, geringere Körnung. `fx_explosion.gd`: facettierte Splitter.
- **Gebäude/Deko:** `echo_base.gd`, `level_base_sites.gd`, `route_terminals.gd` auf
  `structure_lp`/`metal_lp`/`wood_lp`/`snow_lp`/`holo_metal_lp` umgestellt; Leuchtfelder
  behalten ihr Standardmaterial. `level_base_sites.gd` mit Chamfer-Baukörpern.
- **Hauptmenü/Projektor:** `star_destroyer.gd`, `venator_star_destroyer.gd`, `escort_ship.gd`,
  `space_fighter.gd`, `sky_speeder.gd` auf `hull_sd_lp`/`hull_venator_lp`/`hull_stripe_lp`/
  `fighter_lp`/`speeder_lp` (Körnung 0). `hologram_projector.gd` mit abgeschrägten Trommeln,
  Prismen, Chamfer-Meshes und MultiMeshes `DaisArmor`/`DaisBolts` auf `holo_metal_lp`.
  Knotennamen, Aktivierungsablauf, Strahlen, Planetenrotation, Marker, `HoloShell`-Blase,
  Verbindungslinie und Kampagnenweg blieben unverändert.
- **Materialbibliothek:** Neue Presets `structure_lp`, `metal_lp`, `wood_lp`, `snow_lp`,
  `ice_lp`, `holo_metal_lp`, `hull_sd_lp`, `hull_venator_lp`, `hull_stripe_lp`, `fighter_lp`,
  `speeder_lp`; `snow_bank`/`ice_trim`/`ice_chunk` ohne Bump/Körnung. Figuren- und
  Gegnerpresets der Vorrunde bleiben Teil derselben Bibliothek; Skeletons, Animationen,
  Bone-Weights und Gegnerlogik unverändert.
- **Messung (headless, inkl. MultiMesh):** Menü 106.020 (SD 11.071, Venator 12.581, Eskorte
  6.120, Jäger 1.880), Projektor 7.652, Echo Base 14.204, Level 1–6 79.868 / 68.520 / 67.136 /
  75.101 / 69.801 / 75.989 statische Dreiecke (Terrain konstant 37.826, Theme 3.455–9.098,
  Tore 4.828–8.908, Basis 2.272–3.244).
- **Performance (`run_bench.ps1`, 4 s, 1920×1080, VSync aus):** `enemies100` 106,5 fps (p99
  14,83 ms, 3.034 Draw Calls), `combat` 103,3 fps (p99 16,28 ms), `wave8` 109,7 fps —
  Referenz-Kurzlauf 103,4 / 100,5 / 110,1 fps; im Present-Limit bzw. in der Streuung, kein
  Rückschritt.
- **Fenster-QA 1920×1080:** neues Szenario `tools/qa/qa_art.gd` (`-Scenario art`):
  **30 Screenshots, `QA_DONE failures=0`** (Hauptmenü gesamt/Kulisse/Venator/Sternenzerstörer/
  Jäger/Planet-Mond; Ahsoka, Anakin, 501st, 212th; Infanterie-Reihe, Sturmtruppler/Schildträger,
  AT-ST + AT-AT, AT-AT-Boss; je Level Übersicht + Basis; Kampf, Ahsoka-Fähigkeit, Explosion +
  Treffer, Bosskampf). `-Scenario campaign`: **37 Screenshots, `QA_DONE failures=0`**.
  Sichtprüfung und behobene Mängel: Crags vor Echo Base, zu blaue Schneepalette, schwebende
  Schneescheiben, Canyon-Türme, Seesüd-Kulisse, weiße Tischplatten, `SnowDrifts` im
  Vordergrund, Scheiben-Verwehungen, stippige Straßenränder/Torwände, Hüllenkörnung und
  Anakin-Bildkomposition. Ablage: `docs/screenshots/low_poly_overhaul_1920x1080/`.
- **Tests:** `test_visual_design.gd` um `test_art_direction_defines_low_poly_rules_and_budgets`
  und `test_low_poly_geometry_helpers_create_faceted_parts` erweitert (Suite 10/10 grün).
  Fokussierte Gruppe (11 Suiten: visual_design, space_menu, hoth_world, tower_models,
  enemy_models, character_overhaul, campaign_screen, galaxy_selection, main_menu,
  new_enemies, enemy_factions): **125/125 Tests grün**.
- **Testanpassung:** `test_hoth_world.gd` prüft das Schneewehen-Material jetzt über
  `ArrayMesh.surface_get_material(0)` (vorher `.material` am `PrismMesh`; auf dem neuen
  `ArrayMesh` löste die Zeile einen `SCRIPT ERROR` aus, obwohl der Test grün zählte). Gleiche
  Aussage („SnowDrifts nutzen ein ShaderMaterial"), Suite danach 12/12 grün ohne Script-Fehler.
- **Vollständige Regression (`tools/dev/full_test.ps1 -SkipImport`):** **51 Suiten,
  522/522 Tests bestanden, 0 Fehler**, 742 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler,
  1 vorbestehende ObjectDB-Leakwarnung beim Beenden.
- **Doku:** neu `docs/LOW_POLY_VISUAL_OVERHAUL.md`; aktualisiert `AGENTS.md`,
  `docs/GRAPHICS_AND_SETTINGS.md` (§25), `docs/architecture/CODE_GUIDELINES.md` §4,
  `docs/architecture/TASK_MAP.md` (Grafik/Materialien). Kein Git-Commit, kein Push.

## 0s. Runde 28.12.2026 – Missionsmarker gegen die Planetendrehung: Oberfläche war innen-außen gewickelt

- **Echte Ursache:** `PlanetProjection._build_surface_mesh()` übernahm die Dreiecke aus
  `HothGeometry.icosphere_triangles()` roh (CCW von außen = in Godot Rückseite).
  `shaders/galaxy_planet.gdshader` nutzt `cull_back` → die vordere Halbkugel wurde verworfen,
  gezeichnet wurde die Rückseite der fernen Halbkugel (Kugel von innen). Diese bewegt sich bei
  positiver yaw-Drehung optisch nach links, Marker/Route/Wolken (Kinder von `Orientation`,
  korrekt gewickelt, `Orientation.basis` = `PlanetRotationController.basis()`) nach rechts →
  „Marker rotieren gegen den Planeten“. Blase (`HoloShell`) war nie beteiligt.
- **Nachweis vorher:** Farbpunkte an den Modellachsen im Surface-Shader (`cull_back`): bei
  yaw 0 nur −Z (Rückseite) sichtbar, +Z fehlte; bei yaw 0,26/0,52/0,90 wanderte −Z nach links,
  +X/+Y verschwanden. Bilder `docs/screenshots/planet_marker_fix_1920x1080/vorher_03…05_*`.
- **Fix (`planet_projection.gd`):** In `_build_surface_mesh()` `vb`/`vc` tauschen, wenn
  `(vb − va) × (vc − va) · centroid > 0`; Vertex-Normalen und `cull_back` bleiben. Danach zeigt
  die Godot-Front jedes Dreiecks nach außen.
- **Eis-Belichtung:** Seit die Vorderseite Tageslicht bekommt, lief Hoth (Stil `ice`) weiß zu
  (Mittelwert Luma 0,913, 34,6 % Pixel > 0,96). `set_meta("exposure", 0.78 if ice else 1.0)` in
  `_apply_palette_to_materials()`, multipliziert in `_apply_visuals()` auf `brightness`; Wüste/
  Ozean 1,0. Messung Scheibe (r 270 px): vorher 0,736 / 1,0 % / Kontrast 0,0273; ohne Korrektur
  0,913 / 34,6 % / 0,0232; mit 0,78: 0,875 / 11,5 % / 0,0258.
- **Unverändert:** Blase (Radius 1,085, Shader, Strength, kamera-zugewandt), Ringe, Wolken,
  Kamera, Positionen, Marker-/Routen-Geometrie, Picking, Karte, Level, Freischaltung, UI.
- **Fenster-QA 1920×1080 nach dem Fix:** `qa_rigidprobe` `failures=0` (sichtbare Achsen
  1,9–11,0 px an der Knotenvorhersage: +Z yaw 0 8,5 px, +Z yaw 0,45 11,0 px, −X yaw 1,57
  3,4 px, −Z yaw 3,14 8,5 px, +X yaw 4,71 1,9 px; rückseitige Achsen 0 px). `qa_markersync`
  `failures=0`, Exit 0: 21 Marker-Differenzprüfungen 0,7–4,1 px; 36 Picking-Prüfungen; Bildfit
  starr gegen statisch/gegenläufig (yaw 0,45: 0,742/0,200/0,135; Zug-Mitte: 0,831/0,054/0,092;
  Nachlauf: 0,584–0,646/0,080–0,121/0,226–0,263; Richtungswechsel: 0,860/0,195/−0,025;
  vertikal 0,816), bester Fit = Knoten-dyaw; Vierteldrehungen 90/180/270/360° Basis-Delta
  1,571 rad (360°: 0,000); Route 19/19, Hover 3/3, Karte + Drehung, Rückseiten-Auswahl, Platzhalter
  02/03 (Blase sichtbar, 0 Marker, Drehung 1,048 rad), Rückkehr Hoth (3 Marker).
- **Headless-Smoke (`run_qa.ps1 -Scenario smoke`):** 1920×1080, `QA_DONE failures=0`, Exit 0.
- **Tests (`test_galaxy_selection.gd`):** neuer Test
  `test_surface_front_faces_outward_and_rotates_with_markers_and_route` (Wicklung/Normalen aller
  drei Planeten, Wolkenhülle, Elternknoten von Oberfläche/Markern/Route, Blase außerhalb,
  Rotation = `Orientation` = `PlanetRotationController.basis()`, Marker und Wegpunkt fest im
  Rotationsraum). Suite 19/19 grün.
- **Vollständige Regression (`tools/dev/full_test.ps1`):**   **51 Suiten, 520/520 Tests bestanden, 0 Fehler**, 867 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende ObjectDB-Leakwarnung beim Beenden.
- Kein Git-Commit, kein Push. Doku: dieser Abschnitt, `docs/Holographic_Galaxy_Selection.md`
  §19, `docs/GRAPHICS_AND_SETTINGS.md` §24, Bilder `docs/screenshots/planet_marker_fix_1920x1080/`.

## 0r. Runde 28.12.2026 – Marker fest am inneren Planeten, Hologramm-Blase als eigene Schicht

- **Analyse:** `Planet_hoth` → `Orientation` (Basis = `PlanetRotationController.basis()`) trug
  `Surface`, `HoloGrid` (aus), `Clouds`, `Atmosphere`, die sechs `MissionMarker` und
  `MissionRoute`; daneben `OrbitRings`. Marker-lokale Position konstant, Overlay == `unproject`
  (0,00 px) in allen Zügen; keine gegenläufige oder doppelte Rotation, Marker-Parent nie die
  Blase. Ursache des Eindrucks: Shells im Rotationsrahmen, Marker ragten über Wolken/Blase
  (Säule bis ≈ 1,16 R, ausgewählt ≈ 1,34 R), Limb-Blende erst bei 0,14 R.
- **Struktur (`planet_projection.gd`):** `Orientation/Markers` (Identitäts-Transform) mit den
  sechs Markern; `HoloShell` (Kind des Pivots, kamera-zugewandt in `_apply_rotation`) mit
  `Atmosphere` + `HoloGrid`; `Clouds` bleibt in `Orientation`; `_make_shell(..., parent)`.
  Blase unverändert (Radius 1,085, gleicher Shader/Material/Strength, Ringe 1,26/1,40/1,52).
- **Marker/Randblende:** `BASE_SCALE` 0,80, Lichtsäule 0,10 (Position `CORE_HEIGHT +
  0,05·scale.y`); Randblende `smoothstep(0, 0,20·R, R − Abstand)` in `galaxy_selection.gd`.
  Geografische Positionen, Reihenfolge, Route, Karte, Picking, Platzhalter unverändert.
- **Tests (`test_galaxy_selection.gd`):** Schalenpfade `HoloShell/...` umgestellt; neu geprüft:
  Marker an `Orientation/Markers` und nicht an der Blase, `HoloShell` kamera-zugewandt, läuft
  nicht eigenständig, bleibt beim Drehen unverändert, `ATMO_RADIUS` 1,085. Fokussiert 74/74 grün.
- **Fenster-QA 1920×1080:** `planetmarker` vorher (`eb_qa_planetmarker`, 15 Shots) und nachher
  (`eb_qa_planetmarker_after`, 18 Shots) 0 Fehler, Exit 0: Ruhe, Züge links/rechts/oben/unten,
  schneller Wisch mit Trägheit (yaw 0,705 → 1,727 rad), Richtungswechsel, Rückseite, Hover,
  Auswahl, System 02/03, Rückkehr; Sichtprüfung aller Bilder: Marker auf der Schneeoberfläche,
  am Limb vor dem Glasrand ausgeblendet, Blase und Ringe unverändert. `campaign` (`eb_qa_campaign_r`):
  210 `QA_CHECK ok`, 0 Fehler, 37 Screenshots.
- **Vollständige Regression (`tools/dev/full_test.ps1`):** **51 Suiten, 519/519 Tests bestanden,
  0 Fehler**, 854 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende ObjectDB-Leakwarnung
  beim Beenden.
- Kein Git-Commit, kein Push. Doku: dieser Abschnitt, `docs/Holographic_Galaxy_Selection.md`
  §18, `docs/GRAPHICS_AND_SETTINGS.md` §23.

## 0q. Runde 27.12.2026 – Truppen-Flimmern behoben, Planetenauswahl aufgewertet, Marker bleiben auf der Planetenscheibe

- **Flimmern (Ursache und Fix):** `shaders/hardsurface.gdshaderinc` berechnete Facettenkennung
  (`fh1`, `fh2`), `facet_chip`-Zellen und Patch-Salz aus Weltkoordinaten (`v_world_pos`,
  `an_world`). Laufende Truppen (Pfadbewegung, `_root.rotation.y` in `enemy_visual.gd`) ließen
  die Hash-Zellen je Bild wandern → Facettenton und Abplatzer sprangen. Jetzt Objektraum
  (`v_obj_pos`, `an_local`, `op = v_obj_pos * detail_scale`), quantisiert wie bisher;
  Darstellung sonst unverändert.
- **Planetenbild:** neuer `shaders/galaxy_planet.gdshader` (unshaded, eigene Lichtrechnung:
  Terminator mit Licht von links oben, Hemisphere-Ambient, kühle Schattenseite, Rim, Glanz,
  Glow, Brightness), `_surface_mat` als `ShaderMaterial` in `planet_projection.gd`;
  Hoth-Farben neu (helle Schneefelder, blaue Gletscherbecken ab h < −0,010, dunkle Becken ab
  h < −0,030, slate-blaue Grate, Polkappen), Relief-Grenzen −0,058…0,054; Wüste/Ozeanwelt
  kontrastreicher; Platzhalter `subdivisions` 3; Wolken, Halo-Ringe und Aktivierungsring
  kräftiger.
- **Atmosphäre:** `shaders/galaxy_atmosphere.gdshader` als schmaler Saum, `ATMO_RADIUS` 1,215 →
  1,085.
- **Marker:** `mission_marker.gd` kompakter (`BASE_SCALE` 0,88, `CORE_HEIGHT` 0,050, Scheibe
  0,100/0,112, Lichtsäule 0,18); `galaxy_selection.gd` mit Randblende
  (`smoothstep(0, 0,14·R, R − Abstand zur Scheibenmitte)`, gleiches `fade` für 3D-Modell und
  Overlay); `galaxy_connector.gd` blendet 2D-Akzente früher aus (`0,02·R…0,18·R`),
  `set_marker_entries` nimmt Scheibenmitte/-radius optional; `frozen_lake` lon 26°/lat −14°.
- **Tests:** bestehende Erwartungen unverändert, keine Abschwächung. Fokussiert:
  `galaxy_selection` 18, `campaign_screen` 10, `enemy_models` 14, `tower_models` 18,
  `character_overhaul` 13, `hoth_world` 12, `space_menu` 7, `main_menu` 7, `visual_design` 8
  → 107/107 grün.
- **Fenster-QA 1920×1080 (echtes Fenster):** `galaxycheck` 13 Screenshots, 0 Fehler, Exit 0
  (Übersicht, Zoom, Drag-Zwischenbild, Rückseite, Hover, Auswahl, System 02/03); Sichtprüfung:
  Hoth als helle facettierte Eiswelt, Wüste goldocker, Ozeanwelt smaragdgrün, schmaler
  Atmosphärensaum, kräftigere Halo-Ringe; alle Marker auf der Scheibe, am Limb weich
  ausgeblendet, Schloss/Tag früher weg, keine Marker auf dem Halo. `flicker` 3 Nahaufnahmen
  laufender Truppen (0,16 s Abstand), 0 Fehler: Facettenton je Fläche stabil.
- **Fenster-QA `campaign` (1920×1080, echtes Fenster):** 37 Screenshots, **210 `QA_CHECK ok`**,
  0 Fehler, Exit 0; Sichtprüfung von Drag-Zwischenbild, Rückseite, Ozeanwelt-Zoom und
  Auswahl mit Karte/Linie: Marker sitzen auf der Scheibe, am Limb weich ausgeblendet, kein
  Schloss auf dem Halo.
- **Vollständige Regression (`tools/dev/full_test.ps1`):** **51 Suiten, 519/519 Tests bestanden,
  0 Fehler**, 867 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende
  ObjectDB-Leakwarnung beim Beenden.
- Kein Git-Commit, kein Push. Doku: dieser Abschnitt, `docs/Holographic_Galaxy_Selection.md`
  §17, `docs/GRAPHICS_AND_SETTINGS.md` §22 (und Verweis in §19).

## 0p. Runde 27.12.2026 – Figuren-Feinschliff, lebendigerer Weltraum-Hauptbildschirm, Schiffe überarbeitet

- **Facettenton (`shaders/hardsurface.gdshaderinc`):** Facettentöne um 0,10 nach unten versetzt
  (`lvl ... - 0.60`), damit helle Rüstungen auf Schnee nicht ausbrennen und dunkle Facetten die
  Form tragen. **Weiße Rüstungen (`surface_library.gd`):** `clone_armor_lp` und `trooper_lp`
  mit `facet_tint` 0,34 und leicht gedämpftem `base_color` (Klon 0,90/0,92/0,96; Sturmtruppler
  0,86/0,89/0,94).
- **Figuren:** Ahsoka-Montrals kürzer und stärker nach außen/hinten geneigt (`ahsoka_rig.gd`);
  Anakin linke Schulter als kleinere runde Stoffkappe mit heller Kante und Lederriemen, dunkler
  Brust-Einsatz schmaler (`char_models.gd`); Schildträger-Schild schmaler, seitlich versetzt,
  kalte Stahlplatte mit blauem Winkel und Akzentstreifen, Ruhepose schräg geneigt
  (`enemy_model_shield_bearer.gd`, `enemy_visual.gd`). Übrige Figuren über den Shader-Umbau
  (AT-ST, AT-AT, Späher, Techniker, Klon-Schwerer) geprüft und unverändert für gut befunden.
- **Begleitschiffe (`scripts/world/escort_ship.gd`, neu):** `EscortShip` mit `"consular"`
  (Republik-Fregatte, drei Triebwerke) und `"gozanti"` (Imperium, vier Zylindertriebwerke,
  Andockklammern); `damaged`-Variante für das abstürzende Schiff.
- **Kulisse (`scripts/world/space_backdrop.gd`):** drei Begleitschiffe, 14 Jäger in vier Staffeln
  (8 TIE, 6 X-Flügler), Turbolaser-Salven (Pool 12) mit Einschlagsblitzen (Pool 26),
  Jäger-Laser auf Jäger und Schiffe, Absturzschleife (`MenuCrashShip`, 2,5 s Start, 13 s Flug,
  4,5 s Pause) mit Feuer-/Rauchfahne und Explosion am Planeten. Neue Getter `get_escorts`,
  `get_crash_ship`, `is_crash_active`, `get_crash_runs`, `get_crash_explosion_total`,
  `get_spawned_turbo_laser_total`, `get_spawned_flash_total`. Hüllenprüfung um die drei
  Begleitschiffe erweitert (5 Hüllen).
- **Großschiffe:** `star_destroyer.gd` und `venator_star_destroyer.gd` mit helleren Farben,
  Triebwerksfahnen, Hangar-Leuchtstreifen auf der Unterseite, Kiel-Lichterketten und je acht
  zusätzlichen Türmen (ventral bzw. Flanken). **Jäger/Speeder:** Low-Poly-Malstil
  (`facet_tint`, `facet_edge`, `facet_chip`), matte Werte gegen Glanzlichter, TIE-Rahmen dunkler.
- **Tests:** `tests/test_space_menu.gd` erweitert (Begleitschiffe, Absturz, verrußte Hülle,
  Facettentöne, 14 Jäger, 5 Hüllen, Turbolaser, Blitze, Explosion, Staffelzonen); Hüllen- und
  Jägerabstand (≥ 12 m) über 1500 Schritte weiter geprüft. Fokussierte Gruppe aus 7 Suiten
  **79/79 grün**.
- **Vollständige Regression (`tools/dev/full_test.ps1`):** **51 Suiten, 519/519 Tests bestanden,
  0 Fehler**, 853 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende ObjectDB-Leakwarnung.
- **Fenster-QA (1920×1080, echtes Fenster):** `smoke` 0 Fehler, 4 Screenshots, Exit 0; 10 Figuren-
  Nahaufnahmen gesichtet (Sturmtruppler und Klon-Soldat jetzt klar vom Schnee abgesetzt, Ahsoka
  mit Targruta-typisch seitlich geneigten Montrals, Anakin mit runder Schulter, Schildträger
  mit schmalem schrägem Schild); Menü-Kulisse zu sechs Zeitpunkten gesichtet (Start, Absturz
  früh/mittig/tief, Explosion, danach): Begleitschiffe, Turbolaser und Absturz mit Feuerschweif
  und Explosion sind sichtbar, Titel, Leittext und Panel bleiben frei; `levels` 0 Fehler,
  97 Screenshots, Exit 0.
- Kein Git-Commit, kein Push. Doku: dieser Abschnitt, `docs/GRAPHICS_AND_SETTINGS.md` §20–21,
  `docs/UI_UX_OVERHAUL.md` §18, `docs/architecture/TASK_MAP.md`.

## 0o. Runde 27.12.2026 – Low-Poly-Figurenmaterialien: Facettentöne, harte Kanten, Lackschaden-Inseln

- **Shader (`shaders/hardsurface.gdshaderinc`):** vier neue, neutrale Uniforms (Standard 0 =
bisheriges Verhalten; Welt, Plattform und Effekte bleiben unverändert): `facet_tint` (vier
abgestufte Töne je Dreiecksfläche), `facet_edge` (helle Kante an Facettengrenzen, mit Entfernung
ausgeblendet), `facet_chip`/`facet_chip_color` (Lackabplatzer-Inseln in groben Weltzellen;
Schnee deckt sie zu). Facettenkennung aus Normale und Ebenenabstand der Fläche über
Bildschirmableitungen der Weltposition (maßstabsunabhängig) und quantisiert – ohne Quantisierung
verstärkt der Hash Gleitkomma-Unterschiede je Pixel zu 2×2-Rauschen.
- **Presets (`scripts/world/surface_library.gd`):** neu `clone_armor_lp`, `trooper_lp`,
`walker_lp` (grobe Panzerplatten `panel_scale` 0,95 mit harten Fugen), `jedi_cloth_lp`
(`vertex_color_srgb: false`, matt, `roughness_base` 0,92), `jedi_skin_lp`, `fig_metal_lp`.
Gemeinsam: `micro_amount` 0,03–0,04, `bump_height` 0, `wear` 0, `sparkle` 0, reduzierte
Schneemengen (Rüstungen 0,26–0,40, Stoff 0,10, Haut 0,03).
- **Zuordnung:** `TowerVisual._create_materials()` (Klon `clone_armor_lp`, Jedi `jedi_cloth_lp`,
Haut `jedi_skin_lp`, Metall `fig_metal_lp`), `EnemyVisual._create_materials()` bildet
`trooper`/`walker` auf `trooper_lp`/`walker_lp` ab und deckelt Fraktions-Schneewerte
(Hoth 0,85 → 0,48 Rüstung, 0,62 Läufer), damit weißes Plastoid nicht unter Schnee verschwindet.
Dreieckszahlen unverändert (Shader ändert keine Geometrie).
- **Tests:** `test_tower_models.gd` und `test_enemy_models.gd` an das beabsichtigte Material
angepasst (Facettentöne, harte Kanten, körnungsfrei, keine feinen Paneele auf Klon-/
Sturmtruppler-Rüstung, grobe Platten auf AT-ST/AT-AT, Schnee); Fraktionsdaten und
`test_enemy_factions.gd` unverändert. Fokussierte Gruppe aus 6 Suiten **68/68 grün**.
- **Vollständige Regression (`tools/dev/full_test.ps1`):** **51 Suiten, 519/519 Tests bestanden,
0 Fehler**, 804 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende ObjectDB-Leakwarnung.
- **Fenster-QA (1920×1080, echtes Fenster):** `smoke` 0 Fehler, 4 Screenshots, Exit 0;
`levels` 0 Fehler, 97 Screenshots, Exit 0, 0 `SCRIPT ERROR`. Nahaufnahmen aller zehn Figuren
(je 1920×1080) gesichtet: saubere Facettentöne, klare Silhouetten, harte Kanten, einzelne
Lackschaden-Inseln, Schneekappen; keine Körnung oder Pixelmuster mehr;bei normalem Spielabstand
in Level-1-Screenshots stimmig.
- Kein Git-Commit, kein Push. Doku: dieser Abschnitt, `docs/GRAPHICS_AND_SETTINGS.md` §19,
`docs/architecture/TASK_MAP.md`.

## 0n. Runde 27.12.2026 – Kein Ruckeln beim Auswählen/Platzieren, Hauptmenü, Flugstaffeln, Low-Poly-Figuren

- **Ursache des Ruckelns (temporäre Messsonde, RTX 4070, 1920×1080, D3D12):** Jede Bauauswahl
  baute das Vorschaumodell neu (`TowerVisual.build`, 33–66 ms GDScript-Geometrie), jedes Platzieren
  baute das Turmmodell neu (43–85 ms). Nach einem Grafikwechsel (z. B. Ultra mit MSAA 4x, SSR,
  SSAO) kamen Pipeline-Neukompilierungen beim ersten Zeichnen hinzu (surf+1..3, draw+2..3).
  Auch die zurückgegebene Pool-Kopie baute noch neu (49–81 ms beim zweiten Platzieren gleicher Typen).
- **Turmvorrat (`scripts/entities/tower_visual_pool.gd`, neu):** eine Vorlage je Typ × Ausführung
  (4 × 3 = 12) wird beim Laden der Szene gebaut (`prewarm()`); jeder Turm erhält eine Kopie
  (`TowerVisual.clone_from`, ~1–2 ms): Knoten dupliziert, Meshes und statische Materialien geteilt,
  Leucht-, Mündungsfeuer- und Klingenmaterialien sowie CharacterRigs und AhsokaRig (eigenes Rig,
  eigene Klingenspuren-Meshes) eigen. Zurückgegebene Kopien (Verkauf, Neukonfiguration) nutzt der
  Vorrat wieder (~0,03 ms). `Tower` nimmt Modelle über `visual_pool`; ohne Pool baut es wie bisher.
- **Bauvorschau (`placement_preview.gd`):** vier Geister werden einmal gebaut und beim Umschalten
  nur ein-/ausgeblendet (`prewarm()`, `get_ghost_visual()`), das aktive Kind heißt weiter „Ghost“.
- **Pipeline-Warm-up (`scripts/game/visual_warmup.gd`, neu):** nach Grafikwechsel oder Schlachtstart
  rendert ein kleiner Unter-Viewport (spiegelt MSAA, AA, TAA, Skalierung, Debanding; geteilte Welt;
  eigene Render-Ebene `1 << 19`, außerhalb der Spielkamera) nacheinander Ringe, 4 Geister, je Turmtyp
  die drei Ausführungen und alle Gegnertypen der Fraktion (inkl. Sturmtruppler-Variante) und wartet
  auf stabile Pipeline-Zähler: 16 Aufträge. `Game._sync_warmup_signature()` startet es bei jeder
  pipeline-relevanten Grafikänderung neu.
- **Messung nachher (gleiche Sonde):** Bauauswahl 9,2–9,8 ms (0 Frames über 16,7 ms,
  surf+0/draw+0/spec+0); erstes Platzieren je Typ 16,1–20,9 ms (höchstens 1 Frame knapp über
  16,7 ms; Klon-Schwerer und Anakin ohne Pipeline-Kompilierungen), zweites Platzieren 12,3–13,1 ms
  (0 über 16,7 ms, keine Kompilierungen); direkt nach dem Grafikwechsel 3 Frames über 16,7 ms
  (max. 51,3 ms) während des Warm-ups statt 13 Frames bis 139 ms.
- **Hauptbildschirm (`main_menu.gd`, `ui_style.gd`, `shaders/main_menu_overlay.gdshader`,
  `space_backdrop.gd`):** neues Menü-Overlay und neue UI-Bausteine; Jäger fliegen in festen Staffeln;
  Hüllen-Funktionen (`compute_ship_hull_bounds`, `get_ship_hulls`, `distance_to_ship_hull`) halten
  Schiffe und Jäger auseinander: kleinster Jäger–Hülle-Abstand 28,54 m, Jäger–Jäger 17,12 m,
  Sky-Speeder 8,96 m. `test_main_menu.gd`/`test_space_menu.gd` erweitert (65/65 grün).
- **Low-Poly-Figuren (`char_models.gd`, `ahsoka_rig.gd`, `tower_visual.gd`):** neue Facetten-Helfer
  (`loft_rings`, `facet_loft`, `facet_limb`, `facet_plate`, `facet_panel`, `facet_ball`); Klone,
  Anakin, Umhang und Ahsoka bestehen aus facettierten Teilstücken statt Zylinder/Rechteck-Blöcken.
  Dreiecke: Klon-Soldat L1 8.944 (Budget ≤9.000), Schwerer L1 11.852 / L3 12.528,
  Anakin 8.516 / 9.252 / 10.204, Ahsoka 8.544 / 8.944 / 9.364.
- **Low-Poly-Gegner (`enemy_geo.gd`, `enemy_model_trooper.gd`, `_scout.gd`, `_shield_bearer.gd`,
  `_technician.gd`, `_hoth_kit.gd`):** `box`/`box_rot` als Achtkant, neue Helfer `faceted_box`,
  `faceted_plate`, `oct_limb`, `band`; Sturmtruppler, Schneespäher, Schildträger, Feldtechniker und
  Hoth-Kit umgebaut, AT-ST/AT-AT erben über `EnemyGeo`. Dreiecke: Sturmtruppler 9.536 (vorher 5.944),
  Kommandant 10.176, Schneespäher 5.040, Schildträger 6.464, Feldtechniker 6.152, AT-ST 8.256,
  AT-AT 14.712. `test_enemy_factions.gd` erwartet die neuen Dreieckszahlen (43/43 grün).
- **Low-Poly-Schiffe/Requisiten (`star_destroyer.gd`, `venator_star_destroyer.gd`, `space_fighter.gd`,
  `sky_speeder.gd`, `event_visuals.gd`, `hoth_world.gd`, `echo_base.gd`, `level_base_sites.gd`,
  `level_themes.gd`, `route_terminals.gd`):** bevelte Boxen, Facettenkuppeln, geodätische Kabinen,
  gröbere Schneekappen; `hoth_world.gd` nur Speeder-Parameter `s2.altitude` 21 → 25,5.
- **Tests:** neue Suite `tests/test_visual_warmup.gd` (8 Tests: Vorrat, Kopien mit eigenen animierten
  Materialien/Rigs, Animationsverhalten, Geister-Cache, Platzieren/Verkaufen, Warm-up-Plan und
  -Aufräumen, Grafikwechsel fordert neues Warm-up); fokussierte Gruppe aus 14 Suiten **165/165 grün**.
- **Vollständige Regression (`tools/dev/full_test.ps1`):** **51 Suiten, 519/519 Tests bestanden,
  0 Fehler**, 842 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende
  ObjectDB-Leakwarnung beim Beenden.
- **Fenster-QA (1920×1080, echtes Fenster):** `smoke` 0 Fehler, 4 Screenshots, Exit 0;
  `levels` 610 Checks, 0 Fehler, 97 Screenshots, 0 `SCRIPT ERROR`, Exit 0. Sichtprüfung:
  Hauptmenü mit neuem Rahmen, Kommandozentrale-Panel und Typografie, Schiffe und Jäger getrennt
  in Formation; Low-Poly-Figuren, Türme, Basisanlagen und Strecken in Level 1/3/6 stimmig.
  Einzelne Helden wurden im Übersichts-Screenshot nur klein gesehen (Details über Tests und
  Agenten-Sichtprüfung abgesichert).
- Kein Git-Commit, kein Push. Doku: dieser Abschnitt, `docs/PERFORMANCE_AUDIT.md` §12,
  `docs/GRAPHICS_AND_SETTINGS.md` §18, `docs/architecture/TASK_MAP.md`.

## 0m. Runde 27.12.2026 – Low-Poly-Pass für alle 3D-Objekte

- **Neue Bauhilfen (`hoth_geometry.gd`, alle mit flachen Normalen):** `build_cyl_mesh`,
  `build_torus_mesh`/`add_torus` (kantiger Querschnitt), `build_icosphere_mesh` (Subdivisions
  0 = 20, 1 = 80, 2 = 320, 3 = 1280 Dreiecke).
- **Holo-Projektor (`hologram_projector.gd`):** Sockel/Plattformen 10–12 Seiten statt
  48–80, Torus-Körper 20–28×4 statt 48–88×6–8, `CoreLens` als Ikosaeder (320) statt
  36×16-Sphäre, Projektionskegel 16-seitig statt 40×16, Gantry-Ringe 28–44 statt 64–128
  Abschnitte, Moten 20 Dreiecke. Knotennamen und Aufbau unverändert.
- **Planet/Marker (`planet_projection.gd`, `galaxy_planet_data.gd`, `mission_marker.gd`):**
  Hoth 1280 statt 5120 Dreiecke, Platzhalter 320 statt 1280; Wolken, Atmosphäre und HoloGrid
  als facettierte Ikosaeder im selben Raster; Orbit-Ringe 36/40/40 statt 88/104/120;
  Marker mit 10-seitiger Scheibe, Ikosaeder-Kern und Torus-Ringen mit 12–16 Abschnitten.
- **Effekte/Welt:** Schutzkuppel (Ikosaeder 320), Reparaturfunke, Glut und Feuerball als Ikosaeder,
  `FXUtil.particle_sphere` liefert facettierte Kugeln (Feuerball 80, Glut/Rauch/Blitz 20
  Dreiecke) statt UV-Sphären; Sabre-Klingen (`ahsoka_rig.gd`, `tower_visual.gd`),
  Versorgungsstrahl/Eisdecke (`event_visuals.gd`), Verbindungsstrahlen (`galaxy_selection.gd`)
  und Motorleuchten (Sternenzerstörer, Venator, Raumjäger, Sky-Speeder) sowie Dampfschwaden
  (`level_themes.gd`) sind facettiert.
- **Unverändert:** Gegner, Türme, Helden, Echo Base, Felsen, Eisspitzen, Terrain und Schiffe
  waren schon flach schattiert; die Streak-Blobs in `space_backdrop.gd` (8–10 Segmente,
  reiner Shader-Leuchtkörper) bleiben.
- **Tests:** `test_galaxy_selection.gd` erwartet jetzt 1280 Dreiecke für Hoth (vorher 5120);
  fokussierte Gruppe aus 13 Suiten **161/161 grün**.
- **Fenster-QA (`eb_lp1`, `eb_lp2`):** `campaign` 210 Checks ok, 0 Fehler, 37 Screenshots,
  Exit 0; `levels` 610 Checks ok, 0 Fehler, 97 Screenshots, Exit 0. Sichtprüfung:
  Planeten deutlich facettiert mit klarem Low-Poly-Halo, Projektor-Sockel/Ringe/Strahler
  kantig, Marker eckig, Weltszenen unverändert stimmig; Primitive in der Systemansicht
  80 756/85 998/91 531 → 50 442/52 998/58 538, Draw Calls gleich (232/265/351), 110 fps.
- **Vollständige Regression (`tools/dev/full_test.ps1`):** **50 Suiten, 509/509 Tests bestanden,
  0 Fehler**, 524 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende
  ObjectDB-Leakwarnung beim Beenden.
- Kein Git-Commit, kein Push. Doku: `docs/Holographic_Galaxy_Selection.md` (§1, §2, §11),
  `docs/PERFORMANCE_AUDIT.md` §11, `docs/architecture/TASK_MAP.md`.

## 0l. Runde 27.12.2026 – Grafik-Überholung (Shader, Modelle, Effekte) und neue Grafikoptionen

- **Shader (`shaders/`):** `hardsurface.gdshaderinc` nutzt jetzt die bisher toten Uniforms:
  feine Körnung (`micro_amount`), abgeplatzte Farbe wird Metall (`metallic_wear`), Fugen und
  Körnung als Normalen-Relief (`bump_height`, Bildschirm-Ableitungen ohne UV), Kanten-AO —
  wirkt auf alle festen Oberflächen (Gegner, Türme, Helden, Echo Base, Gebirge,
  Sternenzerstörer). `hoth_snow.gdshader`: Körnung, Eiskristall-Funken, Fels auf steilen
  Hängen (Hangneigung in Vertex-Blau, `hoth_terrain.gd::_terrain_color`), Mulden-AO.
  `hoth_ice.gdshader`: innere Bruchlinien. `hoth_road.gdshader`: Funken in den Fahrspuren,
  Fahrspuren glatter (Rauheit 0,08). `hoth_sky.gdshader`: hohe Eisschleier, Horizont-Dunst
  zur Sonnenseite.
- **Effekte/Modelle (`scripts/entities/`):** `fx_util.gd` mit weicher radialer
  Lichtpunkt-Textur (64×64 Gradient, kein Bild) für Partikel-Billboards und HDR-Faktor 1,55
  für additive Energien (Blaster, Ion, Lichtschwert, Funken, Ringe); Leuchtteile der Gegner
  (`enemy_visual.gd`) mit HDR-Faktor 2,3; `combat_fx.gd` mit festem Pool aus 4 schattenlosen
  `OmniLight3D`-Blitzlichtern (keine Knoten zur Laufzeit, Test `get_child_count` bleibt grün).
- **Neue Grafikoptionen (live, in Profilen enthalten):** `debanding` (bool, Default an,
  `Viewport.use_debanding`), `tonemap` (`aces`/`agx`/`filmic`, Default `aces`), `height_fog`
  (`off`/`low`/`medium`/`high`, Default `low`, `fog_height`/`fog_height_density`, nur Hoth),
  `ssr` (`off`/`low`/`medium`/`high`, Default `low`, `ssr_max_steps` 24/40/64). Profil „Hoch“:
  Debanding an, ACES, Bodendunst niedrig, SSR niedrig; „Mittel“: Debanding an, sonst aus;
  „Ultra“: Bodendunst hoch, SSR hoch. Panel: Reiter Grafikqualität (+ Banding-Schalter, SSR)
  und Erweiterte Grafik (+ Tonemapping, Bodendunst); Hinweis „Nicht verwendet“ nennt jetzt
  SSIL, volumetrischen Nebel, Tiefen-/Bewegungsunschärfe und LOD (SSR ist echte Option).
- **Tests:** `test_game_settings`, `test_settings_panel`, `test_graphics_and_settings_overhaul`
  um die neuen Schlüssel erweitert (Speichern/Laden, Neustart, Profil-Matrix, Live-Vorschau +
  Abbrechen, Panel-Sync); `test_hoth_world`, `test_visual_design`, `test_combat_system`,
  `test_enemy_models` grün (107/107 in der fokussierten Gruppe).
- **Fenster-QA 1920×1080:** `-Scenario levels`: 610 Checks ok, 0 Fehler, 97 Screenshots, Exit 0
  (`eb_levels2`); `-Scenario campaign`: 210 Checks ok, 0 Fehler, 37 Screenshots, Exit 0
  (`eb_qa9`); `-Scenario smoke`: 0 Fehler. Sichtprüfung: Schnee mit Körnung/Funken, Fels auf
  Hängen, Eis mit Bruchlinien, Straßen mit glitzernden Fahrspuren, Wolken/Eisschleier am
  Himmel, Explosionsblitze, neue Panel-Zeilen; A/B-Sichtprobe (temporäres Szenario, wieder
  gelöscht) bestätigt sichtbare Wirkung von Bodendunst, SSR und AgX/Filmic.
- **Performance (Kurzlauf 4 s, `run_bench.ps1`):** „Hoch“ (neu) 103,4 fps `enemies100` /
  100,5 fps `combat` / 110,1 fps `wave8`; mit Debanding/Bodendunst/SSR aus 102,6 / 97,6 /
  109,9 fps — Differenz in der Streuung, kein Regress belegt (Details
  `docs/PERFORMANCE_AUDIT.md` §10).
- **Vollständige Regression (`tools/dev/full_test.ps1`):** **50 Suiten, 509/509 Tests bestanden,
  0 Fehler**, 586 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende
  ObjectDB-Leakwarnung beim Beenden.
- Kein Git-Commit, kein Push; alle Änderungen liegen im Arbeitsbaum. Doku:
  `docs/GRAPHICS_AND_SETTINGS.md` (§2, §5, §8, §15–§17), `docs/PERFORMANCE_AUDIT.md` §10,
  `docs/architecture/TASK_MAP.md`.

## 0k. Runde 27.12.2026 – Halo-Ringe, Greif-Faktor 1:1, statische Wolken

- **Ursache der „wandernden Punkte“ (`planet_projection.gd`):** Oberfläche, Marker und Weg
  sind konstruktiv starr auf `Orientation` (gleiche Basis; Tests und Fenster-QA mit
  Zwischenbildern bestätigen das). Die sichtbaren Punkte, die beim Maus-Drehen über die
  Planetenscheibe liefen, waren die gekippten Orbit-Ringe (14°/−20°, Radius 1,26–1,52 R):
  Ihre vorderen Bogen lagen vor der Kugel und kreuzten die Planetenfläche.
- **Halo-Ringe:** `OrbitRingA/B/ActivateRing` ohne Neigung, `_rings_root` direkt am
  Planeten-Pivot; `set_view_basis` speichert die Kamera-Basis; `_apply_rotation` setzt
  `_rings_root.transform = Transform3D(_halo_world_basis(), 0)` (X = Bild-rechts, Y = von der
  Kamera weg, Z = Bild-hoch). Kamera-zugewandter Kreis um die Planetenscheibe, immer außerhalb
  der Kugel, kein Eigenlauf, keine Kopplung an die Planetendrehung. Knotennamen und Getter
  bleiben erhalten.
- **Greif-Drehung 1:1 (`galaxy_selection.gd`):** `_drag_radians_per_pixel()` =
  `1,03·(1 − R/(1,03·f))/R` (`R` = sichtbarer Planetenradius, `f` = Brennweite in logischen
  Pixeln) → Übersicht ≈ 0,0089 rad/px, Zoom ≈ 0,0044 rad/px (vorher fest 0,0072/0,0052; im
  Zoom lief die Oberfläche ~1,6× schneller als der Zeiger). Yaw und Pitch nutzen denselben
  Faktor. Hinweistext im Zoom-Panel: „Ziehen dreht den Planeten – Marker und Weg bleiben fest
  auf der Oberfläche.“
- **Wolken (`shaders/galaxy_clouds.gdshader`):** statisches Muster im Planetenraum
  (`swirl(d, 0.0)` statt `TIME`) — drehen starr mit der Kugel.
- **Tests (`tests/test_galaxy_selection.gd`):** Test umbenannt in
  `test_planet_drag_keeps_markers_route_rigid_and_rings_as_halo` (Halo kamera-zugewandt,
  außerhalb der Scheibe, unbewegt bei Drehung; Marker starr; Greif-Faktor 1:1);
  Pointer-Drag-Erwartungen mit `_drag_radians_per_pixel()`. Fokussiert
  `test_galaxy_selection` (18) + `test_campaign_screen` (10): **28/28 grün**.
- **Fenster-QA 1920×1080 (`tools/qa/qa_campaign.gd`, Lauf `eb_qa_campaign8`):** Halo-Checks
  (kamera-zugewandt, außerhalb der Scheibe, steht bei Zug und Zwischenbild still,
  überstreicht nie die Scheibe), Marker-Starrheit mit Vorher-Wert, Drag ab Marker mit
  15-px-Schritten. **210 Checks ok, 0 Fehler, 37 Screenshots**, Exit 0; Performance: Übersicht
  110 fps / 231 Draw Calls / 80 756 Primitive, Hoth-Fokus 110 / 265 / 85 998, Karte + Linie
  110 / 351 / 91 531. Sichtprüfung: Scheibe frei von Ringpunkten, sauberer Halo in Übersicht,
  Zoom, gekippt, Zoom-Übergang und Karussell-Zwischenbild.
- **Vollständige Regression (`tools/dev/full_test.ps1`):** **50 Suiten, 509/509 Tests bestanden,
  0 Fehler**, 596 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende
  ObjectDB-Leakwarnung beim Beenden.
- Kein Git-Commit, kein Push; alle Änderungen liegen im Arbeitsbaum. Details:
  `docs/Holographic_Galaxy_Selection.md` §16, `docs/PLANET_ROTATION_AND_MISSION_ROUTES.md` §14.

## 0j. Runde 27.12.2026 – Karussell-Drehung, starre Projektionsringe und aufgeräumte Planetenauswahl

- **Karussell-Drehung (`scripts/ui/planet_carousel.gd`):** Die drei Körper liegen auf einem
  zyklischen Ring (Slot 0 = Zentrum, +1 = nächster rechts, −1 = vorheriger links). Ein Wechsel
  tauscht nicht mehr, sondern dreht die Auswahl gerichtet: `NÄCHSTER`/`→`/`D`/Mausrad abwärts
  = +1 (rechter Nachbar kommt ins Zentrum, der bisherige Aktive wandert nach links, der dritte
  läuft über die Rückseite hinter dem Zentrum auf die rechte Flanke), `VORIGER`/`←`/`A`/Rad
  aufwärts = −1 spiegelbildlich; Flanken-Klick, Wähler-Eintrag und `1–3` nehmen den kürzesten
  Weg (`direction_to`). `set_layout(..., direction)` fährt die Slots stetig über
  `_pose_for_slot()` (`OVERVIEW_WRAP_DEPTH 1,35`, `ZOOM_WRAP_DEPTH 1,55`, `WRAP_SHRINK 0,42`,
  `FRONT_ARC_LIFT 0,10`, `WRAP_ARC_LIFT 0,14`); `snap()` normalisiert zyklisch. Neue Abfragen
  `direction_to`, `last_direction`, `slot_of`. Flankenskala in der Übersicht 0,68 statt 0,82.
- **Starre Punkte (`scripts/ui/planet_projection.gd`, `scripts/ui/galaxy_selection.gd`):**
  Ursache der „entgegengesetzten“ Punkte waren die Orbit-Ringe (`OrbitRingA/B/ActivateRing`),
  die `_process` per `rotate_y(+0,085/-0,06/+0,03·dt)` eigenständig gegen den Planeten drehte.
  Die Eigenrotation ist entfernt; `_apply_rotation` setzt `_rings_root.transform =
  Transform3D(controller.basis(), Vector3.ZERO)`. Marker, Weg und Ringe hängen an derselben
  Basis. `_sync_overlays_now()` läuft jetzt direkt nach jedem Drag-Update und in jedem
  Tween-Schritt (Retikel/Linie/Tooltip ohne Nachlauf).
- **Weg-Reveal (`scripts/ui/planet_mission_route.gd`, `planet_projection.gd`):**
  `set_marker_reveal` koppelt `set_route_reveal`; Segmente blenden mit den Markern ein/aus
  (`_apply_segment`, `visible = _reveal > 0,004`) und sind in der Systemübersicht unsichtbar.
- **UI aufgeräumt (`scripts/ui/galaxy_selection.gd`):** Steuerungshinweise als kompakte Karte
  unten links (`_build_hint_bar`/`_place_hint_bar`, dynamische Höhe, Text je Zustand);
  Richtungslabels `‹ SYSTEM 03` / `SYSTEM 02 ›` unter den Flanken (`CarouselHintLayer`, sofort
  sichtbar, Abbau 8/s); Wähler mit 66-px-Karten, Swatch 48/64 px, Name 13 px, Unterzeile
  „SPIELBAR · x/6“ nur bei Hoth (`_hoth_row_sub.visible = playable`) sonst „PLATZHALTER“,
  darunter „AUSWAHL DREHEN“ mit `‹ VORIGER` / `NÄCHSTER ›`; Top-Bar-Typo größer (Brand 9,
  Titel 19, Untertitel 9, Online 9, Zähler 14); `SYSTEMDATEN`-, Missionskarten- und
  Platzhalterpanel neu gesetzt; nur noch eine Schaltfläche `‹ SYSTEMANSICHT` im Zoom-Panel
  (`_system_view_button`; `_zoom_back_button` entfernt). Hinweis „PROJEKTOR WIRD AKTIVIERT“
  wird in `_on_activation_finished` über `_update_hint()` zurückgesetzt.
- **Tests (`tests/test_galaxy_selection.gd`):** Karussell-Test an zyklische Reihenfolge,
  Richtungen, Wrap-around und Rückseiten-Umlauf angepasst; neuer Test
  `test_planet_drag_keeps_markers_route_and_rings_rigid` (Ringe starr, kein Eigenlauf,
  Ring + Marker gleichsinnig bei Rechts-/Rechts-/Runter-Drag, lokale Koordinaten invariant,
  Overlay ohne Nachlauf, Weg in der Übersicht unsichtbar). Fokussiert
  `test_galaxy_selection` (18) + `test_campaign_screen` (10): **28/28 grün**.
- **Fenster-QA 1920×1080 (`tools/qa/run_qa.ps1 -Scenario campaign`, `tools/qa/qa_campaign.gd`):**
  neue Checks für Karussell-Reihenfolge/-Richtungen, Weg-Reveal, Ring-Starrheit (Probepunkt,
  Basis, Zwischenbild `07e_drag_zwischenbild.png`) und Zwischenzustände der Drehungen
  (Hoth→02, 02→03 im Zoom, 02→03→Hoth in der Übersicht, Gegenrichtung per `VORIGER` mit
  `06f_drehung_gegenrichtung.png`). Ergebnis Lauf `eb_qa_campaign5`: **208 Checks ok,
  0 Fehler, 37 Screenshots**, Exit 0; Performance: Übersicht 110 fps / 232 Draw Calls /
  80 779 Primitive, Hoth-Fokus 110 fps / 265 / 86 006, Karte + Linie 110 fps / 352 / 91 568.
  Sichtprüfung aller Schlüsselbilder ohne Befund.
- **Vollständige Regression (`tools/dev/full_test.ps1`):** **50 Suiten, 509/509 Tests bestanden,
  0 Fehler**, 581 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende
  ObjectDB-Leakwarnung beim Beenden.
- Kein Git-Commit, kein Push; alle Änderungen liegen im Arbeitsbaum. Details:
  `docs/Holographic_Galaxy_Selection.md` §15, `docs/PLANET_ROTATION_AND_MISSION_ROUTES.md` §13.

## 0i. Runde 27.12.2026 – Levelspezifische Start-/Endbauwerke, eigene Basisanlagen, lebendigere Karten ohne Laternen

- **Eigene Start-/Endbauwerke je Level (`scripts/world/route_terminals.gd`):** Statt der
  wiederverwendeten Stein-/Technik-Portale besitzt jede Route in Level 2–6 ein eigenes Start-
  und ein eigenes Endbauwerk (26 Landmarken, je mit eindeutiger `landmark_family`). Starte:
  `canyon_tunnel` (Felsspalte), `ice_crevice` (Eisspalt), `ice_arch` (Eisbogen),
  `lake_station_gate` (Uferstation mit Steg), `factory_gate` (Sägezahnhalle), `service_tunnel`
  (Rohrportal), `container_gate` (Containerstapel), `ridge_pass_arch` (Felstor mit Bannern),
  `ice_cave` (Eishöhle), `rock_tunnel` (Stollenmundloch mit Lore), `fortress_gate`
  (Turmfestungstor), `glacier_cave` (Gletschervault), `snow_trench` (Schützengraben). Enden:
  `canyon_bunker`, `north_service_hatch` (Relaisstation), `lake_base_gate` (Habitatkapsel mit
  Kuppel/Portholes), `south_outpost_gate` (Wetterhütte), `factory_main_gate` (Turbinenhalle),
  `loading_dock`, `cargo_shutter`, `ridge_base_gate` (Bergredoute), `ridge_north_door`
  (Blockhaus), `ridge_south_sally`, `fortress_blast_gate`, `glacier_sally`, `basin_sally`.
  Öffnungen bleiben `half + 0,42` breit und ≥ 3,45 m hoch (AT-AT-tauglich); Starte nutzen
  `_tunnel_shell()` (geschlossen, ohne Leuchtkugeln am Mündungsrand), Enden `_door_panel()` +
  `_build_end_enclosure()`. Alte Tabellen `ROCK_KINDS`/`TECH_KINDS` entfernt.
- **Eigene Basisanlagen (`scripts/world/level_base_sites.gd`, neu):** `LevelBaseSites` sitzt an
  derselben `base_position` (Rotation −PI/2, Blick zur Fahrbahn; Modell per `MODEL_SHIFT`
  1,55 m nach hinten gerückt). Fünf Bauwerkstypen: Canyon-Betonbunker mit Radar/Antenne,
  Habitatkapsel auf Stelzen mit Kuppel/Sonnensegel/Windrad, Turbinenhalle mit Sägezahndach,
  Kessel, Kaminen und Transformatoren, Steinbastion mit Zinnen/Radar/Fahne, Reaktortrommel
  mit glühenden Bändern, Strebepfeilern, Spitzturm und Blasttor. Glow-Materialien pulsieren,
  Radar/Windrad (`BaseRotor*`) drehen. Die klassische Echo Base bleibt als Knoten und
  Spiel-/Testlogik erhalten, ist aber nur in Level 1 sichtbar.
- **Keine Laternen mehr an der Strecke:** Entfernt wurden `RouteRoadBuilder._build_posts()`,
  `RouteEntryBeacon`/`RouteGoalBeacon` in `route_visuals.gd`, `GuidePosts`/`GuidePostLights`,
  `Beacons`/`EntryPosts` (inkl. `_make_beacon`, `_build_beacons`, `_build_entry_posts`,
  `_build_path_posts`, Pulsanimation) in `hoth_world.gd` sowie `post_kind`/`post_color`/
  `post_spacing` in `route_style_data.gd`. `get_beacon_count()` bleibt als API und liefert 0.
- **Fahrbahn und Pfeile:** Alle Markierungen sind jetzt flache Quads mit Vertexfarben
  (`add_chevron`, `add_marking_quad`, ruhige alternierende Hazard-Mittelspur, feine
  Warnkanten) statt erhabener `chevron`-/`hazard`-Blöcke; L1 nutzt dieselben Quads.
  `ThreatChevrons` sind fünf saubere Doppel-Chevrons je Route, `ThreatEdges` feinere Bänder.
  Markierungsabstände in `route_style_data.gd` angepasst.
- **Lebendigere Karten (`scripts/world/level_themes.gd`):** Dampf-/Schneeschwaden
  (`AtmoPuff<n>`) steigen, wachsen und blenden weich; Rotoren (`AtmoRotor<n>`) drehen. Neue
  Kulissen je Level: L1 Funkmaste/Frachtkapseln/Dünen, L2 Felsbögen/Eisfälle/Findlinge,
  L3 Eisschollen/Bojen/Windrad/Funkmast, L4 Laufkrane/Tanklager/Erz-Förderband/Kisten und
  Container, L5 Bannerreihen/Cairns/Eisfälle/Windrad/Dünen, L6 Banner/Eisfälle/Felsbögen an
  der Nordmauer – alle abseits der Fahrbahn.
- **Tests:** `test_hoth_world.gd` prüft das Fehlen der Laternenknoten und `get_beacon_count()
  == 0` (Materialcheck über `RoadMarkings`); `test_routes_system.gd` um
  `test_level_specific_landmarks_and_base_sites` erweitert (Echo Base nur L1 sichtbar,
  `BaseSite` in L2–6, 26 eindeutige `landmark_family`, Markierungen + `ThreatChevrons`, keine
  Laternen). Fokussiert `test_hoth_world,test_routes_system,test_hoth_campaign`: 33/33 grün.
  **Vollständige Regression (`tools/dev/full_test.ps1`): 50 Suiten, 508/508 Tests bestanden,
  0 Fehler, 605 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende
  ObjectDB-Leakwarnung beim Beenden.**
- **Fenster-QA 1920×1080 (`qa_levels.gd`):** **610 Checks ok, 0 Fehler, 97 Screenshots, exit=0**.
  Neue Checks: `get_beacon_count() == 0`, keine Laternenknoten (`GuidePosts`,
  `GuidePostLights`, `RoutePosts`, `RoutePostLights`, `RouteEntryBeacon`, `RouteGoalBeacon`),
  Echo Base nur L1 sichtbar, eigene `BaseSite` in L2–6, ≥ 3 `AtmoPuff*`, ≥ 1 Rotor und
  eindeutige Landmark-Familien je Level. Sichtprüfung: saubere flache Chevrons, keine
  Laternen, eigenständige Start-/Endbauwerke und Basisanlagen, lebendige Kulissen; die
  Endtore liegen in L4–L6 wie zuvor dicht am Basishof (3,0–3,2 m Abstand) und wirken in der
  Spielkamera als geschlossener Komplex. Die ersten QA-Läufe deckten zwei Punkte auf, die
  behoben wurden: doppelte Knotennamen (`AtmoPuff`/`AtmoRotor` → durchnummeriert) und fehlender
  Rotor in Level 4 (Radar auf dem Schornstein der Turbinenhalle ergänzt).
- **Fenster-QA 1920×1080 Planetenauswahl (`qa_campaign.gd`):** **180 Checks ok, 0 Fehler,
  35 Screenshots**; Performance unverändert (Übersicht 110 fps/229 Draw Calls, Hoth-Fokus
  110 fps/262 Draw Calls, Karte + Linie 110 fps/350 Draw Calls).
- **Doku:** `docs/PLANET_ROTATION_AND_MISSION_ROUTES.md` §6/§8/§12,
  `docs/HOTH_PLANET_CAMPAIGN.md`, `PROJECT_MAP.md`, `TASK_MAP.md`. Kein Git-Commit/Push.

## 0f. Runde 26.12.2026 – Holografisches Planeten-Auswahlsystem

- **Vollständiger Ersatz:** `scripts/ui/campaign_screen.gd` (+ `.uid`) gelöscht. „Spielen“ öffnet
  jetzt `scenes/galaxy_selection.tscn` (`GalaxySelection`): Projektionschip, projizierter
  Hoth-Planet, sechs oberflächenverankerte Missionspunkte, animierte Verbindungslinie,
  Missionsdetailkarte. `Game.galaxy_selection` ist die neue Instanz, `campaign_screen` nur noch
  Alias auf dieselbe Instanz; `_open_campaign()`/`is_campaign_open()` bleiben kompatibel.
  Nur Hoth ist spielbar; zwei inaktive Ghost-Slots (`Sektor 05/06`) sind reine Platzhalter.
- **3D-Hologramm:** `GalaxySelection` baut 3D-Welt im eigenen `SubViewport` (1920×1080,
  `own_world_3d`, MSAA 4×, im Ruhezustand `UPDATE_DISABLED`). Hoth: prozedurale Low-Poly-Kugel
  mit Relief, Schnee-/Eisschattierung, Wolken-/Atmosphärenschale, Holo-Raster und Scanlinien
  (`planet_projection.gd`, Shader `galaxy_*.gdshader`). Projektor (`hologram_projector.gd`) mit
  LED-Kranz, Energiekern, Strahl, Partikeln und Aktivierungs-/Deaktivierungsanimation.
- **Bedienung:** freie Rotation per linker Maustaste (horizontal/vertikal, Trägheit), saubere
  Trennung Klick/Drag über Mindestbewegung, UI blockiert Rotation, Marker-Klick startet keinen
  Drag. Hoth-Klick zoomt cineastisch; sechs Marker (sphärische Koordinaten, mitrotierend,
  Rückseite ausgeblendet, kein Durchscheinen) mit Zuständen verfügbar/abgeschlossen/gesperrt
  (Lock-Symbol, Hover-Tooltip).
- **Verbindungslinie & Karte:** Linie startet am ausgewählten Marker, läuft als Konturschiene +
  Lichthof + Kern außerhalb der Planetenscheibe zur Karte (nie durch die Kugel), wird bei
  Rotation laufend aktualisiert; Rückseite blendet Linie/Karte aus und zeigt einen Hinweis.
  Detailkarte (`mission_detail_card.gd`): Name, Levelnummer, Beschreibung, echtes
  Level-Vorschaubild, Schwierigkeit passend zu `HothLevels`, Status, Wege, Wellen, Gegner,
  Umgebung, Ziele, Abschluss/Bestwertung, „MISSION STARTEN“ (gesperrt nicht startbar).
- **Levelstart & Rückkehr:** Start prüft `CampaignProgress`, lädt Levelszene und Kampagnendaten
  über bestehende `Game._on_campaign_mission_started()`-Logik, kein Doppelstart. HUD-End-Overlay
  hat den dritten Button „Kampagnenkarte“ (`EndCampaignButton`, Signal `campaign_pressed`).
- **Vorschaubilder:** sechs echte Levelaufnahmen 640×360 unter `assets/galaxy/previews/*.png`
  (aus den laufenden Hoth-Levelwelten erzeugt), Fallback `galaxy_preview_art.gd`.
- **Daten/Dateien:** `scripts/ui/galaxy_planet_data.gd`, `galaxy_selection.gd`,
  `hologram_projector.gd`, `planet_projection.gd`, `mission_marker.gd`,
  `mission_detail_card.gd`, `galaxy_connector.gd`, `galaxy_preview_art.gd`;
  `scenes/galaxy/*.tscn`; `shaders/galaxy_{backdrop,holo_grid,atmosphere,clouds,projector_beam,ghost_planet}.gdshader`.
- **Tests:** `tests/test_galaxy_selection.gd` (11) neu, `tests/test_campaign_screen.gd` auf 10
  erweitert; fokussiert 21/21 grün. Vollständige Regression: **50 Suiten, 501/501 Tests grün**,
  Dauer 577 s, Exit 0, 0 `SCRIPT ERROR`, 1 vorbestehende ObjectDB-Leakwarnung, keine neuen
  Warnungen.
- **Fenster-QA 1920×1080:** `tools/qa/qa_campaign.gd` neu (echte Mausereignisse,
  `Input.parse_input_event`/`warp_mouse`): 69 `QA_CHECK ok`, 0 Fehler, 19 Screenshots à 1920×1080
  (Projektor-Ruhezustand/-Aktivierung, Übersicht, Zoom, sechs Marker, Rotation horizontal/vertikal,
  Hover, Auswahl, Linie, Karte, anderer Marker, Rückseitenhinweis, gesperrt, abgeschlossen,
  Missionsstart, Rückkehr zur Kampagne, Wiederöffnen). Alle Aufnahmen gesichtet.
- **Performance (QA-Lauf):** Übersicht 110 fps / 9,09 ms (p95 9,19 ms, 286 Draw Calls, 69 122
  Primitive); Hoth-Zoom 110 fps / 9,09 ms (p95 9,25 ms, 285 Draw Calls, 74 101 Primitive);
  Mission ausgewählt (Karte + Linie) 110 fps / 9,09 ms (p95 9,35 ms, 365 Draw Calls, 79 254
  Primitive).
- **Doku:** `docs/Holographic_Galaxy_Selection.md` neu; `docs/architecture/PROJECT_MAP.md` und
  `docs/architecture/TASK_MAP.md` aktualisiert (Auto-Block via `tools/dev/project_report.ps1`).
  Bekannte Einschränkung: Nur Hoth und nur 1920×1080 visuell geprüft; andere Auflösungen und
  weitere Planeten sind nicht Teil dieses Auftrags.

## 0g. Runde 26.12.2026 – Vollständiger Neubau der holografischen Planetenauswahl

- **Neubau statt Nachbesserung:** `galaxy_selection.gd` vollständig neu geschrieben; neue Module
  `planet_rotation_controller.gd` (Quaternionen-Globus), `planet_carousel.gd` (drei Körper,
  Posen, Flankenlogik, Wechselanimation), `galaxy_ui_kit.gd` (Design-Kit). `planet_projection.gd`,
  `hologram_projector.gd`, `mission_marker.gd`, `mission_detail_card.gd`,
  `galaxy_connector.gd`, `galaxy_planet_data.gd` und die Galaxy-Shader überarbeitet;
  `shaders/galaxy_ghost_planet.gdshader` (+ `.uid`) gelöscht.
- **Drei Planeten:** `GalaxyPlanetData.BODIES` enthält genau `hoth` (spielbar, 6 Marker),
  `unknown_02` („UNBEKANNTES SYSTEM 02“, Wüstenwelt) und `unknown_03` („UNBEKANNTES SYSTEM 03“,
  Ozeanwelt) mit eigenen Paletten, Atmosphären, Materialien und Namen. Platzhalter sind keine
  Kampagnenplaneten (keine Level, Marker, Gegner, Starts); Statuspanel „PLANET NOCH NICHT
  VERFÜGBAR“ mit Kartierungstext und „ZURÜCK ZU HOTH“, jederzeit auswählbar, zoombar, drehbar.
- **3D-Komposition:** bis zu drei Kugeln gleichzeitig (Hoth 5120 Dreiecke, Platzhalter je 1280),
  aktiver Körper zentriert und groß (Übersicht 0,90 / Fokus 1,42; Platzhalter 0,74/1,28 bzw.
  0,72/1,26), Flanken kleiner links/rechts (Flankenfehler behoben: `flank_index` zählt nur
  nicht-aktive Körper); Kameraposen, Lichter und Umgebung neu abgestimmt. Oberflächen-Relief
  jetzt pro Ecke berechnet, damit benachbarte Dreiecke ohne dunkle Spalten schließen; das
  flächendeckende Holo-Raster ist ausgeblendet.
- **Projektor:** neuer Chip mit Decks, Kern/Linse, Energieringen, Linsenkranz, 6 Emitter-Pylonen,
  4 Gantry-Ringen, 12 Status-LEDs, Pods, MultiMesh-Leiterbahnen/Klammern/Ticks, 3-Stufen-Strahl
  (Beam/Core/Halo), 26 Moten, `CoreLight`. Strahl endet am **unteren Planetenrand**, Flankentether
  an den Nebenplaneten; Aktivierung zündet LEDs → Kern → Strahl → Planeten-Reveal → UI.
- **Rotation (durch Abschnitt 0h abgelöst):** `Q = Qy(yaw)·Qx(pitch)·Basis`, Achsen fest (Welt-Y horizontal, Welt-X vertikal),
  kein Rollen/Achsenwechsel, Pivot im Planetenmittelpunkt; `0,0072` bzw. `0,0052` rad/px,
  Neigung ±1,12 rad; Trägheit als Winkelgeschwindigkeit (Faktor 0,42, max. 4,2 rad/s, Abklingen
  3,4/s, Ruheschwelle 0,04 rad/s, aus bei Reduce-Motion); Klick-vs-Drag-Schwelle 5 px,
  Marker-Klick startet keinen Drag, UI blockiert, Drag startet kein Level; Planeten mit
  `process_priority = -10`, Projektor `-5` für lagfreie Marker/Linie.
- **Auswahl & Wechsel:** Zustände `ACTIVATING, OVERVIEW, ZOOMING, ZOOMED, SWITCHING, RETURNING,
  DEACTIVATING, STARTING`. In der Systemansicht wechselt Klick auf Flanke/Eintrag/Pfeil/Rad den
  aktiven Körper (Wechselanimation 0,95 s mit Bogen, Strahlpuls, Energieaufbau); der aktive
  Körper zoomt per Klick/Aktionsknopf. Im Fokus wechseln Eintrag/Flanke/Pfeil/`←→` direkt mit
  Übergang; Mausrad zoomt dort weich (1,0–1,28), in der Übersicht wechselt es. `1/2/3` wählen
  den Körper, `Esc` schließt Karte → Übersicht → Menü.
- **Hoth-Marker & Karte:** sechs Marker mit Kontaktscheibe, Kern, Ringen, Puls, Lichtsteg;
  Zustände verfügbar/abgeschlossen/gesperrt, Hover-Tooltip, Rückseite blendet Marker, Linie und
  Karte aus (Alternativhinweis + „ZUR MISSION DREHEN“). Linie startet am Marker, läuft außerhalb
  der Planetenscheibe (Schiene + Bezier) zum Kartenanker, nie durch die Kugel. Karte (396×632)
  zeigt Levelnummer, Name, echtes Levelbild (640×360), Beschreibung (3 Zeilen), Schwierigkeit,
  Wege, Wellen, Gegner, Umgebung, Ziele, Abschluss/Bestwertung (Singular/Plural korrekt) und
  „MISSION STARTEN“ nur bei freigeschalteten Leveln.
- **Kampagnenintegration:** Kompatibilitäts-API (`get_hoth_button`, `get_planet`,
  `select_planet`, `select_mission`, `return_to_overview`, `back_to_planet_overview`,
  `abort_start`, `close_instant`, `complete_transition_now`, Signale `planet_selected`,
  `mission_selected`, `mission_started`, `map_selected`, `back_pressed`) erhalten; `Game`
  unverändert angebunden, Levelstart/Doppelstart-Schutz/Kampagnenrückkehr getestet.
- **Tests:** `tests/test_galaxy_selection.gd` komplett neu (17 Tests), `tests/test_campaign_screen.gd`
  angepasst (10 Tests). Fokussiert 27/27 grün. Vollständige Regression: **50 Suiten, 507/507
  Tests grün**, 617 s, Exit 0, 0 `SCRIPT ERROR`, 1 vorbestehende ObjectDB-Leakwarnung.
- **Fenster-QA 1920×1080:** `tools/qa/qa_campaign.gd` erweitert (Mausrad mit Press+Release,
  Linienprüfung ab Orbit-Schiene): **142 `QA_CHECK ok`, 0 Fehler, 26 Screenshots**
  (Aktivierung, Übersicht, Hoth Zoom, Planet 02/03 jeweils mit Systemansicht und Fokus,
  Wechsel 02→03 und Rückkehr, Rotation horizontal/vertikal, Hover, alle Marker, Karte + Linie,
  Rückseitenhinweis, gesperrt, abgeschlossen, Missionsstart, Rückkehr/Wiederöffnen mit
  Fortschritt). Alle Kontaktbögen gesichtet; behobene Befunde: überbelichteter Hoth, Strahl auf
  der Planetenfront, Raster-Risse (jetzt ausgeblendet + Relief pro Ecke), zu große Marker,
  überlappende Flanken, abgeschnittene Beschreibung, Hint-Umlaute, Wheel-Fokus im QA-Helfer.
- **Performance (QA-Lauf):** Übersicht 110 fps / Ø 9,09 ms (p95 9,36 ms, 223 Draw Calls,
  80 096 Primitive); Hoth-Fokus 110 fps / Ø 9,09 ms (p95 9,31 ms, 296 Draw Calls, 88 638
  Primitive); Karte + Linie 110 fps / Ø 9,09 ms (p95 9,38 ms, 383 Draw Calls, 94 235 Primitive).
- **Doku:** `docs/Holographic_Galaxy_Selection.md` vollständig neu geschrieben;
  `docs/architecture/PROJECT_MAP.md` und `docs/architecture/TASK_MAP.md` aktualisiert.
  Bekannte Einschränkung: visuell nur 1920×1080 geprüft; Hoth bleibt der einzige spielbare
  Planet, die Platzhalter besitzen keine Spielinhalte.

## 0h. Runde 27.12.2026 – Planetenrotation, holografischer Missionsweg, alle sechs Hoth-Level

- **Rotation:** `planet_rotation_controller.gd` akkumuliert die Nutzerdrehung als Quaternion im
  Kameraraum (`D_neu = Q(UP, dx)·Q(RIGHT, dy)·D_alt`, Weltbasis `V·D·V⁻¹·Basis`). Horizontal
  dreht immer um die Bild-Hochachse, vertikal um die Bild-Rechtsachse; kein Pitch-Anschlag,
  kein Rollen, kein Achsensprung. Trägheit: Faktor 0,36, max. 3,4 rad/s, Abklingen 3,4/s,
  Ruheschwelle 0,032 rad/s (max. ≈ 57°, typisch ≈ 18° Nachlauf), aus bei Reduce-Motion.
  Klick-vs-Drag 5 px; Drag ab Marker dreht und verwirft den Klick; erneuter Drag stoppt die
  Trägheit sofort; > 110 ms Ruhe vor dem Loslassen ergibt keinen Nachlauf; Fokus per kürzestem
  Quaternionenbogen. Gilt für alle drei Planeten.
- **Hoth-Marker & Holo-Weg:** sechs Marker auf 3 vorn / 3 hinten verteilt (`echo_base` −32°/20°,
  `whiteout_canyon` +16°/38°, `frozen_lake` +32°/−22°, `abandoned_iceworks` +146°/16°,
  `shattered_ridge` +176°/−16°, `glacier_fortress` −140°/12°; min. Abstand 43,6°). Neuer
  `planet_mission_route.gd` + `shaders/galaxy_route.gdshader`: fünf Slerp-Großkreisbögen
  (Echo Base → … → Glacier Fortress, kein Ringschluss), Reliefradius + 0,020, halbe Breite
  0,019, Kind der `Orientation`, Tiefentest/Alpha-Blending, laufende Energieimpulse,
  Zustandsfarben grün/orange/hellblau für abgeschlossen/aktiv/gesperrt. `route_crossings()`
  liefert 0 Kreuzungen.
- **Gegnerstrecken:** alle 14 Routen in `hoth_levels.gd` auf organische Kontrollpunkte
  umgestellt (Kurvenlänge ca. 32–48 m), je Route eigener Start-/Endtyp und Straßenstil,
  getrennte Ziele in Level 2–6. L6-Nordpass umläuft die Bau-Sperrfläche, L6-Südweg auf zehn
  Stützpunkte gestrafft (sechs unterschiedliche Layouts). Eisflächen-Zonen in L1/L5/L6 auf
  die neuen Wege gesetzt (alle ≤ 1,6 m zur Route). Wellen, Gegnerwerte, Economy und Schaden
  unverändert.
- **Start-/Zielportale:** `_tunnel_shell()` baut geschlossene Starttunnel mit dunkler
  Innenauskleidung, Außenmasse und Beleuchtung (Stile `rock`, `tech`, `fortress`, Öffnung
  `half + 0,42` = 2,56 m breit, AT-AT-tauglich); `_build_end_enclosure()` schließt Zielanlagen
  rückseitig. 14 individuelle Portalkombinationen (Canyonspalten, Eishöhlen, Hallen,
  Versorgungsschacht, Gebirgspässe, Festungstore, Echo Base, Uferstation, Generatorhallen).
- **Level-1-Höhle:** alte einseitige Quads ersetzt durch `CaveShellInner` (geschlossene
  Innenboxen), `CaveMountain` (17 Felsblöcke + 16 Schneekappen), `CaveLightStrips` und zwei
  `OmniLight3D`; Spawn im Tunnelmund. Acht 1920×1080-Ansichten (vorn, hinten, schräg oben,
  Flanken, oben, innen, innen zum Ausgang) gesichtet – kein Durchblick.
- **Kreise:** `AlertRing*` aus `route_visuals.gd` entfernt; neue straßenintegrierte
  `ThreatIndicators` mit gestrichelten `ThreatEdges` und `ThreatChevrons`, pulsierend je
  Bedrohungsstufe. API (`set_alert`, `is_alert_visible`, `get_alert_count`, `clear_alerts`)
  unverändert. Keine `AlertRing`-Knoten mehr in der Welt.
- **Tests:** fokussiert `test_galaxy_selection` (17), `test_campaign_screen` (10),
  `test_hoth_campaign` (12), `test_routes_system` (8), `test_hoth_world` (12),
  `test_dynamic_events` (9), `test_phase2_integration` (4), `test_campaign_architecture` (6),
  `test_game_data` (12) alle grün. Angepasst: 3-vorn/3-hinten- und Routenprüfungen,
  Info-Karte für `frozen_lake` statt des nun rückseitigen `glacier_fortress`, neue
  Eiszonen-Koordinaten in L1 (`(-0,5,-7,2)` und `(7,6;6,0)`), Testkoordinaten auf die neue
  L1-Route verlegt (`test_combat_system`, `test_game_scene`,
  `test_graphics_and_settings_overhaul`, `test_placement_preview`, `test_skill_trees`,
  `test_synergies`, `test_tower_models`; keine Änderung an Schaden, Reichweiten oder
  Synergieregeln). Fokussierte Suite: 110 Tests grün, danach `test_placement_preview` und
  `test_skill_trees` 18/18 grün. **Vollständige Regression (`tools/dev/full_test.ps1`): 50 Suiten,
  507/507 Tests bestanden, 0 Fehler, 525 s, Exit 0, 0 `SCRIPT ERROR`/Parse-Fehler, 1 vorbestehende
  ObjectDB-Leakwarnung beim Beenden (1 Instanz, wie in früheren Läufen).**
- **Fenster-QA 1920×1080:** Planetenauswahl (`qa_campaign.gd`): **180 Checks ok, 0 Fehler,
  35 Screenshots** (3 vorn/3 hinten, Halbdrehung, fünf Wegsegmente in Reihenfolge und mit
  Fortschrittsfarben, Drag ab Marker, Trägheit/Stillstand, Quaternionen-Fokus,
  Platzhalterrotation, Performance Übersicht 110 fps/229 Draw Calls/80 689 Primitive,
  Hoth-Fokus 110 fps/262 Draw Calls/85 390 Primitive). Alle sechs Level (`qa_levels.gd`):
  **465 Checks ok, 0 Fehler, 97 Screenshots** (Übersicht, jede Route Start/Rückseite/Ende,
  L1-Höhle acht Ansichten, Gegner/Bedrohung, Angriff, Welle 1, Boss, Sieg, Niederlage,
  Neustart; alle sechs Gegnertypen je Route, `Path3D`/`Curve3D`/`PathFollow3D`-Konsistenz,
  Öffnungsbreite, Wellenabschluss, AT-AT-Boss, Sieg/Niederlage/Neustart je Level).
- **Doku:** `docs/PLANET_ROTATION_AND_MISSION_ROUTES.md` neu; `Holographic_Galaxy_Selection.md`,
  `PHASE_2_GAMEPLAY_OVERHAUL.md`, `PROJECT_MAP.md`, `TASK_MAP.md`, `HOTH_PLANET_CAMPAIGN.md`
  aktualisiert. Bekannte Grenzen: nur 1920×1080 visuell geprüft; Weg ist eine offene Kette;
  Level-QA nutzt feste QA-Kameraposen und vorgespulten Spawn-Zeitplan; Low-Poly-Bergstil.

## 0e. Runde 26.12.2026 – Esc öffnet das Pausenmenü, GUI-Größe & neue Einstellungen

- **Esc im Spiel:** `Game._handle_escape()` öffnet ohne aktive Bauauswahl, Turmauswahl oder
  Hilfe jetzt das Pausenmenü (Weiter, Einstellungen, Hilfe & Anleitung, Neue Schlacht, Zum
  Hauptmenü, Spiel verlassen) statt direkt der Einstellungen. `P` öffnet die Einstellungen
  weiterhin direkt. HUD-Hilfetext, Handbuch und Tooltip-Kommentar angepasst.
- **GUI-Größe:** Der bestehende Regler `a11y.ui_scale` (80–140 %, 5-%-Schritte,
  `content_scale_factor`) liegt jetzt als „GUI-Größe (UI-Skalierung)“ im Reiter
  **Anzeige → Oberfläche**; Barrierefreiheit nennt den neuen Ort. Skaliert Menüs, HUD und
  Einstellungen live zur Vorschau, 3D-Welt und Auflösung bleiben unverändert.
- **Neue Einstellungen:** `gameplay.show_fps` (FPS-Anzeige als kompaktes Modul in der
  HUD-Statusleiste, 4×/s), `gameplay.situation_expanded` (Einsatzlage startet ausgeklappt),
  `camera.invert_zoom` (Zoomrichtung umkehren) sowie **4×** als Option für
  `gameplay.default_speed`. Alle mit Default, `sanitize`, Panel-Control, Anwendung,
  Speicherung und Tests.
- **Tests:** `tests/test_game_scene.gd`, `tests/test_game_settings.gd`,
  `tests/test_settings_panel.gd`, `tests/test_graphics_and_settings_overhaul.gd`,
  `tests/test_orbit_camera.gd` angepasst/erweitert. Fokussierte Läufe: 130/130 und 49/49 grün;
  vollständige Regression **487/487 grün** (49 Suiten, 546 s, Exit 0, 0 `SCRIPT ERROR`,
  1 vorbestehende ObjectDB-Leakwarnung).
  Fenster-QA 1920×1080 mit 6 Screenshots (Anzeige-, Gameplay-, Kamera-, Barrierefreiheit-Reiter,
  HUD mit/ohne FPS-Modul), alle gesichtet. Doku: `docs/UI_UX_OVERHAUL.md` §16,
  `docs/GRAPHICS_AND_SETTINGS.md`, `docs/architecture/CODE_GUIDELINES.md` §6. Kein Git-Commit.

## 0d. Runde 26.12.2026 – Komplette UI-Überarbeitung Runde 3 (Frostline / Echo Base Field Terminal)

- **Designsystem:** `scripts/ui/ui_style.gd` um Ember-/Eis-Tokens (`EMBER #f5d142`, `ICE`,
  `MOSS`, `PLATE_*`, `SIGNAL_INK`), `command_panel_box`, `tag_box`, `command_button_box`,
  `roster_card_box`, `nav_tab_box` erweitert; `glass_stylebox.gd` unterstützt optionale
  Scanlinien. Alle `holo_*`/`hud_*`/`backpack_*`/`unit_card_*`/`end_stat_*`-Boxen neu im
  Look „dunkle Platten, abgeschrägte Ecken, Frostlinien, Ember-Akzent“. Legacy-Tokens und
  Test-Verträge in `test_ui_style.gd` unverändert.
- **HUD kompaktiert (`scripts/ui/hud.gd`):** Docks 236 px, Außenrand 10 px, Einsatzlage
  224 px standardmäßig eingeklappt (umschaltbar, neue Getter `is_situation_expanded`,
  `set_situation_expanded`, `get_situation_toggle_button`), Rucksack 516×186 mit Karten
  118×122 (Porträt 24, Kosten 12, Beschreibung 10), Trupp-Dock kompakt mit Skill/Verkaufen
  nebeneinander, Hilfe 336 px, Boss-Leiste 420 px, Event-Banner 360 px (weicht bei aktiver
  Boss-Leiste darunter aus), End-Overlay 520 px, Vorbereitungsfenster 424 px. Blocker
  geschlossen 5 / Rucksack 6 / Prep 6 / Hilfe +1 ohne Überlappungen.
- **Menüs:** Hauptmenü mit linker Marke und rechter Kommando-Platte (328 px, Ember-Primär-
  button, Aktionszeilen mit Icons); Levelauswahl mit großer Planetenkarte 700×270 und
  2×3-Einsatzkarten 544×144 als Datenblätter samt `OpsGrid`-Hintergrund; Einstellungen
  920×752 mit gruppierter Tab-Leiste (01–08, 178 px) und kompakteren Zeilen; Pausenmenü
  380 px, Guide mit Ember-Sheet und neuen Abschnittsköpfen, Bestätigungsdialog 408 px.
  Alle Texte, Signale, Node-Namen, Getter und Button-IDs bleiben erhalten.
- **Tests/Doku:** `tests/test_hud.gd` und `tests/test_ui_ux_overhaul.gd` an die neuen
  kompakten Maße angepasst; `docs/UI_UX_OVERHAUL.md` §15 ergänzt. Fokussierter Lauf
  121/121 grün (11 Suiten inkl. Integration/Szene/Visual-Design); vollständige Regression
  **487/487 grün** (49 Suiten, 520 s, Exit 0, 0 `SCRIPT ERROR`, 1 vorbestehende
  ObjectDB-Leakwarnung). Fenster-QA 1920×1080 mit 25 Screenshots, alle gesichtet.
  Kein Git-Commit.

## 0c. Runde 26.12.2026 – Straßen- und Portalüberarbeitung (alle 6 Level)

- **14 eigene Straßenstile:** `scripts/core/route_style_data.gd` definiert je Route Palette,
  Breite, Randlinien (durchgezogen/gestrichelt/Warnstreifen), Markierungen (Striche, Winkel,
  Noppen, Reifenspuren, Warnmuster), Pfosten, Schneewälle und Eiskanten. Keine Route wiederholt
  einen Stil: `echo_ice`, `canyon_pack`, `plateau_ice`, `lake_ice`, `shore_snow`,
  `industrial_steel`, `service_grate`, `container_rust`, `ridge_snow`, `ridge_ice`, `ledge_rock`,
  `fortress_ice`, `glacier_ice`, `snow_basin`.
- **Asymmetrische Verläufe, getrennte Portale:** Alle 14 Routen in `hoth_levels.gd` neu gelegt
  (Längen 40,4–57,8 m). Jede Route hat eigenen Start und eigenes Ende an der Basis; in Level
  2–6 gibt es keinen gemeinsamen Merge-Punkt mehr. `RouteRoadBuilder` baut die Fahrbahn als
  Mesh und verlängert sie um 1,75 m (Start) bzw. 1,45 m (Ende) in das Portal hinein.
  `RouteTerminals` baut 14 Start- und 14 Endportale passend zum Levelthema (Canyontunnel,
  Steinbunker, Eisspalte, Nordwartung, Eisbogen, Messstation, Außenposten, Werktstore,
  Rohrtunnel, Verladedock, Containerportal, Rolltor, Passbogen, Pflorten, Schleusen,
  Gletscherhöhlen, Festungstore, Schneewall-Bunker). Level 1 nutzt weiterhin GlacierGate und
  HangarGate.
- **Geometriefix:** `HothGeometry.round_polyline` setzt den Bogenmittelpunkt mit
  `r / cos(θ/2)` statt `r / sin(θ/2)` an; flache Knicke erzeugen dadurch kompakte Kurven statt
  weiter Bögen. Sperrflächen und Ereigniszonen wurden auf die neuen Verläufe abgestimmt.
- **Tests:** `test_routes_system.gd` um `test_route_styles_terminals_and_non_overlapping_roads`
  erweitert (14 eindeutige Stile, Portale vorhanden/ausgerichtet, Fahrbahn bis ins Portal,
  getrennte Ziele, Mindestabstand der Straßen ≥ halbe Breiten + 0,40 m); `test_hoth_campaign.gd`
  prüft Stil/Start-/Endtyp je Route; `test_dynamic_events.gd` an die neue zweite Eiszone in
  Level 1 angepasst. `docs/HOTH_PLANET_CAMPAIGN.md`, `docs/LEVEL_BALANCE.md`,
  `PROJECT_MAP.md`, `TASK_MAP.md` aktualisiert.
- **Prüfungen:** Fokussierte Suiten `test_hoth_campaign` (12/12), `test_routes_system` (8/8),
  `test_hoth_world` (12/12) grün; Modultests 33 Suiten/296 Tests grün (Exit 0),
  Integrationstests 14 Suiten/127 Tests grün (Exit 0), vollständige Regression 49 Suiten/487 Tests
  grün (551 s, Exit 0, 0 `SCRIPT ERROR`, 1 vorbestehende ObjectDB-Leakwarnung).
  **Visuelle QA 1920×1080:** 40 Screenshots (Übersicht, Routen, je Route Start/Ende) mit
  `QA_DONE failures=0`, alle sechs Kontaktbögen angesehen; zusätzlich Kampagnen-QA erneut grün.
  Kein Git-Commit/Push.

## 0b. Runde 26.12.2026 – Hoth-Planetenkampagne: sechs Level

- **Level (alle vollständig spielbar):** Level 1 `echo_base` – Echo Base Perimeter (Leicht,
  1 Route, 268 Gegner, Originalwellen erhalten); Level 2 `whiteout_canyon` – Whiteout Canyon
  (Leicht bis mittel, 2 Routen, 305); Level 3 `frozen_lake` – Frozen Lake Crossing (Mittel,
  2 Routen, 325); Level 4 `abandoned_iceworks` – Abandoned Iceworks (Mittel bis schwer,
  3 Routen, 345); Level 5 `shattered_ridge` – Shattered Ridge (Schwer, 3 Routen, 365);
  Level 6 `glacier_fortress` – Glacier Fortress (Sehr schwer, 3 Routen, 385). Jedes Level hat
  eigene Karte (Thema/Relief), Routen, Bau-Sperrflächen, zehn Wellen mit AT-AT-Boss in Welle 10,
  Bossmultiplikatoren, Ereignisse, Missionsziele, Startcredits/Basisleben und Vorschau.
- **Architektur:** `scripts/core/hoth_levels.gd` ist die einzige Level-Datenquelle;
  `CampaignData.LEVELS` wird dynamisch gebaut. `RouteData.apply_level(id)`/`reset()` schaltet
  Routensätze um; `HothWorld.apply_level` lädt Pfade, Basissperre und Theme;
  `scripts/world/level_themes.gd` erzeugt sechs prozedurale Level-Themen (Außenposten, Canyon,
  See mit Rissen/Stationen, Industrie, Gebirgsgrat, Gletscherfestung). `HothTerrain` variiert
  Relief über `relief`/`terrain_seed` und hält südlich einen Kamera-Korridor frei. Keine neuen
  Planeten, Einheiten, Gegnertypen oder Upgrade-Systeme; vier Einheiten und sechs Gegnertypen
  bleiben global.
- **Kampagne:** `CampaignProgress` (`SAVE_VERSION = 3`) speichert Freischaltung, Abschluss,
  Bestwertung, Medaillen und erfüllte Ziele je Level; Level 2–6 werden nacheinander
  freigeschaltet, alte Stände werden migriert (`hoth/echo_base` bleibt erhalten).
  `CampaignScreen` zeigt sechs unterschiedliche Hoth-Karten mit Sperrstatus/Fortschritt.
- **Fixierungen:** `DynamicEventManager` füllt `_allowed` mit allen IDs (Standalone-Zufall),
  `configure_level` setzt routenbezogene Verstärkungstexte; HUD baut Routen-Zeilen bei
  Levelwechsel neu auf; See-Eisrisse starten SurfaceTool korrekt; südliche Theme-Objekte in
  Level 4–6/Canyon verkürzt, damit die Standardkamera frei bleibt.
- **Doku:** `docs/HOTH_PLANET_CAMPAIGN.md` (alle Level, Routen, Bauflächen, Wellen, Bosse,
  Ereignisse, Ziele, Belohnungen), `docs/LEVEL_BALANCE.md` (Kurve, Gegnerzahlen,
  Routenverteilung, Bosswerte, Wirtschaft, Ziele, Testergebnisse); `PROJECT_MAP.md` und
  `TASK_MAP.md` ergänzt.
- **Tests:** `tests/test_hoth_campaign.gd` neu (12 Tests); `tests/test_routes_system.gd`
  überarbeitet (7 Tests); bestehende Suiten an sechs Level/Einzelroute in Level 1 angepasst;
  `tests/test_profiles.json` erweitert. Abschlussläufe: Modultests 33 Suiten/295 Tests grün
  (Exit 0), Integrationstests 14 Suiten/126 Tests grün (Exit 0), vollständige Regression
  49 Suiten/486 Tests grün (531 s, Exit 0, 0 `SCRIPT ERROR`, 1 vorbestehende ObjectDB-Leakwarnung).
- **Visuelle QA 1920×1080:** `tools/qa/qa_campaign.gd` (Szenario `campaign`), 38 Screenshots,
  `failures=0`, Exit 0; Kampagnenmenü gesperrt/freigeschaltet sowie je Level Gesamtansicht,
  Routen, Umgebung, Kampf, Boss, Ziele/Vorbereitung; alle Kontaktbögen angesehen und
  Darstellungsfehler behoben (Kamera-Korridor, Süd-Deko, Kampf-/Boss-Staging).
- **Grenze:** Keine automatisierten vollständigen 10-Wellen-Durchläufe mit jeder möglichen
  Aufstellung/Skill-Tree-Kombination; Balance über Datenkurven, Bedrohungswert und Tests
  abgesichert. Kein Git-Commit/Push.

## 0a. Runde 26.12.2026 – Architektur, Entwicklungsworkflow, Laufzeitoptimierung

- **Audit:** `docs/architecture/ARCHITECTURE_AUDIT.md` (große Dateien, Kopplung, Testsystem,
  Messwerte). Sicherung vor der Runde: `%TEMP%\eb_backup_pre_architecture_20261226`.
- **Modularisierung (gezielt):** `scripts/game/wave_briefing.gd` (`WaveBriefing`) aus `Game`
  ausgelagert; `Game`-Methoden bleiben als Weiterleitungen erhalten. Komplettschnitt von
  `Game`/`HUD` bewusst nicht (Tests hängen an privaten Feldern); Kandidaten dokumentiert.
- **Testsystem:** `tests/test_runner.gd` mit `EB_TEST_SUITES`, `EB_TEST_FILTER`,
  `EB_TEST_LIST`, Laufzeiten und `EB_TEST_REPORT`; `tests/test_profiles.json` (16 Module,
  Dateiregeln, Integrations-/Always-Gruppen, `ALL`-Fälle). Neue Suite `test_workflow_tools.gd`
  (8 Tests: WaveBriefing, LOD-Schnittstelle, Lebensbalken, Profile, Werkzeuge, Runner-Auswahl).
- **Werkzeuge:** `tools/dev/` (`changed_files`, `select_tests`, `quick_check`, `module_test`,
  `full_test`, `project_report`, `common`), `tools/qa/` (`qa_base.gd`, `qa_smoke.gd`,
  `run_qa.ps1`), `tools/performance/` (`bench_runtime.gd`, `run_bench.ps1`).
- **Doku:** `PROJECT_MAP.md` (Auto-Block via `project_report.ps1 -Update`), `TASK_MAP.md`,
  `DEPENDENCY_MAP.md`, `CODE_GUIDELINES.md`, `AI_WORKFLOW.md`, `TEST_WORKFLOW.md`,
  `AGENTS.md` kompakt (179 → ca. 60 Zeilen), Detailregeln nach `CODE_GUIDELINES.md`.
- **Laufzeit (1920×1080, VSync aus, 4 s + 2 s Warmlauf):** `enemies300` 7,4 → 27,6–29,6 FPS
  (135,1 → 33,8–36,3 ms, Draw Calls 18.024 → 7.224); `enemies100` 96,8 → 103,5–107,3 FPS;
  `combat` 89,5 → 99,9–102,5 FPS; `wave8` unverändert im Present-Limit (~110 FPS).
  Ursache: Shadow-Pass-Draw-Calls; Lösung: Gegner-Visual-LOD (außerhalb Kamerakegel aus,
  ab 20 m ohne Schatten und 30-Hz-Animation, Headless aus), Lebensbalken-Frühausstieg,
  Supportlogik 10 Hz, Audio-Schleifen nur über aktive Loops. Details
  `docs/PERFORMANCE_AUDIT.md` §9.
- **Verifikation:** Modultests (12 Suiten, 112/112, 77 s), Fenster-QA 1920×1080
  (`tools/qa/run_qa.ps1`, 4 Screenshots geprüft), vollständige Regression
  (48 Suiten, 473/473, Exit 0, 347 s, keine `SCRIPT ERROR`), Importcheck. Hinweis: Der
  Headless-Lauf meldet beim Beenden eine bestehende ObjectDB-Warnung (1 Instanz); die
  betroffenen Suiten (`test_enemy`, `test_combat_system`, `test_game_scene`,
  `test_workflow_tools`) sind leckfrei, `test_audio_system` allein meldet 6 AudioStreamWAV
  (vorbestehend, Testlauf). Keine Spielwerte, Wellen, Einheiten, Gegner, Skill Trees,
  Fähigkeiten oder Synergien geändert.

## 0. Runde 26.12.2026 – Phase 2: Routen, Ereignisse, Vorbereitung, Missionsziele

- **Drei Angriffsrouten:** `main` (Hauptweg, bisherige Straße), `north` (Nordrinne,
  kurvig, Späher) und `south` (Südschneise, Außenbogen, gemischte Gruppen) mit
  gemeinsamem Endabschnitt vor dem Hangartor; alle mit bestehender PathFollow3D-
  Architektur, direktes Kind der Route im `NodePool`, `deactivate()` verhindert falsche
  Pfadreferenzen. Daten in `scripts/core/route_data.gd`; Wellen-Spawn-Gruppen in
  `GameData.WAVES` mit `route`/`routes` (deterministisch reihum). Zahlen/Typen/Zeiten
  der 10 Originalwellen unverändert (268 Gegner): Verteilung Hauptweg 131 · Nordrinne
  60 · Südschneise 65 (Tabelle in `docs/PHASE_2_GAMEPLAY_OVERHAUL.md` §1.2).
  Wellen 2–9 greifen über mehrere Wege an; Techniker/AT-ST/AT-AT bleiben am Hauptweg.
- **Dynamische Ereignisse:** `scripts/core/dynamic_event_manager.gd` (datengetrieben,
  Phasen `idle → warning → active → idle`, Seed 20261226, Versuche alle 14–24 s +
  12 s Mindestabstand, max. 1 aktiv, max. 2 je Ereignis, keine Events in Welle 10/
  bei Boss/anwesendem Boss, Boss-Sperre 8 s, Vorwarnung pausiert außerhalb von Wellen).
  Vier Ereignisse: `blizzard` (4 s Warnung, 18 s, Reichweite −20 %), `supply_drop`
  (3/6 s, +75 Credits bei 45 %), `ice_instability` (3,5/10 s, 3 feste Zonen reihum,
  −35 % Tempo, 4-Hz-Tick), `enemy_reinforcement` (5 s Warnung, 5 Sturmtruppler +
  2 Späher über die Nordrinne via `queue_reinforcements`, max. 2 ×). Visuals in
  `scripts/world/event_visuals.gd`, Banner/Einsatzlage-Toasts im HUD.
- **Vorbereitungsfenster:** nach Wellen 1–9, Standard 10 s (Option `gameplay.prep_time`
  5/10/15/20 s), vor Welle 1 weiter 2,5 s Autostart; Fenster oben mittig (436 px,
  y = 74) mit Zusammenfassung (Bonus, Leben, besiegte Gegner), Vorschau der nächsten
  Welle (Gegner, Routen farbig, Besonderheiten, Boss/Elite) und Startknopf; manueller
  Start (Knopf/Leertaste) bricht Countdown ab, Autostart jederzeit umschaltbar, Pause/
  Tempo korrekt, keine Doppelstarts; Platzieren/Verkaufen/Skill Tree/Synergien während
  der Vorbereitung nutzbar. Kein neues Kauf-Upgrade-System.
- **Optionale Missionsziele:** `scripts/core/mission_objectives.gd` mit 7 ereignis-
  basierten Zielen (`base_defender`, `efficient_defense`, `tactical_specialist` +60,
  `heavy_threat` +50, `elite_hunter`, `synergy_expert` +50, `unit_master` +40 Credits;
  je eine Medaille), Wertung S ≥ 6 / A 5 / B 3–4 / C; nie Siegbedingung, keine
  Skillpunkte aus Zielen. Anzeige in der Einsatzlage (✓/○/✗, Fortschritt, „x / 7“)
  und im End-Overlay (Chips „Ziele“, „Wertung“, „Medaillen“ + Zielraster).
  `CampaignProgress` speichert je Level zusätzlich `objectives`, `medals`, `rating`,
  `rating_score` (Bestwerte, alte Spielstände kompatibel).
- **HUD:** Einsatzlage-Panel links (x = 12, y = 76, 318 px: Primärziel, Ziele,
  Routenbelastung mit Farben/Bedrohungsstufen, Ereigniszeile), Routenvorschau in der
  Wellensteuerung, Vorbereitungsfenster, Event-Banner (y = 84), dunkles Phasen-Badge
  mit automatischer Schriftanpassung, Toast unter dem Prep-Panel (y = 470), farbige
  Routenmarkierungen + Alarmringe. Bei der 1920×1080-QA gefunden und behoben:
  Phasen-Badge zu kontrastarm/überlaufend, Toast überlappte die Boss-Vorschau,
  Einsatzlage zeigte veraltete Ereignis-Restzeit.
- **Tests:** 5 neue Suiten mit 29 Tests (`test_routes_system.gd` 6,
  `test_dynamic_events.gd` 9, `test_mission_objectives.gd` 4, `test_prep_window.gd` 6,
  `test_phase2_integration.gd` 4); bestehende Erwartungen an Prep 10 s, Zielprämien
  (+50/+40), Blockerzahl 5 und Pool-Helfer über alle Routen angepasst, nichts gelöscht.
  Vollständiger Lauf: **47 Suiten, 465/465 Tests bestanden**, Exit 0, 0 `SCRIPT ERROR`.
- **Performance (Headless-Logik, 26.12.2026):** Event-Manager 1,06 µs/Schritt
  (900 s = 9,51 ms), `_update_dynamic_events` 16 µs (Leerlauf, 40 Gegner) / 43 µs
  (Sturm, 4 Türme) / 48 µs (Eisfläche, 40 Gegner), Routenverteilung aller 10 Wellen
  0,31 ms (nur bei Anzeigeaufbau), Einsatzlage-Vollrefresh 0,87 ms (ereignisgesteuert).
- **Fenster-QA 1920×1080:** 11 Screenshots in
  `docs/screenshots/phase2_gameplay_1920x1080/` (Gesamtkarte, Gegner auf Routen,
  Prep W2/Bossvorschau, Sturm, Versorgungsschiff, Eisfeld, Verstärkungswarnung,
  Verstärkung Nordrinne, Zielfortschritt, Abschluss 7/7 Wertung S); Fenster exakt
  1920×1080, alle Aufnahmen gesichtet, 0 Laufzeitfehler im QA-Treiber.
- **Dokumentation:** `docs/PHASE_2_GAMEPLAY_OVERHAUL.md` neu; `AGENTS.md` §1.4,
  `docs/UI_UX_OVERHAUL.md` §14, `docs/GRAPHICS_AND_SETTINGS.md` (`prep_time`),
  `docs/PERFORMANCE_AUDIT.md` §8 fortgeschrieben.
- **Einschränkungen:** kein Spielstand für laufende Schlachten; Bestwerte nur im
  End-Overlay sichtbar; Eiszonen fest (3, reihum), Verstärkung nur Nordrinne;
  Routen-Geschwindigkeitsfaktoren alle 1,0; keine neue GPU-Frame-Messung.

## 0.1 Runde 26.12.2026 – Phase 1 und Skill-Tree-Überarbeitung

- **Radiale Skill Trees wiederhergestellt:** Die bevorzugte „Konstellation“ (zentraler
  START-Kern mit Porträt, drei sternförmig nach außen laufende Zweige je Einheit,
  Verbindungslinien mit Pfeilspitzen, Gabelungen, Holo-Knoten, Detailkarte
  „KONSTELLATION“, XP-Leiste) stammt aus dem Branch `origin/qualitaetsrunde-2026-12-25`
  (Commit `9061a3b`); nur die Skill-Tree-Komponenten wurden übernommen, der
  zwischenzeitliche 8-Knoten-Tree (`scripts/core/skill_tree_data.gd`) ist gelöscht.
  4 Einheiten × 3 Zweige × 10 Knoten = 120 Fähigkeiten, 36 Meister, Pfadkosten
  `[1, 1, 2, 3, 2]`, zwei Gabelungen je Zweig.
- **Altes Kauf-Upgrade-System vollständig entfernt:** kein Upgrade-Knopf, kein
  `upgrade_pressed`, kein `_on_upgrade_pressed`, keine Einstellungs-Aktion `upgrade`
  (15 statt 16 Aktionen), keine `MAX_LEVEL`/`UPGRADE_*`-Stufen in `GameData`, kein
  `Tower.upgrade()`/`get_upgrade_info()`/`set_skill_modifiers()`. Credits kaufen nur noch
  Einheiten und bezahlen das Zurücksetzen (40 Credits). Details:
  `docs/UPGRADE_SYSTEM_CLEANUP.md`.
- **Phase-1-Funktionen erhalten und angebunden:** aktive Spezialfähigkeiten
  (Ahsoka Doppelklingenwirbel, Anakin Machtstoß, 501st Präzisionssalve, 212th Ionen-EMP)
  und vier Synergien (Jedi-Kampfverbund, Klontruppen-Koordination, Unterstützungsverbund,
  Kontrollierter Angriff) bleiben mit Grundwerten; fünf neue Mod-Schlüssel
  (`ability_power_pct`, `ability_radius_pct`, `ability_cooldown_pct`, `ability_shots`,
  `synergy_pct`) wirken über 23 Knoten und `SkillTrees.CAPS`. Gegner: Sturmtruppler,
  Späher, Schildträger, Techniker, AT-ST, AT-AT (vier Bossphasen); `KILL_XP` um Späher 5,
  Schildträger 12, Techniker 10 ergänzt; zehn Originalwellen unverändert.
- **Individueller Fortschritt:** Jede platzierte Einheit hat eigene `uid`, XP, Level
  (1–10), Skillpunkte (max. 9) und Knoten; Verkauf erstattet 60 %, Fortschritt stirbt
  mit der Einheit (kein Übertrag). Kein Speichersystem für laufende Schlachten
  (`CampaignProgress` speichert nur Levelabschlüsse).
- **Zentrale Wertberechnung:** `Tower._recompute_stats()` = Basis (`GameData.tower_stats(type, 1)`)
  + Skill-Mods + Aura + Synergie; kein doppelter Modifikator. Schaden läuft zentral über
  `Game._apply_damage()`; `Enemy.take_damage()` liefert den tatsächlichen LP-Verlust
  (XP 0,10 je LP, kein Überkill), Kill-XP einmalig über `Game._credit_kill()`.
- **HUD/Trupp-Panel:** Level-Zeile „★ Basisausführung · nur Skill Tree“, Fortschritt
  „Level X/10 · a / b XP · N Skillpunkt(e) · Spezialisierung: …“, Fähigkeit, Synergien,
  Knopf „SKILL TREE · N“, „Verkaufen (+N)“ – kein Upgrade-Element. Jedi-Kartenbeschreibungen
  auf drei Zeilen gekürzt.
- **Tests:** 44 Suiten, **436 Tests, 436 bestanden, 0 fehlgeschlagen** (Headless, Exit 0,
  0 `SCRIPT ERROR`). Neu: `tests/test_skill_tree_integration.gd` (10 Regressionstests),
  `tests/test_skill_master.gd` (5), `tests/test_skill_trees.gd` (14, ersetzt); alle
  Legacy-Tests auf die Skill-Tree-API migriert, keiner gelöscht. Phase-1-Suiten
  (`test_abilities` 8, `test_boss_phases` 6, `test_enemy_factions` 7, `test_new_enemies` 10,
  `test_synergies` 10) sind im Lauf enthalten und grün.
- **Fenster-QA 1920×1080:** 11 Screenshots in `docs/screenshots/skilltree_overhaul_1920x1080/`
  (alle vier Skill Trees, Start, Tooltip, Freischalt-Burst, Reset-Bestätigung, Reset-Ergebnis,
  HUD-Schlacht, ausgewählte Einheit); QA-Treiber 0 Fehler, Fenster exakt 1920×1080.
  Dabei gefunden und behoben: Datenblatt-Überlauf bei 11 von 120 Knoten → automatische
  Tooltip-Dichte im Panel (Nachmessung aller 120 Knoten: 0 Überläufe). Performance im
  selben Lauf (VSync aus): Schlacht 9,23 ms/Frame (108,3 fps), Skill Tree offen
  10,99 ms/Frame (91,0 fps).
- **Dokumentation:** `docs/UNIT_SKILL_TREES.md` und `docs/UPGRADE_SYSTEM_CLEANUP.md` neu,
  `AGENTS.md` um die dauerhaften Upgrade-/Skill-Tree-Regeln (§1.3) ergänzt.
- **Einschränkungen:** kein Spielstand für laufende Schlachten; `event_tower_upgrade`
  bleibt als registrierte, nie ausgelöste Audio-Definition bestehen (Test „alle 127
  Audiodateien registriert“); exklusive Abzweige werden ausgeblendet (durch Tests
  festgelegt); alte multiplikative Ausbaustufen nicht 1:1 übernommen (additive Mods mit Caps).

## 1. Aktueller Projektzustand

| Bereich | Stand |
|---|---|
| Engine / Technik | Godot 4.8 Stable, GDScript, Forward+, D3D12; `window/stretch`: `canvas_items` / `expand`, Basis 1280×720 |
| Spielmodus | Einzelspieler-Tower-Defense, 4 Einheiten mit individuellen Skill Trees (keine Stufen außerhalb des Skill Trees), 6 Gegnertypen (Sturmtruppler, Späher, Schildträger, Techniker, AT-ST, AT-AT mit vier Bossphasen), 4 aktive Spezialfähigkeiten, 4 Synergien, 10 Originalwellen, nur Hoth/Echo Base |
| Skill Trees | 4 Bäume × 3 Zweige × 10 Knoten = 120 Fähigkeiten, 36 Meister, 2 Gabelungen je Zweig; Level 1–10, max. 9 Punkte, XP-Schwellen `[0, 60, 150, 280, 450, 660, 900, 1180, 1500, 1900]`; Reset 40 Credits; individueller Fortschritt je Einheit (`uid`); einziges Upgrade-System (`docs/UNIT_SKILL_TREES.md`) |
| Upgrade-System | Kaufbares Credit-Upgrade-System vollständig entfernt (kein Upgrade-Knopf/-Callback/-Aktion/-Stufe); Credits nur für Platzierung und Reset 40 Credits; Verkauf 60 % (`docs/UPGRADE_SYSTEM_CLEANUP.md`) |
| Phase-2-Routen | 3 Routen (`main`/`north`/`south`, `scripts/core/route_data.gd`), gemeinsamer Endabschnitt, PathFollow3D + Pool je Route; 268 Gegner unverändert, Verteilung 131 / 60 / 65; Routenmarkierungen + Alarmringe, Routenvorschau in HUD und Prep-Fenster (`docs/PHASE_2_GAMEPLAY_OVERHAUL.md` §1) |
| Phase-2-Ereignisse | `DynamicEventManager` mit 4 Ereignissen (`blizzard`, `supply_drop`, `ice_instability`, `enemy_reinforcement`), Vorwarnungen, max. 1 aktiv, max. 2 je Ereignis, keine Events in Welle 10/Boss, Seed 20261226 (`docs/PHASE_2_GAMEPLAY_OVERHAUL.md` §2) |
| Phase-2-Vorbereitung | Prep-Fenster nach Wellen 1–9, Standard 10 s (Option `prep_time` 5/10/15/20 s), Autostart + manueller Start, Vorschau nächster Welle inkl. Routen/Boss (Phasen 2, `docs/PHASE_2_GAMEPLAY_OVERHAUL.md` §3) |
| Phase-2-Missionsziele | 7 optionale, ereignisbasierte Ziele (`MissionObjectives`), 200 Credits + 7 Medaillen max., Wertung S/A/B/C, Speicherung in `CampaignProgress` (Bestwerte, alte Spielstände kompatibel) (`docs/PHASE_2_GAMEPLAY_OVERHAUL.md` §4) |
| Speichersystem (Phase 2) | Drei unabhängige Slots unter `user://saves/` (`SaveManager`, `save_version = 1`), versioniert/validiert, atomares Schreiben mit Back-up, Korruptionsbehandlung und Wiederherstellung; `CampaignProgress` bleibt Fortschrittslogik (Medaillenstufe, Bestzeit, Erfolge/Fehler, `mission_records`); sichere Checkpoints zwischen Wellen inkl. Einheiten mit individuellem Fortschritt, Autosave, manuelles Speichern mit Vormerken, Fortsetzen, Legacy-Migration mit Sicherung (`docs/CAMPAIGN_SAVE_SYSTEM.md`) |
| Fenster-QA Speichersystem | `docs/screenshots/campaign_save_1920x1080/` – 18 PNG, 1920×1080, Szenario `save` (`tools/qa/qa_save.gd`): 82 Checks ok, 0 Fehler; alle Aufnahmen gesichtet; 6 Mängel im UI-/QA-Ablauf gefunden und behoben (`docs/CAMPAIGN_SAVE_SYSTEM.md` §13.2) |
| Tests | **53 Suiten, 541 Tests, alle grün** (headless, Exit 0, 0 `SCRIPT ERROR`, 822 s, Lauf vom 28.12.2026, 1 vorbestehende ObjectDB-Leakwarnung); vorher 53 / 539 (Phase 3), 52 / 531 (Speichersystem), 51 / 522 (Low-Poly-Runde) |
| Hauptquartier / Venator-Brücke (Phase 4) | Hauptmenü mit eigener 3D-Kulisse (`VenatorWindow`), Design-System `RepublicDesign`, Venator-Kommandobrücke (`HQHangar`/`HQShip` umgebaut, API erhalten): Strategietisch → bestehende `GalaxySelection`, Missionsbriefing, Einheitenstation, Venator-Konsole, 8 Crew-Figuren mit Idle, 10 Lichter, 3 MultiMeshes, 0,45-s-Übergang; Details `docs/VENATOR_BRIDGE_AND_DESIGN_SYSTEM.md` |
| Fenster-QA Phase 4 | `docs/screenshots/main_menu_1920x1080/` (7 PNG, Szenario `menu`: 21 Checks, 0 Fehler) und `docs/screenshots/venator_bridge_1920x1080/` (14 PNG, Szenario `hq`: 123 Checks, 0 Fehler); `save` 92 Checks / 21 Shots, `campaign` 214 Checks / 37 Shots, alle 0 Fehler; alle Aufnahmen gesichtet |
| Fenster-QA Phase 2 | `docs/screenshots/phase2_gameplay_1920x1080/` – 11 PNG, 1920×1080, echte Spiel-APIs im Fenster, alle Aufnahmen gesichtet, 0 Laufzeitfehler im QA-Treiber; 3 HUD-Mängel gefunden und behoben (`docs/PHASE_2_GAMEPLAY_OVERHAUL.md` §9) |
| Fenster-QA Skill Trees | `docs/screenshots/skilltree_overhaul_1920x1080/` – 11 PNG, 1920×1080; echter Fensterlauf (1920×1080 auf 2560×1440-Bildschirm), echte UI-Pfade, 0 Fehler; Performance: 9,23 ms/Frame Schlacht (108,3 fps), 10,99 ms/Frame Skill Tree (91,0 fps), VSync aus |
| Smoke-Test | `scenes/main.tscn`, 150 Frames headless, Exit 0, 0 Fehlerzeilen im Log; bei hartem `--quit-after` ggf. ObjectDB-Warnung (6 Audio-Playbacks), siehe `docs/AUDIO_SYSTEM.md` §11 |
| Ingame-UI | Neues HUD ohne Einstellungsrad (Einstellungen über Pausenmenü, P oder Esc), interaktiver Einsatzrucksack (Hover öffnet, Klick heftet an, 190 ms Schließverzögerung, 4 Karten 132×156, Status-Pille, „Abbrechen“/„Schließen“, Hinweiszeile), strukturiertes Trupp-Panel (Aktionsknöpfe nur bei Auswahl), neue Boss-Leiste, neues Pausenmenü inkl. „Spiel verlassen“, Sieg-/Niederlage-Overlay mit Statistiken; Designsystem mit 24 Vektor-Icons und 4 Vektorporträts (`docs/UI_UX_OVERHAUL.md` §6/§13) |
| Fenster-QA UI | `docs/screenshots/ui_ux_overhaul_2560x1440/` – 26 PNG, 2560×1440; echter Fensterlauf mit skriptgesteuerter Maus (Warp + Viewport-Ereignisse), 0 Fehler, 49,9 s (Details `docs/UI_UX_OVERHAUL.md` §10) |
| Fenster-QA | `docs/screenshots/settings_overhaul_2560x1440/` – 19 PNG, 2560×1440 (Hauptmenü, Kampagne, alle 8 Einstellungs-Tabs, Anzeige-Bestätigung, Vollbild, Gameplay Hoch/Niedrig/Ultra, pausierte Einstellungen, Hilfe) |
| Fenster-QA Sound | `docs/screenshots/audio_overhaul_2560x1440/` – 7 PNG, 2560×1440 (Menü, Sound-Tab, ruhiger Start, Kampf, Boss, Sieg, Niederlage) + Master-Audio-Mitschnitt (9 Segmente, 37,0 s) im echten Fensterlauf mit WASAPI |
| Soundsystem | 127 eigene WAVs, 9 Busse, 76 registrierte Klang-Einträge (inkl. Ereignisse für neue Gegner, Bossphasen, Fähigkeiten und Synergien), Pools, Ducking, 8 Regler + 3 Schalter + Testton (Basis: Sound-Overhaul 24.12., `docs/AUDIO_SYSTEM.md`) |
| Sicherungspunkte | `$TEMP/eb_backup_phase2/` (alte `campaign_progress.json` und `settings.cfg` vor der Speichersystem-Migration), `$TEMP/eb_backup_pre_skilltree_cleanup/`, `$TEMP/eb_backup_pre_ui_overhaul/`, `$TEMP/eb_backup_pre_perf/`; liegen außerhalb des Projekts in `%TEMP%` und können jederzeit gelöscht werden |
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

- **Phase 3 (28.12.2026, 3D-Hauptquartier):** neue Suite `tests/test_headquarters.gd`
  **8/8 grün** (~28 s); angepasste Flow-Suiten `test_campaign_screen.gd` (10/10),
  `test_galaxy_selection.gd` (19/19), `test_save_system.gd` (9/9), `test_game_scene.gd`
  (26/26), `test_phase4_4_qa.gd` (9/9), `test_audio_system.gd` (17/17),
  `test_hoth_campaign.gd` (12/12), `test_workflow_tools.gd` (8/8). Vollständige Regression:
  53 Suiten, **539 Tests, 539 bestanden, 0 fehlgeschlagen** (Headless, Exit 0, 0 `SCRIPT ERROR`,
  1 vorbestehende ObjectDB-Leakwarnung wie in der Baseline, 804 s). Fenster-QA 1920×1080: `hq` 123 Checks/14 Screenshots,
  `save` 92 Checks/21 Screenshots, `campaign` 214 Checks/37 Screenshots, jeweils 0 Fehler;
  Details `docs/HEADQUARTERS.md` §10.
- **Vollständiger Lauf 26.12.2026 (Skill-Tree-Überarbeitung + Phase 1):** 44 Suiten,
  **436 Tests, 436 bestanden, 0 fehlgeschlagen** (Headless, Exit 0, keine `SCRIPT ERROR`).
  - Neu: `tests/test_skill_tree_integration.gd` (10 Tests: Alt-System entfernt inkl.
    statischem Code-Scan, `CampaignProgress` ohne Skill-Daten, drei unabhängige Ahsokas +
    Verkauf/Neubau ohne Übertrag, Stats nur aus Basis + Skill-Mods, XP einmalig ohne
    Überkill, Wirbel-/Machtstoß-/Salven-/EMP-Mods im Kampf, `synergy_pct` auf
    „Kontrollierter Angriff“ inkl. Reset); `tests/test_skill_master.gd` (5);
    `tests/test_skill_trees.gd` (14, ersetzt die vorherige Fassung).
  - Migriert (nicht gelöscht): `test_audio_system.gd`, `test_combat_system.gd`,
    `test_game_data.gd`, `test_game_scene.gd`, `test_game_settings.gd`,
    `test_graphics_and_settings_overhaul.gd`, `test_hud.gd`, `test_phase4_4_qa.gd`,
    `test_settings_panel.gd`, `test_tower_models.gd`, `test_ui_overhaul.gd`,
    `test_ui_ux_overhaul.gd`, `test_visual_design.gd`.
  - Phase-1-Suiten im selben Lauf grün: `test_abilities.gd` (8), `test_boss_phases.gd` (6),
    `test_enemy_factions.gd` (7), `test_new_enemies.gd` (10), `test_synergies.gd` (10).
- **Fenster-QA 1920×1080 (Skill Trees):** 11 Screenshots, 0 Fehler im QA-Treiber; Sichtprüfung
  aller Aufnahmen; gefundener Tooltip-Überlauf behoben (automatische Dichte, Nachmessung
  aller 120 Knoten). Details: `docs/UNIT_SKILL_TREES.md` §7.2.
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

- **Hauptquartier (Phase 3, 28.12.2026):** feste Kamera ohne freie Bewegung; HQ speichert
  nichts (Auswahlzustände gehen beim Schließen verloren); Einheiten- und Schiffsstation
  sind rein informativ ohne Upgrades/Progression; HQ-Atmosphäre nutzt drei neue
  Ambience-Layer auf vorhandenen WAV-Dateien und bestehende UI-Sounds (kein neues
  Hologramm-/Konsolensound-Asset, kein menschliches Anhören); visuelle QA nur 1920×1080;
  Performance-Messung nur aus dem QA-Lauf mit VSync aus. Details `docs/HEADQUARTERS.md` §11.
- **Speichersystem (Phase 2, 28.12.2026):** Kein Speichern mitten in einer Welle –
  laufende Gegner, Projektile und Effekte werden nicht serialisiert; manuelles Speichern
  während einer Welle merkt nur für das Wellenende vor (Sitzungszustand, nicht dauerhaft).
  Checkpoints nur zwischen Wellen 1–9; „Fortsetzen“ lädt nur den zuletzt verwendeten Slot
  (andere Slots über „Kampagne laden“). Aus der Legacy-Datei übernommene Level haben keine
  Medaillenstufe/Bestzeit. Spielzeit zählt nur aktive Schlachtzeit. Schreibfehler nur mit
  schreibgeschütztem Ziel getestet; lokale JSON-Dateien ohne Verschlüsselung, Cloud oder
  Export. Fenster-QA mit skriptgesteuerten UI-Pfaden, keine physische Maus/Tastatur. Details
  `docs/CAMPAIGN_SAVE_SYSTEM.md` §14.
- **Skill-Tree-Runde (26.12.2026, durch Phase 2 ergänzt):** Einheitenfortschritt (Level, XP,
  Skillpunkte, Knoten) wird seit Phase 2 in sicheren Wellen-Checkpoints gespeichert; ohne
  Checkpoint (Neustart einer Schlacht) beginnen Einheiten weiterhin auf Level 1. Kein
  globales Charakterlevel, keine Übertragung beim Verkauf. `event_tower_upgrade` bleibt als
  registrierte, nie ausgelöste Audio-Definition bestehen (Test „alle 127 Audiodateien
  registriert“); exklusive Abzweige werden ausgeblendet (durch die Skill-Tree-Tests
  festgelegt); die alten multiplikativen Ausbaustufen wurden nicht 1:1 übernommen
  (`docs/UPGRADE_SYSTEM_CLEANUP.md` §10).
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

**Interaktives 3D-Hauptquartier (Phase 3, 28.12.2026):**

- Neu: `scenes/headquarters.tscn`, `scripts/ui/headquarters.gd` (`Headquarters`),
  `scripts/world/hq_hangar.gd` (`HQHangar`), `scripts/world/hq_ship.gd` (`HQShip`),
  `tests/test_headquarters.gd`, `tools/qa/qa_hq.gd`, `docs/HEADQUARTERS.md`,
  `docs/screenshots/hq_1920x1080/` (14 PNG).
- Geändert: `scripts/game/game.gd`, `scripts/audio/audio_defs.gd`,
  `scripts/audio/audio_manager.gd`, `scripts/ui/hud.gd`, `tests/test_profiles.json`,
  `tests/test_campaign_screen.gd`, `tests/test_galaxy_selection.gd`,
  `tests/test_save_system.gd`, `tests/test_game_scene.gd`, `tests/test_phase4_4_qa.gd`,
  `tests/test_audio_system.gd`, `tools/qa/qa_save.gd`, `tools/qa/qa_campaign.gd`,
  `docs/CAMPAIGN_SAVE_SYSTEM.md`, `docs/architecture/TASK_MAP.md`,
  `docs/architecture/CODE_GUIDELINES.md`, `docs/architecture/PROJECT_MAP.md`, `AGENTS.md`,
  `PROJECT_STATUS.md`.

**Kampagnen-Speichersystem (Phase 2, 28.12.2026):**

- Neu: `scripts/core/save_manager.gd`, `scripts/ui/save_slots_panel.gd`,
  `tests/test_save_system.gd`, `tools/qa/qa_save.gd`, `docs/CAMPAIGN_SAVE_SYSTEM.md`,
  `docs/screenshots/campaign_save_1920x1080/` (18 PNG).
- Geändert: `scripts/core/campaign_progress.gd`, `scripts/entities/tower_progress.gd`,
  `scripts/entities/tower.gd`, `scripts/core/wave_manager.gd`,
  `scripts/core/mission_objectives.gd`, `scripts/game/game.gd`,
  `scripts/ui/main_menu.gd`, `scripts/ui/pause_menu.gd`, `scripts/ui/hud.gd`,
  `scripts/ui/ui_icon.gd`, `scripts/ui/galaxy_planet_data.gd`,
  `tools/qa/run_qa.ps1`, `PROJECT_STATUS.md`, `docs/HOTH_PLANET_CAMPAIGN.md`,
  `docs/PHASE_2_GAMEPLAY_OVERHAUL.md`, `docs/UNIT_SKILL_TREES.md`,
  `docs/architecture/TASK_MAP.md`, `docs/architecture/CODE_GUIDELINES.md`,
  `docs/architecture/PROJECT_MAP.md`.
- Echte Daten: `$TEMP/eb_backup_phase2/` (`campaign_progress.json.bak`,
  `settings.cfg.bak`); Migration im Benutzerprofil ausgeführt (`user://saves/slot_1.json`,
  `legacy_campaign_progress.backup.json`), Originaldateien per SHA1 unverändert.

**Skill-Tree-Überarbeitung + Phase 1 (26.12.2026):**

- Neu: `scripts/core/skill_tree_defs.gd`, `scripts/core/skill_trees.gd`,
  `scripts/entities/tower_progress.gd`, `scripts/ui/skill_tree_panel.gd`,
  `tests/test_skill_trees.gd`, `tests/test_skill_master.gd`,
  `tests/test_skill_tree_integration.gd`, `docs/UNIT_SKILL_TREES.md`,
  `docs/UPGRADE_SYSTEM_CLEANUP.md`, `docs/screenshots/skilltree_overhaul_1920x1080/` (11 PNG).
  (Die nicht im Skill-Tree-Umbau entstandenen Phase-1-Dateien – neue Gegner-/Fraktions-/
  Fähigkeits-/Synergiedaten, zugehörige Tests und WAV-Dateien – liegen ebenfalls
  uncommittet im Arbeitsbaum.)
- Gelöscht: `scripts/core/skill_tree_data.gd` (alter 8-Knoten-Tree).
- Geändert: `scripts/core/game_data.gd`, `scripts/core/campaign_progress.gd`,
  `scripts/entities/tower.gd`, `scripts/entities/tower_visual.gd`,
  `scripts/entities/enemy.gd`, `scripts/entities/projectile.gd`,
  `scripts/audio/audio_manager.gd`, `scripts/game/game.gd`, `scripts/ui/hud.gd`,
  `scripts/ui/ui_icon.gd`, `scripts/ui/ui_style.gd`, `scripts/settings.gd`,
  `tests/test_audio_system.gd`, `tests/test_combat_system.gd`, `tests/test_game_data.gd`,
  `tests/test_game_scene.gd`, `tests/test_game_settings.gd`,
  `tests/test_graphics_and_settings_overhaul.gd`, `tests/test_hud.gd`,
  `tests/test_phase4_4_qa.gd`, `tests/test_settings_panel.gd`, `tests/test_tower_models.gd`,
  `tests/test_ui_overhaul.gd`, `tests/test_ui_ux_overhaul.gd`, `tests/test_visual_design.gd`,
  `AGENTS.md`, `PROJECT_STATUS.md`.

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
