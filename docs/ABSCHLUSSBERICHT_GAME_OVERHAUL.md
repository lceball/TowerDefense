# Abschlussbericht – Game Overhaul: Planet-Architektur, AT-AT-Hals, Gegneranimationen, Shader-Fix

Stand: **24.12.2026** · Projekt: Star Fight (Godot 4.8 Stable, GDScript, Forward+)

Dieser Bericht beschreibt den tatsächlichen Endzustand nach dem Auftrag „Complete Game Overhaul,
Character Redesign, Animation System, Planet Architecture & Visual Quality“. Am Ende stehen
ausdrücklich die Punkte, die in dieser Runde **nicht** ausgeführt wurden bzw. aus Vorrunden stammen.

## Kurzfassung

| Bereich | Ergebnis dieser Runde |
|---|---|
| Tests | **31 Suiten, 304 Tests, 304 bestanden, 0 fehlgeschlagen** (Headless, Exit 0); vorher 29 Suiten / 289 Tests |
| Smoke | `scenes/main.tscn`, 150 Frames Headless: 0 Fehler (Exit 0) |
| Planet im Hauptmenü | Flackern an der Ursache behoben (zeitabhängige Facetten-IDs im Shader); 7 Fenster-Frames über ca. 5,5 s bei 2560×1440: Oberfläche stabil |
| Kampagnenmenü | zeigt nur **Hoth** („Eiswelt · Äußerer Rand“) und **Echo Base** („Schildgenerator verteidigen · 10 Wellen“), Chip „VERFÜGBAR“; keine Schlösser, Platzhalter oder „freigeschaltet“-Texte |
| Multi-Planeten-Architektur | `CampaignData` + `CampaignProgress`; nur Hoth/Echo Base registriert; Kosmetik-Slots leer |
| AT-AT-Hals | Kopf, Hals und Kragen neu gebaut, Hals in Rumpf und Kopf verankert, Blende deckt alle erlaubten Kopfdrehungen ab; in Idle, Lauf, Treffer und Tod geschlossen |
| Gegneranimationen | alle drei Laufanimationen neu, zweite Fassung: 3-Gelenk-Beine mit eigenem Fußteil, Compass-Gang, automatischer Bodenkontakt (kein Fuß dringt in den Boden), AT-AT-Diagonaltrott, AT-ST-Mechanikgang, Sturmtruppler-Schritt; Idle/Treffer/Tod überarbeitet bzw. beibehalten |
| Performance | 2560×1440, 8 Türme, 22 Gegner gespawnt: **109,8 fps Ø**, 1 %-Low 91,7 fps, schlechtester Frame 42,2 fps (Present-Limit ca. 110 fps); Messung mit der ersten Gait-Fassung (s. Abschnitt 11) |
| Fenster-QA | nur 2560×1440; 53 Aufnahmen in `docs/screenshots/game_overhaul_2560x1440/` (25 davon aus der überarbeiteten Gait-Fassung: 22 Studio, 3 Gameplay) |

---

## 1. Analyse und Sicherung

- Projekt vollständig gesichtet: Szenen, Shader, Entities (Charaktere, Gegner, Türme, Effekte),
  Welt (Hoth, Echo Base, Weltraum-Menü), UI (Hauptmenü, Kampagnenbildschirm, HUD), Kernsysteme,
  Tests, `AGENTS.md`, `PROJECT_STATUS.md`.
- Sicherungspunkt vor dieser Runde: `$TEMP/eb_backup_pre_overhaul2/` (578 Dateien: Skripte, Shader,
  Tests, Szenen, Docs, `project.godot`, `AGENTS.md`, `PROJECT_STATUS.md`). Zusätzlich besteht der
  Sicherungspunkt der Vorrunde `$TEMP/eb_backup_post_overhaul/`.
- Keine Commits, keine Pushes, `user://settings.cfg` des Nutzers nicht angefasst (alle Läufe mit `EB_SETTINGS_PATH`).

## 2. Flackern des Planeten im Hauptmenü (Teil 10)

### Ursache

In `shaders/space_planet.gdshader` wurde die Facettennormale `fn` mit der Eigenrotation des
Planeten gedreht (`spin = TIME * spin_speed`) und daraus die Facetten-ID berechnet
(`fid = floor(fn * 400.0 + 0.5)`). Jede Drehung änderte damit laufend die Hash-ID vieler
Facetten; deren Farbe sprang zufällig. Zusätzlich wechselte ein Wolken-Hash nur alle 25 s
schlagartig (`floor(TIME * 0.04)`), und ein harter `step(0.93, 1-nv)`-Rim war kamerawinkelabhängig.
Das Flackern war also eine echte Shader-Ursache, kein Z-Fighting und kein Überlagerungsproblem.

### Behebung

`shaders/space_planet.gdshader` neu geschrieben:

- Facetten-IDs, Farben, Polkappen und Wolken werden nur aus objektfester Normale/Position berechnet.
- Weicher `smoothstep(-0.20, 0.28, ndl)`-Rim statt harter Kante.
- `TIME` wird nur noch für ein additives, stetiges Pulsieren verwendet, nie in einer ID oder einem Hash.
- Die bestehenden Shader-Tests (`floor(fn * 400.0 + 0.5)`, `smoothstep(-0.20, 0.28, ndl)`,
  `uniform float ice_amount/cloud_amount`) bleiben erfüllt.

### Nachweis

