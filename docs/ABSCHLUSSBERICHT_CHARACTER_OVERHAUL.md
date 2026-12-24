# Abschlussbericht – Character Overhaul, Bugfixing und Animations-Überarbeitung

Stand: **24.12.2026** · Projekt: Star Fight (Godot 4.8, GDScript, Forward+)

Dieser Bericht beschreibt den tatsächlichen Endzustand nach den acht Phasen des Auftrags
„Große Qualitätsüberarbeitung – Bugfixing, Character Redesign und Animation Overhaul“.
Nicht ausgeführte oder nicht geprüfte Punkte sind am Ende ausdrücklich als solche benannt.

## Kurzfassung

| Bereich | Ergebnis |
|---|---|
| Tests | **29 Suiten, 289 Tests, 289 bestanden, 0 fehlgeschlagen** (Headless, Exit 0); neue Suite `tests/test_character_overhaul.gd` mit 13 Tests |
| Smoke-Test | `scenes/main.tscn`, 150 Frames Headless: **0 Fehler** (Exit 0) |
| Fenster-QA | nur **2560 × 1440**; 31 Aufnahmen gesichtet (Menü, Figuren, Gegner, Gameplay, Läufer), Sammlung in `docs/screenshots/character_overhaul_2560x1440/` |
| Performance | 2560 × 1440, 8 Türme (Stufe 1–3), 22 Gegner inkl. 2 AT-AT und 4 AT-ST: **110,0 fps Ø** (System-/Present-Limit der Messmaschine), **1 %-Low 88,4 fps**; mit 2× Supersampling (intern 5120 × 2880): 109,9 fps Ø, 1 %-Low 82,9 fps |
| Spielwerte | unverändert: Einheiten, Preise, Schaden, Reichweiten, Wellen, Ökonomie, Pools, Platzierung, Architektur |

---

## Phase 1 – Vollständiges Bugfixing

Gefundene und behobene Fehler (alle im echten Fenster bei 2560 × 1440 nachgeprüft):

1. **Eckklammern im Hauptmenü außerhalb des Rahmens:** `MenuFrame._draw` zeichnete die vier Eckwinkel außerhalb des Bildrands, sie waren abgeschnitten bzw. lagen auf der Kante. Jetzt nach innen versetzt; in allen Menüaufnahmen sichtbar (Bilder 01–03).
2. **Veralteter Fußzeilentext links:** ersetzt durch „Steuerung in den Einstellungen frei belegbar · Handbuch unter Hilfe & Anleitung“ (`FOOT_LEFT_TEXT`); die Erwartung in `tests/test_main_menu.gd` wurde entsprechend angepasst (einzige geänderte Bestandsprüfung).
3. **Weltraumnebel als unruhige diagonale Schleier:** im `space_sky`-Shader (`shaders/hoth_sky.gdshader`) als bandparallele Streifenflachstufen neu aufgebaut; ruhiger Verlauf, keine harten Kanten.
4. **Leitstern ohne Struktur:** Kern, Hof und Strahlenspitzen ergänzt; er sitzt jetzt frei über den Schiffen.
5. **TIE-/X-Flügler-Staffeln überlagerten sich:** Phasen in `scripts/world/space_backdrop.gd` gespreizt; die Jäger ziehen getrennt ihre Bahnen.
6. **Mond außerhalb des Bildes bzw. auf dem Leittext:** `MOON_POSITION` in `space_backdrop.gd` schrittweise korrigiert (zuletzt `Vector3(-190, -104, -800)` → überlappte den Text) und final auf `Vector3(-153, -287, -800)` gesetzt. Der Mond steht jetzt unten mittig unter dem Sternenzerstörer; keine Überlappung mit Text oder Kommandozentrale (Bilder 01–03).
7. **Parse-Fehler im Ahsoka-Modell (während der Arbeit):** der neue Brauen-Balken rief `add_box` mit Basis-Argument auf → auf `add_box_basis` umgestellt; Fensteraufnahme bestätigt.

Im Zuge der Neugestaltung außerdem korrigiert (Sichtprüfung der neuen Modelle, keine Altfehler):

- Anakin: Mantelseitenbahnen auf Stufe 2 schmaler, Augen kleiner, Idle-Klinge zeigte anfangs in den Boden, Hieb-1-Strike-Winkel zu flach – alles korrigiert und neu geprüft.
- Klon-Soldat: Mündungsfeuer war zu groß → verkleinert (Stern aus Ikosaeder + Kegel).
- Sturmtruppler-Kommandant: Bruststreifen zu breit und Kama-Saum zu lang → schmaler, kürzer.

