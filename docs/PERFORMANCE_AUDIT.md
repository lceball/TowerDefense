# Performance-Audit – Star Fight (Godot 4.8)

Stand: 24.12.2026 · Messungen auf der Referenzmaschine des Auftraggebers.

> **Nachtrag 28.12.2026 (Phase 4 – Hauptmenü & Venator-Brücke, Fenster-QA 1920×1080,
> VSync aus, 100 Frames, Present-Limit ≈ 110 fps):** `hauptmenue_idle` 110,0 fps /
> 9,09 ms avg / 9,21 ms p95 / 499 Draw Calls / 124.487 Primitives; `hq_idle` 110,0 fps /
> 9,09 ms avg / 9,20 ms p95 / 541 Draw Calls / 270.147 Primitives; `hq_nach_sieg`
> 110,0 fps / 550 Draw Calls / 274.109 Primitives. Die Menü-Kulisse wird bei
> geschlossenem Menü gestoppt. Details `docs/VENATOR_BRIDGE_AND_DESIGN_SYSTEM.md` §8.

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
| `gameplay.show_damage_numbers` u. a. | CPU (sehr gering) | reine Anzeige; Mengensteuerung im Textpool (24 Einträge). |

Welche Option wie viel FPS/GPU-Zeit spart, ist **nicht gemessen** (Profil-Matrix nicht
gefahren). Die Erwartung aus den Engine-Eigenschaften: Die stärksten GPU-Entlastungen
liefern Schatten Aus/Niedrig, MSAA aus (FXAA/aus), niedrige Renderauflösung mit FSR,
SSAO aus; die stärksten CPU-Entlastungen bei Extremlast liefern weniger Gegner/Draw Calls
(Gameplay-Last, nicht über Optionen steuerbar) sowie `particles=low`, `snow=off`,
`env_detail=low`.

---

## 7. Reproduktion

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

## 8. Phase-2-Logikmessung (26.12.2026, Headless)

Keine neue GPU-Frame-Benchmark-Reihe; gemessen wurden die neuen Logikpfade der
Phase-2-Systeme (Release-Konsole, Headless, `tmp_work/perf_phase2.gd`, danach gelöscht):

| Messung | Ergebnis |
|---|---|
| `DynamicEventManager.advance` (900 s Spielzeit, 9000 Schritte à 0,1 s, Welle 6) | 9,51 ms gesamt = **1,06 µs/Schritt** |
| `RouteData.wave_route_counts` für alle 10 Wellen | **0,31 ms** (wird nur beim Anzeigeaufbau berechnet) |
| `Game._update_dynamic_events` im Leerlauf, 40 aktive Gegner | **16 µs/Aufruf** |
| dito mit aktivem Sturm (Reichweitenfaktor), 4 Türme | **43 µs/Aufruf** |
| dito mit aktiver Eisfläche, 40 Gegner (4-Hz-Tick, feste Zone) | **48 µs/Aufruf** |
| Vollständiges Einsatzlage-Refresh (`_refresh_situation`) | **0,87 ms** (nur bei Ziel-/Wellen-/Ereigniswechsel) |

Einordnung: Der Event-Manager und die Game-Anbindung kosten pro Frame deutlich
weniger als 0,1 ms; die teurere Einsatzlage wird nur ereignisgesteuert neu aufgebaut,
während Restzeit-Ticks nur ein einzelnes Label aktualisieren (0,1-s-Raster). Die
frühere Frame-Messung (9,23 ms/Frame Schlacht) bleibt Referenz, wurde aber in dieser
Runde nicht wiederholt.

## 9. Architektur- & Performance-Runde (26.12.2026, echtes Fenster 1920×1080)

**Messaufbau:** `tools/performance/bench_runtime.gd` (neu, wiederverwendbar; Aufruf über
`tools/performance/run_bench.ps1`), echtes Fenster 1920×1080, VSync aus, `Engine.max_fps = 0`,
4 s Messung + 2 s Warmlauf, gleiche Szenarien vorher (Ausgangsmessung vor der Runde) und
nachher. Szenarien: `enemies100` (100 Sturmtruppler auf drei Routen), `enemies300`
(300 Sturmtruppler), `combat` (8 Türme, 100 gemischte Gegner), `wave8` (Welle 8 + 8 Türme).
Die historische Angabe „26,5 FPS bei 300 Gegnern“ war nicht mehr reproduzierbar.

### 9.1 Vorher/Nachher

