# Abschlussbericht Teilschritt 4.4 – Belastungstest, Performance-Optimierung und Abschluss-QA

Projekt: Echo Base – Schlacht von Hoth (Godot 4.8, GDScript, Forward+, D3D12, Jolt)
Stand: 22.12.2026

## 1. Überblick

Teilschritt 4.4 hatte das Ziel, das Spiel technisch zu stabilisieren und für spätere Erweiterungen vorzubereiten. Es wurden **keine neuen Spielmechaniken** eingebaut und **keine Spielbalance-Werte** geändert. Der Teilschritt umfasste Projektanalyse, Belastungstests in drei Szenarien, Performance-Messungen in zwei Auflösungen, gezielte Optimierung nach Messwerten, vollständigen Funktionstest, visuelle Abschlusskontrolle mit Screenshots, Abschlusstestlauf und diese Dokumentation.

## 2. Umfang der Analyse

Geprüft wurden alle 40 GDScript-Dateien (13.556 Zeilen), 8 Szenen, 4 Shader, Signalverbindungen, NodePool, ProjectilePool, GameData/Economy, WaveManager, Turm- und Gegnersysteme, Projektile, Kampfeffekte, HUD, Menüs, Einstellungen, Orbitkamera und die Hoth-Welt. Die Befunde B1–B20 sind in der Arbeitsdatei dokumentiert und unten in Abschnitt 6 zusammengefasst.

## 3. Behobene Probleme (Analyse + QA)

**Aus der Projektanalyse (Code- und Textbereinigung, keine Verhaltensänderung)**

| Nr. | Befund | Maßnahme |
|---|---|---|
| B2 | Toter Text im Turmbau-Zweig: „wird in Schritt 4 freigeschaltet“ (alle drei Türme sind seit 4.3 verfügbar) | Ersetzt durch „Dieser Turmtyp ist nicht verfügbar.“ plus Guard auf `GameData.tower(type).is_empty()` |
| B3 | Veralteter Kommentar in `_on_enemy_spawn_requested` („bis die Originalwellen in Teilschritt 4.3 aktiv werden“) | Kommentar aktualisiert |
| B4 | Doppelter Aufruf `hud.set_enemies_remaining(...)` in `_on_enemy_reached_goal` | Doppelten Aufruf entfernt |
| B7 | `SnowOverlay` zeichnete 55–220 kantengeglättete Kreise je Frame (~7 ms CPU unter Last in Szenario C) | Umstellung auf **ein MultiMesh** mit radialer Gradient-Textur (1 Draw Call, weichere Punkte, gleiche Bewegung und Dichte) |
| B6 | `EnemyVisual` las je Gegner und Frame `GameData.enemy(type)["speed"]` neu, setzte `_snow.emitting` und schrieb Materialwerte jedes Mal | Basisgeschwindigkeit einmal in `build()` gecacht; Schnee-Emission nur noch beim Zustandswechsel; Reset in `reset()`/`play_death()` |
| – | Tooltip-Fallback im HUD nannte noch „nicht verfügbar“ mit veraltetem Kontext | Text auf „– nicht verfügbar“ vereinheitlicht, Test angepasst |

**Aus dem Funktionstest (echte Fenster-QA)**

| Befund | Ursache | Behebung |
|---|---|---|
| Wechsel von „Randloses Fenster“ auf „Vollbild“ aktivierte kein Vollbild (Fenster blieb randlos im Fenstermodus) | `_apply_window` setzte den exklusiven Vollbildmodus, ohne zuerst das Randlos-Flag zu löschen | `scripts/settings.gd`: Randlos-Flag vor dem Vollbildmodus zurücksetzen; im Fenster-QA-Test bestätigt (Modus 4, 2560×1440) |
| `SnowOverlay` ohne gültige Control-Größe (z. B. vor dem ersten Layout) zeichnete nicht | `size` war 0 → früher Abbruch | Fallback auf `get_viewport_rect().size`; Flockenposition als prüfbare Funktion `_flake_position(i, t, view)` herausgezogen |

**Bewusst nicht geändert / dokumentiert**

