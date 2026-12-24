class_name CampaignScreen
extends CanvasLayer
## Auswahl nach „Spiel starten“: Planeten- und Kartenauswahl aus der zentralen
## Kampagnenregistrierung (CampaignData). Angezeigt werden ausschließlich die tatsächlich
## vorhandenen, spielbaren Inhalte – derzeit der Eisplanet Hoth mit der Karte Echo Base.
## Es gibt keine gesperrten Platzhalter-Planeten oder -Karten. Die Planetenbilder und
## Karten-Vorschauen werden ohne Dateien prozedural erzeugt und zwischengespeichert.

signal planet_selected(planet_id: String)
signal map_selected(planet_id: String, map_id: String)
signal back_pressed

const PLANET_CARD_SIZE := Vector2(236, 238)
const MAP_CARD_SIZE := Vector2(330, 230)
const MAP_IMAGE_SIZE := Vector2(302, 126)
const GRID_COLUMNS := 3
const TEXT_PLANETS_TITLE := "PLANET WÄHLEN"
const TEXT_MAPS_TITLE := "KARTE WÄHLEN"
const TEXT_UNAVAILABLE_HINT := "Nicht verfügbar."

# Zwischenspeicher der prozedural erzeugten Bilder (einmal je Sitzung berechnet).
static var _planet_textures: Dictionary = {}
static var _map_textures: Dictionary = {}
# Vorab-Berechnung im Hintergrund: Die Bilder entstehen beim Start im Worker-Thread-Pool,
# damit das Öffnen der Auswahl und der Planetenwechsel nicht mehr stocken.
static var _prewarm_group: int = -1
static var _prewarm_done: bool = false
static var _prewarm_jobs: Array = []
static var _prewarm_images: Array = []

var _root: Control
var _margin: MarginContainer
var _eyebrow: Label
var _title: Label
var _subtitle: Label
var _grid: GridContainer
var _back_button: Button
var _count_label: Label
var _stage: String = "planets"
var _selected_planet: String = ""
var _planet_cards: Dictionary = {}
var _map_cards: Dictionary = {}
var _tween: Tween = null


func _ready() -> void:
	layer = 31
	_build()
	_root.visible = false
	visible = false
	start_prewarm()
	set_process(true)


func _process(_delta: float) -> void:
	if _prewarm_group < 0:
		set_process(false)
		return
	finish_prewarm(false)


func _exit_tree() -> void:
	if _prewarm_group >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_prewarm_group)
		_prewarm_group = -1
		_prewarm_jobs = []
		_prewarm_images = []


# --- Öffentliche Steuerung ----------------------------------------------------

## Öffnet die Planetenauswahl und setzt sie auf die erste Stufe zurück.
func open() -> void:
	_ensure_built()
	_stage = "planets"
	_selected_planet = ""
	_rebuild_cards()
	visible = true
	_root.visible = true
	_apply_layout()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if is_inside_tree():
		_root.modulate.a = 0.0
		_tween = create_tween()
		_tween.set_ignore_time_scale(true)
		_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_tween.tween_property(_root, "modulate:a", 1.0, 0.26)
	else:
		_root.modulate.a = 1.0
	_focus_default.call_deferred()


func close_instant() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if _root != null:
		_root.visible = false
		_root.modulate.a = 1.0
	visible = false
	_stage = "planets"
	_selected_planet = ""


func is_open() -> bool:
	return _root != null and _root.visible


func get_stage() -> String:
	return _stage


func get_selected_planet() -> String:
	return _selected_planet


func get_planet_card(id: String) -> Button:
	return _planet_cards.get(id, null)


func get_map_card(id: String) -> Button:
	return _map_cards.get(id, null)


func get_planet_cards() -> Dictionary:
	return _planet_cards.duplicate()


func get_map_cards() -> Dictionary:
	return _map_cards.duplicate()


func get_back_button() -> Button:
	return _back_button


