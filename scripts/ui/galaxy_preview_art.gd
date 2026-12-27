class_name GalaxyPreviewArt
extends RefCounted
## Prozedurale Vorschau-Helfer (Planetengrafik und Kartenkarten-Vorschau als Rueckfall,
## falls keine echte Levelaufnahme unter assets/galaxy/previews/ liegt).
## Aus der frueheren Kampagnenansicht uebernommen; enthaelt keine Menue-Logik.

static var _planet_textures: Dictionary = {}
static var _map_textures: Dictionary = {}
static var _prewarm_group: int = -1
static var _prewarm_done: bool = false
static var _prewarm_jobs: Array = []
static var _prewarm_images: Array = []

static func start_prewarm() -> void:
	if _prewarm_group >= 0 or _prewarm_done:
		return
	var pending: Array = []
	for def in CampaignData.planets():
		var kind := str(def.get("icon_kind", def.get("biome", "ice")))
		var key := "%s:%d" % [kind, int(def["seed"])]
		if not _planet_textures.has(key):
			pending.append({"cache": "planet", "key": key, "kind": kind, "seed": int(def["seed"])})
	for def in CampaignData.levels_for(CampaignData.DEFAULT_PLANET_ID):
		var map_key := "%s:%s" % [str(def["id"]), "ice"]
		if not _map_textures.has(map_key):
			pending.append({"cache": "map", "key": map_key, "def": def, "kind": "ice"})
	if pending.is_empty():
		_prewarm_done = true
		return
	var images: Array = []
	images.resize(pending.size())
	_prewarm_jobs = pending
	_prewarm_images = images
	var accent: Color = GameData.tower_color("clone_trooper")
	var runner := func(index: int) -> void:
		var job: Dictionary = pending[index]
		if str(job["cache"]) == "planet":
			images[index] = _build_planet_image(str(job["kind"]), int(job["seed"]))
		else:
			images[index] = _build_map_image(job["def"], str(job["kind"]), accent)
	_prewarm_group = WorkerThreadPool.add_group_task(runner, pending.size(), -1, false, "campaign_textures")


## Holt fertige Hintergrund-Bilder ab und legt sie als Texturen in den Zwischenspeicher.
## wait = true wartet, bis alle Bilder fertig sind.
## Bricht eine laufende Vorab-Berechnung sauber ab (beim Verlassen des Szenenbaums).
static func cancel_prewarm() -> void:
	if _prewarm_group >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_prewarm_group)
		_prewarm_group = -1
		_prewarm_jobs = []
		_prewarm_images = []
		_prewarm_done = true


static func finish_prewarm(wait: bool) -> void:
	if _prewarm_group < 0:
		return
	if wait:
		WorkerThreadPool.wait_for_group_task_completion(_prewarm_group)
	elif not WorkerThreadPool.is_group_task_completed(_prewarm_group):
		return
	else:
		WorkerThreadPool.wait_for_group_task_completion(_prewarm_group)
	_prewarm_group = -1
	for i in _prewarm_jobs.size():
		var job: Dictionary = _prewarm_jobs[i]
		var img: Image = _prewarm_images[i] as Image
		if img == null:
			continue
		var tex := ImageTexture.create_from_image(img)
		if str(job["cache"]) == "planet":
			if not _planet_textures.has(job["key"]):
				_planet_textures[job["key"]] = tex
		elif not _map_textures.has(job["key"]):
			_map_textures[job["key"]] = tex
	_prewarm_jobs = []
	_prewarm_images = []
	_prewarm_done = true


## Erzeugt (oder holt aus dem Zwischenspeicher) das Bild eines Planeten.
static func planet_texture(kind: String, seed_value: int) -> ImageTexture:
	var key := "%s:%d" % [kind, seed_value]
	if _planet_textures.has(key):
		return _planet_textures[key]
	if _prewarm_group >= 0:
		finish_prewarm(true)
		if _planet_textures.has(key):
			return _planet_textures[key]
	var tex := ImageTexture.create_from_image(_build_planet_image(kind, seed_value))
	_planet_textures[key] = tex
	return tex


const PLANET_GEO := preload("res://scripts/world/hoth_geometry.gd")


