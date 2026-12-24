class_name HUD
extends CanvasLayer
## Native Control-HUD im überarbeiteten „Echo Base“-Design.
## Aufbau: Status-Dock oben links (Kennzahlen + Werkzeuge), rechte Spalte mit Wellen-Dock
## und Turm-Dock, Bau-Dock unten links, Hinweis-Pille unten rechts, Hilfe, Phasen- und
## Pause-Badge, Boss-Leiste, Toast und End-Overlay. Das HUD ändert keinen Spielzustand;
## es meldet Bedienung über Signale an Game und schützt die Spielfläche mit STOP-Flächen.

signal start_wave_pressed
signal build_type_selected(type: String)
signal speed_selected(speed: int)
signal autostart_toggled(enabled: bool)
signal sound_pressed
signal reset_view_pressed
signal pause_pressed
signal settings_pressed
signal upgrade_pressed
signal sell_pressed
signal new_game_pressed
signal main_menu_pressed

const DOCK_MARGIN := 12.0
const WAVE_DOCK_WIDTH := 304.0
const TOWER_DOCK_WIDTH := 304.0
const CARD_WIDTH := 178.0
const CARD_HEIGHT := 112.0
const HELP_WIDTH := 360.0
const TOP_BADGE_Y := 82.0
const BOSS_TOP_Y := 82.0
const PHASE_WITH_BOSS_Y := 174.0
const TOWER_IDLE_TEXT := "Kein Turm ausgewählt. Baue einen Turm auf eine freie Schneefläche."
const VIEW_HINT_BOLD := ["Ziehen:", "Rechts ziehen:", "Rad:", "0:"]
const VIEW_HINT_TEXT := [" drehen & kippen · ", " verschieben · ", " zoomen · ", " zurücksetzen"]
const HELP_TEXT := "[color=#9fc2e6][b]TÜRME BAUEN[/b][/color]\n[b]Türme bauen:[/b] Turm in der Leiste unten links wählen und auf eine freie Schneefläche klicken.\n[b]Turm:[/b] Turm anklicken, um ihn rechts zu verbessern oder zu verkaufen.\n\n[color=#9fc2e6][b]ANSICHT[/b][/color]\n[b]Ansicht:[/b] Mit der linken Maustaste auf das Spielfeld ziehen zum Drehen und Kippen, mit der rechten Maustaste (oder Shift + Ziehen) verschieben, mit dem Mausrad zoomen. Die Größe der Welt bleibt beim Drehen fest. Doppelklick oder [b]0[/b] setzt die Ansicht zurück. [b]Q[/b]/[b]E[/b] drehen, [b]R[/b]/[b]F[/b] kippen (auch gedrückt halten).\n\n[color=#9fc2e6][b]TASTEN[/b][/color]\n[b]1[/b] Klon-Soldat, [b]2[/b] Klon-Schwerer, [b]3[/b] Ahsoka, [b]4[/b] Anakin, [b]U[/b] Upgrade, [b]Leertaste[/b] Welle starten, [b]A[/b] Autostart, [b]+[/b] / [b]-[/b] Tempo, [b]M[/b] Ton, [b]P[/b] Einstellungen, [b]Esc[/b] Auswahl aufheben (bei leerer Auswahl Einstellungen öffnen). Alle Tasten lassen sich in den Einstellungen ändern."
const TOAST_DURATION := 1.7
const ROLE_GLYPHS := {"clone_trooper": "✦", "clone_heavy": "❄", "ahsoka": "✧", "anakin": "⚔"}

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
var _last_credits := ""
var _last_lives := ""
var _last_enemies := ""
var _last_towers := ""
var _last_wave := ""

# Rechte Spalte / Wellen-Dock
var _wave_dock: PanelContainer
var _wave_button: Button
var _wave_bar: HudProgressBar
var _wave_info: Label
var _wave_state_chip: PanelContainer
var _wave_state_label: Label
var _speed_buttons: Dictionary = {}
var _autostart_button: Button
var _auto_box: PanelContainer
var _auto_check_label: Label
var _auto_state_label: Label
var _speed := 1
var _autostart := false
var _wave_running := false

# Turm-Dock
var _tower_dock: PanelContainer
var _tower_hint: Label
var _tower_info: RichTextLabel
var _upgrade_button: Button
var _sell_button: Button

# Bau-Dock
var _build_dock: PanelContainer
var _cards: Dictionary = {}
var _keycaps: Dictionary = {}
var _build_credits := 0
var _selected_build := ""
var _available_types: Array[String] = []
var _dock_hint: Label

# Hinweis, Hilfe, Badges, Boss, Toast
var _view_hint: PanelContainer
var _show_hints: bool = true
var _show_tooltips: bool = true
var _help_panel: PanelContainer
var _help_label: RichTextLabel
var _stats_dock: PanelContainer
var _phase_badge: PanelContainer
var _phase_badge_label: Label
var _pause_badge: PanelContainer
var _pause_label: Label
var _pause_text := "Pausiert"
var _boss_bar: PanelContainer
var _boss_title: Label
var _boss_percent: Label
var _boss_progress: HudProgressBar
var _boss_visible := false
var _toast: PanelContainer
var _toast_label: Label
var _toast_tween: Tween = null

# End-Overlay
var _end_overlay: Control
var _end_panel: PanelContainer
var _end_emblem: PanelContainer
var _end_emblem_glyph: Label
var _end_eyebrow: Label
var _end_title: Label
var _end_text: Label
var _end_stats_row: HBoxContainer
var _end_primary_button: Button
var _end_menu_button: Button

# Flächen, die Mausklicks abfangen (für Game: keine versehentliche Turmplatzierung).
var _blockers: Array[Control] = []
var _value_tweens: Dictionary = {}


func _ready() -> void:
	layer = 10
	_build_interface()
	_root.resized.connect(_layout_pause_badge)
	_layout_pause_badge.call_deferred()
	set_build_state(0, "", GameData.tower_types())


# --- Öffentliche Schnittstelle: Status --------------------------------------

