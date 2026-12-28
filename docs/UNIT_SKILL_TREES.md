# Individuelle Skill Trees – Star Fight (Skill-Tree-Überarbeitung 26.12.2026)

Stand: 26.12.2026. Vier Einheiten, je ein Baum mit drei thematischen Zweigen und
**zehn Holo-Knoten pro Zweig** (`x1..x10`) = **120 Fähigkeiten**. Jeder Zweig hat zwei
Gabelungen und drei Meisterpfade zu je 9 Punkten. Der Skill Tree ist das **einzige**
Verbesserungssystem für platzierte Einheiten; das frühere kaufbare Credit-Upgrade-System
ist entfernt (`docs/UPGRADE_SYSTEM_CLEANUP.md`). Die Daten stehen in
`scripts/core/skill_tree_defs.gd` (`const TREES`), Regeln und Texte in
`scripts/core/skill_trees.gd`.

**Herkunft der bevorzugten Darstellung:** Die radiale „Konstellation“ (zentraler
START-Kern mit Porträt, sternförmig nach außen laufende Zweige, sichtbare
Verbindungslinien mit Pfeilspitzen, Gabelungen, Holo-Knoten, Detailkarte
„KONSTELLATION“, XP-Leiste, Reset-Knopf) stammt aus dem Branch
`origin/qualitaetsrunde-2026-12-25` (Commit `9061a3b`, „Konstellation 5.0“). Übernommen
wurden ausschließlich die Skill-Tree-Komponenten (`skill_tree_defs.gd`, `skill_trees.gd`,
`skill_tree_panel.gd`, `tower_progress.gd` sowie die Skill-API in `tower.gd`,
`game.gd`, `hud.gd`); das übrige Projekt (Phase-1-Gegner, Bossphasen, aktive
Fähigkeiten, Synergien, Wellen, Audio, Hoth) blieb unverändert. Die aktive
Fähigkeiten-/Synergie-Anbindung (23 Knoten mit `ability_*`/`synergy_pct`), die
XP-Werte der drei neuen Gegnertypen und die automatische Tooltip-Dichte im Panel sind
Neuerungen dieser Runde; die Baumstruktur selbst musste nicht rekonstruiert werden.

## 1. Architektur und Datenfluss

- `TowerProgress` (`scripts/entities/tower_progress.gd`) gehört zu genau einer platzierten Einheit: `uid` (eindeutig, statischer Zähler), `tower_type`, `level` (1–10), `xp`, `unlocked`, `add_xp()`, `unlock(node_id)`, `unlock_block_reason(node_id)` (`unknown` / `owned` / `prereq` / `exclusive` / `points` / `ok`), `reset_skills()`, `mods()`, `specialization()`, `available_points()`, `spent_points()`, `summary_line()`.
- `Tower` (`scripts/entities/tower.gd`) hält `progress`, `aura_mods`, `stats`, `_mods` und berechnet alles nur bei Konfiguration, Freischalten, Zurücksetzen oder Aura-Änderung (`_recompute_stats()`, `_compute_mods()`). Ohne Skills sind die Kampfwerte exakt `GameData.tower_stats(type, 1)`. `get_level()` liefert das Charakterlevel (`progress.level`), `get_skill_modifiers()` die aktuellen Mods, `visual_tier()` die Modell-Ausführung (1 Basis, 2 ab Capstone, 3 ab Meister).
- Fähigkeiten: `get_ability_power()`, `get_ability_radius()`, `get_ability_cooldown()`, `get_ability_shots()` mischen die Mods `ability_power_pct`, `ability_radius_pct`, `ability_cooldown_pct`, `ability_shots` einmal in die Basiswerte von `AbilityData` (`scripts/core/ability_data.gd`).
- `Game` (`scripts/game/game.gd`) verteilt Auren zentral (`_refresh_support_auras()`), wertet Synergien nur bei Änderungen neu aus (`_recompute_synergies()`), öffnet das Panel (`open_skill_tree(tower)`), verarbeitet Unlock/Reset (`_on_skill_unlock_requested()`, `_on_skill_reset_requested()`), führt den zentralen Schadenspfad (`_apply_damage()`) und alle Kampf-Hooks (`_apply_nova()`, `_resolve_sabre_melee()`, `_on_projectile_hit()`, `_on_projectile_exploded()`, `_on_ability_tick()`).
- `Projectile` (`scripts/entities/projectile.gd`) kennt `kind`, `special`, `nova` (`is_nova()`), `armor_pierce`, `vs_armored`, `vs_boss`, `execute_pct`, `opening_pct`, `vs_slowed_pct`, `ion_bonus`, `stun`, `splash`, Wurfkontrolle u. a.; Projektile behalten ihren `damage_resolver`.
- `SkillTreePanel` (`scripts/ui/skill_tree_panel.gd`) ist rein anzeigend und sendet `unlock_requested(node_id)`, `reset_requested`, `closed` an `Game`.
- Regeln: Auren stapeln sich nicht (stärkster Wert je Stat, Spender ausgenommen). Zurücksetzen kostet 40 Credits (`RESET_COST`) nach Bestätigung und gibt alle Punkte zurück. Kein Speichersystem für laufende Schlachten (§8).

## 2. Erfahrung, Level und Skillpunkte

- Höchststufe 10, kumulierte XP-Schwellen `[0, 60, 150, 280, 450, 660, 900, 1180, 1500, 1900]`, je Aufstieg ab Stufe 2 genau **1 Skillpunkt** → höchstens **9 Punkte** (`MAX_SKILL_POINTS`). Die Schwellen wurden nicht verändert.
- XP für Schaden: 0,10 je tatsächlich zugefügtem LP-Verlust (`XP_PER_DAMAGE`), gebucht in `Game._apply_damage()` nach `Enemy.take_damage()` (kein Überkill).
- XP für Unterstützung: 2 je wirksamer Verlangsamung bzw. Markierung (`SUPPORT_XP_SLOW`, `SUPPORT_XP_MARK`), einmalig je Treffer.
- Abschluss-XP je Gegnertyp (`KILL_XP`, einmalig beim Tod über `Game._credit_kill()`): Sturmtruppler 8, **Späher 5**, **Schildträger 12**, **Techniker 10**, AT-ST 25, AT-AT 400. Die drei neuen Gegnertypen wurden in dieser Runde ergänzt; die übrigen Werte sind unverändert.
- **9 Punkte meistern genau einen Pfad eines Zweigs** (jeder Pfad kostet `[1, 1, 2, 3, 2]` = 9). Für einen zweiten Pfad braucht die Einheit eine zweite Einheit mit eigenem Fortschritt. Die Progression passt zu einer normalen Zehn-Wellen-Partie und wurde nicht angepasst.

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

### 3.1 Die sieben Knotenzustände

| Zustand | Erkennung | Darstellung im Baum und im Datenblatt |
|---|---|---|
| 1. Zentraler Startknoten | START-Kern in der Mitte (kein Button, Kosten 0) | Porträt der Einheit im leuchtenden Kern mit Ringen und Marke „START“; von ihm gehen die drei Zweige aus |
| 2. Noch nicht freigeschaltet | spätere Stufe, Voraussetzung fehlt (`locked`) | blasser Geister-Sockel (Hex-Umriss) ohne Namen, Button oder Tooltip; Legende „Verborgene Stufe“ |
| 3. Voraussetzungen erfüllt, zu wenig Punkte | `node_state == "ready"` | blassblaue Holo-Platte mit Schloss, „es fehlen N“ in der Legende; Datenblatt „Nächster Knoten · zu wenig Punkte“ mit Hinweis zum Sammeln von XP |
| 4. Freischaltbar | `node_state == "available"` | leuchtet in der Zweigfarbe und pulsiert, Pfeilspitze und Funken auf der Verbindung; Datenblatt „Nächster Knoten · freischaltbar“ mit Klick-Hinweis |
| 5. Bereits freigeschaltet | `node_state == "unlocked"` (Kosten 1–2) | goldener Stern, gefüllte Stufen-Pips, leuchtende Verbindungslinie in Zweigfarbe |
| 6. Vollständig ausgebaut | `node_state == "maxed"` (Kosten 3: Capstones `x4`/`x6`/`x9`) | goldene Umrandung mit Stern, alle Pips gefüllt, Datenblatt „Vollständig ausgebaut“; Meister (`x5`/`x7`/`x10`) tragen vollen Pfad und goldenen Stern |
| 7. Aktuell nicht erreichbar | `unlock_block_reason() == "exclusive"` (anderer Abzweig der Gabelung bereits gewählt) | Knoten wird aus dem Baum entfernt (kein Button, kein Tooltip); `Tower.unlock_skill()` lehnt ab, das Panel meldet „Dieser Abzweig ist blockiert: X wurde bereits gewählt.“ |

### 3.2 Fähigkeiten, Kosten, Voraussetzungen und Wirkung

Die folgenden Tabellen werden aus `scripts/core/skill_tree_defs.gd` erzeugt. Die Spalte
„Modifikatoren“ nennt die tatsächlichen Roh-Werte eines Knotens (Summen werden mit
`SkillTrees.CAPS` gedeckelt, §4.1).

### Ahsoka Tano – „Klingen der Jedi“ (Akzent `#ffd86b`)

#### Zweig „Shien-Klinge“ (`shien_klinge`, Farbe `#9fe64a`)

