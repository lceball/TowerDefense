# Individuelle Skill Trees – Star Fight (Runde 5 „Konstellation“)

Stand: 25.12.2026. Vier Einheiten, je ein Baum mit drei thematischen Zweigen und
**zehn Holo-Knoten pro Zweig** (`x1..x10`) = **120 Fähigkeiten**. Jeder Zweig hat zwei
Gabelungen und drei Meisterpfade zu je 9 Punkten. Es gibt **keine Ausbau-Stufen mehr
außerhalb des Skill Trees**: Türme werden auf Basisstufe gebaut, alle Verbesserungen
kommen aus dem Skill Tree. Die Daten stehen in `scripts/core/skill_tree_defs.gd`
(`const TREES`), Regeln und Texte in `scripts/core/skill_trees.gd`.

## 1. Architektur und Datenfluss

- `TowerProgress` (`scripts/entities/tower_progress.gd`) gehört zu genau einer platzierten Einheit: `tower_type`, `level`, `xp`, `unlocked`, `add_xp()`, `unlock(node_id)`, `unlock_block_reason(node_id)` (`unknown` / `owned` / `prereq` / `exclusive` / `points` / `ok`), `reset_skills()`, `mods()`, `specialization()`, `available_points()`, `spent_points()`.
- `Tower` (`scripts/entities/tower.gd`) hält `progress`, `aura_mods`, `stats`, `_mods` und berechnet alles nur bei Freischalten, Zurücksetzen oder Aura-Änderung (`_recompute_stats()`, `_compute_mods()`). Ohne Skills sind die Kampfwerte exakt `GameData.tower_stats(type, 1)`.
- `Game` (`scripts/game/game.gd`) verteilt Auren zentral (`_refresh_support_auras()`), öffnet das Panel (`open_skill_tree(tower)`), verarbeitet Unlock/Reset und wendet die neuen Kampf-Hooks an (`_apply_nova()`, `_scale_damage_for()`, `_scale_event_damage()`, `_resolve_sabre_melee()`, `_on_projectile_hit()`, `_on_projectile_exploded()`).
- `Projectile` (`scripts/entities/projectile.gd`) kennt `kind`, `special`, **`nova`** (`is_nova()`), `armor_pierce`, `vs_armored`, `vs_boss`, `execute_pct`, `opening_pct`, `vs_slowed_pct`, `ion_bonus`, `stun`, `splash`, Wurfkontrolle u. a.
- `SkillTreePanel` (`scripts/ui/skill_tree_panel.gd`) ist rein anzeigend und sendet `unlock_requested(node_id)`, `reset_requested`, `closed` an `Game`.
- Regeln: Auren stapeln sich nicht (stärkster Wert je Stat, Spender ausgenommen). Zurücksetzen kostet 40 Credits (`RESET_COST`) nach Bestätigung und gibt alle Punkte zurück. Kein Speichersystem für laufende Schlachten.

## 2. Erfahrung und Levelsystem (unverändert)

- Höchststufe 10, kumulierte XP-Schwellen `[0, 60, 150, 280, 450, 660, 900, 1180, 1500, 1900]`, je Aufstieg ab Stufe 2 genau **1 Skillpunkt** → höchstens **9 Punkte** (`MAX_SKILL_POINTS`).
- XP: 0,10 je tatsächlich zugefügtem Schaden (`XP_PER_DAMAGE`), 2 je wirksamer Verlangsamung bzw. Markierung (`SUPPORT_XP_SLOW`, `SUPPORT_XP_MARK`), Abschluss-XP je Gegnertyp (`KILL_XP`: Sturmtruppler 8, AT-ST 25, AT-AT 400).
- **9 Punkte meistern genau einen Pfad eines Zweigs** (jeder Pfad kostet `[1, 1, 2, 3, 2]` = 9). Für einen zweiten Pfad braucht die Einheit eine zweite Einheit mit eigenem Fortschritt.

## 3. Aufbau der Skill Trees (120 Fähigkeiten, zwei Gabelungen)

Topologie je Zweig (Buchstabe `a`, `b` oder `c`):

```
x1 (Stufe 1, 1 P.) → x2 (Stufe 2, 1 P.)
    ├─ x3 (Stufe 3, 2 P.) ─┬─ x4 (Stufe 4, 3 P.) → x5 (Stufe 5, 2 P.)   Pfad A
    │                      └─ x6 (Stufe 4, 3 P.) → x7 (Stufe 5, 2 P.)   Pfad B
    └─ x8 (Stufe 3, 2 P.) → x9 (Stufe 4, 3 P.) → x10 (Stufe 5, 2 P.)    Pfad C
```

- **Gabelung I:** `x3` und `x8` schließen sich gegenseitig aus.
- **Gabelung II:** `x4` und `x6` schließen sich gegenseitig aus.
- **Meister** sind `x5`, `x7` und `x10` (Stufe 5, Kosten 2). Jeder Zweig hat drei Meisterpfade × 3 Zweige × 4 Einheiten = **36 Meister**.
- Alle Nachfolger eines Knotens bleiben in seiner Kategorie (jeder Zweig ist thematisch geschlossen).
- Die alten Ausbau-Upgrades sind Skill-Knoten: Doppelschütze (`ct501_b2`), Veteranen-Trupp (`ct501_b8`), Ionenwerfer (`ct212_b6`), Schwerer Ionenblaster (`ct212_c10`), Lichtschwertwurf (`ahsoka_b1`), Meisterin der Klingen (`ahsoka_a7`), Auserwählter (`anakin_a10`); Anakins Wurf-Wurzel heißt `anakin_c1` „Klingenwurf“.
- Sichtbarkeit im Panel: besessene Knoten + nächste freischaltbare Knoten (vor Gabelung I: `x2`/`x3`…; an einer Gabelung zwei Optionen); gesperrte und spätere Knoten haben keinen Button und keinen Tooltip.
- Exklusivität: `SkillTrees.exclusive_sibling_owned()`; `TowerProgress.unlock_block_reason()` meldet `"exclusive"`.

### Ahsoka Tano – „Klingen der Jedi“ (Akzent `#ffd86b`)

#### Zweig „Shien-Klinge“ (`shien_klinge`, Farbe `#9fe64a`)