| Szenario | Stand | FPS | Ø Frame | p95 | Process | Physics | Draw Calls |
|---|---|---:|---:|---:|---:|---:|---:|
| `enemies100` | vorher | 96,8 | 10,33 ms | 14,20 ms | 9,72 ms | 6,54 ms | 6.623 |
| | **nachher** | **107,3** | **9,32 ms** | 14,28 ms | 9,13 ms | 6,55 ms | **3.023** |
| `enemies300` | vorher | **7,4** | **135,12 ms** | 144,72 ms | 20,50 ms | 19,32 ms | **18.024** |
| | **nachher** | **29,6** | **33,78 ms** | 42,09 ms | 13,21 ms | 17,99 ms | **7.224** |
| `combat` | vorher | 89,5 | 11,17 ms | – | 9,67 ms | 7,70 ms | ca. 5.000 |
| | **nachher** | **102,5** | **9,76 ms** | 14,76 ms | 9,22 ms | 7,48 ms | **2.640** |
| `wave8` | vorher | 110,0 | 9,09 ms | – | 9,15 ms | 3,00 ms | ca. 2.924 |
| | **nachher** | 110,1 | 9,09 ms | 11,76 ms | 9,14 ms | 3,11 ms | **1.808** |

`enemies100`/`combat`/`wave8` liegen nahe am Present-Limit der Referenzmaschine (~110 FPS,
p50 ≈ 9,09 ms); die Entlastung zeigt sich dort in Draw Calls und Process-Zeit. `wave8` war
schon vorher present-limitiert. `enemies300` ist der echte Belastungsfall: **4,0× FPS**,
**−75 % Framezeit**, **−60 % Draw Calls**. Bestätigungslauf über `tools/performance/run_bench.ps1`
(andere Messung, gleiche Einstellungen): 103,5 / 27,6 / 99,9 / 110,0 FPS mit identischen
Draw Calls (3.023 / 7.224 / 2.640 / 1.808); übliche Streuung ±2 FPS bei `enemies300`.

### 9.2 Durchgeführte Optimierungen

1. **Draw-Call-Ursache gefunden:** Kontrollmessung mit `-NoShadow` (alle Gegner ohne
   Schattenwurf) senkte `enemies300` von 18.024 auf 6.641 Draw Calls (135 → 87 ms). Der
   Shadow-Pass der bis zu 17 Solid-Meshes pro Sturmtruppler war der Hauptengpass.
2. **Gegner-Visual-LOD** (`enemy.gd`, `enemy_visual.gd`): Kamerakegel-Frustum einmal pro
   Physik-Frame gecacht; Gegner außerhalb werden ausgeblendet und nicht animiert (Bewegung,
   Gameplay, Pooling unverändert). Ab 20 m Kameraentfernung: `cast_shadow = OFF` und
   Animation mit 30 Hz (Bewegung bleibt 60 Hz). `_lod_hidden`/`in_frustum` werden im
   Benchmark mit ausgegeben (Kontrolllauf: 100/100 bzw. 300/300 sichtbar, kein Frustum-Fehler).
   Headless (`DisplayServer.get_name() == "headless"`) ist das LOD aus.
3. **Lebensbalken:** `_update_health_bar_position()` bricht bei unsichtbarem Balken ab.
4. **Support-/Technikerlogik:** 10-Hz-Akkumulator in `Game._process` statt 60-Hz-Durchlauf
   über alle aktiven Gegner (Wirkung identisch; direkte Aufrufe in Tests unverändert).
5. **Audio-Schleifen:** `_update_audio_loops` läuft nur über aktive AT-ST/AT-AT-Schleifen
   (`_enemy_loops`) statt über alle Gegner mit String-Formatierung.
6. **Struktur:** `WaveBriefing` aus `Game` ausgelagert (reine Textaufbereitung, keine
   Laufzeitwirkung); Test-Runner mit Auswahl/Zeitmessung; Werkzeuge und Karten siehe
   `docs/architecture/ARCHITECTURE_AUDIT.md`.

### 9.3 CPU-Hotspots und Einordnung

- Bei `enemies300` nachher: Renderer/Shadow-Submission dominiert weiterhin (Frame 33,8 ms
  bei 13,2 ms Process + 18,0 ms Physics). Die Physikzeit bleibt mit 300 voll animierten
  Gegnern im Kamerabild bei ~18 ms (Posen, Bodenkontakt, PathFollow3D); weitere Entlastung
  nur über Modellteile-Zusammenfassung (Draw Calls) oder noch stärkeres Animations-LOD
  mit sichtbarem Qualitätsverlust – bewusst nicht ohne Auftrag umgesetzt.
- Reguläre Spielwellen (≤ 40 Gegner) bleiben im Present-Limit (110 FPS). VSync ist im
  Spiel standardmäßig aktiv (Ziel 60 FPS). Keine Gameplay-Werte geändert.