Duellkunst im Nahkampf: Konterhiebe oder Klingenwirbel – zwei Wege ab Stufe 2/3.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung | Modifikatoren |
|---|---|---|---|---|---|---|
| `ahsoka_a1` | Wachsames Auge | 1 | 1 | — | Ahsoka liest die Deckung ihres Gegners und führt die Klinge an der Rüstung vorbei: Rüstungsdurchdringung +15 Prozentpunkte (Nahkampf und Wurf). | Rüstungsdurchdringung +15 Prozentpunkte |
| `ahsoka_a2` | Shien-Haltung | 2 | 1 | `ahsoka_a1` | Geübte Duellhaltung: Alle Angriffe richten 5 % mehr Schaden an; Angriffsgeschwindigkeit +5 %. | Schaden +5 %; Angriffsgeschwindigkeit +5 % |
| `ahsoka_a3` | Sturmende Deckung | 3 | 2 | `ahsoka_a2` | Jeder 3. Angriff ist ein Konterhieb mit +50 % Schaden (Nahkampf und Wurf). | Spezialangriff: jeder 3. Angriff; Spezialangriff-Schaden +50 % |
| `ahsoka_a4` | Konterhieb | 4 | 3 | `ahsoka_a3` | Abschlussfähigkeit: Konterhieb insgesamt +70 % Schaden; Angriffsgeschwindigkeit +8 %; Rüstungsdurchdringung +10 Prozentpunkte. | Spezialangriff-Schaden +20 %; Angriffsgeschwindigkeit +8 %; Rüstungsdurchdringung +10 Prozentpunkte |
| `ahsoka_a5` | Letzter Schnitt | 5 | 2 | `ahsoka_a4` | Meisterfähigkeit: Konterhieb insgesamt +80 % Schaden; gegen Gegner unter 35 % Leben +25 % Schaden (Nahkampf und Wurf). | Spezialangriff-Schaden +10 %; Finisher: +25 % gegen Gegner unter 35 % Leben |
| `ahsoka_a6` | Blitzkonter | 4 | 3 | `ahsoka_a3` | Abschlussfähigkeit (Abzweig): Jeder 2. Angriff ist ein Konterhieb mit insgesamt +65 % Schaden; Angriffsgeschwindigkeit +5 %. | Spezialangriff: jeder 2. Angriff; Spezialangriff-Schaden +15 %; Angriffsgeschwindigkeit +5 % |
| `ahsoka_a7` | Meisterin der Klingen | 5 | 2 | `ahsoka_a6` | Meisterfähigkeit (Abzweig): Konterhieb insgesamt +80 % Schaden; gegen Bosse +25 % Schaden. | Spezialangriff-Schaden +15 %; Schaden gegen Bosse +25 % |
| `ahsoka_a8` | Kreischende Klinge | 3 | 2 | `ahsoka_a2` | Der Hieb zieht 1 weiteren Gegner im Umkreis von 2 m um das Ziel mit: 25 % Schaden. | Wirbel-Zusatzziele 1; Wirbelschaden +25 %; Wirbelradius +2 m |
| `ahsoka_a9` | Tanz der Doppelklinge | 4 | 3 | `ahsoka_a8` | Abschlussfähigkeit (Abzweig): Der Wirbel trifft 1 weiteres Ziel (insgesamt 2) mit 40 % Schaden; Radius 2,8 m; Angriffsgeschwindigkeit +7 %. | Wirbel-Zusatzziele 1; Wirbelschaden +15 %; Wirbelradius +0.8 m; Angriffsgeschwindigkeit +7 % |
| `ahsoka_a10` | Sog des Sturms | 5 | 2 | `ahsoka_a9` | Meisterfähigkeit (Abzweig): 1 weiteres Wirbelziel (insgesamt 3) mit 50 % Schaden; alle Wirbelziele werden 1 s um 20 % gebremst. | Wirbel-Zusatzziele 1; Wirbelschaden +10 %; Wirbel-Bremse 20 %; Wirbel-Bremse 1 s |

#### Zweig „Machtwurf“ (`machtwurf`, Farbe `#4fe3c1`)

Der geworfene Lichtschwert-Wirbel: neuer Angriff Lichtschwertwurf mit Flächen- und Machtwirkung.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung | Modifikatoren |
|---|---|---|---|---|---|---|
| `ahsoka_b1` | Lichtschwertwurf | 1 | 1 | — | Neuer Angriff: Ahsoka wirft ihr Lichtschwert auf Gegner außerhalb der Klingenreichweite (Reichweite 165, Flächenschaden 42). | Lichtschwertwurf freigeschaltet |
| `ahsoka_b2` | Gebündelter Wurf | 2 | 1 | `ahsoka_b1` | Der Wurf entfaltet sich breiter: Wurfradius +20 %; alle Angriffe +5 % Schaden. | Wurfradius +20 %; Schaden +5 % |
| `ahsoka_b3` | Wirbelwurf | 3 | 2 | `ahsoka_b2` | Jeder 3. Angriff ist ein Wirbelwurf mit +45 % Schaden; Wurfradius +10 %. | Spezialangriff: jeder 3. Angriff; Spezialangriff-Schaden +45 %; Wurfradius +10 % |
| `ahsoka_b4` | Sturmwurf | 4 | 3 | `ahsoka_b3` | Abschlussfähigkeit: Wurfradius +30 %; alle Getroffenen werden 1,2 s um 18 % gebremst. | Wurfradius +30 %; Wurf-Bremse 18 %; Wurf-Bremse 1.2 s |
| `ahsoka_b5` | Wirbeljäger | 5 | 2 | `ahsoka_b4` | Meisterfähigkeit: Gegen gebremste Gegner richtet Ahsoka 30 % mehr Schaden an (Nahkampf und Wurf). | Jagd: +30 % gegen gebremste Gegner |
| `ahsoka_b6` | Machtorkan | 4 | 3 | `ahsoka_b3` | Abschlussfähigkeit (Abzweig): Der Wurf entfesselt einen Machtorkan: Wurfradius +18 %; alle Getroffenen werden 0,55 s gelähmt und 0,7 m zurückgestoßen; Schaden +8 %. | Wurfradius +18 %; Wurf-Lähmung 0.55 s; Wurf-Rückstoß 0.7 m; Schaden +8 % |
| `ahsoka_b7` | Machtfessel | 5 | 2 | `ahsoka_b6` | Meisterfähigkeit (Abzweig): Die Lähmung hält 0,3 s länger (0,85 s), der Rückstoß reicht 0,3 m weiter (1 m) und der Wurfradius wächst um 10 %. Doppelklingenwirbel: −15 % Abklingzeit. | Lähmung 0.3 s (Tempo 5 %); Rückstoß 0.3 m; Wurfradius +10 %; Abklingzeit −15 % |
| `ahsoka_b8` | Weitreichender Wurf | 3 | 2 | `ahsoka_b2` | Ahsoka wirft weiter und breiter: Reichweite +12 %; Wurfradius +10 %. | Reichweite +12 %; Wurfradius +10 % |
| `ahsoka_b9` | Klingenhagel | 4 | 3 | `ahsoka_b8` | Abschlussfähigkeit (Abzweig): Jeder 2. Angriff ist ein Wirbelwurf mit +75 % Schaden; Wurfradius +10 %. Doppelklingenwirbel: +1 Trefferwelle. | Spezialangriff: jeder 2. Angriff; Spezialangriff-Schaden +75 %; Wurfradius +10 %; Fähigkeit: +1 Trefferwelle |
| `ahsoka_b10` | Sturm der Klingen | 5 | 2 | `ahsoka_b9` | Meisterfähigkeit (Abzweig): Feuertempo +9 %; alle Angriffe +8 % Schaden. Doppelklingenwirbel: +20 % Schaden, +15 % Radius. | Angriffsgeschwindigkeit +9 %; Schaden +8 %; Fähigkeitenschaden +20 %; Fähigkeitsradius +15 % |

#### Zweig „Machtband“ (`machtband`, Farbe `#a68bff`)

Die Macht hält, stößt und betäubt – neue Attacke Machtstoß sowie Kontrolle im Nahkampf.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung | Modifikatoren |
|---|---|---|---|---|---|---|
| `ahsoka_c1` | Gedankenanker | 1 | 1 | — | Jeder Nahkampftreffer drückt den Gegner 0,5 m auf dem Pfad zurück (Bosse halb so weit). | Rückstoß: jeder Angriff; Rückstoß 0.5 m |
| `ahsoka_c2` | Druckwelle | 2 | 1 | `ahsoka_c1` | Die Druckwelle trifft härter: Rückstoß +0,2 m (0,7 m); jeder 4. Nahkampfangriff lähmt das Ziel 0,5 s. | Rückstoß 0.2 m; Lähmung: jeder 4. Angriff; Lähmung 0.5 s (Tempo 5 %) |
| `ahsoka_c3` | Lähmender Blick | 3 | 2 | `ahsoka_c2` | Die Lähmung hält 0,2 s länger (0,7 s); Rückstoß +0,1 m (0,8 m); Angriffsgeschwindigkeit +5 %. | Lähmung 0.2 s (Tempo 5 %); Rückstoß 0.1 m; Angriffsgeschwindigkeit +5 % |
| `ahsoka_c4` | Machtstoß | 4 | 3 | `ahsoka_c3` | Neue Attacke: Jeder 4. Angriff entfesselt einen Machtstoß am Ziel – alle Gegner im Umkreis von 2,6 m nehmen 40 % Schaden und werden 0,45 s gelähmt. | Schockwelle: jeder 4. Angriff; Schockwellen-Radius 2.6 m; Schockwellen-Schaden +40 %; Schockwellen-Lähmung 0.45 s |
| `ahsoka_c5` | Machtkern | 5 | 2 | `ahsoka_c4` | Meisterfähigkeit: Der Machtstoß trifft im Umkreis von 3,2 m für 55 % Schaden und lähmt 0,65 s. Jedi-Synergien +10 %. | Schockwellen-Radius 0.6 m; Schockwellen-Schaden +15 %; Schockwellen-Lähmung 0.2 s; Synergiebonus +10 % |
| `ahsoka_c6` | Machtkette | 4 | 3 | `ahsoka_c3` | Abschlussfähigkeit (Abzweig): Jeder 3. Nahkampfangriff lähmt 0,3 s länger (1,0 s); Rückstoß +0,2 m (1,0 m). | Lähmung: jeder 3. Angriff; Lähmung 0.3 s (Tempo 5 %); Rückstoß 0.2 m |
| `ahsoka_c7` | Zermalmen | 5 | 2 | `ahsoka_c6` | Meisterfähigkeit (Abzweig): Lähmung +0,1 s (1,1 s); Rückstoß +0,2 m (1,2 m). Jedi-Synergien +15 %. | Lähmung 0.1 s (Tempo 5 %); Rückstoß 0.2 m; Synergiebonus +15 % |
| `ahsoka_c8` | Willensbruch | 3 | 2 | `ahsoka_c2` | Jeder 3. Nahkampfangriff lähmt das Ziel 1,0 s; Angriffsgeschwindigkeit +5 %. | Lähmung: jeder 3. Angriff; Lähmung 0.5 s (Tempo 5 %); Angriffsgeschwindigkeit +5 % |
| `ahsoka_c9` | Machtknoten | 4 | 3 | `ahsoka_c8` | Abschlussfähigkeit (Abzweig): Die Lähmung hält 0,1 s länger (1,1 s); der Rückstoß reicht 0,3 m weiter (1,0 m). | Lähmung 0.1 s (Tempo 5 %); Rückstoß 0.3 m |
| `ahsoka_c10` | Machtband | 5 | 2 | `ahsoka_c9` | Meisterfähigkeit (Abzweig): Rückstoß +0,2 m (1,2 m); Feuertempo +5 %. Jedi-Synergien +20 %. | Rückstoß 0.2 m; Angriffsgeschwindigkeit +5 %; Synergiebonus +20 % |


### Anakin Skywalker – „Zorn eines Auserwählten“ (Akzent `#4f8cff`)

#### Zweig „Klingengewalt“ (`klingengewalt`, Farbe `#4f8cff`)