Duellkunst im Nahkampf: Konterhiebe oder Klingenwirbel – zwei Wege ab Stufe 2/3.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung |
|---|---|---|---|---|---|
| `ahsoka_a1` | Wachsames Auge | 1 | 1 | — | Ahsoka liest die Deckung ihres Gegners und führt die Klinge an der Rüstung vorbei: Rüstungsdurchdringung +15 Prozentpunkte (Nahkampf und Wurf). |
| `ahsoka_a2` | Shien-Haltung | 2 | 1 | `ahsoka_a1` | Geübte Duellhaltung: Alle Angriffe richten 5 % mehr Schaden an; Angriffsgeschwindigkeit +5 %. |
| `ahsoka_a3` | Sturmende Deckung | 3 | 2 | `ahsoka_a2` | Jeder 3. Angriff ist ein Konterhieb mit +50 % Schaden (Nahkampf und Wurf). |
| `ahsoka_a4` | Konterhieb | 4 | 3 | `ahsoka_a3` | Abschlussfähigkeit: Konterhieb insgesamt +70 % Schaden; Angriffsgeschwindigkeit +8 %; Rüstungsdurchdringung +10 Prozentpunkte. |
| `ahsoka_a5` | Letzter Schnitt | 5 | 2 | `ahsoka_a4` | Meisterfähigkeit: Konterhieb insgesamt +80 % Schaden; gegen Gegner unter 35 % Leben +25 % Schaden (Nahkampf und Wurf). |
| `ahsoka_a6` | Blitzkonter | 4 | 3 | `ahsoka_a3` | Abschlussfähigkeit (Abzweig): Jeder 2. Angriff ist ein Konterhieb mit insgesamt +65 % Schaden; Angriffsgeschwindigkeit +5 %. |
| `ahsoka_a7` | Meisterin der Klingen | 5 | 2 | `ahsoka_a6` | Meisterfähigkeit (Abzweig): Konterhieb insgesamt +80 % Schaden; gegen Bosse +25 % Schaden. |
| `ahsoka_a8` | Kreischende Klinge | 3 | 2 | `ahsoka_a2` | Der Hieb zieht 1 weiteren Gegner im Umkreis von 2 m um das Ziel mit: 25 % Schaden. |
| `ahsoka_a9` | Tanz der Doppelklinge | 4 | 3 | `ahsoka_a8` | Abschlussfähigkeit (Abzweig): Der Wirbel trifft 1 weiteres Ziel (insgesamt 2) mit 40 % Schaden; Radius 2,8 m; Angriffsgeschwindigkeit +7 %. |
| `ahsoka_a10` | Sog des Sturms | 5 | 2 | `ahsoka_a9` | Meisterfähigkeit (Abzweig): 1 weiteres Wirbelziel (insgesamt 3) mit 50 % Schaden; alle Wirbelziele werden 1 s um 20 % gebremst. |

#### Zweig „Machtwurf“ (`machtwurf`, Farbe `#4fe3c1`)

Der geworfene Lichtschwert-Wirbel: neuer Angriff Lichtschwertwurf mit Flächen- und Machtwirkung.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung |
|---|---|---|---|---|---|
| `ahsoka_b1` | Lichtschwertwurf | 1 | 1 | — | Neuer Angriff: Ahsoka wirft ihr Lichtschwert auf Gegner außerhalb der Klingenreichweite (Reichweite 165, Flächenschaden 42). |
| `ahsoka_b2` | Gebündelter Wurf | 2 | 1 | `ahsoka_b1` | Der Wurf entfaltet sich breiter: Wurfradius +20 %; alle Angriffe +5 % Schaden. |
| `ahsoka_b3` | Wirbelwurf | 3 | 2 | `ahsoka_b2` | Jeder 3. Angriff ist ein Wirbelwurf mit +45 % Schaden; Wurfradius +10 %. |
| `ahsoka_b4` | Sturmwurf | 4 | 3 | `ahsoka_b3` | Abschlussfähigkeit: Wurfradius +30 %; alle Getroffenen werden 1,2 s um 18 % gebremst. |
| `ahsoka_b5` | Wirbeljäger | 5 | 2 | `ahsoka_b4` | Meisterfähigkeit: Gegen gebremste Gegner richtet Ahsoka 30 % mehr Schaden an (Nahkampf und Wurf). |
| `ahsoka_b6` | Machtorkan | 4 | 3 | `ahsoka_b3` | Abschlussfähigkeit (Abzweig): Der Wurf entfesselt einen Machtorkan: Wurfradius +18 %; alle Getroffenen werden 0,55 s gelähmt und 0,7 m zurückgestoßen; Schaden +8 %. |
| `ahsoka_b7` | Machtfessel | 5 | 2 | `ahsoka_b6` | Meisterfähigkeit (Abzweig): Die Lähmung hält 0,3 s länger (0,85 s), der Rückstoß reicht 0,3 m weiter (1 m) und der Wurfradius wächst um 10 %. |
| `ahsoka_b8` | Weitreichender Wurf | 3 | 2 | `ahsoka_b2` | Ahsoka wirft weiter und breiter: Reichweite +12 %; Wurfradius +10 %. |
| `ahsoka_b9` | Klingenhagel | 4 | 3 | `ahsoka_b8` | Abschlussfähigkeit (Abzweig): Jeder 2. Angriff ist ein Wirbelwurf mit +75 % Schaden; Wurfradius +10 %. |
| `ahsoka_b10` | Sturm der Klingen | 5 | 2 | `ahsoka_b9` | Meisterfähigkeit (Abzweig): Feuertempo +9 %; alle Angriffe +8 % Schaden. |

#### Zweig „Machtband“ (`machtband`, Farbe `#a68bff`)

Die Macht hält, stößt und betäubt – neue Attacke Machtstoß sowie Kontrolle im Nahkampf.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung |
|---|---|---|---|---|---|
| `ahsoka_c1` | Gedankenanker | 1 | 1 | — | Jeder Nahkampftreffer drückt den Gegner 0,5 m auf dem Pfad zurück (Bosse halb so weit). |
| `ahsoka_c2` | Druckwelle | 2 | 1 | `ahsoka_c1` | Die Druckwelle trifft härter: Rückstoß +0,2 m (0,7 m); jeder 4. Nahkampfangriff lähmt das Ziel 0,5 s. |
| `ahsoka_c3` | Lähmender Blick | 3 | 2 | `ahsoka_c2` | Die Lähmung hält 0,2 s länger (0,7 s); Rückstoß +0,1 m (0,8 m); Angriffsgeschwindigkeit +5 %. |
| `ahsoka_c4` | Machtstoß | 4 | 3 | `ahsoka_c3` | Neue Attacke: Jeder 4. Angriff entfesselt einen Machtstoß am Ziel – alle Gegner im Umkreis von 2,6 m nehmen 40 % Schaden und werden 0,45 s gelähmt. |
| `ahsoka_c5` | Machtkern | 5 | 2 | `ahsoka_c4` | Meisterfähigkeit: Der Machtstoß trifft im Umkreis von 3,2 m für 55 % Schaden und lähmt 0,65 s. |
| `ahsoka_c6` | Machtkette | 4 | 3 | `ahsoka_c3` | Abschlussfähigkeit (Abzweig): Jeder 3. Nahkampfangriff lähmt 0,3 s länger (1,0 s); Rückstoß +0,2 m (1,0 m). |
| `ahsoka_c7` | Zermalmen | 5 | 2 | `ahsoka_c6` | Meisterfähigkeit (Abzweig): Lähmung +0,1 s (1,1 s); Rückstoß +0,2 m (1,2 m). |
| `ahsoka_c8` | Willensbruch | 3 | 2 | `ahsoka_c2` | Jeder 3. Nahkampfangriff lähmt das Ziel 1,0 s; Angriffsgeschwindigkeit +5 %. |
| `ahsoka_c9` | Machtknoten | 4 | 3 | `ahsoka_c8` | Abschlussfähigkeit (Abzweig): Die Lähmung hält 0,1 s länger (1,1 s); der Rückstoß reicht 0,3 m weiter (1,0 m). |
| `ahsoka_c10` | Machtband | 5 | 2 | `ahsoka_c9` | Meisterfähigkeit (Abzweig): Rückstoß +0,2 m (1,2 m); Feuertempo +5 %. |