- Speicher: keine neuen dauerhaften Allokationen pro Frame; LOD nutzt statische Caches und
  zwei Flags je Gegner. Pools (`NodePool`, `ProjectilePool`) unverändert; Testlauf ohne
  neue Leaks/Warnungen (siehe `PROJECT_STATUS.md`).

### 9.4 Verbleibende Engpässe

- Shadow-Pass weit sichtbarer Gegner (≥ 20 m bewusst ohne Schatten; Nahbereich voll).
- Anzahl starrer Mesh-Teile pro Gegner (Sturmtruppler inkl. arktischer Zusatzteile) – Kandidat
  für eine spätere Zusammenfassung starrer Teile (siehe `ARCHITECTURE_AUDIT.md` §4).
- HUD- und Game-Dateigröße (Wartbarkeit, nicht Laufzeit).

---

## 10. Grafik-Überholung (27.12.2026, echtes Fenster 1920×1080)

### 10.1 Was geändert wurde (nur Darstellung, keine Gameplay-Werte)

- **`shaders/hardsurface.gdshaderinc`** (alle festen Oberflächen: Gegner, Türme, Helden,
  Echo Base, Gebirge, Sternenzerstörer): feine Körnung (`micro_amount`, zwei Noise-Oktaven),
  abgeplatzte Farbe legt Metall frei (`metallic_wear`), Plattenfugen und Körnung als
  Normalen-Relief (`bump_height`, Bildschirm-Ableitungen, keine UV nötig), Kanten-AO.
- **`shaders/hoth_snow.gdshader`:** Körnung (`micro_strength`), Eiskristall-Funken
  (`sparkle_strength`), Fels auf steilen Hängen (Vertex-Blau = Hangneigung, geschrieben in
  `hoth_terrain.gd::_terrain_color`), Mulden-AO. **`hoth_ice.gdshader`:** innere Bruchlinien.
  **`hoth_road.gdshader`:** Funken in den Fahrspuren, Fahrspuren auf Rauheit 0,08.
  **`hoth_sky.gdshader`:** hohe Eisschleier, Horizont-Dunst zur Sonnenseite.
- **Effekte:** `fx_util.gd` gibt Partikel-Billboards eine weiche radiale Lichtpunkt-Textur
  (64×64 `GradientTexture2D`, kein importiertes Bild) und additiven Energien einen
  HDR-Faktor 1,55; Leuchtteile der Gegner `enemy_visual.gd` Faktor 2,3 (über der Glow-Schwelle
  1,42). `combat_fx.gd` nutzt einen festen Pool aus 4 schattenlosen `OmniLight3D`-Blitzlichtern
  (keine Knoten zur Laufzeit).
- **Neue Optionen:** `debanding` (`Viewport.use_debanding`), `tonemap` (`tonemap_mode`),
  `height_fog` (`fog_height`/`fog_height_density`), `ssr` (`ssr_*`). Profil „Hoch“:
  Debanding an, ACES, Bodendunst niedrig, SSR niedrig.

### 10.2 Kurzmessung (`tools/performance/run_bench.ps1`, 4 s + 2 s Warmup, VSync aus)

Vergleich der neuen Standardwerte gegen identische Einstellungen mit Debanding aus,
Bodendunst aus und SSR aus (`quality=custom`, sonst unverändert):

| Szenario | „Hoch“ (neu) | ohne Debanding/Bodendunst/SSR | Einordnung |
|---|---|---|---|
| `enemies100` | 103,4 fps · 9,67 ms | 102,6 fps · 9,75 ms | Differenz in der Streuung (Baseline 95–100 fps) |
| `enemies300` | 24,7 fps · 40,51 ms | 19,0 fps · 52,69 ms | CPU-/Physik-gebunden, kurze Läufe streuen stark (Baseline ~23 fps) |
| `combat` | 100,5 fps · 9,96 ms | 97,6 fps · 10,25 ms | Differenz in der Streuung |
| `wave8` | 110,1 fps · 9,09 ms | 109,9 fps · 9,10 ms | Present-Limit |

- Die 4-s-Läufe belegen **keinen messbaren Regress** durch die neuen Standardeffekte; sie
  sind kein Ersatz für die 60-s-Baseline. Die teuren Stufen (SSR hoch, Schatten Ultra, MSAA,
  Supersampling) wurden nicht einzeln vermessen und sind nur als Option wählbar.
- GPU-Zeit war laut Audit nie der Engpass (1,7–4,5 ms); die neuen Shader kosten wenige ALU
  pro Pixel (Körnung 2 Noise-Oktaven, Relief 4 Ableitungen), ohne neue Texturen.