Schwere Hiebe gegen Panzer und Bosse – als Zornhieb-Finisher oder als Kriegshammer-Schläger.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung | Modifikatoren |
|---|---|---|---|---|---|---|
| `anakin_a1` | Kraftprobe | 1 | 1 | — | Anakin schlägt auf die Schwachstellen schwerer Maschinen: +15 % Schaden gegen gepanzerte Gegner (AT-ST und AT-AT). | Schaden gegen gepanzerte Gegner +15 % |
| `anakin_a2` | Panzerbrecher | 2 | 1 | `anakin_a1` | Die Klinge umgeht 20 Prozentpunkte mehr Panzerung (Rüstungsdurchdringung 60 % → 80 %). | Rüstungsdurchdringung +20 Prozentpunkte |
| `anakin_a3` | Zornhieb | 3 | 2 | `anakin_a2` | Jeder 3. Angriff ist ein Zornhieb mit +50 % Schaden (Nahkampf und Wurf). | Spezialangriff: jeder 3. Angriff; Spezialangriff-Schaden +50 % |
| `anakin_a4` | Vernichtender Hieb | 4 | 3 | `anakin_a3` | Abschlussfähigkeit: Zornhieb insgesamt +75 % Schaden; gegen Bosse +20 %; alle Angriffe +8 % Schaden. | Spezialangriff-Schaden +25 %; Schaden gegen Bosse +20 %; Schaden +8 % |
| `anakin_a5` | Henkershieb | 5 | 2 | `anakin_a4` | Meisterfähigkeit: Gegen Gegner unter 35 % Leben richtet Anakin 22 % mehr Schaden an; gegen Bosse zusätzlich +12 %. | Finisher: +22 % gegen Gegner unter 35 % Leben; Schaden gegen Bosse +12 % |
| `anakin_a6` | Titanenbrecher | 4 | 3 | `anakin_a3` | Abschlussfähigkeit (Abzweig): Gegen Bosse +35 % Schaden; die Klinge umgeht 15 Prozentpunkte mehr Panzerung. | Schaden gegen Bosse +35 %; Rüstungsdurchdringung +15 Prozentpunkte |
| `anakin_a7` | Kriegshammer | 5 | 2 | `anakin_a6` | Meisterfähigkeit (Abzweig): Jeder 2. Angriff ist ein Kriegshammer: Zornhieb insgesamt +75 % Schaden und +15 % gegen Bosse (Nahkampf und Wurf). | Spezialangriff: jeder 2. Angriff; Spezialangriff-Schaden +25 %; Schaden gegen Bosse +15 % |
| `anakin_a8` | Schwere Klinge | 3 | 2 | `anakin_a2` | Anakins Hiebe werden schwerer: Schaden +12 %; gegen gepanzerte Gegner insgesamt +25 %. | Schaden +12 %; Schaden gegen gepanzerte Gegner +10 % |
| `anakin_a9` | Bollwerkbrecher | 4 | 3 | `anakin_a8` | Abschlussfähigkeit (Abzweig): Rüstungsdurchdringung +10 Prozentpunkte; gegen gepanzerte Gegner insgesamt +35 % und gegen Bosse +15 %. | Rüstungsdurchdringung +10 Prozentpunkte; Schaden gegen gepanzerte Gegner +10 %; Schaden gegen Bosse +15 % |
| `anakin_a10` | Auserwählter | 5 | 2 | `anakin_a9` | Meisterfähigkeit (Abzweig): Schaden +10 %; gegen Bosse insgesamt +45 %. | Schaden +10 %; Schaden gegen Bosse +30 % |

#### Zweig „Zornrausch“ (`zornrausch`, Farbe `#ff5a3c`)

Steigende Wut und Rausch – als tobender Sturmangriff oder als Wutsturm mit Zornschlag.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung | Modifikatoren |
|---|---|---|---|---|---|---|
| `anakin_b1` | Wachsende Wut | 1 | 1 | — | Mit jedem Angriff steigt Anakins Schaden um 4 %, bis zu 4 Stapel (+16 %). Die Wut verfällt 3,5 s nach dem letzten Angriff. | Wut je Stapel +4 %; Max. Wutstapel 4 (bis +16 %) |
| `anakin_b2` | Kurze Zündschnur | 2 | 1 | `anakin_b1` | Schnellere Schläge: Angriffsgeschwindigkeit +7 % und +2 maximale Wutstapel (bis 6 Stapel = +24 %). | Max. Wutstapel 2 (bis +8 %); Angriffsgeschwindigkeit +7 % |
| `anakin_b3` | Jähzorn | 3 | 2 | `anakin_b2` | Anakins Wut hält länger an: Sie verfällt 1,5 s später; alle Angriffe richten 6 % mehr Schaden an. | Wut verfällt 1.5 s später; Schaden +6 % |
| `anakin_b4` | Tobender Sturmangriff | 4 | 3 | `anakin_b3` | Abschlussfähigkeit: +8 % Angriffsgeschwindigkeit, +2 Wutstapel (bis 8 = +32 %) und +8 % Schaden. | Max. Wutstapel 2 (bis +8 %); Angriffsgeschwindigkeit +8 %; Schaden +8 % |
| `anakin_b5` | Kriegsrausch | 5 | 2 | `anakin_b4` | Meisterfähigkeit: Jeder Abschuss versetzt Anakin 4 s lang in Rausch: +3 % Schaden je Stapel, bis zu 5 Stapel (+15 %). | Rausch je Stapel +3 %; Rausch: max. 5 Stapel (bis +15 %) |
| `anakin_b6` | Wutsturm | 4 | 3 | `anakin_b3` | Abschlussfähigkeit (Abzweig): Jeder Angriff baut 2 Wutstapel auf; +2 maximale Wutstapel (bis 8 Stapel = +32 %). | Wut: 2 Stapel je Angriff; Max. Wutstapel 2 (bis +8 %) |
| `anakin_b7` | Zornschlag | 5 | 2 | `anakin_b6` | Meisterfähigkeit (Abzweig): Jeder 4. Angriff ist ein Zornschlag mit +55 % Schaden (Nahkampf und Wurf). | Spezialangriff: jeder 4. Angriff; Spezialangriff-Schaden +55 % |
| `anakin_b8` | Lodernde Wut | 3 | 2 | `anakin_b2` | Die Wut lodert schneller auf: Jeder Angriff baut 1 zusätzlichen Wutstapel auf (2 statt 1) und +1 maximaler Stapel (bis 7); Angriffsgeschwindigkeit +4 %. | Wut: 2 Stapel je Angriff; Max. Wutstapel 1 (bis +4 %); Angriffsgeschwindigkeit +4 % |
| `anakin_b9` | Zornklinge | 4 | 3 | `anakin_b8` | Abschlussfähigkeit (Abzweig): Jeder 3. Angriff ist ein Zornhieb mit +50 % Schaden; +1 Wutstapel (bis 8). | Spezialangriff: jeder 3. Angriff; Spezialangriff-Schaden +50 %; Max. Wutstapel 1 (bis +4 %) |
| `anakin_b10` | Rasender Zorn | 5 | 2 | `anakin_b9` | Meisterfähigkeit (Abzweig): Feuertempo +10 %; alle Angriffe +10 % Schaden. | Angriffsgeschwindigkeit +10 %; Schaden +10 % |

#### Zweig „Machtbruch“ (`machtbruch`, Farbe `#b07cff`)

Neuer Angriff Lichtschwertwurf mit Druckwellen – oder der Machtgriff, der im Nahkampf lähmt und zurückwirft.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung | Modifikatoren |
|---|---|---|---|---|---|---|
| `anakin_c1` | Klingenwurf | 1 | 1 | — | Neuer Angriff: Anakin wirft sein Lichtschwert auf Gegner außerhalb der Klingenreichweite (Reichweite 175, Flächenschaden 48). | Lichtschwertwurf freigeschaltet |
| `anakin_c2` | Machtwurf | 2 | 1 | `anakin_c1` | Der Lichtschwertwurf hat +15 % Radius; alle Angriffe richten 5 % mehr Schaden an. | Wurfradius +15 %; Schaden +5 % |
| `anakin_c3` | Greifender Ring | 3 | 2 | `anakin_c2` | Der Einschlag des Wurfs bremst alle Gegner im Radius 1,5 s um 22 %. | Wurf-Bremse 22 %; Wurf-Bremse 1.5 s |
| `anakin_c4` | Zorn-Druckwelle | 4 | 3 | `anakin_c3` | Abschlussfähigkeit: Der Wurf entfacht eine Druckwelle: +18 % Radius; alle Getroffenen werden 0,55 s gelähmt und 0,75 m zurückgestoßen; Schaden +7 %. Machtstoß: +15 % Schaden. | Wurfradius +18 %; Wurf-Lähmung 0.55 s; Wurf-Rückstoß 0.75 m; Schaden +7 %; Fähigkeitenschaden +15 % |
| `anakin_c5` | Machtbeben | 5 | 2 | `anakin_c4` | Meisterfähigkeit: Jeder 4. Angriff entfacht ein Machtbeben am Ziel – alle Gegner im Umkreis von 2,8 m nehmen 45 % Schaden und werden 0,3 s gelähmt. Machtstoß: +15 % Radius, +10 % Schaden. | Schockwelle: jeder 4. Angriff; Schockwellen-Radius 2.8 m; Schockwellen-Schaden +45 %; Schockwellen-Lähmung 0.3 s; Fähigkeitsradius +15 %; Fähigkeitenschaden +10 % |
| `anakin_c6` | Schwerkraftstoß | 4 | 3 | `anakin_c3` | Abschlussfähigkeit (Abzweig): Der Wurf zieht Gegner zusammen: Radius +10 %; alle Getroffenen werden 0,25 s gelähmt und 0,35 m zurückgestoßen; die Bremse wirkt 10 Prozentpunkte stärker (32 %). Machtstoß: −15 % Abklingzeit. | Wurfradius +10 %; Wurf-Rückstoß 0.35 m; Wurf-Lähmung 0.25 s; Wurf-Bremse 10 %; Abklingzeit −15 % |
| `anakin_c7` | Machtgriff | 5 | 2 | `anakin_c6` | Meisterfähigkeit (Abzweig): Rückstoß +0,25 m (0,6 m), Lähmung +0,3 s (0,55 s) und Radius +8 %. Jedi-Synergien +15 %. | Wurf-Rückstoß 0.25 m; Wurf-Lähmung 0.3 s; Wurfradius +8 %; Synergiebonus +15 % |
| `anakin_c8` | Fokussierter Wurf | 3 | 2 | `anakin_c2` | Anakin wirft weiter und gezielter: Reichweite +12 %; Wurfradius +10 %. | Reichweite +12 %; Wurfradius +10 % |
| `anakin_c9` | Machtsturm | 4 | 3 | `anakin_c8` | Abschlussfähigkeit (Abzweig): Wurfradius +20 %; alle Getroffenen werden 1 s um 20 % gebremst. | Wurfradius +20 %; Wurf-Bremse 20 %; Wurf-Bremse 1 s |
| `anakin_c10` | Meister des Wurfs | 5 | 2 | `anakin_c9` | Meisterfähigkeit (Abzweig): Gegen gebremste Gegner +30 % Schaden; alle Angriffe +8 % Schaden. Jedi-Synergien +20 %. | Jagd: +30 % gegen gebremste Gegner; Schaden +8 %; Synergiebonus +20 % |


