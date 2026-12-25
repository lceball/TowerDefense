class_name GuidePanel
extends CanvasLayer
## Vollständiges Handbuch „Hilfe & Anleitung“ (aus Hauptmenü und Pausenmenü).
## Native Controls: Ziel, Türme, Gegner, aktuelle Tastenbelegung und Tipps.
## Esc oder „Schließen“ schließt das Handbuch.

signal closed

const GUIDE_WIDTH := 856.0
const GUIDE_HEIGHT := 640.0

var _root: Control
var _panel: PanelContainer
var _context_label: Label
var _content: VBoxContainer
var _scroll: ScrollContainer
var _close_icon: Button
var _close_button: Button
var _open: bool = false
var _tween: Tween = null


func _ready() -> void:
	layer = 65
	_build()
	_root.visible = false


# --- Öffentliche Steuerung ----------------------------------------------------

## Öffnet das Handbuch. keys = aktuelle Tastenbelegung (leer = Standardtasten).
func open(context: String = "", keys: Dictionary = {}) -> void:
	if not is_inside_tree():
		return
	_context_label.text = context
	_fill_content(keys)
	_open = true
	_root.visible = true
	_layout()
	_scroll.scroll_vertical = 0
	_root.modulate.a = 0.0
	_panel.scale = Vector2(0.99, 0.99)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_ignore_time_scale(true)
	_tween.set_parallel(true)
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_root, "modulate:a", 1.0, 0.16)
	_tween.tween_property(_panel, "scale", Vector2.ONE, 0.16)
	_close_icon.grab_focus.call_deferred()


func close() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_open = false
	_root.visible = false
	_root.modulate.a = 1.0
	_panel.scale = Vector2.ONE


func is_open() -> bool:
	return _open


func get_close_button() -> Button:
	return _close_button


func _input(event: InputEvent) -> void:
	if not _open or not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_request_close()


func _request_close() -> void:
	close()
	closed.emit()


# --- Aufbau -------------------------------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UIStyle.build_theme()
	add_child(_root)
	_root.resized.connect(_layout)

	var dim := ColorRect.new()
	dim.color = Color(2.0 / 255.0, 6.0 / 255.0, 12.0 / 255.0, 0.68)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)

	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.sheet_box(), 0, 0, 0, 0))
	center.add_child(_panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 0)
	_panel.add_child(outer)

	# Kopf
	var head_margin := MarginContainer.new()
	head_margin.add_theme_constant_override("margin_left", 20)
	head_margin.add_theme_constant_override("margin_right", 14)
	head_margin.add_theme_constant_override("margin_top", 12)
	head_margin.add_theme_constant_override("margin_bottom", 10)
	outer.add_child(head_margin)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head_margin.add_child(head)
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(36, 36)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", UIStyle.icon_badge_box(UIStyle.WAVE, 11.0))
	var badge_glyph := UIStyle.label("?", 16, UIStyle.WAVE, 700)
	badge_glyph.add_theme_font_override("font", UIStyle.icon_font(700))
	badge_glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(badge_glyph)
	head.add_child(badge)
	var title_col := VBoxContainer.new()
	title_col.add_theme_constant_override("separation", 1)
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_col)
	title_col.add_child(UIStyle.eyebrow("Feldhandbuch · Echo Base", UIStyle.EYEBROW))
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 12)
	title_col.add_child(title_row)
	title_row.add_child(UIStyle.label("Hilfe & Anleitung", 22, UIStyle.TEXT_BRIGHT, 700, true))
	_context_label = UIStyle.label("", 12, UIStyle.MUTED)
	_context_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(_context_label)
	_close_icon = Button.new()
	_close_icon.text = "✕"
	_close_icon.tooltip_text = "Schließen (Esc)"
	_close_icon.custom_minimum_size = Vector2(32, 32)
	_close_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_close_icon.focus_mode = Control.FOCUS_ALL
	UIStyle.apply_button(_close_icon,
		UIStyle.icon_button_box(16.0, false, false),
		UIStyle.icon_button_box(16.0, true, false),
		UIStyle.icon_button_box(16.0, true, true),
		UIStyle.icon_button_box(16.0, false, false),
		UIStyle.ICON_TEXT, 14, 600, false, Color.WHITE, Color.WHITE, null, 16.0)
	_close_icon.add_theme_font_override("font", UIStyle.icon_font(600))
	_close_icon.pressed.connect(_request_close)
	head.add_child(_close_icon)

	outer.add_child(_divider(UIStyle.DIVIDER))

	# Inhalt (scrollbar)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.follow_focus = true
	outer.add_child(_scroll)
	var content_margin := MarginContainer.new()
	content_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_margin.add_theme_constant_override("margin_left", 24)
	content_margin.add_theme_constant_override("margin_right", 24)
	content_margin.add_theme_constant_override("margin_top", 16)
	content_margin.add_theme_constant_override("margin_bottom", 18)
	_scroll.add_child(content_margin)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 0)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_margin.add_child(_content)

	outer.add_child(_divider(UIStyle.DIVIDER))

	# Fuß
	var foot_margin := MarginContainer.new()
	foot_margin.add_theme_constant_override("margin_left", 24)
	foot_margin.add_theme_constant_override("margin_right", 20)
	foot_margin.add_theme_constant_override("margin_top", 11)
	foot_margin.add_theme_constant_override("margin_bottom", 11)
	outer.add_child(foot_margin)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	foot_margin.add_child(foot)
	var hint := UIStyle.label("Esc schließt das Handbuch", 11, UIStyle.FOOTER_TEXT, 500, true)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(hint)
	_close_button = Button.new()
	_close_button.text = "Schließen"
	_close_button.focus_mode = Control.FOCUS_ALL
	_close_button.custom_minimum_size = Vector2(120, 0)
	UIStyle.apply_button(_close_button,
		UIStyle.padded(UIStyle.dialog_button_box("primary", false), 18, 9, 18, 9),
		UIStyle.padded(UIStyle.dialog_button_box("primary", true), 18, 9, 18, 9),
		UIStyle.padded(UIStyle.dialog_button_box("primary", true), 18, 9, 18, 9),
		UIStyle.padded(UIStyle.dialog_button_box("primary", false), 18, 9, 18, 9),
		Color.WHITE, 13, 600, true, null, null, null, 9.0)
	UIStyle.attach_motion(_close_button, 1.02, 0.98)
	_close_button.pressed.connect(_request_close)
	foot.add_child(_close_button)

	_layout.call_deferred()


