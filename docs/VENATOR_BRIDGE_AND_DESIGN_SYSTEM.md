# Hauptmenü, Design-System und Venator-Kommandobrücke (Phase 4)

> **Hinweis (28.12.2026, Phase 5):** Dieses Dokument ist die Phase-4-Historie. Die
> Brücke wurde in Phase 5 vollständig neu modelliert und ist jetzt die gemeinsame Welt
> `VenatorWindow` für Hauptmenü (mit Kamerafahrten zu jeder Menüstation) und HQ-Hub.
> Aktueller Stand: `docs/VENATOR_COMMAND_BRIDGE_OVERHAUL.md`.

Stand: **28.12.2026** – Das Hauptmenü wurde visuell und funktional überarbeitet und auf
die Kommandobrücke eines republikanischen Venator-Sternenzerstörers gestellt. Der
bisherige Hangar-Hub (Phase 3) wurde vollständig durch die interaktive Venator-Brücke
ersetzt. Alle bisherigen Hub-Funktionen (Strategietisch → bestehende Planetenauswahl,
Missionsbriefing, Einheitenstation, Schiffsstation, Save-/Checkpoint-Anbindung, Rückkehr
ins Hauptmenü) bleiben erhalten. SaveManager, CampaignProgress, Skill Tree, Einheiten,
Planetenauswahl und Missionen wurden nicht verändert.

Dieses Dokument beschreibt das Design-System, das Hauptmenü, die Brücke, die Zuordnung
der bisherigen Funktionen, die Übergänge, Tests, QA-Ergebnisse, Performance und
bekannte Einschränkungen. `docs/HEADQUARTERS.md` dokumentiert diePhase-3-Fassung (Hangar)
und bleibt als Historie erhalten.

## 1. Design-System (`scripts/ui/republic_design.gd`, `RepublicDesign`)

Das System wird aus dem fertigen Hauptmenü abgeleitet und von Hauptmenü, Brücke,
Overlay und HQ-Panels gemeinsam verwendet. Es enthält nur Konstanten und Helfer, keinen
Zustand und keine Autoloads.

| Bereich | Festlegung |
|---|---|
| Flächen | `INK #040910`, `DEEP #07111d`, `HULL_DARK #0b1626`, `HULL #14263b`, `HULL_LIGHT #223c58`, `EDGE #3c6589`; Glasplatten `GLASS_TOP/BOTTOM`, solide `GLASS_SOLID_TOP/BOTTOM` |
| Text | Primär `TEXT #eef5fc`, sekundär `TEXT_SOFT #b6cbe0`, gedämpft `TEXT_MUTED #7e9ab6`, schwach `TEXT_DIM #5d7995` |
| Akzente | Republikanisches Blau `REPUBLIC_BLUE #4a9fe0`, Holo-Cyan `HOLO #66d6ff` (+ `HOLO_CORE`), Bernstein für Aktionen/Status `AMBER #f5c04a` (+ `AMBER_SOFT`), Orange `ORANGE #f08a3c`, Erfolg `SUCCESS #7fe3a1`, Warnung `WARNING #ffb37a`, Gefahr `DANGER #ff6e6e` |
| Einheitenfarben | Ahsoka `#4fc3f7`, Anakin `#5b9dff`, 501st `#66b8ff`, 212th `#ffb45c` (aus dem bestehenden `GameData.tower_color` abgeleitet) |
| Typografie | Display `Bahnschrift`, Fließtext `Segoe UI`; Größen 8/9/10/12/14/18/22; Versalien mit Sperrung für Tags und Kicker; Primäraktion 16 px/700, Nebenaktion 14 px/600, ruhige Zeile 12 px/500 |
| Buttons | `button_box(kind, state)`: abgeschrägte Ecken (3/10/3/10), linke Akzentkante, Zustände normal/hover/pressed/focus/disabled; primär Bernstein mit dunkler Schrift (`SIGNAL_INK`), Nebenaktionen dunkles Stahlblau mit Holo-Rand. Hover/Fokus verschieben den Inhalt um 5 px, Klick skaliert kurz auf 0,982 |
| Panels | `panel_box(accent, solid)`: dunkle Glasplatte, 1 px Rand, 2 px linke Akzentkante, Radius 4, Schatten 8; Tags als `chip_box(accent)` |
| Hologramme | Additive Flächen mit Alpha 0,07–0,26, Holo-Cyan, feine Rahmenlinien, Scanlinien nur als Overlay-Shader (`main_menu_overlay.gdshader`) |
| 3D-Beleuchtung | Kaltes Schlüssellicht `LIGHT_KEY (0.72,0.85,1.0)`, Holo-Licht `LIGHT_HOLO (0.34,0.78,1.0)`, warmes Konsolenlicht `LIGHT_AMBER (1.0,0.72,0.38)`, Fülllicht `LIGHT_FILL (0.26,0.38,0.56)` |
| 3D-Materialien | Matter Stahl (`MAT_HULL`, `MAT_HULL_PANEL`), dunkler Boden (`MAT_FLOOR`), fast schwarze Technik (`MAT_DARK`), Republikanisches Rot (`MAT_RED`), Metall-Zierrat (`MAT_TRIM`); Low-Poly, gemeinsame Instanzen, keine Texturen |
| Abstände | Raster 4/8/12/16/24 px, Panel-Innenabstand 12–16 px, Radius 4–10 px |
| Tempo | `T_FAST 0.12 s` (Hover), `T_UI 0.22 s` (Menü schließen), `T_PANEL 0.28 s`, `T_BRIDGE 0.45 s` (Brückenübergang) |