### Clone Trooper 501st – „Elite der Republik“ (Akzent `#3b8cff`)

#### Zweig „Jägerblick“ (`jaegerblick`, Farbe `#4fa3ff`)

Weitreichende, panzerbrechende Schüsse – als Herzschuss-Finisher oder als Durchschlag-Scharfschütze.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung | Modifikatoren |
|---|---|---|---|---|---|---|
| `ct501_a1` | Weites Auge | 1 | 1 | — | Ruhiger Schütze mit Weitblick: Reichweite +12 %, Feuertempo +5 %. | Reichweite +12 %; Angriffsgeschwindigkeit +5 % |
| `ct501_a2` | Panzerbrecher-Munition | 2 | 1 | `ct501_a1` | Die Schüsse umgehen 20 Prozentpunkte der Panzerung. | Rüstungsdurchdringung +20 Prozentpunkte |
| `ct501_a3` | Schwerer Beschuss | 3 | 2 | `ct501_a2` | Schaden +8 %; gegen schwere Gegner (AT-ST und AT-AT) zusätzlich +22 %. | Schaden gegen gepanzerte Gegner +22 %; Schaden +8 % |
| `ct501_a4` | Herzschuss | 4 | 3 | `ct501_a3` | Abschlussfähigkeit: Jeder 3. Schuss ist ein Herzschuss mit +75 % Schaden und durchschlägt 1 weiteren Gegner in der Nähe (45 % Schaden). | Spezialangriff: jeder 3. Angriff; Spezialangriff-Schaden +75 %; Durchschlag: 1 weiterer Gegner; Durchschlagschaden +45 % |
| `ct501_a5` | Tödlicher Winkel | 5 | 2 | `ct501_a4` | Meisterfähigkeit: Gegen Gegner unter 35 % Leben richtet der Jägerblick 25 % mehr Schaden an. | Finisher: +25 % gegen Gegner unter 35 % Leben |
| `ct501_a6` | Schwerlast-Munition | 4 | 3 | `ct501_a3` | Abschlussfähigkeit (Abzweig): +30 % Schaden gegen Bosse; gegen gepanzerte Gegner insgesamt +35 %. | Schaden gegen gepanzerte Gegner +13 %; Schaden gegen Bosse +30 % |
| `ct501_a7` | Kopfschuss | 5 | 2 | `ct501_a6` | Meisterfähigkeit (Abzweig): Gegen Gegner mit vollem Leben richtet der Schütze 35 % mehr Schaden an. | Eröffnung: +35 % gegen Gegner mit vollem Leben |
| `ct501_a8` | Zielfernrohr | 3 | 2 | `ct501_a2` | Präzises Zielen auf weite Distanz: Reichweite +8 %; Schaden +6 %. | Reichweite +8 %; Schaden +6 % |
| `ct501_a9` | Durchschlagschuss | 4 | 3 | `ct501_a8` | Abschlussfähigkeit (Abzweig): Schüsse durchschlagen 1 weiteren Gegner in der Nähe für 50 % Schaden; Reichweite +5 %. | Durchschlag: 1 weiterer Gegner; Durchschlagschaden +50 %; Reichweite +5 % |
| `ct501_a10` | Scharfschütze | 5 | 2 | `ct501_a9` | Meisterfähigkeit (Abzweig): Durchschlagschaden insgesamt +60 %; alle Schüsse +10 % Schaden. | Durchschlagschaden +10 %; Schaden +10 % |

#### Zweig „Sturmfeuer“ (`sturmfeuer`, Farbe `#ffb63c`)

Zusatzschüsse und Feuerstöße – als Dauerfeuer mit Schockmunition oder als Schrapnell-Schütze.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung | Modifikatoren |
|---|---|---|---|---|---|---|
| `ct501_b1` | Schneller Finger | 1 | 1 | — | Ruhiger Finger am Abzug: Feuertempo +10 %. | Angriffsgeschwindigkeit +10 % |
| `ct501_b2` | Doppelschütze | 2 | 1 | `ct501_b1` | Serienfeuer: Jede Salve feuert 1 zusätzlichen Blasterschuss (statt 1 nun 2 Schüsse). | +1 Schuss je Salve |
| `ct501_b3` | Feuerwand | 3 | 2 | `ct501_b2` | Jeder 3. Schuss ist ein Feuerstoß mit +55 % Schaden; Reichweite +6 %. | Spezialangriff: jeder 3. Angriff; Spezialangriff-Schaden +55 %; Reichweite +6 % |
| `ct501_b4` | Dauerfeuer | 4 | 3 | `ct501_b3` | Abschlussfähigkeit: Feuertempo +10 %, jede Salve feuert 1 weiteren Schuss (insgesamt +2) und alle Schüsse richten 6 % mehr Schaden an. | Angriffsgeschwindigkeit +10 %; +1 Schuss je Salve; Schaden +6 % |
| `ct501_b5` | Schockmunition | 5 | 2 | `ct501_b4` | Meisterfähigkeit: Jeder 4. Schuss betäubt das Ziel 0,35 s (Tempo 5 %); Reichweite +4 %. Präzisionssalve: +15 % Schaden. | Lähmung: jeder 4. Angriff; Lähmung 0.35 s (Tempo 5 %); Reichweite +4 %; Fähigkeitenschaden +15 % |
| `ct501_b6` | Dauerbeschuss | 4 | 3 | `ct501_b3` | Abschlussfähigkeit (Abzweig): Jeder 2. Schuss ist ein Feuerstoß (+55 % Schaden); Feuertempo +5 % und Schaden +8 %. | Spezialangriff: jeder 2. Angriff; Angriffsgeschwindigkeit +5 %; Schaden +8 % |
| `ct501_b7` | Kugelhagel | 5 | 2 | `ct501_b6` | Meisterfähigkeit (Abzweig): Der Feuerstoß richtet insgesamt +80 % Schaden an; jede Salve feuert 1 weiteren Schuss (mit Doppelschütze insgesamt +2). Präzisionssalve: +1 Schuss. | Spezialangriff-Schaden +25 %; +1 Schuss je Salve; Fähigkeit: +1 Trefferwelle |
| `ct501_b8` | Veteranen-Trupp | 3 | 2 | `ct501_b2` | Erfahrene Schützen: Jede Salve feuert 1 weiteren Schuss (mit Doppelschütze 3 Schüsse); Reichweite +6 %. | +1 Schuss je Salve; Reichweite +6 % |
| `ct501_b9` | Schrapnellschuss | 4 | 3 | `ct501_b8` | Neue Attacke: Jeder 4. Schuss entfacht am Ziel eine Schrapnellwolke – alle Gegner im Umkreis von 2,4 m nehmen 50 % Schaden. | Schockwelle: jeder 4. Angriff; Schockwellen-Radius 2.4 m; Schockwellen-Schaden +50 % |
| `ct501_b10` | Elite der Republik | 5 | 2 | `ct501_b9` | Meisterfähigkeit (Abzweig): Die Schrapnellwolke trifft im Umkreis von 3 m für 60 % Schaden; Feuertempo +8 %. Präzisionssalve: +15 % Schaden, −15 % Abklingzeit. | Schockwellen-Radius 0.6 m; Schockwellen-Schaden +10 %; Angriffsgeschwindigkeit +8 %; Fähigkeitenschaden +15 %; Abklingzeit −15 % |

#### Zweig „Kommando-Netz“ (`kommando_netz`, Farbe `#4fe3c1`)

Markierungen und Auren für das Team – oder ein einsamer Jäger, der gebremste und frische Beute hetzt.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung | Modifikatoren |
|---|---|---|---|---|---|---|
| `ct501_c1` | Zielaufschaltung | 1 | 1 | — | Jeder Treffer schaltet das Ziel 2,5 s auf: Markierte Gegner nehmen 10 % mehr Schaden von allen Türmen. | Markierung: +10 % Schaden für alle Türme; Markierung hält 2.5 s |
| `ct501_c2` | Schwächungssalve | 2 | 1 | `ct501_c1` | Markierte Gegner nehmen 6 Prozentpunkte mehr Schaden (insgesamt 16 %) und werden 1,5 s um 22 % gebremst. | Markierung: +6 % Schaden für alle Türme; Markierte Gegner 22 % langsamer; Markierungs-Bremse 1.5 s |
| `ct501_c3` | Funkdisziplin | 3 | 2 | `ct501_c2` | Kommando-Netz: Verbündete Türme im Umkreis von 6 m erhalten +8 % Feuertempo (der stärkste Wert zählt, Auren stapeln sich nicht); die Aufschaltung hält 1 s länger. | Aura-Radius 6 m; Aura: verbündete Türme +8 % Feuertempo; Markierung hält 1 s |
| `ct501_c4` | Einsatzleitung | 4 | 3 | `ct501_c3` | Abschlussfähigkeit: Verbündete Türme im Umkreis von 7 m erhalten +10 % Schaden und +6 % Reichweite; die Aufschaltung gibt +8 Prozentpunkte Schaden (insgesamt 24 %) und hält 1,5 s länger. | Aura-Radius 1 m; Aura: verbündete Türme +10 % Schaden; Aura: verbündete Türme +6 % Reichweite; Markierung: +8 % Schaden für alle Türme; Markierung hält 1.5 s |
| `ct501_c5` | Kettenfunk | 5 | 2 | `ct501_c4` | Meisterfähigkeit: Stirbt ein aufgeschalteter Gegner, werden alle Gegner im Umkreis von 3 m für 3 s aufgeschaltet; die Aufschaltung hält 0,5 s länger. Klontruppen-Synergien +10 %. | Kettenfunk Radius 3 m; Kettenfunk 3 s; Markierung hält 0.5 s; Synergiebonus +10 % |
| `ct501_c6` | Offizier | 4 | 3 | `ct501_c3` | Abschlussfähigkeit (Abzweig): Offizier im Feld: Verbündete Türme im Umkreis von 7 m erhalten +8 % Schaden und +8 % Reichweite. | Aura-Radius 1 m; Aura: verbündete Türme +8 % Schaden; Aura: verbündete Türme +8 % Reichweite |
| `ct501_c7` | Kommandant | 5 | 2 | `ct501_c6` | Meisterfähigkeit (Abzweig): Verbündete Türme im Umkreis von 8 m erhalten +12 % Schaden; der Kommandant selbst +8 % Schaden. Klontruppen-Synergien +20 %. | Aura-Radius 1 m; Aura: verbündete Türme +4 % Schaden; Schaden +8 %; Synergiebonus +20 % |
| `ct501_c8` | Schwächenjäger | 3 | 2 | `ct501_c2` | Gegen gebremste Gegner +20 % Schaden; die Bremse der Schwächungssalve wirkt 10 Prozentpunkte stärker (32 %) und 0,5 s länger. | Jagd: +20 % gegen gebremste Gegner; Markierte Gegner 10 % langsamer; Markierungs-Bremse 0.5 s |
| `ct501_c9` | Beutegier | 4 | 3 | `ct501_c8` | Abschlussfähigkeit (Abzweig): Gegen gebremste Gegner insgesamt +30 % Schaden; die Markierung gibt insgesamt +22 % Schaden für alle Türme. | Jagd: +10 % gegen gebremste Gegner; Markierung: +6 % Schaden für alle Türme |
| `ct501_c10` | Kopfgeldjäger | 5 | 2 | `ct501_c9` | Meisterfähigkeit (Abzweig): Gegen Gegner mit vollem Leben +35 % Schaden; alle Schüsse +8 % Schaden. Klontruppen-Synergien +15 %. | Eröffnung: +35 % gegen Gegner mit vollem Leben; Schaden +8 %; Synergiebonus +15 % |