func _layout() -> void:
	if _panel == null:
		return
	var view := Vector2(1280, 720)
	if is_inside_tree():
		view = get_viewport().get_visible_rect().size
	if _root.size.x > 0.0 and _root.size.y > 0.0:
		view = _root.size
	_panel.custom_minimum_size = Vector2(minf(GUIDE_WIDTH, maxf(340.0, view.x - 40.0)), minf(GUIDE_HEIGHT, maxf(320.0, view.y - 40.0)))
	_panel.pivot_offset = _panel.size * 0.5


# --- Inhalt -------------------------------------------------------------------

func _fill_content(keys: Dictionary) -> void:
	for child in _content.get_children():
		_content.remove_child(child)
		child.free()

	_content.add_child(_paragraph("Echo Base unter Beschuss: Die imperiale Armee rückt über den verschneiten Pfad auf den Schildgenerator vor. Deine Türme und dein Geschick entscheiden, ob die geheime Basis hält.", 13, UIStyle.TEXT_SOFT, 0, 14))

	# Ziel
	var goal := _section("Ziel der Schlacht", "◎", UIStyle.WAVE)
	goal.add_child(_paragraph("Halte zehn Wellen stand. Du beginnst mit 20 Leben; jeder Gegner, der Echo Base erreicht, kostet Leben. Ein AT-AT zerstört die Basis sofort. Nach der zehnten Welle ist die Schlacht gewonnen.", 13, UIStyle.TEXT_SOFT, 0, 12))
	_content.add_child(goal)

	# Türme
	var towers := _section("Türme", "✦", UIStyle.ACCENT)
	for type in GameData.tower_types():
		towers.add_child(_tower_row(type))
	towers.add_child(_paragraph("Jeder Turm lässt sich bis Stufe 3 ausbauen. Ein Klick auf einen gebauten Turm zeigt Reichweite, Werte und die Knöpfe für Ausbau und Verkauf.", 12, UIStyle.HINT, 8, 12))
	_content.add_child(towers)

	# Gegner
	var enemies := _section("Gegner", "⌖", UIStyle.WARNING)
	var enemy_info := {
		"stormtrooper": ["Standard", "Viele, aber schwach. Klon-Soldaten sind ihr bester Konter."],
		"atSt": ["Gepanzert", "Schneller Läufer mit Panzerung. Der Klon-Schwere bremst ihn, Lichtschwertwürfe treffen hart."],
		"atAt": ["Boss · Welle 10", "3600 Leben und schwere Panzerung. Er erreicht das Tor: Die Schlacht ist verloren."],
	}
	for etype in GameData.ENEMY_ORDER:
		var def: Dictionary = GameData.ENEMIES[etype]
		var info: Array = enemy_info.get(etype, ["", ""])
		var stats := "Leben %d · Belohnung %d · Panzerung %d" % [int(float(def["hp"])), int(def["reward"]), int(float(def.get("armor", 0.0)))]
		enemies.add_child(_enemy_row(str(def["name"]), str(info[0]), str(info[1]), stats, GameData.enemy_color(etype)))
	_content.add_child(enemies)

	# Steuerung
	var controls := _section("Steuerung", "⌨", UIStyle.EYEBROW)
	var key_grid := GridContainer.new()
	key_grid.columns = 2
	key_grid.add_theme_constant_override("h_separation", 22)
	key_grid.add_theme_constant_override("v_separation", 5)
	key_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for action in GameSettings.ACTIONS:
		var id := str(action["id"])
		var code := int(keys.get(id, action["key"]))
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 8)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var keycap := PanelContainer.new()
		keycap.custom_minimum_size = Vector2(64, 22)
		keycap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		keycap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		keycap.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.keycap_box(), 6, 2, 6, 3))
		var key_label := UIStyle.label(GameSettings.key_label(code), 11, UIStyle.KEYCAP_TEXT, 600, true)
		key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		keycap.add_child(key_label)
		cell.add_child(keycap)
		var desc := UIStyle.label(str(action["label"]), 12, UIStyle.TEXT_SOFT)
		desc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc.clip_text = true
		cell.add_child(desc)
		key_grid.add_child(cell)
	controls.add_child(key_grid)
	controls.add_child(_paragraph("Kamera: Linke Maustaste ziehen dreht und kippt die Ansicht. Rechte Maustaste oder Shift + Ziehen verschiebt sie. Das Mausrad zoomt. Doppelklick oder 0 setzt den Blick zurück.", 12, UIStyle.HINT, 10, 2))
	controls.add_child(_paragraph("Esc hebt zuerst die Bauauswahl auf, schließt dann die Hilfe und öffnet sonst die Einstellungen. Die Tasten lassen sich in den Einstellungen frei neu belegen.", 12, UIStyle.HINT, 0, 12))
	_content.add_child(controls)

	# Tipps
	var tips := _section("Tipps für die Verteidigung", "★", UIStyle.SUCCESS_BRIGHT)
	for tip in [
		"Klon-Soldaten an die Kurven stellen: Dort laufen Gegner am längsten durch ihre Reichweite.",
		"Klon-Schwere bremsen gepanzerte Ziele und erhöhen den Schaden gegen sie.",
		"Jedi kämpfen zuerst nur im Nahkampf – ab Stufe 2 werfen sie ihr Lichtschwert mit Flächenschaden.",
		"Autostart und Tempo (1× bis 4×) steuerst du im Wellen-Dock oben rechts.",
		"Mit dem Knopf „Ⅱ“ oben links öffnest du jederzeit das Pausenmenü.",
	]:
		tips.add_child(_bullet(tip))
	_content.add_child(_margin(tips, 0, 0, 0, 6))