- B1: `scenes/maps/prototype_map.tscn` und `scripts/world/prototype_map.gd` sind ungenutzt (Altbestand aus Schritt 1). Sie werden nicht gelöscht, sondern hier und in `PROJECT_STATUS.md` als Altbestand geführt.
- B5/B8–B14: Zielsuche per Gruppe, Kamera-/Welt-Defaults, HUD-Stylebox-Aufbau bei Credit-Änderungen, Array-Kopien in `NodePool`/`get_active_enemies` und die dauerhaft vorhandenen FX-Knoten wurden gemessen. Sie sind im Verhältnis zum Flaschenhals klein (Script-Zeit bei 200 Gegnern im Median 1,23 ms) und wurden daher nicht umgebaut (Risiko/Nutzen).
- Schatten, MSAA 4×, SSAO und Modelle bleiben unverändert (visuelle Qualität bleibt erhalten).

## 4. Tests

- **Gesamtzahl: 233 Tests in 23 Suiten – 233 bestanden, 0 fehlgeschlagen** (Headless-Runner, Exit 0, 0 Fehler/Warnungen).
  - Die 224 Tests aus 4.1–4.3 bleiben alle grün (keine Tests entfernt, deaktiviert oder vereinfacht).
  - Neu: `tests/test_phase4_4_qa.gd` mit 9 Tests: Menü/Einstellungen (alle vier Reiter, Übernehmen/Abbrechen, Qualitätswechsel), Hilfe und Einstellungen im Spiel (Pause/Tempo), alle drei Turmtypen bauen → auf Stufe 3 aufwerten → verkaufen (60 %, Bilanz), Bau ablehnen auf belegtem Platz, alle drei Gegnertypen mit Modell, Lebensbalken, Todeseffekt und Pool-Rückgabe, Kamera-Drag/Zoom/Pan/Reset/Grenzen, Fehleingaben (unbekannte Aktionen, ungültiges Tempo, Klicks ins Leere, Tastenaufnahme mit Esc/Modifikator/Doppelbelegung), Sieg nach Welle 10 mit Neustart über den Siegbildschirm und Pool-Wiederverwendung, Schneefall-MultiMesh (Instanzzahl, Bewegung, Einstellungen aus/wenig/normal/viel).
- **Echter Fensterlauf (Funktions-QA): 45/45 Prüfungen bestanden** – Auflösungswechsel über den Einstellungsdialog (2560×1440, 1280×720, randlos, Vollbild, zurück), Skalierung (2560×1440 → logisch 1280×720, Faktor 2), Fenstergrößenänderungen 1600×900 / 1400×900 / 1024×768 / 1280×720, HUD-Layout ohne Überlappung und ohne Überstand in allen Größen, echte Maus-/Tastatureingaben über die Godot-Eingabepipeline (Wellenstart per Klick, Taste 1 Bauauswahl, Klick auf Bauplatz, Klick auf Turm, Taste U Upgrade, Klick auf Verkaufen, Q/0/Mausrad für die Kamera), Niederlage, Neustart per Klick und Pooling nach Neustart.
- **Headless-Start** (`--quit-after 120`): Exit 0, keine Fehler oder Warnungen.

## 5. Messumgebung und Messverfahren

