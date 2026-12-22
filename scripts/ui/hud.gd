class_name HUD
extends CanvasLayer
## Native Control-HUD im Design des alten Spiels "Echo Base – Schlacht von Hoth".
## Aufbau wie in der alten index.html: Status-Dock oben links, Wellen-Dock oben rechts,
## Bau-Dock unten links, Turm-Dock rechts, Hinweis-Pille, Hilfe, Phasen-Badge, Pause-Badge,
## Boss-Leiste, Toast und End-Overlay. Das HUD ändert keinen Spielzustand; es meldet
## Bedienung über Signale an Game.

signal start_wave_pressed
signal build_type_selected(type: String)
signal speed_selected(speed: int)
signal autostart_toggled(enabled: bool)
signal sound_pressed
signal reset_view_pressed
signal settings_pressed
signal upgrade_pressed
signal sell_pressed
signal new_game_pressed
signal main_menu_pressed

const DOCK_MARGIN := 12.0
const WAVE_DOCK_WIDTH := 300.0
const TOWER_DOCK_WIDTH := 232.0
const CARD_WIDTH := 188.0
const CARD_HEIGHT := 93.0
const HELP_WIDTH := 340.0
const TOWER_IDLE_TEXT := "Kein Turm ausgewählt. Baue einen Turm auf eine freie Schneefläche."
const VIEW_HINT_BOLD := ["Ziehen:", "Rechts ziehen:", "Rad:", "0:"]
const VIEW_HINT_TEXT := [" drehen & kippen · ", " verschieben · ", " zoomen · ", " zurücksetzen"]
const HELP_TEXT := "[p][b]Türme bauen:[/b] Turm in der Leiste unten links wählen und auf eine freie Schneefläche klicken.[/p][p][b]Turm:[/b] Turm anklicken, um ihn rechts zu verbessern oder zu verkaufen.[/p][p][b]Ansicht:[/b] Mit der linken Maustaste auf das Spielfeld ziehen zum Drehen und Kippen, mit der rechten Maustaste (oder Shift + Ziehen) verschieben, mit dem Mausrad zoomen. Die Größe der Welt bleibt beim Drehen fest. Doppelklick oder [b]0[/b] setzt die Ansicht zurück. [b]Q[/b]/[b]E[/b] drehen, [b]R[/b]/[b]F[/b] kippen (auch gedrückt halten).[/p][p][b]Tasten:[/b] [b]1[/b] Blaster, [b]2[/b] Ionenkanone, [b]3[/b] Artillerie, [b]U[/b] Upgrade, [b]Leertaste[/b] Welle starten, [b]A[/b] Autostart, [b]+[/b] / [b]-[/b] Tempo, [b]M[/b] Ton, [b]P[/b] Einstellungen, [b]Esc[/b] Auswahl aufheben (bei leerer Auswahl Einstellungen öffnen). Alle Tasten lassen sich in den Einstellungen ändern.[/p]"
const TOAST_DURATION := 1.7

var _root: Control

# Status-Dock
var _credits_value: Label
var _lives_value: Label
var _wave_value: Label
var _enemies_value: Label
var _towers_value: Label
var _icon_buttons: Dictionary = {}
var _sound_button: Button
var _help_button: Button
var _sound_muted := false

# Wellen-Dock
var _wave_button: Button
var _wave_bar: HudProgressBar
var _wave_info: Label
var _speed_buttons: Dictionary = {}
var _autostart_button: Button
var _auto_box: PanelContainer
var _auto_check_label: Label
var _auto_state_label: Label
var _speed := 1
var _autostart := false
var _wave_running := false

# Bau-Dock
var _cards: Dictionary = {}
var _keycaps: Dictionary = {}
var _build_credits := 0
var _selected_build := ""
var _available_types: Array[String] = []

# Turm-Dock
var _tower_info: RichTextLabel
var _upgrade_button: Button
var _sell_button: Button

# Hinweis, Hilfe, Badges, Boss, Toast
var _view_hint: PanelContainer
var _help_panel: PanelContainer
var _help_label: RichTextLabel
var _phase_badge: PanelContainer
var _phase_badge_label: Label
var _pause_badge: PanelContainer
var _pause_label: Label
var _pause_text := "Pausiert"
var _boss_bar: PanelContainer
var _boss_title: Label
var _boss_progress: HudProgressBar
var _boss_visible := false
var _toast: PanelContainer
var _toast_label: Label
var _toast_tween: Tween = null

# End-Overlay
var _end_overlay: Control
var _end_title: Label
var _end_text: Label
var _end_primary_button: Button
var _end_menu_button: Button


func _ready() -> void:
	layer = 10
	_build_interface()
	set_build_state(0, "", GameData.tower_types())


# --- Öffentliche Schnittstelle: Status --------------------------------------

func set_resources(value: int) -> void:
	_credits_value.text = str(value)


func set_lives(value: int) -> void:
	_lives_value.text = str(value)


func set_wave(wave: int, total: int = -1) -> void:
	var max_waves := total if total > 0 else GameData.total_waves()
	_wave_value.text = "%d / %d" % [maxi(0, wave), max_waves]


func set_enemies_remaining(count: int) -> void:
	_enemies_value.text = str(maxi(0, count))


func set_towers(count: int) -> void:
	_towers_value.text = str(maxi(0, count))


func set_sound_muted(muted: bool) -> void:
	_sound_muted = muted
	var color := Color(0.561, 0.639, 0.722, 0.42) if muted else UIStyle.ICON_TEXT
	_sound_button.add_theme_color_override("font_color", color)
	_sound_button.add_theme_color_override("font_focus_color", color)