# --- Aufbau -------------------------------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UIStyle.build_theme()
	add_child(_root)
	_root.resized.connect(_apply_layout)

	# Dunkler Verlauf über der Weltraum-Kulisse, damit die Karten klar lesbar sind.
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
	gradient.colors = PackedColorArray([
		Color(4.0 / 255.0, 8.0 / 255.0, 18.0 / 255.0, 0.90),
		Color(6.0 / 255.0, 12.0 / 255.0, 26.0 / 255.0, 0.78),
		Color(3.0 / 255.0, 7.0 / 255.0, 14.0 / 255.0, 0.92),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.width = 4
	tex.height = 256
	tex.fill = GradientTexture2D.FILL_LINEAR
	tex.fill_from = Vector2(0.0, 0.0)
	tex.fill_to = Vector2(0.0, 1.0)
	var bg := TextureRect.new()
	bg.name = "Backdrop"
	bg.texture = tex
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)

	_margin = MarginContainer.new()
	_margin.name = "Margin"
	_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_margin)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 10)
	_margin.add_child(col)

	# Kopfbereich: kleiner Aufsatz, großer Titel, Erklärzeile.
	var header := VBoxContainer.new()
	header.name = "Header"
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 4)
	col.add_child(header)
	_eyebrow = UIStyle.label("KAMPAGNE", 11, UIStyle.EYEBROW, 600, false, true, 2.2)
	_eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_child(_eyebrow)
	_title = UIStyle.label(TEXT_PLANETS_TITLE, 34, UIStyle.TEXT_BRIGHT, 600, true, true, 3.0)
	_title.name = "Title"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_child(_title)
	_subtitle = UIStyle.label("", 13, UIStyle.TEXT_SOFT)
	_subtitle.name = "Subtitle"
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header.add_child(_subtitle)

	# Kartenraster, mittig im freien Platz.
	var center := CenterContainer.new()
	center.name = "GridCenter"
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(center)
	_grid = GridContainer.new()
	_grid.name = "Grid"
	_grid.columns = GRID_COLUMNS
	_grid.add_theme_constant_override("h_separation", 18)
	_grid.add_theme_constant_override("v_separation", 16)
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_grid)

	# Fußzeile: Zurück-Knopf links, Freischalt-Zähler rechts.
	var foot := HBoxContainer.new()
	foot.name = "Footer"
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(foot)
	_back_button = Button.new()
	_back_button.name = "Button_back"
	_back_button.focus_mode = Control.FOCUS_ALL
	_back_button.custom_minimum_size = Vector2(0, 40)
	_back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var normal := UIStyle.padded(UIStyle.menu_button_box(false, false, false, true), 16, 9, 18, 9)
	var hover := UIStyle.padded(UIStyle.menu_button_box(false, true, false, true), 16, 9, 18, 9)
	var disabled_box := UIStyle.padded(UIStyle.menu_button_box(false, false, true, true), 16, 9, 18, 9)
	UIStyle.apply_button(_back_button, normal, hover, hover, disabled_box, UIStyle.TEXT, 14, 600, false, null, null, UIStyle.MENU_DISABLED_TEXT, 12.0)
	UIStyle.attach_motion(_back_button, 0.98, 0.97)
	_back_button.pressed.connect(_on_back_pressed)
	foot.add_child(_back_button)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(spacer)
	_count_label = UIStyle.label("", 12, UIStyle.MUTED)
	_count_label.name = "UnlockCount"
	_count_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_count_label)
	_apply_layout()


func _ensure_built() -> void:
	if _root == null:
		_build()


func _apply_layout() -> void:
	if _root == null or _margin == null:
		return
	var w := _root.size.x
	var h := _root.size.y
	if w <= 0.0 or h <= 0.0:
		return
	_margin.add_theme_constant_override("margin_left", int(clampf(w * 0.045, 24.0, 72.0)))
	_margin.add_theme_constant_override("margin_right", int(clampf(w * 0.045, 24.0, 72.0)))
	_margin.add_theme_constant_override("margin_top", int(clampf(h * 0.05, 18.0, 46.0)))
	_margin.add_theme_constant_override("margin_bottom", int(clampf(h * 0.035, 16.0, 32.0)))
	_title.add_theme_font_size_override("font_size", int(clampf(w * 0.026, 26.0, 36.0)))


