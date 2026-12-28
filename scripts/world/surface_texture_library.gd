class_name SurfaceTextureLibrary
extends RefCounted
## Prozedurale Low-Poly-Oberflächentexturen für Brücke, Besatzung und Venator.
## Alle Texturen werden einmalig als Graustufen-/Farb-Images erzeugt und
## statisch zwischengespeichert (keine externen Bilddateien, kein Import nötig).
## Triplanare Projektion erlaubt Detail auf prozeduralen Meshes ohne UV-Karten.
## Die Muster sind kantenscharf (Low-Poly-Stil) und mit Fugen, Nieten, Lüftungen,
## Abnutzung und Display-Inhalten angereichert.

static var _cache: Dictionary = {}


## Liefert eine gecachte ImageTexture für einen Oberflächentyp.
static func texture(kind: String) -> ImageTexture:
	if _cache.has(kind):
		return _cache[kind] as ImageTexture
	var img: Image
	match kind:
		"hull":
			img = _panels(256, 64, 41, true, 0.050, 0.50, true, true, 0.42)
		"hull_light":
			img = _hull_light(256)
		"armor":
			img = _armor_heavy(256)
		"floor":
			img = _floor_tiles()
		"floor_alt":
			img = _grate_tiles()
		"frame":
			img = _brushed(128, 19, false)
		"fabric":
			img = _fabric(128, 5)
		"armor_white":
			img = _armor_white()
		"dark":
			img = _grain(128, 23, 0.80)
		"screen_a":
			img = _screen(256, 17, false)
		"screen_b":
			img = _screen(256, 53, true)
		"holo_scan":
			img = _holo(128)
		"planet_hoth":
			img = _planet_hoth(384, 192)
		"planet_desert":
			img = _planet_desert(128, 64)
		"planet_verdant":
			img = _planet_verdant(128, 64)
		"planet_gas":
			img = _planet_gas(128, 64)
		"ship_hull":
			img = _ship_panels(256, 128, 89, true, 0.045, 0.46)
		"ship_light":
			img = _ship_panels(256, 64, 131, false, 0.040, 0.54)
		_:
			img = _panels(128, 32, 7, false, 0.04, 0.55, true, false, 0.0)
	var tex := ImageTexture.create_from_image(img)
	_cache[kind] = tex
	return tex


## Wendet eine Textur triplanar auf ein StandardMaterial3D an (für Meshes ohne UVs).
static func apply_triplanar(m: StandardMaterial3D, kind: String, uv_scale: float, use_roughness: bool = false, use_emission: bool = false) -> void:
	if m == null:
		return
	var tex := texture(kind)
	m.albedo_texture = tex
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	m.uv1_triplanar_sharpness = 3.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if use_roughness:
		m.roughness_texture = tex
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	if use_emission:
		m.emission_texture = tex


## Wendet die Hoth-Planetentextur mit normalen Kugel-UVs an.
static func apply_planet(m: StandardMaterial3D) -> void:
	if m == null:
		return
	var tex := texture("planet_hoth")
	m.albedo_texture = tex
	m.albedo_color = Color(0.96, 0.98, 1.0)
	m.emission_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


# --- Bausteine -----------------------------------------------------------------

static func _gray(v: float) -> Color:
	var c := clampf(v, 0.0, 1.0)
	return Color(c, c, c)


static func _hash(x: int, y: int, seed_value: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + seed_value * 1442695041) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	n = n ^ (n >> 16)
	return float(n & 0xffff) / 65535.0