func is_sound_muted() -> bool:
	return _sound_muted


# --- Wellen-Dock --------------------------------------------------------------

func set_wave_ready(next_wave: int, enemy_count: int, label: String = "", start_bonus: int = -1) -> void:
	_wave_running = false
	_wave_button.disabled = false
	_wave_button.text = "Welle %d starten" % next_wave
	_wave_bar.progress = 0.0
	if label.is_empty():
		_wave_info.text = "Nächste Welle: %d Gegner" % enemy_count
	elif start_bonus >= 0:
		_wave_info.text = "Nächste: %s · Startbonus %d Credits" % [label, start_bonus]
	else:
		_wave_info.text = "Nächste: %s · %d Gegner" % [label, enemy_count]


## Freier Infotext im Wellen-Dock (z. B. Autostart-Countdown).
func set_wave_info(text: String) -> void:
	_wave_info.text = text


func get_pause_badge_text() -> String:
	return _pause_text


func set_pause_badge_text(text: String) -> void:
	_pause_text = text
	_pause_label.text = text.to_upper()


func set_wave_running(wave: int) -> void:
	_wave_running = true
	_wave_button.disabled = true
	_wave_button.text = "Welle %d läuft" % wave
	_wave_bar.progress = 0.0


func update_wave_progress(spawned: int, total: int, progress: float, label: String = "") -> void:
	if not _wave_running:
		return
	if label.is_empty():
		_wave_info.text = "Gegner erscheinen: %d / %d" % [spawned, total]
	else:
		_wave_info.text = "Gegner erscheinen: %d / %d · %s" % [spawned, total, label]
	_wave_bar.progress = progress


func show_wave_stopped() -> void:
	_wave_running = false
	_wave_button.disabled = true
	_wave_button.text = "Spiel beendet"
	_wave_info.text = "Keine aktive Welle"
	_wave_bar.progress = 0.0


func show_all_waves_done() -> void:
	_wave_running = false
	_wave_button.disabled = true
	_wave_button.text = "Alle Wellen beendet"
	_wave_info.text = ""
	_wave_bar.progress = 1.0


func set_speed(speed: int) -> void:
	_speed = maxi(1, speed)
	for value in _speed_buttons:
		_style_speed_button(_speed_buttons[value], int(value) == _speed)


func get_speed() -> int:
	return _speed


func set_autostart(enabled: bool) -> void:
	_autostart = enabled
	_style_autostart()


func is_autostart() -> bool:
	return _autostart


# --- Bau-Dock -----------------------------------------------------------------

## Aktualisiert Kosten, Auswahl und Verfügbarkeit der drei Baukarten.
func set_build_state(credits: int, selected_type: String, available_types: Array[String]) -> void:
	_build_credits = credits
	_selected_build = selected_type
	_available_types = available_types.duplicate()
	for type in _cards:
		var card: Button = _cards[type]
		var def: Dictionary = GameData.tower(type)
		var selected: bool = type == selected_type
		card.disabled = credits < int(def["cost"]) and not selected
		card.add_theme_stylebox_override("normal", UIStyle.card_selected_box() if selected else UIStyle.card_box())
		card.add_theme_stylebox_override("hover", UIStyle.card_selected_box() if selected else UIStyle.card_hover_box())
		card.add_theme_stylebox_override("pressed", UIStyle.card_selected_box() if selected else UIStyle.card_hover_box())
		card.add_theme_stylebox_override("disabled", UIStyle.card_box())
		card.modulate = Color(1.0, 1.0, 1.0, 0.48) if (card.disabled and not selected) else Color.WHITE
		card.set_meta("unavailable_tooltip", not available_types.has(type))
	_refresh_build_tooltips()


func _refresh_build_tooltips() -> void:
	for type in _cards:
		var card: Button = _cards[type]
		var def: Dictionary = GameData.tower(type)
		if _available_types.has(type):
			card.tooltip_text = "%s bauen – Taste %s" % [def["name"], GameSettings.key_label(int(_keycaps[type]["keycode"]))]
		else:
			card.tooltip_text = "%s bauen – nicht verfügbar" % def["name"]


func set_hotkey_labels(labels: Dictionary) -> void:
	for type in _keycaps:
		var entry: Dictionary = _keycaps[type]
		entry["keycode"] = int(labels.get(type, 0))
		var key_label: Label = entry["label"]
		key_label.text = GameSettings.key_label(int(entry["keycode"]))
	_refresh_build_tooltips()


## Kurze Toast-Meldung (unten mittig), wie die alte Funktion toast().
func toast(text: String) -> void:
	_toast_label.text = text
	_toast.visible = true
	_toast.modulate.a = 0.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.set_ignore_time_scale(true)
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.2)
	_toast_tween.tween_interval(TOAST_DURATION)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.25)
	_toast_tween.tween_callback(func() -> void: _toast.visible = false)


func get_toast_text() -> String:
	return _toast_label.text


func is_toast_visible() -> bool:
	return _toast.visible


# --- Turm-Dock ----------------------------------------------------------------

func show_tower_idle() -> void:
	_tower_info.text = TOWER_IDLE_TEXT
	_upgrade_button.text = "Upgrade"
	_sell_button.text = "Verkaufen"
	_set_tower_button_enabled(_upgrade_button, false)
	_set_tower_button_enabled(_sell_button, false)