## Low-Poly-Planet als echte facettierte Kugel: Ein unterteilter Ikosaeder (320 gleich
## große Dreiecke) wird mit flachen Farbton-Facetten, harter Tag-/Nacht-Stufe,
## Atmosphärenrand und weichem Lichthof gezeichnet. Kein Pixel- oder Kachelmuster.
static func _build_planet_image(kind: String, seed_value: int) -> Image:
	var n := 120
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var light := Vector3(-0.48, 0.44, 0.76).normalized()
	var light2 := Vector2(light.x, light.y).normalized()
	var atmosphere := _atmosphere(kind)
	var center := Vector2(float(n) * 0.5, float(n) * 0.5)
	var radius := float(n) * 0.43
	# Weicher Lichthof hinter dem Planeten.
	for py in n:
		for px in n:
			var d := Vector2(float(px) + 0.5, float(py) + 0.5).distance_to(center) / radius
			if d > 1.0 and d < 1.14:
				var halo := 1.0 - (d - 1.0) / 0.14
				img.set_pixel(px, py, Color(atmosphere.r, atmosphere.g, atmosphere.b, 0.26 * halo * halo))
	# Facetten sammeln (nur die sichtbare Seite, nach Tiefe sortiert → vorn zuletzt).
	var tris := PLANET_GEO.icosphere_triangles(2)
	var seed_f := float(seed_value) * 0.37
	var facets: Array = []
	for i in range(0, tris.size(), 3):
		var a: Vector3 = tris[i]
		var b: Vector3 = tris[i + 1]
		var c: Vector3 = tris[i + 2]
		var cen := (a + b + c).normalized()
		if cen.z < -0.40:
			continue
		var nrm := (b - a).cross(c - a).normalized()
		if nrm.dot(cen) < 0.0:
			nrm = -nrm
		facets.append({"a": a, "b": b, "c": c, "cen": cen, "n": nrm, "depth": cen.z})
	facets.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["depth"]) < float(y["depth"]))
	for f in facets:
		var cen: Vector3 = f["cen"]
		var nrm: Vector3 = f["n"]
		var h := _hash(cen.x * 71.0 + cen.y * 37.0, cen.z * 53.0, seed_f)
		var h2 := _hash(cen.x * 97.0 - cen.y * 29.0, cen.z * 61.0 + 5.0, seed_f + 9.7)
		var base := _planet_surface(kind, cen, h, h2)
		var ndl := nrm.dot(light)
		var day := smoothstep(-0.16, 0.22, ndl)
		var shade := 0.10 + 0.90 * day
		var col := Color(
			clampf(base.r * shade + 0.035, 0.0, 1.0),
			clampf(base.g * shade + 0.045, 0.0, 1.0),
			clampf(base.b * shade + 0.065, 0.0, 1.0),
			1.0)
		var a2: Vector3 = f["a"]
		var b2: Vector3 = f["b"]
		var c2: Vector3 = f["c"]
		_fill_triangle(img,
			center + Vector2(a2.x, -a2.y) * radius,
			center + Vector2(b2.x, -b2.y) * radius,
			center + Vector2(c2.x, -c2.y) * radius, col)
	# Atmosphärenrand: die äußersten Pixel zur Tagseite hin zum Typ-Himmelston aufhellen.
	var r_in := radius * 0.935
	for py in n:
		for px in n:
			var dx := float(px) + 0.5 - center.x
			var dy := float(py) + 0.5 - center.y
			var dist := sqrt(dx * dx + dy * dy)
			if dist >= r_in and dist <= radius + 0.75:
				var old := img.get_pixel(px, py)
				if old.a > 0.5:
					var rim := clampf((dist - r_in) / (radius - r_in), 0.0, 1.0) * 0.42
					var lit := clampf(0.45 + 0.55 * Vector2(dx, -dy).normalized().dot(light2), 0.0, 1.0)
					img.set_pixel(px, py, old.lerp(atmosphere, rim * lit))
	return img


## Erzeugt (oder holt aus dem Zwischenspeicher) die Vorschau einer Karte.
## Echo Base zeigt den echten Pfad der Hoth-Karte, die gesperrten Karten haben eigene Wege.
static func map_texture(def: Dictionary, planet_kind: String, accent: Color) -> ImageTexture:
	var key := "%s:%s" % [str(def["id"]), planet_kind]
	if _map_textures.has(key):
		return _map_textures[key]
	if _prewarm_group >= 0:
		finish_prewarm(true)
		if _map_textures.has(key):
			return _map_textures[key]
	var tex := ImageTexture.create_from_image(_build_map_image(def, planet_kind, accent))
	_map_textures[key] = tex
	return tex