### Anakin Skywalker – „Zorn eines Auserwählten“ (Akzent `#4f8cff`)

#### Zweig „Klingengewalt“ (`klingengewalt`, Farbe `#4f8cff`)

Schwere Hiebe gegen Panzer und Bosse – als Zornhieb-Finisher oder als Kriegshammer-Schläger.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung |
|---|---|---|---|---|---|
| `anakin_a1` | Kraftprobe | 1 | 1 | — | Anakin schlägt auf die Schwachstellen schwerer Maschinen: +15 % Schaden gegen gepanzerte Gegner (AT-ST und AT-AT). |
| `anakin_a2` | Panzerbrecher | 2 | 1 | `anakin_a1` | Die Klinge umgeht 20 Prozentpunkte mehr Panzerung (Rüstungsdurchdringung 60 % → 80 %). |
| `anakin_a3` | Zornhieb | 3 | 2 | `anakin_a2` | Jeder 3. Angriff ist ein Zornhieb mit +50 % Schaden (Nahkampf und Wurf). |
| `anakin_a4` | Vernichtender Hieb | 4 | 3 | `anakin_a3` | Abschlussfähigkeit: Zornhieb insgesamt +75 % Schaden; gegen Bosse +20 %; alle Angriffe +8 % Schaden. |
| `anakin_a5` | Henkershieb | 5 | 2 | `anakin_a4` | Meisterfähigkeit: Gegen Gegner unter 35 % Leben richtet Anakin 22 % mehr Schaden an; gegen Bosse zusätzlich +12 %. |
| `anakin_a6` | Titanenbrecher | 4 | 3 | `anakin_a3` | Abschlussfähigkeit (Abzweig): Gegen Bosse +35 % Schaden; die Klinge umgeht 15 Prozentpunkte mehr Panzerung. |
| `anakin_a7` | Kriegshammer | 5 | 2 | `anakin_a6` | Meisterfähigkeit (Abzweig): Jeder 2. Angriff ist ein Kriegshammer: Zornhieb insgesamt +75 % Schaden und +15 % gegen Bosse (Nahkampf und Wurf). |
| `anakin_a8` | Schwere Klinge | 3 | 2 | `anakin_a2` | Anakins Hiebe werden schwerer: Schaden +12 %; gegen gepanzerte Gegner insgesamt +25 %. |
| `anakin_a9` | Bollwerkbrecher | 4 | 3 | `anakin_a8` | Abschlussfähigkeit (Abzweig): Rüstungsdurchdringung +10 Prozentpunkte; gegen gepanzerte Gegner insgesamt +35 % und gegen Bosse +15 %. |
| `anakin_a10` | Auserwählter | 5 | 2 | `anakin_a9` | Meisterfähigkeit (Abzweig): Schaden +10 %; gegen Bosse insgesamt +45 %. |

#### Zweig „Zornrausch“ (`zornrausch`, Farbe `#ff5a3c`)

Steigende Wut und Rausch – als tobender Sturmangriff oder als Wutsturm mit Zornschlag.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung |
|---|---|---|---|---|---|
| `anakin_b1` | Wachsende Wut | 1 | 1 | — | Mit jedem Angriff steigt Anakins Schaden um 4 %, bis zu 4 Stapel (+16 %). Die Wut verfällt 3,5 s nach dem letzten Angriff. |
| `anakin_b2` | Kurze Zündschnur | 2 | 1 | `anakin_b1` | Schnellere Schläge: Angriffsgeschwindigkeit +7 % und +2 maximale Wutstapel (bis 6 Stapel = +24 %). |
| `anakin_b3` | Jähzorn | 3 | 2 | `anakin_b2` | Anakins Wut hält länger an: Sie verfällt 1,5 s später; alle Angriffe richten 6 % mehr Schaden an. |
| `anakin_b4` | Tobender Sturmangriff | 4 | 3 | `anakin_b3` | Abschlussfähigkeit: +8 % Angriffsgeschwindigkeit, +2 Wutstapel (bis 8 = +32 %) und +8 % Schaden. |
| `anakin_b5` | Kriegsrausch | 5 | 2 | `anakin_b4` | Meisterfähigkeit: Jeder Abschuss versetzt Anakin 4 s lang in Rausch: +3 % Schaden je Stapel, bis zu 5 Stapel (+15 %). |
| `anakin_b6` | Wutsturm | 4 | 3 | `anakin_b3` | Abschlussfähigkeit (Abzweig): Jeder Angriff baut 2 Wutstapel auf; +2 maximale Wutstapel (bis 8 Stapel = +32 %). |
| `anakin_b7` | Zornschlag | 5 | 2 | `anakin_b6` | Meisterfähigkeit (Abzweig): Jeder 4. Angriff ist ein Zornschlag mit +55 % Schaden (Nahkampf und Wurf). |
| `anakin_b8` | Lodernde Wut | 3 | 2 | `anakin_b2` | Die Wut lodert schneller auf: Jeder Angriff baut 1 zusätzlichen Wutstapel auf (2 statt 1) und +1 maximaler Stapel (bis 7); Angriffsgeschwindigkeit +4 %. |
| `anakin_b9` | Zornklinge | 4 | 3 | `anakin_b8` | Abschlussfähigkeit (Abzweig): Jeder 3. Angriff ist ein Zornhieb mit +50 % Schaden; +1 Wutstapel (bis 8). |
| `anakin_b10` | Rasender Zorn | 5 | 2 | `anakin_b9` | Meisterfähigkeit (Abzweig): Feuertempo +10 %; alle Angriffe +10 % Schaden. |

#### Zweig „Machtbruch“ (`machtbruch`, Farbe `#b07cff`)

Neuer Angriff Lichtschwertwurf mit Druckwellen – oder der Machtgriff, der im Nahkampf lähmt und zurückwirft.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung |
|---|---|---|---|---|---|
| `anakin_c1` | Klingenwurf | 1 | 1 | — | Neuer Angriff: Anakin wirft sein Lichtschwert auf Gegner außerhalb der Klingenreichweite (Reichweite 175, Flächenschaden 48). |
| `anakin_c2` | Machtwurf | 2 | 1 | `anakin_c1` | Der Lichtschwertwurf hat +15 % Radius; alle Angriffe richten 5 % mehr Schaden an. |
| `anakin_c3` | Greifender Ring | 3 | 2 | `anakin_c2` | Der Einschlag des Wurfs bremst alle Gegner im Radius 1,5 s um 22 %. |
| `anakin_c4` | Zorn-Druckwelle | 4 | 3 | `anakin_c3` | Abschlussfähigkeit: Der Wurf entfacht eine Druckwelle: +18 % Radius; alle Getroffenen werden 0,55 s gelähmt und 0,75 m zurückgestoßen; Schaden +7 %. |
| `anakin_c5` | Machtbeben | 5 | 2 | `anakin_c4` | Meisterfähigkeit: Jeder 4. Angriff entfacht ein Machtbeben am Ziel – alle Gegner im Umkreis von 2,8 m nehmen 45 % Schaden und werden 0,3 s gelähmt. |
| `anakin_c6` | Schwerkraftstoß | 4 | 3 | `anakin_c3` | Abschlussfähigkeit (Abzweig): Der Wurf zieht Gegner zusammen: Radius +10 %; alle Getroffenen werden 0,25 s gelähmt und 0,35 m zurückgestoßen; die Bremse wirkt 10 Prozentpunkte stärker (32 %). |
| `anakin_c7` | Machtgriff | 5 | 2 | `anakin_c6` | Meisterfähigkeit (Abzweig): Rückstoß +0,25 m (0,6 m), Lähmung +0,3 s (0,55 s) und Radius +8 %. |
| `anakin_c8` | Fokussierter Wurf | 3 | 2 | `anakin_c2` | Anakin wirft weiter und gezielter: Reichweite +12 %; Wurfradius +10 %. |
| `anakin_c9` | Machtsturm | 4 | 3 | `anakin_c8` | Abschlussfähigkeit (Abzweig): Wurfradius +20 %; alle Getroffenen werden 1 s um 20 % gebremst. |
| `anakin_c10` | Meister des Wurfs | 5 | 2 | `anakin_c9` | Meisterfähigkeit (Abzweig): Gegen gebremste Gegner +30 % Schaden; alle Angriffe +8 % Schaden. |


