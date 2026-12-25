# Qualitäts- und Designrunde 10 (25.12.2026) – Audio, Visuelles, HUD/UI, Skill Trees

Stand: 25.12.2026 · Godot 4.8 · Projekt **Star Fight**

Diese Runde prüfte und verbesserte vier Bereiche: Audiosystem, visuelle Präsentation,
das komplette Ingame-HUD/UI („Einsatzzentrale 2.0“) und die Skill-Tree-Oberfläche.
Gameplay, Spielwerte, Einheiten, Gegner, Wellen und Balance blieben unverändert.
Wie in AGENTS.md gefordert, sind alle Änderungen uncommitted.

**Verbindliche Testregel:** Alle visuellen Tests, Fensterläufe, Screenshots und
Performance-Messungen mit gerendertem Spiel fanden ausschließlich bei **1920 × 1080** statt
(Fenster rahmenlos auf (0,0), Qualitätsprofil „Hoch“, Vsync für Aufnahmen an). Andere
Auflösungen bleiben als Einstellungen erhalten; sie wurden in dieser Runde nicht als
visuelle Testreihe durchlaufen. Headless-Logiktests liefen ohne Fenster.

**Ehrlichkeitshinweis:** Audio wurde ausschließlich technisch gemessen (Pegel, RMS/Peak,
Bus-Routing, Zähler, Zustände, Slider-Wirkung). Es gab **keine Hörkontrolle mit Ohren** –
Aussagen über Klanggeschmack, musikalische Qualität oder subjektiv störende Übergänge
sind damit nicht belegt. Die Liste unten trennt „getestet“ von „nur im Code geprüft“.

---

## 1. Audio-Probleme gefunden und behoben

1. **Doppelter Klick-Sound auf Skill-Tree-Knoten (behoben):** `HoloNodeButton` löste beim
   Drücken automatisch `ui_click` (AudioManager-Control-Hook) **und** zusätzlich das
   Freischalt-/Fehler-Feedback (`ui_confirm` bzw. `ui_error`) aus. Ein Klick auf einen
   Skill-Knoten spielte also zwei Geräusche. Behoben in
   `scripts/audio/audio_manager.gd`: `_on_control_pressed` bricht bei gesetztem
   Meta-Schlüssel `eb_sfx_press` mit leerem Wert ab; `HoloNodeButton` setzt
   `set_meta("eb_sfx_press", "")`. Eigene Meta-Werte ersetzen den Klick weiterhin.
   Tests: `test_control_press_meta_can_delegate_or_replace_the_click_sound`,
   `test_skill_node_press_plays_exactly_one_feedback_sound` (beide grün).
2. **Kein weiterer Fehltrigger in der Ereignisprüfung:** Alle 60 in `AudioDefs.EVENTS`
   definierten Ereignisse wurden im echten Fenster einzeln ausgelöst und über einen
   Master-`AudioEffectCapture`-Mitschnitt geprüft. Ergebnis: 60/60 nicht stumm
   (`silent=[]`), keine Überschreitung des Instanzlimits (`overLimit=[]`).
3. **Tote Definition `event_tower_upgrade`:** bleibt als Definition bestehen, wird aber
   nicht ausgelöst, weil das alte Ausbau-Upgrade in Runde 5 entfallen ist (die bestehende
   Testsuite erwartet genau das). Kein akustischer Fehler, kein Doppel-Sound; nur ein
   ungenutzter Eintrag. Nicht entfernt, um bestehende Tests/Verträge nicht zu brechen.
4. **Bus-Zuordnung:** einziger auffälliger Messwert `explosion_artillery` lag mit
   −43,4 dB im falschen Bus-Mitschnitt – laut Prüfung ein Ausklang-Artefakt des vorherigen
   Ereignisses im selben Bus (Nachhall), keine Fehlzuordnung; 59/60 eindeutig korrekt,
   `explosion_artillery` ist in `Explosions` verdrahtet.

## 2. Geprüfte Sounds und Lautstärkeregler

**Technisch getestet (Fenster 1920 × 1080, `EB_SETTINGS_PATH` getrennt, Mitschnitt über
AudioEffectCapture):**

- **Alle 60 Ereignisse** (Menü-/Gameplay-Musikzustände, Ambience, Waffen, Explosionen,
  Treffer, Einheiten-/Gegnersounds, UI-Klick/Hover, Wellenstart/-ende, Boss-Ansage,
  Sieg/Niederlage, Bauen/Auswählen/Verkaufen, Reset u. a.) – nicht stumm, korrekt auf
  ihren Bussen (Master, Music, Ambience, Weapons, Explosions, Units, Enemies, UI, Events).
- **6 Musikzustände** (Menü, ruhig, Gefecht, Boss, Sieg, Niederlage): alle hörbar
  (Music-Bus RMS ca. −22 … −17 dB, Spitzen −5,3 … −1,1 dB), Zustandswechsel ohne Stille.