func _tower_row(type: String) -> Control:
	var def: Dictionary = GameData.tower(type)
	var color := GameData.tower_color(type)
	var st: Dictionary = GameData.tower_stats(type, 1)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(_margin(_color_bar(color), 0, 3, 0, 3))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	col.add_child(head)
	head.add_child(UIStyle.label(str(def["name"]), 14, UIStyle.TEXT, 700, true))
	var cost_chip := PanelContainer.new()
	cost_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cost_chip.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.chip_box(UIStyle.CREDITS), 7, 1, 7, 2))
	cost_chip.add_child(UIStyle.label("%d Credits" % int(def["cost"]), 11, UIStyle.CREDITS, 500, true))
	head.add_child(cost_chip)
	col.add_child(UIStyle.label(str(def["desc"]), 12, UIStyle.TEXT_SOFT))
	var stat_parts: Array[String] = ["RW %d" % int(round(float(st["range"]) / GameData.PX)), "Schaden %s" % _fmt(float(st["damage"])), "Feuerrate %s/s" % _fmt(float(st["fire_rate"]))]
	if float(st.get("slow", 0.0)) > 0.0:
		stat_parts.append("bremst auf %d %%" % int(round((1.0 - float(st["slow"])) * 100.0)))
	if float(st.get("splash", 0.0)) > 0.0:
		stat_parts.append("Flächenschaden")
	if float(st.get("min_range", 0.0)) > 0.0:
		stat_parts.append("Mindestreichweite")
	col.add_child(UIStyle.label(" · ".join(stat_parts), 11, UIStyle.HINT_DIM))
	return _margin(row, 0, 5, 0, 5)