- Hardware: Intel Core i9-10900K (10 Kerne / 20 Threads), NVIDIA GeForce RTX 4070 (12 GB), 32 GB DDR4-3200, Monitor 2560×1440.
- Software: Windows, Godot 4.8-stable, D3D12/Forward+, Grafikqualität „Hoch“ (MSAA 4×, Schatten, SSAO, Multi-Bounce-Occlusion), Schneefall „Normal“.
- Messwerkzeug (temporär, nach dem Lauf entfernt): echtes Fenster, randlos exakt 1280×720 bzw. 2560×1440, VSync aus, `Engine.max_fps = 0`, eigene Einstellungsdatei (Nutzer-Einstellungen unberührt), Warmlauf ≥ 5 s, danach **62 s Messfenster** (Szenario C: 4 Phasen × 15 s = 60 s), **3 Wiederholungen** je Auflösung und Szenario.
- Pro Frame erfasst: reale Frame-Zeit, Script-Zeit, GPU- und CPU-Renderzeit (Godot-Renderzeitmessung), Draw Calls, Nodes, Engine-Speicher, Video-Speicher, Pool-Stände, FX-Zählungen.
- Extern (PowerShell-Sampler, 1 Hz): CPU-Anteil des Godot-Prozesses (20 Threads), Working Set, GPU-3D-Auslastung (`engtype_3d` des Prozesses), dedizierter VRAM, GPU-/VRAM-Gesamtwerte (nvidia-smi).
- Der Desktop war während der Messung im normalen Arbeitszustand (Godot-Editor und weitere Anwendungen geöffnet). Es wurden keine zusätzlichen Lasten erzeugt.
- **Systembedingte Obergrenze:** In dieser Sitzung erreicht auch eine leere Szene nur 110 FPS (D3D12 und Vulkan; headless 146) – das entspricht ca. 9,09 ms/Frame. Die Szenarien A und B liegen genau auf diesem Deckel; die Messwerte sind daher als „am Systemdeckel“ zu lesen und nicht als Spielgrenze.
- CPU-Frame-Zeit = CPU-Anteil des Prozesses × 20 Threads × Frame-Zeit (entspricht der Rechenzeit eines voll ausgelasteten Kerns).
- Die externen Sampler-Werte gelten jeweils für den gesamten Lauf (inkl. Warmlauf), nicht nur für das Messfenster.

### Szenarien

- **A – Normalbetrieb:** Originalwellen 3 und 4 (12 Truppler + 1 AT-ST, 16 Truppler + 2 AT-ST) mit Autostart, 4 Türme Stufe 2 (2 Blaster, Ion, Artillerie), Tempo 1×.
- **B – Maximale Originalwelle:** vollständige Welle 10 („AT-AT“: 1 AT-AT, 24 Sturmtruppler, 4 AT-ST = 29 Gegner) mit 6 Türmen Stufe 3, volle Bossmechanik; nach Sieg/Niederlage startet das Messwerkzeug die Welle neu, bis das Messfenster gefüllt ist.
- **C – Erweiterter Stresstest:** 50 / 100 / 150 / 200 gleichzeitig aktive Gegner (80 % Sturmtruppler, 15 % AT-ST, 5 % AT-AT, Testgeschwindigkeit 0,10), 6 Türme Stufe 3, Dauerbetrieb erzwungener Explosionen, Treffer, Brandflecken und Belohnungstexte sowie Start-Bursts (30 Explosionen, 34 Treffer, 16 Texte) zur Pool-Sättigung. Nur Testfunktionen, keine Änderung der Spielbalance.

## 6. Ergebnisse der Belastungsszenarien

Alle Werte: Median aus 3 Wiederholungen [Spanne]. FPS-Minimum = schlechtester Einzelframe; 1%-Low = kleinster Mittelwert über 1 % der Frames.

### Szenario A – Normalbetrieb (62 s)