func set_resources(value: int) -> void:
	_set_value(_credits_value, str(value), _last_credits == "" or _text_to_int(str(value)) > _text_to_int(_last_credits))
	_last_credits = str(value)


func set_lives(value: int) -> void:
	var previous := _text_to_int(_last_lives)
	var text := str(value)
	var changed := _lives_value.text != text
	_lives_value.text = text
	if _last_lives != "" and changed:
		if value < previous:
			_flash_damage(_lives_value)
		else:
			_pulse_label(_lives_value)
	_last_lives = text


func set_wave(wave: int, total: int = -1) -> void:
	var max_waves := total if total > 0 else GameData.total_waves()
	var text := "%d / %d" % [maxi(0, wave), max_waves]
	_set_value(_wave_value, text, _last_wave != "" and text != _last_wave)
	_last_wave = text


func set_enemies_remaining(count: int) -> void:
	var text := str(maxi(0, count))
	_set_value(_enemies_value, text, _last_enemies != "" and text != _last_enemies)
	_last_enemies = text


func set_towers(count: int) -> void:
	var text := str(maxi(0, count))
	_set_value(_towers_value, text, _last_towers != "" and text != _last_towers)
	_last_towers = text


func set_sound_muted(muted: bool) -> void:
	_sound_muted = muted
	var color := Color(0.561, 0.639, 0.722, 0.42) if muted else UIStyle.ICON_TEXT
	_sound_button.add_theme_color_override("font_color", color)
	_sound_button.add_theme_color_override("font_focus_color", color)


func is_sound_muted() -> bool:
	return _sound_muted


# --- Wert-Animationen --------------------------------------------------------

func _text_to_int(text: String) -> int:
	if text.is_empty():
		return 0
	var first := text.split(" ")[0]
	return int(first) if first.is_valid_int() else 0


func _set_value(label: Label, text: String, animate: bool) -> void:
	var changed := label.text != text
	label.text = text
	if not changed or not animate:
		return
	_pulse_label(label)


func _pulse_label(label: Label) -> void:
	if not is_inside_tree():
		return
	_kill_value_tween(label)
	label.pivot_offset = label.size * 0.5
	label.modulate = Color(1.25, 1.25, 1.25, 1.0)
	label.scale = Vector2(1.16, 1.16)
	var tween := create_tween()
	tween.set_ignore_time_scale(true)
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "scale", Vector2.ONE, 0.20)
	tween.tween_property(label, "modulate", Color.WHITE, 0.24)
	_value_tweens[label] = tween


## Kurzer roter Impuls, wenn Leben verloren gehen.
func _flash_damage(label: Label) -> void:
	if not is_inside_tree():
		return
	_kill_value_tween(label)
	label.pivot_offset = label.size * 0.5
	label.modulate = Color(1.9, 0.55, 0.55, 1.0)
	label.scale = Vector2(1.20, 1.20)
	var tween := create_tween()
	tween.set_ignore_time_scale(true)
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "scale", Vector2.ONE, 0.26)
	tween.tween_property(label, "modulate", Color.WHITE, 0.42)
	_value_tweens[label] = tween


func _kill_value_tween(label: Label) -> void:
	var old: Tween = _value_tweens.get(label, null)
	if old != null and old.is_valid():
		old.kill()
	_value_tweens.erase(label)


# --- Wellen-Dock --------------------------------------------------------------

func set_wave_ready(next_wave: int, enemy_count: int, label: String = "", start_bonus: int = -1) -> void:
	_wave_running = false
	_wave_button.disabled = false
	_wave_button.text = "Welle %d starten" % next_wave
	_wave_bar.progress = 0.0
	_set_wave_state("Bereit", UIStyle.SUCCESS_BRIGHT)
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
	_set_wave_state("Läuft", UIStyle.WAVE)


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
	_set_wave_state("Beendet", UIStyle.MUTED)


func show_all_waves_done() -> void:
	_wave_running = false
	_wave_button.disabled = true
	_wave_button.text = "Alle Wellen beendet"
	_wave_info.text = ""
	_wave_bar.progress = 1.0
	_set_wave_state("Abgeschlossen", UIStyle.SUCCESS_BRIGHT)


func _set_wave_state(text: String, color: Color) -> void:
	_wave_state_label.text = text
	_wave_state_label.add_theme_color_override("font_color", color)
	_wave_state_chip.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.chip_box(color), 8, 2, 8, 3))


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
		var tint := GameData.tower_color(type)
		card.add_theme_stylebox_override("normal", UIStyle.card_selected_box() if selected else UIStyle.card_box(tint))
		card.add_theme_stylebox_override("hover", UIStyle.card_selected_box() if selected else UIStyle.card_hover_box())
		card.add_theme_stylebox_override("pressed", UIStyle.card_selected_box() if selected else UIStyle.card_hover_box())
		card.add_theme_stylebox_override("disabled", UIStyle.card_box(tint))
		card.modulate = Color(1.0, 1.0, 1.0, 0.48) if (card.disabled and not selected) else Color.WHITE
		card.set_meta("unavailable_tooltip", not available_types.has(type))
	_refresh_build_tooltips()
	_update_build_hint(selected_type)


## Kopfzeile des Bau-Docks: zeigt den gewählten Turm und wie man ihn setzt oder abbricht.
func _update_build_hint(selected_type: String) -> void:
	if _dock_hint == null:
		return
	if selected_type.is_empty():
		_dock_hint.text = "Klick auf freie Schneefläche"
		_dock_hint.add_theme_color_override("font_color", UIStyle.HINT_DIM)
	else:
		var tower_name := str(GameData.tower(selected_type).get("name", selected_type))
		_dock_hint.text = "%s gewählt · Klick auf freie Schneefläche · Rechtsklick bricht ab" % tower_name
		_dock_hint.add_theme_color_override("font_color", UIStyle.ACCENT)