Die zentralen Entscheidungen: dunkle, kühle Brückenflächen als ruhiger Hintergrund;
Republikanisches Blau und Holo-Cyan für Information und Hologramme; Bernstein ausschließlich
für die wichtigste Aktion und aktive/positive Statusanzeigen; Rot nur als
Republik-Kennfarbe an Architektur und Venator; Versalien-Tags mit Sperrung als
wiederkehrendes Ordnungsmerkmal. Zukünftige Menüs und Planetenoberflächen sollen diese
Farben, Typografie, Button-/Panel-Bausteine und Abstände direkt aus `RepublicDesign`
beziehen.

## 2. Hauptmenü

- **Kulisse:** `MainMenu` rendert in einem eigenen `SubViewport` (1920×1080,
  `own_world_3d`, MSAA 2×, FXAA, Debanding) die neue Szene `VenatorWindow`
  (`scripts/world/venator_window.gd`): Blick von der Brücke durch das Panoramafenster auf
  den eigenen Venator (wiederverwendetes `HQShip`-Modell), einen zweiten Venator im
  Verband, Hoth mit Atmosphärenring und ein Sternenfeld; im Vordergrund Fensterrahmen,
  Konsolen-Silhouetten mit Cyan-Lichtleisten, Amber-Zierrat und zwei Besatzungsfiguren.
  Die Kamera schwenkt langsam und dezent; bei reduzierter Bewegung steht sie still.
- **Overlay:** Links Titelblock (Kicker „Republik · Klonkriege · Brücke der RSS Venator“,
  `STAR` / `FIGHT` mit dem erhaltenen Original-Farbverlauf `#ffffff → #cfe7fb → #86b9e2`,
  Untertitel „Kampf um die Galaxis“, vier Merkmals-Chips inklusive „Venator-Klasse“,
  Leittext mit Republik-Rahmen), rechts die Brückenkonsole „Kommandozentrale“ mit
  Status-Chip „Brücke bereit“, sechs Aktionen und Tipp-Zeile, oben Flottenzeile,
  Sektor-Chip und Version, unten Bedienhinweis und Slogan. Ruhige dunkle Verläufe,
  Vignette/Scanlinien (`main_menu_overlay.gdshader`), Lichtschein, Partikel, Rahmen und
  ein wandernder Lichtimpuls auf der Konsole liegen dahinter/darüber.