| Messwert | 2560 × 1440 | 1280 × 720 |
|---|---|---|
| Durchschnittliche FPS | 110,0 [110,0–110,0] | 110,0 [110,0–110,0] |
| Minimale FPS | 69,2 [66,9–74,4] | 73,4 [72,4–75,8] |
| 1%-Low-FPS | 86,7 [86,4–87,3] | 87,0 [86,2–87,1] |
| Frame-Zeit ø / p95 / p99 / max (ms) | 9,09 / 9,57 / 10,99 / 14,5 | 9,09 / 9,59 / 11,04 / 13,6 |
| Frames > 16,7 ms | 0 von 6822 | 0 von 6822 |
| CPU-Auslastung Prozess (20 Threads) | 2,37 % (max 2,90 %) | 2,41 % (max 3,00 %) |
| CPU-Frame-Zeit (1 Kern) ø / bei p95-Frame | 4,30 / 5,54 ms | 4,38 / 5,75 ms |
| GPU-Frame-Zeit ø / p95 / max (ms) | 6,58 / 7,83 / 8,90 | 3,13 / 4,96 / 5,76 |
| GPU-3D-Auslastung Prozess ø (max) | 51,0 % (59,2 %) | 33,3 % (44,7 %) |
| RAM Working Set ø / max | 678 / 689 MB | 665 / 674 MB |
| Statischer Speicher ø / max / Peak | 218 / 222 / 222 MB | 211 / 214 / 215 MB |
| VRAM Prozess ø / max | 795 / 867 MB | 424 / 463 MB |
| Video-Speicher (Engine) ø / max | 867 / 874 MB | 505 / 512 MB |
| Draw Calls ø / max | 1053 / 1204 | 1053 / 1203 |
| Nodes ø / max | 1447 / 1604 | 1447 / 1604 |
| Objekt-Pools: Gegner erstellt / aktiv max | 16 / 10 | 16 / 10 |
| Projektile erstellt / aktiv max | 24 / 3 | 24 / 3 |
| FX aktiv max (Explosionen/Treffer/Brandflecken/Texte) | 8 / 2 / 2 / 4 | 8 / 2 / 2 / 4 |

### Szenario B – Maximale Originalwelle, Welle 10 (62 s)

| Messwert | 2560 × 1440 | 1280 × 720 |
|---|---|---|
| Durchschnittliche FPS | 109,3 [109,3–109,3] | 110,0 (1 gültiger Lauf) |
| Minimale FPS | 5,2 [5,1–5,2] (Neustart-Frame des Werkzeugs) | 44,1 |
| 1%-Low-FPS | 59,9 [59,9–60,5] | 89,6 |
| Frame-Zeit ø / p95 / p99 / max (ms) | 9,15 / 9,91 / 11,40 / 194,1 | 9,09 / 9,55 / 9,87 / 22,7 |
| Frames > 16,7 ms | 20 von 6780 (davon 1 > 100 ms, 1 > 50 ms, 1 > 33,3 ms) | 3 von 6820 |
| CPU-Auslastung Prozess | 2,47 % (max 3,10 %) | 2,25 % (max 2,70 %) |
| CPU-Frame-Zeit ø | 4,53 ms | 4,10 ms |
| GPU-Frame-Zeit ø / p95 / max (ms) | 6,42 / 7,78 / 18,51 | 2,79 / 4,11 / 6,90 |
| GPU-3D-Auslastung Prozess ø (max) | 50,1 % (56,4 %) | 34,1 % (40,4 %) |
| RAM Working Set ø / max | 684 / 698 MB | 666 / 672 MB |
| Statischer Speicher ø / max / Peak | 220 / 224 / 224 MB | 211 / 214 / 214 MB |
| VRAM Prozess ø / max | 848 / 931 MB | 473 / 527 MB |
| Video-Speicher (Engine) ø / max | 882 / 928 MB | 513 / 536 MB |
| Draw Calls ø / max | 1185 / 1415 | 1247 / 1281 |
| Nodes ø / max | 1594 / 1829 | 1664 / 1699 |
| Pools: Gegner erstellt / aktiv max / frei min | 16 / 15 / 1 | 16 / 10 / 6 |
| Projektile erstellt / aktiv max | 24 / 5 | 24 / 5 |
| FX aktiv max | Explosionen 5, Treffer 5, Texte 3, geplante Boss-Nachexplosionen 4 | 3 / 3 / 2 |

**Einordnung der Spitze in Szenario B:** Der einzige Frame über 25 ms je Lauf (194–197 ms) fällt mit dem Zeitstempel exakt auf den künstlichen Wellen-Neustart des Messwerkzeugs (31,33 s; 183–186 ms Setup-Arbeit für das Neuaufsetzen der Testtürme und der Welle). Der Neustart ist eine Testfunktion, kein Spielverlauf: Im normalen Spiel startet eine neue Welle, ohne Türme neu zu bauen. Im Kampfverlauf selbst liegt das 99. Perzentil bei 11,4 ms. Die übrigen 19 Frames > 16,7 ms stehen im zeitlichen Umfeld dieses Neustarts (Pipeline-/Upload-Arbeit nach dem Neuaufbau). Der 1%-Low-Wert von 59,9 FPS wird von dieser einen Spitze bestimmt; ohne sie liegt er über 90 FPS.