Nicht gefunden wurden reproduzierbare Fehler in Ökonomie, Wellenwechsel, Platzierung, Zielerfassung, Pools oder Neustart; diese Systeme wurden nicht verändert und laufen weiter durch die bestehenden Tests.

---

## Phase 2 – Vollständiges Redesign der Charaktermodelle

### Neue Struktur

- **`scripts/entities/character_rig.gd` (`CharacterRig`)**: echtes `Skeleton3D`-Rig mit Rigid-Skinning. 20 Standardknochen (`pelvis, spine, chest, neck, head, clav_l/r, uarm_l/r, farm_l/r, hand_l/r, thigh_l/r, shin_l/r, foot_l/r`), optionale Extra-Knochen, Skin mit Bind-Posen in Ruhelage. Knochenrotationen und Wurzel-Offsets werden pro Knochen gesetzt und in einem Schritt auf das Skelett geschrieben (`apply()`); Meshes hängen über `attach_mesh()` mit `skin` und `skeleton`-Pfad am Skelett.
- **`scripts/world/hoth_geometry.gd`**: `active_bone` – beim Bau wird jeder Vertex mit Knochenindex und Gewicht 1 versehen (rigides Skinning), `begin()`/`commit()` setzen zurück.
- **`scripts/entities/char_models.gd` (`CharModels`)**: neue prozedurale Baupläne `build_clone(...)` (501st/212th, Soldat/Schwerer, Stufe 1–3) und `build_anakin(...)` (Stufe 1–3) sowie `build_sabre_hilt(...)` für einen detaillierten Lichtschwertgriff.
- **`scripts/entities/tower_visual.gd`**: Klone und Anakin werden vollständig über `CharacterRig` gebaut; die alten Klon-Builder (`_add_trooper`, `_spawn_rifle`) sind entfernt.

### Verworfene und ersetzte Altmodelle

- **Klon-Soldat und Klon-Schwerer:** alte Teil-Modelle aus `tower_visual.gd` vollständig verworfen und durch neue, geskinnte Modelle ersetzt.
- **Anakin:** altes Teil-Modell verworfen und neu als geskinnte Figur mit Umhang-Knochen gebaut.
- **Ahsoka:** Beibehaltung des bewährten eigenen Rig-Systems (`ahsoka_rig.gd`) laut Vorgabe (Drehbewegung als Referenz); das **Modell** wurde im Bestand überarbeitet (Gesicht mit Augen, Brauen, Lippen, Halsband; Gürtelmagazine; Knieplatte; Schwertgriffe mit Wächter und zweitem Schalter; schmalerer Halo/Kern).
- **Sturmtruppler:** Helm, Kommandanten-Details und Rüstungsteile neu modelliert; das Part-System (`Torso, Head, ArmL, ArmR, LegL, KneeL, LegR, KneeR`) und die öffentliche API blieben erhalten.
- **AT-ST / AT-AT:** Modelle unverändert (Sichtprüfung in den Gameplay-Aufnahmen, keine Inkonsistenz zum Stil gefunden).

### Figuren und Budgets (gezählte Dreiecke, Vertex-Summe der `Head`-Meshes)

| Figur | Stufe 1 | Stufe 2 | Stufe 3 | Höhe | Budget |
|---|---|---|---|---|---|
| Klon-Soldat (501st, Blau) | 4 156 Tris (12 468 Verts) | 15 632 Tris (2 Klone) | 35 544 Tris (3 Klone) | 1,88 | je Figur ≤ 9 000 |
| Klon-Schwerer (212th, Orange) | 5 384 Tris (16 152 Verts) | 5 476 Tris | 5 636 Tris | 1,94 | je Figur ≤ 9 000 |
| Ahsoka Tano | 3 752 Tris (11 256 Verts) | 4 048 Tris | 4 170 Tris | 2,09 | je Figur ≤ 9 000 |
| Anakin Skywalker | 3 692 Tris (11 076 Verts) | 3 872 Tris | 4 112 Tris | 1,96 | je Figur ≤ 9 000 |
| Sturmtruppler | 4 184 Tris | – | – | 1,87 | ≤ 9 000 |
| Sturmtruppler-Kommandant | 4 472 Tris | – | – | 1,87 | ≤ 9 000 |
| AT-ST / AT-AT (unverändert) | 4 568 / 8 176 Tris | – | – | – | ≤ 12 000 / 20 000 |