## Hüllen-/Panzerplatten mit Fugen, Nieten, Lüftungsschlitzen und Abnutzung.
static func _panels(size: int, tile: int, seed_value: int, stagger: bool, grain: float, seam: float, rivets: bool, hatch: bool, vent_chance: float) -> Image:
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		var row := int(float(y) / float(tile))
		var ly := y % tile
		for x in size:
			var xx := x
			if stagger and (row & 1) == 1:
				xx = (x + tile / 2) % size
			var col := int(float(xx) / float(tile))
			var lx := xx % tile
			var v := 0.82 + 0.10 * _hash(col, row, seed_value) + grain * (_hash(x, y, seed_value + 7) - 0.5) * 2.0
			# Fugen mit dunkler Kerbe und heller Kante.
			if lx == 0 or ly == 0:
				v = seam
			elif lx == 1 or ly == 1:
				v = minf(1.0, v + 0.10)
			elif lx == 2 or ly == 2:
				v = minf(1.0, v + 0.03)
			elif lx == tile - 1 or ly == tile - 1:
				v *= 0.80
			# Innenrahmen pro Platte (eingesetzte Verkleidung).
			if lx > 4 and lx < tile - 5 and ly > 4 and ly < tile - 5 and (lx == 5 or ly == 5):
				v *= 0.86
			# Lüftungsschlitze in ausgewählten Platten.
			if vent_chance > 0.0 and _hash(col, row, seed_value + 53) > vent_chance:
				var vx0 := int(float(tile) * 0.24)
				var vx1 := int(float(tile) * 0.76)
				var vy0 := int(float(tile) * 0.26)
				var vy1 := int(float(tile) * 0.70)
				if lx > vx0 and lx < vx1 and ly > vy0 and ly < vy1:
					if (ly % 5) == 0 or (ly % 5) == 1:
						v = 0.24 + 0.10 * _hash(lx, ly, seed_value + 59)
					elif (ly % 5) == 2:
						v = minf(1.0, v + 0.10)
					if lx == vx0 or lx == vx1 or ly == vy0 or ly == vy1:
						v = 0.58
			# Diagonale Schraffur (Wartungsmarkierung) in einzelnen Platten.
			if hatch and ((x + y) % 8) == 0 and ((x - y + 64) % 16) < 3 and _hash(col, row, seed_value + 61) > 0.55:
				v *= 0.88
			# Nieten an den Plattenecken.
			if rivets:
				var rxp := (lx == 4 or lx == tile - 5)
				var ryp := (ly == 4 or ly == tile - 5)
				if rxp and ryp:
					v = 0.99
				elif (lx == 4 or lx == tile - 5) and (ly == 5 or ly == tile - 6 or ly == 4 or ly == tile - 5):
					v *= 0.86
				elif (ly == 4 or ly == tile - 5) and (lx == 5 or lx == tile - 6):
					v *= 0.86
			# Senkrechte Gebrauchsspuren und Kratzer.
			if _hash(x / 2, y / 28 + 31, seed_value) > 0.93:
				v *= 0.90
			if _hash(x / 5 + 3, y / 3, seed_value + 11) > 0.975:
				v *= 0.88
			# Aufgehellte Plattenkante unten rechts (Lichtkante).
			if ly >= tile - 4 and ly <= tile - 2 and lx > 3 and lx < tile - 3 and _hash(col, row, seed_value + 71) > 0.55:
				v = minf(1.0, v + 0.07)
			img.set_pixel(x, y, _gray(clampf(v, 0.16, 1.0)))
	return img


## Helle Verkleidungen: große Rahmenplatten mit eingesenktem Zugang und Bolzen.
static func _hull_light(size: int) -> Image:
	var tile := 128
	var seed_value := 67
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		var row := int(float(y) / float(tile))
		var ly := y % tile
		for x in size:
			var col := int(float(x) / float(tile))
			var lx := x % tile
			var v := 0.84 + 0.08 * _hash(col, row, seed_value) + 0.04 * (_hash(x, y, seed_value + 7) - 0.5) * 2.0
			if lx == 0 or ly == 0:
				v = 0.48
			elif lx == 1 or ly == 1:
				v = minf(1.0, v + 0.12)
			elif lx == 2 or ly == 2:
				v = minf(1.0, v + 0.05)
			elif lx == tile - 1 or ly == tile - 1:
				v *= 0.78
			# Äußerer Zierrahmen.
			if lx >= 10 and lx <= tile - 11 and ly >= 10 and ly <= tile - 11:
				if lx == 10 or ly == 10:
					v *= 0.80
				elif lx == 11 or ly == 11:
					v = minf(1.0, v + 0.07)
				elif lx == tile - 11 or ly == tile - 11:
					v = minf(1.0, v + 0.08)
			# Eingesetzte Zugangsplatte in der Mitte.
			if lx >= 34 and lx <= tile - 35 and ly >= 34 and ly <= tile - 35:
				v *= 0.96
				if lx == 34 or ly == 34:
					v = 0.50
				elif lx == 35 or ly == 35:
					v = minf(1.0, v + 0.08)
				elif lx == tile - 35 or ly == tile - 35:
					v *= 0.82
				if (lx == 40 or lx == tile - 41) and (ly == 40 or ly == tile - 41):
					v = 0.97
				# Griffmulde.
				if lx >= 56 and lx <= 72 and ly >= 58 and ly <= 70:
					v = 0.36 + 0.08 * _hash(lx, ly, seed_value + 3)
					if ly == 58:
						v = 0.62
			# Bolzen in den Ecken des Außenrahmens.
			if (lx == 6 or lx == tile - 7) and (ly == 6 or ly == tile - 7):
				v = 0.99
			# Einprägsame Kennleiste.
			if lx >= 18 and lx <= 58 and ly >= tile - 24 and ly <= tile - 20:
				v = 0.58 if (lx % 6) < 4 else 0.82
			if _hash(x / 2, y / 26 + 5, seed_value) > 0.93:
				v *= 0.91
			img.set_pixel(x, y, _gray(clampf(v, 0.18, 1.0)))
	return img