- Fensterlauf 2560×1440, 7 Aufnahmen `menu_planet_f0` … `menu_planet_f6` im Abstand von 0,65 s
  (Menü mit bewegter Kamera und vorbeiziehenden Schiffen).
- Sichtvergleich f0 / f3 / f6: Facettenmuster und Farbflächen identisch, keine springenden Facetten.
- Pixelvergleich im Planetenbereich: mittlere Abweichung 1,44–6,11 von 255, 2,8–19,5 % Pixel
  > 10/255 zwischen aufeinanderfolgenden Frames. Die Abweichung stammt von Kameradrift und
  vorbeiziehenden Schiffen (der Bereich enthält den Sternenzerstörer), nicht von einem
  Farbwechsel der Planetenfacetten.
- **Grenze:** Es wurde keine Langzeitaufzeichnung über Minuten erstellt; geprüft sind ca. 5,5 s
  Echtzeit im Fenster plus die bestehenden automatisierten Testläufe.

## 3. Multi-Planeten- und Levelarchitektur (Teile 3, 4, 12)

### Neue Dateien

- **`scripts/core/campaign_data.gd` (`CampaignData`)**
  - `GLOBAL_STYLE_NAME = "Stylized Low-Poly Sci-Fi"`, `DEFAULT_PLANET_ID = "hoth"`,
    `DEFAULT_LEVEL_ID = "echo_base"`, `GLOBAL_UNITS = GameData.TOWER_ORDER`.
  - `PLANETS`: nur `hoth` – Biome `ice`, Untertitel, Seed 11, `icon_kind`, Palette-/Lichtprofil,
    Atmosphäre (130 Schneeflocken), Wetter `snow`, Gegner `["stormtrooper","atSt","atAt"]`,
    Level `["echo_base"]`, leeres Kosmetik-Theme.
  - `LEVELS["hoth/echo_base"]`: Karte `echo_base`, Wellen aus `GameData.WAVES`, Ziele
    (`defend_base`, 20 Leben, 10 Wellen).
  - Zugriffsfunktionen: `planets()`, `planet_ids()`, `has_planet()`, `get_planet()`, `level_key()`,
    `level_ids_for()`, `get_level()`, `levels_for()`, `global_unit_ids()`, `enemy_types_for()`,
    `waves_for()`, `objective_for()`, `unit_cosmetic()`, `cosmetic_theme()`, `validate()`.
- **`scripts/core/campaign_progress.gd` (`CampaignProgress`)**
  - Fortschritt ausschließlich für registrierte Level; erstes Level eines Planeten ist frei;
    `is_known_level`, `is_unlocked`, `is_completed`, `complete`, `best_wave`, `unlocked_levels`,
    `unlocked_planets`, `to_dict`, `from_dict`.

### Umbau des Kampagnenbildschirms

`scripts/ui/campaign_screen.gd` enthielt eine fest codierte Liste aus sechs Planeten mit fünf
gesperrten Karten und „nach und nach freigeschaltet“-Texten. Diese Liste wurde entfernt; der
Bildschirm liest jetzt `CampaignData`. Angezeigt werden ausschließlich vorhandene spielbare
Inhalte: **Hoth** und **Echo Base**, jeweils mit Chip „VERFÜGBAR“, Zähler „1 von 1 Planeten
verfügbar“ bzw. „1 von 1 Karten verfügbar“. Nicht registrierte Planeten/Karten (`tatooine`,
`wampa_hoehlen`) werden ignoriert und starten nichts. Alte Zustände für gesperrte Karten bleiben
im Code nur als toter Zweig für zukünftige Erweiterungen, sind aber nicht erreichbar.

### Trennung der Zuständigkeiten

1. **Globale Einheiten:** Ahsoka, Anakin, Klon 1 (`clone_trooper`), Klon 2 (`clone_heavy`) – über
   `CampaignData.GLOBAL_UNITS` global registriert; Werte, Mechanik, Kosten und Upgrades kommen
   unverändert aus `GameData`.
2. **Kosmetische Varianten:** `unit_cosmetic()` / `cosmetic_theme()` liefern je Planet und Einheit
   den Platzhalter-Slot; alle Themes sind leer – **es wurden keine Varianten erzeugt**.
3. **Planetenspezifische Gegner:** `enemy_types_for()` weist Hoth Sturmtruppler, AT-ST und AT-AT zu;
   es wurden **keine neuen Gegner** angelegt.
4. **Wellen und Levelziele:** `waves_for()` / `objective_for()` je Level.

Weiterhin gilt: Die Eiswelt ist die einzige registrierte und spielbare Welt; es wurden keine
Planeten, Level, Karten oder Platzhalter hinzugefügt.

## 4. AT-AT: Kopf/Hals/Kragen neu gebaut (Teil 6.3)

### Vorher

Der AT-AT-Kopf hing an einem kurzen Hals vor einem offenen Rumpfausschnitt; zwischen Kopfwand
und Rumpfkragen war aus mehreren Winkeln ein Freiraum sichtbar („schwebender Kopf“).

### Neubau (`scripts/entities/enemy_model_atat.gd`)

- **Rumpfkragen** am vorderen Rumpf: achterseitiger Prismenstumpf 1,04×0,70 → 0,94×0,78 mit
  Ringloft bis Welt-Z −1,84, heller Lippe, Nieten, Hydraulikzylindern und Halsgelenk-Zapfen.
- **Hals:** 7 Segmente von Kopf-lokal Z +0,14 bis −0,98 (Breite 0,62 → 0,52, Höhe 0,52 → 0,40,
  Absenkung 0 → −0,17, abwechselnd helle/dunkle Panzerung), dazu Kabelstränge.