- **Aktionen:** Spiel starten (Neue Kampagne an Bord der Venator), Fortsetzen,
  Kampagne laden (Speicherplätze), Einstellungen, Hilfe & Anleitung, Spiel beenden.
  Alle Signale und Abläufe sind unverändert; `Fortsetzen` bleibt ohne Spielstand
  deaktiviert.
- **Interaktion:** Hover und Tastaturfokus lösen dieselbe Hervorhebung und den
  UI-Sound `ui_hover` aus (über neues Signal `ui_sound_requested`), Klick `ui_click`
  bzw. `ui_confirm` für „Spiel starten“. Fokus wird beim Öffnen auf „Fortsetzen“ (falls
  verfügbar) oder „Spiel starten“ gesetzt; Pfeiltasten wandern über die
  Godot-Fokusnavigation. Ein-/Ausblenden animiert mit 0,45 s bzw. 0,20 s; die
  Menü-Kulisse rendert nur bei offenem Menü (`UPDATE_ALWAYS`, sonst `UPDATE_DISABLED`).
- **Audio:** bestehende Menü-Ambience (`deep`, `space`) und Menü-Musik bleiben; Hover-
  und Klicklaute nutzen die vorhandene UI-Sound-Architektur, keine neuen Audiodateien.
  Lautstärkeregler wirken über die bestehenden Busse.

## 3. Venator-Kommandobrücke (`HQHangar` in `scripts/world/hq_hangar.gd`)

Der bisherige Hangar wurde vollständig ersetzt; Klasse (`HQHangar`), Dateipfad und
öffentliche API (Kamera, Environment, Schiff, Einheitenmodelle, Stationsanker,
Marker, Einstellungen, Prozesssteuerung) blieben erhalten.

- **Kamera:** feste Perspektive `CAMERA_POS (0, 4.9, 11.9)`, Blick auf
  `CAMERA_LOOK (0, 2.7, -4.5)`, FOV 56°, innerhalb der Brücke hinter dem Turbolift;
  keine freie Bewegung, kein Klipping. Hotspots werden weiterhin pro Frame über
  `camera.unproject_position()` gesetzt.
- **Architektur:** Stahlboden mit Plattformstufen, achteckige zentrale Kommandoplattform
  mit Bodenringen (Cyan/Amber), Panoramafenster über die volle Front mit Sockel,
  Streben, Sturz und Glas, Fensterkonsolen, Seitenwände mit Paneelen, Lichtleisten und
  Arbeitsnischen, Decke mit Querträgern und Leuchtstreifen, Rückwand mit Turbolift-Tor,
  Republikanischem Achtstern-Emblem und Kennbändern.
- **Außenansicht:** `SpaceBackdrop`, 190 Sterne (ein Mesh), Hoth mit Atmosphärenring,
  der Venator (`HQShip`, Position `(4.2, 3.8, -62)`, Skalierung 1.22, Gieren −28°) mit
  vier Ionentriebwerken, zwei Begleitdrohnen, Navigationslichtern und Republikanischen
  Kennungsstreifen.
- **Strategietisch (Mitte):** achteckiger Holo-Tisch mit Fuß, Randleuchten,
  Bedienpulten, Projektorsäule, rotierendem Holo-Planeten mit Kontinentplatten, zwei
  Orbit-Ringen, sechs Missionsmarkern, Holo-Routen, Projektionskegel und Lichtsäule;
  Hover/Auswahl verstärkt das Tischlicht.
- **Missionsbriefing (links):** Pult mit Holo-Display (vereinfachte Hoth-Karte,
  Missionsweg, Balken), schwebender Holo-Karte, Rahmen und Amber-Akzenten.
