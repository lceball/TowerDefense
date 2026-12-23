class_name CampaignScreen
extends CanvasLayer
## Auswahl nach „Spiel starten“: zuerst sechs Planeten (Hoth ist frei, fünf weitere mit Schloss),
## danach die Kartenauswahl des gewählten Planeten (Echo Base ist frei, fünf weitere mit Schloss).
## Die Planetenbilder und Karten-Vorschauen werden ohne Dateien prozedural erzeugt und
## zwischengespeichert. Gesperrte Einträge sind nicht anklickbar und tragen ein Schloss-Symbol.

signal planet_selected(planet_id: String)
signal map_selected(planet_id: String, map_id: String)
signal back_pressed

const PLANETS := [
	{"id": "hoth", "name": "Hoth", "kind": "ice", "seed": 11, "unlocked": true, "subtitle": "Eiswelt · Äußerer Rand"},
	{"id": "tatooine", "name": "Tatooine", "kind": "desert", "seed": 23, "unlocked": false, "subtitle": "Wüstenwelt · Arkanis-Sektor"},
	{"id": "dagobah", "name": "Dagobah", "kind": "swamp", "seed": 37, "unlocked": false, "subtitle": "Sumpfwelt · Äußerer Rand"},
	{"id": "bespin", "name": "Bespin", "kind": "gas", "seed": 41, "unlocked": false, "subtitle": "Gasriese · Anoat-Sektor"},
	{"id": "mustafar", "name": "Mustafar", "kind": "lava", "seed": 53, "unlocked": false, "subtitle": "Vulkanwelt · Äußerer Rand"},
	{"id": "endor", "name": "Endor", "kind": "forest", "seed": 67, "unlocked": false, "subtitle": "Waldmond · Moddell-Sektor"},
]

const HOTH_MAPS := [
	{"id": "echo_base", "name": "Echo Base", "seed": 7, "unlocked": true, "subtitle": "Schildgenerator verteidigen · 10 Wellen"},
	{"id": "eiswind_kamm", "name": "Eiswind-Kamm", "seed": 19, "unlocked": false, "subtitle": "Schmale Grate, wenig Bauplatz"},
	{"id": "wampa_hoehlen", "name": "Wampa-Höhlen", "seed": 29, "unlocked": false, "subtitle": "Eishöhlen im Norden"},
	{"id": "gletscherspalte", "name": "Gletscherspalte", "seed": 43, "unlocked": false, "subtitle": "Tiefe Spalten, enge Wege"},
	{"id": "atat_korridor", "name": "AT-AT-Korridor", "seed": 59, "unlocked": false, "subtitle": "Lange Straßen für schwere Läufer"},
	{"id": "nordlicht_plateau", "name": "Nordlicht-Plateau", "seed": 71, "unlocked": false, "subtitle": "Weites Hochplateau unter Polarlichtern"},
]

const PLANET_CARD_SIZE := Vector2(236, 238)
const MAP_CARD_SIZE := Vector2(330, 230)
const MAP_IMAGE_SIZE := Vector2(302, 126)
const GRID_COLUMNS := 3
const TEXT_PLANETS_TITLE := "PLANET WÄHLEN"
const TEXT_MAPS_TITLE := "KARTE WÄHLEN"
const TEXT_LOCKED_HINT := "Gesperrt – folgt in einem späteren Update."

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


func press_back() -> void:
	_on_back_pressed()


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
		for def in PLANETS:
			var card := _make_planet_card(def)
			_grid.add_child(card)
			_planet_cards[str(def["id"])] = card


func _update_texts() -> void:
	if _stage == "maps":
		_eyebrow.text = "%s · %s" % [str(_planet_def(_selected_planet).get("name", "Planet")).to_upper(), str(_planet_def(_selected_planet).get("subtitle", "")).to_upper()]
		_title.text = TEXT_MAPS_TITLE
		_subtitle.text = "Wähle eine Karte auf %s. Weitere Karten werden nach und nach freigeschaltet." % str(_planet_def(_selected_planet).get("name", "diesem Planeten"))
		_back_button.text = "← Zurück zu den Planeten"
		_count_label.text = "%d von %d Karten freigeschaltet" % [_unlocked_count(_maps_for(_selected_planet)), _maps_for(_selected_planet).size()]
	else:
		_eyebrow.text = "KAMPAGNE · SEKTORÜBERSICHT"
		_title.text = TEXT_PLANETS_TITLE
		_subtitle.text = "Wähle einen Planeten für die nächste Schlacht. Weitere Planeten werden nach und nach freigeschaltet."
		_back_button.text = "← Zurück zum Hauptmenü"
		_count_label.text = "%d von %d Planeten freigeschaltet" % [_unlocked_count(PLANETS), PLANETS.size()]


