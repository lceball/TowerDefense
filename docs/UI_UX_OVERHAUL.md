# UI/UX-Overhaul – Ingame-HUD, Einsatzrucksack und neue Oberflächen

Stand: 24.12.2026 · Godot 4.8 · Teil des Projekts **Star Fight** (Hoth / Echo Base)

Dieses Dokument beschreibt den vollständigen Neuaufbau der Ingame-Benutzeroberfläche:
Konzept, Designsystem, HUD, interaktiven Einsatzrucksack, Platzierungsablauf, weitere
Oberflächen, Tests, echten Fensterlauf und bekannte Einschränkungen. Gameplay, Spielwerte,
Einheiten, Gegner, Wellen, Placement-Regeln, Economy, Kamera und Spielbalance blieben
unverändert.

---

## 1. Ziel und Ergebnis

Die alte Oberfläche (dauerhaft sichtbares Bau-Dock unten links mit vier breiten Karten,
zweigeteilte Docks, alte Symbole als Unicode-Zeichen) wurde vollständig ersetzt durch:

- ein neues **Sci-Fi-Kommandoraster** mit fokussierter Informationshierarchie,
- einen **interaktiven Einsatzrucksack** unten links, der kompakt geschlossen ist und sich
  per Maus-Hover öffnet,
- ein **strukturiertes Trupp-Panel** für die ausgewählte Einheit (Porträt, Stufe, echte Werte,
  Upgrade, Verkauf),
- ein **neues Pausenmenü** mit „Spiel verlassen“, eine **neue Boss-Leiste** mit
  Schadensschatten und Impuls sowie **neue Sieg-/Niederlagebildschirme** mit Statistiken,
- ein zentrales Designsystem aus Tokens, Styleboxen, prozeduralen Vektor-Icons und
  Vektorporträts der vier Einheiten.

Alle Bedienfunktionen der alten Oberfläche sind erhalten. Die vier Einheiten
`clone_trooper`, `clone_heavy`, `ahsoka`, `anakin` bleiben exakt die bestehenden.

**Runde 2 (24.12.2026):** Auf Wunsch wurde das Einstellungsrad aus dem HUD entfernt
(Einstellungen laufen über das Pausenmenü, P oder Esc) und HUD und Rucksack wurden noch
einmal benutzerfreundlicher und intuitiver gestaltet. Die Abschnitte 2–12 beschreiben den
Stand nach Runde 2; §13 fasst die Änderungen der Runde 2 gegenüber Runde 1 zusammen.

---

## 2. UI-Konzept und Anordnung (logisches Raster 1280×720)

Die Oberfläche ist auf das 16:9-Raster 1280×720 ausgelegt und skaliert über `canvas_items` /
`expand` auf 1920×1080, 2560×1440 usw. Alle Docks nutzen Anker, Container und feste
Maximalbreiten; die Spielfeldmitte bleibt frei.

| Bereich | Position | Inhalt |
|---|---|---|
| Kommandozeile | oben links | Credits, Leben, Welle, Gegner, Türme (mit Icons) + kompakte Icon-Leiste (Ton, Ansicht zurücksetzen, Pause, Hilfe), abgetrennt durch eine Trennlinie; kein Einstellungsrad |
| Phasen-Chip | oben mittig in der Lücke zwischen Kommandozeile und rechter Spalte | z. B. „Bereit · Nächste Welle 1: Aufklärung“, „Autostart · Welle 2 … beginnt in 5.0 s“; dynamisch zentriert und auf Überlappung geprüft |
| Wellensteuerung | rechte Spalte oben | Wellenname, Zustands-Chip („Bereit“ / „Läuft“), großer Startknopf, Wellenfortschritt (segmented bar + Prozent), Hinweis auf nächsten Startbonus, Tempo 1×–4×, Autostart |
| Trupp-Panel | rechte Spalte direkt unter der Wellensteuerung | ausgewählte Einheit mit Porträt, Sternen/Stufe, aktueller Ausbaustufe, Werte-Raster, Fähigkeit, Upgrade- und Verkaufsknopf (nur bei Auswahl); im Leerzustand kompakte Anleitung ohne tote Knöpfe |
| Einsatzrucksack | unten links | geschlossen: kompakter Tab 70×96; geöffnet: Panel 576×225 mit Status-Pille, Kopfknopf (Abbrechen/Schließen), vier Einheitenkarten 132×156 und Hinweiszeile |
| Hilfe-Panel | oben links unter der Kommandozeile (392 px breit) | „Steuerung & Hilfe“ mit Rucksack-, Wellen-/Ansicht- und Tastenübersicht, Esc schließt |
| Boss-Leiste | oben mittig unterhalb der Chips | Name/Werte, Prozentanzeige, segmentierter Lebensbalken mit nachlaufendem Schadensschatten und kurzem Impuls |
| Toast | oben mittig | kurze Meldungen (Fehler, Credits, Platzierung, Wellen, Boss) |
| Kamera-Hinweis | unten rechts | dunkle Glas-Pille mit „Ziehen: drehen · Rechts ziehen: verschieben · Rad: zoomen · 0: zurücksetzen“ |
| Pause-Chip | oben mittig | „Pausiert“ (nicht doppelt im Pausenmenü) |
| End-Overlay | vollflächig, abgedunkelt | Sieg/Niederlage mit Emblem, Titel, Text, Statistik-Chips (2 Spalten) und zwei Aktionen |

Der Editierabstand zum Fensterrand beträgt 12 px (logisch). Panels, die nicht gebraucht
werden (Hilfe, Boss, Rucksack-Panel, End-Overlay), sind ausgeblendet und kosten keine
Zeichenarbeit.

---

## 3. Designsystem

### 3.1 Tokens und Styleboxen (`scripts/ui/ui_style.gd`, `scripts/ui/glass_stylebox.gd`)

Alle bisherigen Tokens bleiben gültig. Neu hinzugekommen sind Sci-Fi-Tokens und
wiederverwendbare Stylebox-Funktionen:

- Farben: `HOLO` (`#5fd6ff`), `HOLO_BRIGHT`, `HOLO_SOFT`, `HOLO_DEEP`, `AMBER`, `ROSE`,
  `MINT`, `BACKPACK_LOCK_TEXT`, HUD-Flächen (`HUD_TOP`, `HUD_BOTTOM`, `HUD_BORDER`,
  `HUD_BORDER_STRONG`, `HUD_SHADOW`, `HUD_INSET_BG`, `HUD_INSET_BORDER`), `HUD_CARD_TOP`,
  `HUD_CARD_BOTTOM`.
- `GlassStyleBox` kann nun Ecken anschrägen (`chamfer`, `chamfer_mask` als Bitmaske:
  1 oben links, 2 oben rechts, 4 unten rechts, 8 unten links). Standard 0 bleibt rund.
- Stylebox-Funktionen: `hud_panel_box(accent, cut, mask)`, `hud_inset_box(accent, active)`,
  `holo_button_box(kind, hover, disabled, active)` (primary, wave, upgrade, danger, ghost,
  neutral), `holo_segment_box`, `autostart_button_box` (nutzt exakt `AUTO_ON_BORDER` /
  `SPEED_BORDER`), `backpack_tab_box`, `backpack_drawer_box`, `unit_card_box(accent, hover,
  selected, insufficient)`, `end_stat_box`, `holo_sheet_box`, `holo_boss_box`.
- Buttons nutzen weiter `UIStyle.apply_button` und `UIStyle.attach_motion` (dezente
  Hover-/Klickbewegung, achsenparallel, auch bei pausiertem Spiel über
  `ignore_time_scale`).

### 3.2 Prozedurale Komponenten

- **`scripts/ui/ui_icon.gd` (`UIIcon`)**: zeichnet Vektor-Icons in `_draw()`
  (Backpack, Credits, Leben, Welle, Gegner, Türme, Ton an/aus, Ansicht zurücksetzen, Pause,
  Hilfe, Einstellungen, Upgrade, Verkauf, Autostart, Tempo, Häkchen, Stern, Schließen,
  Trupp, Boss, Uhr, Info, Chevron). Keine Unicode-Symbole, keine Fotodateien.
- **`scripts/ui/unit_portrait.gd` (`UnitPortrait`)**: stilisierte Vektorporträts der vier
  Einheiten mit eigenen Tint-Farben (Klon-Soldat `#3b8cff`, Klon-Schwerer `#ff9a2e`,
  Ahsoka `#4fe3c1`, Anakin `#4f8cff`), verwendbar in Karten und Trupp-Panel.

### 3.3 Typografie

| Element | Größe (logisch) |
|---|---|
| KPI-Werte | 20 px |
| Wellenname | 17 px |
| Wellenbutton | 15 px |
| Einheitenname/Kosten | 13 px |
| Fließtext / Beschreibung | ≥ 13 px (Kartenbeschreibung 11 px als Beschriftung) |
| Status, Tastenkapsel, KPI-Beschriftung | 11 px |

Keine Schrift unter 11 px. Kontraste: heller Text auf dunklem Glas; Zustände werden nie nur
über Farbe transportiert, sondern zusätzlich über Text und/oder Symbol.

---

## 4. Haupt-HUD

Datei: `scripts/ui/hud.gd` (vollständig neu geschrieben). Öffentliche Getter und Texte
blieben erhalten, damit bestehende Gameplay- und Testschnittstellen weiter funktionieren.