Der Klon-Soldat baut den Körper einmal je Figur; bei Stufe 2 und 3 teilen sich die Klone einer Gruppe dieselben `ArrayMesh`-Ressourcen (nur Skelett und Pose sind je Klon eigen).

### Charakteristische Merkmale

- **Beide Klone:** neuer Helm mit T-Visier, Belüftung und Antenne, Brustpanzer mit Bauchplatten, Schulterplatten, Arm- und Beinschienen, Handschuhe, Stiefel, Rückenplatte, Blaster mit Zielfernrohr, Kühlrippen, Schaft, Leuchtstab und Magazin.
  - **Klon-Soldat (501st):** blaue Truppmarkierungen an Helm, Brust, Schultern, Armen und Beinen; E-11-artiger Blaster; je Stufe ein Klon mehr in versetzter Formation.
  - **Klon-Schwerer (212th):** orangefarbene Markierungen, Kama, Schulterpauldron, Bandelier mit Zellen, breiterer Stand und schwerer Ionenblaster mit Emissionstrommel, Kühlrippen, Leuchtspulen und Griff. Stufe 2: Ionen-Rucksack mit Kondensatorspule, Energiezelle und Zielantenne; Stufe 3: zusätzlich schwerer Schulterpanzer, Zusatz-Brustplatte mit Leuchtfeld, zweite Kondensatorspule, Zweibein-Stütze und zweiter Unterlauf-Emitter (Waffe). Auch am Helm/Torso ergänzen Stufe 2 und 3 sichtbare Geometrie.
- **Anakin:** Tunika und Jedi-Tabard mit gekreuzten Riemen, Kapuze/Umhang (ab Stufe 2 als geskinnte Bahnen an den Knochen `cape_l`/`cape_r`), Stiefel, mechanischer rechter Arm, Frisur mit Narbe, Gesicht mit Augen; Stufe 3: dunkle Brustplatte, Stahl-Schulterplatten, Kyber-Schließe, Stulpen. Detaillierter Lichtschwertgriff (`Hilt`) mit neuem blauen Klingenaufbau.
- **Ahsoka:** Togruta-Kopf mit Montrals und Lekku, blau-weiß gestreifte Kopftentakel, Akul-Zahn-Kette, Gesicht, Gürtel mit Magazinen, Knieplatte; zwei grüne Lichtschwerter (Hauptklinge und Shoto) mit Wächter und Schaltern; Stufe 2/3 wie bisher mit Umhang-Aufwertung.
- **Sturmtruppler:** neue eckige Helmkalotte in drei Loft-Stufen, Finsterblick-Visier mit Brauenkante, Atemmaske mit Mundgitter (vier Schlitze), runden Filterdosen und Schläuchen, Kinnplatte, Ohrenkapseln, Nackenschutz.
  - **Kommandant (Variante 1):** orangefarbener Doppel-Schulterpanzer, Schläfenbalken und Helmringe, Rangefinder mit bernsteinfarbenem Leuchtpunkt, dunkler Kama-Rock mit orangefarbenem Saum, schmale Bruststreifen, Zusatzmagazine am Gurt.

---

## Phase 3 – Neuentwickelte Animationen