func _unlocked_count(entries: Array) -> int:
	var count := 0
	for def in entries:
		if bool(def.get("unlocked", false)):
			count += 1
	return count


func _planet_def(planet_id: String) -> Dictionary:
	for def in PLANETS:
		if str(def["id"]) == planet_id:
			return def
	return {}


func _maps_for(planet_id: String) -> Array:
	if planet_id == "hoth":
		return HOTH_MAPS
	return []


func _focus_default() -> void:
	if not is_inside_tree() or not is_open():
		return
	var target: Button = null
	if _stage == "maps":
		target = get_map_card("echo_base")
	else:
		target = get_planet_card("hoth")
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
	var unlocked := bool(def.get("unlocked", false))
	var button := _make_card_base(PLANET_CARD_SIZE)
	button.name = "Planet_" + id
	var col := _make_card_content([12, 12, 12, 10])
	button.add_child(col.get_parent())
	var holder := _make_image_holder(Vector2(112, 112), planet_texture(str(def["kind"]), int(def["seed"])), unlocked, Vector2(44, 48))
	col.add_child(holder)
	var name_label := UIStyle.label(str(def["name"]), 16, UIStyle.TEXT_BRIGHT if unlocked else UIStyle.MENU_DISABLED_TEXT, 600, true, true, 1.6)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(name_label)
	var sub := UIStyle.label(str(def.get("subtitle", "")), 11, UIStyle.MUTED if unlocked else UIStyle.MENU_DISABLED_SUB)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)
	col.add_child(_make_chip("FREIGESCHALTET" if unlocked else "GESPERRT", unlocked))
	button.disabled = not unlocked
	if unlocked:
		button.pressed.connect(_on_planet_pressed.bind(id))
		UIStyle.attach_motion(button, 1.03, 0.98)
	else:
		button.tooltip_text = TEXT_LOCKED_HINT
	return button


func _make_map_card(def: Dictionary) -> Button:
	var id := str(def["id"])
	var unlocked := bool(def.get("unlocked", false))
	var planet := _planet_def(_selected_planet)
	var button := _make_card_base(MAP_CARD_SIZE)
	button.name = "Map_" + id
	var col := _make_card_content([14, 10, 14, 10])
	button.add_child(col.get_parent())
	var holder := _make_image_holder(MAP_IMAGE_SIZE, map_texture(def, str(planet.get("kind", "ice")), GameData.tower_color("clone_trooper")), unlocked, Vector2(46, 50))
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
		button.tooltip_text = TEXT_LOCKED_HINT
	return button


# --- Eingaben -----------------------------------------------------------------

func _on_planet_pressed(planet_id: String) -> void:
	if _stage != "planets" or _planet_def(planet_id).is_empty() or not bool(_planet_def(planet_id).get("unlocked", false)):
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
			found = bool(def.get("unlocked", false))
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
	for def in PLANETS:
		var key := "%s:%d" % [str(def["kind"]), int(def["seed"])]
		if not _planet_textures.has(key):
			pending.append({"cache": "planet", "key": key, "kind": str(def["kind"]), "seed": int(def["seed"])})
	for def in HOTH_MAPS:
		var map_key := "%s:ice" % str(def["id"])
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


static func _build_planet_image(kind: String, seed_value: int) -> Image:
	var n := 120
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var light := Vector3(-0.48, 0.42, 0.77).normalized()
	var atmosphere := _atmosphere(kind)
	for py in n:
		for px in n:
			var u := (float(px) + 0.5) / float(n) * 2.0 - 1.0
			var v := (float(py) + 0.5) / float(n) * 2.0 - 1.0
			var r2 := u * u + v * v
			if r2 >= 1.08:
				continue
			if r2 >= 1.0:
				var halo := 1.0 - smoothstep(1.0, 1.08, r2)
				img.set_pixel(px, py, Color(atmosphere.r, atmosphere.g, atmosphere.b, 0.24 * halo * halo))
				continue
			var z := sqrt(maxf(0.0, 1.0 - r2))
			var normal := Vector3(u, -v, z).normalized()
			var base := _planet_surface(kind, normal, seed_value)
			var ndl := maxf(normal.dot(light), 0.0)
			var shade := 0.08 + 0.98 * pow(ndl, 0.9)
			var rim := pow(1.0 - z, 2.8) * 0.5
			img.set_pixel(px, py, Color(
				clampf(base.r * shade + 0.045 + atmosphere.r * rim, 0.0, 1.0),
				clampf(base.g * shade + 0.058 + atmosphere.g * rim, 0.0, 1.0),
				clampf(base.b * shade + 0.085 + atmosphere.b * rim, 0.0, 1.0),
				1.0))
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