## Zeigt Turmdaten; Werte werden von Game geliefert (Schritt 4 füllt sie).
func show_tower_info(html: String, upgrade_text: String, upgrade_enabled: bool, sell_text: String, sell_enabled: bool) -> void:
	_tower_info.text = html
	_upgrade_button.text = upgrade_text
	_set_tower_button_enabled(_upgrade_button, upgrade_enabled)
	_sell_button.text = sell_text
	_set_tower_button_enabled(_sell_button, sell_enabled)


# --- Badges, Hilfe, Boss, End-Overlay -----------------------------------------

func set_phase_badge(text: String) -> void:
	if text.is_empty():
		_phase_badge.visible = false
		return
	_phase_badge_label.text = text
	_phase_badge.visible = true


func set_pause_badge(visible_now: bool) -> void:
	_pause_badge.visible = visible_now


func set_help_visible(show_help: bool) -> void:
	_help_panel.visible = show_help
	_apply_icon_button_style(_help_button, "?", 14, false, show_help)


func toggle_help() -> void:
	set_help_visible(not _help_panel.visible)


func is_help_visible() -> bool:
	return _help_panel.visible


func show_boss_bar(title_text: String, ratio: float) -> void:
	_boss_visible = true
	_boss_title.text = title_text
	_boss_progress.progress = ratio
	_boss_bar.visible = true
	_layout_phase_badge()


func update_boss_bar(title_text: String, ratio: float) -> void:
	_boss_title.text = title_text
	_boss_progress.progress = ratio


func hide_boss_bar() -> void:
	_boss_visible = false
	_boss_bar.visible = false
	_layout_phase_badge()


func is_boss_bar_visible() -> bool:
	return _boss_bar.visible


func get_boss_title_text() -> String:
	return _boss_title.text


func get_boss_ratio() -> float:
	return _boss_progress.progress


func show_end_overlay(victory: bool, wave: int, lives: int) -> void:
	if victory:
		_end_title.text = "Echo Base hält!"
		_end_title.add_theme_color_override("font_color", UIStyle.TEXT_BRIGHT)
		_end_text.text = "Der AT-AT liegt im Schnee. Die Schlacht von Hoth ist gewonnen – %d von %d Wellen abgewehrt, %d Leben übrig." % [GameData.total_waves(), GameData.total_waves(), lives]
	else:
		_end_title.text = "Echo Base gefallen"
		_end_title.add_theme_color_override("font_color", UIStyle.DANGER_TEXT)
		_end_text.text = "Die imperiale Armee hat den Eingang gestürmt. Du hast Welle %d von %d erreicht." % [maxi(1, wave), GameData.total_waves()]
	_end_primary_button.text = "Neue Schlacht"
	set_help_visible(false)
	_phase_badge.visible = false
	hide_boss_bar()
	_end_overlay.visible = true
	_end_overlay.modulate.a = 0.0
	var tween := create_tween()
	tween.set_ignore_time_scale(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_end_overlay, "modulate:a", 1.0, 0.24)
	_end_primary_button.grab_focus()


func hide_end_overlay() -> void:
	_end_overlay.visible = false


func is_end_overlay_visible() -> bool:
	return _end_overlay.visible


func get_end_title() -> String:
	return _end_title.text


func get_end_text() -> String:
	return _end_text.text


# --- Ein-/Ausblenden ----------------------------------------------------------

## Blendet das HUD ein (Start einer Schlacht).
func play_enter() -> void:
	visible = true
	_root.modulate.a = 0.0
	var tween := create_tween()
	tween.set_ignore_time_scale(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_root, "modulate:a", 1.0, 0.28)


## Blendet das HUD sofort aus und setzt flüchtige Elemente zurück (Rückkehr ins Menü).
func hide_immediately() -> void:
	visible = false
	_root.modulate.a = 1.0
	set_help_visible(false)
	set_pause_badge(false)
	set_phase_badge("")
	hide_boss_bar()
	hide_end_overlay()
	_toast.visible = false


# --- Getter für Tests ---------------------------------------------------------

func get_upgrade_button() -> Button:
	return _upgrade_button


func get_sell_button() -> Button:
	return _sell_button


func get_wave_button() -> Button:
	return _wave_button


func get_card(type: String) -> Button:
	return _cards.get(type, null)


func is_card_selected(type: String) -> bool:
	var card: Button = _cards.get(type, null)
	if card == null:
		return false
	return card.get_theme_stylebox("normal") is GlassStyleBox and (card.get_theme_stylebox("normal") as GlassStyleBox).border_color == UIStyle.ACCENT


func get_speed_button(speed: int) -> Button:
	return _speed_buttons.get(speed, null)


func get_autostart_button() -> Button:
	return _autostart_button


func get_icon_button(id: String) -> Button:
	return _icon_buttons.get(id, null)


func get_phase_badge_text() -> String:
	return _phase_badge_label.text


func is_phase_badge_visible() -> bool:
	return _phase_badge.visible


func is_pause_badge_visible() -> bool:
	return _pause_badge.visible


func get_credits_value() -> String:
	return _credits_value.text


func get_lives_value() -> String:
	return _lives_value.text


func get_wave_value() -> String:
	return _wave_value.text


func get_enemies_value() -> String:
	return _enemies_value.text


func get_towers_value() -> String:
	return _towers_value.text


func get_wave_info_text() -> String:
	return _wave_info.text


func get_wave_progress() -> float:
	return _wave_bar.progress


func get_tower_info_text() -> String:
	return _tower_info.text


func get_help_text() -> String:
	return _help_label.text


