class_name HUD
extends CanvasLayer
## Ingame-HUD im Sci-Fi-Konsolen-Design (UI/UX-Overhaul).
## Aufbau: Kommandozeile oben links (Credits, Leben, Welle, Gegner, Türme, Werkzeuge),
## rechte Spalte mit Wellensteuerung und ausgewähltem Trupp, interaktiver Einsatzrucksack
## unten links (öffnet per Mouse-Hover oder Klick zum Anheften, vier Einheitenkarten mit
## Statusleiste, Hinweiszeile und Abbrechen-Knopf), Hilfe, Phasen-/Pause-Chip,
## Boss-Leiste, Toast sowie Sieg-/Niederlage-Overlay.
## Das HUD ändert keinen Spielzustand; es meldet Bedienung über Signale an Game und
## schützt die Spielfläche über sichtbare Blocker-Rechtecke.

signal start_wave_pressed
signal build_type_selected(type: String)
signal speed_selected(speed: int)
signal autostart_toggled(enabled: bool)
signal sound_pressed
signal reset_view_pressed
signal pause_pressed
signal sell_pressed
signal skill_tree_pressed
signal new_game_pressed
signal main_menu_pressed

const DOCK_MARGIN := 10.0
const WAVE_DOCK_WIDTH := 272.0
const TOWER_DOCK_WIDTH := 272.0
const HELP_WIDTH := 392.0
const TOWER_IDLE_TEXT := "Kein Turm ausgewählt. Baue einen Turm auf eine freie Schneefläche."
const VIEW_HINT_BOLD := ["Ziehen:", "Rechts ziehen:", "Rad:", "0:"]
const VIEW_HINT_TEXT := [" drehen · ", " verschieben · ", " zoomen · ", " zurücksetzen"]
const HELP_TEXT := "[color=#9edcff][b]EINSATZRUCKSACK[/b][/color]\n[b]Türme bauen:[/b] Maus auf den Rucksack unten links führen (öffnet per Hover) oder anklicken (heftet ihn an). Einheit anklicken, dann eine freie Schneefläche anklicken. [b]Esc[/b], Rechtsklick oder „Abbrechen“ bricht ab.\n[b]Turm:[/b] Turm anklicken, um rechts seinen Skill Tree zu öffnen oder ihn zu verkaufen.\n\n[color=#9edcff][b]WELLEN & ANSICHT[/b][/color]\nWelle rechts oben oder mit [b]Leertaste[/b] starten. [b]Ziehen[/b] dreht die Kamera, [b]Rechts ziehen[/b] verschiebt, [b]Mausrad[/b] zoomt; Doppelklick oder [b]0[/b] setzt die Ansicht zurück, [b]Q[/b]/[b]E[/b] drehen, [b]R[/b]/[b]F[/b] kippen.\n\n[color=#9edcff][b]TASTEN & PAUSE[/b][/color]\n[b]1[/b]–[b]4[/b] Einheiten, [b]M[/b] Ton, [b]+[/b]/[b]−[/b] Tempo, [b]A[/b] Autostart. [b]Esc[/b] hebt die Auswahl auf, sonst öffnet Esc das Pausenmenü (Einstellungen [b]P[/b], Neustart, Hauptmenü, Beenden)."
const TOAST_DURATION := 1.7

# Rucksack-Geometrie (logisches Raster 1280×720).
const BACKPACK_TAB_W := 68.0
const BACKPACK_TAB_H := 92.0
const BACKPACK_PANEL_W := 640.0
const BACKPACK_PANEL_H := 256.0
const BACKPACK_PANEL_X := 76.0
const BACKPACK_PANEL_Y := 6.0
const BACKPACK_ROOT_H := 264.0
const BACKPACK_CARD_W := 146.0
const BACKPACK_CARD_H := 190.0
const BACKPACK_CLOSE_DELAY_MS := 190
const BACKPACK_PLACED_HOLD_MS := 420
const BACKPACK_OPEN_TIME := 0.16
## Kurze Rollenbezeichnung je Einheit für die Karten (Anzeige, keine Spiellogik).
const UNIT_ROLE_TEXT := {
	"clone_trooper": "Schnellfeuer",
	"clone_heavy": "Schwere Waffe",
	"ahsoka": "Jedi · Nahkampf",
	"anakin": "Jedi · Sturm",
}

var _root: Control

# Kommandozeile
var _stats_dock: PanelContainer
var _credits_value: Label
var _lives_value: Label
var _wave_value: Label
var _enemies_value: Label
var _towers_value: Label
var _icon_buttons: Dictionary = {}
var _icon_views: Dictionary = {}
var _sound_button: Button
var _help_button: Button
var _sound_muted := false
var _last_credits := ""
var _last_lives := ""
var _last_enemies := ""
var _last_towers := ""
var _last_wave := ""

# Wellensteuerung
var _wave_dock: PanelContainer
var _wave_button: Button
var _wave_title: Label
var _wave_bar: HudProgressBar
var _wave_percent_label: Label
var _wave_info: Label
var _wave_state_chip: PanelContainer
var _wave_state_label: Label
var _speed_buttons: Dictionary = {}
var _autostart_button: Button
var _auto_box: PanelContainer
var _auto_check_icon: UIIcon
var _auto_state_label: Label
var _speed := 1
var _autostart := false
var _wave_running := false
var _wave_current := 0

# Trupp-Panel (ausgewählte Einheit)
var _tower_dock: PanelContainer
var _tower_hint: Label
var _tower_info: RichTextLabel
var _tower_idle_box: VBoxContainer
var _tower_legacy_box: VBoxContainer
var _tower_active_box: VBoxContainer
var _tower_portrait: UnitPortrait
var _tower_name_label: Label
var _tower_level_label: Label
var _tower_spec_label: Label
var _tower_stat_grid: GridContainer
var _tower_stat_values: Dictionary = {}
var _tower_stat_signature := ""
var _tower_ability_label: Label
var _tower_skill_label: Label
var _sell_button: Button
var _skill_button: Button
var _tower_buttons_box: VBoxContainer
var _selected_tower_type := ""

# Rucksack
var _backpack_root: Control
var _backpack_tab: PanelContainer
var _backpack_tab_button: Button
var _backpack_led: ColorRect
var _backpack_panel: PanelContainer
var _backpack_title: Label
var _backpack_status_chip: PanelContainer
var _backpack_status_dot: ColorRect
var _backpack_status_label: Label
var _backpack_action_button: Button
var _backpack_hint_row: HBoxContainer
var _backpack_hint_label: Label
var _backpack_pinned := false
var _suppress_hover_open := false
var _modal_overlay := false
var _cards: Dictionary = {}
var _card_nodes: Dictionary = {}
var _keycaps: Dictionary = {}
var _build_credits := 0
var _selected_build := ""
var _available_types: Array[String] = []
var _backpack_open := false
var _backpack_closing := false
var _backpack_close_at := 0
var _backpack_tween: Tween = null
var _card_tweens: Array[Tween] = []
var _backpack_state := "closed"
var _backpack_state_history: Array[String] = ["closed"]
var _placed_until_ms := 0
var _pointer_override := Vector2.ZERO
var _has_pointer_override := false
var _led_tween: Tween = null

# Hinweis, Hilfe, Chips, Boss, Toast
var _view_hint: PanelContainer
var _show_hints: bool = true
var _show_tooltips: bool = true
var _help_panel: PanelContainer
var _help_label: RichTextLabel
var _phase_badge: PanelContainer
var _phase_badge_label: Label
var _pause_badge: PanelContainer
var _pause_label: Label
var _pause_text := "Pausiert"
var _boss_bar: PanelContainer
var _boss_title: Label
var _boss_percent: Label
var _boss_progress: HudProgressBar
var _boss_ghost_bar: HudProgressBar
var _boss_flash: ColorRect
var _boss_ghost_tween: Tween = null
var _boss_flash_tween: Tween = null
var _boss_show_tween: Tween = null
var _boss_visible := false
var _toast: PanelContainer
var _toast_label: Label
var _toast_tween: Tween = null

# End-Overlay
var _end_overlay: Control
var _end_panel: PanelContainer
var _end_emblem: PanelContainer
var _end_emblem_icon: UIIcon
var _end_eyebrow: Label
var _end_title: Label
var _end_text: Label
var _end_stats_row: GridContainer
var _end_primary_button: Button
var _end_menu_button: Button
var _end_tween: Tween = null

# Sichtbare Blocker (Maus-Klick-Schutz); [0] ist immer die Kommandozeile.
var _blockers: Array[Control] = []
var _value_tweens: Dictionary = {}


func _ready() -> void:
	layer = 10
	_build_interface()
	_root.resized.connect(_on_root_resized)
	_layout_top_badges.call_deferred()
	set_sound_muted(false)
	set_build_state(0, "", GameData.tower_types())
	_apply_tooltips_recursive(self, _show_tooltips)


func _process(_delta: float) -> void:
	if _root == null or not visible:
		return
	var now := Time.get_ticks_msec()
	_update_backpack_hover(now)
	if _placed_until_ms > 0 and now >= _placed_until_ms:
		_placed_until_ms = 0
		if _backpack_open and not _backpack_closing:
			if _selected_build.is_empty():
				_set_backpack_state("open")
			else:
				_set_backpack_state("placing")
			_update_backpack_header()


# --- Öffentliche Schnittstelle: Status --------------------------------------

func set_resources(value: int) -> void:
	_set_value(_credits_value, str(value), _last_credits == "" or _text_to_int(_last_credits) < value)
	_last_credits = str(value)


func set_lives(value: int) -> void:
	var previous := _text_to_int(_last_lives)
	var text := str(value)
	var changed := _lives_value.text != text
	_lives_value.text = text
	if _last_lives != "" and changed:
		if value < previous:
			_flash_damage(_lives_value, UIStyle.ROSE)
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
	var icon: UIIcon = _icon_views.get("sound", null)
	if icon != null:
		icon.set_colors(color)
	if _sound_button != null:
		_sound_button.set_meta("muted", muted)


func is_sound_muted() -> bool:
	return _sound_muted


# --- Wert-Animationen --------------------------------------------------------

func _text_to_int(text: String) -> int:
	if text.is_empty():
		return 0
	var first := text.split(" ")[0]
	return int(first) if first.is_valid_int() else 0


func _set_value(label: Label, text: String, animate: bool) -> void:
	if label == null:
		return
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
	label.scale = Vector2(1.14, 1.14)
	var tween := create_tween()
	tween.set_ignore_time_scale(true)
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "scale", Vector2.ONE, 0.20)
	tween.tween_property(label, "modulate", Color.WHITE, 0.24)
	_value_tweens[label] = tween


func _flash_damage(label: Label, flash_color: Color) -> void:
	if not is_inside_tree():
		return
	_kill_value_tween(label)
	label.pivot_offset = label.size * 0.5
	label.modulate = Color(flash_color.r * 1.35, flash_color.g * 0.8, flash_color.b * 0.8, 1.0)
	label.scale = Vector2(1.18, 1.18)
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


# --- Wellensteuerung ---------------------------------------------------------

func set_wave_ready(next_wave: int, enemy_count: int, label: String = "", start_bonus: int = -1) -> void:
	_wave_running = false
	_wave_current = maxi(0, next_wave - 1)
	_wave_button.disabled = false
	_wave_button.text = "Welle %d starten" % next_wave
	_wave_bar.progress = 0.0
	_wave_percent_label.text = "0 %"
	_wave_title.text = ("Welle %d · %s" % [next_wave, label]) if not label.is_empty() else ("Welle %d" % next_wave)
	_set_wave_state("Bereit", UIStyle.SUCCESS_BRIGHT)
	if label.is_empty():
		_wave_info.text = "Nächste Welle: %d Gegner" % enemy_count
	elif start_bonus >= 0:
		_wave_info.text = "Nächste: %s · Startbonus %d Credits" % [label, start_bonus]
	else:
		_wave_info.text = "Nächste: %s · %d Gegner" % [label, enemy_count]


## Freier Infotext im Wellen-Panel (z. B. Autostart-Countdown).
func set_wave_info(text: String) -> void:
	_wave_info.text = text


func get_pause_badge_text() -> String:
	return _pause_text


func set_pause_badge_text(text: String) -> void:
	_pause_text = text
	_pause_label.text = text.to_upper()


func set_wave_running(wave: int) -> void:
	_wave_running = true
	_wave_current = wave
	_wave_button.disabled = true
	_wave_button.text = "Welle %d läuft" % wave
	_wave_bar.progress = 0.0
	_wave_percent_label.text = "0 %"
	_wave_title.text = "Welle %d" % wave
	_set_wave_state("Läuft", UIStyle.WAVE)