### Clone Trooper 212th – „Donner der 212th“ (Akzent `#ff9a2e`)

#### Zweig „Sprenggeschütz“ (`sprenggeschuetz`, Farbe `#ff9a2e`)

Wuchtige Schüsse mit Flächenwirkung – als Sprengladung, Bunkerknacker oder Flächenladung.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung | Modifikatoren |
|---|---|---|---|---|---|---|
| `ct212_a1` | Panzersprenger | 1 | 1 | — | Die schweren Geschosse umgehen 20 Prozentpunkte der Panzerung. | Rüstungsdurchdringung +20 Prozentpunkte |
| `ct212_a2` | Gebündelte Ladung | 2 | 1 | `ct212_a1` | Gegen gepanzerte Gegner (AT-ST und AT-AT) richten die Geschosse 20 % mehr Schaden an. | Schaden gegen gepanzerte Gegner +20 % |
| `ct212_a3` | Durchschlag | 3 | 2 | `ct212_a2` | Schüsse durchschlagen 1 weiteren Gegner in der Nähe für 35 % Schaden; Reichweite +6 %. | Durchschlag: 1 weiterer Gegner; Durchschlagschaden +35 %; Reichweite +6 % |
| `ct212_a4` | Schwerer Einschlag | 4 | 3 | `ct212_a3` | Abschlussfähigkeit: Jeder 3. Schuss ist ein schwerer Einschlag mit +65 % Schaden und trifft alle Gegner im Umkreis von 1,5 m um das Ziel für 45 % Schaden. | Spezialangriff: jeder 3. Angriff; Spezialangriff-Schaden +65 %; Schwerer Angriff Radius 1.5 m; Schwerer Angriff Flächenschaden +45 % |
| `ct212_a5` | Sprengladung | 5 | 2 | `ct212_a4` | Meisterfähigkeit: Der schwere Einschlag trifft im Umkreis von 1,9 m für insgesamt 60 % Schaden; gegen gepanzerte Gegner +15 %. | Schwerer Angriff Radius 0.4 m; Schwerer Angriff Flächenschaden +15 %; Schaden gegen gepanzerte Gegner +15 % |
| `ct212_a6` | Bunkerknacker | 4 | 3 | `ct212_a3` | Abschlussfähigkeit (Abzweig): Gegen Bosse +30 % Schaden; Rüstungsdurchdringung +10 Prozentpunkte. | Schaden gegen Bosse +30 %; Rüstungsdurchdringung +10 Prozentpunkte |
| `ct212_a7` | Zerschmetterer | 5 | 2 | `ct212_a6` | Meisterfähigkeit (Abzweig): Gegen Bosse insgesamt +45 % Schaden; alle Schüsse +8 % Schaden. | Schaden gegen Bosse +15 %; Schaden +8 % |
| `ct212_a8` | Querschläger | 3 | 2 | `ct212_a2` | Schwere Splittergeschosse: Schüsse durchschlagen 1 weiteren Gegner für 25 % Schaden; alle Schüsse +5 % Schaden. | Durchschlag: 1 weiterer Gegner; Durchschlagschaden +25 %; Schaden +5 % |
| `ct212_a9` | Flächenladung | 4 | 3 | `ct212_a8` | Neue Attacke: Jeder 4. Schuss ist eine Flächenladung – alle Gegner im Umkreis von 2,3 m um das Ziel nehmen 45 % Schaden. | Schockwelle: jeder 4. Angriff; Schockwellen-Radius 2.3 m; Schockwellen-Schaden +45 % |
| `ct212_a10` | Detonation | 5 | 2 | `ct212_a9` | Meisterfähigkeit (Abzweig): Die Flächenladung trifft im Umkreis von 2,8 m für 55 % Schaden und betäubt 0,35 s. | Schockwellen-Radius 0.5 m; Schockwellen-Schaden +10 %; Schockwellen-Lähmung 0.35 s |

#### Zweig „Ionensturm“ (`ionensturm`, Farbe `#38c8ff`)

Starke Ionentreffer – mit Ionenentladung und Kettenblitz, Fokusschuss zum Gewitter oder Ionen-Nova.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung | Modifikatoren |
|---|---|---|---|---|---|---|
| `ct212_b1` | Aufgeladener Schuss | 1 | 1 | — | Ionenbonus +12 %; die Verlangsamung bremst Gegner 4 Prozentpunkte stärker. | Ionenbonus +12 %; Verlangsamung 4 Prozentpunkte stärker |
| `ct212_b2` | Haltefeld | 2 | 1 | `ct212_b1` | Die Verlangsamung hält 0,5 s länger; Ionenbonus +10 %. | Verlangsamung hält 0.5 s länger; Ionenbonus +10 % |
| `ct212_b3` | Resonanzspule | 3 | 2 | `ct212_b2` | Schaden +6 %; gegen widerstandsfähige Gegner (AT-ST und AT-AT) +20 %; Ionenbonus +8 %. | Schaden gegen gepanzerte Gegner +20 %; Ionenbonus +8 %; Schaden +6 % |
| `ct212_b4` | Ionenentladung | 4 | 3 | `ct212_b3` | Abschlussfähigkeit: Jeder Ionentreffer entlädt sich: Alle Gegner im Umkreis von 1,8 m um das Ziel erhalten 30 % Schaden und werden 2 s um 32 % gebremst. Ionen-EMP: +15 % Radius. | Ionenentladung Radius 1.8 m; Ionenentladung +30 % Schaden; Ionenentladung bremst 32 %; Ionenentladung Bremse 2 s; Fähigkeitsradius +15 % |
| `ct212_b5` | Kettenblitz | 5 | 2 | `ct212_b4` | Meisterfähigkeit: Jeder Ionentreffer springt auf 1 weiteren Gegner im Umkreis von 2,5 m über (außerhalb der Entladung): 25 % Schaden und 1 s um 20 % gebremst. Ionen-EMP: +15 % Schaden. | Kettenblitz Radius 2.5 m; Kettenblitz: 1 weiterer Gegner; Kettenblitz +25 % Schaden; Kettenblitz bremst 20 %; Kettenblitz Bremse 1 s; Fähigkeitenschaden +15 % |
| `ct212_b6` | Ionenwerfer | 4 | 3 | `ct212_b3` | Abschlussfähigkeit (Abzweig): Der Ionenwerfer bündelt seine Ladung: Ionenbonus +20 %; gegen Bosse +25 % Schaden. | Ionenbonus +20 %; Schaden gegen Bosse +25 % |
| `ct212_b7` | Gewitterkern | 5 | 2 | `ct212_b6` | Meisterfähigkeit (Abzweig): Jeder 3. Ionenschuss entlädt ein Gewitter und betäubt das Ziel 0,5 s (Tempo 5 %); Feuertempo +8 %. Ionen-EMP: −15 % Abklingzeit. | Lähmung: jeder 3. Angriff; Lähmung 0.5 s (Tempo 5 %); Angriffsgeschwindigkeit +8 %; Abklingzeit −15 % |
| `ct212_b8` | Ladungsspeicher | 3 | 2 | `ct212_b2` | Mehr Ladung im Kern: Ionenbonus +10 %; die Verlangsamung bremst 6 Prozentpunkte stärker. | Ionenbonus +10 %; Verlangsamung 6 Prozentpunkte stärker |
| `ct212_b9` | Ionen-Nova | 4 | 3 | `ct212_b8` | Neue Attacke: Jeder 4. Schuss löst eine Ionen-Nova aus – alle Gegner im Umkreis von 2,2 m um das Ziel nehmen 45 % Schaden und werden 0,3 s betäubt. | Schockwelle: jeder 4. Angriff; Schockwellen-Radius 2.2 m; Schockwellen-Schaden +45 %; Schockwellen-Lähmung 0.3 s |
| `ct212_b10` | Gewitterfront | 5 | 2 | `ct212_b9` | Meisterfähigkeit (Abzweig): Die Ionen-Nova trifft im Umkreis von 2,8 m für 60 % Schaden; die Verlangsamung wirkt 10 Prozentpunkte stärker und hält 0,5 s länger. Ionen-EMP: +15 % Schaden, +10 % Radius. | Schockwellen-Radius 0.6 m; Schockwellen-Schaden +15 %; Verlangsamung 10 Prozentpunkte stärker; Verlangsamung hält 0.5 s länger; Fähigkeitenschaden +15 %; Fähigkeitsradius +10 % |

#### Zweig „Reaktor-Werkstatt“ (`reaktor_werkstatt`, Farbe `#ffd25a`)

Kühlung und Auren für die ganze Linie – oder ein Salvenwerfer, der immer mehr Schüsse wirft.