- **Klonkrieger (`CharacterAnim.clone_pose`):** Waffenarm bleibt exakt in der Anschlaghaltung (Blaster sitzt fest an der rechten Hand, linke Hand stützt), dadurch ruhige Mündung und exakt reproduzierbarer Rückstoß. Der Helm scannt in Bereitschaft langsam hin und her; mit `set_engaged(true)` blendet die Kopf-/Stützhandbewegung weich in eine ruhige Zielhaltung. Beim Schuss federn Schulter, Ober-/Unterarm, Brustkorb und Kopf minimal mit; der Waffenhalter fährt nach hinten oben und kehrt innerhalb von 90 Frames auf ±0,002 an die Ruhelage zurück. Mehrere Klone je Stufe laufen mit versetzter Phase.
- **Anakin (`CharacterAnim.anakin_pose`):** eigener Pose-Automat mit Ruhehaltung, Kampfhaltung (Ziel erfasst), drei im Wechsel laufenden Hieben (Hieb 1 Überkopf, Hieb 2 Rückhand, Hieb 3 Stich – jeweils Ausholen, Schlag, Nachschwingen und Rückkehr in die Kampfhaltung), Wurf (Klinge kurz ausgeblendet, Arm stößt vor, Klinge kehrt an die Hand zurück) und Treffer-/Kick-Überlagerung. Das Lichtschwert folgt der rechten Hand (`hand_r` + `SABRE_GRIP`), der Umhang schwingt an den Knochen `cape_l`/`cape_r` mit. Alle Übergänge laufen über weiche Blends; ohne Ziel kehrt Anakin in die Ruhehaltung zurück.
- **Ahsoka:** Rig-Engine, Angriffe, Drehbewegung des rechten Lichtschwerts, Klingen-Trails und Shoto-Wurf sind **unverändert erhalten** (Referenzvorgabe). Die neue Modellgeometrie hängt an denselben Knochen; der Test bestätigt den weiten Fegbogen der rechten Klinge (> 1,8 rad) und die sichtbare Lichtspur während des Schlags.
- **Sturmtruppler (`EnemyVisual`):** neuer Gang mit Hüftschwung, kräftigerer Kniebeuge (auch in der Schwungphase), Gewichtsverlagerung (Körper hebt/senkt sich), Rumpfdrehung gegen die Beine, Armschwung, Kopfnicken und Becken-Offset; in Idle ruhen die Beine (`LegL.rotation.x = 0`), der Helm scannt. Neue Schussanimation `play_fire()` / `is_firing()`: Rückstoß in Wurzel, rechtem Arm, linkem Arm, Rumpf und Kopf, klingt nach 0,24 s vollständig ab. Trefferzucken und Todesanimation (45-%-Pose, Ausblenden, Aufräumen per `reset()`) funktionieren unverändert mit der neuen Pose.
- **AT-ST / AT-AT:** Laufanimationen unverändert; im Fensterlauf (Gameplay-Aufnahmen 05) überprüft: Beine, Gewichtsverlagerung und Rumpfbewegung wirken im Spiel stimmig, kein Handlungsbedarf festgestellt.

---

## Phase 4 – Integration in das bestehende Spiel

- `TowerVisual`-API unverändert: `build`, `get_barrels`, `get_muzzles`, `get_model_height`, `play_fire`, `play_upgrade`, `advance`, `set_attack_period`, `set_engaged`. `tower.gd` dreht weiterhin `Head` auf das Ziel; alle Posen laufen relativ im Rig, die Gameplay-Position eines Turms ändert sich nicht.
- Klone: `Rig0..Rig2` unter `Head`, Blasterhalter und Mündungen wie bisher (`Head/BarrelN/Rifle`, `/Muzzle`, `/Muzzle/MuzzleFlash`), Mündungsfeuer sternförmig (Ikosaeder 0,20 + Kegel; schwerer Werfer 0,28). `play_fire` liefert weiter die Mündungsposition für Projektile.
- Anakin: `Head/Rig`, `Head/Barrel0` mit `Blade` und neuem `Hilt`; `set_attack_period` legt Hieb- und Wurfdauer aus der Feuerrate fest; `play_fire(true)` ist der Wurf (ab Stufe 2).
- Gegner: Pooling, `PathFollow3D`, Zustände (`idle`, `move`, `hit`, `death`), Trefferblitze und Todes-Timing unverändert; `EnemyVisual` arbeitet weiter mit dem Part-System.
- Upgrades: Stufe 2/3 ergänzen bei allen vier Einheiten sichtbare Geometrie (Test `test_visual_design.gd` und neue Rig-Tests).
- Werte, Wellen, Ökonomie, Platzierungsregeln, Pools und Architektur: nicht verändert.

## Phase 5 – Visuelle Effekte

- Mündungsfeuer der Blaster verkleinert und als Stern (Ikosaeder + Kegel) aufgebaut, sitzt an der neuen Mündung; Rückstoß am Waffenhalter mit Rotation.
- Ahsoka: Klingenkern/-halo schmaler, Trails und Schoto-Wurf unverändert; Anakin: neue blaue Klinge mit Halo.
- Trefferblitze, Projektile, Explosionen, Rauch und Schneestaub sowie Todes- und Upgrade-Effekte blieben im bestehenden „Eis & Stahl“-Stil unverändert.

## Phase 6 – Performance

Messung im echten Fenster, 2560 × 1440 randlos, Forward+ (D3D12), NVIDIA GeForce RTX 4070, 8 Türme (Stufe 1–3, alle vier Typen), 22 aktive Gegner (Sturmtruppler, 4 AT-ST, 2 AT-AT), HUD an.