- **Endlosschleifen** (Ambience Menü/Gameplay, Waffen-/Gegner-Dauerfeuer) mit aktivem
  Kamera-Listener: Units −20 / −19,8 dB, Enemies −12 / −4,3 dB, Ambience −27,5 / −30,2 dB;
  Schleifen beenden sauber über den Loop-Pool.
- **Gameplay-Echtlauf** (10 Türme, Welle 1): Wellenstart, Bau-Sound ×3, Blaster ×33,
  Treffer ×27, Tod/Explosion ×20/×10, Credits ×12, Wellenende ×1 – alle Hooks feuerten.
- **Lautstärkeregler Musik/Master:** Musik 0 % → Master-Mitschnitt RMS −27,8 → −30,9 dB,
  Spitze −10,2 → −14,6 dB (nur Musik betroffen; Bus-Effekt greift). Master 20 % →
  `AudioServer.get_bus_volume_db("Master")` = −14,0 dB = `linear_to_db(0.2)`. Der
  Mitschnitt eines einzelnen Bus-Effekts (z. B. Music) ist **pre-fader** und ändert sich
  daher nicht mit dem Bus-Regler – das ist eine Messgrenze des Verfahrens, kein Fehler.
- **UI-Slider** (Master/Musik/Effekte im Einstellungsfenster): Master 0/70/100 % →
  Spitzen −10,3 / −9,1 / −6,1 dB im Master-Mitschnitt; die übrigen Bus-Regler
  (Ambience, Weapons, Explosions, Units, Enemies) wirken analog über
  `AudioServer.set_bus_volume_db`.
- **Persistenz:** Musik 33 %, Master 65 % gespeichert → nach Neuladen der Einstellungen
  exakt 33 % / 65 % auf den Bussen. Testabdeckung zusätzlich in `tests/test_audio_system.gd`
  (21 Tests) und `tests/test_settings_panel.gd`.
- **Pause/Ende:** Pause-Menü löst UI-Sound (−5,0 dB) aus, Sieg spielt Events/Music.

**Nur im Code geprüft (nicht gehört):** subjektive Balance der 109 WAVs, Klangfarbe,
Musikübergänge im Ohr, Lautsprecherausgabe. Technisch geprüft sind nur die oben genannten
Messwerte. Das Ducking (Musik leiser unter Ansagen) ist im Code und in Tests belegt,
in dieser Runde aber nicht erneut frequenzanalytisch vermessen.

## 3. Visuelle Probleme gefunden und verbessert

- **Anakin zu dunkel:** Robe/Tunika waren im Spiel fast schwarz. In
  `scripts/entities/char_models.gd` (`build_anakin`) aufgehellt: Robe 0.155/0.105/0.065,
  Tunika 0.31/0.225/0.135, Tabard 0.25/0.18/0.105, Hose 0.075/0.066/0.064 (jeweils mit
  passenden Highlight-/Schattenwerten). Neues Belegbild `05_einheit_anakin.png` zeigt die
  braune Kleidung klar lesbar.
- **Skill-Tree-Zweigbeschriftung verdeckt (in der Schlusskontrolle gefunden und behoben):**
  Die Beschriftung des zweiten Zweigs (z. B. „STURMFEUER“, „MACHTWURF“) lag bei Canvas-Position
  (900, 112) und wurde von der Detailkarte (`DETAIL_Y` 216, Canvas-lokal 124) überdeckt.
  Ursache der übersehenen Überlappung: Der Geometrie-Test verglich Canvas-lokale
  Knoten-/Label-Rechtecke mit dem Panel-lokalen Detail-Rechteck, ohne `CANVAS_POS` (20, 92)
  abzuziehen. Beides behoben: Beschriftung 1 sitzt jetzt bei (240, 4) neben Beschriftung 0 in
  der freien Kopfzeile; der Test rechnet die Detailkarte in Canvas-Koordinaten um und prüft
  zusätzlich, dass sich Beschriftungen nicht gegenseitig überlappen.
- **HUD-Tooltips über modalen Overlays:** Die nativen HUD-Tooltips blieben sichtbar, wenn
  Pausenmenü, Einstellungen, Anzeige-Bestätigung, Anleitung, Skill Tree oder das
  Sieg-/Niederlage-Overlay offen waren. Neu: `HUD.set_modal_overlay(active)` unterdrückt sie
  und stellt sie danach wieder her; `Game._refresh_hud_modal_state()` pflegt den Zustand in
  allen Modalwechseln (getestet in `test_hud` und `test_ui_ux_overhaul`).
- **Skill-Tree-Frame-Zeit (visuell/perf):** Der Baum lief bei 1920 × 1080 mit ca. 23 fps
  (42,8 ms/Frame) – siehe Punkt 10. Nach der Optimierung sind es ca. 88 fps (11,3 ms).
  Dabei wurde auch die Bildsprache des Hintergrunds leicht gestrafft (weniger, größere
  Nebelquads, 170 statt 300 Sterne), um die weichen Verläufe zu erhalten.