Der 1280×720-Lauf von B wurde nur einmal gültig abgeschlossen (zweiter Lauf und Szenario C bei 1280×720 wurden auf Wunsch abgebrochen). In diesem Lauf schloss die Welle innerhalb des Messfensters nicht ab, daher kein Neustart und keine Spitze.

### Szenario C – Erweiterter Stresstest, 2560 × 1440 (4 Phasen × 15 s)

| Messwert | 50 Gegner | 100 Gegner | 150 Gegner | 200 Gegner |
|---|---|---|---|---|
| Durchschnittliche FPS | 105,7 [105,6–106,3] | 88,0 [87,8–89,2] | 68,3 [68,0–68,4] | 52,2 [52,1–53,0] |
| Minimale FPS | 61,9 | 29,6 | 25,7 | 21,2 |
| 1%-Low-FPS | 69,3 | 48,8 | 39,3 | 26,5 |
| Frame-Zeit ø / p50 (ms) | 9,47 / 9,70 | 11,36 / 11,49 | 14,65 / 14,59 | 19,17 / 17,95 |
| Frame-Zeit p95 / p99 (ms) | 12,12 / 13,45 | 14,56 / 17,00 | 18,85 / 21,95 | 25,98 / 31,43 |
| Frame-Zeit max (ms) | 16,2 | 33,7 | 38,9 | 47,1 |
| Frames > 16,7 ms (von Frames) | 0 (1585) | 14 (1321) | 140 (1025) | 636 (783) |
| Frames > 33,3 ms | 0 | 1 | 1 | 6 |
| Script-Zeit ø / p95 / max (ms) | 0,84 / 1,13 / 1,75 | 0,97 / 1,32 / 1,92 | 1,09 / 1,38 / 1,98 | 1,23 / 1,53 / 2,26 |
| CPU-Renderzeit ø / p95 (ms) | 2,43 / 3,39 | 3,29 / 4,75 | 4,14 / 5,58 | 5,06 / 6,67 |
| GPU-Frame-Zeit ø / p95 / max (ms) | 6,79 / 8,19 / 10,14 | 7,71 / 9,08 / 10,60 | 8,41 / 10,21 / 12,97 | 9,41 / 11,70 / 14,30 |
| CPU-Frame-Zeit ø | 8,69 ms | 10,38 ms | 13,47 ms | 17,48 ms |
| Draw Calls ø / max | 2439 / 2572 | 3676 / 4063 | 4947 / 5310 | 6222 / 6820 |
| Nodes ø / max | 2710 / 2849 | 3906 / 4247 | 5149 / 5457 | 6395 / 6945 |
| Orphans max | 436 | 486 | 480 | 760 |
| Video-Speicher (Engine) ø / max | 919 / 926 MB | 950 / 956 MB | 981 / 988 MB | 1017 / 1030 MB |
| Statischer Speicher ø / max / Peak | 227 / 228 / 228 MB | 234 / 235 / 235 MB | 241 / 242 / 242 MB | 253 / 254 / 254 MB |
| Gegnerpool erstellt / aktiv max / frei min | 62 / 62 / 0 | 114 / 114 / 0 | 164 / 164 / 0 | 225 / 225 / 0 |
| Projektile erstellt / aktiv max | 24 / 7 | 24 / 7 | 24 / 7 | 24 / 7 |
| FX aktiv max (Poolgröße) | 24/24 Explosionen, 28/28 Treffer, 10/10 Brandflecken, 12/12 Texte | dito | dito | dito |
| Gesamter Lauf: CPU-Auslastung Prozess / GPU-3D / RAM / VRAM Prozess | 4,59 % / 44,0 % / 707 MB ø (739 max) / 893 MB ø (1058 max) | | | |

FX je 15-s-Phase bei 200 Gegnern (Median): 114 Todesanimationen, 326 Explosionen, 271 Treffer, 228 Belohnungstexte, 191 Brandflecken.