- **Kopfkragen:** achterseitiger Prismenstumpf von Kopf-lokal Z −0,44 bis −0,80 mit hellen Lippen,
  Nieten und seitlichen Schlitzen; die alten Lüftungsschlitze an der Kopfwand entfielen.
- **Drehpunkt:** `NECK_PIVOT_WORLD (0; 2,60; −1,66)` liegt im Rumpfkragen. Der Hals wurzelt
  dahinter (Z +0,14) und reicht vorn bis Z −0,98, also durch die Kopfwand (Kopf-lokal −0,74)
  hindurch tief in den Kopfkörper.
- **Blende:** dunkle Fläche `A_HOLLOW` (neu in `enemy_geo.gd`) im Kragenmund (Welt-Z −1,84,
  Halbmesser 0,45×0,35) deckt den Halsquerschnitt an dieser Stelle (0,62×0,52) bei jeder
  erlaubten Kopfdrehung ab.
- **Grenzen:** `NECK_PITCH_LIMIT 0.15`, `NECK_YAW_LIMIT 0.14`, `NECK_ROLL_LIMIT 0.03`. Die
  Animationen in `enemy_visual.gd` leiten ihre Kopfbegrenzungen aus diesen Modellkonstanten ab
  (auch die Todesanimation: Nicken max. 0,15 rad, Drehung max. 0,14 rad statt vorher 0,32/0,20).
- Unverändert: Drehpunkte der übrigen Teile, Höhe, Radius, Bar-Höhe, Beinaufbau, Waffen.
- Dreiecke: **8 732** (vorher 8 176; Testgrenze 12 000, Budget 20 000).

### Tests (`tests/test_enemy_gait_and_atat_neck.gd`)

1. Halsausdehnung: wurzelt hinter dem Drehpunkt im Rumpfkragen, reicht vor die Kopfwand in den
   Kopfkörper, Blende nicht kleiner als der Kragenmund; Rumpf-Drehpunkt unverändert.
2. Geschlossener Hals: für alle Kombinationen aus Pitch (±0,15), Yaw (±0,14) und Roll (±0,03)
   liegen alle vier Ecken des Halsquerschnitts an der Kragenschnittstelle innerhalb der Blende.
3. Kopfbegrenzung in jeder Animation: Idle, Lauf, Treffer und komplette Todesanimation halten
   Nick-, Dreh- und Rollwinkel innerhalb der Modellgrenzen; der Kopf nickt und scannt sichtbar.

### Sichtprüfung (2560×1440, `docs/screenshots/game_overhaul_2560x1440/`)

- `atat_idle_front_left`, `atat_idle_front_right`, `atat_idle_front`, `atat_idle_top`,
  `atat_idle_side_close`
- `gait_atat_idle_side`, `gait_atat_idle_34`, `gait_atat_side_0..3`, `gait_atat_34_mid`
- `atat_hit`, `atat_death_mid`, `atat_death_end`
- im Spiel am Pfad: `game_gait_walk_1`, `game_gait_walk_2`, `game_gait_walk_3`

Ergebnis: In allen Winkeln und Zuständen ist der Hals durchgehend zwischen Rumpf und Kopf
geschlossen; kein Luftspalt, keine schwebenden Teile, kein Auseinanderreißen bei Nick-/Drehbewegung
oder im Tod. Der Kragen wirkt wuchtig und ist optisch deutlich massiver als der alte Hals.

## 5. Gegneranimationen (Teil 7)

Alle Laufanimationen in `scripts/entities/enemy_visual.gd` wurden neu entwickelt, nicht nur
parametrisch verändert. Nach einer ersten Fassung (Compass-Gang mit Absenkung, Füße noch starr
am Schienbein) wurde die Mechanik noch einmal überarbeitet: **Der Fuß, der gerade auf dem Boden
steht, geht beim Laufen nicht mehr durch den Boden.**

### Ursache der alten Laufanimation

Knie und Fuß waren ein starres Mesh (`KneeL`/`ShinL`…). Das Standbein wurde um das Knie gebeugt,
der Fuß kippte mit dem Schienbein; Zehenspitze bzw. Ferse hebelten in den Boden (bei AT-ST und
AT-AT mit den langen Füßen bis ca. 11–13 cm), und die festen Beinlängen passten nicht exakt zum
Gelenkaufbau.

### Neues Bewegungsprinzip

- **3-Gelenk-Beine:** Hüfte → Knie/Schienbein → **eigenes Fußteil** mit Knöcheldrehpunkt.
  Die Fußteile (Sturmtruppler `FootL/FootR`, AT-ST `FootL/FootR`, AT-AT `FootFL/FR/BL/BR`) wurden
  in den Modellbauern mit `EnemyGeo.part_shifted()` vom Schienbein gelöst und als eigenes Teil
  unter Knie bzw. Schienbein gehängt (Drehpunkt `ankle`, z. B. AT-ST (0, −0,52, 0,10), AT-AT
  (0, −0,95, −0,16)). Form, Materialien und Dreieckszahlen blieben unverändert.
- **Compass-Gang mit gestrecktem Standbein:** In der Standphase beugt sich das Knie nicht; die
  Beine schwingen um die Hüfte, die Wurzelhöhe folgt aus dem Bodenkontakt.