## Schwere Panzerplatten mit Kreuzfugen, Bolzen und Schrammen.
static func _armor_heavy(size: int) -> Image:
	var tile := 128
	var seed_value := 113
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		var row := int(float(y) / float(tile))
		var ly := y % tile
		for x in size:
			var col := int(float(x) / float(tile))
			var lx := x % tile
			var v := 0.80 + 0.09 * _hash(col, row, seed_value) + 0.06 * (_hash(x, y, seed_value + 5) - 0.5)
			if lx == 0 or ly == 0:
				v = 0.38
			elif lx == 1 or ly == 1:
				v = minf(1.0, v + 0.10)
			elif lx == tile - 1 or ly == tile - 1:
				v *= 0.76
			# Kreuzfuge in der Plattenmitte.
			if lx == tile / 2 or ly == tile / 2:
				v *= 0.62
			elif lx == tile / 2 + 1 or ly == tile / 2 + 1:
				v = minf(1.0, v + 0.07)
			# Schräge Schattenkante (Low-Poly-Facette).
			if lx >= 6 and lx <= tile - 7 and ly >= 6 and ly <= tile - 7 and (lx + ly) == 14:
				v = 0.55
			# Sechskant-Bolzen.
			for by in [12, tile / 2 + 12, tile - 13]:
				for bx in [12, tile - 13]:
					if absi(lx - bx) + absi(ly - by) <= 2:
						v = 0.99 if (lx - bx) + (ly - by) <= 0 else 0.58
			# Schrammen.
			if _hash(x / 2, y / 2, seed_value + 17) > 0.955:
				v *= 0.80
			if _hash(x / 3, y / 18 + 9, seed_value + 19) > 0.92:
				v *= 0.90
			img.set_pixel(x, y, _gray(clampf(v, 0.15, 1.0)))
	return img


## Riffelblech-Boden mit Plattenfugen, Rauten, Bolzen und Laufspuren.
static func _floor_tiles() -> Image:
	var size := 256
	var tile := 128
	var seed_value := 151
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		var row := int(float(y) / float(tile))
		var ly := y % tile
		for x in size:
			var xx := (x + (tile / 2 if (row & 1) == 1 else 0)) % size
			var col := int(float(xx) / float(tile))
			var lx := xx % tile
			var v := 0.80 + 0.09 * _hash(col, row, seed_value) + 0.05 * (_hash(x, y, seed_value + 3) - 0.5)
			if lx == 0 or ly == 0:
				v = 0.38
			elif lx <= 2 or ly <= 2:
				v = minf(1.0, v + 0.09)
			elif lx == tile - 1 or ly == tile - 1:
				v *= 0.80
			# Plattenecken-Bolzen.
			if (lx == 7 or lx == tile - 8) and (ly == 7 or ly == tile - 8):
				v = 0.98
			elif (lx == 7 or lx == tile - 8) and (ly == 8 or ly == tile - 7):
				v *= 0.86
			# Riffelblech-Rauten als flache Prägung (16er-Raster).
			var dx := absi(((lx - 8) % 16) - 8)
			var dy := absi(((ly - 8) % 16) - 8)
			if lx > 10 and lx < tile - 10 and ly > 10 and ly < tile - 10:
				if dx + dy <= 2:
					v = minf(1.0, v + 0.14)
				elif dx + dy <= 4:
					v = minf(1.0, v + 0.05)
				elif dx + dy == 7:
					v *= 0.93
			# Laufspuren und Kratzer.
			if _hash(x / 3 + 5, y / 24, seed_value) > 0.90:
				v *= 0.88
			if _hash(x / 4, y / 4, seed_value + 23) > 0.97:
				v *= 0.86
			img.set_pixel(x, y, _gray(clampf(v, 0.18, 1.0)))
	return img