func _refresh_build_tooltips() -> void:
	for type in _cards:
		var card: Button = _cards[type]
		var def: Dictionary = GameData.tower(type)
		if _available_types.has(type):
			_store_tooltip(card, "%s bauen – Taste %s" % [def["name"], GameSettings.key_label(int(_keycaps[type]["keycode"]))])
		else:
			_store_tooltip(card, "%s bauen – nicht verfügbar" % def["name"])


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
	_tower_info.add_theme_color_override("default_color", UIStyle.MUTED)
	_tower_hint.visible = _show_hints
	_upgrade_button.text = "Upgrade"
	_sell_button.text = "Verkaufen"
	_set_tower_button_enabled(_upgrade_button, false)
	_set_tower_button_enabled(_sell_button, false)


## Zeigt Turmdaten; Werte werden von Game geliefert.
func show_tower_info(html: String, upgrade_text: String, upgrade_enabled: bool, sell_text: String, sell_enabled: bool) -> void:
	_tower_info.text = html
	_tower_info.add_theme_color_override("default_color", UIStyle.TEXT_SOFT)
	_tower_hint.visible = false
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
	if visible_now:
		_layout_pause_badge.call_deferred()


## Hält das Pausen-Badge in der freien Lücke zwischen Status-Dock und rechter Spalte,
## damit es bei keiner Auflösung ein Dock überdeckt.
func _layout_pause_badge() -> void:
	if _pause_badge == null or _stats_dock == null or _wave_dock == null:
		return
	var root_rect := _root.get_global_rect()
	var stats_rect := _stats_dock.get_global_rect()
	var wave_rect := _wave_dock.get_global_rect()
	var left := stats_rect.end.x
	var right := wave_rect.position.x
	var root_center := root_rect.position.x + root_rect.size.x * 0.5
	var center := root_center
	if right - left > _pause_badge.size.x + 24.0:
		center = (left + right) * 0.5
	var delta := center - root_center
	_pause_badge.offset_left = delta
	_pause_badge.offset_right = delta


func set_help_visible(show_help: bool) -> void:
	_help_panel.visible = show_help and _show_hints
	_apply_icon_button_style(_help_button, "?", 14, true, _help_panel.visible)


## Einstellung „Hinweise anzeigen“: blendet Hilfstexte (Bauhinweis, Sicht-Hinweis) aus.
func set_show_hints(enabled: bool) -> void:
	_show_hints = enabled
	if _view_hint != null:
		_view_hint.visible = enabled
	if _dock_hint != null:
		_dock_hint.visible = enabled
	if _tower_hint != null:
		_tower_hint.visible = enabled
	if not enabled and _help_panel != null and _help_panel.visible:
		set_help_visible(false)


func are_hints_shown() -> bool:
	return _show_hints


## Einstellung „Tooltips anzeigen“: sichert und entfernt alle Tooltip-Texte im HUD.
func set_show_tooltips(enabled: bool) -> void:
	_show_tooltips = enabled
	_apply_tooltips_recursive(self, enabled)


func are_tooltips_shown() -> bool:
	return _show_tooltips


func _apply_tooltips_recursive(node: Node, enabled: bool) -> void:
	if node is Control:
		var control := node as Control
		if control.has_meta("_eb_tooltip"):
			control.tooltip_text = str(control.get_meta("_eb_tooltip")) if enabled else ""
		elif not enabled and not control.tooltip_text.is_empty():
			control.set_meta("_eb_tooltip", control.tooltip_text)
			control.tooltip_text = ""
	for child in node.get_children():
		_apply_tooltips_recursive(child, enabled)


func _store_tooltip(control: Control, text: String) -> void:
	control.set_meta("_eb_tooltip", text)
	control.tooltip_text = text if _show_tooltips else ""


func toggle_help() -> void:
	set_help_visible(not _help_panel.visible)


func is_help_visible() -> bool:
	return _help_panel.visible


func show_boss_bar(title_text: String, ratio: float) -> void:
	_boss_visible = true
	_boss_title.text = title_text
	_boss_progress.progress = ratio
	_boss_percent.text = "%d %%" % int(round(clampf(ratio, 0.0, 1.0) * 100.0))
	_boss_bar.visible = true
	_layout_phase_badge()


func update_boss_bar(title_text: String, ratio: float) -> void:
	_boss_title.text = title_text
	_boss_progress.progress = ratio
	_boss_percent.text = "%d %%" % int(round(clampf(ratio, 0.0, 1.0) * 100.0))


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
	var total := GameData.total_waves()
	var accent := UIStyle.SUCCESS_BRIGHT if victory else UIStyle.DANGER_BRIGHT
	_end_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.end_overlay_box(victory), 28, 26, 28, 24))
	_end_emblem.add_theme_stylebox_override("panel", UIStyle.icon_badge_box(accent, 26.0))
	_end_emblem_glyph.text = "★" if victory else "✕"
	_end_emblem_glyph.add_theme_color_override("font_color", accent)
	_end_eyebrow.text = "SCHLACHT GEWONNEN" if victory else "SCHLACHT VERLOREN"
	_end_eyebrow.add_theme_color_override("font_color", accent)
	if victory:
		_end_title.text = "Echo Base hält!"
		_end_title.add_theme_color_override("font_color", UIStyle.TEXT_BRIGHT)
		_end_text.text = "Der AT-AT liegt im Schnee. Die Schlacht von Hoth ist gewonnen – %d von %d Wellen abgewehrt, %d Leben übrig." % [total, total, lives]
		_set_end_chips(["Wellen %d / %d" % [total, total], "Leben übrig %d" % lives], accent)
	else:
		_end_title.text = "Echo Base gefallen"
		_end_title.add_theme_color_override("font_color", UIStyle.DANGER_TEXT)
		_end_text.text = "Die imperiale Armee hat den Eingang gestürmt. Du hast Welle %d von %d erreicht." % [maxi(1, wave), total]
		_set_end_chips(["Erreichte Welle %d / %d" % [maxi(1, wave), total]], accent)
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


func _set_end_chips(texts: Array, accent: Color) -> void:
	for child in _end_stats_row.get_children():
		_end_stats_row.remove_child(child)
		child.free()
	for text in texts:
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.chip_box(accent), 12, 4, 12, 5))
		chip.add_child(UIStyle.label(str(text), 12, UIStyle.TEXT, 600))
		_end_stats_row.add_child(chip)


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


