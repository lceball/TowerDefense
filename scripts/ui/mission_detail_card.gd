class_name MissionDetailCard
extends PanelContainer
## Hochwertige holografische Missionsdetailkarte (rechte Spalte, 396x632).
## Zeigt echte Leveldaten (Name, Nummer, Beschreibung, Vorschauaufnahme, Schwierigkeit,
## Status, Wege, Wellen, Gegner, Umgebung, Ziele, Abschluss/Bestwertung) und bietet den
## Startknopf. Gesperrte Missionen deaktivieren den Startknopf und zeigen den Freischalthinweis.
## Neues visuelles System: abgeschraegte Kommando-Platte, warme Akzente, grosses Display,
## Live-Scan-Vorschau mit Eckklammern, Kennzahlen-Kacheln.

signal start_requested(planet_id: String, level_id: String)
signal close_requested

const CARD_SIZE := Vector2(396, 632)
const INNER_W := 360.0

var _details: Dictionary = {}
var _built := false
var _showing := false
var _occluded := false
var _busy := false
var _home_position := Vector2.ZERO
var _anim_tween: Tween = null

var _level_number_label: Label
var _name_label: Label
var _subtitle_label: Label
var _description_label: Label
var _status_chip: PanelContainer
var _status_label: Label
var _status_dot: ColorRect
var _preview_frame: Control
var _preview_tex: TextureRect
var _preview_scan: HoloPreviewScan
var _preview_tag: Label
var _preview_sector: Label
var _difficulty_label: Label
var _difficulty_row: HBoxContainer
var _pip_row: HBoxContainer
var _routes_value: Label
var _waves_value: Label
var _objectives_count: Label
var _enemies_label: Label
var _environment_label: Label
var _objective_primary: Label
var _objective_optional: Label
var _record_panel: PanelContainer
var _record_label: Label
var _start_button: Button
var _close_button: Button
var _top_rule: ColorRect


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = CARD_SIZE
	size = CARD_SIZE
	clip_contents = false
	if not _built:
		_build()