## Gitterrost mit Stegen, Querbügeln und Bolzen.
static func _grate_tiles() -> Image:
	var size := 128
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var v := 0.84 + 0.08 * (_hash(x, y, 211) - 0.5)
			if (y % 32) == 0 or (x % 64) == 0:
				v = 0.38
			elif (y % 32) <= 2 or (x % 64) <= 2:
				v = minf(1.0, v + 0.10)
			elif (y % 32) == 31 or (x % 64) == 63:
				v *= 0.84
			elif (y % 8) == 0 and (x % 16) < 10:
				v *= 0.66
			elif (y % 32) == 4 and (x % 32) == 6:
				v = 0.98
			# Versetzte Querstege.
			if (x % 16) == 8 and ((y + 8) % 32) < 18 and ((y + 8) % 32) > 2:
				v = minf(1.0, v + 0.06)
			img.set_pixel(x, y, _gray(clampf(v, 0.16, 1.0)))
	return img


## Gebürstetes Metall mit Nuten, Nieten und Kanten.
static func _brushed(size: int, seed_value: int, vertical: bool) -> Image:
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var a := y if not vertical else x
			var b := x if not vertical else y
			var streak := 0.85 + 0.07 * _hash(int(float(b) / 3.0), a, seed_value)
			streak += 0.05 * _hash(a / 2, b / 8, seed_value + 5)
			streak += 0.035 * (_hash(x, y, seed_value + 13) - 0.5)
			var v := streak
			if (b % 64) == 0:
				v = 0.44
			elif (b % 64) == 1:
				v = minf(1.0, v + 0.10)
			elif (b % 64) == 2:
				v = minf(1.0, v + 0.04)
			elif (b % 64) == 63:
				v *= 0.82
			# Zusätzliche feine Nut.
			if (b % 64) == 32:
				v *= 0.78
			elif (b % 64) == 33:
				v = minf(1.0, v + 0.06)
			if (b % 64) == 7 or (b % 64) == 58:
				if (a % 16) == 6 or (a % 16) == 7:
					v = 0.99 if (a % 16) == 6 else 0.72
			# Kratzer längs der Bürstrichtung.
			if _hash(a / 5 + 11, b / 2, seed_value + 17) > 0.975:
				v *= 0.86
			img.set_pixel(x, y, _gray(clampf(v, 0.2, 1.0)))
	return img


## Stoff-Webung mit Köperbindung und Falten-Schattierung.
static func _fabric(size: int, seed_value: int) -> Image:
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var weave := 0.78 + 0.08 * float((x + y) % 4 < 2)
			weave += 0.05 * float((int(float(x) / 2.0) + int(float(y) / 2.0)) % 2)
			weave += 0.05 * (_hash(x, y, seed_value) - 0.5)
			if ((x + y) % 8) == 0:
				weave -= 0.05
			if (x % 16) == 0 and (y % 4) < 2:
				weave += 0.04
			if (y % 16) == 0 and (x % 4) < 2:
				weave += 0.035
			# Dezente senkrechte Falten.
			weave += 0.035 * sin(float(x) * TAU / 32.0 + 0.6 * sin(float(y) * 0.11))
			img.set_pixel(x, y, _gray(clampf(weave, 0.4, 1.0)))
	return img


## Helle Klonrüstung: Platten, Fugen, Abschürfungen, Schrammen, Schmutz.
static func _armor_white() -> Image:
	var size := 256
	var tile := 64
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var lx := x % tile
			var ly := y % tile
			var v := 0.90 + 0.055 * _hash(x / tile, y / tile, 301) + 0.035 * (_hash(x, y, 307) - 0.5)
			# Fugen mit Abschattung.
			if lx == 0 or ly == 0:
				v = 0.56
			elif lx == 1 or ly == 1:
				v = minf(1.0, v + 0.07)
			elif lx <= 3 or ly <= 3:
				v -= 0.08 * _hash(x, y, 311)
			elif lx == tile - 1 or ly == tile - 1:
				v *= 0.84
			# Innenrahmen-Andeutung.
			if (lx == 6 or lx == tile - 7) and ly > 6 and ly < tile - 7:
				v -= 0.035
			if (ly == 6 or ly == tile - 7) and lx > 6 and lx < tile - 7:
				v -= 0.035
			# Eck-Bolzen.
			if (lx == 8 or lx == tile - 9) and (ly == 8 or ly == tile - 9):
				v = 0.78
			elif (lx == 8 or lx == tile - 9) and (ly == 9 or ly == tile - 8):
				v *= 0.92
			# Schrammen und abgeplatzte Farbe.
			if _hash(x / 2, y / 2, 317) > 0.95:
				v *= 0.78
			if _hash(x / 5, y / 2, 331) > 0.972:
				v = 0.58 + 0.12 * _hash(x, y, 337)
			if _hash(x / 9, y / 9, 347) > 0.90 and (lx > 5 and lx < tile - 6 and ly > 5 and ly < tile - 6):
				v -= 0.045 * _hash(x, y, 349)
			# Schmutz zu den Fugen hin.
			var edge := mini(mini(lx, ly), mini(tile - 1 - lx, tile - 1 - ly))
			if edge < 7:
				v -= 0.035 * (1.0 - float(edge) / 7.0)
			img.set_pixel(x, y, _gray(clampf(v, 0.45, 1.0)))
	return img