### 4.1 Kommandozeile
- Fünf Module nebeneinander: Credits, Leben, Welle (z. B. `0 / 10`), Gegner, Türme.
  Jedes Modul hat ein Vektor-Icon, eine 11-px-Beschriftung und einen 20-px-Wert.
- Wertänderungen aktualisieren Text nur bei Änderung und starten eine kurze Puls-Rückmeldung
  (kein Dauer-Update statischer Labels).
- Icon-Leiste (durch eine feine Trennlinie von den Kennzahlen getrennt): Ton (Icon wechselt
  zwischen `sound`/`sound_off`, Farbe/Alpha zeigt stumm), Ansicht zurücksetzen, Pause, Hilfe.
  Ein Einstellungsrad gibt es im HUD nicht mehr; der Pause-Knopf führt zum Pausenmenü mit
  „Einstellungen“ (Tooltip „Pausenmenü (Einstellungen, Neustart, Beenden)“). Tooltips
  bleiben erhalten.

### 4.2 Wellensteuerung
- Großer Wellenbutton (Tooltip „Welle starten (Leertaste)“), gesperrt während einer Welle;
  Zustands-Chip „Bereit“ / „Läuft“.
- Segmentierter Fortschrittsbalken (`HudProgressBar`) mit Prozentwert; Infozeile zeigt
  „Nächste: … · Startbonus N Credits“ bzw. „Gegner erscheinen: x / y · Wellenname“.
- Tempo 1×–4× als Segmentschalter mit klarer Aktivmarkierung (`holo_segment_box`).
- Autostart-Schalter mit Kasten, Häkchen-Icon, Text „Autostart“, Status „Ein“/„Aus“ und
  Rahmenfarbe `AUTO_ON_BORDER`.

### 4.3 Trupp-Panel (ausgewählte Einheit)
- Zeigt Porträt, Name, Sterne und Stufe (`★★☆ · Stufe 2 / 3`), aktuelle Ausbaustufe
  (z. B. „Doppelschütze“), ein Raster mit echten Werten: Schaden, Reichweite, Feuerrate,
  Abschüsse, Verkauf; optionale Zeilen nur bei tatsächlich vorhandenen Daten:
  - **Leben** nur, wenn der Einheitentyp einen Wert `hp`, `health` oder `max_health` besitzt
    (keine künstlichen Daten),
  - **Fläche / Tempo / Ionenbonus** als Fähigkeitszeile, wenn vorhanden.
- Upgrade- und Verkaufsknopf behalten ihre bisherigen Texte und deaktivieren sich korrekt
  (z. B. „Maximale Stufe erreicht“).
- Die beiden Aktionsknöpfe sind nur bei ausgewählter Einheit sichtbar; im Leerzustand bleibt
  das Panel kompakt (109 px statt 184 px hoch) und zeigt keine toten Knöpfe. Die Kopfzeile
  lädt mit „Turm anklicken“ ein.
- Im Leerzustand: „Kein Trupp gewählt“ mit `TOWER_IDLE_TEXT` und ausgeblendeten (weiterhin
  deaktivierten) Knöpfen.

### 4.4 Boss-Leiste
- `show_boss_bar(title, ratio)` blendet die Leiste zentriert oben ein (Fade 0,20 s).
- `update_boss_bar(title, ratio)`: Hauptbalken und Prozent springen sofort auf den neuen
  Wert; bei Schaden läuft ein heller Schadensschatten (Ghost-Balken) nach 0,08 s Verzögerung
  in 0,55 s kubisch auf den neuen Wert, dazu ein kurzer Aufhellungsimpuls (0,24 s).
- Die Leiste ist höchstens 600 px breit (logisch) und kollidiert nicht mit Kommandozeile,
  Wellensteuerung oder Toast.

### 4.5 Benachrichtigungen, Tooltips, Hilfe
- Ein einziger Toast oben mittig (1,7 s, Fade), für Fehler, Credits, Platzierung, Wellen und
  Boss. Kein Stapel, keine Überdeckung der Docks.
- Tooltips der Karten zeigen weiter „Name bauen – Taste X“ bzw. „… – nicht verfügbar“ und
  werden über `set_show_tooltips` global geschaltet; der Rucksack-Tab hat bewusst keinen
  Tooltip, damit beim Öffnen nichts das Panel überlagert.
- Hilfe-Panel („Steuerung & Hilfe“, 392 px, ab y = 76) erklärt in vier Abschnitten Rucksack
  (Hover, Anheften, „Abbrechen“), Turm, Wellen & Ansicht sowie Tasten & Pause und nennt den
  Weg zu den Einstellungen (Pausenmenü bzw. P). Es endet bei 389 px Höhe (y = 465) und
  überlappt damit auch bei offenem Rucksack (Panel ab y = 478) nicht. Esc schließt zuerst
  Hilfe, dann Auswahl, dann Pause (bestehende Reihenfolge bleibt).

### 4.6 Sieg- und Niederlagebildschirm
- Vollflächiges, abgedunkeltes Overlay; Panel mit `holo_sheet_box` (Sieg grün, Niederlage
  rot), Emblem, Eyebrow, Titel, Text und 2-spaltigem Statistik-Raster.
- Bestehende Texte exakt erhalten:
  - Sieg: „SCHLACHT GEWONNEN“, „Echo Base hält!“, „Der AT-AT liegt im Schnee. Die Schlacht
    von Hoth ist gewonnen – 10 von 10 Wellen abgewehrt, N Leben übrig.“
  - Niederlage: „SCHLACHT VERLOREN“, „Echo Base gefallen“, „Die imperiale Armee hat den
    Eingang gestürmt. Du hast Welle 3 von 10 erreicht.“
  - Buttons: „Neue Schlacht“ (fokussiert) und „Hauptmenü“.
- Statistik-Chips mit Icons: „Wellen 10 / 10“ bzw. „Erreichte Welle 3 / 10“,
  „Leben übrig N“ (Sieg), „Erhaltene Credits +N“, „Abschüsse N“ (wenn > 0, sonst
  „Türme im Einsatz N“, wenn > 0).
- Einblendanimation: Overlay-Fade 0,22 s, Panel-Scale 0,965 → 1,0 und Fade 0,24–0,30 s
  (über `ignore_time_scale`, funktioniert also auch bei Spielende).

---

## 5. Interaktiver Einsatzrucksack

### 5.1 Geschlossener Zustand
- Fester Tab unten links (70×96 logisch, 12 px Rand), zeigt Rucksack-Icon, „RUCKSACK“,
  Trennlinie, Status-LED (pulsierend, dezent) und „4 EINH.“.
- Kein dauerhaftes Bau-Dock; nur der Tab ist sichtbar und blockiert Klicks.
- Das Panel darunter ist unsichtbar und aus dem Layout genommen.

### 5.2 Öffnen per Hover
- Die HUD-`_process` prüft pro Frame nur zwei Rechtecke (Tab und – falls sichtbar – Panel,
  jeweils 8 px Toleranz). Kein Dauer-Tween, kein permanenter Prozessaufwand im Panel.
- Öffnen: Panel fährt von `x = 52` auf `x = 78` (relativ zum Rucksack-Root, `y = 6`) und
  blendet in 0,16 s ein (Cubic Out); die vier Karten erscheinen gestaffelt (0,028 s Versatz,
  0,15 s Fade).
- Der Tab wechselt auf den aktiven Hologramm-Stil, die LED auf `HOLO_BRIGHT`.
- Zusätzlich öffnet `mouse_entered` auf dem Tab sofort; `mouse_entered` auf dem Panel setzt
  einen laufenden Schließtimer zurück.
- **Anheften per Klick:** Ein Klick auf den Tab (bei geschlossenem oder hover-geöffnetem
  Rucksack) heftet ihn an (`_backpack_pinned`). Angeheftet bleibt er offen, auch wenn die
  Maus ihn verlässt; die Status-Pille zeigt „ANGEHEFTET · BLEIBT OFFEN“. Ein zweiter Klick
  auf den Tab löst die Anheftung wieder (danach schließt er beim Verlassen normal). Der Tab
  hat weiterhin bewusst keinen Tooltip.

### 5.3 Zusammenhängender Hover-Bereich und Schließen
- Hover-Bereich = sichtbarer Tab ∪ sichtbares Panel, jeweils um 8 px erweitert. Dadurch
  überlappen die Bereiche in der Lücke (Tab endet bei x=82, Panel beginnt bei x=90) und es
  gibt keine „tote Zone“ beim Wechsel vom Symbol ins Panel.
- Verlässt die Maus den Bereich, startet eine **Schließverzögerung von 190 ms**
  (`BACKPACK_CLOSE_DELAY_MS = 190`, Anforderung 150–250 ms). Erst danach beginnt das
  Schließen (Fade 0,12 s + Herausfahren 0,14 s, Sine In).
- Wiedereintritt in den Bereich während der Verzögerung setzt den Timer auf 0 und bricht das
  Schließen ab; während der Schließanimation öffnet ein erneuter Eintritt sofort wieder.
- Kein Flattern: Zustandswechsel werden nur bei echten Wechseln protokolliert; bei Maus im
  Bereich bleibt der Zustand stabil.
- **Kopfknopf:** Im offenen Panel sitzt rechts oben ein kleiner Knopf. Ohne Auswahl heißt er
  „Schließen“ und schließt den Rucksack sofort (auch angeheftet). Solange der Zeiger danach
  im alten Panelbereich steht, öffnet der Hover nicht sofort wieder (`_suppress_hover_open`);
  erst nach Verlassen und erneutem Betreten des Bereichs öffnet Hover wieder.