- **Fenster-QA:** `-Scenario levels` 610 Checks ok, 0 Fehler, 97 Screenshots, Exit 0
  (Lauf `eb_levels2`); `-Scenario campaign` 210 Checks ok, 0 Fehler, 37 Screenshots
  (Lauf `eb_qa9`); `-Scenario smoke` 0 Fehler.

---

## 11. Low-Poly-Geometrie-Pass (27.12.2026, echtes Fenster 1920×1080)

### 11.1 Was geändert wurde

- Alle noch glatt schattierten oder hoch aufgelösten Godot-Primitive (`SphereMesh`,
  `CylinderMesh`, `TorusMesh` mit bis zu 80 bzw. 120 Segmenten und glatten Normalen) sind
  durch facettierte Meshes mit flachen Normalen ersetzt:
  `HothGeometry.build_cyl_mesh`, `build_torus_mesh`, `add_torus`, `build_icosphere_mesh`.
  - **Holo-Projektor** (`hologram_projector.gd`): Sockel/Plattformen 10–12 Seiten statt
    48–80; Torus-Körper 20–28 Abschnitte mit 4-kantigem Querschnitt statt 48–88 × 6–8;
    `CoreLens` 320 Dreiecke statt 36×16-Sphäre; Projektionskegel 16-seitig mit 1 Ring statt
    40×16; Gantry-Ringe 28–44 statt 64–128 Abschnitte; Moten 20 Dreiecke statt 6×3-Sphäre.
  - **Planet** (`planet_projection.gd`, `galaxy_planet_data.gd`): Oberfläche Hoth 1280
    statt 5120 Dreiecke (Subdivisions 4→3), Platzhalter 320 statt 1280 (3→2); Wolken,
    Atmosphäre und HoloGrid sind facettierte Ikosaeder im selben Facettenraster
    (je 1280 Dreiecke); Orbit-Ringe 36/40/40 statt 88/104/120 Abschnitte.
  - **Missionsmarker:** 10-seitige Scheibe, Ikosaeder-Kern, Torus-Ringe mit 12–16
    Abschnitten und 3–4-kantigem Querschnitt.
  - **Effekte/Welt:** Schutzkuppel (Ikosaeder, 320 Dreiecke), Reparaturfunke, Feuerball
    (80), Glut/Rauch/Blitz (20), Motorleuchten von Sternenzerstörer/Venator/Jägern/Sky-
    Speeder und Dampfschwaden als Ikosaeder; Sabre-Klingen, Versorgungsstrahl, Eisdecke und
    Verbindungsstrahlen als facettierte Zylinder.
- Nicht geändert: Gegner, Türme, Helden, Echo Base, Felsen, Eisspitzen, Terrain und Schiffe
  waren bereits flach schattierte `HothGeometry`-Meshes. Die Streak-Blobs in
  `space_backdrop.gd` sind 8–10-seitige, rein shader-getriebene Leuchtkörper und bleiben.

### 11.2 Messung

Kein neuer Bench-Lauf; Zahlen aus dem Fenster-QA-Lauf `-Scenario campaign` (1920×1080,
identische Kameras wie `eb_qa9`):

| Kennzahl (Übersicht / Hoth-Zoom / Karte offen) | Grafikrunde (`eb_qa9`) | Low-Poly-Pass (`eb_lp1`) |
|---|---|---|
| Draw Calls | 232 / 265 / 351 | 232 / 265 / 351 |
| Primitive | 80 756 / 85 998 / 91 531 | 50 442 / 52 998 / 58 538 (−37 %) |
| Ø FPS / ms | 110,0 / 9,09 | 110,0 / 9,10 (Present-Limit) |

- Rund 30 000 Primitive weniger in der Systemansicht, gleiche Draw Calls, keine neuen
  Texturen oder Materialien. Im Hoth-Spiel ist die Bildrate ohnehin präsentationsgebunden
  (110 fps in der Level-QA); die Ersparnis der Effekt-Meshes ist dort klein.
- Fenster-QA Low-Poly-Pass: `campaign` 210 Checks ok, 0 Fehler, 37 Screenshots, Exit 0
  (`eb_lp1`); `levels` 610 Checks ok, 0 Fehler, 97 Screenshots, Exit 0 (`eb_lp2`).

## 12. Ruckler beim Auswählen und Platzieren behoben (27.12.2026, echtes Fenster 1920×1080)

### 12.1 Ursache (Messsonde, RTX 4070, D3D12, nach Wechsel auf Ultra)