func update_wave_progress(spawned: int, total: int, progress: float, label: String = "") -> void:
	if not _wave_running:
		return
	if label.is_empty():
		_wave_info.text = "Gegner erscheinen: %d / %d" % [spawned, total]
		if _wave_current > 0:
			_wave_title.text = "Welle %d" % _wave_current
	else:
		_wave_info.text = "Gegner erscheinen: %d / %d · %s" % [spawned, total, label]
		_wave_title.text = ("Welle %d · %s" % [_wave_current, label]) if _wave_current > 0 else label
	_wave_bar.progress = progress
	_wave_percent_label.text = "%d %%" % int(round(clampf(progress, 0.0, 1.0) * 100.0))


func show_wave_stopped() -> void:
	_wave_running = false
	_wave_button.disabled = true
	_wave_button.text = "Spiel beendet"
	_wave_title.text = "Gefecht beendet"
	_wave_info.text = "Keine aktive Welle"
	_wave_bar.progress = 0.0
	_wave_percent_label.text = "0 %"
	_set_wave_state("Beendet", UIStyle.MUTED)


func show_all_waves_done() -> void:
	_wave_running = false
	_wave_button.disabled = true
	_wave_button.text = "Alle Wellen beendet"
	_wave_title.text = "Alle Wellen abgeschlossen"
	_wave_info.text = ""
	_wave_bar.progress = 1.0
	_wave_percent_label.text = "100 %"
	_set_wave_state("Abgeschlossen", UIStyle.SUCCESS_BRIGHT)


func _set_wave_state(text: String, color: Color) -> void:
	_wave_state_label.text = text
	_wave_state_label.add_theme_color_override("font_color", color)
	_wave_state_chip.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_inset_box(color, true), 8, 2, 8, 3))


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


# --- Rucksack: öffentliche Schnittstelle -------------------------------------

## Aktualisiert Kosten, Auswahl, Verfügbarkeit und Platzierbarkeit der vier Einheitenkarten.
func set_build_state(credits: int, selected_type: String, available_types: Array[String]) -> void:
	var previous_selected := _selected_build
	_build_credits = credits
	_selected_build = selected_type
	_available_types = available_types.duplicate()
	for type in _cards:
		_refresh_card(type)
	_refresh_build_tooltips()
	if previous_selected != selected_type:
		if not selected_type.is_empty():
			_placed_until_ms = 0
			_set_backpack_state("unit_selected")
			_set_backpack_state("placing")
			_backpack_close_at = 0
			if not _backpack_open and not _backpack_closing:
				_open_backpack()
			else:
				_refresh_backpack_active_style()
				_update_backpack_header()
		else:
			_backpack_close_at = 0
			if _placed_until_ms == 0 and (_backpack_state == "placing" or _backpack_state == "unit_selected"):
				_set_backpack_state("cancelled")
			_refresh_backpack_active_style()
			_update_backpack_header()
	else:
		_refresh_backpack_active_style()
		_update_backpack_header()


## Game meldet eine erfolgreich abgeschlossene Platzierung.
func notify_tower_placed() -> void:
	_placed_until_ms = Time.get_ticks_msec() + BACKPACK_PLACED_HOLD_MS
	_backpack_close_at = 0
	_set_backpack_state("placed")
	_refresh_backpack_active_style()
	_update_backpack_header("placed")
	_pulse_backpack_panel()


func _refresh_card(type: String) -> void:
	var card: Button = _cards.get(type, null)
	if card == null:
		return
	var def: Dictionary = GameData.tower(type)
	var nodes: Dictionary = _card_nodes.get(type, {})
	var tint: Color = nodes.get("tint", GameData.tower_color(type))
	var selected: bool = type == _selected_build
	var cost := int(def["cost"])
	var available: bool = _available_types.has(type)
	var insufficient: bool = available and _build_credits < cost and not selected
	var blocked: bool = not available and not selected
	card.disabled = false
	card.add_theme_stylebox_override("normal", UIStyle.unit_card_box(tint, false, selected, insufficient or blocked))
	var hover_box := UIStyle.unit_card_box(tint, true, false, false) if not selected else UIStyle.unit_card_box(tint, false, true, false)
	card.add_theme_stylebox_override("hover", hover_box)
	card.add_theme_stylebox_override("pressed", hover_box)
	card.add_theme_stylebox_override("disabled", UIStyle.unit_card_box(tint, false, false, true))
	card.add_theme_stylebox_override("focus", UIStyle.focus_box(3.0))
	card.modulate = Color(1.0, 1.0, 1.0, 0.58 if blocked else 1.0)
	card.set_meta("unavailable_tooltip", not available)
	card.set_meta("selected", selected)
	card.set_meta("insufficient", insufficient or blocked)
	var cost_label: Label = nodes.get("cost_label", null)
	if cost_label != null:
		cost_label.text = "%d Credits" % cost
		cost_label.add_theme_color_override("font_color", UIStyle.MUTED if blocked else UIStyle.CREDITS)
	var status_label: Label = nodes.get("status_label", null)
	var check_icon: UIIcon = nodes.get("check_icon", null)
	if status_label != null:
		if selected:
			status_label.text = "Aktiv"
			status_label.add_theme_color_override("font_color", UIStyle.ACCENT)
		elif blocked:
			status_label.text = "Gesperrt"
			status_label.add_theme_color_override("font_color", UIStyle.MUTED)
		elif _build_credits < cost:
			status_label.text = "Fehlt %d" % (cost - _build_credits)
			status_label.add_theme_color_override("font_color", UIStyle.AMBER)
		else:
			status_label.text = "Bereit"
			status_label.add_theme_color_override("font_color", UIStyle.MINT)
	if check_icon != null:
		check_icon.visible = selected
	var portrait: UnitPortrait = nodes.get("portrait", null)
	if portrait != null:
		portrait.modulate = Color(1.0, 1.0, 1.0, 0.62 if blocked else 1.0)


func _refresh_build_tooltips() -> void:
	for type in _cards:
		var card: Button = _cards[type]
		var def: Dictionary = GameData.tower(type)
		var keycode := 0
		if _keycaps.has(type):
			keycode = int(_keycaps[type]["keycode"])
		if _available_types.has(type):
			_store_tooltip(card, "%s bauen – Taste %s" % [def["name"], GameSettings.key_label(keycode)])
		else:
			_store_tooltip(card, "%s bauen – nicht verfügbar" % def["name"])


func set_hotkey_labels(labels: Dictionary) -> void:
	for type in _keycaps:
		var entry: Dictionary = _keycaps[type]
		var keycode := int(labels.get(type, 0))
		entry["keycode"] = keycode
		var key_label: Label = entry["label"]
		key_label.text = GameSettings.key_label(keycode)
	_refresh_build_tooltips()


## Kurze Toast-Meldung oben mittig (Hinweise, Fehler, Credits, Wellen, Boss).
func toast(text: String) -> void:
	if _toast == null:
		return
	_toast_label.text = text
	_toast.visible = true
	_toast.modulate.a = 0.0
	_toast.offset_top = 180.0
	_toast.offset_bottom = 180.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.set_ignore_time_scale(true)
	_toast_tween.set_parallel(true)
	_toast_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.18)
	_toast_tween.tween_property(_toast, "offset_top", 190.0, 0.20)
	_toast_tween.tween_property(_toast, "offset_bottom", 190.0, 0.20)
	_toast_tween.set_parallel(false)
	_toast_tween.tween_interval(TOAST_DURATION)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.25)
	_toast_tween.tween_callback(func() -> void: _toast.visible = false)


func get_toast_text() -> String:
	return _toast_label.text


func is_toast_visible() -> bool:
	return _toast.visible


# --- Rucksack: Hover-Logik, Animation und Zustände ----------------------------

## Öffnet den Rucksack (per Hover, Hotkey oder Test).
func _open_backpack(instant: bool = false) -> void:
	if _backpack_tween != null and _backpack_tween.is_valid():
		_backpack_tween.kill()
	_backpack_closing = false
	_backpack_close_at = 0
	_suppress_hover_open = false
	var was_open := _backpack_open
	_backpack_open = true
	_backpack_panel.visible = true
	_refresh_backpack_active_style()
	_backpack_tab.add_theme_stylebox_override("normal", UIStyle.backpack_tab2_box(true, false))
	_backpack_tab.add_theme_stylebox_override("hover", UIStyle.backpack_tab2_box(true, true))
	_backpack_led.color = UIStyle.HOLO_BRIGHT
	if not was_open:
		if _selected_build.is_empty() and (_backpack_state == "closed" or _backpack_state == "cancelled" or _backpack_state == "placed"):
			_placed_until_ms = 0
			_set_backpack_state("open")
		_update_backpack_header()
		if instant or not is_inside_tree():
			_backpack_panel.modulate.a = 1.0
			_backpack_panel.position.x = BACKPACK_PANEL_X
			_reveal_cards(true)
		else:
			_backpack_panel.modulate.a = 0.0
			_backpack_panel.position.x = BACKPACK_PANEL_X - 26.0
			_backpack_tween = create_tween()
			_backpack_tween.set_ignore_time_scale(true)
			_backpack_tween.set_parallel(true)
			_backpack_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_backpack_tween.tween_property(_backpack_panel, "modulate:a", 1.0, BACKPACK_OPEN_TIME)
			_backpack_tween.tween_property(_backpack_panel, "position:x", BACKPACK_PANEL_X, BACKPACK_OPEN_TIME + 0.02)
			_reveal_cards(false)


func _close_backpack(instant: bool = false) -> void:
	if _backpack_tween != null and _backpack_tween.is_valid():
		_backpack_tween.kill()
	_kill_card_tweens()
	_backpack_open = false
	_backpack_pinned = false
	_backpack_close_at = 0
	_backpack_tab.add_theme_stylebox_override("normal", UIStyle.backpack_tab2_box(false, false))
	_backpack_tab.add_theme_stylebox_override("hover", UIStyle.backpack_tab2_box(false, true))
	_backpack_led.color = UIStyle.AMBER
	if instant or not is_inside_tree():
		_finish_close_backpack()
		return
	_backpack_closing = true
	_backpack_tween = create_tween()
	_backpack_tween.set_ignore_time_scale(true)
	_backpack_tween.set_parallel(true)
	_backpack_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_backpack_tween.tween_property(_backpack_panel, "modulate:a", 0.0, 0.12)
	_backpack_tween.tween_property(_backpack_panel, "position:x", BACKPACK_PANEL_X - 22.0, 0.14)
	_backpack_tween.set_parallel(false)
	_backpack_tween.tween_callback(_finish_close_backpack)


func _finish_close_backpack() -> void:
	_backpack_closing = false
	_backpack_panel.visible = false
	_backpack_panel.modulate.a = 1.0
	_backpack_panel.position.x = BACKPACK_PANEL_X
	_reveal_cards(true)
	_set_backpack_state("closed")
	_update_backpack_header()


func _reveal_cards(instant: bool) -> void:
	_kill_card_tweens()
	var index := 0
	for type in GameData.TOWER_ORDER:
		var card: Button = _cards.get(type, null)
		if card == null:
			continue
		card.modulate = Color(1.0, 1.0, 1.0, card.modulate.a)
		if instant or not is_inside_tree():
			card.modulate.a = _card_base_alpha(type)
		else:
			card.modulate.a = 0.0
			var tween := create_tween()
			tween.set_ignore_time_scale(true)
			tween.tween_interval(0.028 * float(index))
			tween.tween_property(card, "modulate:a", _card_base_alpha(type), 0.15)
			_card_tweens.append(tween)
		index += 1


func _card_base_alpha(type: String) -> float:
	return 0.58 if (not _available_types.has(type) and type != _selected_build) else 1.0


func _kill_card_tweens() -> void:
	for tween in _card_tweens:
		if tween != null and tween.is_valid():
			tween.kill()
	_card_tweens.clear()


func _set_backpack_state(state: String) -> void:
	if _backpack_state == state:
		return
	_backpack_state = state
	_backpack_state_history.append(state)


func get_backpack_state() -> String:
	return _backpack_state


func get_backpack_state_history() -> Array[String]:
	return _backpack_state_history.duplicate()


func is_backpack_open() -> bool:
	return _backpack_open


func is_backpack_pinned() -> bool:
	return _backpack_pinned


func get_backpack_tab_button() -> Button:
	return _backpack_tab_button


func get_backpack_action_button() -> Button:
	return _backpack_action_button


func get_backpack_status_text() -> String:
	return _backpack_status_label.text if _backpack_status_label != null else ""


func get_backpack_hint_text() -> String:
	return _backpack_hint_label.text if _backpack_hint_label != null else ""


func is_backpack_hint_visible() -> bool:
	return _backpack_hint_row != null and _backpack_hint_row.visible


func get_backpack_panel() -> PanelContainer:
	return _backpack_panel


func get_backpack_tab() -> PanelContainer:
	return _backpack_tab


func get_backpack_close_delay_ms() -> int:
	return BACKPACK_CLOSE_DELAY_MS