## Low-Poly-Kartenvorschau: flache Geländefläche, einzelne Dreiecksberge und -schollen
## mit Lichtkante, klare Straße mit dunklem Rand und eine achteckige Basis-Markierung.
static func _build_map_image(def: Dictionary, planet_kind: String, accent: Color) -> Image:
	var w := 300
	var h := 96
	var theme := str(def.get("preview_theme", "outpost"))
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.78, 0.86, 0.95))
	_paint_preview_backdrop(img, theme, int(def.get("seed", 1)))
	# Alle Routen des Levels mit ihrer jeweiligen Kennfarbe zeichnen.
	for route_entry in _map_routes(def):
		_draw_map_path(img, route_entry["points"], Color(0.07, 0.10, 0.16), route_entry["color"], 0.88)
	# Basis-Markierung an der echten Base-Position.
	var level_def := HothLevels.get_level(str(def.get("id", "")))
	var base_pos: Vector3 = level_def.get("base_position", Vector3(14.4, 0.0, 3.5))
	var base_uv := _world_to_uv(Vector2(base_pos.x, base_pos.z))
	var base_px := Vector2(base_uv.x * float(w), base_uv.y * float(h))
	_stamp(img, base_px, 7.5, Color(0.08, 0.12, 0.18))
	_stamp(img, base_px, 5.2, accent)
	_stamp(img, base_px, 2.4, Color(0.92, 0.96, 1.0))
	# Klare Randstufe (Vignette als harte Kante).
	for y in h:
		for x in w:
			var edge := minf(minf(float(x), float(w - 1 - x)) / 6.0, minf(float(y), float(h - 1 - y)) / 5.0)
			if edge < 1.0:
				img.set_pixel(x, y, img.get_pixel(x, y).darkened((1.0 - edge) * 0.28))
	return img