func _build() -> void:
	_built = true
	var panel := GalaxyUiKit.panel_box(GalaxyUiKit.CYAN, 20.0, true)
	panel.content_margin_left = 15.0
	panel.content_margin_right = 15.0
	panel.content_margin_top = 12.0
	panel.content_margin_bottom = 12.0
	panel.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	panel.shadow_size = 16.0
	panel.shadow_offset = Vector2(0, 6)
	panel.set_border_width_all(1)
	panel.border_width_left = 2
	panel.border_color = Color(0.50, 0.84, 1.0, 0.62)
	add_theme_stylebox_override("panel", panel)
	var col := VBoxContainer.new()
	col.name = "Content"
	col.add_theme_constant_override("separation", 5)
	col.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(col)

	# --- Kopfzeile: Missionsnummer + Statuschip + Schliessen -----------------
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(header)
	_level_number_label = GalaxyUiKit.label("MISSION 01 / 06", 9, GalaxyUiKit.WARM, 700, true, false, 1.3)
	_level_number_label.name = "LevelNumberLabel"
	_level_number_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_level_number_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_level_number_label)
	_status_chip = PanelContainer.new()
	_status_chip.name = "StatusChip"
	_status_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_status_chip)
	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 4)
	status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_chip.add_child(status_row)
	_status_dot = ColorRect.new()
	_status_dot.custom_minimum_size = Vector2(5, 5)
	_status_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_status_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_row.add_child(_status_dot)
	_status_label = GalaxyUiKit.label("VERFÜGBAR", 8, GalaxyUiKit.ICE, 700, true, false, 0.8)
	_status_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status_row.add_child(_status_label)
	_close_button = Button.new()
	_close_button.name = "CloseButton"
	_close_button.text = "×"
	_close_button.tooltip_text = "Missionskarte schließen (Esc)"
	_close_button.custom_minimum_size = Vector2(24, 22)
	_close_button.focus_mode = Control.FOCUS_ALL
	GalaxyUiKit.style_button(_close_button, "ghost", 15, GalaxyUiKit.CYAN, false, 600)
	_close_button.add_theme_stylebox_override("normal", GalaxyUiKit.button_box("ghost", "normal", GalaxyUiKit.CYAN))
	_close_button.pressed.connect(func() -> void: close_requested.emit())
	header.add_child(_close_button)

	# --- Titel + Untertitel + Beschreibung -----------------------------------
	_name_label = GalaxyUiKit.label("", 25, GalaxyUiKit.WHITE, 700, true)
	_name_label.name = "NameLabel"
	_name_label.add_theme_constant_override("letter_spacing", 1)
	_name_label.add_theme_constant_override("line_spacing", -4)
	_name_label.clip_text = true
	_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(_name_label)
	_subtitle_label = GalaxyUiKit.label("", 9, GalaxyUiKit.CYAN, 600, false, true, 1.1)
	_subtitle_label.name = "SubtitleLabel"
	col.add_child(_subtitle_label)
	_description_label = GalaxyUiKit.label("", 10, GalaxyUiKit.SOFT, 400)
	_description_label.name = "DescriptionLabel"
	_prep_wrap(_description_label, INNER_W)
	_description_label.max_lines_visible = 3
	_description_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_description_label.add_theme_constant_override("line_spacing", 1)
	col.add_child(_description_label)

	# --- Echtes Level-Vorschaubild mit Holo-Scanrahmen ----------------------
	_preview_frame = Control.new()
	_preview_frame.name = "PreviewFrame"
	_preview_frame.custom_minimum_size = Vector2(0, 166)
	_preview_frame.clip_contents = true
	_preview_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_preview_frame)
	var frame_bg := ColorRect.new()
	frame_bg.color = Color(0.01, 0.035, 0.065, 1.0)
	frame_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_frame.add_child(frame_bg)
	_preview_tex = TextureRect.new()
	_preview_tex.name = "PreviewImage"
	_preview_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_preview_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_preview_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_frame.add_child(_preview_tex)
	_preview_scan = HoloPreviewScan.new()
	_preview_scan.set_anchors_preset(Control.PRESET_FULL_RECT)
	_preview_scan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_frame.add_child(_preview_scan)
	_preview_tag = GalaxyUiKit.label("", 8, Color(0.90, 0.97, 1.0, 0.95), 700, true, false, 1.0)
	_preview_tag.name = "PreviewTag"
	_preview_tag.position = Vector2(11, 8)
	_preview_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_frame.add_child(_preview_tag)
	_preview_sector = GalaxyUiKit.label("HOTH // LIVE-ARCHIV", 7, Color(0.80, 0.92, 1.0, 0.72), 600, true, false, 0.8)
	_preview_sector.position = Vector2(11, 146)
	_preview_sector.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_frame.add_child(_preview_sector)

	# --- Schwierigkeit + Status-Zeile ---------------------------------------
	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 8)
	diff_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(diff_row)
	var diff_caption := GalaxyUiKit.label("SCHWIERIGKEIT", 8, GalaxyUiKit.MUTED, 700, true, false, 1.0)
	diff_caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	diff_row.add_child(diff_caption)
	_difficulty_row = HBoxContainer.new()
	_difficulty_row.add_theme_constant_override("separation", 5)
	_difficulty_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_difficulty_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_difficulty_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	diff_row.add_child(_difficulty_row)
	_pip_row = HBoxContainer.new()
	_pip_row.add_theme_constant_override("separation", 2)
	_pip_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_pip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_difficulty_row.add_child(_pip_row)
	for i in 5:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(15, 4)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pip_row.add_child(pip)
	_difficulty_label = GalaxyUiKit.label("", 10, GalaxyUiKit.WHITE, 700, true, false, 0.8)
	_difficulty_label.name = "DifficultyLabel"
	_difficulty_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_difficulty_row.add_child(_difficulty_label)
	var spacer_r := Control.new()
	spacer_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_difficulty_row.add_child(spacer_r)
	_objectives_count = GalaxyUiKit.label("", 8, GalaxyUiKit.MUTED, 600, true, false, 0.6)
	_objectives_count.name = "ObjectivesCountLabel"
	_objectives_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_difficulty_row.add_child(_objectives_count)

	# --- Kennzahlen: Wege + Wellen ------------------------------------------
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 8)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(stats)
	var routes_tile := _make_stat_tile("GEGNERWEGE", "RoutesValue", stats, GalaxyUiKit.CYAN)
	_routes_value = routes_tile.get_meta("value_label") as Label
	var waves_tile := _make_stat_tile("WELLEN", "WavesValue", stats, GalaxyUiKit.WARM)
	_waves_value = waves_tile.get_meta("value_label") as Label

	# --- Info-Zeilen: Gegner, Umgebung, Ziele ------------------------------
	_enemies_label = _make_info_row(col, "GEGNER", "EnemiesLabel", 2)
	_environment_label = _make_info_row(col, "UMGEBUNG", "EnvironmentLabel", 1)
	_objective_primary = _make_info_row(col, "MISSIONSZIEL", "ObjectivePrimaryLabel", 1)
	_objective_optional = GalaxyUiKit.label("", 8, GalaxyUiKit.MUTED, 400)
	_objective_optional.name = "ObjectiveOptionalLabel"
	_prep_wrap(_objective_optional, INNER_W - 86.0)
	_objective_optional.max_lines_visible = 2
	_objective_optional.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var obj_wrap := HBoxContainer.new()
	obj_wrap.add_theme_constant_override("separation", 0)
	obj_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(obj_wrap)
	var obj_pad := Control.new()
	obj_pad.custom_minimum_size = Vector2(86, 0)
	obj_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	obj_wrap.add_child(obj_pad)
	obj_wrap.add_child(_objective_optional)

	# --- Abschluss / Bestwertung / Freischalthinweis ------------------------
	_record_panel = PanelContainer.new()
	_record_panel.name = "RecordPanel"
	_record_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_record_panel.add_theme_stylebox_override("panel", GalaxyUiKit.inset_box(GalaxyUiKit.CYAN, true))
	col.add_child(_record_panel)
	_record_label = GalaxyUiKit.label("", 9, GalaxyUiKit.SOFT, 600)
	_record_label.name = "RecordLabel"
	_prep_wrap(_record_label, INNER_W - 22.0)
	_record_label.add_theme_constant_override("line_spacing", 1)
	_record_panel.add_child(_record_label)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(spacer)

	_start_button = Button.new()
	_start_button.name = "StartButton"
	_start_button.text = "MISSION STARTEN"
	_start_button.custom_minimum_size = Vector2(0, 40)
	_start_button.focus_mode = Control.FOCUS_ALL
	GalaxyUiKit.style_button(_start_button, "primary", 13, GalaxyUiKit.CYAN, true, 700)
	_start_button.pressed.connect(_on_start_pressed)
	col.add_child(_start_button)