func get_card_affordability_text(type: String) -> String:
	if not _card_nodes.has(type):
		return ""
	var label: Label = _card_nodes[type].get("status_label", null)
	return label.text if label != null else ""


## Nur für Tests: legt die Zeigerposition fest, ohne die echte Maus zu bewegen.
func set_backpack_pointer_override(point: Vector2) -> void:
	_pointer_override = point
	_has_pointer_override = true


func clear_backpack_pointer_override() -> void:
	_has_pointer_override = false


## Deterministischer Hover-Schritt für Tests (echter Lauf nutzt _process).
func debug_update_pointer(point: Vector2, now_ms: int) -> void:
	set_backpack_pointer_override(point)
	_update_backpack_hover(now_ms)


func _pointer_position() -> Vector2:
	if _has_pointer_override:
		return _pointer_override
	return get_viewport().get_mouse_position()


func _point_in_backpack_area(point: Vector2) -> bool:
	if _backpack_tab != null and _backpack_tab.visible and _backpack_tab.get_global_rect().grow(8.0).has_point(point):
		return true
	if _backpack_panel != null and _backpack_panel.visible and _backpack_panel.modulate.a > 0.12 and _backpack_panel.get_global_rect().grow(8.0).has_point(point):
		return true
	return false


func _update_backpack_hover(now: int) -> void:
	if _backpack_panel == null:
		return
	var point := _pointer_position()
	var inside := _point_in_backpack_area(point)
	if not inside:
		_suppress_hover_open = false
	if _backpack_closing:
		if inside and not _suppress_hover_open:
			_open_backpack()
		return
	if not _backpack_open:
		if inside and not _suppress_hover_open:
			_open_backpack()
		return
	if not _selected_build.is_empty() or _backpack_pinned:
		# Während der Platzierung oder bei angeheftetem Rucksack bleibt er stabil geöffnet.
		_backpack_close_at = 0
		return
	if inside:
		_backpack_close_at = 0
		return
	if _backpack_close_at == 0:
		_backpack_close_at = now + BACKPACK_CLOSE_DELAY_MS
		return
	if now >= _backpack_close_at:
		_close_backpack()


## Klick auf den Rucksack-Tab: öffnet und heftet den Rucksack an (bleibt offen, auch wenn
## die Maus ihn verlässt). Ein zweiter Klick löst die Anheftung wieder.
func _on_tab_pressed() -> void:
	if _backpack_open and not _backpack_closing:
		if _backpack_pinned:
			_backpack_pinned = false
			_backpack_close_at = 0
			_refresh_backpack_active_style()
			_update_backpack_header()
			_update_backpack_hover(Time.get_ticks_msec())
		else:
			_backpack_pinned = true
			_suppress_hover_open = false
			_backpack_close_at = 0
			_refresh_backpack_active_style()
			_update_backpack_header()
	else:
		_open_backpack()
		_backpack_pinned = true
		_refresh_backpack_active_style()
		_update_backpack_header()


## Kopfknopf des Rucksacks: „Abbrechen“ hebt die Auswahl auf, „Schließen“ schließt das Panel.
func _on_backpack_action_pressed() -> void:
	if not _backpack_open:
		return
	if not _selected_build.is_empty():
		# Gleicher Weg wie ein zweiter Klick auf die gewählte Karte: Game hebt die Auswahl auf.
		build_type_selected.emit(_selected_build)
	else:
		_unpin_and_close()


func _unpin_and_close() -> void:
	_backpack_pinned = false
	_backpack_close_at = 0
	# Der Zeiger steht noch im Panel: Hover darf den Rucksack nicht sofort wieder öffnen.
	_suppress_hover_open = true
	_close_backpack()


func _refresh_backpack_active_style() -> void:
	if _backpack_panel == null:
		return
	var active := not _selected_build.is_empty()
	_backpack_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.backpack_drawer2_box(active), 11, 8, 11, 9))
	var tab_hovered := _backpack_tab != null and _backpack_tab.get_global_rect().has_point(_pointer_position())
	_backpack_tab.add_theme_stylebox_override("normal", UIStyle.backpack_tab2_box(_backpack_open, tab_hovered))
	_backpack_tab.add_theme_stylebox_override("hover", UIStyle.backpack_tab2_box(_backpack_open, true))


func _update_backpack_header(override: String = "") -> void:
	if _backpack_status_label == null:
		return
	# Während der kurzen Bestätigungsphase nach dem Bau zeigt die Pille „PLATZIERT“,
	# auch wenn die Auswahl bestehen bleibt und set_build_state den Kopf erneut aktualisiert.
	if override.is_empty() and _backpack_open and _backpack_state == "placed" and _placed_until_ms > 0:
		override = "placed"
	var accent := UIStyle.MUTED
	var hint := ""
	var action_text := ""
	if override == "placed":
		var placed_name := _selected_display_name()
		_backpack_status_label.text = "PLATZIERT" if placed_name.is_empty() else "PLATZIERT · %s" % placed_name.to_upper()
		accent = UIStyle.MINT
		hint = "Platziert. Weitere freie Fläche anklicken oder Esc drücken." if not _selected_build.is_empty() else "Platziert."
	elif not _selected_build.is_empty():
		_backpack_status_label.text = "AKTIV · %s" % _selected_display_name().to_upper()
		accent = UIStyle.ACCENT
		hint = "Freie Schneefläche anklicken zum Platzieren. Esc oder Rechtsklick bricht ab."
	elif _backpack_open and _backpack_state == "cancelled":
		_backpack_status_label.text = "AUSWAHL AUFGEHOBEN"
		accent = UIStyle.MUTED
		hint = "Einheit anklicken, um eine neue Platzierung zu starten."
	elif _backpack_open:
		_backpack_status_label.text = "ANGEHEFTET · BLEIBT OFFEN" if _backpack_pinned else "BEREIT · EINHEIT WÄHLEN"
		accent = UIStyle.HOLO_SOFT
		hint = "Einheit anklicken, dann auf eine freie Schneefläche klicken."
	else:
		_backpack_status_label.text = "BEREIT · 4 EINHEITEN"
		accent = UIStyle.MUTED
	_backpack_status_label.add_theme_color_override("font_color", accent)
	_backpack_status_chip.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_inset_box(accent, true), 7, 1, 7, 2))
	_backpack_status_dot.color = accent
	if _backpack_hint_label != null:
		_backpack_hint_label.text = hint
	if _backpack_hint_row != null:
		_backpack_hint_row.visible = _show_hints and _backpack_open and not hint.is_empty()
	if _backpack_action_button != null:
		_backpack_action_button.visible = _backpack_open
		if _backpack_open:
			if not _selected_build.is_empty():
				action_text = "Abbrechen"
				_store_tooltip(_backpack_action_button, "Auswahl aufheben (Esc)")
			else:
				action_text = "Schließen"
				_store_tooltip(_backpack_action_button, "Rucksack schließen")
			_backpack_action_button.text = action_text
			_apply_tooltip(_backpack_action_button)


func _apply_tooltip(control: Control) -> void:
	if control.has_meta("_eb_tooltip"):
		control.tooltip_text = str(control.get_meta("_eb_tooltip")) if (_show_tooltips and not _modal_overlay) else ""


func _selected_display_name() -> String:
	if _selected_build.is_empty():
		return ""
	return str(GameData.tower(_selected_build).get("name", _selected_build))


func _pulse_backpack_panel() -> void:
	if _backpack_panel == null or not is_inside_tree():
		return
	var pulse := create_tween()
	pulse.set_ignore_time_scale(true)
	_backpack_panel.modulate = Color(1.25, 1.25, 1.25, _backpack_panel.modulate.a)
	pulse.tween_property(_backpack_panel, "modulate", Color.WHITE, 0.32)


# --- Trupp-Panel --------------------------------------------------------------

func show_tower_idle() -> void:
	_selected_tower_type = ""
	if _tower_buttons_box != null:
		# Im Leerzustand keine toten Knöpfe zeigen; sie erscheinen mit der Turmauswahl.
		_tower_buttons_box.visible = false
	if _tower_info != null:
		_tower_info.text = TOWER_IDLE_TEXT
		_tower_info.add_theme_color_override("default_color", UIStyle.MUTED)
	if _tower_idle_box != null:
		_tower_idle_box.visible = true
	if _tower_legacy_box != null:
		_tower_legacy_box.visible = false
	if _tower_active_box != null:
		_tower_active_box.visible = false
	if _tower_hint != null:
		_tower_hint.visible = _show_hints
	if _sell_button != null:
		_sell_button.text = "Verkaufen"
		_set_tower_button_enabled(_sell_button, false)
	if _skill_button != null:
		_skill_button.text = "SKILL TREE"
		_set_tower_button_enabled(_skill_button, false)
	if _tower_skill_label != null:
		_tower_skill_label.text = ""
		_tower_skill_label.visible = false


## Kompatibler Text-Aufruf (bisheriges Rich-Text-Dock, u. a. für reine HUD-Tests).
## Es gibt keinen Upgrade-Knopf mehr: Turmverbesserungen laufen über den Skill Tree.
func show_tower_info(html: String, sell_text: String, sell_enabled: bool) -> void:
	_tower_buttons_box.visible = true
	_tower_info.text = html
	_tower_info.add_theme_color_override("default_color", UIStyle.TEXT_SOFT)
	if _tower_idle_box != null:
		_tower_idle_box.visible = false
	if _tower_active_box != null:
		_tower_active_box.visible = false
	if _tower_legacy_box != null:
		_tower_legacy_box.visible = true
	_tower_hint.visible = false
	_sell_button.text = sell_text
	_set_tower_button_enabled(_sell_button, sell_enabled)
	if _skill_button != null:
		_skill_button.text = "SKILL TREE"
		_set_tower_button_enabled(_skill_button, false)
	if _tower_skill_label != null:
		_tower_skill_label.text = ""
		_tower_skill_label.visible = false


## Strukturierte Anzeige der ausgewählten Einheit (Name, Porträt, Werte, Skill-Fortschritt).
func show_tower_selection(info: Dictionary, sell_text: String, sell_enabled: bool) -> void:
	_tower_buttons_box.visible = true
	_tower_info.text = str(info.get("html", ""))
	_tower_info.add_theme_color_override("default_color", UIStyle.TEXT_SOFT)
	_selected_tower_type = str(info.get("type", ""))
	_tower_idle_box.visible = false
	_tower_legacy_box.visible = false
	_tower_active_box.visible = true
	_tower_hint.visible = false
	_tower_portrait.set_unit_type(_selected_tower_type)
	_tower_name_label.text = str(info.get("name", ""))
	_tower_level_label.text = "★ Basisausführung · nur Skill Tree"
	var spec_name := str(info.get("specialization", ""))
	if _tower_spec_label != null:
		_tower_spec_label.text = ("Spezialisierung: %s" % spec_name) if not spec_name.is_empty() else ""
		_tower_spec_label.visible = not spec_name.is_empty()
	var rows: Array = []
	if info.has("damage"):
		rows.append(["Schaden", str(info["damage"])])
	if info.has("range"):
		rows.append(["Reichweite", str(info["range"])])
	if info.has("fire_rate"):
		rows.append(["Feuerrate", "%s / s" % str(info["fire_rate"])])
	if info.has("health") and not str(info["health"]).is_empty():
		rows.append(["Leben", str(info["health"])])
	if info.has("kills"):
		rows.append(["Abschüsse", str(info["kills"])])
	if info.has("sell"):
		rows.append(["Verkauf", str(info["sell"])])
	_rebuild_tower_stats(rows)
	_tower_ability_label.text = str(info.get("ability", ""))
	_tower_ability_label.visible = not _tower_ability_label.text.is_empty()
	# Individueller Skill-Fortschritt dieser Einheit (Level, XP, Punkte, Spezialisierung).
	var skill_line := str(info.get("skill_line", ""))
	if _tower_skill_label != null:
		_tower_skill_label.text = skill_line
		_tower_skill_label.visible = not skill_line.is_empty()
	var skill_points := int(info.get("skill_points", 0))
	if _skill_button != null:
		_skill_button.text = "SKILL TREE · %d" % skill_points if skill_points > 0 else "SKILL TREE"
		_set_tower_button_enabled(_skill_button, true)
	_sell_button.text = sell_text
	_set_tower_button_enabled(_sell_button, sell_enabled)