### 5.4 Vier Einheitenkarten (genau die bestehenden vier)
Reihenfolge: Klon-Soldat, Klon-Schwerer, Ahsoka Tano, Anakin Skywalker. Jede Karte (132×156,
Innenabstand 7 px):
- eigenes Vektorporträt (38 px) mit Einheiten-Tint,
- Name (13 px, umbruchfähig, z. B. „Klon-Soldat“, „Anakin Skywalker“),
- tatsächliche Platzierungskosten in voller Breite („60 / 110 / 120 / 130 Credits“, 14 px,
  Farbe `CREDITS`),
- Kurzbeschreibung aus `GameData.tower(type)["desc"]` (12 px statt bisher 11 px),
- Fußzeile: Tastenkapsel (1–4, aktualisierbar über `set_hotkey_labels`) und Statuszeile
  rechts: **„Bereit“** (grün), **„Fehlt N“** (amber, z. B. „Fehlt 40“), **„Gesperrt“** (grau,
  Alpha 0,58) oder **„Aktiv“** (gelber Akzentrahmen, Häkchen-Icon).

Karten sind nie deaktiviert: Auch bei zu wenig Credits bleibt die Karte anklickbar und
liefert die bestehende Fehlermeldung „Nicht genug Credits für …“ sowie die genaue
Fehlbetrags-Anzeige. Das ersetzt die alte, rein optische Deaktivierung.

### 5.5 Auswahl und Platzierungsmodus
- Klick auf eine Karte sendet das bestehende Signal `build_type_selected(type)`; die
  Spiellogik bleibt in `scripts/game/game.gd`. Der bestehende Ablauf
  `_on_build_type_requested` → `_refresh_build_state` → `HUD.set_build_state` bleibt intakt.
- Auswahl: Karte mit gelbem Rand (`ACCENT`), Glow und „Aktiv“; die Vorschau in der
  Spielwelt nutzt das bestehende `placement_preview` (grün/rot, Reichweitenring,
  Mindestreichweite bei Jedi) und folgt der Maus wie bisher. Esc und Rechtsklick brechen ab
  und blenden die Vorschau sofort aus.
- **Abbrechen im Panel:** Bei aktiver Auswahl wird der Kopfknopf zu „Abbrechen“ (Tooltip
  „Auswahl aufheben (Esc)“); er sendet `build_type_selected` mit der gewählten Einheit, was
  im bestehenden `Game`-Pfad dieselbe Wirkung hat wie ein zweiter Klick auf die Karte
  (Vorschau weg, Zustand `cancelled`). Rechtsklick und Esc bleiben unverändert.
- **Status-Pille und Hinweiszeile:** Die Pille im Panel-Kopf zeigt farbig und mit Text den
  Zustand: „BEREIT · EINHEIT WÄHLEN“, „AKTIV · KLON-SOLDAT“, „PLATZIERT · KLON-SOLDAT“
  (während der 420-ms-Bestätigung, auch wenn die Auswahl bestehen bleibt), „AUSWAHL
  AUFGEHOBEN“ oder „ANGEHEFTET · BLEIBT OFFEN“. Darunter erklärt eine Hinweiszeile (11 px,
  Info-Icon, an „Hinweise anzeigen“ gekoppelt) den nächsten Schritt, z. B. „Freie
  Schneefläche anklicken zum Platzieren. Esc oder Rechtsklick bricht ab.“
- Solange eine Einheit ausgewählt ist, bleibt der Rucksack geöffnet und sperrt das
  Schließen (Zustand `placing`), auch wenn die Maus ins Spielfeld fährt. Das Spielfeld
  bleibt bedienbar, weil nur die sichtbaren HUD-Rechtecke Klicks abfangen.
- Nach erfolgreicher Platzierung meldet `Game` dies über `hud.notify_tower_placed()`:
  Zustand `placed` (420 ms Bestätigungsphase, Panel-Puls), Status-Pille „PLATZIERT · NAME“.
  - Bleibt die Auswahl bestehen (genug Credits), geht es danach zurück in `placing`, der
    Rucksack bleibt offen.
  - Wird die Auswahl wegen zu geringen Guthabens aufgehoben, bleibt der Rucksack noch bis
    zum Ablauf der Verzögerung sichtbar und schließt dann außerhalb des Bereichs.
- Kein UI-Klick platziert einen Turm: `is_pointer_over_ui` prüft weiter alle sichtbaren
  Blocker (Kommandozeile, Wellensteuerung, Trupp-Panel, Rucksack-Tab, offenes Rucksack-Panel,
  Hilfe-Panel). HUD-Buttons haben `MOUSE_FILTER_STOP`, rein dekorative Elemente
  `MOUSE_FILTER_IGNORE`, damit keine Eingaben verloren gehen.

### 5.6 Zustandsverwaltung
Zustände: `closed`, `open`, `unit_selected`, `placing`, `placed`, `cancelled`.
Die Historie ist über `get_backpack_state_history()` abfragbar (Start immer `closed`).
Neue Methoden (Auszug):
`is_backpack_open()`, `is_backpack_pinned()`, `get_backpack_panel()`, `get_backpack_tab()`,
`get_backpack_tab_button()`, `get_backpack_action_button()`, `get_backpack_status_text()`,
`get_backpack_hint_text()`, `is_backpack_hint_visible()`, `get_backpack_close_delay_ms()`,
`get_card_affordability_text(type)`, `notify_tower_placed()`,
`set_backpack_pointer_override(point)`, `clear_backpack_pointer_override()`,
`debug_update_pointer(point, now_ms)`.

Zusätzlich gilt: Angeheftet (`_backpack_pinned`) oder mit aktiver Auswahl schließt der
Rucksack nie automatisch; nur „Schließen“, der zweite Tab-Klick (löst die Anheftung, danach
normale Hover-Verzögerung), Esc/Rechtsklick (Auswahl aufheben) oder das Verlassen ohne
Anheftung/Auswahl führen zum Schließen.

---

## 6. Integration in das Spiel (`scripts/game/game.gd`)

Die Gameplay-Logik wurde nicht umgebaut; nur UI-Andockpunkte kamen hinzu:

- **Schlachtstatistik:** `_battle_credits_earned` (Summe aller positiven
  Guthabenänderungen seit Schlachtstart), `_battle_kills` (in `_credit_kill`), Anzahl
  gebauter Türme. Sie werden in `_reset_world`/`start_new_game` genullt und in
  `_finish_battle` als `{credits_earned, kills, towers}` an `show_end_overlay` übergeben.
- **Trupp-Panel:** `_refresh_tower_dock` baut zusätzlich ein strukturiertes Info-Dictionary
  (`type`, `name`, `level`, `max_level`, `stars`, `upgrade_name`, `damage`, `range`,
  `fire_rate`, `kills`, `sell`, `ability`, optional `health`) und reicht es an
  `hud.show_tower_selection(info, upgrade_text, upgrade_enabled, sell_text, sell_enabled)`.
  Das alte HTML bleibt unter `info["html"]` für bestehende Tests und
  `get_tower_info_text()` erhalten.
- **Platzierung:** `place_tower_at` ruft nach erfolgreichem Bau `hud.notify_tower_placed()`
  vor `_refresh_build_state()` auf. Ein zweiter Kartenklick hebt die Auswahl auf und blendet
  die Vorschau sofort aus (`_on_build_type_requested`).
- **Pause:** `pause_menu.quit_pressed` ist mit `_on_quit_pressed` verbunden (geordnetes
  Beenden wie bisher, `auto_accept_quit = false`).
- **Endbildschirm:** `show_end_overlay(victory, wave, lives, stats)`; die Buttons sind mit
  den bestehenden Neustart-/Hauptmenü-Pfaden verbunden.

Nicht verändert: `GameData`-Werte, Gegner, Wellen, Platzierungsregeln, Schadensberechnung,
Ziele, Projektile, Upgrade-/Verkaufskosten, Kamera, Level, Balance.

---

## 7. Pausemenü, Einstellungen und weitere Oberflächen

- **`scripts/ui/pause_menu.gd`** vollständig neu: Sci-Fi-Sheet mit Emblem, Titel „Pause“,
  Untertitel „Die Schlacht ist angehalten.“, Zustands-Chip „HALT“. Buttons im 2er-Raster:
  „Weiter“ (primär, volle Breite), „Einstellungen“, „Hilfe & Anleitung“, „Neue Schlacht“,
  „Zum Hauptmenü“ und neu „Spiel verlassen“ (rot, eigene Zeile). Jeder Button hat ein
  Vektor-Icon, Hover-/Fokus-/Gedrückt-Zustände; Öffnen mit Scale-/Fade-Animation.
  Esc setzt fort (`resume_pressed`), `quit_pressed` beendet geordnet.
- **Einstellungen:** Das bestehende `SettingsPanel` wurde nicht neu geschrieben, da es die
  Bedienbarkeit bereits containerbasiert und vollständig unterstützt. Es öffnet aus dem
  neuen Pausenmenü unverändert mit allen 8 Tabs (Anzeige, Grafikqualität, Erweiterte Grafik,
  Sound, Steuerung, Kamera, Gameplay, Barrierefreiheit), Vorschau, Zurück und Übernehmen,
  Anzeige-Bestätigungsdialog sowie Speichern/Laden. Alle Funktionen und die bestehende
  Testabdeckung bleiben erhalten.