### Szenario C bei 1280 × 720

In der Endkampagne nicht mehr gemessen (Abbruch auf Wunsch). Grundlage für die Einordnung: In den beiden anderen Szenarien ist die GPU-Frame-Zeit bei 1280×720 rund halb so hoch wie bei 2560×1440 (2,8–3,1 ms statt 6,4–6,6 ms), und schon die Baseline vor der Optimierung war bei 720p praktisch identisch zu 1440p (n100: 54,0 vs. 54,3 FPS; n150: 43,7 vs. 42,5; n200: 35,1 vs. 35,4). Der Engpass in C ist damit CPU-/Draw-Call-gebunden und nicht pixelgebunden.

### Vergleich Baseline → optimiert (2560 × 1440, Szenario C, je ein Lauf)

| Phase | Baseline (vor 4.4) | nach Optimierung |
|---|---|---|
| 50 Gegner | 66,6 FPS | 105,7 FPS |
| 100 Gegner | 54,3 FPS | 88,0 FPS |
| 150 Gegner | 42,5 FPS | 68,3 FPS |
| 200 Gegner | 35,4 FPS | 52,2 FPS |

Hauptursache des Gewinns: das Schnee-Overlay (vorher 130–220 einzelne Draw-Calls, unter Last ca. 7 ms CPU) ist jetzt ein MultiMesh mit einem Draw Call; dazu die eingesparten Neuberechnungen in `EnemyVisual`. Die Draw Calls der leeren Szene sanken von 1223 auf 964.

## 7. Engpassanalyse und Zielerreichung

- **Regulärer Spielbetrieb (A, Welle 10 in B) bei 2560 × 1440:** stabile 60 FPS erreicht – die Durchschnittswerte liegen mit 109–110 FPS am Systemdeckel von 110 FPS, p95 9,6–9,9 ms, 0 Frames über 16,7 ms in A und im Kampfverlauf von B p99 11,4 ms. Die einzige schwere Spitze in B stammt vom künstlichen Wellen-Neustart des Messwerkzeugs. GPU-Frame-Zeit 6,4–6,6 ms (von 13,9 ms Budget bei 60 FPS), kein Speicherwachstum (VRAM und statischer Speicher über 62 s konstant).
- **Künstlicher Stresstest (C):** 50 Gegner weiter am Systemdeckel (105,7 FPS, 0 Frames > 16,7 ms), 100 Gegner 88 FPS mit p95 14,6 ms. Ab 150 Gegnern fällt die Bildrate unter 60 (68 FPS), bei 200 Gegnern auf 52 FPS. Kein Absturz, keine Überläufe: Alle Ausreißer bleiben kontrolliert (max. 47 ms bei 200 Gegnern). Die Pools sättigen wie geplant (FX-Pools 24/28/10/12 voll ausgelastet, Round-Robin ersetzt den ältesten Effekt; Gegnerpool wächst auf 225 und wird danach wiederverwendet; Projektile bleiben bei 24).
- **Tatsächlicher Engpass in C:** CPU-seitig, nicht die GPU (GPU-Frame-Zeit 9,4 ms bei 200 Gegnern, GPU-3D-Auslastung des Prozesses 44 %). Der Prozess belegt konstant rund 4,6 % der 20 Threads (≈ ein voll ausgelasteter Kern, CPU-Frame-Zeit 17,5 ms bei 200 Gegnern). Die Script-Zeit ist mit 1,23 ms klein; die Hauptlast liegt in der Render-Vorbereitung (CPU-Renderzeit 5,06 ms) und den **6222–6820 Draw Calls** mit ca. 6400–6950 Nodes. Ein Gegner bringt seinen kompletten Modell-Knotenbaum mit vielen Einzelteilen mit; jede Teil-Mesh ist ein eigener Draw Call. Weitere Risikostufen (z. B. Zusammenfassen der Gegner- und Turmmodelle zu wenigen Meshes oder MultiMesh-Instancing) wären ein größerer Render-Umbau mit sichtbarem Einfluss auf Animationen und wurden in 4.4 bewusst nicht angefasst.
- **Keine Abstürze, keine unkontrollierten Speicherzuwächse:** Working Set, statischer Speicher, Video-Speicher und Node-Zahl bleiben in allen 62-s-Läufen stabil; Orphans sind die Pool-Reserve (Gegnerpool) und wachsen nicht unabhängig vom Pool.