func _rebuild_tower_stats(rows: Array) -> void:
	var signature := ""
	for row in rows:
		signature += str(row[0]) + "=" + str(row[1]) + ";"
	if signature == _tower_stat_signature:
		return
	_tower_stat_signature = signature
	_tower_stat_values.clear()
	for child in _tower_stat_grid.get_children():
		_tower_stat_grid.remove_child(child)
		child.free()
	for row in rows:
		var cell := PanelContainer.new()
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_capsule_box(Color(UIStyle.HUD2_MINT.r, UIStyle.HUD2_MINT.g, UIStyle.HUD2_MINT.b, 0.14)), 5, 2, 5, 2))
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 4)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(line)
		var key_label := UIStyle.label(str(row[0]), 11, UIStyle.MUTED, 500, true)
		key_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(key_label)
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(spacer)
		var value_label := UIStyle.label(str(row[1]), 12, UIStyle.TEXT_BRIGHT, 700, true)
		value_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(value_label)
		_tower_stat_grid.add_child(cell)
		_tower_stat_values[str(row[0])] = str(row[1])


func get_tower_detail_value(key: String) -> String:
	return str(_tower_stat_values.get(key, ""))


func get_selected_tower_portrait_type() -> String:
	return _tower_portrait.unit_type if _tower_portrait != null else ""


# --- Chips, Hilfe, Boss, End-Overlay -----------------------------------------

func set_phase_badge(text: String) -> void:
	if text.is_empty():
		_phase_badge.visible = false
		return
	_phase_badge_label.text = text
	_phase_badge.visible = true
	_layout_top_badges.call_deferred()


func set_pause_badge(visible_now: bool) -> void:
	_pause_badge.visible = visible_now
	if visible_now:
		_layout_top_badges.call_deferred()


func _on_root_resized() -> void:
	_layout_top_badges.call_deferred()


## Hält Phasen- und Pausen-Chip mittig in der freien Lücke zwischen Kommandozeile und rechter Spalte.
func _layout_top_badges() -> void:
	if _phase_badge == null or _stats_dock == null or _wave_dock == null:
		return
	var root_rect := _root.get_global_rect()
	var stats_rect := _stats_dock.get_global_rect()
	var wave_rect := _wave_dock.get_global_rect()
	var left := stats_rect.end.x
	var right := wave_rect.position.x
	var root_center := root_rect.position.x + root_rect.size.x * 0.5
	var center := root_center
	if right - left > 120.0:
		center = (left + right) * 0.5
	var delta := center - root_center
	_place_top_badge(_phase_badge, delta)
	_place_top_badge(_pause_badge, delta)


func _place_top_badge(badge: Control, delta: float) -> void:
	if badge == null:
		return
	badge.offset_left = delta
	badge.offset_right = delta


func set_help_visible(show_help: bool) -> void:
	_help_panel.visible = show_help and _show_hints
	_apply_icon_button_style(_help_button, "help", _help_panel.visible)


## Einstellung „Hinweise anzeigen“: blendet Hilfstexte (Rucksackhinweis, Sicht-Hinweis) aus.
func set_show_hints(enabled: bool) -> void:
	_show_hints = enabled
	if _view_hint != null:
		_view_hint.visible = enabled
	if _backpack_hint_row != null:
		_backpack_hint_row.visible = enabled and _backpack_open and _backpack_hint_label != null and not _backpack_hint_label.text.is_empty()
	if _tower_hint != null:
		_tower_hint.visible = enabled and _selected_tower_type.is_empty()
	if not enabled and _help_panel != null and _help_panel.visible:
		set_help_visible(false)


func are_hints_shown() -> bool:
	return _show_hints


## Einstellung „Tooltips anzeigen“: sichert und entfernt alle Tooltip-Texte im HUD.
func set_show_tooltips(enabled: bool) -> void:
	_show_tooltips = enabled
	_apply_tooltips_recursive(self, _show_tooltips and not _modal_overlay)


func are_tooltips_shown() -> bool:
	return _show_tooltips


## Blendet HUD-Tooltips aus, solange ein modales Fenster (Pause, Einstellungen, Hilfe,
## Skill Tree, Anzeige-Bestätigung, Endbildschirm) über dem HUD liegt. Native Tooltips
## renders sonst über jedem Panel (gefundener Darstellungsfehler Runde 10).
func set_modal_overlay(active: bool) -> void:
	if _modal_overlay == active:
		return
	_modal_overlay = active
	_apply_tooltips_recursive(self, _show_tooltips and not _modal_overlay)


func is_modal_overlay_active() -> bool:
	return _modal_overlay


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
	control.tooltip_text = text if (_show_tooltips and not _modal_overlay) else ""


func toggle_help() -> void:
	set_help_visible(not _help_panel.visible)


func is_help_visible() -> bool:
	return _help_panel.visible


func show_boss_bar(title_text: String, ratio: float) -> void:
	_boss_visible = true
	_boss_title.text = title_text
	var clamped := clampf(ratio, 0.0, 1.0)
	_boss_progress.progress = clamped
	_boss_ghost_bar.progress = clamped
	_boss_percent.text = "%d %%" % int(round(clamped * 100.0))
	_boss_bar.visible = true
	_boss_bar.modulate.a = 0.0
	if _boss_show_tween != null and _boss_show_tween.is_valid():
		_boss_show_tween.kill()
	if is_inside_tree():
		_boss_show_tween = create_tween()
		_boss_show_tween.set_ignore_time_scale(true)
		_boss_show_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_boss_show_tween.tween_property(_boss_bar, "modulate:a", 1.0, 0.20)
	else:
		_boss_bar.modulate.a = 1.0


func update_boss_bar(title_text: String, ratio: float) -> void:
	_boss_title.text = title_text
	var clamped := clampf(ratio, 0.0, 1.0)
	var previous := _boss_progress.progress
	_boss_progress.progress = clamped
	_boss_percent.text = "%d %%" % int(round(clamped * 100.0))
	if clamped < previous - 0.0001:
		# Flüssige Reaktion: sofortiger neuer Wert, nachlaufender Schadensschatten, kurzer Impuls.
		if _boss_ghost_tween != null and _boss_ghost_tween.is_valid():
			_boss_ghost_tween.kill()
		_boss_ghost_bar.progress = maxf(_boss_ghost_bar.progress, previous)
		if is_inside_tree():
			_boss_ghost_tween = create_tween()
			_boss_ghost_tween.set_ignore_time_scale(true)
			_boss_ghost_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_boss_ghost_tween.tween_interval(0.08)
			_boss_ghost_tween.tween_property(_boss_ghost_bar, "progress", clamped, 0.55)
			if _boss_flash_tween != null and _boss_flash_tween.is_valid():
				_boss_flash_tween.kill()
			_boss_flash.color = Color(1.0, 0.86, 0.70, 0.32)
			_boss_flash_tween = create_tween()
			_boss_flash_tween.set_ignore_time_scale(true)
			_boss_flash_tween.tween_property(_boss_flash, "color:a", 0.0, 0.24)
		else:
			_boss_ghost_bar.progress = clamped
	else:
		_boss_ghost_bar.progress = clamped


func hide_boss_bar() -> void:
	_boss_visible = false
	_boss_bar.visible = false
	_boss_bar.modulate.a = 1.0
	if _boss_ghost_tween != null and _boss_ghost_tween.is_valid():
		_boss_ghost_tween.kill()
	if _boss_flash_tween != null and _boss_flash_tween.is_valid():
		_boss_flash_tween.kill()
	if _boss_show_tween != null and _boss_show_tween.is_valid():
		_boss_show_tween.kill()
	_boss_ghost_bar.progress = 0.0
	_boss_flash.color.a = 0.0
	_layout_top_badges.call_deferred()


func is_boss_bar_visible() -> bool:
	return _boss_bar.visible


func get_boss_title_text() -> String:
	return _boss_title.text


func get_boss_ratio() -> float:
	return _boss_progress.progress


func get_boss_ghost_ratio() -> float:
	return _boss_ghost_bar.progress


func show_end_overlay(victory: bool, wave: int, lives: int, stats: Dictionary = {}) -> void:
	var total := GameData.total_waves()
	var accent := UIStyle.SUCCESS_BRIGHT if victory else UIStyle.DANGER_BRIGHT
	_end_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.holo_sheet2_box(accent), 30, 24, 30, 24))
	_end_emblem.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_capsule_box(Color(accent.r, accent.g, accent.b, 0.62)), 15, 15, 15, 15))
	_end_emblem_icon.set_icon("star" if victory else "close", accent)
	_end_eyebrow.text = "SCHLACHT GEWONNEN" if victory else "SCHLACHT VERLOREN"
	_end_eyebrow.add_theme_color_override("font_color", accent)
	var items: Array = []
	if victory:
		_end_title.text = "Echo Base hält!"
		_end_title.add_theme_color_override("font_color", UIStyle.TEXT_BRIGHT)
		_end_text.text = "Der AT-AT liegt im Schnee. Die Schlacht von Hoth ist gewonnen – %d von %d Wellen abgewehrt, %d Leben übrig." % [total, total, lives]
		items.append({"text": "Wellen %d / %d" % [total, total], "color": accent, "icon": "wave"})
		items.append({"text": "Leben übrig %d" % lives, "color": UIStyle.SUCCESS_BRIGHT, "icon": "lives"})
	else:
		_end_title.text = "Echo Base gefallen"
		_end_title.add_theme_color_override("font_color", UIStyle.DANGER_TEXT)
		_end_text.text = "Die imperiale Armee hat den Eingang gestürmt. Du hast Welle %d von %d erreicht." % [maxi(1, wave), total]
		items.append({"text": "Erreichte Welle %d / %d" % [maxi(1, wave), total], "color": accent, "icon": "wave"})
	if stats.has("credits_earned"):
		items.append({"text": "Erhaltene Credits +%d" % int(stats["credits_earned"]), "color": UIStyle.CREDITS, "icon": "credits"})
	if stats.has("kills") and int(stats["kills"]) > 0:
		items.append({"text": "Abschüsse %d" % int(stats["kills"]), "color": UIStyle.HOLO, "icon": "enemy"})
	elif stats.has("towers") and int(stats["towers"]) > 0:
		items.append({"text": "Türme im Einsatz %d" % int(stats["towers"]), "color": UIStyle.MINT, "icon": "towers"})
	_set_end_chips(items)
	_end_primary_button.text = "Neue Schlacht"
	set_help_visible(false)
	_phase_badge.visible = false
	hide_boss_bar()
	_end_overlay.visible = true
	_end_overlay.modulate.a = 0.0
	_end_panel.scale = Vector2(0.965, 0.965)
	_end_panel.modulate.a = 0.0
	if _end_tween != null and _end_tween.is_valid():
		_end_tween.kill()
	if is_inside_tree():
		_end_tween = create_tween()
		_end_tween.set_ignore_time_scale(true)
		_end_tween.set_parallel(true)
		_end_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_end_tween.tween_property(_end_overlay, "modulate:a", 1.0, 0.22)
		_end_tween.tween_property(_end_panel, "scale", Vector2.ONE, 0.30)
		_end_tween.tween_property(_end_panel, "modulate:a", 1.0, 0.24)
	else:
		_end_overlay.modulate.a = 1.0
		_end_panel.scale = Vector2.ONE
		_end_panel.modulate.a = 1.0
	_end_primary_button.grab_focus()


func _set_end_chips(items: Array) -> void:
	for child in _end_stats_row.get_children():
		_end_stats_row.remove_child(child)
		child.free()
	_end_stats_row.columns = 2 if items.size() > 1 else 1
	for item in items:
		var data: Dictionary = item if item is Dictionary else {"text": str(item)}
		var color: Color = data.get("color", UIStyle.HOLO)
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.end_stat_box(color), 11, 7, 12, 7))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(row)
		if data.has("icon"):
			var icon := UIIcon.new(str(data["icon"]), color, 15.0)
			row.add_child(icon)
		var text_label := UIStyle.label(str(data.get("text", "")), 13, UIStyle.TEXT_BRIGHT, 600, true)
		text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(text_label)
		_end_stats_row.add_child(chip)


func hide_end_overlay() -> void:
	if _end_tween != null and _end_tween.is_valid():
		_end_tween.kill()
	_end_overlay.visible = false
	_end_overlay.modulate.a = 1.0
	_end_panel.scale = Vector2.ONE
	_end_panel.modulate.a = 1.0


func is_end_overlay_visible() -> bool:
	return _end_overlay.visible


func get_end_title() -> String:
	return _end_title.text


func get_end_text() -> String:
	return _end_text.text


func get_end_stats_texts() -> Array[String]:
	var texts: Array[String] = []
	for text in collect_label_texts(_end_stats_row):
		texts.append(text)
	return texts


func collect_label_texts(node: Node) -> Array[String]:
	var texts: Array[String] = []
	if node is Label:
		texts.append((node as Label).text)
	for child in node.get_children():
		texts.append_array(collect_label_texts(child))
	return texts


# --- Ein-/Ausblenden ----------------------------------------------------------

## Blendet das HUD ein (Start einer Schlacht).
func play_enter() -> void:
	visible = true
	_root.modulate.a = 0.0
	if _led_tween == null or not _led_tween.is_valid():
		_start_led_pulse()
	var tween := create_tween()
	tween.set_ignore_time_scale(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_root, "modulate:a", 1.0, 0.28)