## Prüft, ob ein Punkt (Viewport-Koordinaten) über einer bedienbaren HUD-Fläche liegt.
## Game nutzt das, damit Klicks auf das HUD nie einen Turm platzieren.
func is_pointer_over_ui(point: Vector2) -> bool:
	for blocker in _blockers:
		if blocker != null and blocker.visible and blocker.get_global_rect().has_point(point):
			return true
	return _end_overlay.visible


## Liefert die Rechtecke der HUD-Docks (für Layout-Tests).
func get_blocker_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for blocker in _blockers:
		if blocker != null and blocker.visible:
			rects.append(blocker.get_global_rect())
	return rects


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
	_root.theme = UIStyle.build_theme()
	add_child(_root)
	_build_stats_dock()
	_build_right_rail()
	_build_build_dock()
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
	_stats_dock = PanelContainer.new()
	_stats_dock.name = "StatsDock"
	_stats_dock.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.dock_accent_box(UIStyle.WAVE), 8, 7, 8, 7))
	_stats_dock.mouse_filter = Control.MOUSE_FILTER_STOP
	_stats_dock.anchor_left = 0.0
	_stats_dock.anchor_top = 0.0
	_stats_dock.anchor_right = 0.0
	_stats_dock.anchor_bottom = 0.0
	_stats_dock.offset_left = DOCK_MARGIN
	_stats_dock.offset_top = DOCK_MARGIN
	_stats_dock.offset_right = DOCK_MARGIN
	_stats_dock.offset_bottom = DOCK_MARGIN
	_stats_dock.grow_horizontal = Control.GROW_DIRECTION_END
	_stats_dock.grow_vertical = Control.GROW_DIRECTION_END
	_root.add_child(_stats_dock)
	_blockers.append(_stats_dock)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stats_dock.add_child(row)

	_credits_value = _add_stat_tile(row, "Credits", "◆", UIStyle.CREDITS)
	_lives_value = _add_stat_tile(row, "Leben", "♥", UIStyle.LIVES)
	_wave_value = _add_stat_tile(row, "Welle", "⚑", UIStyle.WAVE)
	_enemies_value = _add_stat_tile(row, "Gegner", "⌖", UIStyle.TEXT_SOFT)
	_towers_value = _add_stat_tile(row, "Türme", "▲", UIStyle.SUCCESS_BRIGHT)
	_credits_value.text = "0"
	_lives_value.text = str(GameData.START_LIVES)
	_wave_value.text = "0 / %d" % GameData.total_waves()
	_enemies_value.text = "0"
	_towers_value.text = "0"

	var tools_margin := MarginContainer.new()
	tools_margin.add_theme_constant_override("margin_left", 4)
	tools_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(tools_margin)
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 4)
	tools.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tools_margin.add_child(tools)

	_sound_button = _add_icon_button(tools, "sound", "♪", "Ton an/aus (M)", 16, false)
	_sound_button.pressed.connect(func() -> void: sound_pressed.emit())
	var reset_button := _add_icon_button(tools, "reset_view", "↺", "Ansicht zurücksetzen (0)", 16, false)
	reset_button.pressed.connect(func() -> void: reset_view_pressed.emit())
	var pause_button := _add_icon_button(tools, "pause", "Ⅱ", "Pausenmenü", 13, true)
	pause_button.pressed.connect(func() -> void: pause_pressed.emit())
	_help_button = _add_icon_button(tools, "help", "?", "Steuerung & Hilfe", 14, true)
	_help_button.pressed.connect(toggle_help)
	var gear_button := _add_icon_button(tools, "settings", "⚙", "Einstellungen (P)", 16, false)
	gear_button.pressed.connect(func() -> void: settings_pressed.emit())


func _add_stat_tile(row: HBoxContainer, caption: String, glyph: String, value_color: Color) -> Label:
	if row.get_child_count() > 0:
		row.add_child(_make_v_divider(UIStyle.DIVIDER))
	var tile := PanelContainer.new()
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.stat_tile_box(), 7, 5, 10, 5))
	row.add_child(tile)
	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation", 7)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(content)
	# Farbige Icon-Plakette links, rechts Beschriftung und großer Wert.
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(26, 26)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", UIStyle.icon_badge_box(value_color, 8.0))
	content.add_child(badge)
	var glyph_label := UIStyle.label(glyph, 12, value_color, 700)
	glyph_label.add_theme_font_override("font", UIStyle.icon_font(700))
	glyph_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(glyph_label)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", -2)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(box)
	box.add_child(UIStyle.label(caption, 11, UIStyle.MUTED, 700, false, true, 0.8))
	var value_label := UIStyle.label("0", 20, value_color, 700, true)
	value_label.add_theme_constant_override("line_spacing", -2)
	box.add_child(value_label)
	return value_label


func _add_icon_button(row: HBoxContainer, id: String, glyph: String, tooltip: String, font_size: int, body_font: bool) -> Button:
	var button := Button.new()
	button.name = "Icon_" + id
	button.text = glyph
	_store_tooltip(button, tooltip)
	button.custom_minimum_size = Vector2(30, 30)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	row.add_child(button)
	_icon_buttons[id] = button
	_apply_icon_button_style(button, glyph, font_size, body_font, false)
	UIStyle.attach_motion(button, 1.08, 0.94)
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
	button.add_theme_color_override("font_focus_color", Color.WHITE if active else UIStyle.ICON_TEXT)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if button == _sound_button:
		set_sound_muted(_sound_muted)


func _build_right_rail() -> void:
	var rail := VBoxContainer.new()
	rail.name = "RightRail"
	rail.anchor_left = 1.0
	rail.anchor_right = 1.0
	rail.anchor_top = 0.0
	rail.anchor_bottom = 0.0
	rail.offset_left = -(DOCK_MARGIN + WAVE_DOCK_WIDTH)
	rail.offset_right = -DOCK_MARGIN
	rail.offset_top = DOCK_MARGIN
	rail.offset_bottom = DOCK_MARGIN
	rail.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	rail.grow_vertical = Control.GROW_DIRECTION_END
	rail.add_theme_constant_override("separation", 10)
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(rail)

	_build_wave_dock(rail)
	_build_tower_dock(rail)