- **Handbuch** und **Hauptmenü/Kampagne** blieben strukturell unverändert und nutzen
  weiterhin das gemeinsame Theme.

---

## 8. Eingabe, Responsive Layout und Performance

- **Eingabe:** UI nutzt ausschließlich native Godot-Controls. HUD-Wurzel und Docks haben
  `MOUSE_FILTER_STOP` (Buttons fangen Klicks ab), Deko `MOUSE_FILTER_IGNORE`. Die
  Game-Eingabe prüft `hud.is_pointer_over_ui(pos)` vor Kamera-Drag, Weltklick und
  Platzierung. Esc/Rechtsklick-Abbruch, Tasten 1–4, U, Leertaste, A, +/−, M, P bleiben
  unverändert. Keine doppelten Klickpfade: Karten lösen nur `pressed` aus; die Platzierung
  läuft weiterhin ausschließlich über den bestehenden Weltklick-Pfad.
- **Layout:** Anker und Container statt fester Bildschirmkoordinaten; der Rucksack-Root ist
  unten links verankert (208 px hoch, 622 px breit), das Panel liegt darin bei (78, 14).
  Die rechte Spalte ist 304 px breit, die Kommandozeile wächst mit ihren Modulen. Der
  Phasen-Chip wird bei Größenänderung neu in der Lücke zentriert; Chips blenden sich aus,
  wenn kein Platz ist.
- **Performance:** Im Ruhezustand keine laufenden Animationen außer der dezenten
  LED-Pulsanimation (nur Alpha eines 5×5-Rechtecks); keine Shader, keine neuen Texturen,
  keine pro Frame erzeugten Nodes/Materialien. Icons/Porträts zeichnen einmalig in
  `_draw()`. Hover-Prüfung: zwei Rechteck-Tests pro Frame. Schließen nutzt einen einzigen
  Tween. Karten- und Panel-Styles werden nur bei Zustandswechsel gesetzt.

---

## 9. Tests

### 9.1 Neue Suite `tests/test_ui_ux_overhaul.gd` (16 Tests)

1. Geschlossener Zustand kompakt, vier Karten verborgen, Icons ohne Unicode.
2. Öffnen per Hover, Panel voll sichtbar, vier Karten mit echten Daten, Porträts, Kosten,
   Status „Bereit“, Schließverzögerung im Bereich 150–250 ms.
3. Wechsel vom Tab durch die Lücke ins Panel und in den Kopfbereich: bleibt offen, kein
   Zustandsflattern.
4. Schließen mit Verzögerung: 110 ms nach Verlassen noch offen, ~250 ms Schließen gestartet,
   Wiedereintritt bricht ab und setzt den Timer zurück, danach sauber geschlossen,
   Zustandshistorie `closed → open → closed`, erneutes Öffnen funktioniert.
5. Auswahl aller vier Einheiten per Karte (Akzentrahmen, „Aktiv“, Häkchen, Vorschau, nur
   eine markiert, zweiter Klick hebt auf) und per Hotkey 1–4 (öffnet Rucksack), Historie
   enthält `unit_selected`, `placing`, `cancelled`.
6. Zu wenig Credits: „Fehlt 40 / 90 / 100 / 110“, Karten anklickbar, Toast, kein Bau, keine
   Kosten, Esc bricht ab.
7. Platzierungsmodus: Rucksack bleibt bei Maus im Spielfeld offen; Rechtsklick bricht ab;
   Schließen nach Verzögerung/Animation; Esc-Abbruch; sauberer Normalmodus.
8. Erfolgreiche Platzierung: exakte Kosten, Auswahl aufgehoben bei 0 Credits, Zustand
   `placed`, Schließen danach; mit genug Credits bleibt Auswahl/`placing` und Rucksack nach
   520 ms offen.
9. Trupp-Panel: echte Werte, keine „Leben“-Zeile ohne HP, Upgrade (Stufe 2: Schaden 13.5,
   Reichweite 144, Verkauf +78, Knopftexte), Verkauf +78, Leerzustand.
10. Boss-Leiste: Name, 100 %, sofortiger Hauptwert bei Schaden, Ghost-Balken läuft nach,
    Impuls klingt ab, Ausblenden räumt auf.
11. Sieg/Niederlage: gehaltene Texte, echte Credits (430), Abschüsse (3), „Türme im Einsatz“
    bei 0 Abschüssen, 2-Spalten-Raster, Neustart setzt alles zurück, Hauptmenü-Knopf.
12. Wellensteuerung/Tempo/Autostart im neuen Layout (Button, Zustand „Läuft“, Balken,
    Segment-Aktivierung, Autostart „Ein“/„Aus“, Rahmenfarben).
13. Komponenten/Styles: alle 24 Icon-Arten, 4 Porträts, Zeichnen ohne Fehler, Chamfer,
    Button-/Karten-/End-/Sheet-/Boss-Styleboxen, `AUTO_ON_BORDER`/`SPEED_BORDER`/`HOLO`.
14. (Runde 2) Einstellungsrad entfernt: `get_icon_button("settings") == null`, vier
    verbleibende Icon-Knöpfe, Pause-Knopf → Pausenmenü → „Einstellungen“ öffnet das Fenster,
    Zurück setzt die Schlacht fort.
15. (Runde 2) Rucksack anheften per Tab-Klick (bleibt offen, wenn die Maus ihn verlässt),
    „Schließen“ (öffnet im alten Panelbereich nicht sofort wieder), „Abbrechen“-Knopf,
    Status-Pille und Hinweiszeile in allen Zuständen inkl. „PLATZIERT“-Bestätigung.
16. (Runde 2) Layout/Führung: Hilfe-Panel und offener Rucksack überlappen nicht (auch im
    720er-Raster), Karten 132×156 mit Kosten 14 px/Beschreibung 12 px ohne Überlauf,
    Trupp-Leerzustand kompakt (≤ 120 px) ohne Aktionsknöpfe, Knöpfe erscheinen mit der
    Turmauswahl und verschwinden nach dem Abwählen.

### 9.2 Angepasste bestehende Tests (veraltete Erwartungen an absichtlich ersetztes UI)

- `tests/test_hud.gd`: Icon-Prüfungen über `get_icon_kind`/`get_icon_color` statt
  Unicode-Text; Kartengröße `BACKPACK_CARD_W/H` (Runde 2: 132×156) statt 178×112;
  Statistikzeile „RW/Schaden“ entfällt zugunsten Porträt + Status;
  Karten-Deaktivierung/Alpha 0,48 ersetzt durch „Fehlt N“/„Gesperrt"/Alpha 0,58 und
  „Aktiv“; Schriftgrößen an das neue Raster angepasst (Runde 2: Name 13, Kosten 14,
  Beschreibung 12, Status 11 px); Hilfe-Icon und Rucksack-Startzustand; in Runde 2 die
  Zahnrad-Prüfung durch „Einstellungsrad entfernt“ ersetzt und „keine toten Aktionsknöpfe
  im Leerzustand“ ergänzt.
- `tests/test_game_scene.gd`: Baukarten liefern weiter Name, Kosten, Beschreibung, jetzt
  zusätzlich Status „Bereit“; bei 20 Credits sind Karten nicht deaktiviert, sondern zeigen
  „Fehlt 40/90/100/110“ und Alpha 1,0. In Runde 2 öffnet der Einstellungs-Test die
  Einstellungen über Pause-Knopf → Pausenmenü → „Einstellungen“ (vorher direkt über das
  entfernte Zahnrad).
- `tests/test_ui_overhaul.gd`: Klick-Schutz öffnet den Rucksack vorher und prüft Karten-,
  Panel- und Statistikflächen; Layouttest prüft 4 geschlossene bzw. 5 offene Blocker,
  Karteninhalt innerhalb der Karte/Panel (inkl. Anakin-Namensumbruch), Tab-Größe,
  Kamera-Hinweis/Toast/Boss/Chips/Hilfe ohne Überlappung; Pause-Test prüft zusätzlich
  „Spiel verlassen“, die Signalverbindung, den neuen Pause-Tooltip und dass kein
  Einstellungsrad mehr existiert.

Keine bestehende Prüfung wurde gelöscht oder abgeschwächt; alle übrigen Suiten liefen
unverändert grün.

### 9.3 Ergebnisse

- Runde 1: neue Suite 13/13, betroffene Suiten 61/61, voller Lauf 362/362 (34 Suiten).
- Runde 2: neue Suite **16/16 grün** (13 Tests aus Runde 1 + 3 neue). Die vier betroffenen
  Suiten zusammen: 64 Tests; nach einer Korrektur im neuen Test selbst (Stichwort „heftet
  ihn an“ statt „anheft“) grün.
- Vollständiger Headless-Lauf (24.12.2026, Runde 2, nach den letzten Änderungen an
  `hud.gd`, `game.gd` und den Tests): **365 Tests in 34 Suiten, 365 bestanden,
  0 fehlgeschlagen**, Exit 0.
- Headless-Smoke (`--quit-after 150`, `EB_SETTINGS_PATH` auf eine Temp-Datei), Runde 2:
  Exit 0, 0 Fehlerzeilen im Log.

---

## 10. Echter Fensterlauf (2560×1440)

### 10.1 Aufbau und Ehrlichkeit zur Methode