- **Geprüfte und als gut befundene Bereiche:** Hauptmenü/Planet über 10 s stabil (kein
  Flackern/Pop-in im Screenshot-Verlauf), Echo-Base-Übersicht, vier Einheiten-Nahaufnahmen,
  drei Gegnertypen, Explosionseffekt, HUD-Zustände, Pause, Sieg/Niederlage. Keine
  Shader-Artefakte oder Modellücken in den neuen Aufnahmen gefunden.

## 4. Modelle, Texturen, Animationen und Umgebungsbereiche geändert

- **Modelle:** nur Anakins Farbwerte (Kleidung) in `char_models.gd`; Geometrie, Proportionen,
  Rig und Animationen aller vier Einheiten sowie von Sturmtruppler, AT-ST und AT-AT blieben
  unangetastet (in dieser Runde visuell geprüft, nicht verändert).
- **Texturen/Materialien:** keine neuen Bildtexturen; alle Oberflächen bleiben prozedural
  (Shader + Vertexfarben). Keine Änderungen an Schnee-/Eis-/Hardsurface-Shadern in dieser
  Runde.
- **Animationen:** unverändert; Lauf-, Angriffs-, Treffer- und Todesanimationen wurden in
  den Screenshots/Aufnahmen gesichtet (u. a. AT-ST/AT-AT im Lauf, Sturmtruppler auf der
  Straße, Einheiten in Idle/Angriff).
- **Umgebung:** Welt, Echo Base, Gelände, Fels-/Eisspitzen, Wetter und Beleuchtung blieben
  unverändert; sie wurden erneut aus Gameplay-Kamera und Übersicht geprüft.
- **Hintergrund des Skill Trees:** adaptiertes `SpaceBackdrop` (eingebettete Verläufe als
  `GradientTexture2D`-Quads statt hunderter Kreise, reduzierte Nebel-/Sternenzahl).

## 5. Neues HUD und GUI – „Einsatzzentrale 2.0“

Das HUD wurde gestalterisch neu aufgebaut (Dateien `scripts/ui/hud.gd`,
`scripts/ui/hud_chrome.gd` = neues dekoratives Control `HudChrome`, Design-Tokens und
Styleboxen in `scripts/ui/ui_style.gd`: `HUD2_*`, `command_dock_box`, `hud_kpi_tile_box`,
`hud_tool_cluster_box`, `mission_dock_box`, `dossier_dock_box`, `hud_capsule_box`,
`phase_beacon_box`, `boss_banner_box`, `toast2_box`, `backpack_tab2_box`,
`backpack_drawer2_box`, `holo_sheet2_box`). Alle Bedienfunktionen blieben erhalten, alle
Node-Namen/Test-Helfer der öffentlichen HUD-API ebenfalls.

- **Rahmen:** dezenter Bildschirm-Eckrahmen (`HudChrome` Modus `screen`), der das
  Geschehen rahmt, ohne die Sicht zu verdecken.
- **Oben links – Kommandozeile:** Kennzahlen-Leiste mit fünf KPI-Kacheln (CREDITS, LEBEN,
  WELLE, GEGNER, TÜRME), jede mit eigenem prozeduralem Icon, klarer Zahl und Zustandsfarbe
  (z. B. Leben rot bei niedrigem Wert). Direkt daneben die Werkzeugleiste (Ton/Stumm,
  Ansicht zurücksetzen, Pause, Hilfe) als eigene Kapsel.
- **Oben Mitte – Phasen-Beacon:** Ein schmales Band zeigt jederzeit den Wellenzustand
  („Bereit · Nächste Welle 1: Aufklärung“, „Welle 1 läuft“ usw.), bei Pause/Autostart mit
  eigenem Badge; Boss-Wellen zeigen zusätzlich das Boss-Banner.
- **Rechts oben – Wellensteuerung:** Missionskarte mit Wellentitel, großem Startknopf,
  Fortschritt, Vorschau der nächsten Welle samt Startbonus, Tempo-Segment (1×/2×/3×/4×)
  und Autostart-Schalter. Klar getrennte Zeilen, Trennlinien, Akzentfarben je Zustand.
- **Rechts unten – Trupp (Einheitenauswahl/-info):** Karte mit Porträt, Name, Rollenzeile,
  Werten (Schaden, Reichweite, Feuerrate, Abschüsse), Level/XP/Skillpunkte sowie den
  Aktionen „Skill Tree“ und „Verkaufen“ (mit Preis). Im Leerzustand kompakt mit Hinweis
  „Kein Trupp gewählt“ und Kopfhinweis „Turm anklicken“; die Knöpfe erscheinen erst mit
  ausgewählter Einheit. Der Skill Tree öffnet sich aus dieser Karte und kollidiert nicht
  mit ihr (eigenes Overlay, HUD-Modalzustand).
- **Unten links – Einsatzrucksack:** kompakter Tab („RUCKSACK · 4 EINH.“) mit Hover-Drawer.
- **Unten rechts – Ansichts-Hinweis:** kapselartige Leiste mit den Kamerabefehlen.
- **Boss-Leiste, Toasts, Sieg-/Niederlage-Overlay, Pausenmenü:** überarbeitete Karten mit
  `HudChrome`-Rahmen, klaren Abständen, Statistik-Chips im Endbildschirm
  (Welle, Leben, erhaltene Credits, Abschüsse, Türme), Bestätigungszeile im Pausenmenü.