## Blendet das HUD sofort aus und setzt flüchtige Elemente zurück (Rückkehr ins Menü).
func hide_immediately() -> void:
	visible = false
	_root.modulate.a = 1.0
	_placed_until_ms = 0
	_backpack_close_at = 0
	_has_pointer_override = false
	_close_backpack(true)
	set_help_visible(false)
	set_pause_badge(false)
	set_phase_badge("")
	hide_boss_bar()
	hide_end_overlay()
	_toast.visible = false


## Prüft, ob ein Punkt (Viewport-Koordinaten) über einer bedienbaren HUD-Fläche liegt.
## Game nutzt das, damit Klicks auf das HUD nie einen Turm platzieren.
func is_pointer_over_ui(point: Vector2) -> bool:
	if _end_overlay.visible:
		return true
	for blocker in _blockers:
		if blocker == null or not blocker.visible:
			continue
		if blocker == _backpack_panel and not (_backpack_open or _backpack_closing):
			continue
		if blocker.get_global_rect().has_point(point):
			return true
	return false


## Liefert die Rechtecke der sichtbaren HUD-Flächen (für Layout-Tests).
func get_blocker_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for blocker in _blockers:
		if blocker == null or not blocker.visible:
			continue
		if blocker == _backpack_panel and not (_backpack_open or _backpack_closing):
			continue
		rects.append(blocker.get_global_rect())
	return rects


# --- Getter für Tests ---------------------------------------------------------

func get_sell_button() -> Button:
	return _sell_button


func get_skill_button() -> Button:
	return _skill_button


## Angezeigte Skill-Zeile der ausgewählten Einheit ("" im Leerzustand).
func get_tower_skill_text() -> String:
	if _tower_skill_label == null or not _tower_skill_label.visible:
		return ""
	return _tower_skill_label.text


func get_wave_button() -> Button:
	return _wave_button


func get_card(type: String) -> Button:
	return _cards.get(type, null)


func is_card_selected(type: String) -> bool:
	return type == _selected_build


func get_speed_button(speed: int) -> Button:
	return _speed_buttons.get(speed, null)


func get_autostart_button() -> Button:
	return _autostart_button


func get_icon_button(id: String) -> Button:
	return _icon_buttons.get(id, null)


func get_icon_color(id: String) -> Color:
	var icon: UIIcon = _icon_views.get(id, null)
	return icon.icon_color if icon != null else Color.WHITE


func get_icon_kind(id: String) -> String:
	var button: Button = _icon_buttons.get(id, null)
	if button == null:
		return ""
	for child in button.get_children():
		if child is CenterContainer:
			for inner in child.get_children():
				if inner is UIIcon:
					return (inner as UIIcon).kind
	return ""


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


func get_wave_name_text() -> String:
	return _wave_title.text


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
	var frame := _make_chrome(UIStyle.HUD2_CYAN, "screen", 6.0)
	frame.name = "ScreenFrame"
	_root.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_stats_dock()
	_build_right_rail()
	_build_backpack()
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
	_start_led_pulse()


func _start_led_pulse() -> void:
	if _backpack_led == null or _led_tween != null:
		return
	_led_tween = create_tween()
	_led_tween.set_ignore_time_scale(true)
	_led_tween.set_loops()
	_led_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_led_tween.tween_property(_backpack_led, "modulate:a", 0.40, 1.15)
	_led_tween.tween_property(_backpack_led, "modulate:a", 1.0, 1.15)


func _build_stats_dock() -> void:
	_stats_dock = PanelContainer.new()
	_stats_dock.name = "StatsDock"
	_stats_dock.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.command_dock_box(), 8, 7, 7, 7))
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
	_stats_dock.add_child(_make_chrome(UIStyle.HUD2_CYAN, "rail", 5.0))
	_blockers.append(_stats_dock)
	_stats_dock.resized.connect(func() -> void: _layout_top_badges.call_deferred())

	var row := HBoxContainer.new()
	row.name = "CommandRow"
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stats_dock.add_child(row)

	_credits_value = _add_stat_module(row, "Credits", "credits", UIStyle.CREDITS, UIStyle.CREDITS)
	_lives_value = _add_stat_module(row, "Leben", "lives", UIStyle.ROSE, UIStyle.LIVES)
	_wave_value = _add_stat_module(row, "Welle", "wave", UIStyle.WAVE, UIStyle.WAVE)
	_enemies_value = _add_stat_module(row, "Gegner", "enemy", UIStyle.TEXT_SOFT, UIStyle.TEXT)
	_towers_value = _add_stat_module(row, "Türme", "towers", UIStyle.MINT, UIStyle.MINT)
	_credits_value.text = "0"
	_lives_value.text = str(GameData.START_LIVES)
	_wave_value.text = "0 / %d" % GameData.total_waves()
	_enemies_value.text = "0"
	_towers_value.text = "0"

	var tools_divider := _make_v_divider(Color(UIStyle.DIVIDER.r, UIStyle.DIVIDER.g, UIStyle.DIVIDER.b, 0.14))
	tools_divider.custom_minimum_size = Vector2(1, 20)
	tools_divider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(tools_divider)
	var tools_margin := PanelContainer.new()
	tools_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tools_margin.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_tool_cluster_box(), 3, 2, 3, 2))
	row.add_child(tools_margin)
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 1)
	tools.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tools_margin.add_child(tools)

	# Kein Einstellungsrad im HUD: Einstellungen liegen im Pausenmenü (Esc/Pause-Knopf) und auf P.
	_sound_button = _add_icon_button(tools, "sound", "sound", "Ton an/aus (M)")
	_sound_button.pressed.connect(func() -> void: sound_pressed.emit())
	var reset_button := _add_icon_button(tools, "reset_view", "reset_view", "Ansicht zurücksetzen (0)")
	reset_button.pressed.connect(func() -> void: reset_view_pressed.emit())
	var pause_button := _add_icon_button(tools, "pause", "pause", "Pausenmenü (Einstellungen, Neustart, Beenden)")
	pause_button.pressed.connect(func() -> void: pause_pressed.emit())
	_help_button = _add_icon_button(tools, "help", "help", "Steuerung & Hilfe")
	_help_button.pressed.connect(toggle_help)


func _add_stat_module(row: HBoxContainer, caption: String, icon_kind: String, icon_color: Color, value_color: Color) -> Label:
	if row.get_child_count() > 0:
		var divider := _make_v_divider(Color(UIStyle.DIVIDER.r, UIStyle.DIVIDER.g, UIStyle.DIVIDER.b, 0.14))
		divider.custom_minimum_size = Vector2(1, 20)
		divider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(divider)
	var tile := PanelContainer.new()
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_kpi_tile_box(icon_color), 6, 3, 8, 3))
	row.add_child(tile)
	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(content)
	var icon_holder := CenterContainer.new()
	icon_holder.custom_minimum_size = Vector2(18, 18)
	icon_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_holder.add_child(UIIcon.new(icon_kind, icon_color, 16.0))
	content.add_child(icon_holder)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", -5)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(box)
	var cap := UIStyle.label(caption, 11, UIStyle.MUTED, 700, true, true, 1.0)
	box.add_child(cap)
	var value_label := UIStyle.label("0", 20, value_color, 700, true)
	value_label.add_theme_constant_override("line_spacing", -5)
	box.add_child(value_label)
	return value_label


func _add_icon_button(row: HBoxContainer, id: String, icon_kind: String, tooltip: String) -> Button:
	var button := Button.new()
	button.name = "Icon_" + id
	_store_tooltip(button, tooltip)
	button.custom_minimum_size = Vector2(28, 28)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	row.add_child(button)
	_icon_buttons[id] = button
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(center)
	var icon := UIIcon.new(icon_kind, UIStyle.HUD2_CYAN, 16.0)
	center.add_child(icon)
	_icon_views[id] = icon
	_apply_icon_button_style(button, id, false)
	UIStyle.attach_motion(button, 1.08, 0.94)
	return button


func _apply_icon_button_style(button: Button, id: String, active: bool) -> void:
	button.add_theme_stylebox_override("normal", UIStyle.holo_button_box("ghost", false, false, active))
	button.add_theme_stylebox_override("hover", UIStyle.holo_button_box("neutral", true, false, false))
	button.add_theme_stylebox_override("pressed", UIStyle.holo_button_box("neutral", false, false, true))
	button.add_theme_stylebox_override("disabled", UIStyle.holo_button_box("ghost", false, true, false))
	button.add_theme_stylebox_override("focus", UIStyle.focus_box(3.0))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var icon: UIIcon = _icon_views.get(id, null)
	if icon != null:
		if id == "sound":
			icon.set_colors(Color(0.561, 0.639, 0.722, 0.42) if _sound_muted else UIStyle.HUD2_CYAN)
		elif active:
			icon.set_colors(UIStyle.HOLO_BRIGHT)
		else:
			icon.set_colors(UIStyle.HUD2_CYAN)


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
	rail.add_theme_constant_override("separation", 8)
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(rail)
	_build_wave_dock(rail)
	_build_tower_dock(rail)