- Godot 4.8, Forward+, D3D12, NVIDIA RTX 4070, gerendertes Fenster **2560×1440**.
- Die Auflösung wurde über eine QA-Einstellungsdatei (`tmp_work/qa_settings.cfg`,
  `graphics.resolution = "2560x1440"`, `display_mode = "window"`) und `EB_SETTINGS_PATH`
  gesetzt; die echte `user://settings.cfg` des Nutzers blieb unberührt und wurde weder
  gelesen noch verändert.
- Der Treiber (`tmp_work/ui_qa_driver.gd`, nach der QA gelöscht) startete die echte
  Hauptszene `scenes/main.tscn` und führte die Schritte in Echtzeit aus.
- **Mausinteraktion:** Der OS-Cursor wurde mit `Input.warp_mouse` auf die physische
  Fensterposition bewegt (logische Koordinaten × 2,0 für das 2560×1440-Fenster); zusätzlich
  wurden Mausbewegungen, Klicks und Tasten als lokale Viewport-Ereignisse
  (`root.push_input(event, true)`, logische Koordinaten) durch die echte
  Godot-Eingabepipeline geschickt, damit GUI-Hover, Buttons, `_input`,
  `_unhandled_input` und die HUD-Hover-Abfrage (`get_viewport().get_mouse_position()`) real
  reagieren. Nach jeder Bewegung wartet der Treiber, bis die gemeldete Mausposition
  höchstens 4 px vom Ziel entfernt ist (sonst sendet er die Bewegung erneut, max. 450 ms).
  Ohne Warp bleibt der Viewport-Mauszeiger an der alten Position: Hover öffnet dann nicht
  und die Platzierungsvorschau folgt nicht. Das ist **keine** Handbewegung eines Menschen
  und kein Makro auf Betriebssystem-Ebene, sondern eine skriptgesteuerte
  Fensterinteraktion. Das HUD nutzte dabei **keinen** Test-Override
  (`set_backpack_pointer_override`/`debug_update_pointer` waren nicht aktiv).
- Screenshots wurden direkt aus dem gerenderten Fenster-Viewport gelesen
  (`root.get_texture().get_image()`) und als PNG mit 2560×1440 gespeichert; die Bildgröße
  wurde bei jeder Aufnahme geprüft.

### 10.2 Ablauf (alle Schritte im selben Lauf)

1. Hauptmenü → per Klick „Spiel starten“ → Kampagne → Hoth → Echo Base → Schlacht startet.
2. Rucksack geschlossen (kompakter Tab), Hover auf Tab → öffnet mit Status-Pille „BEREIT ·
   EINHEIT WÄHLEN“ und Hinweiszeile; Maus durch die Lücke auf die Klon-Soldat-Karte → bleibt
   offen. Im selben Lauf geprüft: kein Einstellungsrad, vier Icon-Knöpfe, Trupp-Leerzustand
   ohne Aktionsknöpfe.
3. Klick auf den Tab → angeheftet („ANGEHEFTET · BLEIBT OFFEN“); Maus ins Spielfeld → bleibt
   offen; Klick auf „Schließen“ → Panel zu, und es bleibt zu, solange die Maus im Spielfeld
   steht. Erneuter Hover öffnet wieder (nicht angeheftet).
4. Klon-Soldat per Klick auswählen („AKTIV · KLON-SOLDAT“, Kopfknopf „Abbrechen“) → grüne
   Platzierungsvorschau → Linksklick auf freie Schneefläche platziert (Credits 200 → 140,
   Zustand `placed`, Pille „PLATZIERT · KLON-SOLDAT“).
5. Maus ins Spielfeld bei aktiver Auswahl → Rucksack bleibt offen; Rechtsklick bricht ab
   (`cancelled`), nach Verlassen schließt er mit Verzögerung; geschlossener Tab blockiert
   nur sich selbst.
6. Klon-Schwerer (Esc), Ahsoka (rote Vorschau auf der Straße, Abbruch per Klick auf
   „Abbrechen“ im Rucksack-Kopf) und Anakin (Esc) auswählen; Rucksack öffnet jeweils per
   Hover erneut.
7. Turm anklicken → Trupp-Panel mit „Upgrade“ und „Verkaufen“; Upgrade per Klick (Stufe 2,
   140 → 70 Credits); Verkaufen per Klick (+78 → 148 Credits, kompakter Leerzustand).
8. Welle per Klick starten, Tempo 2× per Klick; Boss-Leiste für die Sichtprüfung per HUD-API
   eingeblendet und auf 69 % aktualisiert; Hilfe per Klick öffnen und schließen.
9. Pause per Klick → Pausenmenü; „Einstellungen“ per Klick öffnen (einziger HUD-Weg zum
   Einstellungsfenster), per Esc schließen; „Neue Schlacht“ per Klick → Credits 200, Welle
   0/10, Türme 0.
10. Kurze echte Welle 1 (Klon-Soldat gebaut, Tempo 4×, Welle gestartet, bis Wellenende
    gewartet: 40 erhaltene Credits, 10 Leben übrig, 1 Turm) → `_finish_battle(true)` →
    Sieg-Overlay mit echten Schlachtwerten („Erhaltene Credits +40“); „Neue Schlacht“ per
    Klick → Reset.
11. Niederlage-Overlay für die Sichtprüfung mit Beispielwerten (`show_end_overlay(false, 3,
    0, {credits_earned: 286, kills: 14, towers: 3})`) eingeblendet; „Hauptmenü“ per Klick
    → zurück im Hauptmenü.

Ergebnis des finalen Laufs der Runde 2 (24.12.2026, 00:24 Uhr): **0 Fehler im QA-Treiber**,
26 Screenshots, Laufzeit 49,9 s, Exit 0. Gemessene Werte: Bildschirm und Fenster 2560×1440,
sichtbarer UI-Raster 1280×720, Fenster fokussiert; echte Welle 1 bei 4× nach 7750 ms beendet
mit 180 Credits, 10 Leben, 0 Abschüssen; Sieg-Chips „Erhaltene Credits +40“, „Türme im
Einsatz 1“, „Leben übrig 10“.

Der erste Runde-2-Lauf hatte 1 Fehler: Direkt nach der Platzierung zeigte die Status-Pille
„AKTIV“ statt „PLATZIERT“, weil `set_build_state` den Panel-Kopf sofort nach `placed`
erneut aktualisierte. Behoben in `_update_backpack_header` (die Pille zeigt während der
420-ms-Bestätigung „PLATZIERT · NAME“); der zweite Lauf hatte 0 Fehler, und alle 26
Screenshots stammen aus diesem zweiten Lauf. Frühere Läufe der Runde 1 dienten der
Fehlersuche: falsche Fensterauflösung (das Spiel setzt beim Start die Standardeinstellung
1360×860 und überschreibt `window_set_size`, deshalb die QA-Einstellungsdatei), falscher
Erwartungswert für den Verkaufswert (78 statt 96), synthetische Hover-Timing-Kante (der
Treiber wartet jetzt auf den Öffnungszustand) und fehlende Vorschauen in 04/10 (ohne Warp
blieb der Viewport-Mauszeiger an der alten Position; jetzt Warp mit Positionsprüfung).

### 10.3 Screenshots (`docs/screenshots/ui_ux_overhaul_2560x1440/`, 26 PNG, je 2560×1440)

| Datei | Inhalt |
|---|---|
| `00_main_menu_2560x1440.png` | Hauptmenü mit neuem Designsystem-Theme |
| `01_hud_geschlossen_2560x1440.png` | HUD im Ruhezustand, Rucksack kompakt geschlossen |
| `02_rucksack_geoeffnet_2560x1440.png` | Rucksack nach Hover geöffnet: Status-Pille, „Schließen“, vier größere Karten, Hinweiszeile |
| `03_rucksack_panel_hover_2560x1440.png` | Maus auf Klon-Soldat-Karte, Rucksack bleibt offen |
| `03b_rucksack_angeheftet_2560x1440.png` | Per Tab-Klick angeheftet („ANGEHEFTET · BLEIBT OFFEN“), Maus im Spielfeld |
| `04_platzierungsvorschau_gueltig_2560x1440.png` | Auswahl + grüne Vorschau + Reichweitenring, Pille „AKTIV“, Knopf „Abbrechen“ |
| `05_einheit_platziert_2560x1440.png` | Einheit platziert: Pille „PLATZIERT · KLON-SOLDAT“, Hinweis auf nächste Fläche |
| `06_platzierung_abgebrochen_2560x1440.png` | Rechtsklick-Abbruch, Zustand `cancelled` |
| `07_nach_schliessen_kompakt_2560x1440.png` | Nach Schließverzögerung wieder kompakt |
| `08_klon_schwerer_ausgewaehlt_2560x1440.png` | Klon-Schwerer markiert, Vorschau |
| `09_ahsoka_ausgewaehlt_2560x1440.png` | Ahsoka markiert, Vorschau |
| `10_ahsoka_vorschau_ungueltig_2560x1440.png` | Rote Vorschau auf der Straße, Pille „AKTIV · AHSOKA TANO“, Knopf „Abbrechen“ |
| `11_anakin_ausgewaehlt_2560x1440.png` | Anakin markiert, Vorschau |
| `12_turm_ausgewaehlt_2560x1440.png` | Trupp-Panel mit echtem Turm (Stufe 1), Upgrade/Verkaufen sichtbar |
| `13_turm_aufgewertet_2560x1440.png` | Stufe 2, neue Werte, Upgrade deaktiviert |
| `14_turm_verkauft_2560x1440.png` | Nach Verkauf: kompakter Leerzustand ohne Aktionsknöpfe, Toast |
| `15_welle_laeuft_tempo2_2560x1440.png` | Welle 1 läuft, Tempo 2×, Fortschritt |
| `16_boss_leiste_schaden_2560x1440.png` | Boss-Leiste bei 69 % mit Schadensschatten (per HUD-API) |
| `17_hilfe_panel_2560x1440.png` | Überarbeitetes Hilfe-Panel (Rucksack, Wellen & Ansicht, Tasten & Pause) |
| `18_pausenmenue_2560x1440.png` | Neues Pausenmenü inkl. „Spiel verlassen“ |
| `19_einstellungen_aus_pause_2560x1440.png` | Bestehende Einstellungen aus dem Pausenmenü |
| `20_neustart_2560x1440.png` | Neustart über Pausenmenü (200 Credits, Welle 0/10) |
| `21_welle_1_verlauf_2560x1440.png` | Echte Welle 1 beendet, Vorbereitung Welle 2 |
| `22_sieg_2560x1440.png` | Sieg-Overlay nach echter Welle 1 mit echten Statistiken |
| `23_niederlage_2560x1440.png` | Niederlage-Overlay (Beispielwerte, per HUD-API für Sichtprüfung) |
| `24_zurueck_im_hauptmenue_2560x1440.png` | Zurück im Hauptmenü über den Endbildschirm |