- **Fußprofil:** Der Standfuß liegt flach (Neigung 0) im Mittelteil der Standphase; nur beim
  Aufsetzen kippt die Fußspitze leicht hoch (Ferse, `GAIT_HEEL_STRIKE`), beim Abstoßen hebt sich
  die Ferse über die Fußspitze (`GAIT_TOE_OFF`, Vorlauf `GAIT_ROLL_LEAD`).
- **Knöchelausgleich im Schwung:** Das Knie beugt sich nur in der Schwungphase (`GAIT_KNEE_LIFT`);
  der Knöchel dreht exakt gegen Hüft- und Kniewinkel, sodass der angehobene Fuß waagerecht bleibt.
- **Automatischer Bodenkontakt (`_apply_ground_contact`):** Nach jeder Pose werden die Kontakt-
  punkte (untere Hülle der Fuß-Meshes, `_contact_points`/`_convex_hull`) durch Fuß-, Schienbein-,
  Hüft- und Wurzeldrehung gerechnet; die Wurzelhöhe wird so gesetzt, dass der tiefste Punkt
  exakt auf der Bodenebene (y = 0) liegt. Dadurch kann kein Fuß in den Boden eindringen, und in
  jedem Frame steht mindestens ein Fuß auf dem Boden.
- **Blend:** `MOVE_BLEND_RATES` = 8,0 / 5,5 / 2,8 pro Sekunde; schwere Läufer blenden weicher
  zwischen Idle und Lauf.
- **Tempo:** Die Schrittfrequenz folgt der tatsächlichen Gegnergeschwindigkeit
  (`_speed_ratio = move_speed / _base_speed`), `STRIDE_RATES` 9,6 / 7,6 / 3,4 unverändert.

### Messwerte (echte Fuß-Mesh-Vertices, 420 Frames Lauf je Typ, `tmp_work/tune.gd`)

| Typ | tiefster Fuß | max. tiefster Fuß | Standfuß flach | Schwung-Abhebung | Wurzelhöhe |
|---|---|---|---|---|---|
| Sturmtruppler | 0,0000 m | 0,0000 m | 272/420 Frames | 0,197 m | −0,015…+0,024 m |
| AT-ST | 0,0000 m | 0,0000 m | 308/420 Frames | 0,232 m | −0,030…+0,031 m |
| AT-AT | 0,0000 m | 0,0000 m | 268/420 Frames | 0,087 m | −0,023…+0,034 m |

In Idle stehen alle Füße exakt auf 0,0000 m und sind flach; nach dem Anhalten kehren sie
innerhalb von 2 s sauber und flach auf den Boden zurück.

### Sturmtruppler

- Schritt ±0,30 rad (`GAIT_HIP_AMP`), Kniebeugung bis 0,95 rad (`GAIT_KNEE_LIFT`) nur im Schwung,
  Standbein bei flach aufstehendem Fuß gestreckt; Ferse setzt mit +0,16 rad auf, Abstoßen rollt
  bis −0,36 rad über die Spitze.
- Becken/Brustkorb dreht gegen (±0,12 rad), Rumpf rollt und nickt leicht, Schulterausgleich mit
  ruhigem Waffenarm (E-11 bleibt im Anschlag), Kopfstabilisierung; in Idle Helm-Scan und ruhige Beine.
- Trefferzucken, Schussanimation (`play_fire`, API) und Todesfall (0,65 s) funktionieren mit der
  neuen Pose weiter; `_apply_death_pose()` richtet die Füße vorher gerade aus.

### AT-ST

- Mechanischer Zweibein-Compass-Gang: Beinwinkel ±0,205 rad, Schienbein klappt das Schwungbein
  bis 0,80 rad hoch; Fußneigung zwischen +0,04 rad (Aufsetzen) und −0,10 rad (Abstoßen).
- Cockpit federt mit dem Schritt (Hub > 0,02 m), rollt seitlich (±0,070 rad), gierte gegen und
  nickt mechanisch mit; leichte Querverschiebung über dem Standbein.
- In Idle: Cockpit-Scan, Wippen und ruhige Beine; Rückkehr in die Ruhelage weich.

### AT-AT

- Diagonaltrott: Paar A (vorn links / hinten rechts) und Paar B (vorn rechts / hinten links)
  bewegen sich exakt gemeinsam und gegenphasig (0,175·cos + 0,035·cos 3φ, ±0,21 rad; Schienbein
  bis 0,62 rad); Fußneigung zwischen +0,04 rad und −0,09 rad.
- Rumpf rollt seitlich (±0,042 rad), nickt träge und wankt, federt mit dem Schritt (Wurzelhub
  ca. 5,8 cm); der Kopf wird im Halsbereich begrenzt stabil gehalten (Nicken, Scannen, leichtes
  Gegenrollen), Position im Hals spielt minimal mit.
- Tod: Körper kippt weiter zur Seite, Kopf bleibt innerhalb der Halsgrenzen; Dauer 1,55 s.

### Tests (`tests/test_enemy_gait_and_atat_neck.gd`, 9 Tests)

- `test_all_enemy_feet_never_sink_and_stay_in_contact_while_walking`: prüft für alle drei Typen
  jeden Frame über fünf Laufzyklen an den echten Fuß-Mesh-Vertices: kein Fuß unter −0,003 m,
  tiefster Fuß ≤ 0,02 m (immer Kontakt), Schwungfuß-Abhebung > 0,06 m, Standfuß über längere
  Phasen flach (≥ 120 Frames); Idle und Rückkehr nach dem Anhalten exakt auf dem Boden und flach.