- **Tooltips:** Native Tooltips werden über modalen Overlays (Pause, Einstellungen,
  Anzeige-Bestätigung, Anleitung, Skill Tree, Ende) unterdrückt und danach wieder
  hergestellt.
- **Maus-Sicherheit:** Klicks auf HUD-Flächen gehen nicht in die Spielwelt durch
  (`HUD.is_pointer_over_ui` in den Eingabepfaden; im Testprojekt mehrfach gesichert).

## 6. Rucksack und Platzierungs-UX – Verbesserungen

- **Rucksack (Drawer):** Tab 68 × 92, Panel 640 × 256 bei (76, 6), Wurzel-Höhe 264,
  Karten 146 × 190 (logisches Raster). Jede Karte zeigt Porträt, Name, **Rollenzeile**
  unter dem Namen (Ahsoka „Jedi · Nahkampf“, Anakin „Jedi · Sturm“, Klon-Soldat
  „Schnellfeuer“, Klon-Schwerer „Schwere Waffe“), Kosten in Credits, Kurzbeschreibung,
  Hotkey und Status („Bereit“, „Aktiv“, „Fehlt N“, „Gesperrt“ – Karten werden nie
  deaktiviert).
- **Öffnen/Schließen:** Öffnen per Hover über Tab/Panel mit Animation; Klick heftet an
  (`is_backpack_pinned()`), zweiter Klick löst. Der Hover-Bereich ist die Vereinigung aus
  sichtbarem Tab und Panel mit Toleranz; die Schließverzögerung beträgt 190 ms
  (`BACKPACK_CLOSE_DELAY_MS`) und wird bei Wiedereintritt abgebrochen – der Zeiger darf
  zwischen Symbol und Karten wandern, ohne dass der Rucksack zuklappt. Bei aktiver
  Auswahl/Anheftung ist Schließen gesperrt.
- **Kopfzeile:** Status-Pille („Bereit · Einheit wählen“, „Aktiv: Anakin Skywalker“,
  „Platziert“) plus „Schließen“ bzw. „Abbrechen“; Hinweiszeile unten erklärt den nächsten
  Schritt („Einheit anklicken, dann auf eine freie Schneefläche klicken.“ / „Freie
  Schneefläche anklicken zum Platzieren. Esc oder Rechtsklick bricht ab.“).
- **Platzierung:** Die Karte wird mit Goldrahmen und „✓ Aktiv“ markiert; über dem Feld
  erscheint die Platzierungsvorschau (Hologramm der Einheit, Reichweitenring, grün für
  gültig / rot für ungültig) nur über freiem Spielfeld – über HUD, Himmel oder außerhalb
  des Spielfelds wird sie ausgeblendet. Esc, Rechtsklick oder „Abbrechen“ heben die
  Auswahl zuverlässig auf; Klicks auf die UI lösen keine Bauaktion aus.
- **Geprüft:** Hover/Anheften/Schließen, Kartenstatus, Platzieren aller vier Einheiten,
  Abbruch per Esc/Rechtsklick, gültige/ungültige Vorschau (Screenshots
  `13_hud_rucksack.png`, `14_hud_platzierung.png`; Tests in `test_hud.gd`,
  `test_ui_ux_overhaul.gd`).

## 7. Skill Trees – Aufbau nach der Überarbeitung

Die radiale Grundstruktur mit zentralem Startknoten blieb erhalten und wurde gestalterisch
neu aufgebaut (`scripts/ui/skill_tree_panel.gd`):

- **Holo-Fenster „Konstellation“:** 1200 × 672 logisch, `WindowFrame`-Rahmen, Weltraum-
  Hintergrund (`SpaceBackdrop`) mit ruhiger Drift, Sternen und Planetenscheibe.
- **Startkern in der Mitte (`CANVAS_CENTER` 580, 264):** Porträt der Einheit im leuchtenden
  Ring (68 × 68), darüber die Marke **„START“**, darunter der Einheitenname; von hier gehen
  die drei Zweig-Bahnen aus. Alle 30 Slot-Positionen sind als blasse Hex-Sockel angedeutet,
  auch wenn noch keine Knoten sichtbar sind.
- **Drei Zweige je Einheit** mit eigener Farbe, eigenem Glyphen-Hex und eigener
  **Zweigplatte** (`BranchPlate`): Glasplatte mit Glyph, Name, Fortschrittsbalken, Ticks und
  Punkteanzeige („2 / 9 P.“). Die Platten stehen in der Kopfzeile des Baumfelds (zwei oben
  links nebeneinander, eine unten links) und überlappen weder Knoten noch Detailkarte
  (jetzt auch rechnerisch geprüft).