Sichtprüfung (Motive aller Aufnahmen als downskalierte Vorschauen 1280×720 betrachtet):
Panels, Karten, Buttons und Texte liegen vollständig im Bild, nichts überlappt oder wird
abgeschnitten. Runde 1: 01, 04, 10 und 22 aus dem Runde-1-Lauf einzeln geprüft (kompakter
Tab, grüne Vorschau mit Reichweitenring, rote Vorschau auf der Straße, dunkler
Kamera-Hinweis, kein Tab-Tooltip, Sieg-Chips). Runde 2 (aus dem finalen Lauf): 01, 02, 03,
03b, 04, 05, 10, 12, 14, 17 und 18 geprüft: kein Einstellungsrad in der Kommandozeile,
kompakter Trupp-Leerzustand, Rucksack mit Status-Pille, Kopfknopf und Hinweiszeile (02),
angehefteter Zustand mit Maus im Spielfeld (03b), grüne Vorschau mit „AKTIV · KLON-SOLDAT“
und „Abbrechen“ (04), „PLATZIERT · KLON-SOLDAT“ nach dem Bau (05), rote Vorschau auf der
Straße (10), Trupp-Panel mit Knöpfen (12), kompakter Leerzustand nach Verkauf (14),
Hilfe-Panel mit vier Abschnitten (17), unverändertes Pausenmenü (18). Drei Mängel aus der
ersten Sichtprüfung (Runde 1) wurden behoben und neu aufgenommen:
1. Der Kamera-Hinweis unten rechts war auf hellem Schnee zu kontrastarm; er ist jetzt eine
   dunkle Glas-Pille mit helleren Texten.
2. Der automatische Tooltip des Rucksack-Tabs überlagerte beim Öffnen kurz das Panel; der
   Tab hat jetzt keinen Tooltip mehr (die Beschriftung „RUCKSACK“ und die Hilfe erklären
   ihn ausreichend).
3. Zusätzlich behoben: Der Name „Anakin Skywalker“ brach in der Karte auf drei Zeilen um und
   lief unten aus der Karte; Porträt, Innenabstand und Zeilenabstand wurden angepasst, alle
   vier Karten passen vollständig hinein (Runde 2: 132×156, Porträt 38 px, Innenabstand
   7 px).

---

## 11. Bekannte Einschränkungen

- **Keine Gameplay-Videoaufnahme:** Auf dem System ist kein `ffmpeg`/Screencapture-Werkzeug
  verfügbar, und der Godot-Movie-Writer wurde nicht eingesetzt. Es liegt daher kein Clip
  vor; die Belegung erfolgt über 26 Screenshots und das QA-Protokoll.
- **Keine Audioaufnahme** des Fensterlaufs (nicht Teil dieses Auftrags; das Soundsystem
  blieb unverändert und ist in `docs/AUDIO_SYSTEM.md` dokumentiert).
- **Sichtprüfung nur bei 2560×1440** gemäß Auftrag. Das Layout nutzt Anker/Container und
  wird zusätzlich headless bei 1280×720-Breite (quadratische Headless-Fläche 1280×1280)
  geprüft; eine Screenshot-Reihe bei 1280×720, 1920×1080 u. a. wurde nicht erstellt.
- **Fenster-QA-Steuerung:** Skriptgesteuerte Maus (OS-Warp mit Positionsprüfung + lokale
  Viewport-Ereignisse), keine manuelle Bedienung mit physischer Hand. Die OS-Maus wurde
  dabei tatsächlich bewegt; ein Nutzer, der parallel die Maus führt, würde den Lauf stören.
  Timing-Flakes im Treiber wurden durch Warten auf Öffnungszustand und Mausposition
  beseitigt; der finale Lauf hatte 0 Fehler. Der erste Runde-2-Lauf hatte 1 Fehler, der
  eine echte UI-Ungenauigkeit aufdeckte (Status-Pille direkt nach der Platzierung wurde
  von `set_build_state` überschrieben); er wurde in `hud.gd` behoben und im finalen Lauf
  bestätigt. Die Runde-2-Funktionen (Anheften, „Schließen“, „Abbrechen“) wurden sowohl in
  den Headless-Tests als auch einmalig im echten Fenster per Maus geprüft.
- **Beispielwerte für zwei Sichtprüfungen:** Die Boss-Leiste und der Niederlagebildschirm
  wurden für die Screenshots per HUD-API mit plausiblen Werten eingeblendet (Boss 69 %,
  Niederlage Welle 3, 286 Credits, 14 Abschüsse, 3 Türme). Der Sieg-Bildschirm entstand
  dagegen aus einer echten Welle 1 mit echten Werte (40 Credits, 10 Leben, 1 Turm).
- **Phasen-Chip bei sehr langem Autostart-Text:** Der Chip wird dynamisch in der Lücke
  zwischen Kommandozeile und rechter Spalte zentriert und bei Platzmangel ausgeblendet
  (`_place_top_badge`). Extrem schmale Fenster unterhalb des 16:9-Rasters wurden nicht
  visuell geprüft.
- **Headless-Layouttest** verwendet eine quadratische Viewport-Fläche (1280×1280); geprüft
  werden Breiten, Anker und relative Abstände. Die 16:9-Darstellung belegen die
  Fenster-Screenshots.
- Die echte `user://settings.cfg` des Nutzers wurde nicht angefasst; QA und Tests nutzten
  `EB_SETTINGS_PATH`.

---

## 12. Dateien

**Neu:**
- `scripts/ui/ui_icon.gd` – prozedurale Vektor-Icons (`UIIcon`)
- `scripts/ui/unit_portrait.gd` – Vektorporträts der vier Einheiten (`UnitPortrait`)
- `tests/test_ui_ux_overhaul.gd` – 13 neue UI/UX-/Rucksack-Tests (Runde 2: 16)
- `docs/UI_UX_OVERHAUL.md` – dieses Dokument
- `docs/screenshots/ui_ux_overhaul_2560x1440/` – 25 Screenshots aus Runde 1, nach Runde 2
  neu aufgenommen: 26 Screenshots, 2560×1440

**Überarbeitet:**
- `scripts/ui/hud.gd` – komplettes neues HUD inkl. Rucksack, Trupp-Panel, Boss, End-Overlay
  (Runde 2: Einstellungsrad entfernt, Trupp-Leerzustand kompakt, Rucksack 576×225 mit
  Status-Pille, Kopfknopf, Hinweiszeile und Anheften)
- `scripts/ui/pause_menu.gd` – neues Pausenmenü inkl. „Spiel verlassen“
- `scripts/ui/ui_style.gd` – Sci-Fi-Tokens und Stylebox-Funktionen
- `scripts/ui/glass_stylebox.gd` – abgeschrägte Ecken
- `scripts/game/game.gd` – Schlachtstatistik, strukturierte Trupp-Infos, Rucksack-Hooks,
  Pause-Quit, sofortiges Ausblenden der Vorschau beim Abwählen (Runde 2: Verbindung zu
  `hud.settings_pressed` entfernt)
- `tests/test_hud.gd`, `tests/test_game_scene.gd`, `tests/test_ui_overhaul.gd` – gezielte
  Anpassung veralteter Erwartungen an das ersetzte UI
- `PROJECT_STATUS.md`, `AGENTS.md` (UI-Regeln) – Fortschreibung

**Sicherung vor der Runde:** `$TEMP/eb_backup_pre_ui_overhaul/` (Skripte, Tests, Szenen,
Doku, `project.godot`, `AGENTS.md`, `PROJECT_STATUS.md`; liegt außerhalb des Projekts).

---

## 13. Runde 2 – Überarbeitung (24.12.2026)

- **Einstellungsrad entfernt:** Der Zahnrad-Knopf in der Kommandozeile und das Signal
  `HUD.settings_pressed` sind gelöscht; `Game` verbindet nur noch den Pause-Knopf. Die
  Einstellungen öffnen über Pausenmenü → „Einstellungen“ (im Fensterlauf per Maus geprüft),
  weiterhin über P (direkt), Esc ohne Auswahl und im Hauptmenü. Der Pause-Tooltip nennt den
  Weg: „Pausenmenü (Einstellungen, Neustart, Beenden)“.