- `TowerVisual.build()` ist reine GDScript-Geometrie und kostete 31–75 ms je Modell.
  `PlacementPreview.configure()` rief es bei jeder Bauauswahl (Geist), `Tower._ensure_visual()`
  bei jedem Platzieren (bzw. jedem Neukonfigurieren) auf.
- Nach einem pipeline-relevanten Grafikwechsel (Ultra = MSAA 4x, SSR, SSAO) kompilierte der
  Renderer beim ersten Zeichnen der Modelle zusätzlich Pipelines (Surface/Draw-Spezialisierungen).
- Ausgangsmessung: Bauauswahl 33–66 ms (surf+1..3, draw+2..3), Platzieren 43–85 ms.

### 12.2 Lösung

- **`TowerVisualPool` (`scripts/entities/tower_visual_pool.gd`):** baut je Typ × Ausführung
  (4 × 3 = 12) einmal eine Vorlage (`prewarm()` beim Laden der Szene, 458 ms headless gemessen).
  `acquire()` liefert eine Kopie per `TowerVisual.clone_from()` (1,0–2,1 ms headless): Kinder per
  `duplicate()`, Meshes und statische Materialien geteilt, Leucht-/Mündungsfeuer-/Klingenmaterialien
  dupliziert; `CharacterRig` wird mit `setup()` neu aufgebaut, `AhsokaRig.duplicate_rebound()`
  erzeugt ein eigenes Rig mit eigenen Klingenspuren-Meshes. `release()` legt Kopien in den Vorrat
  zurück; erneutes `acquire()` kostet 0,03–0,08 ms. Zähler: `build_count`, `clone_count`,
  `reuse_count`, `release_count`.
- **Bauvorschau (`placement_preview.gd`):** Geister-Cache je Typ; `prewarm()` baut alle vier einmal,
  `configure()` blendet nur um. `get_ghost_visual()`/`get_ring_node()` liefern Vorlagen fürs Warm-up.
- **`VisualWarmup` (`scripts/game/visual_warmup.gd`):** Unter-Viewport (480×270, `own_world_3d = false`,
  spiegelt MSAA, AA, TAA, Debanding, 3D-Skalierung), eigene Render-Ebene `1 << 19`, Bühne bei
  `(0, −6000, 0)`, eigene Kamera/Lampe (Schatten aktiv). 16 Aufträge: Ringe, je Typ Geist und
  drei Ausführungen, alle Gegnertypen plus Sturmtruppler-Variante; je Auftrag 2–12 Frames, Abschluss
  bei zwei stabilen Pipeline-Zählern. `Game._sync_warmup_signature()` startet es bei Änderungen an
  Qualität, MSAA, AA, TAA, Skalierung, SSAO, SSR, Glow, Schatten, Nebel, Tonemapping oder Debanding.
- **`Game._ready()`:** Pool-Prewarm vor dem Warm-up-Setup; `start_new_game()` ruft
  `request_warmup("battle")`.

### 12.3 Messung nachher (gleiche Sonde, 1920×1080, Ultra nach Grafikwechsel)

| Aktion | Vorher | Nachher | Pipeline-Kompilierungen nachher |
|---|---|---|---|
| Grafikwechsel + 2,5 s warten | 13 Frames > 16,7 ms, max. 139 ms | 3 Frames > 16,7 ms, max. 51 ms | surf+22 draw+16 spec+16 (im Warm-up) |
| Bauauswahl (Geist), alle 4 Typen | 33–66 ms | 9,2–9,8 ms, 0 Frames > 16,7 ms | 0 / 0 / 0 |
| Erstes Platzieren je Typ | 43–85 ms | 16,1–20,9 ms, max. 1 Frame > 16,7 ms | Klon-Soldat surf+1 spec+1, Ahsoka surf+2 draw+2 spec+3, Schwerer/Anakin 0 |
| Zweites Platzieren gleicher Typen | 49–81 ms (Neubau) | 12,3–13,1 ms, 0 Frames > 16,7 ms | 0 / 0 / 0 |

- Frame-Grundtakt im Messfenster: 8,3–9,6 ms. Die Sonde (`tools/qa/qa_hitchprobe.gd`) war temporär
  und ist nach der Messung entfernt; die Reproduktion nutzt `tests/test_visual_warmup.gd` (Logik)
  und `VisualWarmup.get_job_labels()`/`get_job_spawn_ms()` (Diagnose).
- Verbleibende Einzelspitze beim ersten Platzieren: CPU-Anteil (Klon, Ringe, Sound-Loop der Jedi)
  plus bei Ahsoka zwei Klingenspuren-Pipelines; kein Dauerzustand.