func _rebuild_cards() -> void:
	if _grid == null:
		return
	# Bilder aus der Hintergrund-Berechnung übernehmen; falls sie noch laufen, hier warten.
	finish_prewarm(true)
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	_planet_cards.clear()
	_map_cards.clear()
	_update_texts()
	if _stage == "maps":
		for def in _maps_for(_selected_planet):
			var card := _make_map_card(def)
			_grid.add_child(card)
			_map_cards[str(def["id"])] = card
	else:
		for def in CampaignData.planets():
			var card := _make_planet_card(def)
			_grid.add_child(card)
			_planet_cards[str(def["id"])] = card


func _update_texts() -> void:
	if _stage == "maps":
		_eyebrow.text = "%s · %s" % [str(_planet_def(_selected_planet).get("name", "Planet")).to_upper(), str(_planet_def(_selected_planet).get("subtitle", "")).to_upper()]
		_title.text = TEXT_MAPS_TITLE
		_subtitle.text = "Wähle eine Karte auf %s." % str(_planet_def(_selected_planet).get("name", "diesem Planeten"))
		_back_button.text = "← Zurück zu den Planeten"
		_count_label.text = "%d von %d Karten verfügbar" % [_available_count(_maps_for(_selected_planet)), _maps_for(_selected_planet).size()]
	else:
		_eyebrow.text = "KAMPAGNE · SEKTORÜBERSICHT"
		_title.text = TEXT_PLANETS_TITLE
		_subtitle.text = "Wähle einen Planeten für die nächste Schlacht."
		_back_button.text = "← Zurück zum Hauptmenü"
		_count_label.text = "%d von %d Planeten verfügbar" % [_available_count(CampaignData.planets()), CampaignData.planets().size()]


func _available_count(entries: Array) -> int:
	var count := 0
	for def in entries:
		if bool(def.get("unlocked", true)):
			count += 1
	return count


func _planet_def(planet_id: String) -> Dictionary:
	return CampaignData.get_planet(planet_id)


func _maps_for(planet_id: String) -> Array:
	return CampaignData.levels_for(planet_id)


func _focus_default() -> void:
	if not is_inside_tree() or not is_open():
		return
	var target: Button = null
	if _stage == "maps":
		var maps := _maps_for(_selected_planet)
		if not maps.is_empty():
			target = get_map_card(str(maps[0]["id"]))
	else:
		target = get_planet_card(CampaignData.DEFAULT_PLANET_ID)
	if target != null and not target.disabled:
		target.grab_focus()
	elif _back_button != null:
		_back_button.grab_focus()


# --- Karten -------------------------------------------------------------------

func _make_card_base(size: Vector2) -> Button:
	var button := Button.new()
	button.custom_minimum_size = size
	button.focus_mode = Control.FOCUS_ALL
	button.clip_contents = true
	var normal := UIStyle.padded(UIStyle.menu_button_box(false, false, false, false), 0, 0, 0, 0)
	var hover := UIStyle.padded(UIStyle.menu_button_box(false, true, false, false), 0, 0, 0, 0)
	var disabled_box := UIStyle.padded(UIStyle.menu_button_box(false, false, true, false), 0, 0, 0, 0)
	UIStyle.apply_button(button, normal, hover, hover, disabled_box, UIStyle.TEXT, 13, 600, false, null, null, UIStyle.MENU_DISABLED_TEXT, 14.0)
	return button


func _make_card_content(margins: Array) -> VBoxContainer:
	var content := MarginContainer.new()
	content.name = "Content"
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("margin_left", int(margins[0]))
	content.add_theme_constant_override("margin_top", int(margins[1]))
	content.add_theme_constant_override("margin_right", int(margins[2]))
	content.add_theme_constant_override("margin_bottom", int(margins[3]))
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 5)
	content.add_child(col)
	return col