func _build_wave_dock(parent: VBoxContainer) -> void:
	_wave_dock = PanelContainer.new()
	_wave_dock.name = "WaveDock"
	_wave_dock.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.dock_accent_box(UIStyle.SUCCESS_BRIGHT), 14, 12, 14, 13))
	_wave_dock.mouse_filter = Control.MOUSE_FILTER_STOP
	_wave_dock.custom_minimum_size = Vector2(WAVE_DOCK_WIDTH, 0)
	parent.add_child(_wave_dock)
	_blockers.append(_wave_dock)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_dock.add_child(col)

	# Kopf: Überschrift + Status-Chip
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var eyebrow := UIStyle.eyebrow("Wellenlage")
	eyebrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(eyebrow)
	var head_spacer := Control.new()
	head_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(head_spacer)
	_wave_state_chip = PanelContainer.new()
	_wave_state_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_state_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_wave_state_chip.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.chip_box(UIStyle.SUCCESS_BRIGHT), 8, 2, 8, 3))
	head.add_child(_wave_state_chip)
	_wave_state_label = UIStyle.label("Bereit", 11, UIStyle.SUCCESS_BRIGHT, 600)
	_wave_state_chip.add_child(_wave_state_label)

	var head_gap := Control.new()
	head_gap.custom_minimum_size = Vector2(0, 9)
	head_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head_gap)

	_wave_button = Button.new()
	_wave_button.name = "WaveButton"
	_wave_button.text = "Welle 1 starten"
	_wave_button.custom_minimum_size = Vector2(0, 44)
	_wave_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wave_button.focus_mode = Control.FOCUS_NONE
	UIStyle.apply_button(_wave_button,
		UIStyle.padded(UIStyle.wave_button_box(), 12, 11, 12, 11),
		UIStyle.padded(UIStyle.wave_button_box(true), 12, 11, 12, 11),
		UIStyle.padded(UIStyle.wave_button_box(true), 12, 11, 12, 11),
		UIStyle.padded(UIStyle.wave_button_box(false, true), 12, 11, 12, 11),
		UIStyle.WAVE_BTN_TEXT, 15, 700, true, null, null, Color(0.894, 1.0, 0.894, 0.72), 9.0)
	UIStyle.attach_motion(_wave_button, 1.02, 0.98)
	_wave_button.pressed.connect(func() -> void: start_wave_pressed.emit())
	col.add_child(_wave_button)

	var bar_margin := MarginContainer.new()
	bar_margin.add_theme_constant_override("margin_top", 9)
	bar_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(bar_margin)
	_wave_bar = HudProgressBar.new()
	_wave_bar.custom_minimum_size = Vector2(0, 8)
	_wave_bar.corner_radius = 4.0
	bar_margin.add_child(_wave_bar)

	_wave_info = UIStyle.label("", 12, UIStyle.TEXT_SOFT)
	_wave_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wave_info.custom_minimum_size = Vector2(0, 32)
	_wave_info.add_theme_constant_override("line_spacing", 2)
	var info_margin := MarginContainer.new()
	info_margin.add_theme_constant_override("margin_top", 7)
	info_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_margin.add_child(_wave_info)
	col.add_child(info_margin)

	var divider_margin := MarginContainer.new()
	divider_margin.add_theme_constant_override("margin_top", 8)
	divider_margin.add_theme_constant_override("margin_bottom", 9)
	divider_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider_margin.add_child(_make_h_divider(UIStyle.DIVIDER))
	col.add_child(divider_margin)

	# Tempo: Beschriftung + Segmentschalter 1×–4×
	var speed_row := HBoxContainer.new()
	speed_row.add_theme_constant_override("separation", 5)
	speed_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(speed_row)
	var tempo_label := UIStyle.label("Tempo", 11, UIStyle.MUTED, 700, false, false, 0.3)
	tempo_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	speed_row.add_child(tempo_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speed_row.add_child(spacer)
	for speed in GameData.SPEEDS:
		var button := Button.new()
		button.name = "Speed%d" % speed
		button.text = "%d×" % speed
		button.custom_minimum_size = Vector2(36, 28)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.focus_mode = Control.FOCUS_NONE
		_store_tooltip(button, "Normale Geschwindigkeit" if speed == 1 else "%d-fache Geschwindigkeit" % speed)
		button.pressed.connect(func() -> void: speed_selected.emit(speed))
		speed_row.add_child(button)
		_speed_buttons[speed] = button
		UIStyle.attach_motion(button, 1.06, 0.95)

	# Autostart: volle Breite mit Checkbox und Zustand
	var auto_margin := MarginContainer.new()
	auto_margin.add_theme_constant_override("margin_top", 8)
	auto_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(auto_margin)
	_autostart_button = Button.new()
	_autostart_button.name = "AutostartButton"
	_autostart_button.custom_minimum_size = Vector2(0, 32)
	_autostart_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_store_tooltip(_autostart_button, "Nächste Welle nach kurzer Pause automatisch starten (A)")
	_autostart_button.focus_mode = Control.FOCUS_NONE
	_autostart_button.pressed.connect(func() -> void: autostart_toggled.emit(not _autostart))
	auto_margin.add_child(_autostart_button)
	UIStyle.attach_motion(_autostart_button, 1.015, 0.98)
	var auto_content := MarginContainer.new()
	auto_content.set_anchors_preset(Control.PRESET_FULL_RECT)
	auto_content.add_theme_constant_override("margin_left", 9)
	auto_content.add_theme_constant_override("margin_right", 9)
	auto_content.add_theme_constant_override("margin_top", 6)
	auto_content.add_theme_constant_override("margin_bottom", 6)
	auto_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_autostart_button.add_child(auto_content)
	var auto_row := HBoxContainer.new()
	auto_row.add_theme_constant_override("separation", 7)
	auto_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	auto_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	auto_content.add_child(auto_row)
	_auto_box = PanelContainer.new()
	_auto_box.custom_minimum_size = Vector2(15, 15)
	_auto_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_auto_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	auto_row.add_child(_auto_box)
	_auto_check_label = UIStyle.label("✓", 10, UIStyle.AUTO_CHECK_MARK, 700)
	_auto_check_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_auto_check_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_auto_box.add_child(_auto_check_label)
	var auto_text := UIStyle.label("Autostart", 12, UIStyle.TEXT, 600)
	auto_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	auto_row.add_child(auto_text)
	_auto_state_label = UIStyle.label("Aus", 12, UIStyle.AUTO_STATE_OFF, 700)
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
		Color.WHITE if active else UIStyle.SPEED_TEXT, 12, 700 if active else 400, true,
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


func _build_tower_dock(parent: VBoxContainer) -> void:
	_tower_dock = PanelContainer.new()
	_tower_dock.name = "TowerDock"
	_tower_dock.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.dock_accent_box(UIStyle.WAVE), 14, 12, 14, 13))
	_tower_dock.mouse_filter = Control.MOUSE_FILTER_STOP
	_tower_dock.custom_minimum_size = Vector2(TOWER_DOCK_WIDTH, 0)
	parent.add_child(_tower_dock)
	_blockers.append(_tower_dock)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tower_dock.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	head.add_child(UIStyle.eyebrow("Turm"))
	var head_spacer := Control.new()
	head_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(head_spacer)
	_tower_hint = UIStyle.label("Turm anklicken", 11, UIStyle.HINT_DIM)
	_tower_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_tower_hint)

	var info_margin := MarginContainer.new()
	info_margin.add_theme_constant_override("margin_top", 8)
	info_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(info_margin)
	_tower_info = UIStyle.rich_label(TOWER_IDLE_TEXT, 12, UIStyle.TEXT_SOFT, 2)
	UIStyle.rich_label_sizes(_tower_info, 12, 13)
	info_margin.add_child(_tower_info)

	var buttons_margin := MarginContainer.new()
	buttons_margin.add_theme_constant_override("margin_top", 10)
	buttons_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(buttons_margin)
	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buttons_margin.add_child(buttons)
	_upgrade_button = _make_big_button("Upgrade", "upgrade", 13, 9.0)
	# Klickgesteuerte HUD-Knöpfe nehmen keinen Tastaturfokus an, damit Leertaste
	# (Hotkey „Welle starten“) nicht den zuletzt geklickten Knopf erneut auslöst.
	_upgrade_button.focus_mode = Control.FOCUS_NONE
	_upgrade_button.pressed.connect(func() -> void: upgrade_pressed.emit())
	UIStyle.attach_motion(_upgrade_button, 1.015, 0.98)
	buttons.add_child(_upgrade_button)
	_sell_button = _make_big_button("Verkaufen", "danger", 13, 9.0)
	_sell_button.focus_mode = Control.FOCUS_NONE
	_sell_button.pressed.connect(func() -> void: sell_pressed.emit())
	UIStyle.attach_motion(_sell_button, 1.015, 0.98)
	buttons.add_child(_sell_button)


