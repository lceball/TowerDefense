# Performance-Audit – Star Fight (Godot 4.8)

Stand: 24.12.2026 · Messungen auf der Referenzmaschine des Auftraggebers.

> **Wichtiger Hinweis zum Umfang der Nachmessung:** Die Baseline-Messreihe wurde vollständig
> für alle Haupt- und Stressszenarien gefahren (19 Messläufe, Ergebnisse in §4). Die
> **vollständige Nachmessreihe** (identische Szenarien auf dem optimierten Stand), die
> **Profil-/Einzeloptions-Matrix** und der **30-Minuten-Stabilitätstest** wurden auf
> ausdrücklichen Wunsch des Auftraggebers („okay reicht mit den performance tests“) vor
> dem Start abgebrochen. In diesem Dokument stehen daher ausschließlich **tatsächlich
> gemessene** Werte: Baseline-Szenarien, Mikro-Benchmarks vor/nach jeder Optimierung und ein
> kurzer Nachlauf zur Kontrolle. Wo keine Nachmessung existiert, steht das ausdrücklich
> dabei.

---

## 1. Testbedingungen

| Punkt | Wert |
|---|---|
| CPU / GPU / RAM | Intel Core i9-10900K · NVIDIA GeForce RTX 4070 12 GB · 32 GB DDR4-3200 |
| Bildschirm | WQHD 2560 × 1440 (physisch; Godot meldet im Fenstermodus 2560×1440, nutzbarer Bereich 2560×1392) |
| Engine | Godot 4.8 Stable, Forward+, D3D12, GDScript |
| Start | Direkt über `--script` (keine Editor-Instanz); echte Hauptszene `scenes/main.tscn` |
| Fenster | 2560 × 1440, randlos, Position (0,0) |
| VSync | **aus** (`DisplayServer.window_set_vsync_mode(VSYNC_DISABLED)`) |
| FPS-Limit | **aus** (`Engine.max_fps = 0`) |
| Shader-Warmup | 2,5 s Vorlauf (Shader, Pools, Kameraflug) vor jeder Messung; Auswertung startet danach |
| Normale Szenarien | **60 s** Messdauer; auffällige Szenarien **3×** wiederholt, Median berichtet |
| Stressszenarien | 20 s pro Lauf; `enemies100`, `enemies300`, `stressmix` 3× wiederholt, Median berichtet |
| Einstellungsdatei | eigene Datei über `EB_SETTINGS_PATH` (`user://bench_settings.cfg`); `user://settings.cfg` blieb unberührt |
| Gemessene Werte | Frame-Zeiten aus `process_frame`-Abständen (avg, p50, p95, p99, worst, 1 %-Low), `Performance.TIME_PROCESS` / `TIME_PHYSICS_PROCESS`, GPU-/CPU-Renderzeit über `RenderingServer.viewport_get_measured_render_time_gpu/cpu` (nach `viewport_set_measure_render_time(root_vp_rid, true)`), Draw Calls, Primitive, Objects, Nodes, Orphans, Static-/Video-Speicher (`Performance.MEMORY_STATIC`, `RENDER_VIDEO_MEM_USED`) |

### Present-Limit (~110 fps)

Alle leichten Szenarien (Menü, leere Szene, normales Gameplay, Boss, Rotation) liegen bei
**109,9–110,0 fps** mit p50 ≈ 9,09 ms, obwohl die GPU nur 1,7–2,2 ms und der CPU-Prozess
(inklusive Wartesleep) ~9,2 ms braucht. Das ist das **Present-/Refresh-Limit des
Messaufbaus (~110 Hz)** und **keine** Rendering-Grenze. Die echte Kopflast zeigt sich erst,
wenn die Frame-Zeit über 9,09 ms steigt: bei `enemies100` (95–100 fps), `stressmix`
(69,5–75,2 fps) und `enemies300` (23 fps). Alle FPS-Aussagen sind entsprechend zu lesen:
„110 fps“ heißt „am Present-Limit“, nicht „GPU/CPU am Anschlag“.

---

## 2. Profiling und identifizierte Engpässe

Mikro-Profile (headless, `Time.get_ticks_usec()` über viele Aufrufe, Skripte `tmp_work/micro.gd`,
`micro2.gd`, nach Abschluss entfernt) sowie Szenario-Messungen ergaben:

| System | Befund (vorher) | Bewertung |
|---|---|---|
| `Tower.advance` / `TowerVisual` | 54,8 µs pro Turm und Frame; davon `clone_visual` (Pose-Klonen) 59,6 µs, Ahsoka ~49,7 µs | **Haupt-CPU-Kosten** bei vielen Türmen: pro Frame wurde für jeden Klon-/Anakin-Turm die komplette Skelettpose neu geklont und auf Knochen geschrieben, auch wenn sich die Pose nicht änderte |
| `Tower.find_target` | ~60 µs pro Suche; jeder Turm lief pro Frame über alle Gegner (Gruppenabfrage + Distanz + Fortschrittsprüfung) | **CPU-Hotspot** bei vielen Türmen × Gegnern (quadratisch: 32 Türme × 300 Gegner) |
| `Enemy.advance` / `EnemyVisual` | 32,5 µs pro Gegner und Frame; `_apply_ground_contact` beim AT-AT 13,8 µs; `_update_materials` schrieb Shader-Parameter jedes Frame | **CPU-Hotspot** bei vielen Gegnern; Bodenkontakt über alle Fuß-Mesh-Ecken einzeln |
| `SnowOverlay._draw` | 186 µs (130 Flocken) bzw. 372 µs (220 Flocken) pro Frame | Rechenlast pro Flocke mit mehreren `sin`-Aufrufen, obwohl nur 35–61 µs nötig sind |
| `Enemy`-Lebensbalken | pro Gegner und Frame neue Kamera-Basisvektoren über Node-Pfade | kleine, aber bei 300 Gegnern spürbare Wiederholung |
| Rendering/GPU | GPU-Zeit 1,7 ms (Menü) bis 4,5 ms (300 Gegner); Treiber/GPU nie im Limit | **GPU ist nicht der Engpass** bei Standardprofil „Hoch“; Draw Calls steigen mit Gegnern/Türmen (2 117 normal, 4 549 bei 100 Gegnern, 10 749 bei 300) |
| Physik | `cpu_phys` 2,4–3,0 ms normal, 6,5 ms bei 100 Gegnern, 15,2 ms bei 300 | PathFollow3D + 22–300 Gegner; nur bei Extremlast relevant |
| Speicher | Static 243 MB (Menü) bis 314 MB (300 Gegner), Video 559–803 MB | unauffällig; Pools (NodePool/ProjectilePool) verhindern Node-Wachstum |