## Leder der Stiefel/Handschuhe: Poren, Falten, Nähte.
static func _grain(size: int, seed_value: int, base: float) -> Image:
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var v := base + 0.11 * (_hash(x, y, seed_value) - 0.5)
			v += 0.055 * (_hash(int(float(x) / 3.0), int(float(y) / 3.0), seed_value + 9) - 0.5)
			# Geprägte Querfalten.
			var crease := sin(float(y) * 0.21 + 0.6 * sin(float(x) * 0.09 + float(seed_value)))
			if crease > 0.86:
				v -= 0.12
			elif crease < -0.9:
				v += 0.06
			# Nahtreihe.
			if (y % 32) == 15 and (x % 6) < 4:
				v += 0.14
			elif (y % 32) == 16:
				v -= 0.10
			if (x % 32) == 15 and (y % 6) < 3:
				v += 0.10
			img.set_pixel(x, y, _gray(clampf(v, 0.3, 1.0)))
	return img


## Display-Inhalt: Kopfzeile, Status, Datenzeilen, Diagramme, Raster, Scanlinien.
static func _screen(size: int, seed_value: int, chart: bool) -> Image:
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var v := 0.085
			if (y % 2) == 0:
				v += 0.035
			# Außenrahmen.
			if x < 4 or x >= size - 4 or y < 4 or y >= size - 4:
				v = 0.30
			elif x == 4 or y == 4:
				v = 0.55
			# Kopfzeile mit Titelbalken und Status-Pille.
			elif y >= 8 and y <= 27:
				v = 0.20
				if y == 8 or y == 27:
					v = 0.46
				if x >= 10 and x <= (58 + (seed_value % 9) * 5) and y >= 13 and y <= 21 and not (x % 17 == 0):
					v = 0.88
				if x >= size - 46 and x <= size - 12 and y >= 12 and y <= 23:
					v = 0.78 if (x + y + seed_value) % 6 < 3 else 0.36
			elif y == 31 or y == 32:
				v = 0.62
			# Linke Spalte: Datenzeilen.
			elif x >= 10 and x < int(size * 0.54) and y > 38 and y < size - 22:
				var row_i := int(float(y - 38) / 13.0)
				var ly := (y - 38) % 13
				if ly < 4:
					var cell := int(float(x - 10) / 8.0)
					if x < 22:
						# Aufzählungspunkt.
						if ly == 1 and x >= 11 and x <= 15:
							v = 0.82
						else:
							v = 0.20
					elif _hash(cell, row_i, seed_value) > 0.26:
						v = 0.62 + 0.26 * _hash(cell, row_i + 9, seed_value)
				elif ly == 8:
					v = 0.16
			# Rechte Spalte: Diagramm oder Schiffsraster.
			if x >= int(size * 0.57) and x < size - 10 and y > 38 and y < size - 22 and not (y >= 8 and y <= 27):
				if chart:
					# Balkendiagramm mit Achsen und Rasterlinien.
					var cx0 := int(size * 0.57)
					var cw := size - 10 - cx0
					var top := 46
					var bottom := size - 30
					if x == cx0 or y == bottom:
						v = 0.66
					elif y == top + (bottom - top) / 2 or y == top + (bottom - top) / 4 * 3:
						if x % 6 < 3:
							v = maxf(v, 0.26)
					else:
						var bar_w := 10
						var bi := int(float(x - cx0 - 2) / float(bar_w))
						var bx := (x - cx0 - 2) % bar_w
						var bh := 14 + int(96.0 * _hash(bi, 3, seed_value))
						if bx < bar_w - 3 and x > cx0 + 1:
							if y > bottom - bh and y < bottom:
								v = 0.80 if (y + bi) % 7 != 0 else 0.62
							elif y > bottom - bh - 2 and y <= bottom - bh:
								v = 0.50
				else:
					# Taktisches Raster mit Zielkreuz, Peilung und Signal.
					var cx0b := int(size * 0.57)
					var cw2 := size - 10 - cx0b
					var gx := x - cx0b
					var gy := y - 46
					var gh := size - 76
					if (gx % 20) == 0 or (gy % 20) == 0:
						v = maxf(v, 0.28)
					var center_x := cw2 / 2
					var center_y := gh / 2
					var ddx := gx - center_x
					var ddy := gy - center_y
					if absi(ddx) <= 1 and absi(ddy) < 26:
						v = 0.78
					if absi(ddy) <= 1 and absi(ddx) < 26:
						v = 0.78
					for ring_r in [22, 44]:
						var dist := absi(absi(ddx) + absi(ddy) - ring_r)
						if dist <= 1:
							v = 0.56
					if _hash(gx / 9, gy / 9, seed_value + 3) > 0.80 and absi(ddx) + absi(ddy) > 50:
						v = 0.72
			# Fußzeile mit Skala.
			if x >= 10 and x < size - 10 and (y == size - 10 or y == size - 11):
				v = 0.70 if (x % 12) < 7 else 0.28
			if x >= 10 and x < size - 10 and y == size - 16:
				v = maxf(v, 0.24)
			# Feine Rasterlinien.
			if x % 64 == 0 or y % 64 == 0:
				v = maxf(v, 0.22)
			# Scanlinien.
			if (y % 4) == 0:
				v *= 0.86
			# Leichtes Pixelrauschen.
			v += 0.03 * (_hash(x, y, seed_value + 77) - 0.5)
			img.set_pixel(x, y, _gray(clampf(v, 0.03, 1.0)))
	return img