### Clone Trooper 501st – „Elite der Republik“ (Akzent `#3b8cff`)

#### Zweig „Jägerblick“ (`jaegerblick`, Farbe `#4fa3ff`)

Weitreichende, panzerbrechende Schüsse – als Herzschuss-Finisher oder als Durchschlag-Scharfschütze.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung |
|---|---|---|---|---|---|
| `ct501_a1` | Weites Auge | 1 | 1 | — | Ruhiger Schütze mit Weitblick: Reichweite +12 %, Feuertempo +5 %. |
| `ct501_a2` | Panzerbrecher-Munition | 2 | 1 | `ct501_a1` | Die Schüsse umgehen 20 Prozentpunkte der Panzerung. |
| `ct501_a3` | Schwerer Beschuss | 3 | 2 | `ct501_a2` | Schaden +8 %; gegen schwere Gegner (AT-ST und AT-AT) zusätzlich +22 %. |
| `ct501_a4` | Herzschuss | 4 | 3 | `ct501_a3` | Abschlussfähigkeit: Jeder 3. Schuss ist ein Herzschuss mit +75 % Schaden und durchschlägt 1 weiteren Gegner in der Nähe (45 % Schaden). |
| `ct501_a5` | Tödlicher Winkel | 5 | 2 | `ct501_a4` | Meisterfähigkeit: Gegen Gegner unter 35 % Leben richtet der Jägerblick 25 % mehr Schaden an. |
| `ct501_a6` | Schwerlast-Munition | 4 | 3 | `ct501_a3` | Abschlussfähigkeit (Abzweig): +30 % Schaden gegen Bosse; gegen gepanzerte Gegner insgesamt +35 %. |
| `ct501_a7` | Kopfschuss | 5 | 2 | `ct501_a6` | Meisterfähigkeit (Abzweig): Gegen Gegner mit vollem Leben richtet der Schütze 35 % mehr Schaden an. |
| `ct501_a8` | Zielfernrohr | 3 | 2 | `ct501_a2` | Präzises Zielen auf weite Distanz: Reichweite +8 %; Schaden +6 %. |
| `ct501_a9` | Durchschlagschuss | 4 | 3 | `ct501_a8` | Abschlussfähigkeit (Abzweig): Schüsse durchschlagen 1 weiteren Gegner in der Nähe für 50 % Schaden; Reichweite +5 %. |
| `ct501_a10` | Scharfschütze | 5 | 2 | `ct501_a9` | Meisterfähigkeit (Abzweig): Durchschlagschaden insgesamt +60 %; alle Schüsse +10 % Schaden. |

#### Zweig „Sturmfeuer“ (`sturmfeuer`, Farbe `#ffb63c`)

Zusatzschüsse und Feuerstöße – als Dauerfeuer mit Schockmunition oder als Schrapnell-Schütze.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung |
|---|---|---|---|---|---|
| `ct501_b1` | Schneller Finger | 1 | 1 | — | Ruhiger Finger am Abzug: Feuertempo +10 %. |
| `ct501_b2` | Doppelschütze | 2 | 1 | `ct501_b1` | Serienfeuer: Jede Salve feuert 1 zusätzlichen Blasterschuss (statt 1 nun 2 Schüsse). |
| `ct501_b3` | Feuerwand | 3 | 2 | `ct501_b2` | Jeder 3. Schuss ist ein Feuerstoß mit +55 % Schaden; Reichweite +6 %. |
| `ct501_b4` | Dauerfeuer | 4 | 3 | `ct501_b3` | Abschlussfähigkeit: Feuertempo +10 %, jede Salve feuert 1 weiteren Schuss (insgesamt +2) und alle Schüsse richten 6 % mehr Schaden an. |
| `ct501_b5` | Schockmunition | 5 | 2 | `ct501_b4` | Meisterfähigkeit: Jeder 4. Schuss betäubt das Ziel 0,35 s (Tempo 5 %); Reichweite +4 %. |
| `ct501_b6` | Dauerbeschuss | 4 | 3 | `ct501_b3` | Abschlussfähigkeit (Abzweig): Jeder 2. Schuss ist ein Feuerstoß (+55 % Schaden); Feuertempo +5 % und Schaden +8 %. |
| `ct501_b7` | Kugelhagel | 5 | 2 | `ct501_b6` | Meisterfähigkeit (Abzweig): Der Feuerstoß richtet insgesamt +80 % Schaden an; jede Salve feuert 1 weiteren Schuss (mit Doppelschütze insgesamt +2). |
| `ct501_b8` | Veteranen-Trupp | 3 | 2 | `ct501_b2` | Erfahrene Schützen: Jede Salve feuert 1 weiteren Schuss (mit Doppelschütze 3 Schüsse); Reichweite +6 %. |
| `ct501_b9` | Schrapnellschuss | 4 | 3 | `ct501_b8` | Neue Attacke: Jeder 4. Schuss entfacht am Ziel eine Schrapnellwolke – alle Gegner im Umkreis von 2,4 m nehmen 50 % Schaden. |
| `ct501_b10` | Elite der Republik | 5 | 2 | `ct501_b9` | Meisterfähigkeit (Abzweig): Die Schrapnellwolke trifft im Umkreis von 3 m für 60 % Schaden; Feuertempo +8 %. |

#### Zweig „Kommando-Netz“ (`kommando_netz`, Farbe `#4fe3c1`)