| Szenario | Ø FPS | Median | 1 %-Low | Schlechtester Frame |
|---|---|---|---|---|
| Gameplay ohne Gegner (8 Türme) | 110,0 (9,09 ms) | 112,3 fps | 96,4 fps (10,37 ms) | 10,49 ms |
| Gefecht, 22 Gegner | 110,0 (9,09 ms) | 111,2 fps | 88,4 fps (11,32 ms) | 17,02 ms |
| Gefecht, 2× Supersampling (intern 5120 × 2880) | 109,9 (9,10 ms) | 111,0 fps | 82,9 fps (12,07 ms) | 15,71 ms |

- 110,0 fps ist das Present-Limit der Messmaschine (wie schon im Vorbericht `docs/ABSCHLUSSBERICHT_VISUAL.md`): Leer- und Gefechtsszene liegen identisch am Deckel. Die 1 %-Low-Werte liegen in allen Szenarien deutlich über 60 fps; das Ziel „≥ 60 FPS bei 2560 × 1440“ ist erreicht, die Messung stößt an den Systemdeckel.
- Maßnahmen: gemeinsame Meshes innerhalb einer Klon-Gruppe, geteilte Materialien aus der Materialbibliothek, ein `Skeleton3D` mit 20–22 Knochen je Figur, rigides Skinning ohne Gewichtsberechnung, starre Posen-Arrays ohne Allokationen in `advance()`, Posen nur für lebende Instanzen, Pooling unverändert.

## Phase 7 – Qualitätssicherung und Tests

- **Headless-Testlauf:** 29 Suiten, **289 Tests, alle grün** (Exit 0). Die 276 Bestandstests blieben erhalten (einzige Anpassung: Fußzeilentext in `test_main_menu.gd`).
- **Neue Suite `tests/test_character_overhaul.gd` (13 Tests):**
  - Rig: Humanoid-Skelett mit 20 Knochen + Extras, Elternbeziehungen, Ruhelagen, Skin-Bind-Posen, Posen schreiben korrekt aufs Skelett, `reset_pose` exakt.
  - Klone: geskinnte Meshes am Rig-Skelett, kein Haut-Mesh, unterschiedliche Geometrie Soldat/Schwerer, Dreiecksbudget, Rigs und Blaster je Stufe (1/2/3), saubere Neuerzeugung beim Typwechsel, Blaster an der Hand, Lauf in Blickrichtung, Zielhaltung, Helm-Scan, ruhiger Anschlag, Rückstoß und exakte Rückkehr.
  - Anakin: Rig mit Umhangknochen, sichtbarer Geometriezuwachs Stufe 1→2→3, wehender Umhang, Ruhe-/Kampfhaltung, drei unterschiedliche Hiebe im Wechsel mit Rückkehr in die Kampfhaltung, Wurf (Klinge aus/ wieder an der Hand), Rückkehr in die Ruhehaltung.
  - Sturmtruppler: neuer Helm/Kommandant mit mehr Dreiecken als der Soldat, Helm-Scan in Idle, Ruhe der Beine in Idle, Schussanimation (`play_fire`/`is_firing`, Rückstoß, Abklingen), Gang mit Rumpfdrehung, Kniebeuge, Gewichtsverlagerung und Gegenphasigkeit, Treffer-, Todes- und Reset-Verhalten.
  - Ahsoka: eigenes Rig-System (kein `Head/Rig`), zwei Lichtschwerter mit Griffen, Trails, weiter Fegbogen der rechten Klinge und sichtbare Spur; Ahsoka und Anakin nutzen unterschiedliche Rig- und Animationssysteme.