| ID | Name | Stufe | Kosten | Voraussetzung | Beschreibung | Modifikatoren |
|---|---|---|---|---|---|---|
| `ct212_c1` | Kühlmantel | 1 | 1 | — | Der Kühlmantel hält den Werfer kühl: Feuertempo +9 %. | Angriffsgeschwindigkeit +9 % |
| `ct212_c2` | Langrohr | 2 | 1 | `ct212_c1` | Reichweite +11 %, Feuertempo +6 %. | Reichweite +11 %; Angriffsgeschwindigkeit +6 % |
| `ct212_c3` | Wartungstrupp | 3 | 2 | `ct212_c2` | Verbündete Türme im Umkreis von 6 m erhalten +8 % Reichweite und +6 % Feuertempo (der stärkste Wert zählt); eigenes Feuertempo +5 %. | Aura-Radius 6 m; Aura: verbündete Türme +8 % Reichweite; Aura: verbündete Türme +6 % Feuertempo; Angriffsgeschwindigkeit +5 % |
| `ct212_c4` | Überlastung | 4 | 3 | `ct212_c3` | Abschlussfähigkeit: Verbündete Türme im Umkreis von 7 m erhalten +10 % Schaden; eigene Angriffe +6 % Schaden und 4 Prozentpunkte stärkere Verlangsamung. | Aura-Radius 1 m; Aura: verbündete Türme +10 % Schaden; Schaden +6 %; Verlangsamung 4 Prozentpunkte stärker |
| `ct212_c5` | Kühlender Kern | 5 | 2 | `ct212_c4` | Meisterfähigkeit: Reichweite +5 %, Schaden +5 % und Rüstungsdurchdringung +10 Prozentpunkte. Ionen-EMP: −10 % Abklingzeit; Klontruppen-Synergien +15 %. | Reichweite +5 %; Schaden +5 %; Rüstungsdurchdringung +10 Prozentpunkte; Abklingzeit −10 %; Synergiebonus +15 % |
| `ct212_c6` | Salvenwerfer | 4 | 3 | `ct212_c3` | Abschlussfähigkeit (Abzweig): Jede Salve feuert 1 weiteren Ionenschuss; Feuertempo +4 %. | +1 Schuss je Salve; Angriffsgeschwindigkeit +4 % |
| `ct212_c7` | Reaktorsturm | 5 | 2 | `ct212_c6` | Meisterfähigkeit (Abzweig): Jede Salve feuert 1 weiteren Schuss (insgesamt +2) und Reichweite +5 %. | +1 Schuss je Salve; Reichweite +5 % |
| `ct212_c8` | Schwerer Kern | 3 | 2 | `ct212_c2` | Der Reaktorkern liefert mehr Leistung: Schaden +8 %; die Verlangsamung bremst 6 Prozentpunkte stärker. | Schaden +8 %; Verlangsamung 6 Prozentpunkte stärker |
| `ct212_c9` | Überladung | 4 | 3 | `ct212_c8` | Abschlussfähigkeit (Abzweig): Jeder 3. Schuss ist eine Überladung mit +60 % Schaden; Ionenbonus +10 %. | Spezialangriff: jeder 3. Angriff; Spezialangriff-Schaden +60 %; Ionenbonus +10 % |
| `ct212_c10` | Schwerer Ionenblaster | 5 | 2 | `ct212_c9` | Meisterfähigkeit (Abzweig): Der Werfer wird zum schweren Ionenblaster: Schaden +10 %, Feuertempo +8 %. Klontruppen-Synergien +20 %. | Schaden +10 %; Angriffsgeschwindigkeit +8 %; Synergiebonus +20 % |


## 4. Modifikatoren, Obergrenzen und Balancing

Additive Schlüssel werden summiert und auf die Obergrenze gekappt; Intervall-Schlüssel
(`strike_interval`, `stun_interval`, `knock_interval`, `nova_interval`) nehmen den
kleinsten positiven Wert. Tooltips zeigen die gedeckelten Summen samt Obergrenze.
Die Schlüssel `ability_power_pct`, `ability_radius_pct`, `ability_cooldown_pct`,
`ability_shots` und `synergy_pct` sind in dieser Runde dazugekommen (§4.4).

### 4.1 Obergrenzen (`SkillTrees.CAPS`)

| Schlüssel | Obergrenze | Kurzname (Tooltip) |
|---|---|---|
| `ability_cooldown_pct` | 0,35 | Abklingzeit |
| `ability_power_pct` | 0,40 | Fähigkeitenschaden |
| `ability_radius_pct` | 0,30 | Fähigkeitsradius |
| `ability_shots` | 2 | Fähigkeits-Trefferwellen |
| `armor_pierce_add` | 1 | Rüstungsdurchdringung |
| `aura_damage_pct` | 0,12 | — |
| `aura_fire_rate_pct` | 0,08 | — |
| `aura_range_pct` | 0,08 | — |
| `cleave_frac` | 0,60 | Wirbelschaden |
| `cleave_slow_add` | 0,25 | Wirbel-Bremse |
| `cleave_targets` | 4 | — |
| `damage_pct` | 0,30 | Schaden |
| `execute_pct` | 0,25 | Finisher |
| `extra_shots` | 2 | Zusatzschüsse |
| `fire_rate_pct` | 0,20 | Angriffsgeschwindigkeit |
| `frenzy_max` | 5 | Rauschstapel |
| `frenzy_step_pct` | 0,03 | — |
| `ion_chain_frac` | 0,30 | Kettenblitzschaden |
| `ion_chain_radius` | 2,50 | — |
| `ion_chain_slow_add` | 0,25 | Kettenblitz-Bremse |
| `ion_chain_slow_duration` | 1,25 | — |
| `ion_chain_targets` | 1 | Kettenblitz-Ziele |
| `ion_pct` | 0,40 | Ionenbonus |
| `knock_distance` | 1,20 | — |
| `mark_bonus` | 0,25 | Markierungsbonus |
| `nova_frac` | 0,60 | Schockwellen-Schaden |
| `nova_radius` | 3,50 | Schockwellen-Radius |
| `nova_stun` | 0,80 | Schockwellen-Lähmung |
| `opening_pct` | 0,35 | Eröffnungsbonus |
| `pierce_frac` | 0,60 | Durchschlagschaden |
| `pierce_targets` | 1 | — |
| `ramp_max` | 9 | Wutstapel |
| `ramp_per_attack` | 2 | Wutstapel je Angriff |
| `ramp_step_pct` | 0,04 | — |
| `range_pct` | 0,20 | Reichweite |
| `slow_add` | 0,40 | Verlangsamung |
| `splash_knock` | 0,80 | — |
| `splash_pct` | 0,50 | Wurfradius |
| `splash_slow_add` | 0,60 | — |
| `splash_stun` | 0,60 | — |
| `strike_bonus_pct` | 0,80 | Spezialangriffsschaden |
| `stun_duration` | 1,10 | — |
| `synergy_pct` | 0,40 | Synergiebonus |
| `unlock_throw` | 1 | — |
| `vs_armored_pct` | 0,35 | Schaden gegen gepanzerte Gegner |
| `vs_boss_pct` | 0,45 | Schaden gegen Bosse |
| `vs_slowed_pct` | 0,30 | Jagd auf Gebremste |

### 4.2 Wichtige gekappte Werte (Beispiele)

- `fire_rate_pct` Cap 0,20: z. B. 212th Reaktor-Werkstatt (Pfad B roh +24 %) und Anakins Rasender Zorn (roh +21 %) wirken mit ×1,20.
- `splash_pct` Cap 0,50: Ahsokas Machtwurf-Pfad A (roh +60 %) wirkt mit ×1,50.
- `strike_bonus_pct` Cap 0,80, `damage_pct` Cap 0,30, `range_pct` Cap 0,20, `ion_pct` Cap 0,40, `vs_boss_pct` Cap 0,45, `mark_bonus` Cap 0,25, `knock_distance` Cap 1,2 m, `stun_duration` Cap 1,1 s, `nova_radius` Cap 3,5 m, `nova_frac` Cap 0,60, `nova_stun` Cap 0,8 s, `unlock_throw` Cap 1,0.
- Fähigkeiten: `ability_power_pct` Cap 0,40 (Macht ×1,40), `ability_radius_pct` Cap 0,30 (Radius ×1,30), `ability_cooldown_pct` Cap 0,35 (Abklingzeit ×0,65; zusätzlich in `Tower.get_ability_cooldown()` auf 45–100 % begrenzt), `ability_shots` Cap 2, `synergy_pct` Cap 0,40 (`Game._recompute_synergies()` begrenzt den Faktor auf 1,0–1,7).

### 4.3 Ausbau-Stufen außerhalb des Skill Trees (entfernt)

- `GameData.tower_stats(type, _level = 1)` liefert immer die Basisausführung (Stufe 1). `MAX_LEVEL`, `UPGRADE_*`, `tower_max_upgrades()`, `max_level_for()`, `upgrade_info()`, `blaster_shot_count()`, `Tower.upgrade()`, `Tower.get_upgrade_info()`, `Tower.set_skill_modifiers()` und die alten `upgrades`-Listen sind entfernt (vollständige Liste: `docs/UPGRADE_SYSTEM_CLEANUP.md` §2).
- HUD: kein Upgrade-Knopf, keine Upgrade-Aktion (`U` frei), Statistikzeile „★ Basisausführung · nur Skill Tree“ plus Fortschritt und Spezialisierung.
- **Modell-Ausführung aus dem Skill Tree:** `Tower.visual_tier()` = 1 Basis, 2 ab Capstone (Stufe 4), 3 ab Meister (Stufe 5); `_refresh_visual_tier()` baut `TowerVisual` neu (mit Upgrade-FX). `TowerVisual.play_fire(throw)` wirft, sobald der Skill den Wurf freigeschaltet hat.

### 4.4 Aktive Spezialfähigkeiten und Synergien

Die vier Fähigkeiten (`AbilityData.DEFS`) und vier Synergien (`SynergyData.DEFS`) aus
Phase 1 bleiben mit ihren Grundwerten erhalten. Skill-Knoten verstärken sie über die
Mods aus §4.1 – jede Mod wirkt genau einmal, die Abklingzeit sinkt höchstens auf 45 %.

| Einheit | Fähigkeit | Abklingzeit | Grundwerte | Wirkung der Skill-Mods |
|---|---|---|---|---|
| Ahsoka Tano | Doppelklingenwirbel | 16 s | Radius 4,4 m; 3 Trefferwellen (×0,8 / ×1,0 / ×1,2 des Turmschadens, 0,15 s Abstand); Rüstungsdurchdringung 0,60 | `ahsoka_b9` +1 Trefferwelle (`ability_shots`), `ahsoka_b10` Macht +20 %/Radius +15 %, `ahsoka_b7` Abklingzeit −15 % |
| Anakin Skywalker | Machtstoß | 17 s | Radius 5,0 m; Schaden ×1,7; Rüstungsdurchdringung 0,30; Verlangsamung 50 % für 2,0 s; unterbricht Reparatur/Ausweichen 3 s | `anakin_c4` Macht +15 %, `anakin_c5` Radius +15 %/Macht +10 %, `anakin_c6` Abklingzeit −15 % |
| Clone Trooper 501st | Präzisionssalve | 14 s | 5 gezielte Schüsse (Abstand 0,16 s); Schaden ×1,5; Rüstungsdurchdringung 0,40; Projektiltempo ×1,45 | `ct501_b7` +1 Schuss (`ability_shots`), `ct501_b5` Macht +15 %, `ct501_b10` Macht +15 %/Abklingzeit −15 % |
| Clone Trooper 212th | Ionen-EMP | 18 s | Radius 5,0 m; Ionenschaden ×2,0 (Ionenbonus mindestens 1,5 bzw. Turmwert); bremst Mechanik 40 % für 3,0 s; unterbricht 3 s; Schildträger-Schild −70, Boss-Schild −130 | `ct212_b4` Radius +15 %, `ct212_b5` Macht +15 %, `ct212_b7` Abklingzeit −15 %, `ct212_b10` Macht +15 %/Radius +10 %, `ct212_c5` Abklingzeit −10 % |