func _make_stat_tile(caption: String, value_name: String, parent: HBoxContainer, accent: Color) -> PanelContainer:
	var tile := PanelContainer.new()
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.add_theme_stylebox_override("panel", GalaxyUiKit.inset_box(accent, false))
	parent.add_child(tile)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(row)
	var bar := ColorRect.new()
	bar.color = Color(accent.r, accent.g, accent.b, 0.85)
	bar.custom_minimum_size = Vector2(2, 26)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(box)
	var cap := GalaxyUiKit.label(caption, 7, GalaxyUiKit.MUTED, 700, true, false, 1.0)
	cap.add_theme_constant_override("line_spacing", -2)
	box.add_child(cap)
	var value := GalaxyUiKit.label("–", 14, GalaxyUiKit.WHITE, 700, true)
	value.name = value_name
	value.add_theme_constant_override("line_spacing", -3)
	box.add_child(value)
	tile.set_meta("value_label", value)
	return tile


func _make_info_row(parent: VBoxContainer, caption: String, value_name: String, max_lines: int) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var cap := GalaxyUiKit.label(caption, 8, GalaxyUiKit.MUTED, 700, true, false, 1.0)
	cap.custom_minimum_size = Vector2(86, 14)
	cap.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(cap)
	var value := GalaxyUiKit.label("", 9, GalaxyUiKit.SOFT, 500)
	value.name = value_name
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prep_wrap(value, INNER_W - 86.0)
	value.max_lines_visible = max_lines
	value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(value)
	return value


## Autowrap-Labels brauchen eine feste Startbreite, damit ihre Mindesthoehe im
## Container nicht gegen Breite 0 berechnet wird.
func _prep_wrap(label: Label, width: float) -> void:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = width
	label.size = Vector2(width, 10.0)


# --- Oeffentliche API ------------------------------------------------------

func show_mission(mission_details: Dictionary, animate: bool = true) -> void:
	if not _built:
		_build()
	if mission_details.is_empty():
		hide_card(true)
		return
	_details = mission_details.duplicate(true)
	_apply_details()
	_busy = false
	_showing = true
	_occluded = false
	visible = true
	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()
	_home_position = position
	modulate = Color(1, 1, 1, 1)
	if animate and is_inside_tree():
		modulate.a = 0.0
		position = _home_position + Vector2(24, 0)
		_anim_tween = create_tween()
		_anim_tween.set_ignore_time_scale(true)
		_anim_tween.set_parallel(true)
		_anim_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_anim_tween.tween_property(self, "modulate:a", 1.0, 0.20)
		_anim_tween.tween_property(self, "position", _home_position, 0.30)
		_anim_tween.tween_property(_preview_scan, "phase", 1.0, 0.60).from(0.0)
	else:
		modulate.a = 1.0
		position = _home_position
		_preview_scan.phase = 1.0
		_preview_scan.queue_redraw()