- `test_atat_gait_is_coordinated_diagonal_trot_with_grounded_feet`: Paare exakt gemeinsam und
  gegenphasig, kein Root Motion in der Fläche, Wurzel aufrecht, Standfuß-Paar flach, Amplituden-
  bereich, Knieabheben, Rumpfrollen, Kopfnicken, Rückkehr in Idle.
- `test_atst_gait_is_mechanical_compass_walk_with_grounded_feet`: Gegenphasigkeit, Wurzel in
  Ruhehöhe, Standfuß nahezu flach (≤ 0,11 rad), Schienbeinhochlappen, Rollen, Federn, Nicken, Idle.
- `test_trooper_gait_rolls_heel_to_toe_with_flat_stance`: Gegenphase, Standbein gestreckt bei
  flachem Standfuß, Schwungfuß angehoben und waagerecht, Fersenaufsetzen (≥ +0,12 rad),
  Abstoßen über die Spitze (≤ −0,28 rad), Schrittwinkel, Beckendrehung, ruhiger Waffenarm, Bob.
- `test_gait_speed_adapts_to_actual_enemy_speed`: schnellere Bewegung → proportionale Schrittfrequenz.
- `test_blend_between_idle_and_walk_is_soft_per_type`: weicher Start/Übergang des AT-AT.
- `test_atat_neck_*`: siehe Abschnitt 4.
- Bestehende Tests (`tests/test_enemy_models.gd` mit Gang-, Idle-, Treffer-, Todes-, Pooling-
  Prüfungen, `tests/test_character_overhaul.gd`) blieben in dieser zweiten Fassung unverändert
  grün. Die Anpassung der Bob-Prüfung in `test_character_overhaul.gd` (Hubbereich > 0,03 m statt
  „maximale absolute Höhe > 0,02 m“) stammt aus der ersten Gait-Fassung; gemessen wird jetzt ein
  Hub von 0,039 m.

### Sichtprüfung (2560×1440)

- Sturmtruppler: `gait_trooper_idle_side`, `gait_trooper_idle_34`, `gait_trooper_side_0..3`
  (Fersenaufsetzen, mittlere Standphase, Abstoßen, Schwungmitte), `gait_trooper_34_mid`,
  `gait_commander_34_mid`; weiter `trooper_idle`, `commander_idle`, `trooper_hit`,
  `trooper_death_mid`, `trooper_death_end`.
- AT-ST: `gait_atst_idle_side`, `gait_atst_idle_34`, `gait_atst_side_0..3`, `gait_atst_34_mid`;
  weiter `atst_idle`, `atst_hit`, `atst_death_mid`, `atst_death_end`.
- AT-AT: `gait_atat_idle_side`, `gait_atat_idle_34`, `gait_atat_side_0..3`, `gait_atat_34_mid`;
  weiter die Idle-/Treffer-/Tod-Aufnahmen aus Abschnitt 4.
- Gameplay am Pfad: `game_gait_walk_1..3` (AT-AT, AT-ST und Sturmtruppler auf der Packeisstraße
  vor Echo Base, Boss-Leiste, HUD).

Beobachtung: In allen seitlichen Laufphasen liegt der Standfuß flach auf der Schneefläche, die
Fußkante rollt nur beim Aufsetzen/Abstoßen, der angehobene Fuß bleibt waagerecht; kein Fuß
verschwindet im Boden, kein Standfuß schwebt. Der AT-AT wirkt durch Diagonalschritt, Rumpfrollen
und Federn schwer und zusammenhängend; der AT-ST schreitet mechanisch mit hochgeklapptem
Schwungbein; der Sturmtruppler läuft mit natürlichem Fersen-Spitzen-Ablauf.

## 6. Charaktermodelle und Spieleranimationen (Teile 5, 8)

Diese Runde wurden die vier spielbaren Figuren **nicht** erneut umgebaut. Es gilt der Stand der
unmittelbar vorherigen Character-Overhaul-Runde (Details in `docs/ABSCHLUSSBERICHT_CHARACTER_OVERHAUL.md`):

- Ahsoka, Anakin, Klon-Soldat (501st) und Klon-Schwerer (212th) wurden dort vollständig neu
  gebaut: `CharacterRig` (Skeleton3D + Rigid-Skinning), `CharModels`, `CharacterAnim`; Ahsoka mit
  eigenem Rig (`ahsoka_rig.gd`) und unveränderter Drehbewegung der rechten Klinge als Referenz.
- Idle, Lauf, Angriff, Treffer, Tod und Übergänge sind dort implementiert und getestet
  (`tests/test_character_overhaul.gd`, `tests/test_visual_design.gd`, `tests/test_tower_models.gd`).
- Diese Runde wurden diese Systeme nicht verändert; sie laufen durch alle Tests grün. In den
  Gameplay-Aufnahmen dieser Runde sind Klone und Jedi an der Verteidigungslinie sichtbar
  (`game_towers_close`, `game_battle_overview`); Nahaufnahmen der vier Figuren und ihrer
  Lichtschwert-/Blasterangriffe liegen in `docs/screenshots/character_overhaul_2560x1440/`.
- **Offen im Sinne des Master-Prompts:** Eine erneute Sichtprüfung aller vier Figuren in
  Nahaufnahme und ihrer Angriffsanimationen wurde in dieser Runde nicht durchgeführt; diese
  Runde hat daran nichts geändert.

## 7. Gegnermodelle Sturmtruppler und AT-ST (Teil 6.1, 6.2)