func _build_wave_dock(parent: VBoxContainer) -> void:
	_wave_dock = PanelContainer.new()
	_wave_dock.name = "WaveDock"
	_wave_dock.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.mission_dock_box(), 12, 10, 12, 11))
	_wave_dock.mouse_filter = Control.MOUSE_FILTER_STOP
	_wave_dock.custom_minimum_size = Vector2(WAVE_DOCK_WIDTH, 0)
	parent.add_child(_wave_dock)
	_wave_dock.add_child(_make_chrome(UIStyle.HUD2_CYAN, "column", 5.0))
	_blockers.append(_wave_dock)
	_wave_dock.resized.connect(func() -> void: _layout_top_badges.call_deferred())

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_dock.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var head_icon_holder := CenterContainer.new()
	head_icon_holder.custom_minimum_size = Vector2(18, 16)
	head_icon_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_icon_holder.add_child(UIIcon.new("wave", UIStyle.HUD2_CYAN, 14.0))
	head.add_child(head_icon_holder)
	var eyebrow := UIStyle.eyebrow("Wellensteuerung", UIStyle.HUD2_CYAN)
	eyebrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(eyebrow)
	var head_spacer := Control.new()
	head_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(head_spacer)
	_wave_state_chip = PanelContainer.new()
	_wave_state_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_state_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_wave_state_chip.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_inset_box(UIStyle.SUCCESS_BRIGHT, true), 7, 1, 7, 2))
	head.add_child(_wave_state_chip)
	_wave_state_label = UIStyle.label("Bereit", 11, UIStyle.SUCCESS_BRIGHT, 600, true)
	_wave_state_chip.add_child(_wave_state_label)

	var title_margin := MarginContainer.new()
	title_margin.add_theme_constant_override("margin_top", 5)
	title_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(title_margin)
	_wave_title = UIStyle.label("Wellenvorbereitung", 17, UIStyle.TEXT_BRIGHT, 700, true)
	_wave_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wave_title.custom_minimum_size = Vector2(0, 20)
	title_margin.add_child(_wave_title)

	var button_margin := MarginContainer.new()
	button_margin.add_theme_constant_override("margin_top", 6)
	button_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(button_margin)
	_wave_button = Button.new()
	_wave_button.name = "WaveButton"
	_wave_button.text = "Welle 1 starten"
	_wave_button.custom_minimum_size = Vector2(0, 36)
	_wave_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wave_button.focus_mode = Control.FOCUS_NONE
	_store_tooltip(_wave_button, "Welle starten (Leertaste)")
	UIStyle.apply_button(_wave_button,
		UIStyle.padded(UIStyle.holo_button_box("wave"), 12, 6, 12, 6),
		UIStyle.padded(UIStyle.holo_button_box("wave", true), 12, 6, 12, 6),
		UIStyle.padded(UIStyle.holo_button_box("wave", true), 12, 6, 12, 6),
		UIStyle.padded(UIStyle.holo_button_box("wave", false, true), 12, 6, 12, 6),
		Color("#ecfff8"), 15, 700, true, null, null, Color(0.80, 0.92, 0.88, 0.62), 3.0)
	UIStyle.attach_motion(_wave_button, 1.015, 0.98)
	_wave_button.pressed.connect(func() -> void: start_wave_pressed.emit())
	button_margin.add_child(_wave_button)

	var progress_margin := MarginContainer.new()
	progress_margin.add_theme_constant_override("margin_top", 7)
	progress_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(progress_margin)
	var progress_row := HBoxContainer.new()
	progress_row.add_theme_constant_override("separation", 7)
	progress_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress_margin.add_child(progress_row)
	_wave_bar = HudProgressBar.new()
	_wave_bar.custom_minimum_size = Vector2(0, 6)
	_wave_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wave_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_wave_bar.bg_color = UIStyle.HOLO_BAR_BG
	_wave_bar.corner_radius = 3.0
	_wave_bar.gradient_colors = [UIStyle.HUD2_CYAN, UIStyle.HUD2_MINT]
	progress_row.add_child(_wave_bar)
	_wave_percent_label = UIStyle.label("0 %", 11, UIStyle.HUD2_CYAN, 700, true)
	_wave_percent_label.custom_minimum_size = Vector2(34, 0)
	_wave_percent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_wave_percent_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	progress_row.add_child(_wave_percent_label)

	_wave_info = UIStyle.label("", 12, UIStyle.TEXT_SOFT)
	_wave_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wave_info.custom_minimum_size = Vector2(0, 30)
	_wave_info.add_theme_constant_override("line_spacing", 1)
	var info_margin := MarginContainer.new()
	info_margin.add_theme_constant_override("margin_top", 4)
	info_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_margin.add_child(_wave_info)
	col.add_child(info_margin)

	var divider_margin := MarginContainer.new()
	divider_margin.add_theme_constant_override("margin_top", 6)
	divider_margin.add_theme_constant_override("margin_bottom", 6)
	divider_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider_margin.add_child(_make_h_divider(Color(UIStyle.HUD2_CYAN.r, UIStyle.HUD2_CYAN.g, UIStyle.HUD2_CYAN.b, 0.16)))
	col.add_child(divider_margin)

	var tempo_panel := PanelContainer.new()
	tempo_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tempo_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_capsule_box(UIStyle.HUD2_LINE_SOFT), 8, 4, 5, 4))
	col.add_child(tempo_panel)
	var speed_row := HBoxContainer.new()
	speed_row.add_theme_constant_override("separation", 4)
	speed_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tempo_panel.add_child(speed_row)
	var tempo_icon := UIIcon.new("speed", UIStyle.HUD2_GOLD, 12.0)
	tempo_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	speed_row.add_child(tempo_icon)
	var tempo_label := UIStyle.label("Tempo", 11, UIStyle.MUTED, 700, true, true, 1.0)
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
		button.custom_minimum_size = Vector2(29, 26)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_mode = Control.FOCUS_NONE
		_store_tooltip(button, "Normale Geschwindigkeit" if speed == 1 else "%d-fache Geschwindigkeit" % speed)
		button.pressed.connect(func() -> void: speed_selected.emit(speed))
		speed_row.add_child(button)
		_speed_buttons[speed] = button
		UIStyle.attach_motion(button, 1.05, 0.95)

	var auto_margin := MarginContainer.new()
	auto_margin.add_theme_constant_override("margin_top", 6)
	auto_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(auto_margin)
	_autostart_button = Button.new()
	_autostart_button.name = "AutostartButton"
	_autostart_button.custom_minimum_size = Vector2(0, 26)
	_autostart_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_store_tooltip(_autostart_button, "Nächste Welle nach kurzer Pause automatisch starten (A)")
	_autostart_button.focus_mode = Control.FOCUS_NONE
	_autostart_button.pressed.connect(func() -> void: autostart_toggled.emit(not _autostart))
	auto_margin.add_child(_autostart_button)
	UIStyle.attach_motion(_autostart_button, 1.01, 0.98)
	var auto_content := MarginContainer.new()
	auto_content.set_anchors_preset(Control.PRESET_FULL_RECT)
	auto_content.add_theme_constant_override("margin_left", 8)
	auto_content.add_theme_constant_override("margin_right", 8)
	auto_content.add_theme_constant_override("margin_top", 3)
	auto_content.add_theme_constant_override("margin_bottom", 3)
	auto_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_autostart_button.add_child(auto_content)
	var auto_row := HBoxContainer.new()
	auto_row.add_theme_constant_override("separation", 6)
	auto_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	auto_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	auto_content.add_child(auto_row)
	_auto_box = PanelContainer.new()
	_auto_box.custom_minimum_size = Vector2(13, 13)
	_auto_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_auto_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	auto_row.add_child(_auto_box)
	_auto_check_icon = UIIcon.new("check", UIStyle.AUTO_CHECK_MARK, 10.0)
	_auto_box.add_child(_auto_check_icon)
	var auto_text := UIStyle.label("Autostart", 12, UIStyle.TEXT, 500, true)
	auto_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	auto_row.add_child(auto_text)
	_auto_state_label = UIStyle.label("Aus", 12, UIStyle.AUTO_STATE_OFF, 700, true)
	_auto_state_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_auto_state_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_auto_state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	auto_row.add_child(_auto_state_label)


func _style_speed_button(button: Button, active: bool) -> void:
	UIStyle.apply_button(button,
		UIStyle.holo_segment_box(active, false),
		UIStyle.holo_segment_box(active, true),
		UIStyle.holo_segment_box(active, true),
		UIStyle.holo_segment_box(active, false),
		Color.WHITE if active else UIStyle.SPEED_TEXT, 11, 700 if active else 500, true,
		Color.WHITE, Color.WHITE, null, 3.0)


func _style_autostart() -> void:
	var on := _autostart
	UIStyle.apply_button(_autostart_button,
		UIStyle.autostart_button_box(on, false),
		UIStyle.autostart_button_box(on, true),
		UIStyle.autostart_button_box(on, true),
		UIStyle.autostart_button_box(on, false),
		UIStyle.TEXT, 12, 400, true, null, null, null, 3.0)
	_auto_state_label.text = "Ein" if on else "Aus"
	_auto_state_label.add_theme_color_override("font_color", UIStyle.AUTO_STATE_ON if on else UIStyle.AUTO_STATE_OFF)
	_auto_box.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.flat_box(UIStyle.AUTO_CHECK_BG if on else UIStyle.AUTO_BOX_BG, 2.5, UIStyle.AUTO_CHECK_BG if on else UIStyle.AUTO_BOX_BORDER, 1.0), 1.5, 1.5, 1.5, 1.5))
	_auto_check_icon.visible = on


func _build_tower_dock(parent: VBoxContainer) -> void:
	_tower_dock = PanelContainer.new()
	_tower_dock.name = "TowerDock"
	_tower_dock.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.dossier_dock_box(), 12, 10, 12, 11))
	_tower_dock.mouse_filter = Control.MOUSE_FILTER_STOP
	_tower_dock.custom_minimum_size = Vector2(TOWER_DOCK_WIDTH, 0)
	parent.add_child(_tower_dock)
	_tower_dock.add_child(_make_chrome(UIStyle.HUD2_MINT, "column", 5.0))
	_blockers.append(_tower_dock)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tower_dock.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var squad_icon_holder := CenterContainer.new()
	squad_icon_holder.custom_minimum_size = Vector2(18, 16)
	squad_icon_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	squad_icon_holder.add_child(UIIcon.new("squad", UIStyle.HUD2_GOLD, 14.0))
	head.add_child(squad_icon_holder)
	head.add_child(UIStyle.eyebrow("Trupp", UIStyle.HUD2_MINT))
	var head_spacer := Control.new()
	head_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(head_spacer)
	_tower_hint = UIStyle.label("Turm anklicken", 11, Color(0.62, 0.74, 0.86, 0.78), 500, true)
	_tower_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_tower_hint)

	var body_margin := MarginContainer.new()
	body_margin.add_theme_constant_override("margin_top", 5)
	body_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(body_margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 0)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_margin.add_child(body)

	# Leerzustand
	_tower_idle_box = VBoxContainer.new()
	_tower_idle_box.add_theme_constant_override("separation", 5)
	_tower_idle_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_tower_idle_box)
	var idle_row := HBoxContainer.new()
	idle_row.add_theme_constant_override("separation", 8)
	idle_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tower_idle_box.add_child(idle_row)
	var idle_badge := PanelContainer.new()
	idle_badge.custom_minimum_size = Vector2(36, 36)
	idle_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	idle_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	idle_badge.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_inset_box(UIStyle.HOLO), 8, 8, 8, 8))
	idle_badge.add_child(UIIcon.new("towers", UIStyle.HOLO_SOFT, 18.0))
	idle_row.add_child(idle_badge)
	var idle_text_box := VBoxContainer.new()
	idle_text_box.add_theme_constant_override("separation", 0)
	idle_text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	idle_text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	idle_row.add_child(idle_text_box)
	idle_text_box.add_child(UIStyle.label("Kein Trupp gewählt", 13, UIStyle.TEXT, 700, true))
	var idle_text := UIStyle.label(TOWER_IDLE_TEXT, 12, UIStyle.TEXT_SOFT)
	idle_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	idle_text_box.add_child(idle_text)

	# Kompatibilitätsansicht für den alten Text-Aufruf
	_tower_legacy_box = VBoxContainer.new()
	_tower_legacy_box.visible = false
	_tower_legacy_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_tower_legacy_box)
	_tower_info = UIStyle.rich_label(TOWER_IDLE_TEXT, 12, UIStyle.TEXT_SOFT, 2)
	_tower_info.custom_minimum_size = Vector2(0, 20)
	UIStyle.rich_label_sizes(_tower_info, 12, 13)
	_tower_legacy_box.add_child(_tower_info)

	# Aktive Einheit
	_tower_active_box = VBoxContainer.new()
	_tower_active_box.visible = false
	_tower_active_box.add_theme_constant_override("separation", 6)
	_tower_active_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_tower_active_box)
	var active_top := HBoxContainer.new()
	active_top.add_theme_constant_override("separation", 8)
	active_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tower_active_box.add_child(active_top)
	_tower_portrait = UnitPortrait.new("clone_trooper", 52.0)
	active_top.add_child(_tower_portrait)
	var name_box := VBoxContainer.new()
	name_box.add_theme_constant_override("separation", 0)
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	active_top.add_child(name_box)
	_tower_name_label = UIStyle.label("", 14, UIStyle.TEXT_BRIGHT, 700, true)
	_tower_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_box.add_child(_tower_name_label)
	_tower_level_label = UIStyle.label("", 11, UIStyle.ACCENT, 700, true)
	name_box.add_child(_tower_level_label)
	_tower_spec_label = UIStyle.label("", 11, UIStyle.TEXT_SOFT)
	_tower_spec_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_box.add_child(_tower_spec_label)

	_tower_stat_grid = GridContainer.new()
	_tower_stat_grid.columns = 2
	_tower_stat_grid.add_theme_constant_override("h_separation", 4)
	_tower_stat_grid.add_theme_constant_override("v_separation", 4)
	_tower_stat_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tower_active_box.add_child(_tower_stat_grid)

	_tower_ability_label = UIStyle.label("", 11, UIStyle.TEXT_SOFT)
	_tower_ability_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tower_active_box.add_child(_tower_ability_label)
	_tower_skill_label = UIStyle.label("", 11, Color("#ffd86b"), 700, true)
	_tower_skill_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tower_skill_label.visible = false
	_tower_active_box.add_child(_tower_skill_label)

	# Aktionen: nur bei ausgewähltem Turm sichtbar (im Leerzustand bleibt das Panel kompakt).
	_tower_buttons_box = VBoxContainer.new()
	_tower_buttons_box.add_theme_constant_override("separation", 4)
	_tower_buttons_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var buttons_margin := MarginContainer.new()
	buttons_margin.add_theme_constant_override("margin_top", 6)
	buttons_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buttons_margin.add_child(_tower_buttons_box)
	body.add_child(buttons_margin)
	_skill_button = _make_action_button("SKILL TREE", "skill", 32, 12)
	_skill_button.focus_mode = Control.FOCUS_NONE
	_skill_button.pressed.connect(func() -> void: skill_tree_pressed.emit())
	UIStyle.attach_motion(_skill_button, 1.012, 0.98)
	_tower_buttons_box.add_child(_skill_button)
	_sell_button = _make_action_button("Verkaufen", "danger", 32, 12)
	_sell_button.focus_mode = Control.FOCUS_NONE
	_sell_button.pressed.connect(func() -> void: sell_pressed.emit())
	UIStyle.attach_motion(_sell_button, 1.012, 0.98)
	_tower_buttons_box.add_child(_sell_button)