func _make_image_holder(size: Vector2, texture: Texture2D, unlocked: bool, lock_size: Vector2) -> Control:
	var holder := Control.new()
	holder.name = "ImageHolder"
	holder.custom_minimum_size = size
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var image := TextureRect.new()
	image.name = "Image"
	image.set_anchors_preset(Control.PRESET_FULL_RECT)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.texture = texture
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not unlocked:
		# Gesperrte Bilder nur abdunkeln (nicht überdecken), damit kein dunkler Kasten entsteht.
		image.modulate = Color(0.62, 0.66, 0.74)
	holder.add_child(image)
	if not unlocked:
		var lock := PadlockIcon.new()
		lock.name = "Padlock"
		lock.size = lock_size
		lock.position = (size - lock_size) * 0.5
		holder.add_child(lock)
	return holder


func _make_chip(text: String, active: bool) -> CenterContainer:
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var color := UIStyle.SUCCESS if active else Color(0.58, 0.66, 0.75)
	chip.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.chip_box(color), 9, 2, 9, 3))
	chip.add_child(UIStyle.label(text, 9, color.lightened(0.25), 700, false, false, 0.9))
	center.add_child(chip)
	return center


func _make_planet_card(def: Dictionary) -> Button:
	var id := str(def["id"])
	var unlocked := bool(def.get("unlocked", true))
	var button := _make_card_base(PLANET_CARD_SIZE)
	button.name = "Planet_" + id
	var col := _make_card_content([12, 12, 12, 10])
	button.add_child(col.get_parent())
	var kind := str(def.get("icon_kind", def.get("biome", "ice")))
	var holder := _make_image_holder(Vector2(112, 112), planet_texture(kind, int(def["seed"])), unlocked, Vector2(44, 48))
	col.add_child(holder)
	var name_label := UIStyle.label(str(def["name"]), 16, UIStyle.TEXT_BRIGHT if unlocked else UIStyle.MENU_DISABLED_TEXT, 600, true, true, 1.6)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(name_label)
	var sub := UIStyle.label(str(def.get("subtitle", "")), 11, UIStyle.MUTED if unlocked else UIStyle.MENU_DISABLED_SUB)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)
	col.add_child(_make_chip("VERFÜGBAR" if unlocked else "GESPERRT", unlocked))
	button.disabled = not unlocked
	if unlocked:
		button.pressed.connect(_on_planet_pressed.bind(id))
		UIStyle.attach_motion(button, 1.03, 0.98)
	else:
		button.tooltip_text = TEXT_UNAVAILABLE_HINT
	return button


func _make_map_card(def: Dictionary) -> Button:
	var id := str(def["id"])
	var unlocked := bool(def.get("unlocked", true))
	var planet := _planet_def(_selected_planet)
	var button := _make_card_base(MAP_CARD_SIZE)
	button.name = "Map_" + id
	var col := _make_card_content([14, 10, 14, 10])
	button.add_child(col.get_parent())
	var kind := str(planet.get("icon_kind", planet.get("biome", "ice")))
	var holder := _make_image_holder(MAP_IMAGE_SIZE, map_texture(def, kind, GameData.tower_color("clone_trooper")), unlocked, Vector2(46, 50))
	col.add_child(holder)
	var name_label := UIStyle.label(str(def["name"]), 16, UIStyle.TEXT_BRIGHT if unlocked else UIStyle.MENU_DISABLED_TEXT, 600, true, true, 1.6)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(name_label)
	var sub := UIStyle.label(str(def.get("subtitle", "")), 11, UIStyle.MUTED if unlocked else UIStyle.MENU_DISABLED_SUB)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)
	col.add_child(_make_chip("VERFÜGBAR" if unlocked else "GESPERRT", unlocked))
	button.disabled = not unlocked
	if unlocked:
		button.pressed.connect(_on_map_pressed.bind(id))
		UIStyle.attach_motion(button, 1.025, 0.985)
	else:
		button.tooltip_text = TEXT_UNAVAILABLE_HINT
	return button


# --- Eingaben -----------------------------------------------------------------

func _on_planet_pressed(planet_id: String) -> void:
	if _stage != "planets" or _planet_def(planet_id).is_empty() or not bool(_planet_def(planet_id).get("unlocked", true)):
		return
	_selected_planet = planet_id
	_stage = "maps"
	_rebuild_cards()
	planet_selected.emit(planet_id)
	_focus_default.call_deferred()