func get_end_primary_button() -> Button:
	return _end_primary_button


func get_end_menu_button() -> Button:
	return _end_menu_button


func is_autostart_on() -> bool:
	return _autostart


# --- Aufbau -------------------------------------------------------------------

func _build_interface() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_stats_dock()
	_build_wave_dock()
	_build_build_dock()
	_build_tower_dock()
	_build_view_hint()
	_build_help()
	_build_phase_badge()
	_build_pause_badge()
	_build_boss_bar()
	_build_toast()
	_build_end_overlay()
	show_tower_idle()
	set_speed(1)
	set_autostart(false)
	set_sound_muted(false)


func _build_stats_dock() -> void:
	var dock := PanelContainer.new()
	dock.name = "StatsDock"
	dock.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.dock_box(), 6, 6, 7, 6))
	dock.mouse_filter = Control.MOUSE_FILTER_STOP
	dock.anchor_left = 0.0
	dock.anchor_top = 0.0
	dock.anchor_right = 0.0
	dock.anchor_bottom = 0.0
	dock.offset_left = DOCK_MARGIN
	dock.offset_top = DOCK_MARGIN
	dock.offset_right = DOCK_MARGIN
	dock.offset_bottom = DOCK_MARGIN
	dock.grow_horizontal = Control.GROW_DIRECTION_END
	dock.grow_vertical = Control.GROW_DIRECTION_END
	_root.add_child(dock)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock.add_child(row)

	_credits_value = _add_stat_cell(row, "Credits", UIStyle.CREDITS)
	_lives_value = _add_stat_cell(row, "Leben", UIStyle.LIVES)
	_wave_value = _add_stat_cell(row, "Welle", UIStyle.WAVE)
	_enemies_value = _add_stat_cell(row, "Gegner", UIStyle.TEXT)
	_towers_value = _add_stat_cell(row, "Türme", UIStyle.TEXT)
	_credits_value.text = "0"
	_lives_value.text = str(GameData.START_LIVES)
	_wave_value.text = "0 / %d" % GameData.total_waves()
	_enemies_value.text = "0"
	_towers_value.text = "0"

	_sound_button = _add_icon_button(row, "sound", "♪", "Ton an/aus (M)", 16, false)
	_sound_button.pressed.connect(func() -> void: sound_pressed.emit())
	var reset_button := _add_icon_button(row, "reset_view", "↺", "Ansicht zurücksetzen (0)", 16, false)
	reset_button.pressed.connect(func() -> void: reset_view_pressed.emit())
	_help_button = _add_icon_button(row, "help", "?", "Steuerung anzeigen", 14, true)
	_help_button.pressed.connect(toggle_help)
	var gear_button := _add_icon_button(row, "settings", "⚙", "Einstellungen (P)", 16, false)
	gear_button.pressed.connect(func() -> void: settings_pressed.emit())


func _add_stat_cell(row: HBoxContainer, caption: String, value_color: Color) -> Label:
	if row.get_child_count() > 0:
		row.add_child(_make_v_divider(UIStyle.DIVIDER))
	var pad := MarginContainer.new()
	pad.custom_minimum_size = Vector2(80, 0)
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_top", 3)
	pad.add_theme_constant_override("margin_bottom", 4)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pad)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(box)
	var caption_label := UIStyle.label(caption, 10, UIStyle.MUTED, 600, false, true, 0.9)
	box.add_child(caption_label)
	var value_label := UIStyle.label("0", 19, value_color, 700)
	box.add_child(value_label)
	return value_label


func _add_icon_button(row: HBoxContainer, id: String, glyph: String, tooltip: String, font_size: int, body_font: bool) -> Button:
	var wrap := MarginContainer.new()
	wrap.add_theme_constant_override("margin_left", 4)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var button := Button.new()
	button.name = "Icon_" + id
	button.text = glyph
	button.tooltip_text = tooltip
	button.custom_minimum_size = Vector2(30, 30)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_ALL
	wrap.add_child(button)
	row.add_child(wrap)
	_icon_buttons[id] = button
	_apply_icon_button_style(button, glyph, font_size, body_font, false)
	return button


func _apply_icon_button_style(button: Button, glyph: String, font_size: int, body_font: bool, active: bool) -> void:
	button.text = glyph
	button.add_theme_stylebox_override("normal", UIStyle.icon_button_box(15.0, false, active))
	button.add_theme_stylebox_override("hover", UIStyle.icon_button_box(15.0, true, false))
	button.add_theme_stylebox_override("pressed", UIStyle.icon_button_box(15.0, true, true))
	button.add_theme_stylebox_override("disabled", UIStyle.icon_button_box(15.0, false, false))
	button.add_theme_stylebox_override("focus", UIStyle.focus_box(15.0))
	button.add_theme_font_override("font", UIStyle.body_font(700) if body_font else UIStyle.icon_font(700))
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color.WHITE if active else UIStyle.ICON_TEXT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", UIStyle.ICON_TEXT)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if button == _sound_button:
		set_sound_muted(_sound_muted)