## Hologramm-Scanlinien.
static func _holo(size: int) -> Image:
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var scan := 0.76 + 0.18 * (0.5 + 0.5 * sin(float(y) * 1.9))
			if (y % 6) == 0:
				scan = 0.99
			elif (y % 6) == 1:
				scan = 0.88
			var v := scan + 0.055 * (_hash(x, y, 401) - 0.5)
			if (x % 24) == 0:
				v = minf(1.0, v + 0.06)
			img.set_pixel(x, y, _gray(clampf(v, 0.5, 1.0)))
	return img


static func _noise2(px: float, py: float, period_x: int, seed_value: int) -> float:
	var x0 := int(floor(px))
	var y0 := int(floor(py))
	var tx := px - float(x0)
	var ty := py - float(y0)
	tx = tx * tx * (3.0 - 2.0 * tx)
	ty = ty * ty * (3.0 - 2.0 * ty)
	var xa := posmod(x0, period_x)
	var xb := posmod(x0 + 1, period_x)
	var a := _hash(xa, y0, seed_value)
	var b := _hash(xb, y0, seed_value)
	var c := _hash(xa, y0 + 1, seed_value)
	var d := _hash(xb, y0 + 1, seed_value)
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), ty)


static func _fbm(u: float, v: float, freq: int, seed_value: int, octaves: int) -> float:
	var total := 0.0
	var amp := 0.55
	var norm := 0.0
	var f := freq
	for o in octaves:
		total += _noise2(u * float(f), v * float(f), f, seed_value + o * 13) * amp
		norm += amp
		amp *= 0.5
		f *= 2
	return total / maxf(norm, 0.001)