- **Sturmtruppler** (inkl. Kommandant) und **AT-ST** wurden in dieser Runde nicht geometrisch
  verändert. Sie entsprechen dem Stand der früheren Überarbeitung (u. a. Helm mit Visier,
  Atemmaske, Filterdosen, Brustpanzer, Rückenausrüstung, Blaster; Kommandant mit Pauldron,
  Rangefinder, Kama; AT-ST mit Cockpit, Waffen, Raketenwerfer, Gelenken, Füßen).
  Dreiecke: Sturmtruppler 4 184, Kommandant 4 472, AT-ST 4 568.
- Für die zweite Gait-Fassung wurden bei allen drei Gegnern nur die Füße als eigenes Mesh-Teil
  (Knöchelgelenk) vom Schienbein gelöst (Sturmtruppler und AT-ST je 2 Fußteile, AT-AT 4); die
  Dreiecke blieben gleich (nachgezählt: 4 184 / 4 472 / 4 568 / 8 732).
- Sichtprüfung in dieser Runde über die Studio- und Gameplay-Aufnahmen der neuen Animationen:
  Modelle laden, Teile sitzen in Bewegung, Treffer und Tod korrekt.
- **Offen:** Eine weitere modellgeometrische Überarbeitung von Sturmtruppler und AT-ST über den
  bestehenden Stand hinaus wurde nicht durchgeführt.

## 8. Eiswelt (Teil 11)

- Keine Änderungen an Gelände, Wegführung, Echo Base, Deko, Himmel, Beleuchtung oder Partikeln in
  dieser Runde. Die Eiswelt entspricht dem Stand der Visual-Runde (facettierte Schneefläche,
  Packeisstraße mit Leitpfosten, Echo Base mit Schild und Flagge, Eisspitzen, Felsen,
  Schneeverwehungen, Berghorizont, Schneefall, umgebende Lichtstimmung).
- Erneut im Fenster geprüft (`game_towers_close`, `game_gait_walk_3`, `game_battle_overview`):
  Gelände, Straße, Bauflächen und Echo Base funktionieren unverändert, Gegner laufen den Pfad.
- **Offen:** Weitere visuelle Ausbaustufen der Eiswelt (z. B. zusätzliche Eisrisse, neue
  Materialvarianten) wurden in dieser Runde nicht umgesetzt.

## 9. Globaler Grafikstil (Teil 2)

- „Eis & Stahl“ ist nicht mehr als globaler Stilbegriff geführt. Code-Kommentare in
  `scripts/entities/char_models.gd`, `scripts/world/echo_base.gd` und `scripts/world/visual_style.gd`
  sowie `AGENTS.md` und `PROJECT_STATUS.md` verwenden **Stylized Low-Poly Sci-Fi** als globalen
  Stil; die Eistöne sind die Hoth-Palette.
- `AGENTS.md` wurde um dauerhafte Regeln ergänzt: globaler Stil, ein Stil für viele Planeten mit
  eigener Identität, globale Einheiten, planetenspezifische Gegner, Kosmetik-Slots, keine neuen
  Planeten/Level/Gegner ohne Auftrag, Kampagnenoberfläche nur mit spielbaren Inhalten,
  Shader-Regel (keine zeitabhängigen Facetten-IDs), Gegnerlauf- (3-Gelenk-Beine, Bodenkontakt)
  und AT-AT-Hals-Regeln.
- Historische Berichte (`docs/ABSCHLUSSBERICHT_VISUAL.md`, `docs/ABSCHLUSSBERICHT_CHARACTER_OVERHAUL.md`)
  wurden als Zeitdokumente nicht nachträglich umgeschrieben.

## 10. GUI, HUD und Kampagnenmenü (Teil 13)

- HUD, Bau-Dock, Turm-Dock, Wellen-Dock, Einstellungen, Handbuch und Hauptmenü wurden nicht
  verändert (keine neuen Modelle/Animationen, die UI-Anpassungen erforderten). Klick-Schutz und
  Bedienung sind über die bestehenden Tests abgedeckt.
- Kampagnenbildschirm: siehe Abschnitt 3; Aufnahmen `campaign_planets.png` und `campaign_maps.png`
  (2560×1440) zeigen je genau eine Karte (Hoth bzw. Echo Base) mit Chip „VERFÜGBAR“ und Zähler
  „1 von 1 … verfügbar“; der Weltraum-Hintergrund bleibt sichtbar, Zurück-Knopf vorhanden.

## 11. Performance (Teil 14)

Messumgebung: Windows-PC des Nutzers, NVIDIA GeForce RTX 4070, Bildschirm 2560×1440, Forward+,
Fenster 2560×1440 randlos, HUD an, Standard-Gameplay-Kamera.

Szenario: 8 Türme (alle vier Typen, Stufe 1–3), 22 Gegner gespawnt (2 AT-AT, 4 AT-ST,
16 Sturmtruppler). Damit die Last über die gesamte Messdauer erhalten bleibt, hatten die Gegner
25-faches Leben und halbes Tempo (gleiche Modelle, Animationen, Effekte); während der Messung
waren 6–22 Gegner aktiv, weil ein Teil der Sturmtruppler abgeschossen wurde. 659 Frames über 6 s:

| Kennzahl | Wert |
|---|---|
| Ø FPS | **109,8** (9,11 ms/Frame) |
| 1 %-Low | **91,7 fps** (10,91 ms) |
| Schlechtester Frame | 42,2 fps (ca. 23,7 ms) |
| Median | nicht separat ausgewiesen; Ø und 1 %-Low liegen dicht beieinander |