func _on_map_pressed(map_id: String) -> void:
	if _stage != "maps":
		return
	var found := false
	for def in _maps_for(_selected_planet):
		if str(def["id"]) == map_id:
			found = bool(def.get("unlocked", true))
			break
	if not found:
		return
	# Eigene Kopien: Empfänger (z. B. Spielstart) dürfen die Auswahl sofort zurücksetzen.
	var planet_id := _selected_planet
	var chosen_map := map_id
	map_selected.emit(planet_id, chosen_map)


func _on_back_pressed() -> void:
	if _stage == "maps":
		_stage = "planets"
		_selected_planet = ""
		_rebuild_cards()
		_focus_default.call_deferred()
	else:
		back_pressed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open():
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		_on_back_pressed()
		get_viewport().set_input_as_handled()


# --- Prozedurale Bilder -------------------------------------------------------

## Startet die Hintergrund-Berechnung aller Planeten- und Kartenbilder (einmal je Sitzung).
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
	var w := 200
	var h := 84
	var seed_value := int(def.get("seed", 1))
	var colors := _map_colors(planet_kind)
	var ground: Color = colors[0]
	var ground_hi: Color = colors[1]
	var dark: Color = colors[2]
	var road: Color = colors[3]
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(ground)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + 13
	# Untere Ebene: große, flache Schollen.
	for i in 9:
		var cx := rng.randf_range(0.02, 0.98) * float(w)
		var cy := rng.randf_range(0.30, 0.98) * float(h)
		var rad := rng.randf_range(16.0, 34.0)
		var a := Vector2(cx - rad, cy + rng.randf_range(0.10, 0.40) * rad)
		var b := Vector2(cx + rad * rng.randf_range(0.70, 1.15), cy + rng.randf_range(0.05, 0.35) * rad)
		var c := Vector2(cx + rng.randf_range(-0.6, 0.6) * rad, cy - rad * rng.randf_range(0.35, 0.70))
		var tone := rng.randf()
		var col: Color = ground.lerp(dark, 0.10 + 0.22 * tone)
		_fill_triangle(img, a, b, c, col)
		_fill_triangle(img, a.lerp(c, 0.55), b.lerp(c, 0.55), c, col.lerp(ground_hi, 0.40))
	# Obere Ebene: spitze Dreiecksberge, oben und an den Seiten verteilt.
	for i in 15:
		var top := i < 10
		var cx := rng.randf_range(0.03, 0.97) * float(w)
		var cy: float
		if top:
			cy = rng.randf_range(0.05, 0.36) * float(h)
		else:
			cy = rng.randf_range(0.60, 0.93) * float(h)
		var rad := rng.randf_range(9.0, 24.0)
		var a := Vector2(cx - rad, cy + rng.randf_range(0.20, 0.55) * rad)
		var b := Vector2(cx + rad * rng.randf_range(0.65, 1.10), cy + rng.randf_range(0.12, 0.45) * rad)
		var c := Vector2(cx + rng.randf_range(-0.45, 0.45) * rad, cy - rad * rng.randf_range(0.75, 1.20))
		var tone := rng.randf()
		var col: Color = ground.lerp(dark, 0.32 + 0.42 * tone)
		if tone > 0.55:
			col = col.lerp(ground_hi, 0.50)
		_fill_triangle(img, a, b, c, col.darkened(0.10))
		# Lichtkante oben links, Schattenseite bleibt dunkel.
		_fill_triangle(img, a.lerp(c, 0.42), c, c.lerp(b, 0.30), col.lerp(ground_hi, 0.72))
		_fill_triangle(img, c.lerp(b, 0.30), b, c, col.darkened(0.16))
	# Klare Randstufe (Vignette als harte Kante).
	for y in h:
		for x in w:
			var edge := minf(minf(float(x), float(w - 1 - x)) / 6.0, minf(float(y), float(h - 1 - y)) / 5.0)
			if edge < 1.0:
				img.set_pixel(x, y, img.get_pixel(x, y).darkened((1.0 - edge) * 0.28))
	# Straße: helle Fahrbahn mit dunklem Rand, dazwischen die Teamfarbe der Türme.
	var path_points := _map_path_points(def)
	_draw_map_path(img, path_points, road, accent)
	# Basis-Markierung: flaches Achteck in Teamfarbe.
	var base_uv: Vector2
	if str(def["id"]) == "echo_base":
		base_uv = _world_to_uv(GameData.base_point_world())
	else:
		base_uv = path_points[path_points.size() - 1]
	var base_px := Vector2(base_uv.x * float(w), base_uv.y * float(h))
	_stamp(img, base_px, 8.0, Color(0.08, 0.12, 0.18))
	_stamp(img, base_px, 5.5, accent)
	_stamp(img, base_px, 2.6, Color(0.92, 0.96, 1.0))
	return img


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