- **Knoten (`HoloNodeButton`, 100 × 48):** Hex-Kristall mit Farbkante, Glyphen-Wasserzeichen,
  Name (11 px, lange Einzelwörter 10 px), Kosten-Sockel, Stufen-Pips, Goldstern bei
  Capstone/Meister und Zustandsmarke unten links (Schloss, Diamant, Stern). Zustände:
  freigeschaltet (leuchtend, Goldstern), verfügbar (pulsierender Pfeil), gesperrt/zu wenig
  Punkte (gedimmt mit Schloss), verborgen (kein Button).
- **Verbindungen (`TreeCanvas`):** Kurven vom Kern zu den Einstiegen und zwischen Knoten;
  freigeschaltete Verbindungen leuchten mit Kernlinie, offene Wege sind animierte
  Strichlinien, Gabelungen zeigen beide möglichen Wege. Ringe, Ticks, Staub und Punkte
  bleiben dezent im Hintergrund.
- **Detailkarte (`Detail` + `DetailFrame`, 852/216/300 × 404):** Zeigt bei Hover/Fokus
  Stufe, Name, Zweig, Rolle, konkrete Werte („Reichweite +12 %“, „Feuerrate +5 %“),
  Kosten, Voraussetzung, Status, aktuellen Effekt, Obergrenzen und den nächsten Schritt.
  Ohne Hover erscheint die Legende „KONSTELLATION“ mit den nächsten Knoten je Zweig.
- **Fußzeile:** Tippzeile („Klicke einen leuchtenden Knoten an. Ab Stufe 2/3 gabelt sich
  jeder Zweig in zwei Wege.“), Reset-Knopf rechts („Skills zurücksetzen (40 Credits)“ bzw.
  „Keine Skills freigeschaltet“), Bestätigungszeile mit Schutz vor Fehlklicks.
- **Kopfzeile:** Einheitenname, Untertitel („Noch kein Zweig spezialisiert …“ oder
  Spezialisierung), Erfahrungsbalken mit „LEVEL x / 10“ und „XP bis Level …“, Skillpunkte
  als Diamant-Reihe, Schließen-Knopf.
- **Animationen:** Öffnen/Schließen per Tween, Knotenpulse, Fortschrittsbalken, Freischalt-
  Burst (Ring + Funken), Fehler-Toast („Zu wenig Skillpunkte …“), Zweigplatten-Puls.
- **Performance:** Hintergrund (12 Hz), Baumlinien (20 Hz) und Knotenpulse (30 Hz) zeichnen
  gedrosselt neu; Eingaben (Hover, Klick,Detailkarte) aktualisieren sofort. Siehe Punkt 10.
- **API/Geometrie:** Öffentliche Namen, Signale, Maße (Knoten 100 × 48, `SLOT_OFFSETS`,
  `CANVAS_CENTER`, Detail X/Y/W/H, `BRANCH_LABEL_POS/W`) sind unverändert bzw. nur die
  Position von Beschriftung 1 wurde korrigiert; alle Skill-Tests sind grün.

## 8. Individuelle Fähigkeiten und Fortschrittssysteme

- **Vier individuelle Bäume:** Ahsoka (Shien-Klinge, Machtwurf, Machtband), Anakin
  (Klingengewalt, Zornrausch, Machtbruch), Clone Trooper 501st (Jägerblick, Sturmfeuer,
  Kommando-Netz), Clone Trooper 212th (Sprenggeschütz, Ionensturm, Reaktor-Werkstatt) –
  insgesamt 120 Knoten, 4 × 3 Zweige × 10 Stufen, jeder Knoten mit eigenem Namen, eigener
  Beschreibung, Icon, Kosten und Voraussetzung (Tabelle: `docs/UNIT_SKILL_TREES.md` §3).
- **Gabelungen:** Ab x2 teilt sich jeder Zweig in zwei Wege (x3→x4→x5 oder x6→x7 sowie
  x8→x9→x10); Geschwisterpfade sind exklusiv, der abgewiesene Pfad wird ausgeblendet.
  Ein Meisterpfad kostet 9 Punkte.
- **Fortschritt pro Instanz:** Jede platzierte Einheit hat ein eigenes `TowerProgress`
  (eigene `uid`, XP, Level bis 10, Skillpunkte, freigeschaltete Knoten, nach 60/120/… XP
  ein Punkt). Zwei Ahsokas entwickeln sich unabhängig; Auswahl/Abwahl öffnet den Baum der
  jeweils ausgewählten Instanz. Verkauf/Neustart verwirft den Fortschritt des Turms.
- **Reset:** Nur mit Bestätigung und gegen 40 Credits; erstattet alle Punkte, nimmt alle
  Effekte (inkl. Auren) zurück und aktualisiert die Gameplay-Werte sofort. Andere Einheiten
  bleiben unberührt.
- **Wirkung:** Alle 120 Fähigkeiten sind durch `tests/test_skill_trees.gd` und
  `tests/test_skill_master.gd` mit Gameplay-Tests belegt (Wurf, Wirbel, Machtstoß/-beben,
  Ionen-Nova, Flächenladung, Schrapnell, Markierung, Auren, Ramp/Frenzy, Meisterstufen,
  Modell-Ausführung 1→3). In dieser Runde wurden keine Skill-Werte geändert.