func _enemy_row(enemy_name: String, tag: String, desc: String, stats: String, color: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(_margin(_color_bar(color, Color(0.12, 0.18, 0.28)), 0, 3, 0, 3))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	col.add_child(head)
	head.add_child(UIStyle.label(enemy_name, 14, UIStyle.TEXT, 700, true))
	var tag_color := UIStyle.WARNING if tag.begins_with("Boss") else UIStyle.CHIP_NEUTRAL_BORDER
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.chip_box(tag_color), 7, 1, 7, 2))
	chip.add_child(UIStyle.label(tag, 11, UIStyle.WARNING if tag.begins_with("Boss") else UIStyle.TEXT_SOFT, 500, true))
	head.add_child(chip)
	col.add_child(UIStyle.label(desc, 12, UIStyle.TEXT_SOFT))
	col.add_child(UIStyle.label(stats, 11, UIStyle.HINT_DIM, 400, true))
	return _margin(row, 0, 5, 0, 5)


func _fmt(value: float) -> String:
	if absf(value - roundf(value)) < 0.05:
		return str(int(roundf(value)))
	return ("%.1f" % value).replace(".", ",")


func _section(title: String, glyph: String, color: Color) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var icon := PanelContainer.new()
	icon.custom_minimum_size = Vector2(22, 22)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.add_theme_stylebox_override("panel", UIStyle.icon_badge_box(color, 7.0))
	var glyph_label := UIStyle.label(glyph, 11, color, 700)
	glyph_label.add_theme_font_override("font", UIStyle.icon_font(700))
	glyph_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.add_child(glyph_label)
	head.add_child(icon)
	var title_label := UIStyle.label(title.to_upper(), 13, UIStyle.TEXT_BRIGHT, 700, true, false, 1.4)
	title_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title_label)
	box.add_child(head)
	box.add_child(_margin(_divider(UIStyle.ROW_DIVIDER), 0, 4, 0, 6))
	return box


func _paragraph(text: String, size: int, color: Color, top: int, bottom: int) -> Control:
	var label := UIStyle.label(text, size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing", 3)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return _margin(label, 0, top, 0, bottom)


func _bullet(text: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var dot := UIStyle.label("▸", 12, UIStyle.SUCCESS_BRIGHT, 700)
	dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(dot)
	var label := UIStyle.label(text, 12, UIStyle.TEXT_SOFT)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_constant_override("line_spacing", 2)
	row.add_child(label)
	return _margin(row, 0, 2, 0, 2)


func _color_bar(color: Color, back: Color = Color(0.16, 0.22, 0.32)) -> PanelContainer:
	var wrap := PanelContainer.new()
	wrap.custom_minimum_size = Vector2(5, 0)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_theme_stylebox_override("panel", UIStyle.flat_box(color, 2.5))
	return wrap


func _margin(child: Control, left: int, top: int, right: int, bottom: int) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", left)
	margin.add_theme_constant_override("margin_top", top)
	margin.add_theme_constant_override("margin_right", right)
	margin.add_theme_constant_override("margin_bottom", bottom)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(child)
	return margin


func _divider(color: Color) -> ColorRect:
	var line := ColorRect.new()
	line.color = color
	line.custom_minimum_size = Vector2(0, 1)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line