static func _build_map_image(def: Dictionary, planet_kind: String, accent: Color) -> Image:
	var w := 200
	var h := 84
	var seed_value := int(def.get("seed", 1))
	var colors := _map_colors(planet_kind)
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var u := float(x) / float(w)
			var v := float(y) / float(h)
			var n1 := _vnoise(u * 3.2 + float(seed_value) * 0.31, v * 1.8, float(seed_value) * 0.57)
			var n2 := _vnoise(u * 7.0 - float(seed_value) * 0.21, v * 4.0 + float(seed_value) * 0.43, 2.7)
			var col: Color = (colors[0] as Color).lerp(colors[1], clampf(n1 * 0.85 + 0.1, 0.0, 1.0))
			col = col.lerp(colors[2], smoothstep(0.60, 0.80, n2) * 0.55)
			var edge := minf(minf(u, 1.0 - u) * 7.0, minf(v, 1.0 - v) * 5.0)
			col = col.darkened(clampf(1.0 - edge, 0.0, 1.0) * 0.22)
			img.set_pixel(x, y, col)
	var path_points := _map_path_points(def)
	_draw_map_path(img, path_points, colors[3])
	var base_uv: Vector2
	if str(def["id"]) == "echo_base":
		base_uv = _world_to_uv(GameData.base_point_world())
	else:
		base_uv = path_points[path_points.size() - 1]
	var base_px := Vector2(base_uv.x * float(w), base_uv.y * float(h))
	_stamp(img, base_px, 5.5, accent.darkened(0.15))
	_stamp(img, base_px, 2.6, Color(0.86, 0.94, 1.0))
	return img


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