Markierungen und Auren für das Team – oder ein einsamer Jäger, der gebremste und frische Beute hetzt.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung |
|---|---|---|---|---|---|
| `ct501_c1` | Zielaufschaltung | 1 | 1 | — | Jeder Treffer schaltet das Ziel 2,5 s auf: Markierte Gegner nehmen 10 % mehr Schaden von allen Türmen. |
| `ct501_c2` | Schwächungssalve | 2 | 1 | `ct501_c1` | Markierte Gegner nehmen 6 Prozentpunkte mehr Schaden (insgesamt 16 %) und werden 1,5 s um 22 % gebremst. |
| `ct501_c3` | Funkdisziplin | 3 | 2 | `ct501_c2` | Kommando-Netz: Verbündete Türme im Umkreis von 6 m erhalten +8 % Feuertempo (der stärkste Wert zählt, Auren stapeln sich nicht); die Aufschaltung hält 1 s länger. |
| `ct501_c4` | Einsatzleitung | 4 | 3 | `ct501_c3` | Abschlussfähigkeit: Verbündete Türme im Umkreis von 7 m erhalten +10 % Schaden und +6 % Reichweite; die Aufschaltung gibt +8 Prozentpunkte Schaden (insgesamt 24 %) und hält 1,5 s länger. |
| `ct501_c5` | Kettenfunk | 5 | 2 | `ct501_c4` | Meisterfähigkeit: Stirbt ein aufgeschalteter Gegner, werden alle Gegner im Umkreis von 3 m für 3 s aufgeschaltet; die Aufschaltung hält 0,5 s länger. |
| `ct501_c6` | Offizier | 4 | 3 | `ct501_c3` | Abschlussfähigkeit (Abzweig): Offizier im Feld: Verbündete Türme im Umkreis von 7 m erhalten +8 % Schaden und +8 % Reichweite. |
| `ct501_c7` | Kommandant | 5 | 2 | `ct501_c6` | Meisterfähigkeit (Abzweig): Verbündete Türme im Umkreis von 8 m erhalten +12 % Schaden; der Kommandant selbst +8 % Schaden. |
| `ct501_c8` | Schwächenjäger | 3 | 2 | `ct501_c2` | Gegen gebremste Gegner +20 % Schaden; die Bremse der Schwächungssalve wirkt 10 Prozentpunkte stärker (32 %) und 0,5 s länger. |
| `ct501_c9` | Beutegier | 4 | 3 | `ct501_c8` | Abschlussfähigkeit (Abzweig): Gegen gebremste Gegner insgesamt +30 % Schaden; die Markierung gibt insgesamt +22 % Schaden für alle Türme. |
| `ct501_c10` | Kopfgeldjäger | 5 | 2 | `ct501_c9` | Meisterfähigkeit (Abzweig): Gegen Gegner mit vollem Leben +35 % Schaden; alle Schüsse +8 % Schaden. |


### Clone Trooper 212th – „Donner der 212th“ (Akzent `#ff9a2e`)

#### Zweig „Sprenggeschütz“ (`sprenggeschuetz`, Farbe `#ff9a2e`)

Wuchtige Schüsse mit Flächenwirkung – als Sprengladung, Bunkerknacker oder Flächenladung.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung |
|---|---|---|---|---|---|
| `ct212_a1` | Panzersprenger | 1 | 1 | — | Die schweren Geschosse umgehen 20 Prozentpunkte der Panzerung. |
| `ct212_a2` | Gebündelte Ladung | 2 | 1 | `ct212_a1` | Gegen gepanzerte Gegner (AT-ST und AT-AT) richten die Geschosse 20 % mehr Schaden an. |
| `ct212_a3` | Durchschlag | 3 | 2 | `ct212_a2` | Schüsse durchschlagen 1 weiteren Gegner in der Nähe für 35 % Schaden; Reichweite +6 %. |
| `ct212_a4` | Schwerer Einschlag | 4 | 3 | `ct212_a3` | Abschlussfähigkeit: Jeder 3. Schuss ist ein schwerer Einschlag mit +65 % Schaden und trifft alle Gegner im Umkreis von 1,5 m um das Ziel für 45 % Schaden. |
| `ct212_a5` | Sprengladung | 5 | 2 | `ct212_a4` | Meisterfähigkeit: Der schwere Einschlag trifft im Umkreis von 1,9 m für insgesamt 60 % Schaden; gegen gepanzerte Gegner +15 %. |
| `ct212_a6` | Bunkerknacker | 4 | 3 | `ct212_a3` | Abschlussfähigkeit (Abzweig): Gegen Bosse +30 % Schaden; Rüstungsdurchdringung +10 Prozentpunkte. |
| `ct212_a7` | Zerschmetterer | 5 | 2 | `ct212_a6` | Meisterfähigkeit (Abzweig): Gegen Bosse insgesamt +45 % Schaden; alle Schüsse +8 % Schaden. |
| `ct212_a8` | Querschläger | 3 | 2 | `ct212_a2` | Schwere Splittergeschosse: Schüsse durchschlagen 1 weiteren Gegner für 25 % Schaden; alle Schüsse +5 % Schaden. |
| `ct212_a9` | Flächenladung | 4 | 3 | `ct212_a8` | Neue Attacke: Jeder 4. Schuss ist eine Flächenladung – alle Gegner im Umkreis von 2,3 m um das Ziel nehmen 45 % Schaden. |
| `ct212_a10` | Detonation | 5 | 2 | `ct212_a9` | Meisterfähigkeit (Abzweig): Die Flächenladung trifft im Umkreis von 2,8 m für 55 % Schaden und betäubt 0,35 s. |

#### Zweig „Ionensturm“ (`ionensturm`, Farbe `#38c8ff`)

Starke Ionentreffer – mit Ionenentladung und Kettenblitz, Fokusschuss zum Gewitter oder Ionen-Nova.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung |
|---|---|---|---|---|---|
| `ct212_b1` | Aufgeladener Schuss | 1 | 1 | — | Ionenbonus +12 %; die Verlangsamung bremst Gegner 4 Prozentpunkte stärker. |
| `ct212_b2` | Haltefeld | 2 | 1 | `ct212_b1` | Die Verlangsamung hält 0,5 s länger; Ionenbonus +10 %. |
| `ct212_b3` | Resonanzspule | 3 | 2 | `ct212_b2` | Schaden +6 %; gegen widerstandsfähige Gegner (AT-ST und AT-AT) +20 %; Ionenbonus +8 %. |
| `ct212_b4` | Ionenentladung | 4 | 3 | `ct212_b3` | Abschlussfähigkeit: Jeder Ionentreffer entlädt sich: Alle Gegner im Umkreis von 1,8 m um das Ziel erhalten 30 % Schaden und werden 2 s um 32 % gebremst. |
| `ct212_b5` | Kettenblitz | 5 | 2 | `ct212_b4` | Meisterfähigkeit: Jeder Ionentreffer springt auf 1 weiteren Gegner im Umkreis von 2,5 m über (außerhalb der Entladung): 25 % Schaden und 1 s um 20 % gebremst. |
| `ct212_b6` | Ionenwerfer | 4 | 3 | `ct212_b3` | Abschlussfähigkeit (Abzweig): Der Ionenwerfer bündelt seine Ladung: Ionenbonus +20 %; gegen Bosse +25 % Schaden. |
| `ct212_b7` | Gewitterkern | 5 | 2 | `ct212_b6` | Meisterfähigkeit (Abzweig): Jeder 3. Ionenschuss entlädt ein Gewitter und betäubt das Ziel 0,5 s (Tempo 5 %); Feuertempo +8 %. |
| `ct212_b8` | Ladungsspeicher | 3 | 2 | `ct212_b2` | Mehr Ladung im Kern: Ionenbonus +10 %; die Verlangsamung bremst 6 Prozentpunkte stärker. |
| `ct212_b9` | Ionen-Nova | 4 | 3 | `ct212_b8` | Neue Attacke: Jeder 4. Schuss löst eine Ionen-Nova aus – alle Gegner im Umkreis von 2,2 m um das Ziel nehmen 45 % Schaden und werden 0,3 s betäubt. |
| `ct212_b10` | Gewitterfront | 5 | 2 | `ct212_b9` | Meisterfähigkeit (Abzweig): Die Ionen-Nova trifft im Umkreis von 2,8 m für 60 % Schaden; die Verlangsamung wirkt 10 Prozentpunkte stärker und hält 0,5 s länger. |