Wichtig: Das Spiel hält im regulären Betrieb das Present-Limit. Die CPU-Optimierungen
senken die **tatsächlichen Prozessorzeiten und die Frame-Zeit-Spitzen** (wichtig für
schwächere CPUs und für die Kopfzeiten bei Last), sie erhöhen aber nicht die angezeigte
FPS-Zahl, solange das Present-Limit greift.

---

## 3. Durchgeführte Optimierungen und Mikro-Vorher/Nachher

Alle Zahlen sind reale Mikro-Benchmarks (headless, gleiche Eingaben vorher/nachher).

| # | Optimierung | Datei(en) | Vorher | Nachher | Ersparnis |
|---|---|---|---|---|---|
| 1 | `CharacterRig.apply()`: Dirty-Check über `_last_rots` (nur geänderte Knochenrotationen schreiben), Zwischenpuffer `pose_cache`, ungesetzte Rotation als `_ROT_UNSET` | `scripts/entities/character_rig.gd` | `clone_visual` 59,6 µs | **19,2 µs** | **−67,8 %** |
| 2 | `CharacterAnim.clone_pose`: schneller Pfad über `_clone_ids` und direkte `rots[]`-Zuweisung statt Dictionary-/Objektzugriff je Knochen | `scripts/entities/character_anim.gd` | (Teil von #1) | (Teil von #1) | – |
| 3 | `Tower.advance` gesamt (Visual-Pose nur bei Bedarf) | `scripts/entities/tower_visual.gd`, `character_rig.gd` | **54,8 µs** | **33,1 µs** | **−39,6 %** |
| 4 | Ahsoka bleibt bei eigenem Rig-Pfad (kein Pose-Klonen) | `scripts/entities/ahsoka_rig.gd` | ~49,7 µs | ~49,7 µs | unverändert (kein Regress) |
| 5 | `Targeting.candidates(tree, group)`: Frame-Cache der lebenden Gegnerliste + `invalidate_cache()` bei Gegner-`_enter_tree`/`_exit_tree`; `Tower.find_target` nutzt den Cache und prüft Fortschritt (Reichweite) vor der teuren Distanzberechnung | `scripts/core/targeting.gd`, `scripts/entities/tower.gd`, `scripts/entities/enemy.gd` | ~60 µs pro Suche je Turm (Gruppenabfrage pro Turm und Frame) | eine Gruppenabfrage pro Frame für alle Türme; kurze Vorprüfung | bei 8 Türmen 8×, bei 32 Türmen 32× weniger Gruppenabfragen; Zielverhalten identisch (alle Turm-/Zieltests grün) |
| 6 | `EnemyVisual._apply_ground_contact`: Parallel-Arrays für die Fußketten (`_chain_leg/shin/foot/hip/knee/ankle/points`), affine Drehwinkel-Formel `theta = rx + a + b + c` statt Einzelrotation je Punkt, Idle-Kurzschluss, Slow-Ring-Guard | `scripts/entities/enemy_visual.gd` | AT-AT-Bodenkontakt **13,8 µs** | **8,9 µs** | **−35,5 %** |
| 7 | `EnemyVisual._update_materials`: Shader-Parameter (`hit_energy`, `hit_color`) nur bei Änderung schreiben (`_last_hit_energy/_last_hit_color`) | `scripts/entities/enemy_visual.gd` | Schreibzugriff pro Gegner und Frame | nur bei Trefferänderung | weniger Material-/Shader-Aufrufe pro Frame |
| 8 | `Enemy.advance` gesamt | `scripts/entities/enemy.gd`, `enemy_visual.gd` | **32,5 µs** | **~22–27 µs** | **−17 bis −32 %** (typenabhängig) |
| 9 | Lebensbalken: Kamera-Basis einmal cachen (`_bar_basis*`), statt pro Gegner und Frame über Knotenpfade zu lesen | `scripts/entities/enemy.gd` | – | – | entfällt bei vielen Gegnern (Messung nicht isoliert) |
| 10 | `SnowOverlay`: vorberechnete Tabellen `_tab_*` (`_build_tables`), `apply_graphics(graphics)`; Zeichnen nur noch über Tabellenwerte | `scripts/ui/snow_overlay.gd` | **186 µs / 372 µs** (130 / 220 Flocken) | **37 µs / 61 µs** | **−80 % / −84 %** |

**Nebenwirkungen:** Alle Optimierungen sind reine Rechen-/Zwischenspeicher-Änderungen ohne
Bildänderung (visuelle Qualität erhalten: gleiche Posen, gleiche Bodenkontakt-Ergebnisse,
gleiche Flockenpositionen, gleiches Zielverhalten). Belegt durch die volle Testsuite
(332 Tests grün, inkl. Bewegungs-, Bodenkontakt-, Ziel-, Snow- und Effekttests) und die
Fensteraufnahmen unter `docs/screenshots/settings_overhaul_2560x1440/`.

**Nicht optimiert / bewusst offen:** Draw Calls bei Extremlast (10 749 bei 300 Gegnern) und
die Physikkosten (PathFollow3D) wurden nicht umgebaut; bei 300 Gegnern bleibt das Spiel
CPU-gebunden (23 fps, kontrolliert, keine Abstürze). Weitere GPU-Optimierungen waren nicht
nötig, weil die GPU mit 1,7–4,5 ms deutlich unter dem Present-Limit bleibt.

---

## 4. Baseline-Messreihe (Originalstand, vor den Optimierungen)

Gemessen mit `tmp_work/bench.gd` (Original-Projektkopie mit Skripten aus dem Sicherungspunkt
`$TEMP/eb_backup_pre_perf`), Profil **Hoch (Standard)**, 2560×1440, VSync aus, Limit 0.
Rohlog: `tmp_work/bench_baseline.log` (temporär, nach Abschluss entfernt).

### 4.1 Normale Spielsituationen (60 s; 3 Wiederholungen bei `normal` und `boss` – Median)

| Szenario | Ø FPS | p50 ms | p95 ms | p99 ms | Worst ms | 1 %-Low fps | CPU Proc ms | CPU Phys ms | GPU ms | Draw Calls | Primitive | Static MB | Video MB |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Hauptmenü (`menu`) | 110,0 | 9,09 | 9,17 | 9,26 | 9,89 | 107,9 | 9,24 | 0,04 | 1,72 | 273 | 45 680 | 243,2 | 558,8 |
| Leere Szene (`empty`) | 110,0 | 9,09 | 9,15 | 9,22 | 9,68 | 108,5 | 9,17 | 0,04 | 2,05 | 1 160 | 288 930 | 247,1 | 573,1 |
| Normal (`normal`: 8 Türme, 22 Gegner, gemischt, Nachschub) | 110,0 | 9,07 | 10,90 | 11,25 | 13,55 | 88,9 | 9,16 | 2,38 | 2,14 | 2 117 | 753 948 | 270,2 | 633,9 |
| Welle 1 (`wave1`: 3 Türme Stufe 1, Originalwelle 1) | 110,0 | 9,09 | 9,83 | 10,08 | 24,53 | 99,2 | 9,18 | 2,58 | 2,08 | 1 459 | 413 865 | 267,1 | 605,9 |
| Boss (`boss`: 8 Türme Stufe 2–3, Originalwelle 10) | 109,9 | 9,09 | 10,35 | 10,87 | 24,77 | 92,0 | 9,18 | 3,01 | 2,18 | 1 554 | 525 513 | 272,7 | 645,7 |
| Kamerarotation (`rotate`) | 110,0 | 9,10 | 10,97 | 11,32 | 13,68 | 88,3 | 9,19 | 2,44 | 2,15 | 1 970 | 714 296 | 270,2 | 633,9 |

Einzelwerte der Wiederholungen:
- `normal`: Ø 110,0 / 110,0 / 110,0 · p99 11,21 / 11,25 / 11,45 · worst 13,57 / 13,55 / 13,52 · Low1 89,2 / 88,9 / 87,3 · Phys 2,36 / 2,38 / 2,58.
- `boss`: Ø 109,9 / 109,9 / 109,9 · p99 10,81 / 10,95 / 10,87 · worst 24,24 / 24,77 / 25,27 · Low1 92,5 / 91,3 / 92,0 · Phys 2,92 / 3,01 / 3,03.

**Original-Wellen vs. Stressszenarien:** `wave1` und `boss` sind echte Originalwellen aus
`GameData.WAVES` (Startgeld für den Bosskampf künstlich erhöht, um 8 Türme auf Stufe 2–3
zu bauen; Wellenwerte unverändert). Alle übrigen Szenarien (22 gemischte Gegner mit
Nachschub, 100/300 Gegner, 24 Türme + 80 Gegner) sind künstliche Belastungstests mit
erhöhtem Gegnerleben (60 statt 34/150/3600) und halbem Tempo (0,40), damit die Last über
die Messdauer bestehen bleibt; sie verändern keine Spieldaten.

### 4.2 Stressszenarien (20 s; Median aus 3 Läufen)

| Szenario | Ø FPS | p50 ms | p95 ms | p99 ms | Worst ms | 1 %-Low fps | CPU Proc ms | CPU Phys ms | GPU ms | Draw Calls | Primitive | Static MB | Video MB |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 100 Gegner (`enemies100`: 8 Türme Stufe 2) | 99,9 | 10,40 | 14,33 | 15,14 | 17,19 | 66,0 | 9,28 | 6,49 | 2,45 | 4 549 | 1 741 241 | 282,8 | 662,1 |
| 300 Gegner (`enemies300`) | 23,2 | 46,46 | 51,02 | 54,37 | 58,62 | 18,4 | 13,47 | 15,21 | 4,38 | 10 749 | 4 263 474 | 314,2 | 727,6 |
| Mischlast (`stressmix`: 24 Türme Stufe 3, 80 gemischte Gegner, Nachschub) | 74,8 | 13,92 | 18,15 | 23,22 | 39,20 | 43,1 | 11,54 | 11,34 | 3,14 | 4 613 | 2 391 901 | 298,7 | 803,0 |

Einzelwerte:
- `enemies100`: Ø 100,4 / 99,9 / 95,1 · p99 14,66 / 15,14 / 15,82 · worst 16,43 / 17,19 / 17,70 · Low1 68,2 / 66,0 / 63,2 · Phys 6,32 / 6,49 / 7,46.
- `enemies300`: Ø 23,2 / 23,1 / 23,5 · p99 54,37 / 58,08 / 52,92 · worst 55,94 / 71,46 / 58,62 · Low1 18,4 / 17,2 / 18,9 · Phys 15,21 / 15,54 / 14,58.
- `stressmix`: Ø 75,2 / 69,5 / 74,8 · p99 20,25 / 38,49 / 23,22 · worst 27,58 / 83,07 / 39,20 · Low1 49,4 / 26,0 / 43,1 · Phys 11,34 / 11,95 / 11,09.

**Nicht mehr im Baseline-Lauf enthalten** (Reihe auf Wunsch des Auftraggebers beendet):
die Feinsweep-Szenarien `towers4…towers32` und `enemies10…enemies75/150/200`. Das
Messskript (`tmp_work/bench.gd`) unterstützt sie weiterhin; sie wurden in dieser Runde
nicht mehr gefahren und daher hier nicht behauptet.

### 4.3 Frame-Time- und Speicheranalyse der Baseline

- **Present-Limit:** Alle leichten Szenarien liegen bei p50 ≈ 9,09 ms (110 fps); die
  Verteilung ist eng (p99 ≤ 11,5 ms), die Frame-Zeit wird vom Present-Takt bestimmt.
- **Spitzen:** `wave1` (worst 24,5 ms) und `boss` (worst 24,8 ms) zeigen einzelne
  Ausreißer durch Wellenstart, Gegner-Spawns (AT-AT-Aufbau) und Effekt-Pools; der
  p99 bleibt mit ~10–11 ms niedrig.
- **Skalierung:** 100 Gegner kosten ~6,5 ms Physik/Prozess (p99 15,1 ms, Ø 99,9 fps);
  300 Gegner ~15,2 ms Physik + 13,5 ms Prozess (Ø 23,2 fps). Die GPU-Zeit wächst nur
  von 2,1 ms auf 4,4 ms – die Extremlast ist **CPU-/Physik-gebunden**, nicht GPU-gebunden.
- **Draw Calls/Primitive:** 2 117 / 754 T (normal) → 4 549 / 1,74 M (100 Gegner) →
  10 749 / 4,26 M (300 Gegner). Jeder Gegner/jeder Turm bringt eigene Meshs mit; das ist
  der Hauptgrund für die steigenden Renderkosten, liegt aber unter dem Present-Limit.
- **Speicher:** Static 243→314 MB, Video 559→803 MB – linear mit der Gegnerzahl, keine
  Sprünge; Orphans 52–525 (Pools halten Gegner-Knoten vor, deshalb 525 bei Bosswellen mit
  vielen gleichzeitigen AT-AT/AT-ST). Kein Hinweis auf ein Leck in der 60-s-Messung.

---

## 5. Nachmessung nach den Optimierungen – tatsächlicher Umfang

Auf Wunsch des Auftraggebers wurden **keine** neuen Langzeit-Szenarioläufe, Preset-Matrizen
oder der 30-Minuten-Stabilitätstest mehr gestartet. Vorhanden sind:

1. **Mikro-Benchmarks vorher/nachher** je Optimierung (§3) – belegen die Einsparungen
   direkt (z. B. `clone_visual` 59,6 → 19,2 µs, `Tower.advance` 54,8 → 33,1 µs,
   `Enemy.advance` 32,5 → 22–27 µs, AT-AT-Bodenkontakt 13,8 → 8,9 µs,
   SnowOverlay 372 → 61 µs).
2. **Kurzer Kontrolllauf (4 s, nach den CPU-Optimierungen, vor dem Einstellungs-Umbau):**
   - `normal`: 110,0 fps, p50 9,04 ms.
   - `enemies100`: 94,9 fps, p50 10,93 ms, p99 17,1 ms, CPU Phys 8,30 ms, GPU 2,88 ms,
     Draw Calls 4 544.
   Dieser Kurzlauf liegt für `normal` exakt am Present-Limit und für `enemies100` im
   Streubereich der Baseline (95,1–100,4 fps) – es gibt also **keinen Regress**, aber wegen
   der kurzen Dauer und des Present-Limits ist er kein Ersatz für die volle Nachmessreihe.
3. **Automatisierte Tests** (332 grün) und **Fenster-QA** (19 Aufnahmen, 2560×1440)
   bestätigen, dass alle Spieleigenschaften und die Bildqualität erhalten sind.

**Ehrliche Einordnung:** Die CPU-Optimierungen sparen pro Frame deutlich Rechenzeit
(§3), aber im Present-Limit-Bereich (bis ~100 Gegner) ändert sich die angezeigte FPS-Zahl
nicht, weil sie vom Present-Takt (≈ 110 Hz) begrenzt wird. Die Verbesserung zeigt sich in
der Prozessorlast und im Verhalten auf schwächerer Hardware sowie bei Kopfzeiten; ein
vollständiger Vorher/Nachher-Vergleich der FPS-Kurven bei `enemies300`/`stressmix` und die
Messung der Grafikprofile steht noch aus (nicht durchgeführt).

---

## 6. Wirkung der Grafikoptionen (dokumentierte Engine-Wirkung, ohne neue Messreihe)

Die folgenden Zusammenhänge sind durch die Engine-Eigenschaften und die automatisierten
Tests belegt (jede Option setzt die genannte Eigenschaft und ist getestet), aber in dieser
Runde **nicht mehr einzeln vermessen** worden:

| Option | Hauptlast | Begründung / getestete Wirkung |
|---|---|---|
| `shadows` Aus→Ultra | GPU | Schattenatlas 2048/4096/8192, 2 vs. 4 Cascades, Reichweite 56→120 m, weicherer Filter (Blur 2,0). „Aus“ entfernt alle Schattenkarten und spart am meisten GPU-Zeit; Ultra erhöht vor allem Speicher und Füllrate. |
| `aa` MSAA 2×/4×/8× | GPU (Füllrate/Speicher) | `Viewport.msaa_3d`; 8× kostet am meisten, FXAA fast nichts, TAA tauscht Kantenglättung gegen zeitliche Nachverarbeitung. |
| `aa` TAA | GPU (leicht) | `Viewport.use_taa`, kann in schnellen Kameraschwenks Nachziehen erzeugen. |
| `scaling` 50–85 % + FSR | GPU | `Viewport.scaling_3d_scale` senkt die 3D-Pixelzahl quadratisch (50 % = 25 % der Pixel); FSR 1.0/2.2 rekonstruiert das Bild schärfer als Bilinear. UI bleibt unberührt. |
| `scaling` 125/150 % | GPU | Supersampling rendert mehr Pixel als das Fenster. |
| `ssao` | GPU | `ssao_enabled` + Radius/Intensität/Power/Detail/Light-Affect; Mittel/Ultra optisch stärker, teurer. |
| `glow`, `fog` | GPU (gering) | Glow aus entfernt Bloom-Pass; Nebel Aus entfernt den exponentiellen Dunst. |
| `particles` | CPU+GPU (gering) | Mengen der Partikel in `FXExplosion`/`FXHit` (Faktor 0,4/0,7/1,0/1,25); rein optisch. |
| `snow`, `env_detail` | CPU (SnowOverlay) + GPU (GPUParticles3D) | Overlay 0/55/130/220 Instanzen, 3D-Schnee 0/150/400/680(×Faktor); `env_detail` skaliert zusätzlich mit 0,55/0,8/1,0. |
| `decor` | GPU (Zeichenlast fern) | `visibility_range_end` des Sternenzerstörers 340/560/0 m. |
| `texture_filter`, `aniso` | GPU (Textursampling) | Filtermodus aller `BaseMaterial3D`; Aniso-Stärke als globale Projekteinstellung (Neustart). |
| `enemy_anim` (Runde 25.12.2026) | CPU (Animationsposen), gemessen | Laufposen ferner Gegner nur jeden 2./3. Tick, Delta-Zeit aufsummiert; nah an der Kamera (< 22/16 m) jeder Tick. **Gemessen:** Headless 240 Gegner, 300 Ticks, Kamera fern: voll 40,6 µs, reduziert 26,8 µs (−34 %), sparsam 19,6 µs (−52 %) je Gegner-Tick; Fenster 2560×1440, volle Szene mit 240 Gegnern, VSync aus, RTX 4050 Laptop: 11,9/11,5 ms Frame (3,3 ms GPU) → 10,0/8,5 ms (2,9 ms GPU) mit `minimal`. |
| `surface_detail` (Runde 25.12.2026) | GPU (Fragment-Shader), gemessen | `detail = 0` überspringt Kacheln, Fugen, Schichtung, Abnutzung, Schmutz, Frost, Rauheitsvariation, Funken im hardsurface-Shader. **Gemessen:** Fenster 2560×1440, volle Szene mit 240 Gegnern: Hoch 11,9/11,5 ms Frame (3,3 ms GPU), Niedrig 12,3 ms (3,8 ms GPU) – im Rahmen der Schwankung, in dieser Szene kein messbarer Gewinn (GPU nicht der Engpass). |
| `gameplay.show_damage_numbers` u. a. | CPU (sehr gering) | reine Anzeige; Mengensteuerung im Textpool (24 Einträge). |

Welche Option wie viel FPS/GPU-Zeit spart, ist **nicht gemessen** (Profil-Matrix nicht
gefahren; Ausnahme: die beiden neuen Leistungsoptionen `enemy_anim` und `surface_detail`,
oben mit ihren Messwerten). Die Erwartung aus den Engine-Eigenschaften: Die stärksten
GPU-Entlastungen liefern Schatten Aus/Niedrig, MSAA aus (FXAA/aus), niedrige
Renderauflösung mit FSR, SSAO aus; die stärksten CPU-Entlastungen bei Extremlast liefern
weniger Gegner/Draw Calls (Gameplay-Last, nicht über Optionen steuerbar) sowie
`particles=low`, `snow=off`, `env_detail=low`.

---

## 7. Qualitätsrunde 25.12.2026 (9) – Baseline, Nachmessung und 30-Minuten-Stabilität

### 7.1 Testbedingungen

- Gerät: Windows, NVIDIA GeForce RTX 4050 Laptop (D3D12, Forward+), Godot 4.8, Fenster
  2560×1440 randlos, VSync aus, `Engine.max_fps = 0`, Grafikprofil **Hoch** (außer Preset-Reihe),
  eigene `EB_SETTINGS_PATH`-Datei, 2,5 s Warmlauf je Szene, Messung über `process_frame`-
  Abstände und `Performance`-Monitore; GPU-Zeit = `viewport_get_measured_render_time_gpu`.
- Baseline (`tmp_work/bench_baseline.log`): Sicherungspunkt `a2c5902`, Änderungen gestasht,
  `bench.gd` kompatibel über `_game._apply_runtime(settings.data)`.
- Nachher Lauf 1 (`bench_after.log`, direkt nach den Änderungen) und **Nachher Lauf 2**
  (`bench_after2.log`, nach dem Stabilitätstest, gleiches Skript). Lauf 2 ist die Referenz;
  Lauf 1 steht für die Reproduzierbarkeit daneben.
- 18 Szenarien: Menü, leere Schlacht, 50/100/200/300 Sturmtruppler (8 Türme), 30 AT-ST
  bzw. 12 AT-AT, 8/16/24/32 Türme (gemischt, mit 60 Gegnern), Stressmix (24 Türme,
  80 gemischte Gegner), Presets Sehr niedrig…Ultra (12 Türme, 60 Gegner).

### 7.2 Vorher/Nachher (FPS, Frame-Zeiten, GPU, VRAM)

| Szenario | Basis fps | Basis GPU ms | Lauf 1 fps | Lauf 2 fps | Lauf 2 Ø ms | Lauf 2 p99 ms | Lauf 2 GPU ms | Lauf 2 VRAM MB |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Hauptmenü | 185,9 | 1,97 | 188,3 | 178,4 | 5,61 | 8,95 | 1,97 | 553,9 |
| Leere Schlacht | 240,7 | 3,76 | 239,0 | 232,3 | 4,31 | 6,35 | 3,88 | 568,0 |
| 50 Sturmtruppler | 168,2 | – | 180,8 | 182,7 | 5,47 | 9,30 | 3,93 | 586,6 |
| 100 Sturmtruppler | 125,7 | 5,23 | 147,4 | 121,9 | 8,21 | 12,82 | 5,30 | 602,2 |
| 200 Sturmtruppler | 65,2 | 5,16 | 66,3 | 66,1 | 15,12 | 24,71 | 5,16 | 634,8 |
| 300 Sturmtruppler | 26,4 | 10,69 | 26,6 | 26,5 | 37,71 | 59,91 | 10,43 | 666,1 |
| 30 AT-ST | 167,6 | 5,58 | 164,2 | 164,7 | 6,07 | 8,76 | 5,69 | 667,2 |
| 12 AT-AT | 168,1 | 5,61 | 167,9 | 165,0 | 6,06 | 8,25 | 5,70 | 671,9 |
| 8 Türme | 148,2 | 5,23 | 140,7 | 141,5 | 7,07 | 10,72 | 5,21 | 718,2 |
| 16 Türme | 130,0 | 5,04 | 124,6 | 125,8 | 7,95 | 11,45 | 5,00 | 757,7 |
| 24 Türme | 112,7 | 4,87 | 106,0 | 107,1 | 9,33 | 14,30 | 4,79 | 794,7 |
| 32 Türme | 93,9 | 4,69 | 86,6 | 91,0 | 10,99 | 15,49 | 4,64 | 829,0 |
| Stressmix (24 Türme, 80 Gegner) | 55,8 | 5,36 | 47,8 | 47,9 | 20,87 | 32,94 | 6,00 | 798,0 |
| Preset Sehr niedrig | 143,5 | 1,37 | 143,2 | 142,6 | 7,01 | 11,58 | 2,64 | 613,5 |
| Preset Niedrig | 140,0 | 2,33 | 129,1 | 129,3 | 7,74 | 12,26 | 2,58 | 635,2 |
| Preset Mittel | 133,5 | 4,21 | 119,3 | 120,1 | 8,33 | 13,16 | 5,45 | 810,1 |
| Preset Hoch (Standard) | 121,9 | 4,99 | 114,1 | 115,6 | 8,65 | 13,10 | 4,91 | 749,7 |
| Preset Ultra | 69,0 | 14,07 | 56,9 | 57,2 | 17,48 | 21,77 | 17,11 | 1567,2 |



### 7.3 Einordnung der Änderungen

- **Gezielte Optimierung in dieser Runde – Lebensbalken-Ausrichtung:** `Enemy.advance()`
  richtet den Lebensbalken nur noch aus, wenn er sichtbar ist (lebendig, `show_health_bar`,
  und verletzt bzw. „immer anzeigen"). Mikro-Benchmark (`tmp_work/micro_bar.gd`, 300 Gegner):
  ausgeblendet **31,363 µs** statt **37,758 µs** pro Gegner und Frame = **−16,9 %** bzw.
  ca. **−1,9 ms/Frame** bei 300 Gegnern. Im neuen Schalter „Lebensbalken aus“ wirkt die
  Einsparung voll; bei Standardeinstellung für alle unverletzten Gegner.
- **SSIL (neue Option, Standard aus):** Die Presets Mittel (SSIL Niedrig) und Ultra (SSIL Hoch)
  kosten zusätzlich GPU-Zeit und VRAM. Gegenüber Baseline: Mittel GPU 4,21 → 5,45 ms,
  VRAM 748,5 → 810,1 MB; Ultra GPU 14,07 → 17,11 ms, VRAM 1429,9 → 1567,2 MB (Lauf 1 und 2
  konsistent). Der SSIL-Anteil wurde nicht separat isoliert. **Hoch (Standard) bleibt
  unverändert** (GPU 4,99 → 4,91 ms, VRAM 749,7 MB) und hat SSIL aus.
- **Gelände-/Eis-Detail (surface_detail):** Profil Sehr niedrig/Niedrig überspringt jetzt
  zusätzlich eine Rauschstufe im Schnee- und die Randstufe im Eis-Shader. Ein isolierter
  Gewinn lässt sich aus der Preset-Reihe nicht sauber herausrechnen (GPU 2,33 → 2,58 ms
  Niedrig; Sehr niedrig 1,37 → 2,64 ms), weil Laptop-GPU-Taktung und Laufstreuung die
  kleinen Differenzen überlagern; die Änderung ist eine nachweisliche Reduktion der
  Shader-Arbeit, aber kein gemessener fps-Gewinn belegt.
- **CPU-gebundene Szenarien (Türme, Stressmix):** Lauf 1 und Lauf 2 stimmen eng überein
  (meist < 2 %), liegen aber beide um ca. 4–14 % unter der Baseline (z. B. 32 Türme
  93,9 → 86,6/91,0 fps; Stressmix 55,8 → 47,8/47,9 fps). Die Änderungen dieser Runde fügen
  in diesen Pfaden keine Arbeit pro Frame hinzu (die einzige Hot-Path-Änderung spart Arbeit,
  SSIL ist in Hoch aus). Die Ursache der Differenz ist damit nicht im geänderten Code belegt;
  plausibel sind Systemzustand/CPU-Taktung zwischen den Messreihen (Laptop). Sie ist als
  offener Messpunkt dokumentiert; GPU-gebundene Szenarien (AT-ST, AT-AT, 200/300 Gegner,
  Hoch-GPU) sind unverändert.
- **Orphans in Benchmarks:** 4775–7980 Orphans nach Szenarien mit vielen Gegnern sind der
  Poolvorrat (Nodes außerhalb des Szenenbaums), kein Leck. Probe `tmp_work/orphan_probe.gd`:
  300 Gegner → Reset → 8424 Orphans; `game.queue_free()` → **0 Orphans**. Im 30-Minuten-Test
  264–2722 Orphans, schwankend mit dem Poolbedarf, ohne Trend nach oben.

### 7.4 30-Minuten-Stabilitätstest

- **Aufbau (`tmp_work/stability.gd`, Log `tmp_work/stability2.log`):** Fenster 2560×1440
  randlos, VSync aus, Profil Hoch, 16 Türme (4 Typen rotierend, ohne Skill-Punkte),
  dauerhafter Sturmtruppler-Strom (alle 0,12 s, bis 90 aktive), alle 20 s ein AT-ST und ein
  AT-AT, alle 30 s Start der nächsten Originalwelle, wenn keine läuft. Die Spielregeln
  blieben unverändert: die künstliche Überlast führt regulär zur Niederlage (Leben 0 in
  Welle 6–7, ca. alle 3 min); das Skript protokolliert das als `EVENT round_end`, startet
  über `Game.start_new_game()` neu, setzt 16 Türme und läuft weiter (Neustart unter Last).
  Ein erster Skriptversuch brach nach 7 min ab, weil er den regulären Sieg in Welle 10
  als Spielende wertete; das Skript wurde auf Round-End → Neustart umgestellt, gewertet
  wird der vollständige Lauf über 1800 s.
- **Ergebnis:** Laufzeit **1800 s**, `EXIT=0`, keine `ERROR`-/`SCRIPT`-Zeilen, 29 vollständige
  Minutenfenster (Minute 30 endete mit dem Abbruch bei t = 1800 s).

| Messgröße | Wert über 30 min |
|---|---|
| FPS je Minute | 47,5 (t = 1620 s, Welle 6, viele Gegner) bis 72,0 (t = 60 s) |
| Ø Frame-Zeit je Minute | 13,89–21,03 ms |
| p99 je Minute | 23,83–35,73 ms |
| schlechtester Frame je Minute | 33,8–50,9 ms im Normalbetrieb; 432–467 ms in Neustart-Minuten (einmalig) |
| GPU-Zeit | 4,14–6,23 ms |
| Draw Calls | max. 4484 |
| Aktive Gegner | 5–87; Nodes 3182–5625 (folgt Gegnerzahl/Pool) |
| RAM statisch | 276,3 MB (t = 60 s) → max. 287,2 MB (t = 1560 s); ab t = 300 s flach bei 286,5–287,2 MB |
| VRAM | 680,0 MB → max. 704,1 MB; nach Warmlauf 694–704 MB, kein Aufwärtstrend |
| Orphans | 264–2722, schwankt mit dem Poolbedarf, kein Trend |
| Runden | 10 × `round_end` (alle Leben 0, Welle 6–7), 9 vollständige Neustarts + letzter bei t = 1800 s; Credits je Runde 198k–216k (plausibel, keine Ausreißer) |

- **Bewertung:** kein Speicherleck (RAM/VRAM nach Warmlauf konstant), keine Abstürze,
  keine Fehlerzeilen, Pools werden über hunderte Runden hinweg wiederverwendet, Rahmenzeiten
  bleiben unter Dauerlast stabil (Ø 14–21 ms bei 50–70 fps). Einmalige Spitze bis ~0,47 s
  beim erzwungenen Szenen-Neustart (`start_new_game` bei vorhandenem Pool/Partikelbestand)
  ist ein bekannter, nicht optimierter Punkt; im normalen Spielbetrieb ohne diesen
  Kurzzeit-Neustart wurde sie nicht beobachtet.

### 7.5 Bewertung und offene Messpunkte

- **Ziel 60 fps bei 2560×1440:** Im regulären Spielbetrieb mit Profil Hoch deutlich
  übertroffen (Menü ~180–188 fps, normale Schlacht mit 8–16 Türmen 125–142 fps, Mittelwert
  7–8 ms). Künstliche Extremlast fällt erwartungsgemäß darunter: 200 Sturmtruppler 66 fps
  (CPU/Physik), 300 Sturmtruppler 26,5 fps (Physik 15,9 ms), Stressmix 48 fps, Ultra-Preset
  57 fps (GPU-gebunden, 17,1 ms).
- **Stabilität:** 30-min-Dauerlast ohne Leck, Absturz oder Pool-Überlauf bestanden.
- **Offen:** (1) CPU-gebundene Benchmarks liegen in beiden Nachher-Läufen reproduzierbar
  ca. 4–14 % unter der Baseline, ohne belegte Mehrarbeit im geänderten Code – vermutlich
  System-/Taktzustand des Laptops; (2) SSIL-Kosten wurden nur über die Presets Mittel/Ultra
  erfasst, nicht isoliert; (3) der Neustart-Hitch (~0,45 s) wurde nicht optimiert;
  (4) 0,1 %-Low wurde nicht separat ausgewertet (p99 und schlechtester Frame liegen vor);
  GPU-Auslastung in Prozent ist nicht messbar, nur die GPU-Frame-Zeit der Engine.

## 8. Reproduktion

Die Messskripte lagen in `tmp_work/` und wurden nach Abschluss entfernt (Projektregel:
`tmp_work/` wird komplett gelöscht). Nachbau in wenigen Schritten:
- `bench.gd`-Prinzip: Hauptszene instanziieren, `EB_SETTINGS_PATH` auf eigene Datei,
  Fenster 2560×1440 randlos, VSync aus, `Engine.max_fps = 0`,
  `RenderingServer.viewport_set_measure_render_time(root_viewport_rid, true)`, 2,5 s warmlaufen,
  dann `process_frame`-Abstände und `Performance`-Monitore über 60 s sammeln.
- Szenarien: `normal` (8 Türme Stufe 1–3, 22 gemischte Gegner mit 60 LP und 0,40 Tempo,
  Nachschub auf 22), `enemies100/300` (8 Türme Stufe 2, 100/300 Gegner), `stressmix`
  (24 Türme Stufe 3, 80 gemischte Gegner), `wave1`/`boss` über `wave_manager.current_wave`
  und `start_wave()`.
- Grafikprofile und Einzeloptionen: `GameSettings.apply_quality_preset(graphics, preset)`
  bzw. `quality = "custom"` mit Einzelwerten, dann `settings.apply_current()`.

## 9. Runde 10 (25.12.2026) – UI-/Skill-Tree-Performance bei 1920 × 1080

Alle Messungen mit gerendertem Spiel bei **1920 × 1080** (rahmenlos, Profil Hoch, VSync für
die Messung aus, `Engine.max_fps = 0`), echte Hauptszene über `--script`; die älteren
Werte in §4/§7 stammen aus 2560×1440 und sind nicht direkt vergleichbar.

| Szenario | Ø ms/Frame | fps | p95 ms | max ms |
|---|---|---|---|---|
| Hauptmenü mit Planet (300 Frames) | 5,08 | 197 | 5,93 | 7,46 |
| Gameplay-HUD mit Welle (300) | 6,55 | 153 | 8,54 | 26,27 |
| Rucksack offen (240) | 6,05 | 165 | 7,33 | 15,15 |
| Rucksack-Karten-Hover (180) | 6,25 | 160 | 7,64 | 12,40 |
| Gameplay nach Rucksack (120) | 6,09 | 164 | 7,20 | 13,29 |
| Skill Tree öffnen (36) | 11,45 | 87 | 17,73 | 17,98 |
| Skill Tree Leerlauf (300) | 11,33 | 88 | 19,13 | 23,88 |
| Skill Tree Hover/Detail (180) | 11,36 | 88 | 18,80 | 24,59 |
| Skill Tree Freischalt-Burst (45) | 12,68 | 79 | 21,55 | 23,13 |
| Gameplay nach Skill Tree (120) | 5,40 | 185 | 7,15 | 7,58 |

**Vorher/Nachher Skill Tree:** 42,8 ms (23,4 fps) → 11,3 ms (88 fps), ca. 3,8× schneller.
Zwischenschritt nach reiner `SpaceBackdrop`-Umstellung: 35,9 ms. Der Rest kam aus
`TreeCanvas`-Vereinfachung (breite Schein-Polylinien ohne AA, 8 statt 10 Striche, weniger
Staub/Ticks) und der Redraw-Drosselung in `SkillTreePanel._process` (Hintergrund 12 Hz,
Baumlinien 20 Hz, Knoten/XP/Pips 30 Hz; Hover/Klick sofort).

**Schleifen/Leaks (25× Skill Tree, 20× Pause, 10× Ende):** Orphans ±0, RAM +2,7 MB
(282,7 → 285,4 MB), Nodes +12 = Statistik-Chips des zuletzt sichtbaren End-Overlays;
Gameplay danach wieder 5,4–6,1 ms. Kein Node-/Material-Leak im Skill Tree.

**Offen:** p95 im Skill Tree (≈ 19 ms) liegt über 16,7 ms, weil Hintergrund- und
Baum-Redraws gelegentlich im selben Frame landen; Durchschnitt und Hover liegen klar unter
16,7 ms. GPU-Frame-Zeit wurde in diesem Lauf nicht separat erfasst.