static func _planet_surface(kind: String, p: Vector3, seed_value: int) -> Color:
	var f := float(seed_value) * 0.37
	var lat := asin(clampf(p.y, -1.0, 1.0))
	match kind:
		"desert":
			var base := Color(0.88, 0.68, 0.42)
			var n1 := _vnoise(p.x * 2.2 + f, p.y * 3.4, p.z * 2.2)
			var band := 0.5 + 0.5 * sin(lat * 9.0 + n1 * 3.2 + f)
			var col := base.lerp(Color(0.66, 0.44, 0.25), band * 0.32)
			col = col.lerp(Color(0.95, 0.80, 0.55), smoothstep(0.62, 0.85, n1) * 0.45)
			return col.lerp(Color(0.98, 0.90, 0.78), smoothstep(1.12, 1.35, absf(lat)) * 0.45)
		"swamp":
			var base := Color(0.24, 0.34, 0.26)
			var n1 := _vnoise(p.x * 3.0 + f, p.y * 3.4 + f, p.z * 3.0)
			var n2 := _vnoise(p.x * 6.5 - f, p.y * 6.5, p.z * 6.5 + f)
			var col := base.lerp(Color(0.36, 0.46, 0.30), n1)
			col = col.lerp(Color(0.12, 0.20, 0.20), smoothstep(0.56, 0.74, n2) * 0.65)
			return col.lerp(Color(0.58, 0.58, 0.40), smoothstep(0.70, 0.86, n1) * 0.35)
		"gas":
			var base := Color(0.86, 0.70, 0.48)
			var wobble := _vnoise(p.x * 1.8 + f, p.y * 2.4, p.z * 1.8) * 1.6 + sin(p.x * 3.0 + f) * 0.35
			var band := 0.5 + 0.5 * sin(lat * 15.0 + wobble * 2.2)
			var band2 := 0.5 + 0.5 * sin(lat * 31.0 + wobble * 3.4 + 1.7)
			var col := base.lerp(Color(0.64, 0.42, 0.28), band * 0.55)
			return col.lerp(Color(0.95, 0.86, 0.70), band2 * 0.28)
		"lava":
			var rock := Color(0.20, 0.15, 0.16)
			var n1 := _vnoise(p.x * 1.7 + f, p.y * 1.7, p.z * 1.7)
			var n2 := _vnoise(p.x * 4.2 - f, p.y * 4.2 + f, p.z * 4.2)
			var col := rock.lerp(Color(0.34, 0.24, 0.22), n1)
			var crack := 1.0 - smoothstep(0.0, 0.075, absf(n2 - 0.5))
			return col.lerp(Color(1.0, 0.52, 0.16), clampf(crack + (n1 - 0.62) * 1.4, 0.0, 1.0) * 0.92)
		"forest":
			var ocean := Color(0.20, 0.36, 0.52)
			var land := Color(0.26, 0.48, 0.27)
			var n1 := _vnoise(p.x * 2.4 + f, p.y * 2.8, p.z * 2.4 - f) * 0.72 + _vnoise(p.x * 5.2, p.y * 5.2 + f, p.z * 5.2) * 0.28
			var col := ocean.lerp(Color(0.14, 0.28, 0.44), smoothstep(0.35, 0.7, n1) * 0.6)
			col = col.lerp(land, smoothstep(0.52, 0.62, n1) * 0.95)
			col = col.lerp(Color(0.42, 0.58, 0.32), smoothstep(0.72, 0.84, n1) * 0.5)
			var cloud := smoothstep(0.56, 0.72, 0.5 + 0.5 * sin(lat * 13.0 + n1 * 5.0))
			col = col.lerp(Color(0.94, 0.96, 0.98), cloud * 0.30)
			return col.lerp(Color(0.92, 0.96, 1.0), smoothstep(1.12, 1.36, absf(lat)) * 0.55)
		_:
			# "ice": helle Eisfläche mit kälteren Flecken und weißen Polkappen.
			var base := Color(0.82, 0.90, 0.98)
			var n1 := _vnoise(p.x * 2.6 + f, p.y * 2.6, p.z * 2.6 - f)
			var n2 := _vnoise(p.x * 6.0 - f, p.y * 6.0 + f, p.z * 6.0)
			var col := base.lerp(Color(0.52, 0.68, 0.88), clampf((n1 - 0.42) * 2.2, 0.0, 1.0) * 0.55)
			col = col.lerp(Color(0.40, 0.58, 0.84), smoothstep(0.62, 0.80, n2) * 0.6)
			return col.lerp(Color(0.96, 0.98, 1.0), smoothstep(1.02, 1.32, absf(lat)) * 0.7)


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


static func _draw_map_path(img: Image, points: Array, road: Color) -> void:
	var w := float(img.get_width())
	var h := float(img.get_height())
	var pixels: Array = []
	for p in points:
		pixels.append(Vector2((p as Vector2).x * w, (p as Vector2).y * h))
	for pass_index in 2:
		var radius := 3.4 if pass_index == 0 else 2.0
		var color := road.lightened(0.30) if pass_index == 0 else road
		for i in range(pixels.size() - 1):
			var a: Vector2 = pixels[i]
			var b: Vector2 = pixels[i + 1]
			var dist := a.distance_to(b)
			var steps := maxi(1, int(ceil(dist / 0.7)))
			for s in steps + 1:
				var pt := a.lerp(b, float(s) / float(steps))
				_stamp(img, pt, radius, color)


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


static func _vnoise(x: float, y: float, z: float) -> float:
	var ix := floorf(x)
	var iy := floorf(y)
	var iz := floorf(z)
	var fx := x - ix
	var fy := y - iy
	var fz := z - iz
	var ux := fx * fx * (3.0 - 2.0 * fx)
	var uy := fy * fy * (3.0 - 2.0 * fy)
	var uz := fz * fz * (3.0 - 2.0 * fz)
	var x00 := lerpf(_hash(ix, iy, iz), _hash(ix + 1.0, iy, iz), ux)
	var x10 := lerpf(_hash(ix, iy + 1.0, iz), _hash(ix + 1.0, iy + 1.0, iz), ux)
	var x01 := lerpf(_hash(ix, iy, iz + 1.0), _hash(ix + 1.0, iy, iz + 1.0), ux)
	var x11 := lerpf(_hash(ix, iy + 1.0, iz + 1.0), _hash(ix + 1.0, iy + 1.0, iz + 1.0), ux)
	return lerpf(lerpf(x00, x10, uy), lerpf(x01, x11, uy), uz)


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