func _build_backpack() -> void:
	_backpack_root = Control.new()
	_backpack_root.name = "BackpackRoot"
	_backpack_root.anchor_left = 0.0
	_backpack_root.anchor_right = 0.0
	_backpack_root.anchor_top = 1.0
	_backpack_root.anchor_bottom = 1.0
	_backpack_root.offset_left = DOCK_MARGIN
	_backpack_root.offset_right = DOCK_MARGIN + BACKPACK_PANEL_X + BACKPACK_PANEL_W
	_backpack_root.offset_top = -(DOCK_MARGIN + BACKPACK_ROOT_H)
	_backpack_root.offset_bottom = -DOCK_MARGIN
	_backpack_root.grow_horizontal = Control.GROW_DIRECTION_END
	_backpack_root.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_backpack_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_backpack_root)

	# Kompakter geschlossener Tab
	_backpack_tab = PanelContainer.new()
	_backpack_tab.name = "BackpackTab"
	_backpack_tab.anchor_left = 0.0
	_backpack_tab.anchor_top = 1.0
	_backpack_tab.anchor_right = 0.0
	_backpack_tab.anchor_bottom = 1.0
	_backpack_tab.offset_left = 0.0
	_backpack_tab.offset_top = -BACKPACK_TAB_H
	_backpack_tab.offset_right = BACKPACK_TAB_W
	_backpack_tab.offset_bottom = 0.0
	_backpack_tab.mouse_filter = Control.MOUSE_FILTER_STOP
	_backpack_tab.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_backpack_tab.add_theme_stylebox_override("panel", UIStyle.backpack_tab2_box(false, false))
	_backpack_root.add_child(_backpack_tab)
	_blockers.append(_backpack_tab)

	_backpack_tab_button = Button.new()
	_backpack_tab_button.name = "BackpackTabButton"
	_backpack_tab_button.flat = true
	_backpack_tab_button.focus_mode = Control.FOCUS_NONE
	_backpack_tab_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_backpack_tab_button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_backpack_tab_button.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	_backpack_tab_button.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	_backpack_tab_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	# Bewusst kein Tooltip auf dem Tab: Er würde beim Öffnen über dem Panel erscheinen.
	_backpack_tab_button.pressed.connect(_on_tab_pressed)
	_backpack_tab.add_child(_backpack_tab_button)
	var tab_content := VBoxContainer.new()
	tab_content.set_anchors_preset(Control.PRESET_FULL_RECT)
	tab_content.offset_left = 3.0
	tab_content.offset_right = -3.0
	tab_content.offset_top = 6.0
	tab_content.offset_bottom = -6.0
	tab_content.alignment = BoxContainer.ALIGNMENT_CENTER
	tab_content.add_theme_constant_override("separation", 0)
	tab_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backpack_tab_button.add_child(tab_content)
	var tab_icon_center := CenterContainer.new()
	tab_icon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab_content.add_child(tab_icon_center)
	var tab_icon := UIIcon.new("backpack", UIStyle.HUD2_CYAN, 26.0)
	tab_icon.accent_color = UIStyle.HUD2_GOLD
	tab_icon_center.add_child(tab_icon)
	var tab_title := UIStyle.label("RUCKSACK", 11, UIStyle.TEXT_BRIGHT, 700, true)
	tab_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tab_content.add_child(tab_title)
	var sep := CenterContainer.new()
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab_content.add_child(sep)
	var sep_line := ColorRect.new()
	sep_line.color = Color(UIStyle.HOLO.r, UIStyle.HOLO.g, UIStyle.HOLO.b, 0.28)
	sep_line.custom_minimum_size = Vector2(28, 1)
	sep_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sep.add_child(sep_line)
	var status_row := HBoxContainer.new()
	status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	status_row.add_theme_constant_override("separation", 4)
	status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab_content.add_child(status_row)
	_backpack_led = ColorRect.new()
	_backpack_led.color = UIStyle.AMBER
	_backpack_led.custom_minimum_size = Vector2(4, 4)
	_backpack_led.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_backpack_led.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_row.add_child(_backpack_led)
	var count_label := UIStyle.label("4 EINH.", 11, UIStyle.HOLO_SOFT, 500, true)
	status_row.add_child(count_label)
	_backpack_tab.mouse_entered.connect(func() -> void:
		if not _backpack_open:
			_open_backpack()
	)
	_backpack_tab.mouse_exited.connect(func() -> void:
		if not _backpack_open:
			_backpack_tab.add_theme_stylebox_override("normal", UIStyle.backpack_tab2_box(false, false))
	)

	# Ausfahrbares Einheiten-Panel
	_backpack_panel = PanelContainer.new()
	_backpack_panel.name = "BackpackPanel"
	_backpack_panel.position = Vector2(BACKPACK_PANEL_X, BACKPACK_PANEL_Y)
	_backpack_panel.custom_minimum_size = Vector2(BACKPACK_PANEL_W, BACKPACK_PANEL_H)
	_backpack_panel.size = Vector2(BACKPACK_PANEL_W, BACKPACK_PANEL_H)
	_backpack_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_backpack_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.backpack_drawer2_box(false), 14, 9, 14, 10))
	_backpack_panel.visible = false
	_backpack_root.add_child(_backpack_panel)
	_blockers.append(_backpack_panel)
	_backpack_panel.mouse_entered.connect(func() -> void: _backpack_close_at = 0)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backpack_panel.add_child(col)

	var head := HBoxContainer.new()
	head.name = "BackpackHead"
	head.add_theme_constant_override("separation", 5)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var head_icon := UIIcon.new("backpack", UIStyle.HOLO, 14.0)
	head_icon.accent_color = UIStyle.AMBER
	head.add_child(head_icon)
	_backpack_title = UIStyle.eyebrow("Einsatzrucksack", UIStyle.HOLO_SOFT)
	_backpack_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_backpack_title)
	var head_spacer := Control.new()
	head_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(head_spacer)
	# Status-Pille: zeigt den aktuellen Rucksack-Zustand mit Farbe und Text.
	_backpack_status_chip = PanelContainer.new()
	_backpack_status_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backpack_status_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_backpack_status_chip.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_inset_box(UIStyle.HOLO_SOFT, true), 7, 1, 7, 2))
	head.add_child(_backpack_status_chip)
	var chip_row := HBoxContainer.new()
	chip_row.add_theme_constant_override("separation", 4)
	chip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backpack_status_chip.add_child(chip_row)
	_backpack_status_dot = ColorRect.new()
	_backpack_status_dot.custom_minimum_size = Vector2(4, 4)
	_backpack_status_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_backpack_status_dot.color = UIStyle.HOLO_SOFT
	_backpack_status_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip_row.add_child(_backpack_status_dot)
	_backpack_status_label = UIStyle.label("BEREIT · 4 EINHEITEN", 11, UIStyle.MUTED, 600, true)
	_backpack_status_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip_row.add_child(_backpack_status_label)
	# Kopfknopf: „Abbrechen“ bei aktiver Auswahl, „Schließen“ bei angeheftetem Rucksack.
	_backpack_action_button = Button.new()
	_backpack_action_button.name = "BackpackAction"
	_backpack_action_button.text = "Abbrechen"
	_backpack_action_button.focus_mode = Control.FOCUS_NONE
	_backpack_action_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_backpack_action_button.custom_minimum_size = Vector2(84, 20)
	_backpack_action_button.visible = false
	_style_backpack_action_button()
	_backpack_action_button.pressed.connect(_on_backpack_action_pressed)
	head.add_child(_backpack_action_button)

	var card_row := HBoxContainer.new()
	card_row.name = "UnitCards"
	card_row.add_theme_constant_override("separation", 8)
	card_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(card_row)
	for type in GameData.tower_types():
		card_row.add_child(_make_unit_card(type))

	# Hinweiszeile: erklärt den nächsten Schritt passend zum Zustand.
	_backpack_hint_row = HBoxContainer.new()
	_backpack_hint_row.name = "BackpackHint"
	_backpack_hint_row.add_theme_constant_override("separation", 6)
	_backpack_hint_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backpack_hint_row.visible = false
	col.add_child(_backpack_hint_row)
	var hint_icon := UIIcon.new("info", UIStyle.HOLO, 11.0)
	hint_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_backpack_hint_row.add_child(hint_icon)
	_backpack_hint_label = UIStyle.label("", 11, UIStyle.HINT)
	_backpack_hint_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_backpack_hint_row.add_child(_backpack_hint_label)


func _style_backpack_action_button() -> void:
	UIStyle.apply_button(_backpack_action_button,
		UIStyle.padded(UIStyle.holo_button_box("ghost"), 8, 1, 8, 2),
		UIStyle.padded(UIStyle.holo_button_box("ghost", true), 8, 1, 8, 2),
		UIStyle.padded(UIStyle.holo_button_box("ghost", true), 8, 1, 8, 2),
		UIStyle.padded(UIStyle.holo_button_box("ghost", false, true), 8, 1, 8, 2),
		UIStyle.BTN_GHOST_TEXT, 11, 600, true, UIStyle.TEXT_BRIGHT, UIStyle.TEXT_BRIGHT, UIStyle.BTN_GHOST_TEXT, 3.0)
	UIStyle.attach_motion(_backpack_action_button, 1.04, 0.96)


func _make_unit_card(type: String) -> Button:
	var def: Dictionary = GameData.tower(type)
	var tint := GameData.tower_color(type)
	var card := Button.new()
	card.name = "Card_" + type
	card.custom_minimum_size = Vector2(BACKPACK_CARD_W, BACKPACK_CARD_H)
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.clip_contents = true
	UIStyle.apply_button(card, UIStyle.unit_card_box(tint), UIStyle.unit_card_box(tint, true), UIStyle.unit_card_box(tint, true), UIStyle.unit_card_box(tint, false, false, true), UIStyle.TEXT, 13, 400, false, null, null, null, 3.0)
	UIStyle.attach_motion(card, 1.025, 0.97)
	card.pressed.connect(func() -> void: build_type_selected.emit(type))
	_cards[type] = card

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 7)
	margin.add_theme_constant_override("margin_right", 7)
	margin.add_theme_constant_override("margin_top", 7)
	margin.add_theme_constant_override("margin_bottom", 6)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(col)

	# Kopf: Porträt + Name + Rollen-Zeile.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)
	var portrait := UnitPortrait.new(type, 40.0)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(portrait)
	var name_box := VBoxContainer.new()
	name_box.add_theme_constant_override("separation", -2)
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(name_box)
	var name_label := UIStyle.label(str(def["name"]), 13, Color(0.96, 0.98, 1.0), 700, true)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.add_theme_constant_override("line_spacing", -3)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = false
	name_box.add_child(name_label)
	var role_label := UIStyle.label(str(UNIT_ROLE_TEXT.get(type, "Einheit")), 11, Color(tint.r * 0.45 + 0.44, tint.g * 0.45 + 0.46, tint.b * 0.45 + 0.50, 0.95), 600, true, true, 0.15)
	role_label.clip_text = true
	name_box.add_child(role_label)

	# Kosten als Gold-Chip in voller Breite.
	var cost_chip := PanelContainer.new()
	cost_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cost_chip.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_capsule_box(Color(UIStyle.HUD2_GOLD.r, UIStyle.HUD2_GOLD.g, UIStyle.HUD2_GOLD.b, 0.30)), 6, 2, 6, 2))
	col.add_child(cost_chip)
	var cost_label := UIStyle.label("%d Credits" % int(def["cost"]), 14, UIStyle.HUD2_GOLD, 700, true)
	cost_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cost_chip.add_child(cost_label)

	# Beschreibung etwas größer als bisher (12 px), damit sie leichter zu lesen ist.
	var desc_label := UIStyle.label(str(def["desc"]), 12, Color(0.70, 0.80, 0.90))
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(desc_label)

	var foot := HBoxContainer.new()
	foot.name = "CardFoot"
	foot.add_theme_constant_override("separation", 4)
	foot.alignment = BoxContainer.ALIGNMENT_BEGIN
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(foot)
	var foot_line := ColorRect.new()
	foot_line.color = Color(tint.r, tint.g, tint.b, 0.22)
	foot_line.custom_minimum_size = Vector2(0, 1)
	foot_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(foot_line)
	var keycap := PanelContainer.new()
	keycap.custom_minimum_size = Vector2(19, 17)
	keycap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	keycap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	keycap.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.keycap_box(), 2, 0, 2, 0))
	var key_label := UIStyle.label("", 11, UIStyle.KEYCAP_TEXT, 600, true)
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	keycap.add_child(key_label)
	foot.add_child(keycap)
	var foot_spacer := Control.new()
	foot_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(foot_spacer)
	var check_icon := UIIcon.new("check", UIStyle.ACCENT, 10.0)
	check_icon.visible = false
	foot.add_child(check_icon)
	var status_label := UIStyle.label("Bereit", 11, UIStyle.MINT, 600, true)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(status_label)

	_keycaps[type] = {"keycode": 0, "label": key_label}
	_card_nodes[type] = {
		"tint": tint,
		"portrait": portrait,
		"cost_label": cost_label,
		"desc_label": desc_label,
		"status_label": status_label,
		"check_icon": check_icon,
	}
	return card