## Pfad der Karte in Bildkoordinaten (0..1): echte Hoth-Ecken bei Echo Base, sonst
## ein eigener, gewundener Weg je Karte (aus dem Seed erzeugt).
static func _map_path_points(def: Dictionary) -> Array:
	var points: Array = []
	if str(def["id"]) == "echo_base":
		for corner in GameData.path_corners_world():
			points.append(_world_to_uv(corner))
		return points
	var rng := RandomNumberGenerator.new()
	rng.seed = int(def.get("seed", 1)) * 7919
	var u := 0.045
	var v := rng.randf_range(0.24, 0.76)
	points.append(Vector2(u, v))
	for i in 4:
		u += rng.randf_range(0.065, 0.095)
		points.append(Vector2(u, v))
		var delta := rng.randf_range(0.26, 0.46) * (1.0 if rng.randf() > 0.5 else -1.0)
		var next_v := clampf(v + delta, 0.18, 0.82)
		if absf(next_v - v) < 0.18:
			next_v = clampf(v - delta, 0.18, 0.82)
		v = next_v
		points.append(Vector2(u, v))
		u += rng.randf_range(0.065, 0.095)
		points.append(Vector2(u, v))
	points.append(Vector2(0.94, v))
	return points


## Straße der Kartenvorschau: dunkler Rand, helle Fahrbahn, klare Kanten (keine Punkte).
static func _draw_map_path(img: Image, points: Array, road: Color, accent: Color) -> void:
	var w := float(img.get_width())
	var h := float(img.get_height())
	var pixels: Array = []
	for p in points:
		pixels.append(Vector2((p as Vector2).x * w, (p as Vector2).y * h))
	var passes := [
		[4.6, Color(0.07, 0.10, 0.16)],
		[3.0, road.lerp(Color(0.90, 0.94, 1.0), 0.72)],
		[1.3, accent.darkened(0.05)],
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


## Schloss-Symbol für gesperrte Planeten und Karten (gezeichnet, keine Schrift nötig).
class PadlockIcon extends Control:
	var color: Color = Color(0.86, 0.92, 0.98, 0.94)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var body_w := w * 0.68
		var body_h := h * 0.46
		var body_x := (w - body_w) * 0.5
		var body_y := h * 0.45
		# dunkler Schatten, damit das Schloss auch auf hellem Bild lesbar ist
		draw_rect(Rect2(body_x + 1.5, body_y + 2.0, body_w, body_h), Color(0.0, 0.0, 0.0, 0.35), true)
		draw_rect(Rect2(body_x, body_y, body_w, body_h), color, true)
		# Bügel
		var radius := w * 0.23
		draw_arc(Vector2(w * 0.5, h * 0.43), radius, PI, TAU, 20, color, maxf(3.0, w * 0.09), true)
		# Schlüsselloch
		var keyhole := Vector2(w * 0.5, body_y + body_h * 0.42)
		var dark := Color(0.05, 0.08, 0.13, 0.92)
		draw_circle(keyhole, w * 0.06, dark)
		draw_rect(Rect2(keyhole.x - w * 0.024, keyhole.y, w * 0.048, body_h * 0.36), dark, true)