- **Einheitenstation (rechts):** Datenpult mit Holo-Rahmen und vier Pedesten; zeigt die
  vier vorhandenen `TowerVisual`-Modelle in der Reihenfolge Ahsoka, Anakin,
  Clone Trooper 501st, Clone Trooper 212th (Skalierung 1.42).
- **Venator-Statuskonsole:** Pult mit holo-grafischem Venator-Schema (Keil, Brückenturm,
  vier Triebwerke, Datenbalken).
- **Besatzung:** 8 Low-Poly-Figuren aus gemeinsamen Materialien: vier Offiziere, ein
  Techniker, zwei Klonkrieger der 501st (blaue Markierung) und der 212th (orange
  Markierung); natürliche Standpositionen an Besprechungspult, Wandkonsolen,
  Strategietisch, Venator-Konsole, Panoramafenster und Turbolift. Dezente Idle-Animation
  (Atmen, leichte Oberkörperdrehung); bei reduzierter Bewegung eingefroren.
- **Beleuchtung:** 10 Lichter (1 DirectionalLight als kühles Schlüssellicht mit Schatten,
  je ein Spot und Fülllicht für Briefing/Einheiten, Tisch-Omni, Venator-Omni,
  Deckenfülllicht, warmes Turboliftlicht); Glow folgt der Grafikeinstellung.
- **Requisitionen/Instancing:** 3 `MultiMeshInstance3D`: 9 Deckenrippen, 36
  Konsolentasten, 24 Podest-/Laufstegpfosten. Keine Physics-Körper, keine Texturen,
  gemeinsame Materialien; `BridgeDust` mit 26 Partikeln nur bei aktiven Partikeln.
- **Prozess:** Welt wird erst beim ersten Öffnen gebaut; `UPDATE_DISABLED` und
  `set_process_enabled(false)`, solange HQ geschlossen oder von der Planetenauswahl
  verdeckt ist. Reduzierte Bewegung stoppt Hologramm-, Besatzungs- und Schiffsanimationen.
  Die Audio-Emissionspunkte (`get_audio_emitters_hint()`) wurden auf die Brücke
  verschoben (Generator hinten, Radar/Strategietisch, Venator im Fenster).

## 4. Zuordnung der bisherigen HQ-Funktionen

| Bisherige Funktion (Hangar) | Neue Position auf der Venator-Brücke | Verhalten |
|---|---|---|
| Strategietisch | Zentrale Kommandoplattform | Hotspot „Sternkarte“ → bestehende `GalaxySelection` (`from_hq`), Zurück führt zur Brücke; keine zweite Auswahl. |
| Missionsbesprechung | Konsole links | Hotspot „Missionsbriefing“ → bestehendes Panel (Missionen, Ziele, Freigabe, Medaille, Bestzeit, Bestwerte, Checkpoint, „Einsatz fortsetzen“, „Mission starten“). |
| Einheitenbereich | Podest rechts | Hotspot „Truppenroster“ → bestehendes Panel mit vier Einheiten; rein informativ, kein neuer Fortschritt. |
| Schiffsstation | Konsole vor dem Fenster | Hotspot „RSS Venator“ → bestehendes Panel mit Venator-Informationen (Klasse, Besatzung, Antrieb, Bewaffnung, Jäger, Schutz, Fraktion, Kennung); rein informativ, keine Schiffs-Upgrades. |
| Hauptmenü, Einstellungen, Fortschritt, Speicherplatz, Checkpoint-Chip | Top-Leiste und Hinweis-Leiste | Unverändert; Texte auf Brücke angepasst. |
| Einstellungen aus HQ | bestehendes `SettingsPanel` | HQ-Eingaben pausiert; reduzierte Bewegung und Glow erreichen jetzt auch die Menü-Kulisse. |

Sämtliche Panel-Inhalte, Freischaltungsprüfungen, Save-/Checkpoint-Aufrufe und Signale
blieben unverändert; das HQ speichert weiterhin nichts selbst.

## 5. Menü- und Hub-Übergänge