static func _planet_hoth(w: int, h: int) -> Image:
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		var v := (float(y) + 0.5) / float(h)
		var lat := absf(v - 0.5) * 2.0
		for x in w:
			var u := (float(x) + 0.5) / float(w)
			var n1 := _fbm(u, v, 6, 11, 3)
			var n2 := _fbm(u, v, 12, 37, 2)
			var n3 := _fbm(u, v, 20, 73, 2)
			var col := Color(0.76, 0.85, 0.94).lerp(Color(0.90, 0.95, 1.0), clampf((lat - 0.15) / 0.6, 0.0, 1.0))
			if n1 < 0.45:
				var t := clampf((0.45 - n1) / 0.16, 0.0, 1.0)
				col = col.lerp(Color(0.13, 0.28, 0.52), t * 0.88)
			elif n1 > 0.60:
				var t2 := clampf((n1 - 0.60) / 0.18, 0.0, 1.0)
				col = col.lerp(Color(0.96, 0.985, 1.0), t2 * 0.82)
			# Eishöhenzüge als helle Grate und dunkle Täler.
			var ridge := 1.0 - absf(n2 * 2.0 - 1.0)
			if ridge > 0.70 and lat < 0.86:
				var rt := (ridge - 0.70) / 0.30
				col = col.lerp(Color(0.58, 0.72, 0.88), rt * 0.40)
				if rt > 0.72:
					col = col.lerp(Color(0.97, 0.99, 1.0), 0.55)
			# Gletscherspalten.
			if n2 < 0.32 and lat < 0.80:
				col = col.lerp(Color(0.10, 0.22, 0.42), clampf((0.32 - n2) / 0.12, 0.0, 1.0) * 0.55)
			var cloud := clampf((n3 - 0.57) / 0.24, 0.0, 1.0)
			col = col.lerp(Color(0.97, 0.99, 1.0), cloud * 0.40)
			var cap := smoothstep(0.80, 0.94, lat)
			col = col.lerp(Color(0.95, 0.975, 1.0), cap)
			# Feines Korn.
			var grain := (_hash(x, y, 131) - 0.5) * 0.035
			col = Color(clampf(col.r + grain, 0.0, 1.0), clampf(col.g + grain, 0.0, 1.0), clampf(col.b + grain, 0.0, 1.0))
			img.set_pixel(x, y, col)
	return img


## Wüstenplanet: Sanddünen, Canyons, Polkappen.
static func _planet_desert(w: int, h: int) -> Image:
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		var v := (float(y) + 0.5) / float(h)
		var lat := absf(v - 0.5) * 2.0
		for x in w:
			var u := (float(x) + 0.5) / float(w)
			var n1 := _fbm(u, v, 5, 211, 3)
			var n2 := _fbm(u, v, 14, 233, 2)
			var col := Color(0.82, 0.62, 0.36).lerp(Color(0.92, 0.78, 0.52), clampf(n1 * 1.3, 0.0, 1.0))
			# Dünenbänder.
			var dune := sin((u * 9.0 + n1 * 3.0 + v * 4.0) * TAU) * 0.5 + 0.5
			col = col.lerp(Color(0.66, 0.44, 0.24), dune * 0.32)
			if n2 < 0.36:
				col = col.lerp(Color(0.42, 0.26, 0.16), clampf((0.36 - n2) / 0.14, 0.0, 1.0) * 0.8)
			if n1 > 0.64:
				col = col.lerp(Color(0.97, 0.88, 0.68), clampf((n1 - 0.64) / 0.2, 0.0, 1.0) * 0.6)
			var cap := smoothstep(0.84, 0.96, lat)
			col = col.lerp(Color(0.94, 0.91, 0.86), cap * 0.8)
			var grain := (_hash(x, y, 251) - 0.5) * 0.04
			col = Color(clampf(col.r + grain, 0.0, 1.0), clampf(col.g + grain, 0.0, 1.0), clampf(col.b + grain, 0.0, 1.0))
			img.set_pixel(x, y, col)
	return img


## Ozeanplanet mit grünen Kontinenten, Wolken und Polkappen.
static func _planet_verdant(w: int, h: int) -> Image:
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		var v := (float(y) + 0.5) / float(h)
		var lat := absf(v - 0.5) * 2.0
		for x in w:
			var u := (float(x) + 0.5) / float(w)
			var n1 := _fbm(u, v, 5, 311, 3)
			var n2 := _fbm(u, v, 16, 337, 2)
			var col := Color(0.10, 0.34, 0.56).lerp(Color(0.16, 0.48, 0.68), clampf(n1, 0.0, 1.0))
			if n1 > 0.50:
				var land := clampf((n1 - 0.50) / 0.14, 0.0, 1.0)
				col = col.lerp(Color(0.26, 0.50, 0.24), land)
				col = col.lerp(Color(0.42, 0.60, 0.28), clampf((n1 - 0.62) / 0.16, 0.0, 1.0) * 0.7)
				if n1 > 0.70:
					col = col.lerp(Color(0.66, 0.62, 0.48), clampf((n1 - 0.70) / 0.12, 0.0, 1.0) * 0.6)
			# Wolkenwirbel.
			var cloud := clampf((n2 - 0.54) / 0.22, 0.0, 1.0)
			col = col.lerp(Color(0.95, 0.97, 1.0), cloud * 0.62)
			var cap := smoothstep(0.84, 0.96, lat)
			col = col.lerp(Color(0.93, 0.96, 1.0), cap)
			var grain := (_hash(x, y, 353) - 0.5) * 0.04
			col = Color(clampf(col.r + grain, 0.0, 1.0), clampf(col.g + grain, 0.0, 1.0), clampf(col.b + grain, 0.0, 1.0))
			img.set_pixel(x, y, col)
	return img