Zusätzlich skalieren die Turm-Mods der Einheit die Fähigkeit wie bisher: `damage_pct`,
`fire_rate_pct` (nur für den Grundangriff), `vs_armored_pct`, `vs_boss_pct`,
`execute_pct`, `opening_pct`, `splash_pct`, `ion_pct`, `armor_pierce_add`, `slow_add`
und `slow_duration_add` (Machtstoß-Slow und EMP-Bremse) fließen über `Tower.damage`,
`tower.get_mod()` und `Game._apply_damage()` ein.

| Synergie | Einheiten (Radius) | Grundwirkung | Wirkung von `synergy_pct` |
|---|---|---|---|
| Jedi-Kampfverbund | Ahsoka + Anakin (5,5 m) | +15 % Schaden, +8 % Feuerrate für beide | multipliziert den Synergieanteil in `_recompute_synergies()` |
| Klontruppen-Koordination | 501st + 212th (6,0 m) | Ionentreffer des 212th markieren Ziele (4 s): 501st-Schüsse +25 % auf markierte Ziele | Markierungsbonus ×(1 + `synergy_pct`) |
| Unterstützungsverbund | Ahsoka + 501st/212th (6,5 m) | Ahsoka markiert mit der Klinge (4 s): Klone +12 % Reichweite, +15 % auf markierte Ziele | Reichweite/Reichweiten-Synergie in `_recompute_synergies()`, Markierungsbonus in `_apply_damage()` |
| Kontrollierter Angriff | Anakin + 212th (6,0 m) | Von Ionen geschwächte Gegner: Anakin +30 % Schaden; Machtstoß schleudert stärker (+25 %) und bremst länger | alle Boni ×(1 + `synergy_pct`), z. B. `anakin_c7` +15 % |

`synergy_pct` steht auf `ahsoka_c5` (+10 %), `ahsoka_c7` (+10 %), `ahsoka_c10` (+10 %),
`anakin_c7` (+15 %), `anakin_c10` (+15 %), `ct501_c5` (+15 %), `ct501_c7` (+15 %),
`ct501_c10` (+15 %), `ct212_c5` (+15 %), `ct212_c10` (+20 %). Die Synergien selbst
(Bedingungen, Reichweite, Markierungen) sind unverändert; geprüft in
`tests/test_skill_tree_integration.gd` und `tests/test_synergies.gd`.

### 4.5 Weitere Mechanik-Regeln

- **Lichtschwertwurf:** Mod `unlock_throw` ≥ 0,5 (Ahsoka `ahsoka_b1`, Anakin `anakin_c1`) setzt `sabre_throw = true`, `weapon_kind = "sabre"`, Reichweite `throw_range` (Ahsoka 165, Anakin 175), Fläche `throw_splash` (42 / 48) – ohne Skill bleibt der Jedi reiner Nahkämpfer (`weapon_kind = "melee"`).
- **Schockwelle/Nova:** `Tower._begin_attack()` setzt `_atk_nova` (jeder `nova_interval`-te Angriff). `Game._on_tower_fired()` übergibt `"nova"` an das Projektil (`Projectile.is_nova()`). `Game._apply_nova(tower, source, center)` trifft `Combat.splash_targets` im Radius `nova_radius` mit `nova_frac × tower.damage` (Panzerung mit Rüstungsdurchdringung des Turms) und lähmt optional `nova_stun` Sekunden (Tempo 5 %); `source` (Primärziel) ist vom Zusatzschaden ausgenommen, die Lähmung trifft alle. Aufrufe: `_resolve_sabre_melee()` (Machtstoß/Machtbeben im Nahkampf), `_on_projectile_hit()` (Schrapnellschuss, Flächenladung, Ionen-Nova) und `_on_projectile_exploded()` (Machtbeben beim Wurf).
- **Wut/Rausch:** `ramp_step_pct`, `ramp_max`, `ramp_decay_add`, `ramp_per_attack` (Stapel je Angriff, Cap 2: Lodernde Wut `anakin_b8` = 2, Wutsturm `anakin_b6` = 2); Verfall `RAMP_DECAY_SECONDS = 3.5` + Bonus; Kriegsrausch (`frenzy_step_pct`, `frenzy_max`, `FRENZY_DECAY_SECONDS = 4.0`) über `add_kill_frenzy()`.
- **Finisher/Eröffnung/Jagd:** `EXECUTE_THRESHOLD = 0.35`; gelten für Hieb, Wirbel, direkten Schuss und Wurf-Einschlag, nicht für Durchschlagsnebenziele, Ionenentladung und Kettenblitz.
- **Weitere:** Markierung (`mark_bonus`, `mark_duration_add`, `mark_slow_add`, `mark_spread_radius` für Kettenfunk) auf Blastertreffern; Auren (`aura_radius`, `aura_damage_pct`, `aura_fire_rate_pct`, `aura_range_pct`); Ionenentladung/Kettenblitz; Wirbel (`cleave_*`); Durchschlag (`pierce_*`); Zusatzschüsse (`extra_shots`, Cap 2); `splash_*` für Wurfkontrolle.
- **XP-Regeln:** siehe §2; `Enemy.take_damage()` liefert den tatsächlichen LP-Verlust, `Game._apply_damage()` bucht `dealt × 0,10` XP, `Game._credit_kill()` die Abschluss-XP.

## 5. Skill-Tree-Oberfläche (Holo-Baum „Konstellation“)

- Schwebendes Holo-Fenster (1200 × 672 logisch) vor Weltraum-Hintergrund (`SpaceBackdrop`, `WindowFrame`), Kopf mit Porträt, Spezialisierung, XP-Leiste, Punkten und Schließen-Knopf. Öffnen über den HUD-Knopf „SKILL TREE · N“ (auch bei 0 Punkten), Schließen über das X oder `Esc`; die Schlacht pausiert währenddessen (`_paused_for_skill_tree`, `Engine.time_scale = 0`).
- Baumfläche `TreeCanvas` 1160 × 528 mit Start-Kern (`CANVAS_CENTER = (580, 264)`), Sektor-Schleiern je Zweig, konzentrischen Holo-Ringen mit rotierenden Skalenstrichen, Verbindungen vom Kern zu den Einstiegen und zwischen den Knoten (an beiden Gabelungen zwei). Pfeilspitzen und wandernde Funken zeigen den Weg; freigeschaltete Verbindungen leuchten in der Zweigfarbe.
- **Holo-Kristall-Knoten** (`HoloNodeButton`, 100 × 48, Button-Name `Node_<id>`): sechseckige Platte mit Zweigfarbe, Glyphen-Wasserzeichen, Name, Kosten-Sockel mit Zahl am rechten Rand, fünf Stufen-Pips (gefüllt bis zur Stufe), Goldstern bei freigeschalteten Knoten, wandernder Lichtschimmer; der nächste Knoten pulsiert, gesperrte Knoten werden gar nicht erst erzeugt. Lange Einzelwörter werden bei 10 px umbrochen.
- Zweig-Beschriftungen (`BranchPlate`, `BRANCH_LABEL_POS`) oben links (`b0`), oben rechts (`b1`) und unten links (`b2`) mit Glyph, Name, Fortschrittsbalken, Ticks und „x / 9 P.“.
- Detailkarte `(852, 216, 300, 404)` rechts unten: Legende („KONSTELLATION“, Freigeschalteter Knoten / Nächster Knoten / Verborgene Stufe, „NÄCHSTE KNOTEN“ je Zweig) bzw. beim Hover Datenblatt mit Name, Zweig, Status, Beschreibung, Kosten, Voraussetzung (erfüllt/fehlt), Aktuell/Nach Freischaltung, Obergrenzen-Hinweis und Klick-Hinweis. Alle Texte sprechen von **Knoten**.
- **Hover:** `hover_node(id)` setzt das Datenblatt für sichtbare Knoten (besessen oder nächster); Maus-Hover nutzt denselben Pfad. Für exklusiv blockierte Abzweige gibt es kein Datenblatt (Knoten ausgeblendet, §3.1 Nr. 7).
- **Automatische Tooltip-Dichte (neu):** Reicht die Standardgröße nicht in die Detailkarte (lange Meisterfähigkeiten mit Fähigkeits-Mods), verkleinert `_tick_tip_fit()` Schrift und Abstände in drei Stufen (`_apply_tip_style(level)`): Stufe 1 kompakt (Fließtext 11 px, Nebentext 10 px, „Aktuell: keine Wirkung“ entfällt), Stufe 2 dicht (10 px / 9 px, doppelte Statuszeile entfällt), Stufe 3 minimal (Klick-Hinweis und Aktuell-Zeile entfallen). Nachmessen über alle 120 Knoten in den Zuständen „freischaltbar“ und „zu wenig Punkte“: kein Überlauf (maximal 374 von 382 logischen Pixeln, Dichte 0–2). `get_tooltip_text()` liefert unabhängig davon immer den vollen Text.
- **Freischalten:** Klick auf einen freischaltbaren Knoten sendet `unlock_requested(id)` an `Game`; `Game._on_skill_unlock_requested()` prüft und bucht über `Tower.unlock_skill()`, aktualisiert Auren, Synergien, HUD und Panel und spielt Belohnungs-FX, `ui_confirm` sowie im Panel den Freischalt-Burst (`BurstFX`, Knoten-Skalierung, Statuszeile „Fähigkeit freigeschaltet: …“). Nicht freischaltbare Klicks (zu wenig Punkte, Voraussetzung fehlt) schütteln den Knoten und erklären die Ursache in der Statuszeile.
- **Zurücksetzen:** Knopf „Skills zurücksetzen (40 Credits)“ → Bestätigungszeile „Zurücksetzen (40 Credits)“ / „Abbrechen“ → `reset_requested` → `Game._on_skill_reset_requested()` bucht 40 Credits (bei zu wenig Credits Fehlermeldung), erstattet alle Punkte, setzt Stats/Modell zurück und aktualisiert das Panel. Ohne freigeschaltete Skills meldet die Statuszeile „nichts zurückzusetzen“.
- Helfer/API: `get_visible_node_ids()`, `is_visible_node()`, `get_next_node_ids(branch_index)`, `get_next_node_id()`, `get_node_button(id)`, `node_state(id)`, `hover_node(id)`, `get_tooltip_text()`, `get_branch_name_text()`, `get_branch_points_text()`, `get_points_label_text()`, `get_xp_label_text()`, `get_confirm_visible()`, `get_status_text()`, `set_status_text()`, Signale `unlock_requested`, `reset_requested`, `closed`.
- Layout in `SLOT_OFFSETS` (10 Slots je Zweig, relativ zum Kern): `b0`/`b1` obere Fächer (`x1` nah am Kern, `x3` Gabelung I, `x4/x5` oberer Hauptpfad, `x6/x7` Nebenpfad, `x8/x9/x10` Langpfad), `b2` unterer Fächer. Geometrie-Test `test_panel_constellation_layout_no_overlaps` prüft Canvas-Grenzen, 3 px Abstand zwischen Knoten, Abstand zu Kern, Detailkarte und Beschriftungen.