func _build_wave_dock() -> void:
	var dock := PanelContainer.new()
	dock.name = "WaveDock"
	dock.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.dock_box(), 12, 12, 12, 12))
	dock.mouse_filter = Control.MOUSE_FILTER_STOP
	dock.anchor_left = 1.0
	dock.anchor_right = 1.0
	dock.anchor_top = 0.0
	dock.anchor_bottom = 0.0
	dock.offset_left = -(DOCK_MARGIN + WAVE_DOCK_WIDTH)
	dock.offset_right = -DOCK_MARGIN
	dock.offset_top = DOCK_MARGIN
	dock.offset_bottom = DOCK_MARGIN
	dock.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	dock.grow_vertical = Control.GROW_DIRECTION_END
	_root.add_child(dock)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock.add_child(col)

	_wave_button = Button.new()
	_wave_button.name = "WaveButton"
	_wave_button.text = "Welle 1 starten"
	_wave_button.custom_minimum_size = Vector2(0, 40)
	_wave_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wave_button.focus_mode = Control.FOCUS_ALL
	UIStyle.apply_button(_wave_button,
		UIStyle.padded(UIStyle.wave_button_box(), 12, 10, 12, 10),
		UIStyle.padded(UIStyle.wave_button_box(true), 12, 10, 12, 10),
		UIStyle.padded(UIStyle.wave_button_box(true), 12, 10, 12, 10),
		UIStyle.padded(UIStyle.wave_button_box(false, true), 12, 10, 12, 10),
		UIStyle.WAVE_BTN_TEXT, 14, 600, false, null, null, Color(0.894, 1.0, 0.894, 0.72), 9.0)
	_wave_button.pressed.connect(func() -> void: start_wave_pressed.emit())
	col.add_child(_wave_button)

	var bar_margin := MarginContainer.new()
	bar_margin.add_theme_constant_override("margin_top", 7)
	bar_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(bar_margin)
	_wave_bar = HudProgressBar.new()
	_wave_bar.custom_minimum_size = Vector2(0, 5)
	bar_margin.add_child(_wave_bar)

	_wave_info = UIStyle.label("", 12, UIStyle.TEXT_SOFT)
	_wave_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wave_info.custom_minimum_size = Vector2(0, 32)
	_wave_info.add_theme_constant_override("line_spacing", 1)
	var info_margin := MarginContainer.new()
	info_margin.add_theme_constant_override("margin_top", 6)
	info_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_margin.add_child(_wave_info)
	col.add_child(info_margin)

	var controls_margin := MarginContainer.new()
	controls_margin.add_theme_constant_override("margin_top", 8)
	controls_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(controls_margin)
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 8)
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls_margin.add_child(controls)

	var speed_box := HBoxContainer.new()
	speed_box.add_theme_constant_override("separation", 3)
	speed_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speed_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls.add_child(speed_box)
	var tempo_label := UIStyle.label("Tempo", 11, UIStyle.MUTED, 400, false, false, 0.3)
	tempo_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	speed_box.add_child(tempo_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speed_box.add_child(spacer)
	for speed in GameData.SPEEDS:
		var button := Button.new()
		button.name = "Speed%d" % speed
		button.text = "%d×" % speed
		button.custom_minimum_size = Vector2(27, 25)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.focus_mode = Control.FOCUS_ALL
		button.tooltip_text = "Normale Geschwindigkeit" if speed == 1 else "%d-fache Geschwindigkeit" % speed
		button.pressed.connect(func() -> void: speed_selected.emit(speed))
		speed_box.add_child(button)
		_speed_buttons[speed] = button

	_autostart_button = Button.new()
	_autostart_button.name = "AutostartButton"
	_autostart_button.custom_minimum_size = Vector2(108, 27)
	_autostart_button.tooltip_text = "Nächste Welle nach kurzer Pause automatisch starten"
	_autostart_button.focus_mode = Control.FOCUS_ALL
	_autostart_button.pressed.connect(func() -> void: autostart_toggled.emit(not _autostart))
	controls.add_child(_autostart_button)
	var auto_margin := MarginContainer.new()
	auto_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	auto_margin.add_theme_constant_override("margin_left", 6)
	auto_margin.add_theme_constant_override("margin_right", 6)
	auto_margin.add_theme_constant_override("margin_top", 5)
	auto_margin.add_theme_constant_override("margin_bottom", 5)
	auto_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_autostart_button.add_child(auto_margin)
	var auto_row := HBoxContainer.new()
	auto_row.add_theme_constant_override("separation", 5)
	auto_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	auto_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	auto_margin.add_child(auto_row)
	_auto_box = PanelContainer.new()
	_auto_box.custom_minimum_size = Vector2(13, 13)
	_auto_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_auto_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	auto_row.add_child(_auto_box)
	_auto_check_label = UIStyle.label("✓", 9, UIStyle.AUTO_CHECK_MARK, 700)
	_auto_check_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_auto_check_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_auto_box.add_child(_auto_check_label)
	var auto_text := UIStyle.label("Autostart", 12, UIStyle.TEXT)
	auto_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	auto_row.add_child(auto_text)
	_auto_state_label = UIStyle.label("Aus", 12, UIStyle.AUTO_STATE_OFF)
	_auto_state_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_auto_state_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_auto_state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	auto_row.add_child(_auto_state_label)


func _style_speed_button(button: Button, active: bool) -> void:
	UIStyle.apply_button(button,
		UIStyle.speed_button_box(active),
		UIStyle.speed_button_box(active, true),
		UIStyle.speed_button_box(active, true),
		UIStyle.speed_button_box(active),
		Color.WHITE if active else UIStyle.SPEED_TEXT, 12, 600 if active else 400, false,
		Color.WHITE, Color.WHITE, null, 7.0)


func _style_autostart() -> void:
	var on := _autostart
	UIStyle.apply_button(_autostart_button,
		UIStyle.auto_button_box(on),
		UIStyle.auto_button_box(on, true),
		UIStyle.auto_button_box(on, true),
		UIStyle.auto_button_box(on),
		UIStyle.TEXT, 12, 400, false, null, null, null, 7.0)
	_auto_state_label.text = "Ein" if on else "Aus"
	_auto_state_label.add_theme_color_override("font_color", UIStyle.AUTO_STATE_ON if on else UIStyle.AUTO_STATE_OFF)
	_auto_box.add_theme_stylebox_override("panel", UIStyle.flat_box(UIStyle.AUTO_CHECK_BG if on else UIStyle.AUTO_BOX_BG, 4.0, UIStyle.AUTO_CHECK_BG if on else UIStyle.AUTO_BOX_BORDER, 2.0))
	_auto_box.add_theme_constant_override("margin_left", 0)
	_auto_check_label.visible = on


func _build_build_dock() -> void:
	var dock := PanelContainer.new()
	dock.name = "BuildDock"
	dock.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.dock_box(), 10, 10, 10, 11))
	dock.mouse_filter = Control.MOUSE_FILTER_STOP
	dock.anchor_left = 0.0
	dock.anchor_top = 1.0
	dock.anchor_right = 0.0
	dock.anchor_bottom = 1.0
	dock.offset_left = DOCK_MARGIN
	dock.offset_right = DOCK_MARGIN
	dock.offset_top = -DOCK_MARGIN
	dock.offset_bottom = -DOCK_MARGIN
	dock.grow_horizontal = Control.GROW_DIRECTION_END
	dock.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_root.add_child(dock)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock.add_child(col)

	var head_margin := MarginContainer.new()
	head_margin.add_theme_constant_override("margin_left", 2)
	head_margin.add_theme_constant_override("margin_right", 2)
	head_margin.add_theme_constant_override("margin_bottom", 8)
	head_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head_margin)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_margin.add_child(head)
	head.add_child(UIStyle.eyebrow("Türme bauen"))
	var head_spacer := Control.new()
	head_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(head_spacer)
	var dock_hint := UIStyle.label("Klick auf freie Schneefläche", 11, UIStyle.HINT_DIM)
	dock_hint.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(dock_hint)

	var card_row := HBoxContainer.new()
	card_row.add_theme_constant_override("separation", 8)
	card_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(card_row)
	for type in GameData.tower_types():
		card_row.add_child(_make_build_card(type))