- **Smoke-Test:** 0 Fehler.
- **Fenster-QA (nur 2560 × 1440):** Alle Aufnahmen sind echte `get_texture().get_image()`-Screenshots aus Godot-Fensterläufen mit `EB_SETTINGS_PATH` (echte Nutzer-Einstellungen unberührt). Gesichtet wurden Menü (3), Ahsoka (5), Anakin (6), Klone (6), Sturmtruppler (5), Läufer (1), Gameplay (5). Die Figurenaufnahmen entstehen auf neutralem Studiountergrund mit Aufnahmekameras, die Gameplay-Aufnahmen im echten Spiel mit HUD (vier Türme auf Stufe 3, Sturmtruppler-/Kommandanten-Gefecht, AT-ST/AT-AT mit Boss-Leiste).
- **Screenshot-Sammlung:** `docs/screenshots/character_overhaul_2560x1440/` (31 PNG, volle Auflösung 2560 × 1440):
  - Menü: `01_hauptmenue_a/b/c`
  - Ahsoka: `ahsoka_01_idle`, `ahsoka_02_kampfhaltung`, `ahsoka_03_angriff`, `ahsoka_04_seitenansicht`, `ahsoka_05_kopf`
  - Anakin: `anakin_01_front`, `anakin_02_seite`, `anakin_03_kopf`, `anakin_04_kampfhaltung`, `anakin_05_hieb`, `anakin_06_hieb_zwei`
  - Klone: `klone_01_alle_stufen`, `klone_02_schwerer`, `klone_03_helm`, `klone_04_feuer`, `klone_05_schraegansicht`, `klone_06_rueckansicht`
  - Sturmtruppler: `sturmtruppler_01_idle_und_kommandant`, `sturmtruppler_02_helm`, `sturmtruppler_03_lauf`, `sturmtruppler_04_lauf_schraeg`, `sturmtruppler_05_tod`
  - Läufer: `laeufer_01_atst_und_atat`
  - Gameplay: `gameplay_01_uebersicht_stufe3`, `gameplay_02_tuerme_nah`, `gameplay_03_gefecht_a`, `gameplay_04_gefecht_hoehpunkt` (Kampfszene mit Klonen, Sturmtrupplern und grüner Lichtschwertspur), `gameplay_05_laeufer_und_boss`
- **Nicht automatisiert geprüft:** menschliche Bedienung mit Maus/Tastatur über alle Menü- und Spielpfade (nur skriptgesteuerte Fensterläufe und die bestehenden Interaktionstests), Langzeitspielbarkeit über alle zehn Wellen, andere Hardware/Treiber als die Messmaschine, Gamepad. Kurze Gameplay-Videoaufnahmen wurden nicht erstellt; die Belege sind Standbilder.

## Phase 8 – Dokumentation, Sicherung, Aufräumen

- Aktualisiert: `PROJECT_STATUS.md`, `AGENTS.md`, dieser Bericht.
- **Sicherung:** Der Ausgangsstand vor den Überarbeitungsrunden liegt im Git-Stand `63eb59d` (23.12.2026) und ist nicht angetastet. Der Endstand dieser Runde wurde zusätzlich vollständig nach `%TEMP%\eb_backup_post_overhaul\` kopiert (515 Dateien: `scripts`, `shaders`, `tests`, `docs`, `scenes`, `project.godot`, `AGENTS.md`, `PROJECT_STATUS.md`). Ein separater Backup-Ordner *vor* Beginn der Character-Überarbeitung wurde nicht angelegt.
- Keine Commits oder Pushes.
- Temporäre Dateien werden entfernt: `tmp_work/` (Skripte, Aufnahmen, Logs), `%TEMP%\eb_settings_test.cfg`, `%TEMP%\eb_settings_smoke.cfg`, `user://cap2_settings.cfg`. `user://settings.cfg` blieb unberührt.

## Verbleibende Einschränkungen und offene Punkte

- **Sturmtruppler:** Sie nutzen weiterhin das Part-System aus `EnemyGeo` (kein `Skeleton3D`); Animationen sind prozedural in `EnemyVisual`. Die neue Schussanimation (`play_fire()`) ist vorhanden und getestet, wird im laufenden Spiel aber nicht ausgelöst, weil Sturmtruppler im Original-Gameplay nicht schießen.
- **Klone im Spiel:** `tower.gd` ruft `set_engaged()` nur für die Jedi-Türme auf; die ruhige Zielhaltung der Klone ist daher derzeit nur über die API/Tests erreichbar. Im Spiel zeigen Klone Bereitschafts-Idle (Atmung, Helm-Scan, ruhiger Anschlag).
- **Ahsoka:** Das Rig-System und die Angriffsabläufe wurden auf Wunsch nicht umgebaut (Referenz), nur das Modell ergänzt.
- **AT-ST/AT-AT:** Modelle und Laufanimationen wurden nicht verändert, sondern nur im Fensterlauf überprüft.
- **LOD/Detailstufen:** Figuren haben keine LOD-Stufen (Detailgrad ist Low-Poly).
- **Sichtprüfung:** nur 2560 × 1440 (wie vorgegeben); 1280 × 720 und 1920 × 1080 wurden in dieser Runde nicht neu aufgenommen.
- **Messumgebung:** Performance-Werte stammen von einer Maschine (RTX 4070, 110-Hz-Present-Limit); die tatsächliche Leistungsgrenze des Spiels liegt oberhalb des Deckels (2×-Supersampling-Sonde).