## 8. Vollständiger Funktionstest

Geprüft wurden Hauptmenü, neues Spiel, Einstellungen (Grafik, Sound, Tastenbelegung, Spiel), Hilfe, Orbitkamera (Drag, Pan, Zoom, Tasten, Reset, Doppelklick), Turmplatzierung, Turmauswahl, Upgrades, Verkauf, alle drei Turmtypen, alle drei Gegnertypen, alle zehn Originalwellen, Autostart, Spielgeschwindigkeit 1× bis 4×, Bosskampf, Niederlage, Sieg nach Welle 10, Neustart, Fenstergrößenänderungen, Auflösungs- und Moduswechsel, Kamerabewegungen, HUD-Überlappungen, Eingabefehler und Objekt-Pooling nach Neustart. Alles bestanden (siehe Abschnitt 4: 233/233 Tests, 45/45 Fensterprüfungen). Details zu nicht implementierten Funktionen siehe Abschnitt 11.

## 9. Visuelle Abschlusskontrolle

Erstellt wurden 22 Screenshots im echten Fensterlauf (je Motiv 2560 × 1440 und 1280 × 720), Dateiname `docs/screenshots/phase4_4_<motiv>_<auflösung>.png`:

| Motiv | Dateien |
|---|---|
| Hauptmenü | `phase4_4_hauptmenue_2560x1440.png`, `phase4_4_hauptmenue_1280x720.png` |
| Einstellungen | `phase4_4_einstellungen_*.png` |
| Normales Gameplay | `phase4_4_normales_gameplay_*.png` |
| Alle Turmtypen (mit Auswahl und Reichweitenring) | `phase4_4_alle_turmtypen_*.png` |
| Alle Gegnertypen (mit Boss-Leiste) | `phase4_4_alle_gegner_*.png` |
| Artillerieexplosion | `phase4_4_artillerieexplosion_*.png` |
| Ionenangriff | `phase4_4_ionenangriff_*.png` |
| AT-AT-Bosskampf | `phase4_4_atat_bosskampf_*.png` |
| Vollständige Hoth-Spielwelt (ohne HUD) | `phase4_4_hoth_welt_*.png` |
| Siegbildschirm | `phase4_4_sieg_*.png` |
| Niederlagebildschirm | `phase4_4_niederlage_*.png` |

Sichtprüfung (alle 11 Motive in beiden Auflösungen): keine überlappenden UI-Elemente, kein Clipping, korrekte Skalierung (bei 2560×1440 exakt Faktor 2, Schrift und Docks scharf), Modelle korrekt ausgerichtet, Beleuchtung/Schatten/Schnee unverändert, keine fehlerhaften Texturen. Der Schnee erscheint nach der MultiMesh-Umstellung als weiche, runde Flocken (im Menü und im Spiel sichtbar). Bei der Aufnahme wurde ein kurz eingeblendeter Hinweis (Toast) aus den Aufnahmen ausgeblendet, damit keine abblendenden Meldungen im Bild stehen; im AT-AT-Bosskampf steht die Ionenkanone teilweise vor dem Boss (normale 3D-Überdeckung, kein Darstellungsfehler). Die 1440p-Bilder wurden als verkleinerte Vorschau geprüft, die 720p-Bilder direkt.

## 10. Geänderte / neue Dateien (Teilschritt 4.4)