- **HUD aufgeräumt:** Trennlinie zwischen Kennzahlen und Icon-Leiste; Trupp-Panel im
  Leerzustand nur 109 px hoch (vorher 184 px) und ohne tote Upgrade-/Verkaufen-Knöpfe
  (sie erscheinen mit der Turmauswahl), Kopfhinweis „Turm anklicken“; Tooltip des
  Wellenbuttons „Welle starten (Leertaste)“; Hilfe-Panel überarbeitet (vier Abschnitte,
  392 px breit, y = 76, 389 px hoch) und überlappt auch bei offenem Rucksack nicht; der
  Rucksack-Tab hat weiterhin keinen Tooltip.
- **Rucksack überarbeitet:** Panel 576×225 (vorher 532×194), Karten 132×156 (vorher
  120×142), Porträt 38 px, Kosten 14 px, Beschreibung 12 px, Innenabstand 7 px;
  Status-Pille mit Farbpunkt und Text; Kopfknopf „Abbrechen“ (bei Auswahl) bzw. „Schließen“;
  Hinweiszeile mit dem nächsten Schritt; Anheften per Klick auf den Tab, zweiter Klick löst
  die Anheftung; nach „Schließen“ öffnet Hover im alten Panelbereich nicht sofort wieder;
  „PLATZIERT · NAME“ bleibt während der 420-ms-Bestätigung sichtbar.
- **Tests und Doku:** drei neue Tests in `test_ui_ux_overhaul.gd` (13 → 16), bestehende
  Erwartungen an das entfernte Zahnrad und den neuen Pause-Tooltip angepasst;
  vollständiger Lauf **365/365 grün** (34 Suiten), Smoke-Test Exit 0; Fenster-QA mit 26
  Screenshots und 0 Fehlern; `PROJECT_STATUS.md` und `AGENTS.md` (§5a) fortgeschrieben.

---

## 14. Phase-2-Erweiterungen im HUD (26.12.2026)

Die Phase-2-Systeme sind in das bestehende Hologramm-HUD integriert (Details:
`docs/PHASE_2_GAMEPLAY_OVERHAUL.md`, Screenshots:
`docs/screenshots/phase2_gameplay_1920x1080/`):

- **Einsatzlage-Panel** links oben (x = 12, y = 76, Breite 318, in `_blockers`):
  Primärziel, Missionstext, sieben Missionsziele mit `✓` / `○` / `✗` und Fortschritt
  („4 / 12 schwere Gegner“), Zähler „x / 7“, Routen mit Farbpunkt, Gegnerzahl und
  Bedrohungsstufe (`hoch` ab 13, `mittel` ab 6, `gering` ab 1, `frei`) sowie
  Ereigniszeile. Aktualisierung ereignisgesteuert (`_refresh_situation`), die
  Ereignis-Restzeit im 0,1-s-Raster über `HUD.set_situation_event_text` (leichtes
  Label-Update, kein Panel-Neuaufbau).
- **Wellensteuerung:** Routenvorschau `Routen: …` in Klartext + Farbe
  (`HUD.set_wave_preview` / `get_wave_routes_text`).
- **Vorbereitungsfenster** oben mittig (Breite 436, y = 74, `PrepWindow`, in `_blockers`):
  Kopf „VORBEREITUNG“ + Countdown „Start in x.x s“ bzw. „Manuell starten“,
  Zusammenfassung der abgeschlossenen Welle (Abschlussbonus, Basis-Leben, besiegte
  Gegner gesamt), Vorschau der nächsten Welle (Gegner, Routen farbig, Besonderheiten,
  Boss/Elite), großer grüner Startknopf „Welle N starten“, Hinweiszeile. Kein
  Vollbildmenü; Spielwelt bleibt sichtbar. API: `show_prep_window`, 
  `update_prep_countdown`, `hide_prep_window`, `is_prep_window_visible`,
  `get_prep_start_button`, `get_autostart_button`.
- **Event-Banner** oben mittig (y = 84): Icon, Titel, Beschreibung, Status
  `Warnung · x.x s` / `Aktiv · x.x s`; rot für nachteilige, grün für vorteilhafte
  Ereignisse. `show_event_banner`, `update_event_banner_status`, `hide_event_banner`.
- **Phasen-Badge:** dunkler Hintergrund (`UIStyle.phase_badge_box`, 86 % Deckkraft,
  Holo-Rahmen) statt des zu hellen Inset-Box-Stils; Schriftgröße wird in
  `_layout_top_badges` automatisch auf die Lücke zwischen Kommandozeile und rechter
  Spalte verkleinert (12 → min. 9 px). Der vollständige Text bleibt in
  `get_phase_badge_text()` erhalten.
- **Toasts:** im Vorbereitungsfenster y = 470 (unter dem Panel); ein beim Öffnen
  laufender Toast wird mit neuer Position neu gestartet, damit kein alter Tween die
  Position zurückzieht.
- **End-Overlay:** zusätzliche Chips „Ziele x / y“, „Wertung S/A/B/C“, „Medaillen n“
  und ein zweispaltiges Zielraster („MISSIONSZIELE“, ✓ erfüllt / ✗ verfehlt); Panel
  bleibt bei 7/7 Zielen vollständig im 1280×720-Layout (geprüft bei 1920×1080).
- **Routen auf der Karte:** farbige Pfosten/Pfeile/Schilder je Route, farbige
  Alarmringe entlang der Pfade passend zur Gegnerzahl der Welle.
- **QA 1920×1080:** 11 Screenshots, alle gesichtet; gefundene Mängel (Badge-Kontrast/
  Überlauf, Toast-Überlappung mit der Boss-Vorschau, veraltete Ereignis-Restzeit)
  behoben und mit Regressionstests in `test_prep_window.gd` bzw.
  `test_dynamic_events.gd` abgesichert.

---

## 15. Runde 3 – Komplette Oberflächenüberarbeitung „Frostline / Echo Base Field Terminal“ (26.12.2026)

Ziel: Das HUD war zu groß und unübersichtlich; alle Oberflächen (Hauptmenü, Levelauswahl,
HUD, Pausenmenü, Guide, Bestätigungsdialoge, Einstellungen) wurden auf eine gemeinsame,
kompakte Designsprache gebracht. Spiel-Logik, Daten, Balance, Level, Einheiten und
Gegnertypen sind unverändert; alle öffentlichen APIs, Signale, Node-Namen, Texte und
Bedienfunktionen bleiben erhalten.

- **Designsystem (`scripts/ui/ui_style.gd`, `glass_stylebox.gd`):** neue Tokens `EMBER`
  (`#f5d142`), `ICE` (`#8fd8ff`), `MOSS`, `PLATE_*`, `SIGNAL_INK`; neue Bausteine
  `command_panel_box`, `tag_box`, `command_button_box` (signal/primary/wave/skill/danger/
  ghost/quiet), `roster_card_box`, `nav_tab_box`; optionale Scanlinien in `GlassStyleBox`.
  Alle `holo_*`-, `hud_*`- und `backpack_*`-Boxen neu gestaltet (dunkle Platten, abgeschrägte
  Ecken, haarfeine Frostlinien, Ember-Akzent). Legacy-Tokens und Test-Verträge in
  `ui_style.gd` bleiben unverändert. Pause-Badge jetzt ebenfalls abgeschrägt.
- **HUD kompakt (logisch 1280×720):** Außenrand 10 px; Kennzahlen-Dock, Einsatzlage
  (224 px, standardmäßig eingeklappt mit „Details ▾“ / „Zuklappen ▴“ und neuen Gettern
  `is_situation_expanded`, `set_situation_expanded`, `get_situation_toggle_button`),
  Wellen-Dock (236 px; Titel + State-Tag in einer Zeile, 32-px-Startknopf, 5-px-Balken,
  einzeilige Fußzeile mit 1×–4× und Autostart), Trupp-Dock (236 px; Leerzustand einzeilig,
  aktiv mit 42-px-Porträt, kompaktem Werteraster und Skill/Verkaufen nebeneinander),
  Hilfe (336 px, 11 px Text) und Rucksack (516×186, Karten 118×122, Porträt 24 px,
  Kosten 12 px, Beschreibung 10 px). Blocker: geschlossen 5, Rucksack offen 6, Prep sichtbar 6,
  Hilfe +1; keine Überlappungen (Tests grün). Boss-Leiste 420 px, Event-Banner 360 px;
  bei aktiver Boss-Leiste rutscht das Event-Banner automatisch darunter. End-Overlay 520 px
  mit kompakterem Raster.
- **Hauptmenü:** linke Marke (Kicker, STAR/FIGHT, Subtitle, Chip-Tags, Lead) und rechte
  Kommando-Platte (328 px, Ember-Primärbutton „Spiel starten“, ruhige Aktionszeilen mit
  Icons, Trenner vor „Spiel beenden“). Texte, Signale und Gradient-Farben unverändert.
- **Levelauswahl:** Planetenkarte 700×270 (Bild 212, CTA unten bündig), Einsatzkarten
  544×144 als 2×3-Datenblätter (Bild 176×112 links, Einsatz-Nr + Status-Chip, Name,
  2-zeilige Beschreibung, Schwierigkeit + Fortschritt, Chevron), linksbündiger Kopf mit
  Ember-Regel, Zähler-Tag rechts, `OpsGrid`-Hintergrund. Alle Texte/Zähler erhalten.