func _make_build_card(type: String) -> Button:
	var def: Dictionary = GameData.tower(type)
	var card := Button.new()
	card.name = "Card_" + type
	card.custom_minimum_size = Vector2(CARD_WIDTH, CARD_HEIGHT)
	card.focus_mode = Control.FOCUS_ALL
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	UIStyle.apply_button(card, UIStyle.card_box(), UIStyle.card_hover_box(), UIStyle.card_hover_box(), UIStyle.card_box(), UIStyle.TEXT, 13, 400, false, null, null, null, 10.0)
	card.pressed.connect(func() -> void: build_type_selected.emit(type))
	_cards[type] = card

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 9)
	margin.add_theme_constant_override("margin_bottom", 8)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(col)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(row)
	var name_box := HBoxContainer.new()
	name_box.add_theme_constant_override("separation", 6)
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(name_box)
	var swatch := PanelContainer.new()
	swatch.custom_minimum_size = Vector2(10, 10)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	swatch.add_theme_stylebox_override("panel", UIStyle.flat_box(GameData.tower_color(type), 3.0))
	name_box.add_child(swatch)
	name_box.add_child(UIStyle.label(str(def["name"]), 14, UIStyle.TEXT, 700))
	var price := UIStyle.label("%d Credits" % int(def["cost"]), 12, UIStyle.CREDITS, 600)
	price.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(price)

	var desc_margin := MarginContainer.new()
	desc_margin.add_theme_constant_override("margin_top", 4)
	desc_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(desc_margin)
	var desc := UIStyle.label(str(def["desc"]), 11, UIStyle.HINT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc.custom_minimum_size = Vector2(0, 29)
	desc.add_theme_constant_override("line_spacing", 0)
	desc_margin.add_child(desc)

	var foot_margin := MarginContainer.new()
	foot_margin.add_theme_constant_override("margin_top", 6)
	foot_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(foot_margin)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot_margin.add_child(foot)
	var keycap := PanelContainer.new()
	keycap.custom_minimum_size = Vector2(18, 18)
	keycap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	keycap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	keycap.add_theme_stylebox_override("panel", UIStyle.keycap_box())
	var key_label := UIStyle.label("", 10, UIStyle.KEYCAP_TEXT, 700)
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	keycap.add_child(key_label)
	foot.add_child(keycap)
	var stats := UIStyle.label("RW %d · Schaden %d" % [int(def["range"]), int(def["damage"])], 11, UIStyle.CARD_STATS)
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	foot.add_child(stats)
	_keycaps[type] = {"keycode": 0, "label": key_label}
	return card


func _build_tower_dock() -> void:
	var dock := PanelContainer.new()
	dock.name = "TowerDock"
	dock.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.dock_box(), 12, 11, 12, 12))
	dock.mouse_filter = Control.MOUSE_FILTER_STOP
	dock.anchor_left = 1.0
	dock.anchor_right = 1.0
	dock.anchor_top = 0.0
	dock.anchor_bottom = 0.0
	dock.offset_left = -(DOCK_MARGIN + TOWER_DOCK_WIDTH)
	dock.offset_right = -DOCK_MARGIN
	dock.offset_top = 172.0
	dock.offset_bottom = 172.0
	dock.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	dock.grow_vertical = Control.GROW_DIRECTION_END
	dock.custom_minimum_size = Vector2(TOWER_DOCK_WIDTH, 0)
	_root.add_child(dock)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock.add_child(col)

	var head_margin := MarginContainer.new()
	head_margin.add_theme_constant_override("margin_left", 2)
	head_margin.add_theme_constant_override("margin_right", 2)
	head_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head_margin)
	head_margin.add_child(UIStyle.eyebrow("Turm"))

	var info_margin := MarginContainer.new()
	info_margin.add_theme_constant_override("margin_top", 7)
	info_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(info_margin)
	_tower_info = UIStyle.rich_label(TOWER_IDLE_TEXT, 12, UIStyle.TEXT_SOFT, 2)
	UIStyle.rich_label_sizes(_tower_info, 12, 14)
	info_margin.add_child(_tower_info)

	var buttons_margin := MarginContainer.new()
	buttons_margin.add_theme_constant_override("margin_top", 10)
	buttons_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(buttons_margin)
	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buttons_margin.add_child(buttons)
	_upgrade_button = _make_big_button("Upgrade", "upgrade")
	_upgrade_button.pressed.connect(func() -> void: upgrade_pressed.emit())
	buttons.add_child(_upgrade_button)
	_sell_button = _make_big_button("Verkaufen", "danger")
	_sell_button.pressed.connect(func() -> void: sell_pressed.emit())
	buttons.add_child(_sell_button)