#### Zweig „Reaktor-Werkstatt“ (`reaktor_werkstatt`, Farbe `#ffd25a`)

Kühlung und Auren für die ganze Linie – oder ein Salvenwerfer, der immer mehr Schüsse wirft.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung |
|---|---|---|---|---|---|
| `ct212_c1` | Kühlmantel | 1 | 1 | — | Der Kühlmantel hält den Werfer kühl: Feuertempo +9 %. |
| `ct212_c2` | Langrohr | 2 | 1 | `ct212_c1` | Reichweite +11 %, Feuertempo +6 %. |
| `ct212_c3` | Wartungstrupp | 3 | 2 | `ct212_c2` | Verbündete Türme im Umkreis von 6 m erhalten +8 % Reichweite und +6 % Feuertempo (der stärkste Wert zählt); eigenes Feuertempo +5 %. |
| `ct212_c4` | Überlastung | 4 | 3 | `ct212_c3` | Abschlussfähigkeit: Verbündete Türme im Umkreis von 7 m erhalten +10 % Schaden; eigene Angriffe +6 % Schaden und 4 Prozentpunkte stärkere Verlangsamung. |
| `ct212_c5` | Kühlender Kern | 5 | 2 | `ct212_c4` | Meisterfähigkeit: Reichweite +5 %, Schaden +5 % und Rüstungsdurchdringung +10 Prozentpunkte. |
| `ct212_c6` | Salvenwerfer | 4 | 3 | `ct212_c3` | Abschlussfähigkeit (Abzweig): Jede Salve feuert 1 weiteren Ionenschuss; Feuertempo +4 %. |
| `ct212_c7` | Reaktorsturm | 5 | 2 | `ct212_c6` | Meisterfähigkeit (Abzweig): Jede Salve feuert 1 weiteren Schuss (insgesamt +2) und Reichweite +5 %. |
| `ct212_c8` | Schwerer Kern | 3 | 2 | `ct212_c2` | Der Reaktorkern liefert mehr Leistung: Schaden +8 %; die Verlangsamung bremst 6 Prozentpunkte stärker. |
| `ct212_c9` | Überladung | 4 | 3 | `ct212_c8` | Abschlussfähigkeit (Abzweig): Jeder 3. Schuss ist eine Überladung mit +60 % Schaden; Ionenbonus +10 %. |
| `ct212_c10` | Schwerer Ionenblaster | 5 | 2 | `ct212_c9` | Meisterfähigkeit (Abzweig): Der Werfer wird zum schweren Ionenblaster: Schaden +10 %, Feuertempo +8 %. |

## 4. Modifikatoren, Obergrenzen und Balancing

### 4.1 Obergrenzen (`SkillTrees.CAPS`)

Additive Schlüssel werden summiert und auf die Obergrenze gekappt; Intervall-Schlüssel
(`strike_interval`, `stun_interval`, `knock_interval`, `nova_interval`) nehmen den
kleinsten positiven Wert. Tooltips zeigen die gedeckelten Summen samt Obergrenze.


| Schlüssel | Obergrenze | Bedeutung |
|---|---|---|
| `armor_pierce_add` | 1.0 | Rüstungsdurchdringung +100 Prozentpunkte |
| `aura_damage_pct` | 0.12 | Aura: verbündete Türme +12 % Schaden |
| `aura_fire_rate_pct` | 0.08 | Aura: verbündete Türme +8 % Feuertempo |
| `aura_range_pct` | 0.08 | Aura: verbündete Türme +8 % Reichweite |
| `cleave_frac` | 0.6 | Wirbelschaden +60 % |
| `cleave_slow_add` | 0.25 | Wirbel-Bremse 25 % |
| `cleave_targets` | 4.0 | Wirbel-Zusatzziele 4 |
| `damage_pct` | 0.3 | Schaden +30 % |
| `execute_pct` | 0.25 | Finisher: +25 % gegen Gegner unter 35 % Leben |
| `extra_shots` | 2.0 | +2 Schuss je Salve |
| `fire_rate_pct` | 0.2 | Angriffsgeschwindigkeit +20 % |
| `frenzy_max` | 5.0 | Rausch: max. 5 Stapel (bis +15 %) |
| `frenzy_step_pct` | 0.03 | Rausch je Stapel +3 % |
| `ion_chain_frac` | 0.3 | Kettenblitz +30 % Schaden |
| `ion_chain_radius` | 2.5 | Kettenblitz Radius 2.5 m |
| `ion_chain_slow_add` | 0.25 | Kettenblitz bremst 25 % |
| `ion_chain_slow_duration` | 1.25 | Kettenblitz Bremse 1.25 s |
| `ion_chain_targets` | 1.0 | Kettenblitz: 1 weiterer Gegner |
| `ion_pct` | 0.4 | Ionenbonus +40 % |
| `knock_distance` | 1.2 | Rückstoß 1.2 m |
| `mark_bonus` | 0.25 | Markierung: +25 % Schaden für alle Türme |
| `nova_frac` | 0.6 | Schockwellen-Schaden +60 % |
| `nova_radius` | 3.5 | Schockwellen-Radius 3.5 m |
| `nova_stun` | 0.8 | Schockwellen-Lähmung 0.8 s |
| `opening_pct` | 0.35 | Eröffnung: +35 % gegen Gegner mit vollem Leben |
| `pierce_frac` | 0.6 | Durchschlagschaden +60 % |
| `pierce_targets` | 1.0 | Durchschlag: 1 weiterer Gegner |
| `ramp_max` | 9.0 | Max. Wutstapel 9 (bis +36 %) |
| `ramp_per_attack` | 2.0 | Wut: 2 Stapel je Angriff |
| `ramp_step_pct` | 0.04 | Wut je Stapel +4 % |
| `range_pct` | 0.2 | Reichweite +20 % |
| `slow_add` | 0.4 | Verlangsamung 40 Prozentpunkte stärker |
| `splash_knock` | 0.8 | Wurf-Rückstoß 0.8 m |
| `splash_pct` | 0.5 | Wurfradius +50 % |
| `splash_slow_add` | 0.6 | Wurf-Bremse 60 % |
| `splash_stun` | 0.6 | Wurf-Lähmung 0.6 s |
| `strike_bonus_pct` | 0.8 | Spezialangriff-Schaden +80 % |
| `stun_duration` | 1.1 | Lähmung 1.1 s (Tempo 5 %) |
| `unlock_throw` | 1.0 | Lichtschwertwurf freigeschaltet |
| `vs_armored_pct` | 0.35 | Schaden gegen gepanzerte Gegner +35 % |
| `vs_boss_pct` | 0.45 | Schaden gegen Bosse +45 % |
| `vs_slowed_pct` | 0.3 | Jagd: +30 % gegen gebremste Gegner |

