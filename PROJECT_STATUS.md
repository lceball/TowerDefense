# Projektstatus – Star Fight (Godot 4.8)

Stand: **26.12.2026** – **Phase 2: Advanced Gameplay Variety** plus **Architektur-, Workflow- und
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
- **Rotation:** `Q = Qy(yaw)·Qx(pitch)·Basis`, Achsen fest (Welt-Y horizontal, Welt-X vertikal),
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
| Tests | 47 Suiten, **465 Tests, alle grün** (headless, Exit 0, Lauf vom 26.12.2026); vorher 44 Suiten / 436 Tests (Phase 1 + Skill Trees), davor 34 / 365 (24.12.) |
| Fenster-QA Phase 2 | `docs/screenshots/phase2_gameplay_1920x1080/` – 11 PNG, 1920×1080, echte Spiel-APIs im Fenster, alle Aufnahmen gesichtet, 0 Laufzeitfehler im QA-Treiber; 3 HUD-Mängel gefunden und behoben (`docs/PHASE_2_GAMEPLAY_OVERHAUL.md` §9) |
| Fenster-QA Skill Trees | `docs/screenshots/skilltree_overhaul_1920x1080/` – 11 PNG, 1920×1080; echter Fensterlauf (1920×1080 auf 2560×1440-Bildschirm), echte UI-Pfade, 0 Fehler; Performance: 9,23 ms/Frame Schlacht (108,3 fps), 10,99 ms/Frame Skill Tree (91,0 fps), VSync aus |
| Smoke-Test | `scenes/main.tscn`, 150 Frames headless, Exit 0, 0 Fehlerzeilen im Log; bei hartem `--quit-after` ggf. ObjectDB-Warnung (6 Audio-Playbacks), siehe `docs/AUDIO_SYSTEM.md` §11 |
| Ingame-UI | Neues HUD ohne Einstellungsrad (Einstellungen über Pausenmenü, P oder Esc), interaktiver Einsatzrucksack (Hover öffnet, Klick heftet an, 190 ms Schließverzögerung, 4 Karten 132×156, Status-Pille, „Abbrechen“/„Schließen“, Hinweiszeile), strukturiertes Trupp-Panel (Aktionsknöpfe nur bei Auswahl), neue Boss-Leiste, neues Pausenmenü inkl. „Spiel verlassen“, Sieg-/Niederlage-Overlay mit Statistiken; Designsystem mit 24 Vektor-Icons und 4 Vektorporträts (`docs/UI_UX_OVERHAUL.md` §6/§13) |
| Fenster-QA UI | `docs/screenshots/ui_ux_overhaul_2560x1440/` – 26 PNG, 2560×1440; echter Fensterlauf mit skriptgesteuerter Maus (Warp + Viewport-Ereignisse), 0 Fehler, 49,9 s (Details `docs/UI_UX_OVERHAUL.md` §10) |
| Fenster-QA | `docs/screenshots/settings_overhaul_2560x1440/` – 19 PNG, 2560×1440 (Hauptmenü, Kampagne, alle 8 Einstellungs-Tabs, Anzeige-Bestätigung, Vollbild, Gameplay Hoch/Niedrig/Ultra, pausierte Einstellungen, Hilfe) |
| Fenster-QA Sound | `docs/screenshots/audio_overhaul_2560x1440/` – 7 PNG, 2560×1440 (Menü, Sound-Tab, ruhiger Start, Kampf, Boss, Sieg, Niederlage) + Master-Audio-Mitschnitt (9 Segmente, 37,0 s) im echten Fensterlauf mit WASAPI |
| Soundsystem | 127 eigene WAVs, 9 Busse, 76 registrierte Klang-Einträge (inkl. Ereignisse für neue Gegner, Bossphasen, Fähigkeiten und Synergien), Pools, Ducking, 8 Regler + 3 Schalter + Testton (Basis: Sound-Overhaul 24.12., `docs/AUDIO_SYSTEM.md`) |
| Sicherungspunkte | `$TEMP/eb_backup_pre_skilltree_cleanup/` (Stand vor der Skill-Tree-Überarbeitung), `$TEMP/eb_backup_pre_ui_overhaul/`, `$TEMP/eb_backup_pre_perf/`; liegen außerhalb des Projekts in `%TEMP%` und können jederzeit gelöscht werden |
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

- **Skill-Tree-Runde (26.12.2026):** Kein Speichern des Einheitenfortschritts – Level, XP,
  Skillpunkte und freigeschaltete Knoten leben nur in der laufenden Schlacht;
  `CampaignProgress` speichert nur Levelabschlüsse. `event_tower_upgrade` bleibt als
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