func _make_big_button(text: String, kind: String, font_size: int = 13, vertical_padding: float = 8.0) -> Button:
	var color := UIStyle.TEXT
	match kind:
		"green": color = UIStyle.BIG_GREEN_TEXT
		"upgrade": color = UIStyle.BIG_UPGRADE_TEXT
		"danger": color = UIStyle.BIG_DANGER_TEXT
		"ghost": color = UIStyle.BIG_UPGRADE_TEXT
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	UIStyle.apply_button(button,
		UIStyle.padded(UIStyle.big_button_box(kind), 10, vertical_padding, 10, vertical_padding),
		UIStyle.padded(UIStyle.big_button_box(kind, true), 10, vertical_padding, 10, vertical_padding),
		UIStyle.padded(UIStyle.big_button_box(kind, true), 10, vertical_padding, 10, vertical_padding),
		UIStyle.padded(UIStyle.big_button_box(kind), 10, vertical_padding, 10, vertical_padding),
		color, font_size, 600, false, null, null, color, 8.0)
	return button


func _set_tower_button_enabled(button: Button, enabled: bool) -> void:
	button.disabled = not enabled
	button.modulate = Color.WHITE if enabled else Color(1.0, 1.0, 1.0, 0.45)


func _build_view_hint() -> void:
	_view_hint = PanelContainer.new()
	_view_hint.name = "ViewHint"
	_view_hint.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hint_pill_box(), 13, 5, 13, 5))
	_view_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view_hint.anchor_left = 0.5
	_view_hint.anchor_right = 0.5
	_view_hint.anchor_top = 1.0
	_view_hint.anchor_bottom = 1.0
	_view_hint.offset_left = 0.0
	_view_hint.offset_right = 0.0
	_view_hint.offset_top = -162.0
	_view_hint.offset_bottom = -162.0
	_view_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_view_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_root.add_child(_view_hint)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view_hint.add_child(row)
	for i in VIEW_HINT_BOLD.size():
		row.add_child(UIStyle.label(VIEW_HINT_BOLD[i], 11, UIStyle.TEXT, 600, false, false, 0.1))
		row.add_child(UIStyle.label(VIEW_HINT_TEXT[i], 11, UIStyle.TEXT_SOFT, 400, false, false, 0.1))


func _build_help() -> void:
	_help_panel = PanelContainer.new()
	_help_panel.name = "Help"
	_help_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.dock_box(), 14, 12, 14, 12))
	_help_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_help_panel.anchor_left = 0.0
	_help_panel.anchor_top = 0.0
	_help_panel.anchor_right = 0.0
	_help_panel.anchor_bottom = 0.0
	_help_panel.offset_left = DOCK_MARGIN
	_help_panel.offset_top = 84.0
	_help_panel.offset_right = DOCK_MARGIN + HELP_WIDTH
	_help_panel.offset_bottom = 84.0
	_help_panel.grow_horizontal = Control.GROW_DIRECTION_END
	_help_panel.grow_vertical = Control.GROW_DIRECTION_END
	_help_panel.visible = false
	_root.add_child(_help_panel)
	_help_label = UIStyle.rich_label(HELP_TEXT, 12, UIStyle.TEXT_SOFT, 2)
	_help_label.custom_minimum_size = Vector2(HELP_WIDTH - 28.0, 0)
	_help_label.add_theme_font_size_override("bold_font_size", 12)
	_help_label.add_theme_color_override("default_color", UIStyle.TEXT_SOFT)
	_help_panel.add_child(_help_label)


func _build_phase_badge() -> void:
	_phase_badge = PanelContainer.new()
	_phase_badge.name = "PhaseBadge"
	_phase_badge.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.badge_box(), 16, 5, 16, 5))
	_phase_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phase_badge.anchor_left = 0.5
	_phase_badge.anchor_right = 0.5
	_phase_badge.anchor_top = 0.0
	_phase_badge.anchor_bottom = 0.0
	_phase_badge.offset_left = 0.0
	_phase_badge.offset_right = 0.0
	_phase_badge.offset_top = 66.0
	_phase_badge.offset_bottom = 66.0
	_phase_badge.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_phase_badge.grow_vertical = Control.GROW_DIRECTION_END
	_phase_badge.visible = false
	_root.add_child(_phase_badge)
	_phase_badge_label = UIStyle.label("", 14, UIStyle.TEXT, 700)
	_phase_badge.add_child(_phase_badge_label)