```
Start (Boot) → Hauptmenü mit Venator-Fensterblick (3D-Kulisse im SubViewport)
Hauptmenü → Spiel starten / Fortsetzen / Slot-Kampagne → Brücke (0,45 s Schleier +
            0,20 s Menü-Ausblendung; gleiche Farb- und Materialsprache)
Brücke → Strategietisch → bestehende Planetenauswahl → Zurück → Brücke
Brücke → Briefing/Einheiten/Venator → Esc/Zurück → Brücke
Brücke → „Hauptmenü“ / Esc → Hauptmenü (Kulisse rendert wieder)
Schlacht → Ergebnis → „Hauptquartier“ → Brücke mit aktualisiertem Fortschritt
```

Beim Öffnen der Brücke legt `Headquarters` einen dunklen Schleier
(`BridgeOpenFade`) über die Ansicht und blendet ihn in 0,45 s aus; das Hauptmenü wird
zuvor geschlossen und seine Kulisse gestoppt. Bei reduzierter Bewegung entfällt der
Schleier. Es entstehen keine doppelten Manager oder Signale: `MainMenu`, `Headquarters`,
`GalaxySelection` und `AudioManager` bleiben je einmal vorhanden.

## 6. Szenen- und Dateistruktur (neu/geändert)

| Datei | Status | Aufgabe |
|---|---|---|
| `scripts/ui/republic_design.gd` | neu | Design-System (`RepublicDesign`) |
| `scripts/world/venator_window.gd` | neu | 3D-Kulisse des Hauptmenüs (`VenatorWindow`) |
| `scripts/world/hq_ship.gd` | umgebaut | `HQShip` als Venator-Sternenzerstörer (Silhouette, Brückenturm, Flugdeck, 4 Triebwerke, Drohnen, Lichter); Getter kompatibel |
| `scripts/world/hq_hangar.gd` | umgebaut | Venator-Kommandobrücke, Besatzung, Strategietisch, Stationen, Licht, Marker |
| `scripts/ui/main_menu.gd` | umgebaut | Neues Hauptmenü mit SubViewport-Kulisse, Design-System, Fokus/Hover, UI-Sounds, Untermenüs bleiben |
| `scripts/ui/headquarters.gd` | angepasst | Brücken-Branding, Venator-Panel, RepublicDesign-Rahmen, Atmosphäre/Übergang, Hotspot-Texte |
| `scripts/game/game.gd` | angepasst | Menü-UI-Sound-Signal, Einstellungen an Menü-Kulisse |
| `tests/test_main_menu.gd` | erweitert | Kulisse, Design-System, UI-Sounds, Tastaturfokus, reduzierte Bewegung/Glow |
| `tests/test_headquarters.gd` | angepasst | Venator-Name/Klasse, Besatzung, Brücken-Texte |
| `tests/test_profiles.json` | aktualisiert | Dateiregeln für `republic_design.gd` und `venator_window.gd` |
| `tools/qa/qa_menu.gd` | neu | Fenster-QA Hauptmenü (7 Shots) |
| `tools/qa/qa_hq.gd` | angepasst | Venator-Erwartungen (14 Shots) |
| `docs/VENATOR_BRIDGE_AND_DESIGN_SYSTEM.md` | neu | dieses Dokument |

## 7. Tests und Qualitätssicherung

- Fokussierte Suiten (`test_main_menu`, `test_headquarters`): 17/17 grün.
- Weitere geprüfte Flow-/UI-Suiten und vollständige Regression: siehe
  `PROJECT_STATUS.md` Abschnitt 8 (dort mit exakten Ergebnissen gepflegt).