### 4.2 Wichtige gekappte Werte (Beispiele)

- `fire_rate_pct` Cap 0,20: z. B. 212th Reaktor-Werkstatt (Pfad B roh +24 %) und Anakins Rasender Zorn (roh +21 %) wirken mit ×1,20.
- `splash_pct` Cap 0,50: Ahsokas Machtwurf-Pfad A (roh +60 %) wirkt mit ×1,50.
- `strike_bonus_pct` Cap 0,80, `damage_pct` Cap 0,30, `range_pct` Cap 0,20, `ion_pct` Cap 0,40, `vs_boss_pct` Cap 0,45, `mark_bonus` Cap 0,25, `knock_distance` Cap 1,2 m, `stun_duration` Cap 1,1 s, `nova_radius` Cap 3,5 m, `nova_frac` Cap 0,60, `nova_stun` Cap 0,8 s, `unlock_throw` Cap 1,0.

### 4.3 Ausbau-Stufen außerhalb des Skill Trees (entfernt)

- `GameData.tower_stats(type, _level = 1)` liefert immer die Basisausführung (Stufe 1). `MAX_LEVEL`, `UPGRADE_*`, `tower_max_upgrades()`, `max_level_for()`, `upgrade_info()`, `blaster_shot_count()`, `Tower.upgrade()`, `Tower.get_upgrade_info()` sind entfernt.
- HUD: kein Upgrade-Knopf, keine Upgrade-Aktion (`U` frei), Statistikzeile „★ Basisausführung · nur Skill Tree“ plus Spezialisierung.
- **Modell-Ausführung aus dem Skill Tree:** `Tower.visual_tier()` = 1 Basis, 2 ab Capstone (Stufe 4), 3 ab Meister (Stufe 5); `_refresh_visual_tier()` baut `TowerVisual` neu (mit Upgrade-FX). `TowerVisual.play_fire(throw)` wirft, sobald der Skill den Wurf freigeschaltet hat.

### 4.4 Spezielle Mechanik-Regeln (Runde 5)

- **Lichtschwertwurf:** Mod `unlock_throw` ≥ 0,5 (Ahsoka `ahsoka_b1`, Anakin `anakin_c1`) setzt `sabre_throw = true`, `weapon_kind = "sabre"`, Reichweite `throw_range` (Ahsoka 165, Anakin 175), Fläche `throw_splash` (42 / 48) — ohne Skill bleibt der Jedi reiner Nahkämpfer (`weapon_kind = "melee"`).
- **Schockwelle/Nova:** `Tower._begin_attack()` setzt `_atk_nova` (jeder `nova_interval`-te Angriff). `Game._on_tower_fired()` übergibt `"nova"` an das Projektil (`Projectile.is_nova()`). `Game._apply_nova(tower, source, center)` trifft `Combat.splash_targets` im Radius `nova_radius` mit `nova_frac × tower.damage` (Panzerung mit Rüstungsdurchdringung des Turms) und lähmt optional `nova_stun` Sekunden (Tempo 5 %); `source` (Primärziel) ist vom Zusatzschaden ausgenommen, die Lähmung trifft alle. Aufrufe: `_resolve_sabre_melee()` (Machtstoß/Machtbeben im Nahkampf), `_on_projectile_hit()` (Schrapnellschuss, Flächenladung, Ionen-Nova) und `_on_projectile_exploded()` (Machtbeben beim Wurf).
- **Wut/Rausch:** `ramp_step_pct`, `ramp_max`, `ramp_decay_add`, `ramp_per_attack` (Stapel je Angriff, Cap 2: Lodernde Wut `anakin_b8` = 2, Wutsturm `anakin_b6` = 2); Verfall `RAMP_DECAY_SECONDS = 3.5` + Bonus; Kriegsrausch (`frenzy_step_pct`, `frenzy_max`, `FRENZY_DECAY_SECONDS = 4.0`) über `add_kill_frenzy()`.
- **Finisher/Eröffnung/Jagd:** `EXECUTE_THRESHOLD = 0.35`; gelten für Hieb, Wirbel, direkten Schuss und Wurf-Einschlag, nicht für Durchschlagsnebenziele, Ionenentladung und Kettenblitz.
- **Weitere:** Markierung (`mark_bonus`, `mark_duration_add`, `mark_slow_add`, `mark_spread_radius` für Kettenfunk) auf Blastertreffern; Auren (`aura_radius`, `aura_damage_pct`, `aura_fire_rate_pct`, `aura_range_pct`); Ionenentladung/Kettenblitz; Wirbel (`cleave_*`); Durchschlag (`pierce_*`); Zusatzschüsse (`extra_shots`, Cap 2); `splash_*` für Wurfkontrolle.

## 5. Skill-Tree-Oberfläche (Runde 5: Holo-Baum „Konstellation“)

- Schwebendes Holo-Fenster (1200 × 672 logisch) vor Weltraum-Hintergrund (`SpaceBackdrop`, `WindowFrame`), Kopf mit Porträt, Spezialisierung, XP-Leiste, Punkten und Schließen-Knopf.
- Baumfläche `TreeCanvas` 1160 × 528 mit Start-Kern (`CANVAS_CENTER = (580, 264)`), Sektor-Schleiern je Zweig, konzentrischen Holo-Ringen mit rotierenden Skalenstrichen, Verbindungen vom Kern zu den Einstiegen und zwischen den Knoten (an beiden Gabelungen zwei). Pfeilspitzen und wandernde Funken zeigen den Weg; freigeschaltete Verbindungen leuchten in der Zweigfarbe.
- **Holo-Kristall-Knoten** (`HoloNodeButton`, 100 × 48, Button-Name `Node_<id>`): sechseckige Platte mit Zweigfarbe, Glyphen-Wasserzeichen, Name, Kosten-Sockel mit Zahl am rechten Rand, fünf Stufen-Pips (gefüllt bis zur Stufe), Goldstern bei freigeschalteten Knoten, wandernder Lichtschimmer; der nächste Knoten pulsiert, gesperrte Knoten werden gar nicht erst erzeugt.
- Detailkarte `(852, 246, 300, 404)` rechts unten: Legende („KONSTELLATION“, Freigeschalteter Knoten / Nächster Knoten / Verborgene Stufe, „NÄCHSTE KNOTEN“ je Zweig) bzw. beim Hover Datenblatt mit Name, Zweig, Status, Beschreibung, Kosten, Voraussetzung (erfüllt/fehlt), Aktuell/Nach Freischaltung, Obergrenzen-Hinweis und Klick-Hinweis. Alle Texte sprechen von **Knoten**.
- Zweig-Beschriftungen (`BRANCH_LABEL_POS`) oben links (`b0`), oben rechts (`b1`) und unten links (`b2`). Layout in `SLOT_OFFSETS` (10 Slots je Zweig, relativ zum Kern): `b0`/`b1` obere Fächer (`x1` nah am Kern, `x3` Gabelung I, `x4/x5` oberer Hauptpfad, `x6/x7` Nebenpfad, `x8/x9/x10` Langpfad), `b2` unterer Fächer. Geometrie-Test `test_panel_constellation_layout_no_overlaps` prüft Canvas-Grenzen, 3 px Abstand zwischen Knoten, Abstand zu Kern, Detailkarte und Beschriftungen.
- Helfer/API unverändert: `get_visible_node_ids()`, `is_visible_node()`, `get_next_node_ids(branch_index)`, `get_next_node_id()`, `get_node_button(id)`, `node_state(id)`, `hover_node(id)`, `get_tooltip_text()`, `get_branch_name_text()`, `get_branch_points_text()`, `set_status_text()`, Signale `unlock_requested`, `reset_requested`, `closed`.