## Gasriese mit Bändern und Sturmflecken.
static func _planet_gas(w: int, h: int) -> Image:
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		var v := (float(y) + 0.5) / float(h)
		var lat := absf(v - 0.5) * 2.0
		for x in w:
			var u := (float(x) + 0.5) / float(w)
			var warp := _fbm(u, v, 6, 401, 2) * 0.10
			var band := sin((v + warp) * 26.0) * 0.5 + 0.5
			var col := Color(0.36, 0.52, 0.68).lerp(Color(0.68, 0.78, 0.86), band)
			col = col.lerp(Color(0.78, 0.62, 0.46), clampf(sin((v + warp * 2.0) * 11.0 + 1.3) * 0.5 + 0.5, 0.0, 1.0) * 0.45)
			# Großer Sturm.
			var dx := (u - 0.68) * 2.2
			var dy := (v - 0.60) * 4.2
			var dd := sqrt(dx * dx + dy * dy)
			if dd < 0.24:
				col = col.lerp(Color(0.82, 0.52, 0.34), (1.0 - dd / 0.24) * 0.85)
			col = col.lerp(Color(0.24, 0.34, 0.50), smoothstep(0.82, 0.97, lat) * 0.65)
			var grain := (_hash(x, y, 421) - 0.5) * 0.04
			col = Color(clampf(col.r + grain, 0.0, 1.0), clampf(col.g + grain, 0.0, 1.0), clampf(col.b + grain, 0.0, 1.0))
			img.set_pixel(x, y, col)
	return img


## Venator-Außenhaut: große Plattenbahnen mit Grabenlinien, Luken und viel Kleinkram.
static func _ship_panels(size: int, tile: int, seed_value: int, stagger: bool, grain: float, seam: float) -> Image:
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		var row := int(float(y) / float(tile))
		var ly := y % tile
		for x in size:
			var xx := x
			if stagger and (row & 1) == 1:
				xx = (x + tile / 2) % size
			var col := int(float(xx) / float(tile))
			var lx := xx % tile
			var v := 0.82 + 0.10 * _hash(col, row, seed_value) + grain * (_hash(x, y, seed_value + 7) - 0.5) * 2.0
			if lx == 0 or ly == 0:
				v = seam
			elif lx == 1 or ly == 1:
				v = minf(1.0, v + 0.10)
			elif lx == tile - 1 or ly == tile - 1:
				v *= 0.78
			# Grabenlinie (Trench) entlang der Plattenmitte.
			if ly == tile / 2:
				v = 0.34
			elif ly == tile / 2 + 1:
				v = minf(1.0, v + 0.10)
			elif ly == tile / 2 + 2:
				v *= 0.86
			# Kleine Wartungsluken und Lüftungsgitter.
			var hval := _hash(col, row, seed_value + 53)
			if hval > 0.55 and ly > tile / 2 + 5 and ly < tile - 6 and lx > 8 and lx < tile - 9:
				var mx := (lx - 8) % 22
				var my := (ly - (tile / 2 + 5)) % 14
				if mx == 0 or my == 0:
					v *= 0.66
				elif mx < 11 and my < 8 and _hash(lx / 22 + col * 7, ly / 14 + row * 5, seed_value + 61) > 0.45:
					v = 0.88
			elif hval < 0.28 and ly > 8 and ly < tile / 2 - 6 and lx > 10 and lx < tile - 11:
				# Lüftungsschlitze oberhalb des Grabens.
				if (ly % 5) == 0 or (ly % 5) == 1:
					v = 0.26
				elif (ly % 5) == 2:
					v = minf(1.0, v + 0.09)
				if lx == 10 or lx == tile - 11:
					v = 0.56
			# Nietenbänder.
			if (lx == 5 or lx == tile - 6) and (ly % 16) == 7:
				v = 0.98
			# Lange Gebrauchsspuren.
			if _hash(x / 2, y / 26 + 17, seed_value) > 0.92:
				v *= 0.90
			img.set_pixel(x, y, _gray(clampf(v, 0.16, 1.0)))
	return img