- Fenster-QA 1920×1080 (finale Läufe, echte Fenster, isolierte Speicherpfade):
  - `menu`: 7 Screenshots, 0 Fehler. Geprüft: Kulisse/Kamera/Venator, Startfokus,
    Hover-Sound, Tastaturfokus (Pfeiltaste), Einstellungen öffnen/schließen,
    Speicherplatz-Auswahl, Hilfe, Kulisse stoppt/startet, keine doppelten Manager.
  - `hq`: 14 Screenshots, 0 Fehler. Geprüft: Brücke, Stationen, Strategietisch,
    Planetenauswahl und Rückkehr, Briefing frei/gesperrt/nach Sieg, Einheiten, Venator,
    Einstellungen, Mission starten, Ergebnis, Rückkehr zur Brücke, Hauptmenü-Zyklus.
- Screenshots: `docs/screenshots/main_menu_1920x1080/` (7 PNG) und
  `docs/screenshots/venator_bridge_1920x1080/` (14 PNG, Sichtprüfung durchgeführt).
- Sichtprüfung: Hauptmenü (Ausgangszustand, Hover, Fokus, Einstellungen, Speicherplätze,
  Hilfe), Brücke (Gesamtansicht, Strategietisch, Briefing, Einheiten, Venator,
  Planetenauswahl, Rückkehr nach Sieg). Gefundene und behobene Punkte: Kamera lag
  zunächst hinter der Rückwand (Bild schwarz) → Kamera in den Brückenraum verlegt;
  Venator-Kulisse war zu dunkel/zu groß → Frontlicht, Belichtung und Schiffsgröße
  angepasst; Menü-QA prüfte fälschlich `CanvasLayer.visible` statt `is_open()`.
- Nicht geprüft: andere Auflösungen als 1920×1080, physische Maus/Tastatur, menschliches
  Anhören der Audioausgabe, Langzeit-/30-Minuten-Lauf.

## 8. Performance (Fenster-QA 1920×1080, VSync aus, 100 Frames)

| Szenario | fps | avg ms | p95 ms | Draw Calls | Primitives |
|---|---:|---:|---:|---:|---:|
| Hauptmenü `hauptmenue_idle` | 110,0 | 9,09 | 9,21 | 499 | 124.487 |
| Brücke `hq_idle` | 110,0 | 9,09 | 9,20 | 541 | 270.147 |
| Brücke `hq_nach_sieg` | 110,0 | 9,09 | 9,21 | 550 | 274.109 |

Die Bildrate ist im QA-Aufbau bei 110 fps gedeckelt (Frame-Pacing des Fensters); die
Draw Calls liegen mit 499 (Menü) bzw. 541 (Brücke) unter der Phase-3-Messung
(527/536), die Primitives der Brücke unter der Phase-3-Hangarmessung (304.443). Die
Menü-Kulisse wird beim Schließen gestoppt; die Brücke nutzt 3 MultiMeshes, 10 Lichter,
keine Physics-Körper und gemeinsame Materialien.

## 9. Bekannte Einschränkungen

- Feste Kamera im Hauptmenü (nur dezente automatische Bewegung) und auf der Brücke;
  keine freie Steuerung, keine Kollision.
- Keine neuen Audiodateien: Hover/Klick nutzen bestehende UI-Sounds, die Brücke nutzt
  die vorhandenen HQ-Ambience-Layer; kein menschliches Anhören.
- Das Menü-Overlay und die Panels der Stationen verwenden weiterhin teilweise
  `GalaxyUiKit`-Helfer (Farben/Rahmen der Panels wurden an das Design-System angepasst,
  die tieferen Listen-/Kartenstile blieben aus Kompatibilitätsgründen erhalten).
- Die Besatzung besteht aus prozeduralen Low-Poly-Figuren ohne Gesichtsanimation und
  ohne Wegfindung; die Idle-Animation ist dezent und bei reduzierter Bewegung aus.
- Visuelle QA nur 1920×1080; andere unterstützte Auflösungen wurden nicht gesichtet.
- `docs/HEADQUARTERS.md` beschreibt die abgelöste Phase-3-Hangar-Fassung; die aktuellen
  Dateien `hq_hangar.gd`/`hq_ship.gd` enthalten inzwischen die Venator-Brücke.