## 6. Visuelle Auswirkungen und Performance

- Skill-Ring am Sockel, Leuchtenergie am Modell, Zweigfarbe (bei Capstones kräftiger) und Modell-Ausführung 1–3 über `TowerVisual`; Freischalten/Zurücksetzen spielt `play_upgrade()` und den Sockelring-Impuls.
- `modifiers_for()`/`merge_mods()` laufen nur bei Änderungen, nie pro Frame; das Panel ruft geschlossen `set_process(false)`; alle Effekte sind prozedurale Controls (`_draw()`, eigenes `_process` mit `Engine.time_scale`-Ausgleich).
- Messung im echten Fensterlauf 1920 × 1080 (VSync aus, 80 Frames, 26.12.2026): Schlacht 9,23 ms/Frame (108,3 fps), Skill Tree offen mit Hover 10,99 ms/Frame (91,0 fps). (Zweiter Lauf im selben Aufbau: 9,09 ms / 110,0 fps bzw. 13,84 ms / 72,2 fps.)

## 7. Tests und Qualitätssicherung

### 7.1 Automatische Tests (Headless)

- Vollständiger Lauf am 26.12.2026: **436 Tests, 436 bestanden, 0 fehlgeschlagen**, keine `SCRIPT ERROR` (Befehl siehe `AGENTS.md` §1). Die 414 Tests des Phase-1-Stands sind enthalten; alle Legacy-Tests wurden migriert, nicht gelöscht.
- `tests/test_skill_trees.gd` (14 Tests): Datenstruktur (120 eindeutige Knoten, Stufen/Kosten/Voraussetzungen, Kinder, Pfadkosten 9), beide Gabelungen/Exklusivität, XP, Tooltips (inkl. Wurf und Nova), Obergrenzen/Summen/Determinismus, Freischaltregeln/Reset, Wurf-Freischaltung und Modell-Ausführung, Gameplay-Pfade aller vier Einheiten (Wurf/Fläche/Bremse/Jagd, Wirbel, Machtstoß, Ramp/Frenzy, Zornhieb/Finisher/Bosse, Machtbeben, Doppelschütze/Feuerstoß, Schrapnell, Markierung/Kettenfunk/Auren, Ionen-Nova, Flächenladung/Detonation, Salvenwerfer-Aura), Panel-Zustände, Gabelungsanzeige, Reset-Ablauf, kein „Wolke“-Text und Konstellations-Layout.
- `tests/test_skill_master.gd` (5 Tests): 36 Meister (Stufe 5, Kosten 2, Blätter, 9-Punkte-Pfade), Wirkung aller 120 Fähigkeiten (jeder Knoten verändert mindestens einen Modifikator), Meister-Tooltips, Gabelungsentscheidung im Panel für alle vier Einheiten inkl. Ausführung 1→3 und Reset, Aura-Rücknahme beim Reset.
- `tests/test_skill_tree_integration.gd` (10 Tests, neu): Alt-System entfernt (API, Szene/HUD, statischer Scan), `CampaignProgress` ohne Skill-Daten, drei unabhängige Ahsokas + Verkauf/Neubau ohne Übertrag, Stats nur aus Basis + Skill-Mods (kein Doppel-Modifikator), XP einmalig ohne Überkill, Wirbel-Mods im Kampf, Machtstoß-Mods im Kampf, Salven-Mods (501st), EMP-Mods (212th), `synergy_pct` auf „Kontrollierter Angriff“ inkl. Reset.
- Weitere Suiten prüfen GameData (keine Ausbau-Stufen, alte Upgrade-Namen als Skill-Knoten), Kampfsystem (Ionenbonus aus Skills, Wurf-Splash aus Skills, tatsächliche Schadenszahlen), Einstellungen (15 Aktionen, kein `upgrade`), HUD, UI, Modelle und Szenen.
- Hinweis: Das frühere Geometrie-Skript `tmp_work/geo_check.gd` der Referenzbranch existiert hier nicht; die Layout-Prüfung steckt in `tests/test_skill_trees.gd`.

### 7.2 Echter Fensterlauf 26.12.2026 (1920 × 1080)

- Treiber: `tmp_work/qa_skilltree_1920.gd` (temporär, nach der QA gelöscht) startete das Hauptspiel im Fenster (1920 × 1080 auf einem 2560 × 1440-Bildschirm, eigene Einstellungs-/Fortschrittsdateien über `EB_SETTINGS_PATH`/`EB_PROGRESS_PATH`; `user://settings.cfg` blieb unberührt), platzierte alle vier Einheiten, spielte Fortschritt und Klicks über die echten UI-Pfade (HUD-Knopf → Panel → Knoten-Knopf → Reset-Bestätigung) und speicherte 11 Aufnahmen mit `root.get_texture().get_image()` (alle 1920 × 1080, `DisplayServer.window_get_size() == (1920, 1080)`):
  `01_skilltree_501st_start`, `02_skilltree_501st_tooltip`,
  `03_skilltree_reset_bestaetigung`, `04_skilltree_freischaltung`,
  `05_skilltree_501st_fortschritt`, `06_skilltree_501st_reset`,
  `07_skilltree_ahsoka`, `08_skilltree_anakin`, `09_skilltree_212th`,
  `10_hud_schlacht`, `11_hud_einheit_ausgewaehlt`.
  Ablage: `docs/screenshots/skilltree_overhaul_1920x1080/`.
- Geprüft (Sichtprüfung aller Aufnahmen): radialer Baum mit zentralem START-Kern, Zweigplatten, Holo-Knoten mit Kosten-Sockel/Pips/Schloss/Stern, Verbindungslinien mit Pfeilspitzen, Legende „KONSTELLATION“, Datenblatt bei Hover, Reset-Bestätigung, Freischalt-Burst mit Statusmeldung, Fortschritt nach Gabelung, Zurücksetzen (Credits 2780 → 2740, 9 Punkte zurück), alle vier individuellen Skill Trees, Trupp-Panel mit „SKILL TREE · 1“ und „Verkaufen (+72)“ ohne Upgrade-Knopf, HUD mit laufender Welle 1 und vier platzierten Einheiten.
- **Dabei gefundener und behobener Mangel:** Bei 11 von 120 Knoten lief das Datenblatt unten aus der Detailkarte in die Fußzeile (lange Meistertexte mit den neuen Fähigkeits-Mods, am stärksten `ct212_b10` mit 156 Pixeln Überlauf im Zustand „zu wenig Punkte“, außerdem `anakin_c5`, `ct501_b10`, `ct212_b5`, `ct212_c5` u. a.). Behoben durch die automatische Tooltip-Dichte (§5); Nachmessung über alle 120 Knoten in beiden Zuständen: 0 Überläufe.
- Messung im selben Lauf: siehe §6.

## 8. Speichern, Laden und offene Punkte

- **Einheitenfortschritt in sicheren Wellen-Checkpoints (Phase 2, 28.12.2026):** `TowerProgress` bleibt pro Einheit individuell (Level, XP, Skillpunkte, freigeschaltete Knoten, keine Übertragung beim Verkauf). Seit dem Speichersystem speichert jeder Checkpoint zwischen zwei Wellen je Einheit `uid`, Typ, Position, Orientierung, `level`, `xp`, `xp_carry` und `unlocked`; beim Laden werden Knoten geprüft (`sanitize_unlocked`), Skillpunkte aus Stufe minus Kosten berechnet und alle Werte frisch über `Tower._recompute_stats()` ermittelt. Laufende Wellen werden nicht gespeichert; nach einem Neustart ohne Checkpoint beginnen Einheiten wieder auf Level 1. Details `docs/CAMPAIGN_SAVE_SYSTEM.md` §9/§10.
- Die Datenpflege erfolgt in `scripts/core/skill_tree_defs.gd`; neue Knoten immer mit eigener ID, eigenem Namen, eigener Beschreibung und eigener Wirkung anlegen und gegen `tests/test_skill_trees.gd`/`tests/test_skill_master.gd` prüfen.
- Exklusive Abzweige werden ausgeblendet statt als eigener Blockiert-Zustand gezeichnet (durch die Skill-Tree-Tests festgelegt); die Statuszeile erklärt die Blockade.
- Frühere Runden (Skill-Tree 1.0–4.0, Phase-1-Kampfsystem) sind historisch in `PROJECT_STATUS.md` dokumentiert.

## 9. Änderungsnachweis Runde 26.12.2026

- **Radiale Darstellung wiederhergestellt:** „Konstellation“ aus `origin/qualitaetsrunde-2026-12-25` übernommen; der zwischenzeitliche 8-Knoten-Tree (`skill_tree_data.gd`) ist gelöscht. Runde 10 der Referenzbranch (Design- und Performance-Überarbeitung: Startkern, Zweigplatten, Sockel, gedrosselte Zeichenrate) ist in den übernommenen Dateien enthalten; `DETAIL_Y = 216`, `BRANCH_LABEL_POS = [(8, 4), (240, 4), (30, 490)]` und der Geometrie-Test rechnen die Detailkarte in Canvas-Koordinaten um und prüfen zusätzlich Beschriftungs-Überlappung.
- **Altes Kauf-Upgrade-System entfernt:** siehe `docs/UPGRADE_SYSTEM_CLEANUP.md` (HUD-Knopf, Kauf-Callback, Einstellungs-Aktion, GameData-Stufen, Upgrade-Kosten und -Namen, Tower-API).
- **Fähigkeiten & Synergien integriert:** fünf Mod-Schlüssel, 23 Knoten, Kaps; aktive Fähigkeiten und Synergien wirken im laufenden Kampf nachweislich stärker (Tests in `test_skill_tree_integration.gd`).
- **XP erweitert:** `KILL_XP` um Späher 5, Schildträger 12, Techniker 10 ergänzt; Schwellen unverändert.
- **Tooltip-Dichte:** automatische Schriftanpassung im Detailpanel (§5, §7.2).
- **Unverändert:** 120 Knoten, Kosten, Gabelungen, Exklusivität, Reset (40 Credits), Auren, Modell-Ausführung, alle Phase-1-Gegner, Bossphasen, Wellen, Audio und Hoth-Systeme; Balance außerhalb der Skill-Tree-Integration nicht angefasst.