- **Upgrade-System – ehrliche Einordnung:** Ein vom Skill Tree getrenntes „normales“
  Ausbau-Upgrade gibt es seit Runde 5 (Skill Tree 5.0 „Konstellation“) nicht mehr:
  `Tower.upgrade()`/`get_upgrade_info()` existieren nicht, `GameData.tower_stats()` liefert
  immer Basisstufe, und das Trupp-Panel hat keinen Upgrade-Knopf mehr. Der Skill Tree ist
  die Fortschrittsebene; ein zusätzliches Upgrade-System wurde in dieser Runde nicht neu
  erfunden, um das bestehende, getestete System und die Balance nicht zu verändern.
- **Kein Spielstand:** Laufende Schlachten und Skill-Fortschritt werden nicht gespeichert
  (es gibt kein Speichersystem für Schlachten); gespeichert werden nur die Einstellungen.

## 9. Behobene Bugs

| Bug | Ursache | Fix | Nachweis |
|---|---|---|---|
| Doppelter Klick-Sound auf Skill-Knoten | Control-Hook spielte `ui_click` zusätzlich zum Freischalt-/Fehler-Sound | Meta `eb_sfx_press` = "" auf `HoloNodeButton`; `AudioManager._on_control_pressed` bricht dann ab | 2 neue Audio-Tests grün |
| HUD-Tooltips blieben über Pause/Einstellungen/Anleitung/Skill Tree/Ende sichtbar | Tooltip-Zustand wurde beim Öffnen von Modals nicht unterdrückt | `HUD.set_modal_overlay(active)` + `Game._refresh_hud_modal_state()` in allen Modalwechseln | 2 neue Tests grün, Screenshots Pause/Ende |
| Zweig-Beschriftung 1 (z. B. „STURMFEUER“) lag unter der Detailkarte | `DETAIL_Y` wurde auf 216 verschoben, Label blieb bei Canvas (900, 112); Geometrie-Test verglich Canvas- gegen Panel-Koordinaten ohne `CANVAS_POS` | Label auf (240, 4) verschoben; Test rechnet Detailkarte in Canvas-Koordinaten um und prüft Label-gegen-Label | korrigierter Geometrie-Test grün, Screenshots 19–23 |
| Skill Tree ruckelte (≈ 23 fps bei 1920×1080) | Vollflächiger Hintergrund + Baumlinien + Knotenpulse redeten bei 60 Hz mit teuren Antialiasing-Polylinien und Hunderten Kreisen neu | Siehe Punkt 10 | Messläufe 42,8 → 11,3 ms/Frame |
| Anakin-Kleidung kaum lesbar (fast schwarz) | Sehr dunkle Materialwerte | Farbwerte in `build_anakin` aufgehellt | neues Belegbild `05_einheit_anakin.png` |

Nebenbei bestätigt (keine Fehler): Klicks auf das HUD fallen nicht in die Spielwelt durch, Esc/Rechtsklick brechen die Platzierung ab, der Rucksack bleibt beim Zeigerwechsel Tab ↔ Karten offen (190-ms-Verzögerung), Modell-Auswahl im Baum gehört immer zur ausgewählten Instanz.

## 10. Performance-Verbesserungen (1920 × 1080, Fenster, Profil Hoch)

**Gemessen** mit `tmp_work/perf_ui.gd` (gleiche Hauptszene, VSync für die Messung aus, `Engine.max_fps = 0`, Fenster 1920×1080):

| Szenario | vorher (Runde 10 Start) | nachher |
|---|---|---|
| Skill Tree offen (Leerlauf, 300 Frames) | 42,8 ms/Frame ≈ 23 fps | **11,3 ms ≈ 88 fps**, p95 19,1 ms, max 23,9 ms |
| Skill Tree öffnen (36 Frames) | – | 11,5 ms ≈ 87 fps |
| Skill Tree Hover/Detailkarte | – | 11,4 ms ≈ 88 fps |
| Skill Tree Freischalt-Burst (45 Frames) | – | 12,7 ms ≈ 79 fps |
| Gameplay-HUD mit Welle | 6,05 ms (Runde 9) | 6,55 ms ≈ 153 fps, p95 8,5 ms |
| Rucksack offen / Karten-Hover | – | 6,05 / 6,25 ms ≈ 160–165 fps |
| Gameplay nach Skill Tree | – | 5,40 ms ≈ 185 fps |
| Hauptmenü mit Planet | 4,84 ms | 5,08 ms ≈ 197 fps |

**Maßnahmen:**