- Geändert: `scripts/ui/snow_overlay.gd` (MultiMesh, Viewport-Fallback, `_flake_position`), `scripts/entities/enemy_visual.gd` (Basisgeschwindigkeit gecacht, Schnee-Emission nur bei Wechsel), `scripts/game/game.gd` (toter Turmtext + Guard, Kommentar, doppelter HUD-Aufruf), `scripts/ui/hud.gd` (Tooltip-Fallback), `scripts/settings.gd` (Randlos-Flag vor Vollbild löschen), `tests/test_hud.gd` (Tooltip-Erwartung), `PROJECT_STATUS.md`
- Neu: `tests/test_phase4_4_qa.gd` (9 Tests), `docs/ABSCHLUSSBERICHT_4_4.md`, 22 Screenshots `docs/screenshots/phase4_4_*.png`
- Temporär erstellt und wieder entfernt: Messwerkzeug `tests/_bench.gd`, Profilwerkzeug `tests/_profile.gd`, externer Sampler `tests/_sampler.ps1`, Aufnahmehelfer `tests/_capture.gd`, Fenster-QA-Skript `tests/_qa_window.gd`, Arbeitsordner mit Messrohdaten und Hilfsskripten
- Nicht angefasst: alte Backup-Ordner, `user://settings.cfg` des Nutzers

## 11. Aktueller Fertigstellungsstand, bekannte Einschränkungen und nicht implementierte Funktionen

**Fertig:** Schritte 1–3 und die Teilschritte 4.1, 4.2, 4.3, 4.4. Offen ist nur noch Schritt 5 (Feinschliff, Vergleich mit dem Original) laut ursprünglichem Plan.

**Bekannte Einschränkungen / bekannte Fehler:**

- Szenario C wurde bei 1280 × 720 nicht in der Endkampagne gemessen; Szenario B bei 1280 × 720 nur einmal (siehe Abschnitt 6).
- Systemdeckel von 110 FPS in dieser Sitzung (auch leere Szene) – die 110-FPS-Werte in A/B sind kein Spieloptimum.
- Ab ca. 150 gleichzeitig aktiven Gegnern sinkt die Bildrate unter 60 FPS (CPU-/Draw-Call-gebunden, 6.000+ Draw Calls bei 200 Gegnern). Das ist ein künstlicher Stressfall, kein regulärer Spielzustand (Welle 10 hat 29 Gegner).
- `scenes/maps/prototype_map.tscn` und `scripts/world/prototype_map.gd` sind ungenutzter Altbestand und bleiben absichtlich liegen.
- Der Marker/Text „Fortsetzen“ im Hauptmenü ist dauerhaft deaktiviert, weil es keinen Spielstand gibt.
- Die Einstellungen bei 1280 × 720/2560 × 1440 verhalten sich korrekt; sehr ungewöhnliche Fenstergrößen (z. B. 1024 × 768) skalieren über „expand“ mit anderen Seitenverhältnissen, das HUD bleibt dabei ohne Überlappung.
- Kein Versionskontrollsystem (kein Git-Repository) im Projekt.

**Nicht implementierte Funktionen (ausdrücklich):**

- **Spielsound fehlt:** Es gibt keine Audio-Wiedergabe (keine Musik, keine Effekte). Vorhanden sind nur die Audio-Busse (Master/Music/SFX), die Lautstärkeregler, die Stummschaltung und der Ton-Knopf im HUD; er schaltet nur den Mute-Zustand um. Der Regler „Sound“ in den Einstellungen wirkt auf die Busse, aber ohne Klangquelle.
- **Speichern/Laden eines Spielstands fehlt:** Es wird nur die Einstellungsdatei `user://settings.cfg` gespeichert. Ein laufendes Spiel kann nicht gespeichert oder fortgesetzt werden; „Fortsetzen“ bleibt deaktiviert. Nach Spielende gibt es „Neue Schlacht“ oder „Hauptmenü“.
- **Freie Tastenbelegung ist vorhanden** (15 Aktionen, im Einstellungsdialog änderbar; Konflikt-, Esc- und Modifikatorprüfung sowie Zurücksetzen funktionieren und sind getestet). Sie ist also keine fehlende Funktion, wird hier aber zur Klarstellung genannt.
- Ebenfalls nicht Teil des Projekts: weitere Turm- oder Gegnertypen, weitere Wellen, weitere Karten, Mehrsprachigkeit, Online-Funktionen.