func _build_build_dock() -> void:
	_build_dock = PanelContainer.new()
	_build_dock.name = "BuildDock"
	_build_dock.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.dock_accent_box(UIStyle.ACCENT), 12, 10, 12, 12))
	_build_dock.mouse_filter = Control.MOUSE_FILTER_STOP
	_build_dock.anchor_left = 0.0
	_build_dock.anchor_top = 1.0
	_build_dock.anchor_right = 0.0
	_build_dock.anchor_bottom = 1.0
	_build_dock.offset_left = DOCK_MARGIN
	_build_dock.offset_right = DOCK_MARGIN
	_build_dock.offset_top = -DOCK_MARGIN
	_build_dock.offset_bottom = -DOCK_MARGIN
	_build_dock.grow_horizontal = Control.GROW_DIRECTION_END
	_build_dock.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_root.add_child(_build_dock)
	_blockers.append(_build_dock)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_dock.add_child(col)

	var head_margin := MarginContainer.new()
	head_margin.add_theme_constant_override("margin_left", 2)
	head_margin.add_theme_constant_override("margin_right", 2)
	head_margin.add_theme_constant_override("margin_bottom", 8)
	head_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head_margin)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_margin.add_child(head)
	head.add_child(UIStyle.eyebrow("Türme bauen"))
	var head_spacer := Control.new()
	head_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(head_spacer)
	_dock_hint = UIStyle.label("Klick auf freie Schneefläche", 11, UIStyle.HINT_DIM)
	_dock_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_dock_hint)

	var card_row := HBoxContainer.new()
	card_row.add_theme_constant_override("separation", 8)
	card_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(card_row)
	for type in GameData.tower_types():
		card_row.add_child(_make_build_card(type))