1. **SpaceBackdrop (Skill Tree):** Hintergrund und Glow-Verteiler sind jetzt eingebettete `GradientTexture2D`-Quads statt hunderter `draw_circle`-Aufrufe; Milchstraßenband von 15 auf 9 Quads, Nebel von 2 auf 1 Quad je Nebel, Sterne von 300 auf 170 reduziert, eine große Planeten-Highlight-Fläche entfernt. (Erster Optimierungsschritt allein: 42,8 → 35,9 ms; der Rest kam aus Punkt 2/3.)
2. **TreeCanvas:** Breite Schein-Polylinien (13 px / 7 px) ohne Antialiasing, nur die dünne Kernlinie mit AA; offene Wege mit 8 statt 10 Strichen in einer Lage; Sockel ohne AA; Staub 110 → 72, Ring-Ticks reduziert.
3. **Redraw-Drosselung in `SkillTreePanel._process`:** Hintergrund/Rahmen ca. 12 Hz, Baumlinien ca. 20 Hz, Knotenpulse/XP/Pips/Zweigplatten ca. 30 Hz; Hover, Klick, Freischalten und Öffnen zeichnen sofort. Die langsamen Schleier-/Twinkle-Bewegungen wirken dadurch weiterhin ruhig, die Eingabe bleibt ohne Verzögerung.
4. **Keine neuen Allokationen/Node-Leaks:** Schleifenmessung 25× Skill Tree, 20× Pause, 10× Ende: Orphans ±0, Nodes +12 (die Statistik-Chips des zuletzt sichtbaren End-Overlays), RAM +2,7 MB; nach Schließen des Skill Trees wieder 5,4–6,1 ms im Gameplay.

**Grenzen:** Die Messung lief ohne VSync; im normalen Spiel ist VSync an (60 Hz). Die p95-Werte im Skill Tree (≈ 19 ms) liegen leicht über 16,7 ms, weil einzelne Redraw-Frames von Hintergrund und Baum zusammenfallen; der Durchschnitt bleibt deutlich unter 16,7 ms. Kein GPU-Timer im Detail ausgewertet – die Aussagen beziehen sich auf gemessene Frame-Abstände.

## 11. Tests und Qualitätssicherung

**Automatisiert (Headless, `EB_SETTINGS_PATH` getrennt):**

- **Vollständiger Lauf `tests/test_runner.gd`:** **395/395 Tests grün**, 36 Suiten, 0 Fehlschläge, Exit 0; keine `SCRIPT ERROR`/`ERROR:`-Zeilen im Log.
- **Neue Tests in dieser Runde:** `test_hud.gd::test_modal_overlay_state_suppresses_and_restores_tooltips`,
  `test_ui_ux_overhaul.gd::test_modal_overlays_suppress_hud_tooltips_and_restore_them`,
  `test_audio_system.gd::test_control_press_meta_can_delegate_or_replace_the_click_sound`,
  `test_audio_system.gd::test_skill_node_press_plays_exactly_one_feedback_sound`;
  `test_skill_trees.gd::test_panel_constellation_layout_no_overlaps` korrigiert (Canvas-/Panel-Raster) und um Label-gegen-Label-Prüfung erweitert. Skill-Suiten gezielt: 19/19 grün.
- **Smoke-Test (150 Frames, `--headless --quit-after 150 res://scenes/main.tscn`):** Exit 0, 0 Fehler-/Warnzeilen im Log.
- **Abgedeckte Funktionsbereiche (Automatik):** Menü/Navigation, Einstellungen/Speicherung,
  Audio-Einstellungen, Spielstart/-ende, Wellensteuerung, Tempo, Credits, Platzieren aller vier
  Einheiten, Auswahl/Abwahl, Verkauf, Rucksack-Zustandsmaschine, Skill-Tree-Zustände/Gabelungen/
  Reset, XP/Level, Audioereignisse, Sieg/Niederlage, Pause, HUD-Layout/Überlappungen, neue
  Tooltip-Unterdrückung. (Alle Suiten waren vor und nach den Änderungen grün.)

**Fenster-QA bei 1920 × 1080 (tatsächlich ausgeführt, Screenshots angesehen):**
24 Aufnahmen in `docs/screenshots/runde10_1920x1080/`; zusätzlich Audio-QA-Lauf mit 60 Ereignissen,
Slider-/Persistenz-/Gameplay-Mitschnitten und Performance-Läufe (siehe §1, §10). Geprüfte
Zustände: Hauptmenü, Weltübersicht, vier Einheiten, drei Gegner, Explosion, HUD ohne Rucksack,
Rucksack offen, Platzierung mit gültiger Vorschau, ausgewählte Einheit, laufende Welle (2
Aufnahmen), Pause, Skill Tree Start/Tooltip/Fortschritt/Fortschritt-Tooltip/Ahsoka, Sieg,
Niederlage.

**Nur im Code geprüft / nicht vollständig geprüft:**

- Keine Hörkontrolle (siehe Hinweis oben); Lautsprecherausgabe nicht vermessen.
- Andere Auflösungen (1280×720, 2560×1440) wurden in dieser Runde nicht als visuelle
  Testreihe durchlaufen; das Layout-Raster ist auflösungsunabhängig, Belege dafür stammen
  aus älteren Runden.
- Skill-Tree-Animationen wurden über Screenshots/Zeitmessungen, nicht als Video begutachtet.
- Eine manuelle Klick-durch-alles-Sitzung mit echten Klicks (statt Skriptsteuerung) fand nicht
  statt; die Zustandsübergänge sind durch Automatik-Tests und Skript-Fensterläufe belegt.