func refresh_mission(mission_details: Dictionary) -> void:
	if mission_details.is_empty() or not _showing:
		return
	_details = mission_details.duplicate(true)
	_apply_details()
	if not _occluded:
		modulate = Color(1, 1, 1, 1)


func hide_card(instant: bool = false) -> void:
	_showing = false
	_occluded = false
	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()
	if instant or not is_inside_tree():
		visible = false
		modulate = Color(1, 1, 1, 1)
		position = _home_position if _home_position != Vector2.ZERO else position
		return
	_anim_tween = create_tween()
	_anim_tween.set_ignore_time_scale(true)
	_anim_tween.set_parallel(true)
	_anim_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_anim_tween.tween_property(self, "modulate:a", 0.0, 0.13)
	_anim_tween.tween_property(self, "position:x", _home_position.x + 14.0, 0.13)
	_anim_tween.chain().tween_callback(func() -> void:
		if not _showing:
			visible = false)


## Blendet die Karte aus, wenn der gewaehlte Punkt auf der Planetenrueckseite liegt.
func set_occluded(hidden: bool) -> void:
	if not _showing:
		if hidden:
			visible = false
		return
	if hidden == _occluded:
		return
	_occluded = hidden
	if hidden:
		if _anim_tween != null and _anim_tween.is_valid():
			_anim_tween.kill()
		modulate.a = 0.0
		visible = false
	else:
		visible = true
		position = _home_position
		modulate = Color(1, 1, 1, 1)


func is_occluded() -> bool:
	return _occluded


func is_showing() -> bool:
	return _showing


func set_start_busy(busy: bool) -> void:
	_busy = busy
	_refresh_start_state()


func get_start_button() -> Button:
	return _start_button


func get_close_button() -> Button:
	return _close_button


func get_preview_texture() -> Texture2D:
	return _preview_tex.texture if _preview_tex != null else null


func get_details() -> Dictionary:
	return _details.duplicate(true)


func get_displayed_level_id() -> String:
	return str(_details.get("level_id", ""))


func is_start_disabled() -> bool:
	return _start_button == null or _start_button.disabled


# --- Innere Aktualisierung ------------------------------------------------

func _apply_details() -> void:
	var total := int(_details.get("level_total", 6))
	_level_number_label.text = "MISSION %02d / %02d" % [int(_details.get("level_number", 1)), total]
	_name_label.text = str(_details.get("name", "")).to_upper()
	_subtitle_label.text = str(_details.get("subtitle", "")).to_upper()
	_description_label.text = str(_details.get("description", ""))
	var status_col := GalaxyPlanetData.status_color(str(_details.get("status", GalaxyPlanetData.STATUS_AVAILABLE)))
	var chip_box := GalaxyUiKit.inset_box(status_col, true)
	chip_box.content_margin_left = 6.0
	chip_box.content_margin_right = 6.0
	chip_box.content_margin_top = 2.0
	chip_box.content_margin_bottom = 2.0
	_status_chip.add_theme_stylebox_override("panel", chip_box)
	_status_label.text = str(_details.get("status_text", ""))
	_status_label.add_theme_color_override("font_color", status_col)
	_status_dot.color = status_col

	var planet_id := str(_details.get("planet_id", "hoth"))
	var level_id := str(_details.get("level_id", ""))
	_preview_tex.texture = GalaxyPlanetData.preview_texture(planet_id, level_id)
	_preview_tag.text = "KARTENVORSCHAU // %02d" % int(_details.get("level_number", 1))
	_preview_sector.text = "%s // LIVE-ARCHIV 640×360" % str(_details.get("planet_name", "HOTH")).to_upper()

	var diff_col: Color = _details.get("difficulty_color", GalaxyUiKit.CYAN)
	var rank := clampi(int(_details.get("difficulty_rank", 1)), 1, 5)
	_difficulty_label.text = str(_details.get("difficulty", "")).to_upper()
	_difficulty_label.add_theme_color_override("font_color", diff_col)
	for i in _pip_row.get_child_count():
		var pip := _pip_row.get_child(i) as ColorRect
		if pip != null:
			pip.color = diff_col if i < rank else Color(1.0, 1.0, 1.0, 0.12)
	_routes_value.text = "%d Wege" % int(_details.get("route_count", 1))
	_waves_value.text = "%d Wellen" % int(_details.get("wave_count", 0))
	var optional: Array = _details.get("objective_optional", [])
	_objectives_count.text = "%d OPTIONAL" % optional.size()
	_enemies_label.text = str(_details.get("enemies_text", ""))
	_environment_label.text = str(_details.get("environment_text", ""))
	_objective_primary.text = str(_details.get("objective_primary", ""))
	if optional.is_empty():
		_objective_optional.visible = false
	else:
		_objective_optional.visible = true
		_objective_optional.text = "Optional: " + ", ".join(optional)

	var status := str(_details.get("status", GalaxyPlanetData.STATUS_AVAILABLE))
	var unlocked := bool(_details.get("unlocked", false))
	_record_label.text = str(_details.get("record_text", ""))
	_record_label.add_theme_color_override("font_color", status_col if status != GalaxyPlanetData.STATUS_LOCKED else GalaxyUiKit.SOFT)
	_record_panel.add_theme_stylebox_override("panel", GalaxyUiKit.inset_box(status_col, unlocked))
	_refresh_start_state()


