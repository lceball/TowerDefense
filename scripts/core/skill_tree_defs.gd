extends RefCounted
## Skill-Tree-Daten für Star Fight (Runde 5 „Konstellation“, 25.12.2026).
##
## Vier Einheiten, je ein Baum mit drei thematischen Zweigen. Jeder Zweig hat zehn
## Knoten und zwei Gabelungen: Knoten x2 verzweigt in x3 (Hauptspezialisierung) und
## x8 (Nebenspezialisierung); Knoten x3 verzweigt in die Capstones x4 und x6. Jeder
## mögliche Pfad (x1→x2→x3→x4→x5, x1→x2→x3→x6→x7, x1→x2→x8→x9→x10) kostet genau
## 9 Punkte. Alle Nachfolger eines Knotens bleiben in seiner Kategorie.
##
## Jeder Knoten: id, name, glyph, cost, tier (1..5), requires (leer = keine), desc, mods.
## Alte Ausbau-Upgrades (Doppelschütze, Veteranen-Trupp, Ionenwerfer, Schwerer
## Ionenblaster, Lichtschwertwurf, Meisterin der Klingen, Auserwählter) sind hier
## als Fähigkeiten enthalten; der Lichtschwertwurf ist der neue Angriff der Jedi.
const TREES := {
	"ahsoka": {
		"name": "Ahsoka Tano",
		"title": "Klingen der Jedi",
		"accent": "#ffd86b",
		"branches": [
			{
				"id": "shien_klinge", "name": "Shien-Klinge", "glyph": "◈", "color": "#9fe64a",
				"summary": "Duellkunst im Nahkampf: Konterhiebe oder Klingenwirbel – zwei Wege ab Stufe 2/3.",
				"nodes": [
					{"id": "ahsoka_a1", "name": "Wachsames Auge", "glyph": "◈", "cost": 1, "tier": 1, "requires": "", "desc": "Ahsoka liest die Deckung ihres Gegners und führt die Klinge an der Rüstung vorbei: Rüstungsdurchdringung +15 Prozentpunkte (Nahkampf und Wurf).", "mods": {"armor_pierce_add": 0.15}},
					{"id": "ahsoka_a2", "name": "Shien-Haltung", "glyph": "➤", "cost": 1, "tier": 2, "requires": "ahsoka_a1", "desc": "Geübte Duellhaltung: Alle Angriffe richten 5 % mehr Schaden an; Angriffsgeschwindigkeit +5 %.", "mods": {"damage_pct": 0.05, "fire_rate_pct": 0.05}},
					{"id": "ahsoka_a3", "name": "Sturmende Deckung", "glyph": "✦", "cost": 2, "tier": 3, "requires": "ahsoka_a2", "desc": "Jeder 3. Angriff ist ein Konterhieb mit +50 % Schaden (Nahkampf und Wurf).", "mods": {"strike_interval": 3, "strike_bonus_pct": 0.50}},
					{"id": "ahsoka_a4", "name": "Konterhieb", "glyph": "★", "cost": 3, "tier": 4, "requires": "ahsoka_a3", "desc": "Abschlussfähigkeit: Konterhieb insgesamt +70 % Schaden; Angriffsgeschwindigkeit +8 %; Rüstungsdurchdringung +10 Prozentpunkte.", "mods": {"strike_bonus_pct": 0.20, "fire_rate_pct": 0.08, "armor_pierce_add": 0.10}},
					{"id": "ahsoka_a5", "name": "Letzter Schnitt", "glyph": "✶", "cost": 2, "tier": 5, "requires": "ahsoka_a4", "desc": "Meisterfähigkeit: Konterhieb insgesamt +80 % Schaden; gegen Gegner unter 35 % Leben +25 % Schaden (Nahkampf und Wurf).", "mods": {"strike_bonus_pct": 0.10, "execute_pct": 0.25}},
					{"id": "ahsoka_a6", "name": "Blitzkonter", "glyph": "✧", "cost": 3, "tier": 4, "requires": "ahsoka_a3", "desc": "Abschlussfähigkeit (Abzweig): Jeder 2. Angriff ist ein Konterhieb mit insgesamt +65 % Schaden; Angriffsgeschwindigkeit +5 %.", "mods": {"strike_interval": 2, "strike_bonus_pct": 0.15, "fire_rate_pct": 0.05}},
					{"id": "ahsoka_a7", "name": "Meisterin der Klingen", "glyph": "✹", "cost": 2, "tier": 5, "requires": "ahsoka_a6", "desc": "Meisterfähigkeit (Abzweig): Konterhieb insgesamt +80 % Schaden; gegen Bosse +25 % Schaden.", "mods": {"strike_bonus_pct": 0.15, "vs_boss_pct": 0.25}},
					{"id": "ahsoka_a8", "name": "Kreischende Klinge", "glyph": "✧", "cost": 2, "tier": 3, "requires": "ahsoka_a2", "desc": "Der Hieb zieht 1 weiteren Gegner im Umkreis von 2 m um das Ziel mit: 25 % Schaden.", "mods": {"cleave_targets": 1, "cleave_frac": 0.25, "cleave_radius": 2.0}},
					{"id": "ahsoka_a9", "name": "Tanz der Doppelklinge", "glyph": "✚", "cost": 3, "tier": 4, "requires": "ahsoka_a8", "desc": "Abschlussfähigkeit (Abzweig): Der Wirbel trifft 1 weiteres Ziel (insgesamt 2) mit 40 % Schaden; Radius 2,8 m; Angriffsgeschwindigkeit +7 %.", "mods": {"cleave_targets": 1, "cleave_frac": 0.15, "cleave_radius": 0.8, "fire_rate_pct": 0.07}},
					{"id": "ahsoka_a10", "name": "Sog des Sturms", "glyph": "✹", "cost": 2, "tier": 5, "requires": "ahsoka_a9", "desc": "Meisterfähigkeit (Abzweig): 1 weiteres Wirbelziel (insgesamt 3) mit 50 % Schaden; alle Wirbelziele werden 1 s um 20 % gebremst.", "mods": {"cleave_targets": 1, "cleave_frac": 0.10, "cleave_slow_add": 0.20, "cleave_slow_duration": 1.0}},
				],
			},
			{
				"id": "machtwurf", "name": "Machtwurf", "glyph": "✹", "color": "#4fe3c1",
				"summary": "Der geworfene Lichtschwert-Wirbel: neuer Angriff Lichtschwertwurf mit Flächen- und Machtwirkung.",
				"nodes": [
					{"id": "ahsoka_b1", "name": "Lichtschwertwurf", "glyph": "✹", "cost": 1, "tier": 1, "requires": "", "desc": "Neuer Angriff: Ahsoka wirft ihr Lichtschwert auf Gegner außerhalb der Klingenreichweite (Reichweite 165, Flächenschaden 42).", "mods": {"unlock_throw": 1}},
					{"id": "ahsoka_b2", "name": "Gebündelter Wurf", "glyph": "➤", "cost": 1, "tier": 2, "requires": "ahsoka_b1", "desc": "Der Wurf entfaltet sich breiter: Wurfradius +20 %; alle Angriffe +5 % Schaden.", "mods": {"splash_pct": 0.20, "damage_pct": 0.05}},
					{"id": "ahsoka_b3", "name": "Wirbelwurf", "glyph": "✧", "cost": 2, "tier": 3, "requires": "ahsoka_b2", "desc": "Jeder 3. Angriff ist ein Wirbelwurf mit +45 % Schaden; Wurfradius +10 %.", "mods": {"strike_interval": 3, "strike_bonus_pct": 0.45, "splash_pct": 0.10}},
					{"id": "ahsoka_b4", "name": "Sturmwurf", "glyph": "★", "cost": 3, "tier": 4, "requires": "ahsoka_b3", "desc": "Abschlussfähigkeit: Wurfradius +30 %; alle Getroffenen werden 1,2 s um 18 % gebremst.", "mods": {"splash_pct": 0.30, "splash_slow_add": 0.18, "splash_slow_duration": 1.2}},
					{"id": "ahsoka_b5", "name": "Wirbeljäger", "glyph": "✶", "cost": 2, "tier": 5, "requires": "ahsoka_b4", "desc": "Meisterfähigkeit: Gegen gebremste Gegner richtet Ahsoka 30 % mehr Schaden an (Nahkampf und Wurf).", "mods": {"vs_slowed_pct": 0.30}},
					{"id": "ahsoka_b6", "name": "Machtorkan", "glyph": "✧", "cost": 3, "tier": 4, "requires": "ahsoka_b3", "desc": "Abschlussfähigkeit (Abzweig): Der Wurf entfesselt einen Machtorkan: Wurfradius +18 %; alle Getroffenen werden 0,55 s gelähmt und 0,7 m zurückgestoßen; Schaden +8 %.", "mods": {"splash_pct": 0.18, "splash_stun": 0.55, "splash_knock": 0.7, "damage_pct": 0.08}},
					{"id": "ahsoka_b7", "name": "Machtfessel", "glyph": "◎", "cost": 2, "tier": 5, "requires": "ahsoka_b6", "desc": "Meisterfähigkeit (Abzweig): Die Lähmung hält 0,3 s länger (0,85 s), der Rückstoß reicht 0,3 m weiter (1 m) und der Wurfradius wächst um 10 %. Doppelklingenwirbel: −15 % Abklingzeit.", "mods": {"stun_duration": 0.3, "knock_distance": 0.3, "splash_pct": 0.10, "ability_cooldown_pct": 0.15}},
					{"id": "ahsoka_b8", "name": "Weitreichender Wurf", "glyph": "✚", "cost": 2, "tier": 3, "requires": "ahsoka_b2", "desc": "Ahsoka wirft weiter und breiter: Reichweite +12 %; Wurfradius +10 %.", "mods": {"range_pct": 0.12, "splash_pct": 0.10}},
					{"id": "ahsoka_b9", "name": "Klingenhagel", "glyph": "✦", "cost": 3, "tier": 4, "requires": "ahsoka_b8", "desc": "Abschlussfähigkeit (Abzweig): Jeder 2. Angriff ist ein Wirbelwurf mit +75 % Schaden; Wurfradius +10 %. Doppelklingenwirbel: +1 Trefferwelle.", "mods": {"strike_interval": 2, "strike_bonus_pct": 0.75, "splash_pct": 0.10, "ability_shots": 1}},
					{"id": "ahsoka_b10", "name": "Sturm der Klingen", "glyph": "✹", "cost": 2, "tier": 5, "requires": "ahsoka_b9", "desc": "Meisterfähigkeit (Abzweig): Feuertempo +9 %; alle Angriffe +8 % Schaden. Doppelklingenwirbel: +20 % Schaden, +15 % Radius.", "mods": {"fire_rate_pct": 0.09, "damage_pct": 0.08, "ability_power_pct": 0.20, "ability_radius_pct": 0.15}},
				],
			},
			{
				"id": "machtband", "name": "Machtband", "glyph": "✦", "color": "#a68bff",
				"summary": "Die Macht hält, stößt und betäubt – neue Attacke Machtstoß sowie Kontrolle im Nahkampf.",
				"nodes": [
					{"id": "ahsoka_c1", "name": "Gedankenanker", "glyph": "◎", "cost": 1, "tier": 1, "requires": "", "desc": "Jeder Nahkampftreffer drückt den Gegner 0,5 m auf dem Pfad zurück (Bosse halb so weit).", "mods": {"knock_interval": 1, "knock_distance": 0.5}},
					{"id": "ahsoka_c2", "name": "Druckwelle", "glyph": "➤", "cost": 1, "tier": 2, "requires": "ahsoka_c1", "desc": "Die Druckwelle trifft härter: Rückstoß +0,2 m (0,7 m); jeder 4. Nahkampfangriff lähmt das Ziel 0,5 s.", "mods": {"knock_distance": 0.2, "stun_interval": 4, "stun_duration": 0.5}},
					{"id": "ahsoka_c3", "name": "Lähmender Blick", "glyph": "✚", "cost": 2, "tier": 3, "requires": "ahsoka_c2", "desc": "Die Lähmung hält 0,2 s länger (0,7 s); Rückstoß +0,1 m (0,8 m); Angriffsgeschwindigkeit +5 %.", "mods": {"stun_duration": 0.2, "knock_distance": 0.1, "fire_rate_pct": 0.05}},
					{"id": "ahsoka_c4", "name": "Machtstoß", "glyph": "★", "cost": 3, "tier": 4, "requires": "ahsoka_c3", "desc": "Neue Attacke: Jeder 4. Angriff entfesselt einen Machtstoß am Ziel – alle Gegner im Umkreis von 2,6 m nehmen 40 % Schaden und werden 0,45 s gelähmt.", "mods": {"nova_interval": 4, "nova_radius": 2.6, "nova_frac": 0.40, "nova_stun": 0.45}},
					{"id": "ahsoka_c5", "name": "Machtkern", "glyph": "✶", "cost": 2, "tier": 5, "requires": "ahsoka_c4", "desc": "Meisterfähigkeit: Der Machtstoß trifft im Umkreis von 3,2 m für 55 % Schaden und lähmt 0,65 s. Jedi-Synergien +10 %.", "mods": {"nova_radius": 0.6, "nova_frac": 0.15, "nova_stun": 0.2, "synergy_pct": 0.10}},
					{"id": "ahsoka_c6", "name": "Machtkette", "glyph": "✧", "cost": 3, "tier": 4, "requires": "ahsoka_c3", "desc": "Abschlussfähigkeit (Abzweig): Jeder 3. Nahkampfangriff lähmt 0,3 s länger (1,0 s); Rückstoß +0,2 m (1,0 m).", "mods": {"stun_interval": 3, "stun_duration": 0.3, "knock_distance": 0.2}},
					{"id": "ahsoka_c7", "name": "Zermalmen", "glyph": "✹", "cost": 2, "tier": 5, "requires": "ahsoka_c6", "desc": "Meisterfähigkeit (Abzweig): Lähmung +0,1 s (1,1 s); Rückstoß +0,2 m (1,2 m). Jedi-Synergien +15 %.", "mods": {"stun_duration": 0.1, "knock_distance": 0.2, "synergy_pct": 0.15}},
					{"id": "ahsoka_c8", "name": "Willensbruch", "glyph": "✚", "cost": 2, "tier": 3, "requires": "ahsoka_c2", "desc": "Jeder 3. Nahkampfangriff lähmt das Ziel 1,0 s; Angriffsgeschwindigkeit +5 %.", "mods": {"stun_interval": 3, "stun_duration": 0.5, "fire_rate_pct": 0.05}},
					{"id": "ahsoka_c9", "name": "Machtknoten", "glyph": "✦", "cost": 3, "tier": 4, "requires": "ahsoka_c8", "desc": "Abschlussfähigkeit (Abzweig): Die Lähmung hält 0,1 s länger (1,1 s); der Rückstoß reicht 0,3 m weiter (1,0 m).", "mods": {"stun_duration": 0.1, "knock_distance": 0.3}},
					{"id": "ahsoka_c10", "name": "Machtband", "glyph": "◎", "cost": 2, "tier": 5, "requires": "ahsoka_c9", "desc": "Meisterfähigkeit (Abzweig): Rückstoß +0,2 m (1,2 m); Feuertempo +5 %. Jedi-Synergien +20 %.", "mods": {"knock_distance": 0.2, "fire_rate_pct": 0.05, "synergy_pct": 0.20}},
				],
			},
		],
	},
	"anakin": {
		"name": "Anakin Skywalker",
		"title": "Zorn eines Auserwählten",
		"accent": "#4f8cff",
		"branches": [
			{
				"id": "klingengewalt", "name": "Klingengewalt", "glyph": "◈", "color": "#4f8cff",
				"summary": "Schwere Hiebe gegen Panzer und Bosse – als Zornhieb-Finisher oder als Kriegshammer-Schläger.",
				"nodes": [
					{"id": "anakin_a1", "name": "Kraftprobe", "glyph": "◈", "cost": 1, "tier": 1, "requires": "", "desc": "Anakin schlägt auf die Schwachstellen schwerer Maschinen: +15 % Schaden gegen gepanzerte Gegner (AT-ST und AT-AT).", "mods": {"vs_armored_pct": 0.15}},
					{"id": "anakin_a2", "name": "Panzerbrecher", "glyph": "➤", "cost": 1, "tier": 2, "requires": "anakin_a1", "desc": "Die Klinge umgeht 20 Prozentpunkte mehr Panzerung (Rüstungsdurchdringung 60 % → 80 %).", "mods": {"armor_pierce_add": 0.20}},
					{"id": "anakin_a3", "name": "Zornhieb", "glyph": "✦", "cost": 2, "tier": 3, "requires": "anakin_a2", "desc": "Jeder 3. Angriff ist ein Zornhieb mit +50 % Schaden (Nahkampf und Wurf).", "mods": {"strike_interval": 3, "strike_bonus_pct": 0.50}},
					{"id": "anakin_a4", "name": "Vernichtender Hieb", "glyph": "★", "cost": 3, "tier": 4, "requires": "anakin_a3", "desc": "Abschlussfähigkeit: Zornhieb insgesamt +75 % Schaden; gegen Bosse +20 %; alle Angriffe +8 % Schaden.", "mods": {"strike_bonus_pct": 0.25, "vs_boss_pct": 0.20, "damage_pct": 0.08}},
					{"id": "anakin_a5", "name": "Henkershieb", "glyph": "✶", "cost": 2, "tier": 5, "requires": "anakin_a4", "desc": "Meisterfähigkeit: Gegen Gegner unter 35 % Leben richtet Anakin 22 % mehr Schaden an; gegen Bosse zusätzlich +12 %.", "mods": {"execute_pct": 0.22, "vs_boss_pct": 0.12}},
					{"id": "anakin_a6", "name": "Titanenbrecher", "glyph": "✧", "cost": 3, "tier": 4, "requires": "anakin_a3", "desc": "Abschlussfähigkeit (Abzweig): Gegen Bosse +35 % Schaden; die Klinge umgeht 15 Prozentpunkte mehr Panzerung.", "mods": {"vs_boss_pct": 0.35, "armor_pierce_add": 0.15}},
					{"id": "anakin_a7", "name": "Kriegshammer", "glyph": "✹", "cost": 2, "tier": 5, "requires": "anakin_a6", "desc": "Meisterfähigkeit (Abzweig): Jeder 2. Angriff ist ein Kriegshammer: Zornhieb insgesamt +75 % Schaden und +15 % gegen Bosse (Nahkampf und Wurf).", "mods": {"strike_interval": 2, "strike_bonus_pct": 0.25, "vs_boss_pct": 0.15}},
					{"id": "anakin_a8", "name": "Schwere Klinge", "glyph": "✚", "cost": 2, "tier": 3, "requires": "anakin_a2", "desc": "Anakins Hiebe werden schwerer: Schaden +12 %; gegen gepanzerte Gegner insgesamt +25 %.", "mods": {"damage_pct": 0.12, "vs_armored_pct": 0.10}},
					{"id": "anakin_a9", "name": "Bollwerkbrecher", "glyph": "✧", "cost": 3, "tier": 4, "requires": "anakin_a8", "desc": "Abschlussfähigkeit (Abzweig): Rüstungsdurchdringung +10 Prozentpunkte; gegen gepanzerte Gegner insgesamt +35 % und gegen Bosse +15 %.", "mods": {"armor_pierce_add": 0.10, "vs_armored_pct": 0.10, "vs_boss_pct": 0.15}},
					{"id": "anakin_a10", "name": "Auserwählter", "glyph": "✹", "cost": 2, "tier": 5, "requires": "anakin_a9", "desc": "Meisterfähigkeit (Abzweig): Schaden +10 %; gegen Bosse insgesamt +45 %.", "mods": {"damage_pct": 0.10, "vs_boss_pct": 0.30}},
				],
			},
			{
				"id": "zornrausch", "name": "Zornrausch", "glyph": "✹", "color": "#ff5a3c",
				"summary": "Steigende Wut und Rausch – als tobender Sturmangriff oder als Wutsturm mit Zornschlag.",
				"nodes": [
					{"id": "anakin_b1", "name": "Wachsende Wut", "glyph": "▲", "cost": 1, "tier": 1, "requires": "", "desc": "Mit jedem Angriff steigt Anakins Schaden um 4 %, bis zu 4 Stapel (+16 %). Die Wut verfällt 3,5 s nach dem letzten Angriff.", "mods": {"ramp_step_pct": 0.04, "ramp_max": 4}},
					{"id": "anakin_b2", "name": "Kurze Zündschnur", "glyph": "➤", "cost": 1, "tier": 2, "requires": "anakin_b1", "desc": "Schnellere Schläge: Angriffsgeschwindigkeit +7 % und +2 maximale Wutstapel (bis 6 Stapel = +24 %).", "mods": {"ramp_max": 2, "fire_rate_pct": 0.07}},
					{"id": "anakin_b3", "name": "Jähzorn", "glyph": "✧", "cost": 2, "tier": 3, "requires": "anakin_b2", "desc": "Anakins Wut hält länger an: Sie verfällt 1,5 s später; alle Angriffe richten 6 % mehr Schaden an.", "mods": {"ramp_decay_add": 1.5, "damage_pct": 0.06}},
					{"id": "anakin_b4", "name": "Tobender Sturmangriff", "glyph": "★", "cost": 3, "tier": 4, "requires": "anakin_b3", "desc": "Abschlussfähigkeit: +8 % Angriffsgeschwindigkeit, +2 Wutstapel (bis 8 = +32 %) und +8 % Schaden.", "mods": {"ramp_max": 2, "fire_rate_pct": 0.08, "damage_pct": 0.08}},
					{"id": "anakin_b5", "name": "Kriegsrausch", "glyph": "✹", "cost": 2, "tier": 5, "requires": "anakin_b4", "desc": "Meisterfähigkeit: Jeder Abschuss versetzt Anakin 4 s lang in Rausch: +3 % Schaden je Stapel, bis zu 5 Stapel (+15 %).", "mods": {"frenzy_step_pct": 0.03, "frenzy_max": 5}},
					{"id": "anakin_b6", "name": "Wutsturm", "glyph": "✧", "cost": 3, "tier": 4, "requires": "anakin_b3", "desc": "Abschlussfähigkeit (Abzweig): Jeder Angriff baut 2 Wutstapel auf; +2 maximale Wutstapel (bis 8 Stapel = +32 %).", "mods": {"ramp_per_attack": 2, "ramp_max": 2}},
					{"id": "anakin_b7", "name": "Zornschlag", "glyph": "✦", "cost": 2, "tier": 5, "requires": "anakin_b6", "desc": "Meisterfähigkeit (Abzweig): Jeder 4. Angriff ist ein Zornschlag mit +55 % Schaden (Nahkampf und Wurf).", "mods": {"strike_interval": 4, "strike_bonus_pct": 0.55}},
					{"id": "anakin_b8", "name": "Lodernde Wut", "glyph": "✚", "cost": 2, "tier": 3, "requires": "anakin_b2", "desc": "Die Wut lodert schneller auf: Jeder Angriff baut 1 zusätzlichen Wutstapel auf (2 statt 1) und +1 maximaler Stapel (bis 7); Angriffsgeschwindigkeit +4 %.", "mods": {"ramp_per_attack": 2, "ramp_max": 1, "fire_rate_pct": 0.04}},
					{"id": "anakin_b9", "name": "Zornklinge", "glyph": "✧", "cost": 3, "tier": 4, "requires": "anakin_b8", "desc": "Abschlussfähigkeit (Abzweig): Jeder 3. Angriff ist ein Zornhieb mit +50 % Schaden; +1 Wutstapel (bis 8).", "mods": {"strike_interval": 3, "strike_bonus_pct": 0.50, "ramp_max": 1}},
					{"id": "anakin_b10", "name": "Rasender Zorn", "glyph": "✹", "cost": 2, "tier": 5, "requires": "anakin_b9", "desc": "Meisterfähigkeit (Abzweig): Feuertempo +10 %; alle Angriffe +10 % Schaden.", "mods": {"fire_rate_pct": 0.10, "damage_pct": 0.10}},
				],
			},
			{
				"id": "machtbruch", "name": "Machtbruch", "glyph": "✦", "color": "#b07cff",
				"summary": "Neuer Angriff Lichtschwertwurf mit Druckwellen – oder der Machtgriff, der im Nahkampf lähmt und zurückwirft.",
				"nodes": [
					{"id": "anakin_c1", "name": "Klingenwurf", "glyph": "◎", "cost": 1, "tier": 1, "requires": "", "desc": "Neuer Angriff: Anakin wirft sein Lichtschwert auf Gegner außerhalb der Klingenreichweite (Reichweite 175, Flächenschaden 48).", "mods": {"unlock_throw": 1}},
					{"id": "anakin_c2", "name": "Machtwurf", "glyph": "➤", "cost": 1, "tier": 2, "requires": "anakin_c1", "desc": "Der Lichtschwertwurf hat +15 % Radius; alle Angriffe richten 5 % mehr Schaden an.", "mods": {"splash_pct": 0.15, "damage_pct": 0.05}},
					{"id": "anakin_c3", "name": "Greifender Ring", "glyph": "✚", "cost": 2, "tier": 3, "requires": "anakin_c2", "desc": "Der Einschlag des Wurfs bremst alle Gegner im Radius 1,5 s um 22 %.", "mods": {"splash_slow_add": 0.22, "splash_slow_duration": 1.5}},
					{"id": "anakin_c4", "name": "Zorn-Druckwelle", "glyph": "★", "cost": 3, "tier": 4, "requires": "anakin_c3", "desc": "Abschlussfähigkeit: Der Wurf entfacht eine Druckwelle: +18 % Radius; alle Getroffenen werden 0,55 s gelähmt und 0,75 m zurückgestoßen; Schaden +7 %. Machtstoß: +15 % Schaden.", "mods": {"splash_pct": 0.18, "splash_stun": 0.55, "splash_knock": 0.75, "damage_pct": 0.07, "ability_power_pct": 0.15}},
					{"id": "anakin_c5", "name": "Machtbeben", "glyph": "✶", "cost": 2, "tier": 5, "requires": "anakin_c4", "desc": "Meisterfähigkeit: Jeder 4. Angriff entfacht ein Machtbeben am Ziel – alle Gegner im Umkreis von 2,8 m nehmen 45 % Schaden und werden 0,3 s gelähmt. Machtstoß: +15 % Radius, +10 % Schaden.", "mods": {"nova_interval": 4, "nova_radius": 2.8, "nova_frac": 0.45, "nova_stun": 0.3, "ability_radius_pct": 0.15, "ability_power_pct": 0.10}},
					{"id": "anakin_c6", "name": "Schwerkraftstoß", "glyph": "✧", "cost": 3, "tier": 4, "requires": "anakin_c3", "desc": "Abschlussfähigkeit (Abzweig): Der Wurf zieht Gegner zusammen: Radius +10 %; alle Getroffenen werden 0,25 s gelähmt und 0,35 m zurückgestoßen; die Bremse wirkt 10 Prozentpunkte stärker (32 %). Machtstoß: −15 % Abklingzeit.", "mods": {"splash_pct": 0.10, "splash_knock": 0.35, "splash_stun": 0.25, "splash_slow_add": 0.10, "ability_cooldown_pct": 0.15}},
					{"id": "anakin_c7", "name": "Machtgriff", "glyph": "✹", "cost": 2, "tier": 5, "requires": "anakin_c6", "desc": "Meisterfähigkeit (Abzweig): Rückstoß +0,25 m (0,6 m), Lähmung +0,3 s (0,55 s) und Radius +8 %. Jedi-Synergien +15 %.", "mods": {"splash_knock": 0.25, "splash_stun": 0.3, "splash_pct": 0.08, "synergy_pct": 0.15}},
					{"id": "anakin_c8", "name": "Fokussierter Wurf", "glyph": "✚", "cost": 2, "tier": 3, "requires": "anakin_c2", "desc": "Anakin wirft weiter und gezielter: Reichweite +12 %; Wurfradius +10 %.", "mods": {"range_pct": 0.12, "splash_pct": 0.10}},
					{"id": "anakin_c9", "name": "Machtsturm", "glyph": "✧", "cost": 3, "tier": 4, "requires": "anakin_c8", "desc": "Abschlussfähigkeit (Abzweig): Wurfradius +20 %; alle Getroffenen werden 1 s um 20 % gebremst.", "mods": {"splash_pct": 0.20, "splash_slow_add": 0.20, "splash_slow_duration": 1.0}},
					{"id": "anakin_c10", "name": "Meister des Wurfs", "glyph": "✹", "cost": 2, "tier": 5, "requires": "anakin_c9", "desc": "Meisterfähigkeit (Abzweig): Gegen gebremste Gegner +30 % Schaden; alle Angriffe +8 % Schaden. Jedi-Synergien +20 %.", "mods": {"vs_slowed_pct": 0.30, "damage_pct": 0.08, "synergy_pct": 0.20}},
				],
			},
		],
	},
	"clone_trooper": {
		"name": "Clone Trooper 501st",
		"title": "Elite der Republik",
		"accent": "#3b8cff",
		"branches": [
			{
				"id": "jaegerblick", "name": "Jägerblick", "glyph": "◈", "color": "#4fa3ff",
				"summary": "Weitreichende, panzerbrechende Schüsse – als Herzschuss-Finisher oder als Durchschlag-Scharfschütze.",
				"nodes": [
					{"id": "ct501_a1", "name": "Weites Auge", "glyph": "◈", "cost": 1, "tier": 1, "requires": "", "desc": "Ruhiger Schütze mit Weitblick: Reichweite +12 %, Feuertempo +5 %.", "mods": {"range_pct": 0.12, "fire_rate_pct": 0.05}},
					{"id": "ct501_a2", "name": "Panzerbrecher-Munition", "glyph": "➤", "cost": 1, "tier": 2, "requires": "ct501_a1", "desc": "Die Schüsse umgehen 20 Prozentpunkte der Panzerung.", "mods": {"armor_pierce_add": 0.20}},
					{"id": "ct501_a3", "name": "Schwerer Beschuss", "glyph": "✧", "cost": 2, "tier": 3, "requires": "ct501_a2", "desc": "Schaden +8 %; gegen schwere Gegner (AT-ST und AT-AT) zusätzlich +22 %.", "mods": {"vs_armored_pct": 0.22, "damage_pct": 0.08}},
					{"id": "ct501_a4", "name": "Herzschuss", "glyph": "★", "cost": 3, "tier": 4, "requires": "ct501_a3", "desc": "Abschlussfähigkeit: Jeder 3. Schuss ist ein Herzschuss mit +75 % Schaden und durchschlägt 1 weiteren Gegner in der Nähe (45 % Schaden).", "mods": {"strike_interval": 3, "strike_bonus_pct": 0.75, "pierce_targets": 1, "pierce_frac": 0.45}},
					{"id": "ct501_a5", "name": "Tödlicher Winkel", "glyph": "✶", "cost": 2, "tier": 5, "requires": "ct501_a4", "desc": "Meisterfähigkeit: Gegen Gegner unter 35 % Leben richtet der Jägerblick 25 % mehr Schaden an.", "mods": {"execute_pct": 0.25}},
					{"id": "ct501_a6", "name": "Schwerlast-Munition", "glyph": "✧", "cost": 3, "tier": 4, "requires": "ct501_a3", "desc": "Abschlussfähigkeit (Abzweig): +30 % Schaden gegen Bosse; gegen gepanzerte Gegner insgesamt +35 %.", "mods": {"vs_armored_pct": 0.13, "vs_boss_pct": 0.30}},
					{"id": "ct501_a7", "name": "Kopfschuss", "glyph": "✦", "cost": 2, "tier": 5, "requires": "ct501_a6", "desc": "Meisterfähigkeit (Abzweig): Gegen Gegner mit vollem Leben richtet der Schütze 35 % mehr Schaden an.", "mods": {"opening_pct": 0.35}},
					{"id": "ct501_a8", "name": "Zielfernrohr", "glyph": "✚", "cost": 2, "tier": 3, "requires": "ct501_a2", "desc": "Präzises Zielen auf weite Distanz: Reichweite +8 %; Schaden +6 %.", "mods": {"range_pct": 0.08, "damage_pct": 0.06}},
					{"id": "ct501_a9", "name": "Durchschlagschuss", "glyph": "✧", "cost": 3, "tier": 4, "requires": "ct501_a8", "desc": "Abschlussfähigkeit (Abzweig): Schüsse durchschlagen 1 weiteren Gegner in der Nähe für 50 % Schaden; Reichweite +5 %.", "mods": {"pierce_targets": 1, "pierce_frac": 0.50, "range_pct": 0.05}},
					{"id": "ct501_a10", "name": "Scharfschütze", "glyph": "✹", "cost": 2, "tier": 5, "requires": "ct501_a9", "desc": "Meisterfähigkeit (Abzweig): Durchschlagschaden insgesamt +60 %; alle Schüsse +10 % Schaden.", "mods": {"pierce_frac": 0.10, "damage_pct": 0.10}},
				],
			},
			{
				"id": "sturmfeuer", "name": "Sturmfeuer", "glyph": "✹", "color": "#ffb63c",
				"summary": "Zusatzschüsse und Feuerstöße – als Dauerfeuer mit Schockmunition oder als Schrapnell-Schütze.",
				"nodes": [
					{"id": "ct501_b1", "name": "Schneller Finger", "glyph": "✹", "cost": 1, "tier": 1, "requires": "", "desc": "Ruhiger Finger am Abzug: Feuertempo +10 %.", "mods": {"fire_rate_pct": 0.10}},
					{"id": "ct501_b2", "name": "Doppelschütze", "glyph": "➤", "cost": 1, "tier": 2, "requires": "ct501_b1", "desc": "Serienfeuer: Jede Salve feuert 1 zusätzlichen Blasterschuss (statt 1 nun 2 Schüsse).", "mods": {"extra_shots": 1}},
					{"id": "ct501_b3", "name": "Feuerwand", "glyph": "✧", "cost": 2, "tier": 3, "requires": "ct501_b2", "desc": "Jeder 3. Schuss ist ein Feuerstoß mit +55 % Schaden; Reichweite +6 %.", "mods": {"strike_interval": 3, "strike_bonus_pct": 0.55, "range_pct": 0.06}},
					{"id": "ct501_b4", "name": "Dauerfeuer", "glyph": "★", "cost": 3, "tier": 4, "requires": "ct501_b3", "desc": "Abschlussfähigkeit: Feuertempo +10 %, jede Salve feuert 1 weiteren Schuss (insgesamt +2) und alle Schüsse richten 6 % mehr Schaden an.", "mods": {"fire_rate_pct": 0.10, "extra_shots": 1, "damage_pct": 0.06}},
					{"id": "ct501_b5", "name": "Schockmunition", "glyph": "✚", "cost": 2, "tier": 5, "requires": "ct501_b4", "desc": "Meisterfähigkeit: Jeder 4. Schuss betäubt das Ziel 0,35 s (Tempo 5 %); Reichweite +4 %. Präzisionssalve: +15 % Schaden.", "mods": {"stun_interval": 4, "stun_duration": 0.35, "range_pct": 0.04, "ability_power_pct": 0.15}},
					{"id": "ct501_b6", "name": "Dauerbeschuss", "glyph": "✧", "cost": 3, "tier": 4, "requires": "ct501_b3", "desc": "Abschlussfähigkeit (Abzweig): Jeder 2. Schuss ist ein Feuerstoß (+55 % Schaden); Feuertempo +5 % und Schaden +8 %.", "mods": {"strike_interval": 2, "fire_rate_pct": 0.05, "damage_pct": 0.08}},
					{"id": "ct501_b7", "name": "Kugelhagel", "glyph": "✹", "cost": 2, "tier": 5, "requires": "ct501_b6", "desc": "Meisterfähigkeit (Abzweig): Der Feuerstoß richtet insgesamt +80 % Schaden an; jede Salve feuert 1 weiteren Schuss (mit Doppelschütze insgesamt +2). Präzisionssalve: +1 Schuss.", "mods": {"strike_bonus_pct": 0.25, "extra_shots": 1, "ability_shots": 1}},
					{"id": "ct501_b8", "name": "Veteranen-Trupp", "glyph": "✚", "cost": 2, "tier": 3, "requires": "ct501_b2", "desc": "Erfahrene Schützen: Jede Salve feuert 1 weiteren Schuss (mit Doppelschütze 3 Schüsse); Reichweite +6 %.", "mods": {"extra_shots": 1, "range_pct": 0.06}},
					{"id": "ct501_b9", "name": "Schrapnellschuss", "glyph": "✧", "cost": 3, "tier": 4, "requires": "ct501_b8", "desc": "Neue Attacke: Jeder 4. Schuss entfacht am Ziel eine Schrapnellwolke – alle Gegner im Umkreis von 2,4 m nehmen 50 % Schaden.", "mods": {"nova_interval": 4, "nova_radius": 2.4, "nova_frac": 0.50}},
					{"id": "ct501_b10", "name": "Elite der Republik", "glyph": "✹", "cost": 2, "tier": 5, "requires": "ct501_b9", "desc": "Meisterfähigkeit (Abzweig): Die Schrapnellwolke trifft im Umkreis von 3 m für 60 % Schaden; Feuertempo +8 %. Präzisionssalve: +15 % Schaden, −15 % Abklingzeit.", "mods": {"nova_radius": 0.6, "nova_frac": 0.10, "fire_rate_pct": 0.08, "ability_power_pct": 0.15, "ability_cooldown_pct": 0.15}},
				],
			},
			{
				"id": "kommando_netz", "name": "Kommando-Netz", "glyph": "✦", "color": "#4fe3c1",
				"summary": "Markierungen und Auren für das Team – oder ein einsamer Jäger, der gebremste und frische Beute hetzt.",
				"nodes": [
					{"id": "ct501_c1", "name": "Zielaufschaltung", "glyph": "◎", "cost": 1, "tier": 1, "requires": "", "desc": "Jeder Treffer schaltet das Ziel 2,5 s auf: Markierte Gegner nehmen 10 % mehr Schaden von allen Türmen.", "mods": {"mark_bonus": 0.10, "mark_duration_add": 2.5}},
					{"id": "ct501_c2", "name": "Schwächungssalve", "glyph": "➤", "cost": 1, "tier": 2, "requires": "ct501_c1", "desc": "Markierte Gegner nehmen 6 Prozentpunkte mehr Schaden (insgesamt 16 %) und werden 1,5 s um 22 % gebremst.", "mods": {"mark_bonus": 0.06, "mark_slow_add": 0.22, "mark_slow_duration": 1.5}},
					{"id": "ct501_c3", "name": "Funkdisziplin", "glyph": "✚", "cost": 2, "tier": 3, "requires": "ct501_c2", "desc": "Kommando-Netz: Verbündete Türme im Umkreis von 6 m erhalten +8 % Feuertempo (der stärkste Wert zählt, Auren stapeln sich nicht); die Aufschaltung hält 1 s länger.", "mods": {"aura_radius": 6.0, "aura_fire_rate_pct": 0.08, "mark_duration_add": 1.0}},
					{"id": "ct501_c4", "name": "Einsatzleitung", "glyph": "★", "cost": 3, "tier": 4, "requires": "ct501_c3", "desc": "Abschlussfähigkeit: Verbündete Türme im Umkreis von 7 m erhalten +10 % Schaden und +6 % Reichweite; die Aufschaltung gibt +8 Prozentpunkte Schaden (insgesamt 24 %) und hält 1,5 s länger.", "mods": {"aura_radius": 1.0, "aura_damage_pct": 0.10, "aura_range_pct": 0.06, "mark_bonus": 0.08, "mark_duration_add": 1.5}},
					{"id": "ct501_c5", "name": "Kettenfunk", "glyph": "◎", "cost": 2, "tier": 5, "requires": "ct501_c4", "desc": "Meisterfähigkeit: Stirbt ein aufgeschalteter Gegner, werden alle Gegner im Umkreis von 3 m für 3 s aufgeschaltet; die Aufschaltung hält 0,5 s länger. Klontruppen-Synergien +10 %.", "mods": {"mark_spread_radius": 3.0, "mark_spread_duration": 3.0, "mark_duration_add": 0.5, "synergy_pct": 0.10}},
					{"id": "ct501_c6", "name": "Offizier", "glyph": "✧", "cost": 3, "tier": 4, "requires": "ct501_c3", "desc": "Abschlussfähigkeit (Abzweig): Offizier im Feld: Verbündete Türme im Umkreis von 7 m erhalten +8 % Schaden und +8 % Reichweite.", "mods": {"aura_radius": 1.0, "aura_damage_pct": 0.08, "aura_range_pct": 0.08}},
					{"id": "ct501_c7", "name": "Kommandant", "glyph": "✹", "cost": 2, "tier": 5, "requires": "ct501_c6", "desc": "Meisterfähigkeit (Abzweig): Verbündete Türme im Umkreis von 8 m erhalten +12 % Schaden; der Kommandant selbst +8 % Schaden. Klontruppen-Synergien +20 %.", "mods": {"aura_radius": 1.0, "aura_damage_pct": 0.04, "damage_pct": 0.08, "synergy_pct": 0.20}},
					{"id": "ct501_c8", "name": "Schwächenjäger", "glyph": "✚", "cost": 2, "tier": 3, "requires": "ct501_c2", "desc": "Gegen gebremste Gegner +20 % Schaden; die Bremse der Schwächungssalve wirkt 10 Prozentpunkte stärker (32 %) und 0,5 s länger.", "mods": {"vs_slowed_pct": 0.20, "mark_slow_add": 0.10, "mark_slow_duration": 0.5}},
					{"id": "ct501_c9", "name": "Beutegier", "glyph": "✧", "cost": 3, "tier": 4, "requires": "ct501_c8", "desc": "Abschlussfähigkeit (Abzweig): Gegen gebremste Gegner insgesamt +30 % Schaden; die Markierung gibt insgesamt +22 % Schaden für alle Türme.", "mods": {"vs_slowed_pct": 0.10, "mark_bonus": 0.06}},
					{"id": "ct501_c10", "name": "Kopfgeldjäger", "glyph": "✦", "cost": 2, "tier": 5, "requires": "ct501_c9", "desc": "Meisterfähigkeit (Abzweig): Gegen Gegner mit vollem Leben +35 % Schaden; alle Schüsse +8 % Schaden. Klontruppen-Synergien +15 %.", "mods": {"opening_pct": 0.35, "damage_pct": 0.08, "synergy_pct": 0.15}},
				],
			},
		],
	},
	"clone_heavy": {
		"name": "Clone Trooper 212th",
		"title": "Donner der 212th",
		"accent": "#ff9a2e",
		"branches": [
			{
				"id": "sprenggeschuetz", "name": "Sprenggeschütz", "glyph": "◈", "color": "#ff9a2e",
				"summary": "Wuchtige Schüsse mit Flächenwirkung – als Sprengladung, Bunkerknacker oder Flächenladung.",
				"nodes": [
					{"id": "ct212_a1", "name": "Panzersprenger", "glyph": "◈", "cost": 1, "tier": 1, "requires": "", "desc": "Die schweren Geschosse umgehen 20 Prozentpunkte der Panzerung.", "mods": {"armor_pierce_add": 0.20}},
					{"id": "ct212_a2", "name": "Gebündelte Ladung", "glyph": "➤", "cost": 1, "tier": 2, "requires": "ct212_a1", "desc": "Gegen gepanzerte Gegner (AT-ST und AT-AT) richten die Geschosse 20 % mehr Schaden an.", "mods": {"vs_armored_pct": 0.20}},
					{"id": "ct212_a3", "name": "Durchschlag", "glyph": "✧", "cost": 2, "tier": 3, "requires": "ct212_a2", "desc": "Schüsse durchschlagen 1 weiteren Gegner in der Nähe für 35 % Schaden; Reichweite +6 %.", "mods": {"pierce_targets": 1, "pierce_frac": 0.35, "range_pct": 0.06}},
					{"id": "ct212_a4", "name": "Schwerer Einschlag", "glyph": "★", "cost": 3, "tier": 4, "requires": "ct212_a3", "desc": "Abschlussfähigkeit: Jeder 3. Schuss ist ein schwerer Einschlag mit +65 % Schaden und trifft alle Gegner im Umkreis von 1,5 m um das Ziel für 45 % Schaden.", "mods": {"strike_interval": 3, "strike_bonus_pct": 0.65, "splash_on_special_radius": 1.5, "splash_on_special_frac": 0.45}},
					{"id": "ct212_a5", "name": "Sprengladung", "glyph": "✶", "cost": 2, "tier": 5, "requires": "ct212_a4", "desc": "Meisterfähigkeit: Der schwere Einschlag trifft im Umkreis von 1,9 m für insgesamt 60 % Schaden; gegen gepanzerte Gegner +15 %.", "mods": {"splash_on_special_radius": 0.4, "splash_on_special_frac": 0.15, "vs_armored_pct": 0.15}},
					{"id": "ct212_a6", "name": "Bunkerknacker", "glyph": "✧", "cost": 3, "tier": 4, "requires": "ct212_a3", "desc": "Abschlussfähigkeit (Abzweig): Gegen Bosse +30 % Schaden; Rüstungsdurchdringung +10 Prozentpunkte.", "mods": {"vs_boss_pct": 0.30, "armor_pierce_add": 0.10}},
					{"id": "ct212_a7", "name": "Zerschmetterer", "glyph": "✹", "cost": 2, "tier": 5, "requires": "ct212_a6", "desc": "Meisterfähigkeit (Abzweig): Gegen Bosse insgesamt +45 % Schaden; alle Schüsse +8 % Schaden.", "mods": {"vs_boss_pct": 0.15, "damage_pct": 0.08}},
					{"id": "ct212_a8", "name": "Querschläger", "glyph": "✚", "cost": 2, "tier": 3, "requires": "ct212_a2", "desc": "Schwere Splittergeschosse: Schüsse durchschlagen 1 weiteren Gegner für 25 % Schaden; alle Schüsse +5 % Schaden.", "mods": {"pierce_targets": 1, "pierce_frac": 0.25, "damage_pct": 0.05}},
					{"id": "ct212_a9", "name": "Flächenladung", "glyph": "✧", "cost": 3, "tier": 4, "requires": "ct212_a8", "desc": "Neue Attacke: Jeder 4. Schuss ist eine Flächenladung – alle Gegner im Umkreis von 2,3 m um das Ziel nehmen 45 % Schaden.", "mods": {"nova_interval": 4, "nova_radius": 2.3, "nova_frac": 0.45}},
					{"id": "ct212_a10", "name": "Detonation", "glyph": "✹", "cost": 2, "tier": 5, "requires": "ct212_a9", "desc": "Meisterfähigkeit (Abzweig): Die Flächenladung trifft im Umkreis von 2,8 m für 55 % Schaden und betäubt 0,35 s.", "mods": {"nova_radius": 0.5, "nova_frac": 0.10, "nova_stun": 0.35}},
				],
			},
			{
				"id": "ionensturm", "name": "Ionensturm", "glyph": "✹", "color": "#38c8ff",
				"summary": "Starke Ionentreffer – mit Ionenentladung und Kettenblitz, Fokusschuss zum Gewitter oder Ionen-Nova.",
				"nodes": [
					{"id": "ct212_b1", "name": "Aufgeladener Schuss", "glyph": "✹", "cost": 1, "tier": 1, "requires": "", "desc": "Ionenbonus +12 %; die Verlangsamung bremst Gegner 4 Prozentpunkte stärker.", "mods": {"ion_pct": 0.12, "slow_add": 0.04}},
					{"id": "ct212_b2", "name": "Haltefeld", "glyph": "➤", "cost": 1, "tier": 2, "requires": "ct212_b1", "desc": "Die Verlangsamung hält 0,5 s länger; Ionenbonus +10 %.", "mods": {"slow_duration_add": 0.5, "ion_pct": 0.10}},
					{"id": "ct212_b3", "name": "Resonanzspule", "glyph": "✧", "cost": 2, "tier": 3, "requires": "ct212_b2", "desc": "Schaden +6 %; gegen widerstandsfähige Gegner (AT-ST und AT-AT) +20 %; Ionenbonus +8 %.", "mods": {"vs_armored_pct": 0.20, "ion_pct": 0.08, "damage_pct": 0.06}},
					{"id": "ct212_b4", "name": "Ionenentladung", "glyph": "★", "cost": 3, "tier": 4, "requires": "ct212_b3", "desc": "Abschlussfähigkeit: Jeder Ionentreffer entlädt sich: Alle Gegner im Umkreis von 1,8 m um das Ziel erhalten 30 % Schaden und werden 2 s um 32 % gebremst. Ionen-EMP: +15 % Radius.", "mods": {"ion_splash_radius": 1.8, "ion_splash_frac": 0.30, "ion_splash_slow_add": 0.32, "ion_splash_slow_duration": 2.0, "ability_radius_pct": 0.15}},
					{"id": "ct212_b5", "name": "Kettenblitz", "glyph": "✹", "cost": 2, "tier": 5, "requires": "ct212_b4", "desc": "Meisterfähigkeit: Jeder Ionentreffer springt auf 1 weiteren Gegner im Umkreis von 2,5 m über (außerhalb der Entladung): 25 % Schaden und 1 s um 20 % gebremst. Ionen-EMP: +15 % Schaden.", "mods": {"ion_chain_radius": 2.5, "ion_chain_targets": 1, "ion_chain_frac": 0.25, "ion_chain_slow_add": 0.20, "ion_chain_slow_duration": 1.0, "ability_power_pct": 0.15}},
					{"id": "ct212_b6", "name": "Ionenwerfer", "glyph": "✧", "cost": 3, "tier": 4, "requires": "ct212_b3", "desc": "Abschlussfähigkeit (Abzweig): Der Ionenwerfer bündelt seine Ladung: Ionenbonus +20 %; gegen Bosse +25 % Schaden.", "mods": {"ion_pct": 0.20, "vs_boss_pct": 0.25}},
					{"id": "ct212_b7", "name": "Gewitterkern", "glyph": "✹", "cost": 2, "tier": 5, "requires": "ct212_b6", "desc": "Meisterfähigkeit (Abzweig): Jeder 3. Ionenschuss entlädt ein Gewitter und betäubt das Ziel 0,5 s (Tempo 5 %); Feuertempo +8 %. Ionen-EMP: −15 % Abklingzeit.", "mods": {"stun_interval": 3, "stun_duration": 0.5, "fire_rate_pct": 0.08, "ability_cooldown_pct": 0.15}},
					{"id": "ct212_b8", "name": "Ladungsspeicher", "glyph": "✚", "cost": 2, "tier": 3, "requires": "ct212_b2", "desc": "Mehr Ladung im Kern: Ionenbonus +10 %; die Verlangsamung bremst 6 Prozentpunkte stärker.", "mods": {"ion_pct": 0.10, "slow_add": 0.06}},
					{"id": "ct212_b9", "name": "Ionen-Nova", "glyph": "✧", "cost": 3, "tier": 4, "requires": "ct212_b8", "desc": "Neue Attacke: Jeder 4. Schuss löst eine Ionen-Nova aus – alle Gegner im Umkreis von 2,2 m um das Ziel nehmen 45 % Schaden und werden 0,3 s betäubt.", "mods": {"nova_interval": 4, "nova_radius": 2.2, "nova_frac": 0.45, "nova_stun": 0.3}},
					{"id": "ct212_b10", "name": "Gewitterfront", "glyph": "✹", "cost": 2, "tier": 5, "requires": "ct212_b9", "desc": "Meisterfähigkeit (Abzweig): Die Ionen-Nova trifft im Umkreis von 2,8 m für 60 % Schaden; die Verlangsamung wirkt 10 Prozentpunkte stärker und hält 0,5 s länger. Ionen-EMP: +15 % Schaden, +10 % Radius.", "mods": {"nova_radius": 0.6, "nova_frac": 0.15, "slow_add": 0.10, "slow_duration_add": 0.5, "ability_power_pct": 0.15, "ability_radius_pct": 0.10}},
				],
			},
			{
				"id": "reaktor_werkstatt", "name": "Reaktor-Werkstatt", "glyph": "✦", "color": "#ffd25a",
				"summary": "Kühlung und Auren für die ganze Linie – oder ein Salvenwerfer, der immer mehr Schüsse wirft.",
				"nodes": [
					{"id": "ct212_c1", "name": "Kühlmantel", "glyph": "◎", "cost": 1, "tier": 1, "requires": "", "desc": "Der Kühlmantel hält den Werfer kühl: Feuertempo +9 %.", "mods": {"fire_rate_pct": 0.09}},
					{"id": "ct212_c2", "name": "Langrohr", "glyph": "➤", "cost": 1, "tier": 2, "requires": "ct212_c1", "desc": "Reichweite +11 %, Feuertempo +6 %.", "mods": {"range_pct": 0.11, "fire_rate_pct": 0.06}},
					{"id": "ct212_c3", "name": "Wartungstrupp", "glyph": "✚", "cost": 2, "tier": 3, "requires": "ct212_c2", "desc": "Verbündete Türme im Umkreis von 6 m erhalten +8 % Reichweite und +6 % Feuertempo (der stärkste Wert zählt); eigenes Feuertempo +5 %.", "mods": {"aura_radius": 6.0, "aura_range_pct": 0.08, "aura_fire_rate_pct": 0.06, "fire_rate_pct": 0.05}},
					{"id": "ct212_c4", "name": "Überlastung", "glyph": "★", "cost": 3, "tier": 4, "requires": "ct212_c3", "desc": "Abschlussfähigkeit: Verbündete Türme im Umkreis von 7 m erhalten +10 % Schaden; eigene Angriffe +6 % Schaden und 4 Prozentpunkte stärkere Verlangsamung.", "mods": {"aura_radius": 1.0, "aura_damage_pct": 0.10, "damage_pct": 0.06, "slow_add": 0.04}},
					{"id": "ct212_c5", "name": "Kühlender Kern", "glyph": "✦", "cost": 2, "tier": 5, "requires": "ct212_c4", "desc": "Meisterfähigkeit: Reichweite +5 %, Schaden +5 % und Rüstungsdurchdringung +10 Prozentpunkte. Ionen-EMP: −10 % Abklingzeit; Klontruppen-Synergien +15 %.", "mods": {"range_pct": 0.05, "damage_pct": 0.05, "armor_pierce_add": 0.10, "ability_cooldown_pct": 0.10, "synergy_pct": 0.15}},
					{"id": "ct212_c6", "name": "Salvenwerfer", "glyph": "✚", "cost": 3, "tier": 4, "requires": "ct212_c3", "desc": "Abschlussfähigkeit (Abzweig): Jede Salve feuert 1 weiteren Ionenschuss; Feuertempo +4 %.", "mods": {"extra_shots": 1, "fire_rate_pct": 0.04}},
					{"id": "ct212_c7", "name": "Reaktorsturm", "glyph": "✹", "cost": 2, "tier": 5, "requires": "ct212_c6", "desc": "Meisterfähigkeit (Abzweig): Jede Salve feuert 1 weiteren Schuss (insgesamt +2) und Reichweite +5 %.", "mods": {"extra_shots": 1, "range_pct": 0.05}},
					{"id": "ct212_c8", "name": "Schwerer Kern", "glyph": "✧", "cost": 2, "tier": 3, "requires": "ct212_c2", "desc": "Der Reaktorkern liefert mehr Leistung: Schaden +8 %; die Verlangsamung bremst 6 Prozentpunkte stärker.", "mods": {"damage_pct": 0.08, "slow_add": 0.06}},
					{"id": "ct212_c9", "name": "Überladung", "glyph": "✚", "cost": 3, "tier": 4, "requires": "ct212_c8", "desc": "Abschlussfähigkeit (Abzweig): Jeder 3. Schuss ist eine Überladung mit +60 % Schaden; Ionenbonus +10 %.", "mods": {"strike_interval": 3, "strike_bonus_pct": 0.60, "ion_pct": 0.10}},
					{"id": "ct212_c10", "name": "Schwerer Ionenblaster", "glyph": "✹", "cost": 2, "tier": 5, "requires": "ct212_c9", "desc": "Meisterfähigkeit (Abzweig): Der Werfer wird zum schweren Ionenblaster: Schaden +10 %, Feuertempo +8 %. Klontruppen-Synergien +20 %.", "mods": {"damage_pct": 0.10, "fire_rate_pct": 0.08, "synergy_pct": 0.20}},
				],
			},
		],
	},
	# TREES_END
}