func _build_view_hint() -> void:
	_view_hint = PanelContainer.new()
	_view_hint.name = "ViewHint"
	_view_hint.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_capsule_box(Color(UIStyle.HUD2_CYAN.r, UIStyle.HUD2_CYAN.g, UIStyle.HUD2_CYAN.b, 0.22)), 10, 3, 11, 3))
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
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view_hint.add_child(row)
	row.add_child(UIIcon.new("reset_view", UIStyle.HUD2_CYAN, 11.0))
	for i in VIEW_HINT_BOLD.size():
		row.add_child(UIStyle.label(VIEW_HINT_BOLD[i], 11, UIStyle.HUD2_CYAN, 700, true))
		row.add_child(UIStyle.label(VIEW_HINT_TEXT[i], 11, Color(0.72, 0.82, 0.92), 400))


func _build_help() -> void:
	_help_panel = PanelContainer.new()
	_help_panel.name = "Help"
	_help_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.mission_dock_box(), 14, 10, 14, 11))
	_help_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_help_panel.anchor_left = 0.0
	_help_panel.anchor_top = 0.0
	_help_panel.anchor_right = 0.0
	_help_panel.anchor_bottom = 0.0
	_help_panel.offset_left = DOCK_MARGIN
	_help_panel.offset_top = 58.0
	_help_panel.offset_right = DOCK_MARGIN + HELP_WIDTH
	_help_panel.offset_bottom = 58.0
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
	head.add_theme_constant_override("separation", 6)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	head.add_child(UIIcon.new("help", UIStyle.AMBER, 13.0))
	var title := UIStyle.eyebrow("Steuerung & Hilfe", UIStyle.HOLO_SOFT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close_hint := UIStyle.label("Esc schließt", 11, UIStyle.HINT_DIM, 500, true)
	close_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(close_hint)
	var head_gap := Control.new()
	head_gap.custom_minimum_size = Vector2(0, 6)
	head_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head_gap)
	_help_label = UIStyle.rich_label(HELP_TEXT, 12, UIStyle.TEXT_SOFT, 3)
	_help_label.custom_minimum_size = Vector2(HELP_WIDTH - 28.0, 0)
	_help_label.add_theme_font_size_override("bold_font_size", 12)
	_help_label.add_theme_color_override("default_color", UIStyle.TEXT_SOFT)
	col.add_child(_help_label)


func _build_phase_badge() -> void:
	_phase_badge = PanelContainer.new()
	_phase_badge.name = "PhaseBadge"
	_phase_badge.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.phase_beacon_box(), 12, 4, 14, 5))
	_phase_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phase_badge.anchor_left = 0.5
	_phase_badge.anchor_right = 0.5
	_phase_badge.anchor_top = 0.0
	_phase_badge.anchor_bottom = 0.0
	_phase_badge.offset_left = 0.0
	_phase_badge.offset_right = 0.0
	_phase_badge.offset_top = 10.0
	_phase_badge.offset_bottom = 10.0
	_phase_badge.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_phase_badge.grow_vertical = Control.GROW_DIRECTION_END
	_phase_badge.visible = false
	_root.add_child(_phase_badge)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phase_badge.add_child(row)
	row.add_child(UIIcon.new("info", UIStyle.HUD2_CYAN, 12.0))
	_phase_badge_label = UIStyle.label("", 12, UIStyle.TEXT_BRIGHT, 600, true)
	_phase_badge_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_phase_badge_label)


func _build_pause_badge() -> void:
	_pause_badge = PanelContainer.new()
	_pause_badge.name = "PauseBadge"
	_pause_badge.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.pause_badge_box(), 10, 3, 12, 3))
	_pause_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_badge.anchor_left = 0.5
	_pause_badge.anchor_right = 0.5
	_pause_badge.anchor_top = 0.0
	_pause_badge.anchor_bottom = 0.0
	_pause_badge.offset_left = 0.0
	_pause_badge.offset_right = 0.0
	_pause_badge.offset_top = 40.0
	_pause_badge.offset_bottom = 40.0
	_pause_badge.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_pause_badge.grow_vertical = Control.GROW_DIRECTION_END
	_pause_badge.visible = false
	_root.add_child(_pause_badge)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_badge.add_child(row)
	row.add_child(UIIcon.new("pause", UIStyle.PAUSE_BADGE_TEXT, 10.0))
	_pause_label = UIStyle.label("PAUSIERT", 11, UIStyle.PAUSE_BADGE_TEXT, 700, true, false, 1.2)
	row.add_child(_pause_label)


func _build_boss_bar() -> void:
	_boss_bar = PanelContainer.new()
	_boss_bar.name = "BossBar"
	_boss_bar.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.boss_banner_box(), 16, 9, 16, 10))
	_boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar.anchor_left = 0.5
	_boss_bar.anchor_right = 0.5
	_boss_bar.anchor_top = 0.0
	_boss_bar.anchor_bottom = 0.0
	_boss_bar.offset_left = 0.0
	_boss_bar.offset_right = 0.0
	_boss_bar.offset_top = 84.0
	_boss_bar.offset_bottom = 84.0
	_boss_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_boss_bar.grow_vertical = Control.GROW_DIRECTION_END
	_boss_bar.custom_minimum_size = Vector2(560, 0)
	_boss_bar.visible = false
	_root.add_child(_boss_bar)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 7)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var boss_badge := PanelContainer.new()
	boss_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_badge.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_capsule_box(Color(1.0, 0.62, 0.44, 0.55)), 5, 3, 5, 3))
	boss_badge.add_child(UIIcon.new("boss", UIStyle.WARNING, 12.0))
	head.add_child(boss_badge)
	var boss_tag := UIStyle.label("BOSS-KAMPF", 11, UIStyle.WARNING, 700, true, false, 1.4)
	boss_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(boss_tag)
	var head_spacer := Control.new()
	head_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(head_spacer)
	_boss_percent = UIStyle.label("100 %", 14, Color(1.0, 0.86, 0.72), 700, true)
	head.add_child(_boss_percent)
	_boss_title = UIStyle.label("", 16, UIStyle.TEXT_BRIGHT, 700, true)
	_boss_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_boss_title)
	var track := Control.new()
	track.custom_minimum_size = Vector2(0, 10)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(track)
	_boss_ghost_bar = HudProgressBar.new()
	_boss_ghost_bar.bg_color = UIStyle.BOSS_BAR_BG
	_boss_ghost_bar.corner_radius = 3.0
	_boss_ghost_bar.gradient_colors = [Color(1.0, 0.86, 0.55, 0.85), Color(1.0, 0.72, 0.35, 0.85)]
	_boss_ghost_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	track.add_child(_boss_ghost_bar)
	_boss_progress = HudProgressBar.new()
	_boss_progress.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	_boss_progress.corner_radius = 3.0
	_boss_progress.gradient_colors = UIStyle.BOSS_BAR_COLORS.duplicate()
	_boss_progress.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	track.add_child(_boss_progress)
	_boss_flash = ColorRect.new()
	_boss_flash.color = Color(1.0, 0.86, 0.70, 0.0)
	_boss_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	track.add_child(_boss_flash)


func _build_toast() -> void:
	_toast = PanelContainer.new()
	_toast.name = "Toast"
	_toast.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.toast2_box(), 16, 7, 16, 7))
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.anchor_left = 0.5
	_toast.anchor_right = 0.5
	_toast.anchor_top = 0.0
	_toast.anchor_bottom = 0.0
	_toast.offset_left = 0.0
	_toast.offset_right = 0.0
	_toast.offset_top = 190.0
	_toast.offset_bottom = 190.0
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.grow_vertical = Control.GROW_DIRECTION_END
	_toast.visible = false
	_root.add_child(_toast)
	var toast_row := HBoxContainer.new()
	toast_row.add_theme_constant_override("separation", 7)
	toast_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.add_child(toast_row)
	toast_row.add_child(UIIcon.new("info", UIStyle.HUD2_CYAN, 12.0))
	_toast_label = UIStyle.label("", 13, UIStyle.TEXT_BRIGHT, 600, true)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_row.add_child(_toast_label)


func _build_end_overlay() -> void:
	_end_overlay = Control.new()
	_end_overlay.name = "EndOverlay"
	_end_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_end_overlay.visible = false
	_root.add_child(_end_overlay)

	var texture := GradientTexture2D.new()
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.58, 1.0])
	gradient.colors = PackedColorArray([Color(2.0 / 255.0, 6.0 / 255.0, 11.0 / 255.0, 0.50), Color(2.0 / 255.0, 5.0 / 255.0, 9.0 / 255.0, 0.74), Color(1.0 / 255.0, 4.0 / 255.0, 8.0 / 255.0, 0.90)])
	texture.gradient = gradient
	texture.width = 256
	texture.height = 256
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.48)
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
	_end_panel.name = "EndPanel"
	_end_panel.custom_minimum_size = Vector2(580, 0)
	_end_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_end_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.holo_sheet2_box(UIStyle.SUCCESS_BRIGHT), 30, 24, 30, 24))
	center.add_child(_end_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	_end_panel.add_child(col)

	_end_emblem = PanelContainer.new()
	_end_emblem.custom_minimum_size = Vector2(62, 62)
	_end_emblem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_end_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_emblem.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_capsule_box(Color(UIStyle.SUCCESS_BRIGHT.r, UIStyle.SUCCESS_BRIGHT.g, UIStyle.SUCCESS_BRIGHT.b, 0.62)), 15, 15, 15, 15))
	col.add_child(_end_emblem)
	_end_emblem_icon = UIIcon.new("star", UIStyle.SUCCESS_BRIGHT, 32.0)
	_end_emblem.add_child(_end_emblem_icon)

	_end_eyebrow = UIStyle.label("SCHLACHT GEWONNEN", 12, UIStyle.SUCCESS_BRIGHT, 700, true, false, 2.0)
	_end_eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var eyebrow_margin := MarginContainer.new()
	eyebrow_margin.add_theme_constant_override("margin_top", 14)
	eyebrow_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eyebrow_margin.add_child(_end_eyebrow)
	col.add_child(eyebrow_margin)

	_end_title = UIStyle.label("", 32, UIStyle.TEXT_BRIGHT, 700, true)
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
	text_margin.add_theme_constant_override("margin_left", 6)
	text_margin.add_theme_constant_override("margin_right", 6)
	text_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_margin.add_child(_end_text)
	col.add_child(text_margin)

	_end_stats_row = GridContainer.new()
	_end_stats_row.name = "EndStats"
	_end_stats_row.columns = 2
	_end_stats_row.add_theme_constant_override("h_separation", 6)
	_end_stats_row.add_theme_constant_override("v_separation", 6)
	_end_stats_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stats_margin := MarginContainer.new()
	stats_margin.add_theme_constant_override("margin_top", 10)
	stats_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_margin.add_child(_end_stats_row)
	col.add_child(stats_margin)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	col.add_child(actions)
	_end_primary_button = _make_action_button("Neue Schlacht", "wave", 46, 15)
	_end_primary_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_end_primary_button.pressed.connect(func() -> void: new_game_pressed.emit())
	UIStyle.attach_motion(_end_primary_button, 1.012, 0.98)
	actions.add_child(_end_primary_button)
	_end_menu_button = _make_action_button("Hauptmenü", "ghost", 46, 13)
	_end_menu_button.custom_minimum_size = Vector2(170, 46)
	_end_menu_button.pressed.connect(func() -> void: main_menu_pressed.emit())
	UIStyle.attach_motion(_end_menu_button, 1.012, 0.98)
	actions.add_child(_end_menu_button)


func _make_action_button(text: String, kind: String, min_height: int = 38, font_size: int = 13) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, min_height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	var top_pad := maxi(6, int((min_height - font_size - 8) * 0.5))
	var text_color := UIStyle.TEXT
	match kind:
		"wave":
			text_color = Color("#ecfff8")
		"upgrade":
			text_color = UIStyle.HOLO_BRIGHT
		"skill":
			text_color = Color("#fff2c4")
		"danger":
			text_color = Color("#ffe1e4")
		"ghost":
			text_color = UIStyle.BTN_GHOST_TEXT
	UIStyle.apply_button(button,
		UIStyle.padded(UIStyle.holo_button_box(kind), 10, top_pad, 10, top_pad),
		UIStyle.padded(UIStyle.holo_button_box(kind, true), 10, top_pad, 10, top_pad),
		UIStyle.padded(UIStyle.holo_button_box(kind, true), 10, top_pad, 10, top_pad),
		UIStyle.padded(UIStyle.holo_button_box(kind, false, true), 10, top_pad, 10, top_pad),
		text_color, font_size, 600, true, null, null, text_color, 3.0)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return button


func _set_tower_button_enabled(button: Button, enabled: bool) -> void:
	button.disabled = not enabled
	button.modulate = Color.WHITE if enabled else Color(1.0, 1.0, 1.0, 0.45)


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


# --- HUD-Redesign 25.12.2026: Dekor- und Rahmenhelfer --------------------------

func _make_chrome(accent: Color, mode: String = "rail", inset: float = 4.0) -> HudChrome:
	var chrome := HudChrome.new()
	chrome.name = "Chrome"
	chrome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chrome.configure(accent, mode, inset)
	return chrome