## 6. Visuelle Auswirkungen und Performance

- Skill-Ring am Sockel, Leuchtenergie am Modell, Zweigfarbe (bei Capstones kräftiger) und Modell-Ausführung 1–3 über `TowerVisual`; Freischalten/Zurücksetzen spielt `play_upgrade()` und den Sockelring-Impuls.
- `modifiers_for()`/`merge_mods()` laufen nur bei Änderungen, nie pro Frame; das Panel ruft geschlossen `set_process(false)`; alle Effekte sind prozedurale Controls (`_draw()`, eigenes `_process` mit `Engine.time_scale`-Ausgleich).

## 7. Tests und Qualitätssicherung

### 7.1 Automatische Tests (Headless)

- `tests/test_skill_trees.gd` (14 Tests): Datenstruktur (120 eindeutige Knoten, Stufen/Kosten/Voraussetzungen, Kinder, Pfadkosten 9), beide Gabelungen/exklusivität, XP, Tooltips (inkl. Wurf und Nova), Obergrenzen/Summen/Determinismus, Freischaltregeln/Reset, Wurf-Freischaltung und Modell-Ausführung, Gameplay-Pfade aller vier Einheiten (Wurf/Fläche/Bremse/Jagd, Wirbel, Machtstoß, Ramp/Frenzy, Zornhieb/Finisher/Bosse, Machtbeben, Doppelschütze/Feuerstoß, Schrapnell, Markierung/Kettenfunk/Auren, Ionen-Nova, Flächenladung/Detonation, Salvenwerfer-Aura), Panel-Zustände, Gabelungsanzeige, Reset-Ablauf, kein „Wolke“-Text und Konstellations-Layout.
- `tests/test_skill_master.gd` (5 Tests): 36 Meister (Stufe 5, Kosten 2, Blätter, 9-Punkte-Pfade), Wirkung aller 120 Fähigkeiten (jeder Knoten verändert mindestens einen Modifikator), Meister-Tooltips, Gabelungsentscheidung im Panel für alle vier Einheiten inkl. Ausführung 1→3 und Reset, Aura-Rücknahme beim Reset.
- Weitere Suiten prüfen GameData (keine Ausbau-Stufen, alte Upgrade-Namen als Skill-Knoten), Kampfsystem (Ionenbonus aus Skills, Wurf-Splash aus Skills), Einstellungen (15 Aktionen, kein `upgrade`), HUD, UI und Szenen.
- Geometrie-Check als eigener Headless-Lauf: `tmp_work/geo_check.gd` (während der Entwicklung; 0 Fehler).

### 7.2 Echter Fensterlauf Runde 5 (2560 × 1440)

- `tmp_work/qa/qa_round5.gd` startete das Hauptspiel im Fenster bei 2560×1440, platzierte Ahsoka und einen Klon-Schweren, öffnete den Skill Tree und schaltete Pfade Frei: 7 Aufnahmen (`01_ahsoka_initial`, `02_ahsoka_hover_a1`, `03_ahsoka_gabelung1`, `04_ahsoka_gabelung2`, `05_ahsoka_meister`, `06_ct212_ionennova`, `07_spiel_dock`), alle 2560×1440.
- Geprüft: Holo-Knoten (Hex-Platten, Glyphen, Kosten-Sockel, Pips, Goldstern), Sektor-Schleier und Sternenringe, Legende „KONSTELLATION“, Datenblatt, beide Gabelungen (je zwei Optionen), Meisterpfad, 212th-Baum mit Ionen-Nova-Pfad, Dock ohne Upgrade-Knopf. Nach Anpassung von `DETAIL_H` (364 → 404) und kürzeren Legendentexten passt der längste Tooltip in die Karte.

## 8. Offene Punkte und Änderungsnachweis

- Kein Speichersystem für Skill-Fortschritt (bewusst).
- Die Datenpflege erfolgt in `scripts/core/skill_tree_defs.gd`; neue Knoten immer mit eigener ID, eigenem Namen, eigener Beschreibung und eigener Wirkung anlegen und gegen `test_skill_trees.gd`/`test_skill_master.gd` sowie den Geometrie-Check prüfen.
- Frühere Runden (Skill-Tree 1.0–4.0) sind historisch in `PROJECT_STATUS.md` (§0.4–§0.7) dokumentiert.

## 9. Runde 10 (25.12.2026) – Design- und Performance-Überarbeitung (Funktionen unverändert)

- **Gestaltung (`scripts/ui/skill_tree_panel.gd`):** zentraler Startkern mit Porträt und
  Marke „START“; blasse Hex-Sockel an allen 30 Slots; neue Zweigplatten `BranchPlate`
  (Glyph, Name, Fortschrittsbalken, Ticks, „x / 9 P.“); `DetailFrame` um die Detailkarte;
  `HoloNodeButton` mit Zustandsmarken (Schloss/Diamant/Stern), größeren Pips, 11-px-Namen
  (lange Einzelwörter 10 px); überarbeitete Legende, Tippzeile und Freischalt-Burst.
- **Layout:** `DETAIL_Y` 216 (statt 246), damit der Reset-Knopf darunter Platz hat;
  `BRANCH_LABEL_POS` = [(8, 4), (240, 4), (30, 490)] – Beschriftung 1 lag zuvor unter der
  Detailkarte. Der Geometrie-Test rechnet die Detailkarte jetzt mit `CANVAS_POS` (20, 92)
  in Canvas-Koordinaten um und prüft zusätzlich Label-gegen-Label-Überlappung.
- **Performance (1920×1080):** Hintergrund/`TreeCanvas`/Knotenpulse zeichnen gedrosselt
  (ca. 12/20/30 Hz), breite Scheinlinien ohne AA, weniger Sterne/Nebelquads. Gemessen:
  42,8 → 11,3 ms/Frame (23 → 88 fps) im Leerlauf, 11,4 ms bei Hover, 12,7 ms beim
  Freischalt-Burst. Details: `docs/QUALITAETSRUNDE_2026-12.md` §10.
- **Audio:** `HoloNodeButton` setzt `eb_sfx_press` = "", damit ein Klick nur **einen**
  Feedback-Sound spielt (vorher `ui_click` + `ui_confirm`/`ui_error`).
- **Unverändert:** 120 Knoten, Baumdaten, Kosten, XP, Gabelungen, Exklusivität, Reset
  (40 Credits), Auren, Modell-Ausführung; alle Skill-Tests grün (19/19 in den beiden
  Skill-Suiten). Screenshots: `docs/screenshots/runde10_1920x1080/19_…` bis `23_…`.
- **Upgrade-System:** Es gibt weiterhin kein getrenntes Ausbau-Upgrade außerhalb des
  Skill Trees (seit Runde 5); der Skill Tree ist die Fortschrittsebene.