- **Einstellungen:** Platte 920×752 (im 1280×720-Viewport auf 684 px Höhe begrenzt),
  Tab-Leiste 178 px mit Nummern 01–08 und Gruppenüberschriften (Darstellung, Audio,
  Steuerung, Spiel), aktive Zeile in Ember; kompakte Zeilen (13/10 px), Selects 200 px,
  Slider 200 px, Key-Buttons ≥112 px, Footer mit Ghost-Buttons und Ember-Übernehmen;
  „Aktuelle Schlacht verlassen“ als Insets-Panel. Alle TABS, Panes, Getter und Texte erhalten.
- **Pausenmenü (380 px, Ember-Sheet), Guide (Ember-Sheet, neue Abschnittsköpfe mit
  Ember-Tick, 12/11 px Text), Bestätigungsdialog (408 px):** kompaktere Aktionslisten,
  gleiche Ember-/Signal-Hierarchie, gleiche Texte und Button-IDs.
- **Tests:** `test_hud.gd` (Typografie/kompakte Größen) und `test_ui_ux_overhaul.gd`
  (Rucksackmaße, Beschreibungsgröße) an die neue Kompaktierung angepasst; alle übrigen
  UI-/Integrations-/Szenentests unverändert grün. Fokussierter Lauf 121/121 (11 Suiten),
  vollständige Regression 487/487 grün (49 Suiten, Exit 0, 0 `SCRIPT ERROR`).
- **Visuelle QA 1920×1080:** 25 Fenster-Screenshots (Hauptmenü, Planeten- und Kartenansicht
  gesperrt/freigeschaltet, sechs Einstellungsreiter inkl. In-Game-Kontext, Guide, Pause,
  HUD mit Toast, Rucksack offen/gewählt, Turm gewählt, Einsatzlage aufgeklappt, Hilfe, Boss,
  Boss + Ereignis, Ereignis + Pausen-Badge, Vorbereitungsfenster, Sieg, Niederlage),
  alle gesichtet; gefundene Punkte (Ghost-Button-Kontrast, CTA-Ausrichtung der Planetenkarte,
  Guide-Abschnittsköpfe, Boss-/Event-Überlagerung, Pfeil am Einsatzlage-Schalter) direkt
  behoben und nach Aufnahme erneut geprüft.

---

## 16. Runde 4 – Esc öffnet das Pausenmenü & neue Einstellungen (26.12.2026)

- **Esc-Verhalten im Spiel:** `Game._handle_escape()` öffnet ohne aktive Bauauswahl, Turmauswahl oder Hilfe nicht mehr die Einstellungen, sondern das Pausenmenü (`open_pause_menu()`; Weiter, Einstellungen, Hilfe & Anleitung, Neue Schlacht, Zum Hauptmenü, Spiel verlassen). Reihenfolge bleibt: Bauauswahl → Turmauswahl → Hilfe → Pausenmenü. Die Taste **P** öffnet die Einstellungen weiterhin direkt. Hilfe-Text im HUD, Handbuch und Tooltip-Kommentare wurden angepasst; `test_game_scene.gd` prüft das neue Esc-Verhalten.
- **GUI-Größe prominent:** Der vorhandene Regler `a11y.ui_scale` (80–140 %, 5-%-Schritte, `content_scale_factor`) liegt jetzt im Reiter **Anzeige → Oberfläche** als „GUI-Größe (UI-Skalierung)“ und skaliert Menüs, HUD und Einstellungen live zur Vorschau. Der Reiter Barrierefreiheit enthält einen Hinweis auf den neuen Ort; Key, Werte und Tests bleiben unverändert.
- **Neue Einstellungen (alle mit Default, `sanitize`, Panel-Control, Anwendung, Speicherung und Tests):**
  - `gameplay.show_fps` („FPS-Anzeige“, Standard aus): kompaktes FPS-Modul in der HUD-Statusleiste, 4×/s aktualisiert; reine Anzeige.
  - `gameplay.situation_expanded` („Einsatzlage ausgeklappt starten“, Standard aus): Einsatzlage startet in neuen Schlachten ausgeklappt; im Spiel weiter über „Details“ umschaltbar.
  - `camera.invert_zoom` („Zoomrichtung umkehren“, Standard aus): Mausrad-Richtung umgekehrt (`CameraRig.invert_zoom`).
  - `gameplay.default_speed` erlaubt zusätzlich **4×** (passend zur HUD-Tempozeile 1×–4×).
- **Tests:** `test_game_settings.gd`, `test_settings_panel.gd`, `test_graphics_and_settings_overhaul.gd`, `test_orbit_camera.gd`, `test_game_scene.gd` erweitert/angepasst; fokussierte Läufe 130/130 und 49/49 grün, vollständige Regression **487/487 grün** (49 Suiten, Exit 0, 0 `SCRIPT ERROR`, 1 vorbestehende ObjectDB-Leakwarnung).
- **Visuelle QA 1920×1080:** 6 Screenshots (Anzeige-, Gameplay-, Kamera-, Barrierefreiheit-Reiter sowie HUD mit/ohne FPS-Modul), alle gesichtet; GUI-Größe und FPS-Schalter passen ohne Scrollen in den Reiter Anzeige, das FPS-Modul fügt sich ohne Überlappung in die Statusleiste ein.

---

## 17. Runde 5 – Hauptbildschirm und Flugstaffeln (27.12.2026)

- **Hauptmenü (`scripts/ui/main_menu.gd`, `scripts/ui/ui_style.gd`, neuer Shader
  `shaders/main_menu_overlay.gdshader`):** neuer Rahmen mit Eckmarken und Lichtkanten, Kopfzeile
  („REBELLEN-FLOTTE · RAND DER GALAXIS“, Sektor-Badge, Versionslabel), linke Titelseite mit
  Overline, großen Titelzeilen, Untertitel, drei Kurz-Badges und Beschreibungstext, rechte
  „Kommandozentrale“ als Panel mit vier Menüpunkten (Spiel starten, Fortsetzen, Einstellungen,
  Hilfe & Anleitung, Spiel beenden) samt Symbolen, Untertiteln, Pfeilen und Tipp-Zeile.
- **Weltraum-Kulisse (`scripts/world/space_backdrop.gd`, `hoth_world.gd`):** Jäger fliegen in
  festen Staffeln; Schiffe und Jäger halten Abstand über Hüllen-Funktionen
  (`compute_ship_hull_bounds`, `get_ship_hulls`, `distance_to_ship_hull`, `SHIP_CLEARANCE`,
  `FIGHTER_SEPARATION`). Kleinster gemessener Jäger–Hülle-Abstand 28,54 m, Jäger–Jäger 17,12 m,
  Sky-Speeder 8,96 m (`hoth_world.gd`: `s2.altitude` 21 → 25,5).
- **Tests:** `test_main_menu.gd` und `test_space_menu.gd` erweitert (65/65 grün in der
  fokussierten Gruppe); vollständige Regression siehe `PROJECT_STATUS.md` Abschnitt 0n.
- **Sichtprüfung:** `smoke`-Screenshot 1920×1080 (`01_hauptmenue.png`): Rahmen, Panel, Schriftzug,
  Schiffe und Jäger-Staffeln getrennt und lesbar.

## 18. Runde 6 – Lebendigerer Weltraum-Hauptbildschirm (27.12.2026)

- **Mehr Schiffe:** drei neue Begleitschiffe (`scripts/world/escort_ship.gd`): Consular-Fregatte
  der Republik über dem Venator-Bug (rechts des Titels), Gozanti-Kreuzer zwischen
  Sternenzerstörer-Bug und Panel sowie ein zweiter Gozanti oben links über dem Titel (links
  neben dem Heck des Sternenzerstörers). Vier Jäger-Staffeln: TIE oben rechts, X-Flügler unten
  rechts, TIE vor der Planetenscheibe (Mitte links), X-Flügler als Geleitschutz der Consular.
- **Gefecht:** Turbolaser-Salven zwischen Sternenzerstörer und Venator (grün/rot) mit
  Einschlagsblitzen auf Schilden und Hüllen, schnellere Jäger-Laser auch auf gegnerische Jäger,
  Explosionsblitze. Das abstürzende Schiff (verrußte Consular, `MenuCrashShip`) stürzt in
  Schleife taumelnd mit Feuer- und Rauchfahne hinter dem Venator vor die Planetenscheibe und
  explodiert dort (Feuerball-Traube, Rauchwolke).
- **Schiffe überarbeitet:** Sternenzerstörer und Venator heller mit Triebwerksfahnen,
  Hangarbucht-Leuchtstreifen und Kiel-Lichtern sowie zusätzlichen Türmen; Jäger und Speeder im
  Low-Poly-Malstil (Facettentöne, matte Oberflächen gegen Glanzlichter).
- **Sichtprüfung (1920×1080, echtes Fenster):** `smoke` 0 Fehler (4 Screenshots), mehrere
  Zeitpunkte der Kulisse geprüft (Start, Absturz früh/mittig/tief, Explosion, danach); alle
  Texte und das Panel bleiben frei lesbar.
- **Tests:** `test_space_menu.gd` an die neue Kulisse angepasst und erweitert (14 Jäger in vier
  Staffeln, 5 Hüllen, Begleitschiffe, Absturz, Turbolaser, Blitze); Details in
  `docs/GRAPHICS_AND_SETTINGS.md` §21.