- 110 fps ist das Present-/Refresh-Limit der Messmaschine; die Szene liegt im Mittel am Deckel.
  Das Ziel „möglichst stabile 60 FPS bei 2560×1440“ ist erreicht; der schlechteste Einzel-Frame
  (ca. 24 ms) liegt über 16,7 ms, verursacht vermutlich durch einen einzelnen Ausreißer
  (Abschuss/Effekt); die 1 %-Low liegt bei 91,7 fps.
- Vorrundenwerte (gleiche Maschine): 110,0 fps Ø, 1 %-Low 88,4 fps; mit 2×-SS 109,9 fps Ø,
  1 %-Low 82,9 fps.
- Ein 2×-Supersampling-Lauf wurde in dieser Runde nicht wiederholt.
- Aufwandsmaßnahmen: Die neuen Gänge sind reine Transformationsmathematik in `advance()`, keine
  neuen Allokationen, keine neuen Materialien; AT-AT wuchs um 556 Dreiecke (auf 8 732).
- Die Messung stammt aus der ersten Gait-Fassung dieser Runde. Die zweite Fassung (3-Gelenk-Beine
  mit Fußteilen, `_apply_ground_contact`) wurde nicht neu gemessen. Aufwand dort: pro Frame werden
  je Beinkette die Kontaktpunkte der Fußhülle durch drei Gelenkwinkel gedreht (wenige Dutzend
  Vektoroperationen, keine Allokationen); Dreiecke unverändert 4 184 / 4 472 / 4 568 / 8 732,
  Mesh-Knoten mit Mesh: Trooper 11, AT-ST 8, AT-AT 16.

## 12. Tests (Teil 15)

### Neuer Lauf

- 31 Suiten, **304 Tests, 304 bestanden, 0 fehlgeschlagen**, Exit 0 (Headless).
- Neue Suiten und Tests:
  - `tests/test_campaign_architecture.gd` (6 Tests): nur Hoth/Echo Base registriert, `validate()`
    leer, Hoth-Profil vollständig, Trennung globale Einheiten/Gegner/Kosmetik (leere Themes),
    Level-Wellen/Ziele, `CampaignProgress`.
  - `tests/test_enemy_gait_and_atat_neck.gd` (9 Tests): Abschnitt 4 und 5.
- Angepasste Tests:
  - `tests/test_enemy_gait_and_atat_neck.gd`: Die 3 Hals-Tests blieben unverändert. Die 5 Gang-
    Tests der ersten Gait-Fassung wurden für die zweite Fassung durch 6 neue ersetzt (darin neu:
    `test_all_enemy_feet_never_sink_and_stay_in_contact_while_walking` mit echten Fuß-Mesh-
    Vertices für alle drei Typen). Keine Prüfung wurde entfernt oder abgeschwächt; die alten
    Formeln (feste `LEG_LENGTHS`, `_compass_drop`, Cockpit-Absenkung) beschrieben die ersetzte
    Mechanik und sind durch die Bodenkontakt-, Standfuß- und Schwungfuß-Prüfungen abgelöst.
  - `tests/test_campaign_screen.gd` (7 Tests) neu geschrieben. Die alte Fassung prüfte sechs
    Planeten, fünf Schlösser und „nach und nach freigeschaltet“-Texte – das widersprach der neuen
    Vorgabe „Kampagnenoberfläche zeigt ausschließlich vorhandene spielbare Inhalte“. Die neue
    Fassung prüft: nur Hoth, keine Schlösser, keine Freischalt-/Platzhaltertexte, Zähler
    „1 von 1“, Echo Base als einzige Karte, unbekannte Planeten/Karten wirkungslos, Start der
    Schlacht, Zurück/Esc, Ebenenreihenfolge gegenüber Einstellungen/Hilfe.
  - `tests/test_character_overhaul.gd`: Bob-Prüfung als Hubbereich > 0,03 m (Begründung in
    Abschnitt 5); in der zweiten Gait-Fassung unverändert grün (Hub 0,039 m).
- Alle übrigen Tests (`tests/test_enemy_models.gd` usw.) blieben unverändert und grün.

### Smoke

`EB_SETTINGS_PATH=… "$GODOT" --headless --path . --quit-after 150 res://scenes/main.tscn`:
Exit 0, 0 Fehlerzeilen im Log.

### Nicht in dieser Runde ausgeführt

- Kein vollständiger neuer Durchlauf aller Menüpfade per Maus/Tastatur im Fenster; die
  Bedienlogik ist über die automatisierten Szenen-/UI-Tests abgedeckt.
- Keine Sieg-/Niederlage-Durchspielerei über zehn Wellen im Fenster (bestehende Tests deckeln
  Wellen-/Endlogik).
- Keine Tests bei 1280×720 oder 1920×1080 (Vorgabe: visuelle Prüfung nur 2560×1440).

## 13. Visuelle QA 2560×1440 (Teil 15)

Alle Aufnahmen sind echte Fenster-Screenshots (`RenderingServer.frame_post_draw` →
`get_image().save_png()`), Fenster 2560×1440 randlos, gesammelt in
`docs/screenshots/game_overhaul_2560x1440/` (53 PNG):