func _refresh_start_state() -> void:
	if _start_button == null:
		return
	var unlocked := bool(_details.get("unlocked", false))
	_start_button.disabled = not unlocked or _busy
	_start_button.text = "MISSION STARTEN" if unlocked else "MISSION GESPERRT"
	_start_button.tooltip_text = "" if unlocked else "Gesperrt – schließe zuerst die vorherige Mission ab."
	_start_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not _start_button.disabled else Control.CURSOR_ARROW


func _on_start_pressed() -> void:
	if _busy or _details.is_empty():
		return
	if not bool(_details.get("unlocked", false)):
		return
	_busy = true
	_refresh_start_state()
	start_requested.emit(str(_details.get("planet_id", "")), str(_details.get("level_id", "")))


## Dekorativer Scan-/Rahmenueberzug ueber der Levelvorschau.
class HoloPreviewScan extends Control:
	var phase := 1.0
	var _time := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 4.0 or h < 4.0:
			return
		# Dezente Scanlinien.
		var y := 2.0
		while y < h:
			draw_line(Vector2(0, y), Vector2(w, y), Color(0.45, 0.84, 1.0, 0.05), 1.0)
			y += 3.0
		# Aufbau-Sweep (phase 0..1) plus langsamer Ruhe-Scan.
		var reveal_y := clampf(phase, 0.0, 1.0) * h
		if phase < 0.999:
			draw_rect(Rect2(0, 0, w, reveal_y), Color(0.01, 0.04, 0.075, 0.62), true)
			draw_line(Vector2(0, reveal_y), Vector2(w, reveal_y), Color(0.78, 0.96, 1.0, 0.90), 1.6)
			draw_rect(Rect2(0, reveal_y - 12.0, w, 12.0), Color(0.35, 0.82, 1.0, 0.12), true)
		else:
			var sy := fposmod(_time * 32.0, h + 26.0) - 13.0
			draw_rect(Rect2(0, sy - 9.0, w, 18.0), Color(0.40, 0.85, 1.0, 0.03), true)
			draw_line(Vector2(0, sy), Vector2(w, sy), Color(0.66, 0.93, 1.0, 0.15), 1.0)
		# Verlauf oben/unten fuer Lesbarkeit.
		draw_rect(Rect2(0, 0, w, 26.0), Color(0.01, 0.03, 0.06, 0.44), true)
		draw_rect(Rect2(0, h - 28.0, w, 28.0), Color(0.01, 0.03, 0.06, 0.42), true)
		# Eckklammern (warm-ice).
		var bc := Color(0.82, 0.96, 1.0, 0.86)
		var l := 14.0
		draw_line(Vector2(0, 0), Vector2(l, 0), bc, 1.8)
		draw_line(Vector2(0, 0), Vector2(0, l), bc, 1.8)
		draw_line(Vector2(w, 0), Vector2(w - l, 0), bc, 1.8)
		draw_line(Vector2(w, 0), Vector2(w, l), bc, 1.8)
		draw_line(Vector2(0, h), Vector2(l, h), bc, 1.8)
		draw_line(Vector2(0, h), Vector2(0, h - l), bc, 1.8)
		draw_line(Vector2(w, h), Vector2(w - l, h), bc, 1.8)
		draw_line(Vector2(w, h), Vector2(w, h - l), bc, 1.8)
		draw_line(Vector2(w - 42.0, 0), Vector2(w, 0), Color(1.0, 0.78, 0.46, 0.9), 2.0)
		# Feine Skalenstriche am unteren Rand.
		for i in 12:
			var tx := 16.0 + float(i) * (w - 32.0) / 11.0
			draw_line(Vector2(tx, h), Vector2(tx, h - (5.0 if i % 3 == 0 else 2.5)), Color(0.72, 0.92, 1.0, 0.32), 1.0)