static func _fill_uv_rect(img: Image, r: Rect2, color: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var x0 := clampi(int(r.position.x * w), 0, w - 1)
	var x1 := clampi(int(r.end.x * w), 0, w - 1)
	var y0 := clampi(int(r.position.y * h), 0, h - 1)
	var y1 := clampi(int(r.end.y * h), 0, h - 1)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			img.set_pixel(x, y, color)


static func _tri_uv(img: Image, a: Vector2, b: Vector2, c: Vector2, color: Color) -> void:
	var w := float(img.get_width())
	var h := float(img.get_height())
	_fill_triangle(img, Vector2(a.x * w, a.y * h), Vector2(b.x * w, b.y * h), Vector2(c.x * w, c.y * h), color)


static func _line_uv(img: Image, a: Vector2, b: Vector2, color: Color, radius: float = 1.0) -> void:
	var w := float(img.get_width())
	var h := float(img.get_height())
	var pa := Vector2(a.x * w, a.y * h)
	var pb := Vector2(b.x * w, b.y * h)
	var n := (pb - pa).normalized().orthogonal() * radius
	_fill_triangle(img, pa + n, pb + n, pb - n, color)
	_fill_triangle(img, pa + n, pb - n, pa - n, color)


## Malt eine niveauspezifische Kartensilhouette (deutlich unterscheidbare Vorschau).
static func _paint_preview_backdrop(img: Image, theme: String, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 1931 + 7
	match theme:
		"canyon":
			img.fill(Color(0.74, 0.82, 0.92))
			# Eisige Schluchtwände oben und unten, heller Schneeboden in der Mitte.
			for side in [0, 1]:
				var base_y := 0.0 if side == 0 else 1.0
				var dir := 1.0 if side == 0 else -1.0
				for i in 13:
					var x := float(i) / 13.0
					var step := rng.randf_range(0.22, 0.36)
					var tone := rng.randf_range(0.0, 1.0)
					var rock := Color(0.26, 0.34, 0.48).lerp(Color(0.46, 0.56, 0.70), tone)
					_tri_uv(img, Vector2(x, base_y), Vector2(x + 0.11, base_y), Vector2(x + 0.055, base_y + dir * step), rock)
					_tri_uv(img, Vector2(x + 0.045, base_y + dir * step * 0.62), Vector2(x + 0.10, base_y + dir * step * 0.96), Vector2(x + 0.08, base_y + dir * step * 0.45), Color(0.62, 0.76, 0.92))
			# Schmale Schneebrücke in der Mitte.
			_tri_uv(img, Vector2(0.20, 0.50), Vector2(0.42, 0.44), Vector2(0.62, 0.53), Color(0.88, 0.93, 0.98))
			_tri_uv(img, Vector2(0.54, 0.51), Vector2(0.76, 0.44), Vector2(0.88, 0.52), Color(0.82, 0.89, 0.96))
			_fill_uv_rect(img, Rect2(0.49, 0.30, 0.10, 0.16), Color(0.44, 0.52, 0.64))
			_fill_uv_rect(img, Rect2(0.50, 0.31, 0.08, 0.035), Color(0.90, 0.94, 0.99))
		"lake":
			img.fill(Color(0.84, 0.90, 0.97))
			# Große gefrorene Seefläche mit hellem Rand.
			for y in img.get_height():
				for x in img.get_width():
					var u := (float(x) / float(img.get_width()) - 0.50) / 0.455
					var v := (float(y) / float(img.get_height()) - 0.50) / 0.42
					var d := u * u + v * v
					if d <= 1.0:
						var col := Color(0.47, 0.72, 0.93).lerp(Color(0.62, 0.84, 0.98), clampf(1.0 - d, 0.0, 1.0) * 0.6)
						if d > 0.86:
							col = Color(0.82, 0.92, 0.99)
						img.set_pixel(x, y, col)
			# Eisrisse und kleine Inseln.
			for i in 9:
				var a := Vector2(rng.randf_range(0.18, 0.72), rng.randf_range(0.22, 0.78))
				var b := a + Vector2(rng.randf_range(0.06, 0.16), rng.randf_range(-0.10, 0.10))
				var c := b + Vector2(rng.randf_range(-0.02, 0.07), rng.randf_range(-0.10, 0.10))
				_line_uv(img, a, b, Color(0.32, 0.56, 0.78), 0.75)
				_line_uv(img, b, c, Color(0.36, 0.60, 0.82), 0.6)
			for i in 4:
				var p := Vector2(rng.randf_range(0.26, 0.70), rng.randf_range(0.30, 0.70))
				_tri_uv(img, p + Vector2(-0.035, 0.03), p + Vector2(0.02, 0.045), p + Vector2(-0.005, -0.05), Color(0.55, 0.70, 0.86))
				_tri_uv(img, p + Vector2(-0.012, 0.02), p + Vector2(0.02, 0.035), p + Vector2(0.0, -0.035), Color(0.92, 0.96, 1.0))
			# Gebirgskulisse am oberen Rand.
			for i in 8:
				var x := float(i) / 8.0
				var hh := rng.randf_range(0.10, 0.20)
				_tri_uv(img, Vector2(x, 0.0), Vector2(x + 0.14, 0.0), Vector2(x + 0.07, hh), Color(0.62, 0.72, 0.88))
				_tri_uv(img, Vector2(x + 0.055, hh * 0.72), Vector2(x + 0.105, 0.01), Vector2(x + 0.07, hh), Color(0.90, 0.95, 1.0))
		"industrial":
			img.fill(Color(0.64, 0.70, 0.78))
			# Metallplattformen mit Fugen.
			_fill_uv_rect(img, Rect2(0.03, 0.30, 0.94, 0.40), Color(0.44, 0.50, 0.59))
			for i in 9:
				_fill_uv_rect(img, Rect2(0.03 + float(i) * 0.105, 0.30, 0.008, 0.40), Color(0.34, 0.40, 0.49))
			_fill_uv_rect(img, Rect2(0.03, 0.30, 0.94, 0.018), Color(0.80, 0.86, 0.93))
			# Hallen, Tanks, Schornsteine, Rohrbrücke.
			var buildings := [Rect2(0.07, 0.10, 0.18, 0.22), Rect2(0.31, 0.08, 0.13, 0.18), Rect2(0.52, 0.62, 0.22, 0.25), Rect2(0.79, 0.34, 0.15, 0.36), Rect2(0.08, 0.68, 0.18, 0.22)]
			for i in buildings.size():
				var r: Rect2 = buildings[i]
				_fill_uv_rect(img, r, Color(0.36, 0.42, 0.52).lerp(Color(0.50, 0.46, 0.44), float(i % 2) * 0.5))
				_fill_uv_rect(img, Rect2(r.position.x, r.position.y, r.size.x, r.size.y * 0.20), Color(0.88, 0.93, 0.98))
				for k in 3:
					_fill_uv_rect(img, Rect2(r.position.x + 0.03 + float(k) * r.size.x * 0.30, r.position.y + r.size.y * 0.48, r.size.x * 0.16, 0.035), Color(1.0, 0.62, 0.30))
			_line_uv(img, Vector2(0.0, 0.36), Vector2(1.0, 0.36), Color(0.62, 0.42, 0.30), 2.0)
			for i in 4:
				_tri_uv(img, Vector2(0.88 + float(i) * 0.028, 0.06), Vector2(0.905 + float(i) * 0.028, 0.06), Vector2(0.892 + float(i) * 0.028, 0.28), Color(0.42, 0.48, 0.56))
		"ridge":
			img.fill(Color(0.80, 0.88, 0.96))
			# Zerklüftete Gebirgszüge oben und unten mit hellem Pass dazwischen.
			for side in [0, 1]:
				var base_y := 0.0 if side == 0 else 1.0
				var dir := 1.0 if side == 0 else -1.0
				var row_count := 11
				for layer in 2:
					for i in row_count:
						var x := float(i) / float(row_count) - 0.02
						var peak := (0.22 if layer == 0 else 0.36) + rng.randf_range(0.0, 0.10)
						var col := Color(0.30, 0.40, 0.56).lerp(Color(0.52, 0.64, 0.80), float(layer) * 0.55 + rng.randf() * 0.2)
						_tri_uv(img, Vector2(x, base_y), Vector2(x + 0.14, base_y), Vector2(x + 0.065, base_y + dir * peak), col)
						_tri_uv(img, Vector2(x + 0.045, base_y + dir * peak * 0.62), Vector2(x + 0.098, base_y + dir * peak * 0.86), Vector2(x + 0.068, base_y + dir * peak * 0.32), Color(0.92, 0.96, 1.0))
			_tri_uv(img, Vector2(0.34, 0.56), Vector2(0.60, 0.42), Vector2(0.74, 0.56), Color(0.92, 0.96, 1.0))
			_tri_uv(img, Vector2(0.12, 0.54), Vector2(0.34, 0.46), Vector2(0.42, 0.58), Color(0.86, 0.92, 0.98))
		"fortress":
			img.fill(Color(0.23, 0.31, 0.45))
			# Gewaltige Gletscherwände im Hintergrund.
			for side in [0, 1]:
				var base_y := 0.0 if side == 0 else 1.0
				var dir := 1.0 if side == 0 else -1.0
				for i in 12:
					var x := float(i) / 12.0
					var peak := rng.randf_range(0.18, 0.32)
					_tri_uv(img, Vector2(x, base_y), Vector2(x + 0.12, base_y), Vector2(x + 0.06, base_y + dir * peak), Color(0.38, 0.52, 0.72).lerp(Color(0.62, 0.80, 0.96), rng.randf() * 0.5))
					_tri_uv(img, Vector2(x + 0.04, base_y + dir * peak * 0.65), Vector2(x + 0.09, base_y + dir * peak * 0.8), Vector2(x + 0.06, base_y + dir * peak * 0.4), Color(0.86, 0.94, 1.0))
			# Festungsmauern mit Zinnen oben und unten.
			for side in [0, 1]:
				var y0 := 0.60 if side == 0 else 0.82
				_fill_uv_rect(img, Rect2(0.02, y0, 0.96, 0.085), Color(0.42, 0.50, 0.62))
				_fill_uv_rect(img, Rect2(0.02, y0, 0.96, 0.018), Color(0.86, 0.92, 0.98))
				for i in 20:
					_fill_uv_rect(img, Rect2(0.03 + float(i) * 0.048, y0 - 0.028 if side == 0 else y0 + 0.085, 0.024, 0.03), Color(0.48, 0.56, 0.68))
			# Zentrales Festungszentrum (Turm + Bastion) auf der Ostseite.
			_fill_uv_rect(img, Rect2(0.80, 0.50, 0.10, 0.22), Color(0.46, 0.54, 0.66))
			_tri_uv(img, Vector2(0.78, 0.50), Vector2(0.92, 0.50), Vector2(0.85, 0.34), Color(0.54, 0.62, 0.74))
			_fill_uv_rect(img, Rect2(0.835, 0.38, 0.03, 0.10), Color(0.34, 0.42, 0.54))
			_fill_uv_rect(img, Rect2(0.80, 0.50, 0.10, 0.018), Color(0.88, 0.94, 1.0))
			for i in 4:
				_fill_uv_rect(img, Rect2(0.815 + float(i) * 0.022, 0.56, 0.012, 0.045), Color(0.45, 0.80, 1.0))
			for i in 3:
				var tx := 0.18 + float(i) * 0.24
				_fill_uv_rect(img, Rect2(tx, 0.42, 0.045, 0.24), Color(0.40, 0.48, 0.60))
				_fill_uv_rect(img, Rect2(tx, 0.42, 0.045, 0.03), Color(0.86, 0.92, 0.98))
				_fill_uv_rect(img, Rect2(tx + 0.012, 0.55, 0.02, 0.05), Color(0.45, 0.80, 1.0))
		_:
			# "outpost": Echo-Base-Vorfeld mit Schneeflächen, Felsen und Außenposten.
			img.fill(Color(0.82, 0.88, 0.96))
			for i in 8:
				var cx := rng.randf_range(0.05, 0.95)
				var cy := rng.randf_range(0.12, 0.90)
				var r := rng.randf_range(0.05, 0.11)
				_tri_uv(img, Vector2(cx - r, cy + r * 0.35), Vector2(cx + r, cy + r * 0.25), Vector2(cx + r * 0.1, cy - r * 0.5), Color(0.90, 0.95, 1.0))
				_tri_uv(img, Vector2(cx - r * 0.7, cy + r * 0.35), Vector2(cx + r * 0.8, cy + r * 0.3), Vector2(cx - r * 0.1, cy + r * 0.55), Color(0.72, 0.82, 0.93))
			# Felsgipfel und Eiszacken am Rand.
			for i in 10:
				var top := i < 6
				var cx := rng.randf_range(0.04, 0.94)
				var cy := rng.randf_range(0.04, 0.26) if top else rng.randf_range(0.76, 0.94)
				var rr := rng.randf_range(0.025, 0.055)
				_tri_uv(img, Vector2(cx - rr, cy + rr * 0.7), Vector2(cx + rr, cy + rr * 0.6), Vector2(cx, cy - rr * 1.1), Color(0.40, 0.50, 0.66))
				_tri_uv(img, Vector2(cx - rr * 0.25, cy + rr * 0.1), Vector2(cx + rr * 0.35, cy + rr * 0.15), Vector2(cx, cy - rr * 1.1), Color(0.88, 0.94, 1.0))
			# Kleine Außenposten (Relais + Generator).
			_fill_uv_rect(img, Rect2(0.09, 0.66, 0.075, 0.11), Color(0.42, 0.50, 0.60))
			_fill_uv_rect(img, Rect2(0.09, 0.66, 0.075, 0.03), Color(0.90, 0.95, 1.0))
			_fill_uv_rect(img, Rect2(0.125, 0.55, 0.006, 0.11), Color(0.62, 0.70, 0.80))
			_fill_uv_rect(img, Rect2(0.118, 0.545, 0.02, 0.02), Color(1.0, 0.68, 0.36))
			_fill_uv_rect(img, Rect2(0.66, 0.78, 0.085, 0.09), Color(0.44, 0.52, 0.62))
			_fill_uv_rect(img, Rect2(0.66, 0.78, 0.085, 0.025), Color(0.90, 0.95, 1.0))
			for k in 3:
				_fill_uv_rect(img, Rect2(0.675 + float(k) * 0.02, 0.82, 0.012, 0.035), Color(1.0, 0.68, 0.36))


## Füllt ein Dreieck mit einer festen Farbe (harte Kante, kein Weichzeichnen).
static func _fill_triangle(img: Image, a: Vector2, b: Vector2, c: Vector2, color: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var x0 := clampi(int(floorf(minf(a.x, minf(b.x, c.x)))), 0, w - 1)
	var x1 := clampi(int(ceilf(maxf(a.x, maxf(b.x, c.x)))), 0, w - 1)
	var y0 := clampi(int(floorf(minf(a.y, minf(b.y, c.y)))), 0, h - 1)
	var y1 := clampi(int(ceilf(maxf(a.y, maxf(b.y, c.y)))), 0, h - 1)
	var ab := b - a
	var bc := c - b
	var ca := a - c
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var w0 := ab.x * (p.y - a.y) - ab.y * (p.x - a.x)
			var w1 := bc.x * (p.y - b.y) - bc.y * (p.x - b.x)
			var w2 := ca.x * (p.y - c.y) - ca.y * (p.x - c.x)
			if (w0 >= 0.0 and w1 >= 0.0 and w2 >= 0.0) or (w0 <= 0.0 and w1 <= 0.0 and w2 <= 0.0):
				img.set_pixel(x, y, color)


static func _atmosphere(kind: String) -> Color:
	match kind:
		"desert":
			return Color(0.95, 0.76, 0.52)
		"swamp":
			return Color(0.55, 0.72, 0.52)
		"gas":
			return Color(0.95, 0.78, 0.58)
		"lava":
			return Color(1.0, 0.48, 0.20)
		"forest":
			return Color(0.52, 0.74, 0.95)
		_:
			return Color(0.58, 0.78, 1.0)


## Harte Stufe: 1.0, wenn value >= edge, sonst 0.0 (wie step() im Shader).
static func _step(edge: float, value: float) -> float:
	return 1.0 if value >= edge else 0.0


## Flacher, fester Farbton je Planetentyp: Die Facetten-Kennung (h, h2) wählt zwischen
## wenigen klaren Palettenfarben; Pole, Meere und Wolken sind harte Stufen.
static func _planet_surface(kind: String, p: Vector3, h: float, h2: float) -> Color:
	var lat := absf(p.y)
	match kind:
		"desert":
			var col := Color(0.90, 0.70, 0.42).lerp(Color(0.80, 0.60, 0.35), _step(0.68, h) * 0.80)
			col = col.lerp(Color(0.96, 0.82, 0.55), _step(0.86, h2) * 0.75)
			col = col.lerp(Color(0.70, 0.46, 0.28), _step(0.93, h) * _step(0.88, h2) * 0.60)
			return col.lerp(Color(0.99, 0.92, 0.80), _step(0.80, lat) * 0.60)
		"swamp":
			var col := Color(0.27, 0.39, 0.29).lerp(Color(0.38, 0.50, 0.33), _step(0.64, h) * 0.80)
			col = col.lerp(Color(0.13, 0.22, 0.22), _step(0.86, h2) * 0.80)
			col = col.lerp(Color(0.56, 0.56, 0.38), _step(0.93, h2) * _step(0.6, h) * 0.70)
			return col.lerp(Color(0.70, 0.74, 0.56), _step(0.86, lat) * 0.45)
		"gas":
			var band := 0.5 + 0.5 * sin(p.y * 13.0 + h * 0.9)
			var col := Color(0.90, 0.74, 0.50).lerp(Color(0.64, 0.42, 0.27), _step(0.50, band) * 0.85)
			col = col.lerp(Color(0.97, 0.88, 0.72), _step(0.86, h2) * 0.65)
			return col.lerp(Color(0.56, 0.34, 0.22), _step(0.18, band) * 0.55)
		"lava":
			var col := Color(0.21, 0.15, 0.16).lerp(Color(0.34, 0.24, 0.22), _step(0.62, h) * 0.80)
			col = col.lerp(Color(0.78, 0.28, 0.08), _step(0.88, h2) * 0.88)
			return col.lerp(Color(1.0, 0.60, 0.16), _step(0.95, h) * _step(0.55, h2) * 0.90)
		"forest":
			# Zusammenhängende Landmassen (Nordhalbkugel) statt Schachbrett: die Facetten-
			# Kennung verschiebt nur die Küstenlinie.
			var sea := Color(0.20, 0.38, 0.56).lerp(Color(0.15, 0.31, 0.47), _step(0.62, h) * 0.80)
			var land_h := _step(0.55, h2 + p.y * 0.62 + 0.12)
			var col := sea.lerp(Color(0.27, 0.50, 0.28), land_h * 0.96)
			col = col.lerp(Color(0.44, 0.60, 0.32), _step(0.84, h) * land_h * 0.70)
			col = col.lerp(Color(0.86, 0.90, 0.94), _step(0.95, h2) * _step(0.5, p.y) * 0.50)
			return col.lerp(Color(0.94, 0.97, 1.0), _step(0.84, lat) * 0.90)
		_:
			# "ice": helle Eisschollen, einzelne dunklere Meereisflächen, weiße Polkappen.
			var col := Color(0.87, 0.92, 0.98).lerp(Color(0.76, 0.86, 0.96), _step(0.62, h) * 0.80)
			col = col.lerp(Color(0.55, 0.72, 0.91), _step(0.88, h2) * 0.78)
			col = col.lerp(Color(0.94, 0.97, 1.0), _step(0.80, h2) * _step(0.45, h) * 0.65)
			return col.lerp(Color(0.97, 0.985, 1.0), _step(0.76, lat) * 0.92)


static func _map_colors(planet_kind: String) -> Array:
	match planet_kind:
		"desert":
			return [Color(0.82, 0.66, 0.44), Color(0.94, 0.82, 0.60), Color(0.64, 0.46, 0.28), Color(0.36, 0.26, 0.18)]
		"lava":
			return [Color(0.24, 0.18, 0.18), Color(0.40, 0.28, 0.24), Color(0.86, 0.42, 0.16), Color(0.78, 0.36, 0.14)]
		"forest":
			return [Color(0.24, 0.40, 0.30), Color(0.40, 0.56, 0.38), Color(0.18, 0.32, 0.40), Color(0.46, 0.38, 0.24)]
		_:
			return [Color(0.72, 0.80, 0.90), Color(0.93, 0.96, 1.0), Color(0.52, 0.66, 0.84), Color(0.20, 0.26, 0.34)]


static func _world_to_uv(point: Vector2) -> Vector2:
	return Vector2(
		clampf((point.x + GameData.BOARD_HALF.x) / (GameData.BOARD_HALF.x * 2.0), 0.0, 1.0),
		clampf((point.y + GameData.BOARD_HALF.y) / (GameData.BOARD_HALF.y * 2.0), 0.0, 1.0))


## Hauptpfad der Karte in Bildkoordinaten (0..1) aus den echten Level-Wegpunkten.
static func _map_path_points(def: Dictionary) -> Array:
	var routes := _map_routes(def)
	if not routes.is_empty():
		return routes[0]["points"]
	return [Vector2(0.06, 0.5), Vector2(0.94, 0.5)]


## Alle Routen eines Levels als Bildkoordinaten inklusive Routenfarbe.
static func _map_routes(def: Dictionary) -> Array:
	var out: Array = []
	var level_def := HothLevels.get_level(str(def.get("id", "")))
	if level_def.is_empty():
		return out
	var route_defs: Dictionary = level_def.get("routes", {})
	for rid in level_def.get("route_order", []):
		var src: Dictionary = route_defs.get(str(rid), {})
		var pts: Array = []
		for wp in src.get("waypoints", []):
			var p: Vector3 = wp
			pts.append(_world_to_uv(Vector2(p.x, p.z)))
		if pts.size() >= 2:
			out.append({"id": str(rid), "points": pts, "color": src.get("color", Color(1.0, 0.69, 0.34))})
	return out


## Straße der Kartenvorschau: dunkler Rand, helle Fahrbahn, Routenkennfarbe.
static func _draw_map_path(img: Image, points: Array, road: Color, accent: Color, width_scale: float = 1.0) -> void:
	var w := float(img.get_width())
	var h := float(img.get_height())
	var pixels: Array = []
	for p in points:
		pixels.append(Vector2((p as Vector2).x * w, (p as Vector2).y * h))
	var passes := [
		[4.2 * width_scale, Color(0.07, 0.10, 0.16)],
		[2.7 * width_scale, road.lerp(Color(0.90, 0.94, 1.0), 0.72)],
		[1.15 * width_scale, accent.darkened(0.05)],
	]
	for pass_def in passes:
		var half: float = float(pass_def[0])
		var color: Color = pass_def[1]
		for i in range(pixels.size() - 1):
			var a: Vector2 = pixels[i]
			var b: Vector2 = pixels[i + 1]
			var n := (b - a).normalized().orthogonal() * half
			_fill_triangle(img, a + n, b + n, b - n, color)
			_fill_triangle(img, a + n, b - n, a - n, color)
		for pt in pixels:
			_stamp(img, pt, half, color)


static func _stamp(img: Image, center: Vector2, radius: float, color: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var x0 := maxi(0, int(floor(center.x - radius)))
	var x1 := mini(w - 1, int(ceil(center.x + radius)))
	var y0 := maxi(0, int(floor(center.y - radius)))
	var y1 := mini(h - 1, int(ceil(center.y + radius)))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var d := Vector2(float(x) + 0.5, float(y) + 0.5).distance_to(center)
			if d <= radius + 0.5:
				var a := clampf(radius + 0.5 - d, 0.0, 1.0)
				var old := img.get_pixel(x, y)
				img.set_pixel(x, y, old.lerp(color, a))


static func _hash(x: float, y: float, z: float) -> float:
	var v := sin(x * 127.1 + y * 311.7 + z * 74.7) * 43758.5453
	return v - floorf(v)