func _make_build_card(type: String) -> Button:
	var def: Dictionary = GameData.tower(type)
	var tint := GameData.tower_color(type)
	var card := Button.new()
	card.name = "Card_" + type
	card.custom_minimum_size = Vector2(CARD_WIDTH, CARD_HEIGHT)
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.clip_contents = true
	UIStyle.apply_button(card, UIStyle.card_box(tint), UIStyle.card_hover_box(), UIStyle.card_hover_box(), UIStyle.card_box(tint), UIStyle.TEXT, 13, 400, false, null, null, null, 10.0)
	UIStyle.attach_motion(card, 1.015, 0.98)
	card.pressed.connect(func() -> void: build_type_selected.emit(type))
	_cards[type] = card

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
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
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(28, 28)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", UIStyle.icon_badge_box(tint, 8.0))
	var role_glyph := UIStyle.label(str(ROLE_GLYPHS.get(type, "✦")), 13, tint, 700)
	role_glyph.add_theme_font_override("font", UIStyle.icon_font(700))
	role_glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	role_glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(role_glyph)
	row.add_child(badge)
	var name_box := VBoxContainer.new()
	name_box.add_theme_constant_override("separation", -1)
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(name_box)
	name_box.add_child(UIStyle.label(str(def["name"]), 14, UIStyle.TEXT, 700))
	name_box.add_child(UIStyle.label("%d Credits" % int(def["cost"]), 11, UIStyle.CREDITS, 700, false, false, 0.2))

	var desc_margin := MarginContainer.new()
	desc_margin.add_theme_constant_override("margin_top", 3)
	desc_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(desc_margin)
	var desc := UIStyle.label(str(def["desc"]), 12, UIStyle.HINT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc.custom_minimum_size = Vector2(0, 28)
	desc.add_theme_constant_override("line_spacing", -2)
	desc_margin.add_child(desc)

	var foot_margin := MarginContainer.new()
	foot_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	foot_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(foot_margin)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	foot.alignment = BoxContainer.ALIGNMENT_BEGIN
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot_margin.add_child(foot)
	var keycap := PanelContainer.new()
	keycap.custom_minimum_size = Vector2(20, 19)
	keycap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	keycap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	keycap.add_theme_stylebox_override("panel", UIStyle.keycap_box())
	var key_label := UIStyle.label("", 11, UIStyle.KEYCAP_TEXT, 700)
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


func _make_big_button(text: String, kind: String, font_size: int = 13, vertical_padding: float = 8.0) -> Button:
	var color := UIStyle.TEXT
	match kind:
		"green":
			color = UIStyle.BIG_GREEN_TEXT
		"upgrade":
			color = UIStyle.BIG_UPGRADE_TEXT
		"danger":
			color = UIStyle.BIG_DANGER_TEXT
		"ghost":
			color = UIStyle.BIG_UPGRADE_TEXT
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	var top_pad := int(vertical_padding)
	UIStyle.apply_button(button,
		UIStyle.padded(UIStyle.big_button_box(kind), 10, top_pad, 10, top_pad),
		UIStyle.padded(UIStyle.big_button_box(kind, true), 10, top_pad, 10, top_pad),
		UIStyle.padded(UIStyle.big_button_box(kind, true), 10, top_pad, 10, top_pad),
		UIStyle.padded(UIStyle.big_button_box(kind), 10, top_pad, 10, top_pad),
		color, font_size, 600, false, null, null, color, 9.0)
	return button


func _set_tower_button_enabled(button: Button, enabled: bool) -> void:
	button.disabled = not enabled
	button.modulate = Color.WHITE if enabled else Color(1.0, 1.0, 1.0, 0.45)


func _build_view_hint() -> void:
	_view_hint = PanelContainer.new()
	_view_hint.name = "ViewHint"
	_view_hint.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hint_pill_box(), 13, 6, 13, 6))
	_view_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view_hint.anchor_left = 1.0
	_view_hint.anchor_right = 1.0
	_view_hint.anchor_top = 1.0
	_view_hint.anchor_bottom = 1.0
	_view_hint.offset_left = -DOCK_MARGIN
	_view_hint.offset_right = -DOCK_MARGIN
	_view_hint.offset_top = -DOCK_MARGIN
	_view_hint.offset_bottom = -DOCK_MARGIN
	_view_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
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
	_help_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.dock_box(), 16, 13, 16, 14))
	_help_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_help_panel.anchor_left = 0.0
	_help_panel.anchor_top = 0.0
	_help_panel.anchor_right = 0.0
	_help_panel.anchor_bottom = 0.0
	_help_panel.offset_left = DOCK_MARGIN
	_help_panel.offset_top = 86.0
	_help_panel.offset_right = DOCK_MARGIN + HELP_WIDTH
	_help_panel.offset_bottom = 86.0
	_help_panel.grow_horizontal = Control.GROW_DIRECTION_END
	_help_panel.grow_vertical = Control.GROW_DIRECTION_END
	_help_panel.visible = false
	_root.add_child(_help_panel)
	_blockers.append(_help_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_help_panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var title := UIStyle.eyebrow("Steuerung & Hilfe")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close_hint := UIStyle.label("Esc schließt", 11, UIStyle.HINT_DIM)
	close_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(close_hint)
	var head_gap := Control.new()
	head_gap.custom_minimum_size = Vector2(0, 8)
	head_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head_gap)
	_help_label = UIStyle.rich_label(HELP_TEXT, 12, UIStyle.TEXT_SOFT, 3)
	_help_label.custom_minimum_size = Vector2(HELP_WIDTH - 32.0, 0)
	_help_label.add_theme_font_size_override("bold_font_size", 12)
	_help_label.add_theme_color_override("default_color", UIStyle.TEXT_SOFT)
	col.add_child(_help_label)


func _build_phase_badge() -> void:
	_phase_badge = PanelContainer.new()
	_phase_badge.name = "PhaseBadge"
	_phase_badge.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.badge_box(), 18, 6, 18, 6))
	_phase_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phase_badge.anchor_left = 0.5
	_phase_badge.anchor_right = 0.5
	_phase_badge.anchor_top = 0.0
	_phase_badge.anchor_bottom = 0.0
	_phase_badge.offset_left = 0.0
	_phase_badge.offset_right = 0.0
	_phase_badge.offset_top = TOP_BADGE_Y
	_phase_badge.offset_bottom = TOP_BADGE_Y
	_phase_badge.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_phase_badge.grow_vertical = Control.GROW_DIRECTION_END
	_phase_badge.visible = false
	_root.add_child(_phase_badge)
	_phase_badge_label = UIStyle.label("", 13, UIStyle.TEXT, 600)
	_phase_badge.add_child(_phase_badge_label)