func _layout_phase_badge() -> void:
	var top := 110.0 if _boss_visible else 66.0
	_phase_badge.offset_top = top
	_phase_badge.offset_bottom = top


func _build_pause_badge() -> void:
	_pause_badge = PanelContainer.new()
	_pause_badge.name = "PauseBadge"
	_pause_badge.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.pause_badge_box(), 16, 7, 16, 7))
	_pause_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_badge.anchor_left = 0.5
	_pause_badge.anchor_right = 0.5
	_pause_badge.anchor_top = 0.0
	_pause_badge.anchor_bottom = 0.0
	_pause_badge.offset_left = 0.0
	_pause_badge.offset_right = 0.0
	_pause_badge.offset_top = 14.0
	_pause_badge.offset_bottom = 14.0
	_pause_badge.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_pause_badge.grow_vertical = Control.GROW_DIRECTION_END
	_pause_badge.visible = false
	_root.add_child(_pause_badge)
	_pause_label = UIStyle.label("PAUSIERT", 12, UIStyle.PAUSE_BADGE_TEXT, 700, false, false, 1.2)
	_pause_badge.add_child(_pause_label)


func _build_boss_bar() -> void:
	_boss_bar = PanelContainer.new()
	_boss_bar.name = "BossBar"
	_boss_bar.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.boss_box(), 16, 10, 16, 12))
	_boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar.anchor_left = 0.5
	_boss_bar.anchor_right = 0.5
	_boss_bar.anchor_top = 0.0
	_boss_bar.anchor_bottom = 0.0
	_boss_bar.offset_left = 0.0
	_boss_bar.offset_right = 0.0
	_boss_bar.offset_top = 64.0
	_boss_bar.offset_bottom = 64.0
	_boss_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_boss_bar.grow_vertical = Control.GROW_DIRECTION_END
	_boss_bar.custom_minimum_size = Vector2(520, 0)
	_boss_bar.visible = false
	_root.add_child(_boss_bar)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar.add_child(col)
	_boss_title = UIStyle.label("", 14, UIStyle.TEXT, 700)
	_boss_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_boss_title)
	_boss_progress = HudProgressBar.new()
	_boss_progress.custom_minimum_size = Vector2(0, 10)
	_boss_progress.bg_color = UIStyle.BOSS_BAR_BG
	_boss_progress.corner_radius = 5.0
	_boss_progress.gradient_colors = UIStyle.BOSS_BAR_COLORS.duplicate()
	col.add_child(_boss_progress)


func _build_toast() -> void:
	_toast = PanelContainer.new()
	_toast.name = "Toast"
	_toast.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.toast_box(), 14, 8, 14, 8))
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.anchor_left = 0.5
	_toast.anchor_right = 0.5
	_toast.anchor_top = 1.0
	_toast.anchor_bottom = 1.0
	_toast.offset_left = 0.0
	_toast.offset_right = 0.0
	_toast.offset_top = -200.0
	_toast.offset_bottom = -200.0
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toast.visible = false
	_root.add_child(_toast)
	_toast_label = UIStyle.label("", 13, UIStyle.TEXT)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_child(_toast_label)


func _build_end_overlay() -> void:
	_end_overlay = Control.new()
	_end_overlay.name = "EndOverlay"
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_end_overlay.visible = false
	_root.add_child(_end_overlay)

	var texture := GradientTexture2D.new()
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	gradient.colors = PackedColorArray([Color(4.0 / 255.0, 9.0 / 255.0, 16.0 / 255.0, 0.55), Color(3.0 / 255.0, 7.0 / 255.0, 13.0 / 255.0, 0.7), Color(3.0 / 255.0, 7.0 / 255.0, 13.0 / 255.0, 0.86)])
	texture.gradient = gradient
	texture.width = 256
	texture.height = 256
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 1.0)
	var dim := TextureRect.new()
	dim.texture = texture
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dim.stretch_mode = TextureRect.STRETCH_SCALE
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_overlay.add_child(center)

	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(450, 0)
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.overlay_box(), 26, 24, 26, 24))
	center.add_child(box)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	box.add_child(col)

	_end_title = UIStyle.label("", 23, UIStyle.TEXT_BRIGHT, 700)
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_end_title)

	_end_text = UIStyle.label("", 14, UIStyle.TEXT_SOFT)
	_end_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_text.add_theme_constant_override("line_spacing", 3)
	col.add_child(_end_text)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)

	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	col.add_child(actions)
	_end_primary_button = _make_big_button("Neue Schlacht", "green", 14, 11.0)
	_end_primary_button.pressed.connect(func() -> void: new_game_pressed.emit())
	actions.add_child(_end_primary_button)
	_end_menu_button = _make_big_button("Hauptmenü", "ghost", 14, 11.0)
	_end_menu_button.pressed.connect(func() -> void: main_menu_pressed.emit())
	actions.add_child(_end_menu_button)


func _make_v_divider(color: Color) -> ColorRect:
	var divider := ColorRect.new()
	divider.color = color
	divider.custom_minimum_size = Vector2(1, 0)
	divider.size_flags_vertical = Control.SIZE_EXPAND_FILL
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return divider