## 12. Offene Punkte

1. **Subjektive Audio-Qualität** (Mischung, Klangfarben, Loop-Nähte) ist nicht mit Ohren
   geprüft; eine Hörkontrolle steht aus. `event_tower_upgrade` bleibt als toter Eintrag.
2. **Skill-Tree-p95** liegt mit ca. 19 ms vereinzelt über einer 60-Hz-Framezeit; weitere
   Optimierung (z. B. statischer Backdrop-Cache) wäre möglich, der Durchschnitt liegt bei
   ca. 88 fps.
3. **Kein getrenntes Upgrade-System:** Seit Runde 5 gibt es nur den Skill Tree als
   Fortschrittsebene; falls wieder ein zusätzliches Ausbau-Upgrade gewünscht ist, wäre das
   eine neue Design-Entscheidung.
4. **Kein Speichern von Schlachten/Skill-Fortschritt** (unverändert; nur Einstellungen
   werden gespeichert).
5. **Endbildschirm-Statistikchips** bleiben nach dem Ausblenden bis zum nächsten Anzeigen im
   Baum (12 Nodes, kein Leak; Orphans 0).
6. **Kamera-Nahaufnahmen:** Die Einheiten-/Gegnerbilder zeigen die Modelle in der
   Spielwelt; für Ahsoka liegt der Eisblock seitlich im Vordergrund (Komposition, kein
   Darstellungsfehler).
7. **Kein Git-Commit/Push** (Auftrag): alle Änderungen sind uncommitted.

## Screenshots (alle 1920 × 1080, `docs/screenshots/runde10_1920x1080/`)

| Datei | Inhalt |
|---|---|
| `01_hauptmenue_planet.png` | Hauptmenü mit Planet, Sternenzerstörer, Jägern |
| `02_welt_echo_base.png` | Spielwelt-Übersicht Echo Base (ohne HUD) |
| `04_einheit_ahsoka.png` | Ahsoka Tano mit Doppel-Lichtschwert |
| `05_einheit_anakin.png` | Anakin Skywalker (aufgehellte Kleidung) |
| `06_einheit_clone_501.png` | Clone Trooper 501st |
| `07_einheit_clone_212.png` | Clone Trooper 212th (schwerer Blaster) |
| `08_gegner_sturmtruppler.png` | Sturmtruppler auf der Eisstraße |
| `09_gegner_atst.png` | AT-ST |
| `10_gegner_atat.png` | AT-AT |
| `11_effekt_explosion.png` | Artillerie-Explosion, Treffer, Schadenszahl |
| `12_hud_gameplay.png` | Neues HUD im Spiel (Rucksack geschlossen) |
| `13_hud_rucksack.png` | Rucksack offen mit vier Karten und Rollenzeilen |
| `14_hud_platzierung.png` | Aktive Platzierung: Karte „Aktiv“, grüne Vorschau |
| `15_hud_einheit_ausgewaehlt.png` | Ausgewählte Einheit mit Trupp-Karte und Aktionen |
| `16_gefecht_effekte.png`, `17_gefecht_effekte_2.png` | Laufende Welle mit Gefecht |
| `18_pause.png` | Pausenmenü |
| `19_skilltree_start.png` | Skill Tree 501st, Startzustand mit Zweigplatten |
| `20_skilltree_tooltip.png` | Knoten-Tooltip/Detailkarte |
| `21_skilltree_fortschritt.png`, `22_skilltree_fortschritt_tooltip.png` | Freigeschalteter Pfad |
| `23_skilltree_ahsoka.png` | Skill Tree Ahsoka (andere Farbwelt) |
| `24_sieg.png`, `25_niederlage.png` | Sieg- und Niederlage-Overlay |

(Hinweis: Die Nummernfolge lässt 03 bewusst frei. Alle Dateien wurden mit `IMG.save_png` aus `root.get_texture().get_image()` im rahmenlosen 1920×1080-Fenster erzeugt; der Ordner enthält zusätzlich eine `.gdignore`, damit Godot die Belege nicht importiert.)

## Geänderte Dateien dieser Runde (Auszug)

- `scripts/ui/hud.gd`, `scripts/ui/hud_chrome.gd` (neu), `scripts/ui/ui_style.gd`
- `scripts/ui/skill_tree_panel.gd`, `scripts/game/game.gd`
- `scripts/audio/audio_manager.gd`, `scripts/entities/char_models.gd`
- `tests/test_hud.gd`, `tests/test_ui_ux_overhaul.gd`, `tests/test_audio_system.gd`,
  `tests/test_skill_trees.gd`
- Dokumentation: diese Datei, `AGENTS.md`, `PROJECT_STATUS.md`, `docs/UI_UX_OVERHAUL.md`,
  `docs/UNIT_SKILL_TREES.md`, `docs/AUDIO_SYSTEM.md`, `docs/PERFORMANCE_AUDIT.md`,
  `docs/VISUAL_QUALITY_AUDIT.md`.
- Temporäre Skripte/Logs/Aufnahmen lagen in `tmp_work/` und wurden vollständig gelöscht.