| Gruppe | Dateien |
|---|---|
| Hauptmenü / Planet (7 Frames, ca. 5,5 s) | `menu_planet_f0` … `menu_planet_f6` |
| Kampagnenmenü | `campaign_planets`, `campaign_maps` |
| AT-AT-Studio (Idle 5 Winkel, Treffer 1, Tod 2) | `atat_idle_front_left/front_right/front/top/side_close`, `atat_hit`, `atat_death_mid`, `atat_death_end` |
| AT-AT-Lauf (3-Gelenk, neue Fassung) | `gait_atat_idle_side`, `gait_atat_idle_34`, `gait_atat_side_0/1/2/3`, `gait_atat_34_mid` |
| Sturmtruppler (Idle, Treffer, Tod) | `trooper_idle`, `commander_idle`, `trooper_hit`, `trooper_death_mid`, `trooper_death_end` |
| Sturmtruppler-Lauf (3-Gelenk, neue Fassung) | `gait_trooper_idle_side`, `gait_trooper_idle_34`, `gait_trooper_side_0/1/2/3`, `gait_trooper_34_mid`, `gait_commander_34_mid` |
| AT-ST (Idle, Treffer, Tod) | `atst_idle`, `atst_hit`, `atst_death_mid`, `atst_death_end` |
| AT-ST-Lauf (3-Gelenk, neue Fassung) | `gait_atst_idle_side`, `gait_atst_idle_34`, `gait_atst_side_0/1/2/3`, `gait_atst_34_mid` |
| Gameplay (2560×1440) | `game_towers_close`, `game_battle_overview`, `game_gait_walk_1/2/3` |

- 20 Laufbilder der ersten Gait-Fassung (`atat_walk_*`, `atst_walk_*`, `trooper_walk_*`,
  `commander_walk`, `game_atat_walk_1..3`) wurden entfernt und durch die 25 Aufnahmen der zweiten
  Fassung ersetzt (22 Studio, 3 Gameplay).
- Studio-Aufnahmen: dunkler Hintergrund, Schneeebene, Sonne + kühles Randlicht; die neuen
  Gait-Aufnahmen mit Kamera 30–34° FOV, Seitenansicht auf die Bodenlinie (y = 0) und 3/4-Ansicht
  in der Schwungmitte; Modelle über `EnemyVisual.build()` und `advance()` in den jeweiligen
  Phasen (0, π/2, π, 3π/2), damit die Aufnahmen exakt den Laufzeitposen entsprechen.
- Gesichtete Auffälligkeiten: keine offenen Halsstellen am AT-AT, keine verdrehten Gliedmaßen,
  in den neuen Laufphasen kein Fuß im Boden und kein schwebender Standfuß, Tod bleibt liegen,
  Trefferblitz vorhanden, Planetenoberfläche stabil.
- **Nicht in dieser Runde aufgenommen:** Nahaufnahmen der vier spielbaren Charaktere und ihrer
  Lichtschwert-/Blasterangriffe (unverändert seit Vorrunde, siehe `docs/screenshots/character_overhaul_2560x1440/`).

## 14. Dokumentation (Teil 17)

- `AGENTS.md`: globaler Stil „Stylized Low-Poly Sci-Fi“, Multi-Planeten-Regeln, globale Einheiten,
  planetenspezifische Gegner, Kosmetik-Slots, Verbot neuer Planeten/Level/Gegner ohne Auftrag,
  Kampagnenoberflächen-Regel, Shader-Regel gegen zeitabhängige Facetten, Gait-/AT-AT-Hals-Regeln,
  Test- und Sichtprüfungspflichten.
- `PROJECT_STATUS.md`: vollständig aktualisiert (Abschnitte 1–11 oben entsprechen dem Stand).
- Dieser Bericht: `docs/ABSCHLUSSBERICHT_GAME_OVERHAUL.md`.

## 15. Verbleibende Einschränkungen und nicht ausgeführte Arbeiten

1. **Vier spielbare Charaktermodelle und ihre Animationen:** Diese Runde nicht erneut umgebaut
   oder verändert; sie stammen aus der Character-Overhaul-Vorrunde. Die Teile 5 und 8 des
   Master-Prompts sind daher nur im Umfang dieser Vorrunde erfüllt, nicht durch neue Arbeit in
   dieser Runde.
2. **Sturmtruppler- und AT-ST-Modellgeometrie:** nicht weiter überarbeitet (nur Animationen neu;
   für die 3-Gelenk-Beine wurden die Füße als eigenes Mesh-Teil gelöst, Dreiecke unverändert).
3. **Eiswelt:** keine weitere visuelle Überarbeitung in dieser Runde; Stand der Visual-Runde.
4. **Planet-Flackern:** Nachweis über ca. 5,5 s Echtzeit und 7 Frames; keine mehrminütige
   Aufzeichnung, kein Vergleich mit anderen GPUs/Treibern.
5. **Performance:** einmalige 6-s-Messung mit einem Ausreißer-Frame (23,7 ms), gemacht mit der
   ersten Gait-Fassung und nach der zweiten Fassung (3-Gelenk-Beine, Bodenkontakt) nicht
   wiederholt; kein 2×-SS-Lauf, keine Draw-Call-/GPU-Auslastungsmessung in dieser Runde.
6. **Bedienung/Langzeit:** kein manueller Komplettdurchlauf aller Menüs und keiner zehn Wellen im
   Fenster; visuelle QA ausschließlich 2560×1440.
7. **Kampagnen-Architektur:** nur vorbereitet; keine weiteren Planeten, Level, Gegner oder
   kosmetischen Varianten angelegt (auftragsgemäß).
8. **Sicherungspunkte:** `$TEMP/eb_backup_pre_overhaul2/` und `$TEMP/eb_backup_post_overhaul/`
   bleiben liegen; temporäre Skripte, Hilfsbilder und Test-Einstellungsdateien wurden entfernt.