func _layout_phase_badge() -> void:
	var top := PHASE_WITH_BOSS_Y if _boss_visible else TOP_BADGE_Y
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
	_boss_bar.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.boss_box(), 18, 10, 18, 13))
	_boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar.anchor_left = 0.5
	_boss_bar.anchor_right = 0.5
	_boss_bar.anchor_top = 0.0
	_boss_bar.anchor_bottom = 0.0
	_boss_bar.offset_left = 0.0
	_boss_bar.offset_right = 0.0
	_boss_bar.offset_top = BOSS_TOP_Y
	_boss_bar.offset_bottom = BOSS_TOP_Y
	_boss_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_boss_bar.grow_vertical = Control.GROW_DIRECTION_END
	_boss_bar.custom_minimum_size = Vector2(520, 0)
	_boss_bar.visible = false
	_root.add_child(_boss_bar)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var boss_tag := UIStyle.label("⚠  BOSS-KAMPF", 11, UIStyle.WARNING, 700, false, true, 1.1)
	boss_tag.add_theme_font_override("font", UIStyle.spaced(UIStyle.body_font(700), 1.1))
	head.add_child(boss_tag)
	var head_spacer := Control.new()
	head_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(head_spacer)
	_boss_percent = UIStyle.label("100 %", 12, UIStyle.WARNING, 700)
	head.add_child(_boss_percent)
	_boss_title = UIStyle.label("", 14, UIStyle.TEXT_BRIGHT, 600)
	_boss_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_boss_title)
	_boss_progress = HudProgressBar.new()
	_boss_progress.custom_minimum_size = Vector2(0, 12)
	_boss_progress.bg_color = UIStyle.BOSS_BAR_BG
	_boss_progress.corner_radius = 6.0
	_boss_progress.gradient_colors = UIStyle.BOSS_BAR_COLORS.duplicate()
	col.add_child(_boss_progress)


func _build_toast() -> void:
	_toast = PanelContainer.new()
	_toast.name = "Toast"
	_toast.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.toast_box(), 16, 9, 16, 9))
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.anchor_left = 0.5
	_toast.anchor_right = 0.5
	_toast.anchor_top = 1.0
	_toast.anchor_bottom = 1.0
	_toast.offset_left = 0.0
	_toast.offset_right = 0.0
	_toast.offset_top = -176.0
	_toast.offset_bottom = -176.0
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toast.visible = false
	_root.add_child(_toast)
	_toast_label = UIStyle.label("", 13, UIStyle.TEXT, 600)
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
	gradient.colors = PackedColorArray([Color(4.0 / 255.0, 9.0 / 255.0, 16.0 / 255.0, 0.55), Color(3.0 / 255.0, 7.0 / 255.0, 13.0 / 255.0, 0.72), Color(3.0 / 255.0, 7.0 / 255.0, 13.0 / 255.0, 0.88)])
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

	_end_panel = PanelContainer.new()
	_end_panel.custom_minimum_size = Vector2(480, 0)
	_end_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_end_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.end_overlay_box(true), 28, 26, 28, 24))
	center.add_child(_end_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	_end_panel.add_child(col)

	_end_emblem = PanelContainer.new()
	_end_emblem.custom_minimum_size = Vector2(56, 56)
	_end_emblem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_end_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_emblem.add_theme_stylebox_override("panel", UIStyle.icon_badge_box(UIStyle.SUCCESS_BRIGHT, 26.0))
	col.add_child(_end_emblem)
	_end_emblem_glyph = UIStyle.label("★", 24, UIStyle.SUCCESS_BRIGHT, 700)
	_end_emblem_glyph.add_theme_font_override("font", UIStyle.icon_font(700))
	_end_emblem_glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_emblem_glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_end_emblem.add_child(_end_emblem_glyph)

	_end_eyebrow = UIStyle.eyebrow("Schlacht gewonnen", UIStyle.SUCCESS_BRIGHT)
	_end_eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var eyebrow_margin := MarginContainer.new()
	eyebrow_margin.add_theme_constant_override("margin_top", 12)
	eyebrow_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eyebrow_margin.add_child(_end_eyebrow)
	col.add_child(eyebrow_margin)

	_end_title = UIStyle.label("", 28, UIStyle.TEXT_BRIGHT, 700, true)
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_constant_override("line_spacing", -4)
	var title_margin := MarginContainer.new()
	title_margin.add_theme_constant_override("margin_top", 4)
	title_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_margin.add_child(_end_title)
	col.add_child(title_margin)

	_end_text = UIStyle.label("", 14, UIStyle.TEXT_SOFT)
	_end_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_text.add_theme_constant_override("line_spacing", 3)
	var text_margin := MarginContainer.new()
	text_margin.add_theme_constant_override("margin_top", 8)
	text_margin.add_theme_constant_override("margin_left", 10)
	text_margin.add_theme_constant_override("margin_right", 10)
	text_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_margin.add_child(_end_text)
	col.add_child(text_margin)

	_end_stats_row = HBoxContainer.new()
	_end_stats_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_end_stats_row.add_theme_constant_override("separation", 8)
	_end_stats_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stats_margin := MarginContainer.new()
	stats_margin.add_theme_constant_override("margin_top", 12)
	stats_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_margin.add_child(_end_stats_row)
	col.add_child(stats_margin)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 16)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)

	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	col.add_child(actions)
	_end_primary_button = _make_big_button("Neue Schlacht", "green", 15, 12.0)
	_end_primary_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_end_primary_button.pressed.connect(func() -> void: new_game_pressed.emit())
	UIStyle.attach_motion(_end_primary_button, 1.015, 0.98)
	actions.add_child(_end_primary_button)
	_end_menu_button = _make_big_button("Hauptmenü", "ghost", 14, 11.0)
	_end_menu_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_end_menu_button.pressed.connect(func() -> void: main_menu_pressed.emit())
	UIStyle.attach_motion(_end_menu_button, 1.015, 0.98)
	actions.add_child(_end_menu_button)


func _make_v_divider(color: Color) -> ColorRect:
	var divider := ColorRect.new()
	divider.color = color
	divider.custom_minimum_size = Vector2(1, 0)
	divider.size_flags_vertical = Control.SIZE_EXPAND_FILL
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return divider


func _make_h_divider(color: Color) -> ColorRect:
	var divider := ColorRect.new()
	divider.color = color
	divider.custom_minimum_size = Vector2(0, 1)
	divider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return divider
