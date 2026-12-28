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
signal new_game_pressed
signal main_menu_pressed
signal campaign_pressed
signal ability_pressed
signal skill_tree_pressed

const DOCK_MARGIN := 10.0
const WAVE_DOCK_WIDTH := 236.0
const TOWER_DOCK_WIDTH := 236.0
const HELP_WIDTH := 336.0
const TOWER_IDLE_TEXT := "Kein Turm ausgewählt. Baue einen Turm auf eine freie Schneefläche."
const VIEW_HINT_BOLD := ["Ziehen:", "Rechts ziehen:", "Rad:", "0:"]
const VIEW_HINT_TEXT := [" drehen · ", " verschieben · ", " zoomen · ", " zurücksetzen"]
const HELP_TEXT := "[color=#f5d142][b]EINSATZRUCKSACK[/b][/color]\n[b]Türme bauen:[/b] Maus auf den Rucksack unten links (Hover öffnet, Klick heftet ihn an). Einheit anklicken, dann freie Schneefläche anklicken. [b]Esc[/b], Rechtsklick oder „Abbrechen“ bricht ab.\n[b]Turm:[/b] Anklicken für Skill Tree, Fähigkeit, Verkaufen und Synergien rechts. Jede Einheit entwickelt sich nur über ihren eigenen Skill Tree.\n\n[color=#f5d142][b]WELLEN & ANSICHT[/b][/color]\nWelle rechts oben oder [b]Leertaste[/b]. [b]Ziehen[/b] dreht die Kamera, [b]Rechts ziehen[/b] verschiebt, [b]Mausrad[/b] zoomt; Doppelklick/[b]0[/b] setzt zurück, [b]Q[/b]/[b]E[/b] drehen, [b]R[/b]/[b]F[/b] kippen.\n\n[color=#f5d142][b]TASTEN & PAUSE[/b][/color]\n[b]1[/b]–[b]4[/b] Einheiten, [b]X[/b] Fähigkeit, [b]T[/b] Skill Tree des gewählten Trupps, [b]M[/b] Ton, [b]+[/b]/[b]−[/b] Tempo, [b]A[/b] Autostart, [b]Esc[/b] hebt Auswahl oder Hilfe auf und öffnet sonst das Pausenmenü (Weiter, Einstellungen, Neustart, Beenden); [b]P[/b] öffnet direkt die Einstellungen."
const TOAST_DURATION := 1.7
const BOSS_PHASE_TEXT := {
	1: "Phase 1 · Vormarsch",
	2: "Phase 2 · Verteidigungssystem",
	3: "Phase 3 · Kritischer Zustand",
	4: "Phase 4 · Zerstörung",
}
const BOSS_THRESHOLDS: Array[float] = [0.66, 0.33]

# Rucksack-Geometrie (logisches Raster 1280×720).
const BACKPACK_TAB_W := 54.0
const BACKPACK_TAB_H := 64.0
const BACKPACK_PANEL_W := 516.0
const BACKPACK_PANEL_H := 186.0
const BACKPACK_PANEL_X := 62.0
const BACKPACK_PANEL_Y := 6.0
const BACKPACK_ROOT_H := 192.0
const BACKPACK_CARD_W := 118.0
const BACKPACK_CARD_H := 122.0
const BACKPACK_CLOSE_DELAY_MS := 190
const BACKPACK_PLACED_HOLD_MS := 420
const BACKPACK_OPEN_TIME := 0.16

var _root: Control

# Kommandozeile
var _stats_dock: PanelContainer
var _credits_value: Label
var _lives_value: Label
var _wave_value: Label
var _enemies_value: Label
var _towers_value: Label
var _fps_divider: Control
var _fps_tile: Control
var _fps_value: Label
var _show_fps := false
var _fps_accum := 0.0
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
var _skill_button: Button
var _sell_button: Button
var _ability_button: Button
var _ability_text := ""
var _tower_synergy_label: RichTextLabel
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
var _boss_phase_label: Label
var _boss_phase := 1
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
var _toast_queue: Array[String] = []
var _save_indicator: PanelContainer
var _save_indicator_label: Label
var _save_indicator_icon: UIIcon
var _save_indicator_tween: Tween = null
var _save_indicator_visible: bool = false

# End-Overlay
var _level_name: String = "Echo Base"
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
var _end_campaign_button: Button
var _end_tween: Tween = null

# --- Phase 2: Einsatzlage, Vorbereitungsfenster, Ereignisbanner, Ziel-Liste im Ende ---
var _situation_panel: PanelContainer
var _situation_primary_label: Label
var _situation_objectives_count: Label
var _situation_objectives_box: VBoxContainer
var _situation_routes_box: VBoxContainer
var _situation_event_label: Label
var _situation_obj_rows: Dictionary = {}
var _situation_route_rows: Dictionary = {}
var _situation_active: bool = true
var _situation_expanded := false
var _situation_body: VBoxContainer
var _situation_toggle_button: Button

var _wave_routes_label: RichTextLabel
var _wave_routes_text: String = ""

var _prep_panel: PanelContainer
var _prep_title: Label
var _prep_countdown: Label
var _prep_summary: RichTextLabel
var _prep_next_title: Label
var _prep_next_detail: Label
var _prep_routes: RichTextLabel
var _prep_specials: Label
var _prep_start_button: Button
var _prep_hint: Label
var _prep_summary_text: String = ""
var _prep_next_text: String = ""
var _prep_routes_text: String = ""
var _prep_specials_text: String = ""
var _prep_countdown_text: String = ""
var _prep_autostart: bool = false

var _event_banner: PanelContainer
var _event_banner_icon: UIIcon
var _event_banner_title: Label
var _event_banner_desc: Label
var _event_banner_status: Label
var _event_banner_accent: Color = UIStyle.HOLO
var _event_banner_visible_state: bool = false

var _end_objectives_grid: GridContainer
var _end_objectives_margin: MarginContainer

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


func _process(delta: float) -> void:
	if _root == null or not visible:
		return
	if _show_fps:
		_fps_accum += delta
		if _fps_accum >= 0.25:
			_fps_accum = 0.0
			_update_fps_label()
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
	_wave_state_chip.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.tag_box(color, true), 6, 1, 6, 2))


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
func _toast_base_y() -> float:
	# Während des Vorbereitungsfensters direkt unter das Panel rücken, damit nichts überlappt.
	if _prep_panel != null and _prep_panel.visible:
		var panel_h := maxf(_prep_panel.size.y, _prep_panel.get_combined_minimum_size().y)
		return clampf(_prep_panel.offset_top + panel_h + 12.0, 136.0, 640.0)
	return 136.0


func toast(text: String) -> void:
	if _toast == null:
		return
	var base_y := _toast_base_y()
	_toast_label.text = text
	_toast.visible = true
	_toast.modulate.a = 0.0
	_toast.offset_top = base_y
	_toast.offset_bottom = base_y
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.set_ignore_time_scale(true)
	_toast_tween.set_parallel(true)
	_toast_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.18)
	_toast_tween.tween_property(_toast, "offset_top", base_y + 10.0, 0.20)
	_toast_tween.tween_property(_toast, "offset_bottom", base_y + 10.0, 0.20)
	_toast_tween.set_parallel(false)
	_toast_tween.tween_interval(TOAST_DURATION)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.25)
	_toast_tween.tween_callback(_on_toast_finished)


func _on_toast_finished() -> void:
	_toast.visible = false
	if not _toast_queue.is_empty():
		var next_text: String = _toast_queue.pop_front()
		toast(next_text)


## Reiht einen Hinweis ein: erscheint sofort, wenn kein Toast läuft, sonst danach.
func toast_queued(text: String) -> void:
	if text.is_empty() or _toast == null:
		return
	if _toast.visible or not _toast_queue.is_empty():
		_toast_queue.append(text)
	else:
		toast(text)


func clear_toast_queue() -> void:
	_toast_queue.clear()


func get_toast_queue_size() -> int:
	return _toast_queue.size()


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
	_backpack_tab.add_theme_stylebox_override("normal", UIStyle.backpack_tab_box(true, false))
	_backpack_tab.add_theme_stylebox_override("hover", UIStyle.backpack_tab_box(true, true))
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
	_backpack_tab.add_theme_stylebox_override("normal", UIStyle.backpack_tab_box(false, false))
	_backpack_tab.add_theme_stylebox_override("hover", UIStyle.backpack_tab_box(false, true))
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
	_backpack_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.backpack_drawer_box(active), 10, 8, 10, 8))
	var tab_hovered := _backpack_tab != null and _backpack_tab.get_global_rect().has_point(_pointer_position())
	_backpack_tab.add_theme_stylebox_override("normal", UIStyle.backpack_tab_box(_backpack_open, tab_hovered))
	_backpack_tab.add_theme_stylebox_override("hover", UIStyle.backpack_tab_box(_backpack_open, true))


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
	_backpack_status_chip.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.tag_box(accent, true), 6, 1, 6, 2))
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
		control.tooltip_text = str(control.get_meta("_eb_tooltip")) if _show_tooltips else ""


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
	if _ability_button != null:
		_ability_button.visible = false
		_ability_text = ""
	if _tower_synergy_label != null:
		_tower_synergy_label.text = ""
		_tower_synergy_label.visible = false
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
	if _ability_button != null:
		_ability_button.visible = false
		_ability_text = ""
	if _tower_synergy_label != null:
		_tower_synergy_label.text = ""
		_tower_synergy_label.visible = false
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
	if _tower_synergy_label != null:
		var synergy_html := str(info.get("synergy_html", ""))
		_tower_synergy_label.text = synergy_html
		_tower_synergy_label.visible = not synergy_html.is_empty()
	if _ability_button != null:
		var has_ability := bool(info.get("has_ability", false))
		_ability_button.visible = has_ability
		_ability_text = ""
		if has_ability:
			set_ability_state(str(info.get("ability_name", "")), float(info.get("ability_cooldown_left", 0.0)), float(info.get("ability_cooldown_total", 0.0)), str(info.get("ability_state", "")))
	_sell_button.text = sell_text
	_set_tower_button_enabled(_sell_button, sell_enabled)


## Aktualisiert die Fähigkeitsschaltfläche: Name, Abklingzeit und Verfügbarkeit.
## reason: "" = bereit, "cooldown", "no_target", "active", "no_ability".
func set_ability_state(ability_name: String, cooldown_left: float, cooldown_total: float, reason: String) -> void:
	if _ability_button == null or not _ability_button.visible:
		return
	var state := "Bereit"
	match reason:
		"cooldown":
			state = "%.1f s" % maxf(cooldown_left, 0.0)
		"no_target":
			state = "Kein Ziel"
		"active":
			state = "Aktiv"
		"no_ability":
			state = "–"
	var text := "Fähigkeit: %s [X] · %s" % [ability_name, state]
	if text != _ability_text:
		_ability_text = text
		_ability_button.text = text
	_set_tower_button_enabled(_ability_button, reason == "" and cooldown_total >= 0.0)


## Kurze rote Rückmeldung, wenn eine Fähigkeit nicht einsatzbereit ist.
func flash_ability_denied() -> void:
	if _ability_button == null or not _ability_button.visible:
		return
	_ability_button.modulate = Color(1.0, 0.55, 0.5, 0.95)
	if is_inside_tree():
		var tw := create_tween()
		tw.set_ignore_time_scale(true)
		var target := Color.WHITE if not _ability_button.disabled else Color(1.0, 1.0, 1.0, 0.45)
		tw.tween_property(_ability_button, "modulate", target, 0.35)


func get_ability_button() -> Button:
	return _ability_button


func get_ability_button_text() -> String:
	return _ability_text


func get_ability_button_visible() -> bool:
	return _ability_button != null and _ability_button.visible


func get_tower_synergy_text() -> String:
	return _tower_synergy_label.text if _tower_synergy_label != null else ""


func is_tower_synergy_visible() -> bool:
	return _tower_synergy_label != null and _tower_synergy_label.visible


## Öffnet den Skill Tree des ausgewählten Trupps (einziger Zugang zur Einheitenentwicklung).
func get_skill_button() -> Button:
	return _skill_button


func get_tower_skill_text() -> String:
	if _tower_skill_label == null or not _tower_skill_label.visible:
		return ""
	return _tower_skill_label.text


func get_tower_spec_text() -> String:
	if _tower_spec_label == null or not _tower_spec_label.visible:
		return ""
	return _tower_spec_label.text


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
		cell.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_inset_box(), 4, 1, 4, 1))
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 3)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(line)
		var key_label := UIStyle.label(str(row[0]), 10, UIStyle.MUTED, 600)
		key_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(key_label)
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(spacer)
		var value_label := UIStyle.label(str(row[1]), 11, UIStyle.TEXT_BRIGHT, 700)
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
	var gap := right - left
	if gap > 120.0:
		center = (left + right) * 0.5
	# Lange Texte (Autostart/Countdown) notfalls verkleinern, damit das Badge in die Lücke passt.
	if gap > 120.0 and _phase_badge_label != null:
		var font_size := 12
		_phase_badge_label.add_theme_font_size_override("font_size", font_size)
		var font := _phase_badge_label.get_theme_font("font")
		while font_size > 9 and font.get_string_size(_phase_badge_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 46.0 > gap:
			font_size -= 1
			_phase_badge_label.add_theme_font_size_override("font_size", font_size)
	var delta := center - root_center
	_place_top_badge(_phase_badge, delta)
	_place_top_badge(_pause_badge, delta)
	if _event_banner != null:
		var banner_top := 64.0
		if _boss_bar != null and _boss_bar.visible:
			banner_top += maxf(_boss_bar.size.y, _boss_bar.get_combined_minimum_size().y) + 8.0
		_event_banner.offset_top = banner_top
		_event_banner.offset_bottom = banner_top


func _place_top_badge(badge: Control, delta: float) -> void:
	if badge == null:
		return
	badge.offset_left = delta
	badge.offset_right = delta


func set_help_visible(show_help: bool) -> void:
	_help_panel.visible = show_help and _show_hints
	_apply_icon_button_style(_help_button, "help", _help_panel.visible)
	if _situation_panel != null:
		_situation_panel.visible = _situation_active and not _help_panel.visible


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


## Einstellung „FPS-Anzeige“: blendet ein kompaktes Bildraten-Modul in der Statusleiste ein.
func set_show_fps(enabled: bool) -> void:
	_show_fps = enabled
	if _fps_divider != null:
		_fps_divider.visible = enabled
	if _fps_tile != null:
		_fps_tile.visible = enabled
	if enabled:
		_update_fps_label()


func is_show_fps_enabled() -> bool:
	return _show_fps


func get_fps_text() -> String:
	return _fps_value.text if _fps_value != null else ""


func _update_fps_label() -> void:
	if _fps_value != null:
		_fps_value.text = str(int(roundf(Engine.get_frames_per_second())))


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
	_boss_phase = 0
	set_boss_phase(1)
	_boss_title.text = title_text
	var clamped := clampf(ratio, 0.0, 1.0)
	_boss_progress.progress = clamped
	_boss_ghost_bar.progress = clamped
	_boss_percent.text = "%d %%" % int(round(clamped * 100.0))
	_boss_bar.visible = true
	_layout_top_badges.call_deferred()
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


## Aktualisiert die Phasenanzeige der Boss-Leiste; ein Wechsel pulsiert kurz sichtbar.
func set_boss_phase(phase: int) -> void:
	if _boss_phase_label == null:
		return
	var next := clampi(phase, 1, 4)
	var changed := next != _boss_phase
	_boss_phase = next
	_boss_phase_label.text = str(BOSS_PHASE_TEXT.get(next, ""))
	_boss_phase_label.add_theme_color_override("font_color", UIStyle.DANGER_BRIGHT if next >= 3 else UIStyle.WARNING)
	if changed and is_inside_tree():
		_boss_phase_label.modulate = Color(1.6, 1.4, 1.0, 1.0)
		var tw := create_tween()
		tw.set_ignore_time_scale(true)
		tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(_boss_phase_label, "modulate", Color.WHITE, 0.55)
		if _boss_flash != null:
			_boss_flash.color = Color(0.55, 0.85, 1.0, 0.45) if next == 2 else Color(1.0, 0.55, 0.35, 0.45)
			if _boss_flash_tween != null and _boss_flash_tween.is_valid():
				_boss_flash_tween.kill()
			_boss_flash_tween = create_tween()
			_boss_flash_tween.set_ignore_time_scale(true)
			_boss_flash_tween.tween_property(_boss_flash, "color:a", 0.0, 0.6)


func get_boss_phase() -> int:
	return _boss_phase


func get_boss_phase_text() -> String:
	return _boss_phase_label.text if _boss_phase_label != null else ""


func get_boss_threshold_ratios() -> Array[float]:
	return BOSS_THRESHOLDS.duplicate()


## Anzeigename des aktiven Levels für End-Overlay-Texte (z. B. "Echo Base").
func set_level_name(level_name: String) -> void:
	_level_name = level_name if not level_name.is_empty() else "Echo Base"


func show_end_overlay(victory: bool, wave: int, lives: int, stats: Dictionary = {}) -> void:
	var total := int(stats.get("total_waves", GameData.total_waves()))
	var accent := UIStyle.SUCCESS_BRIGHT if victory else UIStyle.DANGER_BRIGHT
	_end_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.holo_sheet_box(accent, 18.0), 22, 16, 22, 16))
	_end_emblem.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_inset_box(accent, true), 9, 9, 9, 9))
	_end_emblem_icon.set_icon("star" if victory else "close", accent)
	_end_eyebrow.text = "SCHLACHT GEWONNEN" if victory else "SCHLACHT VERLOREN"
	_end_eyebrow.add_theme_color_override("font_color", accent)
	var items: Array = []
	if victory:
		_end_title.text = "%s hält!" % _level_name
		_end_title.add_theme_color_override("font_color", UIStyle.TEXT_BRIGHT)
		_end_text.text = "Der AT-AT liegt im Schnee. Die Schlacht von Hoth ist gewonnen – %d von %d Wellen abgewehrt, %d Leben übrig." % [total, total, lives]
		items.append({"text": "Wellen %d / %d" % [total, total], "color": accent, "icon": "wave"})
		items.append({"text": "Leben übrig %d" % lives, "color": UIStyle.SUCCESS_BRIGHT, "icon": "lives"})
	else:
		_end_title.text = "%s gefallen" % _level_name
		_end_title.add_theme_color_override("font_color", UIStyle.DANGER_TEXT)
		_end_text.text = "Die imperiale Armee hat den Eingang gestürmt. Du hast Welle %d von %d erreicht." % [maxi(1, wave), total]
		items.append({"text": "Erreichte Welle %d / %d" % [maxi(1, wave), total], "color": accent, "icon": "wave"})
	if stats.has("credits_earned"):
		items.append({"text": "Erhaltene Credits +%d" % int(stats["credits_earned"]), "color": UIStyle.CREDITS, "icon": "credits"})
	if stats.has("kills") and int(stats["kills"]) > 0:
		items.append({"text": "Abschüsse %d" % int(stats["kills"]), "color": UIStyle.HOLO, "icon": "enemy"})
	elif stats.has("towers") and int(stats["towers"]) > 0:
		items.append({"text": "Türme im Einsatz %d" % int(stats["towers"]), "color": UIStyle.MINT, "icon": "towers"})
	# Phase 2: Ziele, Wertung und Medaillen nur ergänzen, wenn Game sie liefert.
	if stats.has("objectives_done") and stats.has("objectives_total"):
		items.append({"text": "Ziele %d / %d" % [int(stats["objectives_done"]), int(stats["objectives_total"])], "color": UIStyle.HOLO, "icon": "info"})
	if stats.has("rating"):
		items.append({"text": "Wertung %s" % str(stats["rating"]), "color": UIStyle.WARNING, "icon": "star"})
	if stats.has("medals"):
		items.append({"text": "Medaillen %d" % int(stats["medals"]), "color": UIStyle.CREDITS, "icon": "star"})
	if stats.has("medal_tier") and not str(stats["medal_tier"]).is_empty():
		var tier := str(stats["medal_tier"])
		var tier_color := Color(0.80, 0.56, 0.32)
		if tier == "gold":
			tier_color = Color(1.0, 0.84, 0.36)
		elif tier == "silver":
			tier_color = Color(0.80, 0.87, 0.94)
		items.append({"text": "Medaillenstufe %s" % CampaignProgress.medal_display_name(tier), "color": tier_color, "icon": "star"})
	if bool(stats.get("new_record", false)):
		items.append({"text": "Neuer Rekord gespeichert", "color": UIStyle.SUCCESS_BRIGHT, "icon": "save"})
	_set_end_chips(items)
	_set_end_objectives(stats.get("objective_lines", []) if stats.get("objective_lines") is Array else [])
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
		chip.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.end_stat_box(color), 7, 4, 8, 4))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(row)
		if data.has("icon"):
			var icon := UIIcon.new(str(data["icon"]), color, 12.0)
			icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(icon)
		var text_label := UIStyle.label(str(data.get("text", "")), 11, UIStyle.TEXT, 600)
		text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(text_label)
		_end_stats_row.add_child(chip)


func _set_end_objectives(lines: Array) -> void:
	if _end_objectives_grid == null:
		return
	for child in _end_objectives_grid.get_children():
		_end_objectives_grid.remove_child(child)
		child.free()
	for raw_line in lines:
		var line_text := str(raw_line)
		var color := UIStyle.TEXT_SOFT
		if line_text.begins_with("✓"):
			color = UIStyle.SUCCESS_BRIGHT
		elif line_text.begins_with("✗"):
			color = UIStyle.MUTED
		else:
			color = UIStyle.TEXT
		var row_label := UIStyle.label(line_text, 11, color, 600)
		row_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_end_objectives_grid.add_child(row_label)
	_end_objectives_margin.visible = not lines.is_empty()


func get_end_objective_lines() -> Array[String]:
	var texts: Array[String] = []
	if _end_objectives_grid == null:
		return texts
	for text in collect_label_texts(_end_objectives_grid):
		texts.append(text)
	return texts


func hide_end_overlay() -> void:
	if _end_tween != null and _end_tween.is_valid():
		_end_tween.kill()
	if _end_objectives_grid != null:
		for child in _end_objectives_grid.get_children():
			_end_objectives_grid.remove_child(child)
			child.free()
	if _end_objectives_margin != null:
		_end_objectives_margin.visible = false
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
	_situation_active = true
	if _situation_panel != null:
		_situation_panel.visible = not (_help_panel != null and _help_panel.visible)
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
	_situation_active = false
	if _situation_panel != null:
		_situation_panel.visible = false
	if _prep_panel != null:
		_prep_panel.visible = false
	if _event_banner != null:
		_event_banner.visible = false
	_event_banner_visible_state = false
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
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast.modulate.a = 1.0
	_toast_queue.clear()
	_toast.visible = false
	if _save_indicator_tween != null and _save_indicator_tween.is_valid():
		_save_indicator_tween.kill()
	if _save_indicator != null:
		_save_indicator.modulate.a = 1.0
		_save_indicator.visible = false
	_save_indicator_visible = false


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


func get_end_campaign_button() -> Button:
	return _end_campaign_button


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
	_build_situation_panel()
	_build_backpack()
	_build_view_hint()
	_build_help()
	_build_prep_window()
	_build_event_banner()
	_build_phase_badge()
	_build_pause_badge()
	_build_boss_bar()
	_build_toast()
	_build_save_indicator()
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
	_stats_dock.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_panel_box(UIStyle.WAVE, 9.0, 5), 7, 4, 7, 4))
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
	_add_fps_module(row)

	var tools_divider := _make_v_divider(UIStyle.DIVIDER)
	tools_divider.custom_minimum_size = Vector2(1, 22)
	tools_divider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(tools_divider)
	var tools_margin := MarginContainer.new()
	tools_margin.add_theme_constant_override("margin_left", 1)
	tools_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(tools_margin)
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 2)
	tools.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tools_margin.add_child(tools)

	# Kein Einstellungsrad im HUD: Einstellungen liegen im Pausenmenü (Esc/Pause-Knopf); P öffnet sie direkt.
	_sound_button = _add_icon_button(tools, "sound", "sound", "Ton an/aus (M)")
	_sound_button.pressed.connect(func() -> void: sound_pressed.emit())
	var reset_button := _add_icon_button(tools, "reset_view", "reset_view", "Ansicht zurücksetzen (0)")
	reset_button.pressed.connect(func() -> void: reset_view_pressed.emit())
	var pause_button := _add_icon_button(tools, "pause", "pause", "Pausenmenü (Einstellungen, Neustart, Beenden)")
	pause_button.pressed.connect(func() -> void: pause_pressed.emit())
	_help_button = _add_icon_button(tools, "help", "help", "Steuerung & Hilfe")
	_help_button.pressed.connect(toggle_help)


## Kompaktes, standardmäßig verstecktes FPS-Modul in der Statusleiste (Einstellung „FPS-Anzeige“).
func _add_fps_module(row: HBoxContainer) -> void:
	var start_index := row.get_child_count()
	_fps_value = _add_stat_module(row, "FPS", "speed", UIStyle.ICE, UIStyle.ICE)
	_fps_value.text = "--"
	_fps_divider = row.get_child(start_index) as Control
	_fps_tile = row.get_child(start_index + 1) as Control
	if _fps_divider != null:
		_fps_divider.visible = _show_fps
	if _fps_tile != null:
		_fps_tile.visible = _show_fps


func _add_stat_module(row: HBoxContainer, caption: String, icon_kind: String, icon_color: Color, value_color: Color) -> Label:
	if row.get_child_count() > 0:
		var divider := _make_v_divider(UIStyle.DIVIDER)
		divider.custom_minimum_size = Vector2(1, 20)
		divider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(divider)
	var tile := PanelContainer.new()
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_inset_box(icon_color), 4, 1, 6, 1))
	row.add_child(tile)
	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation", 4)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(content)
	var stat_icon := UIIcon.new(icon_kind, icon_color, 14.0)
	stat_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	content.add_child(stat_icon)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", -4)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(box)
	var cap := UIStyle.label(caption, 9, UIStyle.MUTED, 700, false, true, 0.5)
	box.add_child(cap)
	var value_label := UIStyle.label("0", 16, value_color, 700, true)
	value_label.add_theme_constant_override("line_spacing", -3)
	box.add_child(value_label)
	return value_label


func _add_icon_button(row: HBoxContainer, id: String, icon_kind: String, tooltip: String) -> Button:
	var button := Button.new()
	button.name = "Icon_" + id
	_store_tooltip(button, tooltip)
	button.custom_minimum_size = Vector2(25, 25)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	row.add_child(button)
	_icon_buttons[id] = button
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(center)
	var icon := UIIcon.new(icon_kind, UIStyle.ICON_TEXT, 14.0)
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
			icon.set_colors(Color(0.561, 0.639, 0.722, 0.42) if _sound_muted else UIStyle.ICON_TEXT)
		elif active:
			icon.set_colors(UIStyle.HOLO_BRIGHT)
		else:
			icon.set_colors(UIStyle.ICON_TEXT)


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
	rail.add_theme_constant_override("separation", 6)
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(rail)
	_build_wave_dock(rail)
	_build_tower_dock(rail)


func _build_wave_dock(parent: VBoxContainer) -> void:
	_wave_dock = PanelContainer.new()
	_wave_dock.name = "WaveDock"
	_wave_dock.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_panel_box(UIStyle.WAVE, 9.0, 5), 10, 7, 10, 8))
	_wave_dock.mouse_filter = Control.MOUSE_FILTER_STOP
	_wave_dock.custom_minimum_size = Vector2(WAVE_DOCK_WIDTH, 0)
	parent.add_child(_wave_dock)
	_blockers.append(_wave_dock)
	_wave_dock.resized.connect(func() -> void: _layout_top_badges.call_deferred())

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_dock.add_child(col)

	# Kopf: Waventitel links, Zustandstags rechts.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var head_icon := UIIcon.new("wave", UIStyle.WAVE, 12.0)
	head_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(head_icon)
	_wave_title = UIStyle.label("Wellenvorbereitung", 14, UIStyle.TEXT_BRIGHT, 700, true)
	_wave_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wave_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wave_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_wave_title)
	_wave_state_chip = PanelContainer.new()
	_wave_state_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_state_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_wave_state_chip.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.tag_box(UIStyle.SUCCESS_BRIGHT, true), 6, 1, 6, 2))
	head.add_child(_wave_state_chip)
	_wave_state_label = UIStyle.label("Bereit", 10, UIStyle.SUCCESS_BRIGHT, 700)
	_wave_state_chip.add_child(_wave_state_label)

	var button_margin := MarginContainer.new()
	button_margin.add_theme_constant_override("margin_top", 5)
	button_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(button_margin)
	_wave_button = Button.new()
	_wave_button.name = "WaveButton"
	_wave_button.text = "Welle 1 starten"
	_wave_button.custom_minimum_size = Vector2(0, 32)
	_wave_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wave_button.focus_mode = Control.FOCUS_NONE
	_store_tooltip(_wave_button, "Welle starten (Leertaste)")
	UIStyle.apply_button(_wave_button,
		UIStyle.padded(UIStyle.holo_button_box("wave"), 10, 5, 10, 5),
		UIStyle.padded(UIStyle.holo_button_box("wave", true), 10, 5, 10, 5),
		UIStyle.padded(UIStyle.holo_button_box("wave", true), 10, 5, 10, 5),
		UIStyle.padded(UIStyle.holo_button_box("wave", false, true), 10, 5, 10, 5),
		Color("#ecfff8"), 13, 700, true, null, null, Color(0.80, 0.92, 0.88, 0.62), 3.0)
	UIStyle.attach_motion(_wave_button, 1.015, 0.98)
	_wave_button.pressed.connect(func() -> void: start_wave_pressed.emit())
	button_margin.add_child(_wave_button)

	var progress_margin := MarginContainer.new()
	progress_margin.add_theme_constant_override("margin_top", 6)
	progress_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(progress_margin)
	var progress_row := HBoxContainer.new()
	progress_row.add_theme_constant_override("separation", 6)
	progress_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress_margin.add_child(progress_row)
	_wave_bar = HudProgressBar.new()
	_wave_bar.custom_minimum_size = Vector2(0, 5)
	_wave_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wave_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_wave_bar.bg_color = UIStyle.HOLO_BAR_BG
	_wave_bar.corner_radius = 2.0
	_wave_bar.gradient_colors = [UIStyle.HOLO, UIStyle.MINT]
	progress_row.add_child(_wave_bar)
	_wave_percent_label = UIStyle.label("0 %", 10, UIStyle.WAVE, 700)
	_wave_percent_label.custom_minimum_size = Vector2(30, 0)
	_wave_percent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_wave_percent_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	progress_row.add_child(_wave_percent_label)

	_wave_info = UIStyle.label("", 10, UIStyle.TEXT_SOFT)
	_wave_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wave_info.add_theme_constant_override("line_spacing", 0)
	var info_margin := MarginContainer.new()
	info_margin.add_theme_constant_override("margin_top", 4)
	info_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_margin.add_child(_wave_info)
	col.add_child(info_margin)
	# Phase 2: Routenvorschau der nächsten Welle (kompakt, eigene Zeile unter dem Infotext).
	_wave_routes_label = UIStyle.rich_label("", 10, UIStyle.TEXT_SOFT, 0)
	_wave_routes_label.fit_content = true
	_wave_routes_label.scroll_active = false
	_wave_routes_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wave_routes_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave_routes_label.visible = false
	var routes_margin := MarginContainer.new()
	routes_margin.add_theme_constant_override("margin_top", 3)
	routes_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	routes_margin.add_child(_wave_routes_label)
	col.add_child(routes_margin)

	var divider_margin := MarginContainer.new()
	divider_margin.add_theme_constant_override("margin_top", 5)
	divider_margin.add_theme_constant_override("margin_bottom", 5)
	divider_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider_margin.add_child(_make_h_divider(UIStyle.DIVIDER))
	col.add_child(divider_margin)

	# Eine einzige Fußzeile: Tempowahl (1×–4×) + kompakter Autostart-Schalter.
	var speed_row := HBoxContainer.new()
	speed_row.add_theme_constant_override("separation", 3)
	speed_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(speed_row)
	var speed_icon := UIIcon.new("speed", UIStyle.AMBER, 11.0)
	speed_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	speed_icon.tooltip_text = "Tempo"
	speed_row.add_child(speed_icon)
	for speed in GameData.SPEEDS:
		var button := Button.new()
		button.name = "Speed%d" % speed
		button.text = "%d×" % speed
		button.custom_minimum_size = Vector2(27, 23)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.focus_mode = Control.FOCUS_NONE
		_store_tooltip(button, "Normale Geschwindigkeit" if speed == 1 else "%d-fache Geschwindigkeit" % speed)
		button.pressed.connect(func() -> void: speed_selected.emit(speed))
		speed_row.add_child(button)
		_speed_buttons[speed] = button
		UIStyle.attach_motion(button, 1.05, 0.95)

	var auto_gap := Control.new()
	auto_gap.custom_minimum_size = Vector2(2, 0)
	auto_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speed_row.add_child(auto_gap)
	_autostart_button = Button.new()
	_autostart_button.name = "AutostartButton"
	_autostart_button.custom_minimum_size = Vector2(78, 23)
	_autostart_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_autostart_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_store_tooltip(_autostart_button, "Nächste Welle nach kurzer Pause automatisch starten (A)")
	_autostart_button.focus_mode = Control.FOCUS_NONE
	_autostart_button.pressed.connect(func() -> void: autostart_toggled.emit(not _autostart))
	speed_row.add_child(_autostart_button)
	UIStyle.attach_motion(_autostart_button, 1.01, 0.98)
	var auto_content := MarginContainer.new()
	auto_content.set_anchors_preset(Control.PRESET_FULL_RECT)
	auto_content.add_theme_constant_override("margin_left", 5)
	auto_content.add_theme_constant_override("margin_right", 4)
	auto_content.add_theme_constant_override("margin_top", 2)
	auto_content.add_theme_constant_override("margin_bottom", 2)
	auto_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_autostart_button.add_child(auto_content)
	var auto_row := HBoxContainer.new()
	auto_row.add_theme_constant_override("separation", 4)
	auto_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	auto_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	auto_content.add_child(auto_row)
	_auto_box = PanelContainer.new()
	_auto_box.custom_minimum_size = Vector2(11, 11)
	_auto_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_auto_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	auto_row.add_child(_auto_box)
	_auto_check_icon = UIIcon.new("check", UIStyle.AUTO_CHECK_MARK, 8.0)
	_auto_box.add_child(_auto_check_icon)
	var auto_text := UIStyle.label("Auto", 10, UIStyle.TEXT, 600)
	auto_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	auto_text.tooltip_text = "Autostart"
	auto_row.add_child(auto_text)
	_auto_state_label = UIStyle.label("Aus", 10, UIStyle.AUTO_STATE_OFF, 700)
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
		Color.WHITE if active else UIStyle.SPEED_TEXT, 11, 700 if active else 400, true,
		Color.WHITE, Color.WHITE, null, 3.0)


func _style_autostart() -> void:
	var on := _autostart
	UIStyle.apply_button(_autostart_button,
		UIStyle.autostart_button_box(on, false),
		UIStyle.autostart_button_box(on, true),
		UIStyle.autostart_button_box(on, true),
		UIStyle.autostart_button_box(on, false),
		UIStyle.TEXT, 10, 400, false, null, null, null, 3.0)
	_auto_state_label.text = "Ein" if on else "Aus"
	_auto_state_label.add_theme_color_override("font_color", UIStyle.AUTO_STATE_ON if on else UIStyle.AUTO_STATE_OFF)
	_auto_box.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.flat_box(UIStyle.AUTO_CHECK_BG if on else UIStyle.AUTO_BOX_BG, 3.0, UIStyle.AUTO_CHECK_BG if on else UIStyle.AUTO_BOX_BORDER, 1.5), 1.5, 1.5, 1.5, 1.5))
	_auto_check_icon.visible = on


func _build_tower_dock(parent: VBoxContainer) -> void:
	_tower_dock = PanelContainer.new()
	_tower_dock.name = "TowerDock"
	_tower_dock.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_panel_box(UIStyle.AMBER, 9.0, 5), 10, 7, 10, 8))
	_tower_dock.mouse_filter = Control.MOUSE_FILTER_STOP
	_tower_dock.custom_minimum_size = Vector2(TOWER_DOCK_WIDTH, 0)
	parent.add_child(_tower_dock)
	_blockers.append(_tower_dock)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tower_dock.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var squad_icon := UIIcon.new("squad", UIStyle.AMBER, 12.0)
	squad_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(squad_icon)
	var squad_title := UIStyle.eyebrow("Trupp", UIStyle.HOLO_SOFT)
	squad_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(squad_title)
	var head_spacer := Control.new()
	head_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(head_spacer)
	_tower_hint = UIStyle.label("Turm anklicken", 10, UIStyle.HINT_DIM)
	_tower_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_tower_hint)

	var body_margin := MarginContainer.new()
	body_margin.add_theme_constant_override("margin_top", 4)
	body_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(body_margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 0)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_margin.add_child(body)


	# Leerzustand: eine schmale Zeile, damit das Panel im Leerlauf kaum Platz nimmt.
	_tower_idle_box = VBoxContainer.new()
	_tower_idle_box.add_theme_constant_override("separation", 0)
	_tower_idle_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_tower_idle_box)
	var idle_row := HBoxContainer.new()
	idle_row.add_theme_constant_override("separation", 6)
	idle_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tower_idle_box.add_child(idle_row)
	var idle_icon := UIIcon.new("towers", UIStyle.HOLO_SOFT, 13.0)
	idle_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	idle_row.add_child(idle_icon)
	var idle_text := UIStyle.label("Kein Trupp gewählt", 11, UIStyle.TEXT, 600)
	idle_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	idle_text.tooltip_text = TOWER_IDLE_TEXT
	idle_row.add_child(idle_text)
	# Vollständiger Hinweistext bleibt für Tooltip/Tests im Leerzustand, ohne die Zeile aufzublähen.
	var idle_full := UIStyle.label(TOWER_IDLE_TEXT, 11, UIStyle.TEXT_SOFT)
	idle_full.visible = false
	idle_full.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tower_idle_box.add_child(idle_full)

	# Kompatibilitätsansicht für den alten Text-Aufruf
	_tower_legacy_box = VBoxContainer.new()
	_tower_legacy_box.visible = false
	_tower_legacy_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_tower_legacy_box)
	_tower_info = UIStyle.rich_label(TOWER_IDLE_TEXT, 11, UIStyle.TEXT_SOFT, 2)
	_tower_info.custom_minimum_size = Vector2(0, 20)
	UIStyle.rich_label_sizes(_tower_info, 11, 12)
	_tower_legacy_box.add_child(_tower_info)

	# Aktive Einheit
	_tower_active_box = VBoxContainer.new()
	_tower_active_box.visible = false
	_tower_active_box.add_theme_constant_override("separation", 4)
	_tower_active_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_tower_active_box)
	var active_top := HBoxContainer.new()
	active_top.add_theme_constant_override("separation", 7)
	active_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tower_active_box.add_child(active_top)
	_tower_portrait = UnitPortrait.new("clone_trooper", 42.0)
	active_top.add_child(_tower_portrait)
	var name_box := VBoxContainer.new()
	name_box.add_theme_constant_override("separation", -1)
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	active_top.add_child(name_box)
	_tower_name_label = UIStyle.label("", 13, UIStyle.TEXT_BRIGHT, 700, true)
	_tower_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_box.add_child(_tower_name_label)
	_tower_level_label = UIStyle.label("", 11, UIStyle.ACCENT, 700)
	name_box.add_child(_tower_level_label)
	_tower_spec_label = UIStyle.label("", 10, UIStyle.TEXT_SOFT)
	_tower_spec_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_box.add_child(_tower_spec_label)

	_tower_stat_grid = GridContainer.new()
	_tower_stat_grid.columns = 2
	_tower_stat_grid.add_theme_constant_override("h_separation", 4)
	_tower_stat_grid.add_theme_constant_override("v_separation", 3)
	_tower_stat_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tower_active_box.add_child(_tower_stat_grid)

	_tower_ability_label = UIStyle.label("", 10, UIStyle.TEXT_SOFT)
	_tower_ability_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tower_active_box.add_child(_tower_ability_label)
	_tower_skill_label = UIStyle.label("", 10, Color("#ffd86b"), 700, true)
	_tower_skill_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tower_skill_label.visible = false
	_tower_active_box.add_child(_tower_skill_label)
	_tower_synergy_label = UIStyle.rich_label("", 10, UIStyle.TEXT_SOFT, 1)
	_tower_synergy_label.bbcode_enabled = true
	_tower_synergy_label.fit_content = true
	_tower_synergy_label.scroll_active = false
	_tower_synergy_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tower_synergy_label.visible = false
	_tower_active_box.add_child(_tower_synergy_label)

	# Aktionen: nur bei ausgewähltem Turm sichtbar (im Leerzustand bleibt das Panel kompakt).
	_tower_buttons_box = VBoxContainer.new()
	_tower_buttons_box.add_theme_constant_override("separation", 4)
	_tower_buttons_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var buttons_margin := MarginContainer.new()
	buttons_margin.add_theme_constant_override("margin_top", 5)
	buttons_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buttons_margin.add_child(_tower_buttons_box)
	body.add_child(buttons_margin)
	_ability_button = _make_action_button("Fähigkeit [X]", "wave", 28, 12)
	_ability_button.focus_mode = Control.FOCUS_NONE
	_ability_button.pressed.connect(func() -> void: ability_pressed.emit())
	UIStyle.attach_motion(_ability_button, 1.012, 0.98)
	_ability_button.visible = false
	_tower_buttons_box.add_child(_ability_button)
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 4)
	action_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tower_buttons_box.add_child(action_row)
	_skill_button = _make_action_button("SKILL TREE", "skill", 28, 11)
	_skill_button.focus_mode = Control.FOCUS_NONE
	_skill_button.pressed.connect(func() -> void: skill_tree_pressed.emit())
	UIStyle.attach_motion(_skill_button, 1.012, 0.98)
	action_row.add_child(_skill_button)
	_sell_button = _make_action_button("Verkaufen", "danger", 28, 11)
	_sell_button.focus_mode = Control.FOCUS_NONE
	_sell_button.pressed.connect(func() -> void: sell_pressed.emit())
	UIStyle.attach_motion(_sell_button, 1.012, 0.98)
	action_row.add_child(_sell_button)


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
	_backpack_tab.add_theme_stylebox_override("panel", UIStyle.backpack_tab_box(false, false))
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
	tab_content.offset_top = 5.0
	tab_content.offset_bottom = -4.0
	tab_content.alignment = BoxContainer.ALIGNMENT_CENTER
	tab_content.add_theme_constant_override("separation", 0)
	tab_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backpack_tab_button.add_child(tab_content)
	var tab_icon_center := CenterContainer.new()
	tab_icon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab_content.add_child(tab_icon_center)
	var tab_icon := UIIcon.new("backpack", UIStyle.HOLO_BRIGHT, 20.0)
	tab_icon.accent_color = UIStyle.AMBER
	tab_icon_center.add_child(tab_icon)
	var tab_title := UIStyle.label("RUCKSACK", 9, UIStyle.TEXT_BRIGHT, 700, false, true, 0.4)
	tab_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tab_content.add_child(tab_title)
	var sep := CenterContainer.new()
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab_content.add_child(sep)
	var sep_line := ColorRect.new()
	sep_line.color = Color(UIStyle.HOLO.r, UIStyle.HOLO.g, UIStyle.HOLO.b, 0.30)
	sep_line.custom_minimum_size = Vector2(26, 1)
	sep_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sep.add_child(sep_line)
	var status_row := HBoxContainer.new()
	status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	status_row.add_theme_constant_override("separation", 4)
	status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab_content.add_child(status_row)
	_backpack_led = ColorRect.new()
	_backpack_led.color = UIStyle.AMBER
	_backpack_led.custom_minimum_size = Vector2(5, 5)
	_backpack_led.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_backpack_led.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_row.add_child(_backpack_led)
	var count_label := UIStyle.label("4 EINH.", 9, UIStyle.HOLO_SOFT, 600)
	status_row.add_child(count_label)
	_backpack_tab.mouse_entered.connect(func() -> void:
		if not _backpack_open:
			_open_backpack()
	)
	_backpack_tab.mouse_exited.connect(func() -> void:
		if not _backpack_open:
			_backpack_tab.add_theme_stylebox_override("normal", UIStyle.backpack_tab_box(false, false))
	)

	# Ausfahrbares Einheiten-Panel
	_backpack_panel = PanelContainer.new()
	_backpack_panel.name = "BackpackPanel"
	_backpack_panel.position = Vector2(BACKPACK_PANEL_X, BACKPACK_PANEL_Y)
	_backpack_panel.custom_minimum_size = Vector2(BACKPACK_PANEL_W, BACKPACK_PANEL_H)
	_backpack_panel.size = Vector2(BACKPACK_PANEL_W, BACKPACK_PANEL_H)
	_backpack_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_backpack_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.backpack_drawer_box(false), 10, 8, 10, 8))
	_backpack_panel.visible = false
	_backpack_root.add_child(_backpack_panel)
	_blockers.append(_backpack_panel)
	_backpack_panel.mouse_entered.connect(func() -> void: _backpack_close_at = 0)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backpack_panel.add_child(col)

	var head := HBoxContainer.new()
	head.name = "BackpackHead"
	head.add_theme_constant_override("separation", 5)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var head_icon := UIIcon.new("backpack", UIStyle.HOLO, 13.0)
	head_icon.accent_color = UIStyle.AMBER
	head.add_child(head_icon)
	_backpack_title = UIStyle.eyebrow("Einsatzrucksack", UIStyle.HOLO_SOFT)
	_backpack_title.add_theme_font_size_override("font_size", 10)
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
	_backpack_status_chip.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.tag_box(UIStyle.HOLO_SOFT, true), 6, 1, 6, 2))
	head.add_child(_backpack_status_chip)
	var chip_row := HBoxContainer.new()
	chip_row.add_theme_constant_override("separation", 5)
	chip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backpack_status_chip.add_child(chip_row)
	_backpack_status_dot = ColorRect.new()
	_backpack_status_dot.custom_minimum_size = Vector2(5, 5)
	_backpack_status_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_backpack_status_dot.color = UIStyle.HOLO_SOFT
	_backpack_status_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip_row.add_child(_backpack_status_dot)
	_backpack_status_label = UIStyle.label("BEREIT · 4 EINHEITEN", 10, UIStyle.MUTED, 700)
	_backpack_status_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip_row.add_child(_backpack_status_label)
	# Kopfknopf: „Abbrechen“ bei aktiver Auswahl, „Schließen“ bei angeheftetem Rucksack.
	_backpack_action_button = Button.new()
	_backpack_action_button.name = "BackpackAction"
	_backpack_action_button.text = "Abbrechen"
	_backpack_action_button.focus_mode = Control.FOCUS_NONE
	_backpack_action_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_backpack_action_button.custom_minimum_size = Vector2(62, 20)
	_backpack_action_button.visible = false
	_style_backpack_action_button()
	_backpack_action_button.pressed.connect(_on_backpack_action_pressed)
	head.add_child(_backpack_action_button)

	var card_row := HBoxContainer.new()
	card_row.name = "UnitCards"
	card_row.add_theme_constant_override("separation", 4)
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
	_backpack_hint_label = UIStyle.label("", 10, UIStyle.HINT)
	_backpack_hint_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_backpack_hint_row.add_child(_backpack_hint_label)


func _style_backpack_action_button() -> void:
	UIStyle.apply_button(_backpack_action_button,
		UIStyle.padded(UIStyle.holo_button_box("ghost"), 6, 1, 6, 2),
		UIStyle.padded(UIStyle.holo_button_box("ghost", true), 6, 1, 6, 2),
		UIStyle.padded(UIStyle.holo_button_box("ghost", true), 6, 1, 6, 2),
		UIStyle.padded(UIStyle.holo_button_box("ghost", false, true), 6, 1, 6, 2),
		UIStyle.BTN_GHOST_TEXT, 10, 700, false, UIStyle.TEXT_BRIGHT, UIStyle.TEXT_BRIGHT, UIStyle.BTN_GHOST_TEXT, 3.0)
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
	UIStyle.apply_button(card, UIStyle.unit_card_box(tint), UIStyle.unit_card_box(tint, true), UIStyle.unit_card_box(tint, true), UIStyle.unit_card_box(tint, false, false, true), UIStyle.TEXT, 11, 400, false, null, null, null, 3.0)
	UIStyle.attach_motion(card, 1.025, 0.97)
	card.pressed.connect(func() -> void: build_type_selected.emit(type))
	_cards[type] = card

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 4)
	margin.add_theme_constant_override("margin_right", 4)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_bottom", 4)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(col)

	# Kopf: kompaktes Porträt + Name (darf zweizeilig umbrechen).
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 4)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)
	var portrait := UnitPortrait.new(type, 24.0)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(portrait)
	var name_label := UIStyle.label(str(def["name"]), 11, UIStyle.TEXT_BRIGHT, 700)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.add_theme_constant_override("line_spacing", -3)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_label.clip_text = false
	top.add_child(name_label)

	# Kosten kompakt in voller Kartenbreite.
	var cost_label := UIStyle.label("%d Credits" % int(def["cost"]), 12, UIStyle.CREDITS, 700)
	cost_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(cost_label)

	# Beschreibung 10 px, max. drei Zeilen, damit das Datenblatt nicht überläuft.
	var desc_label := UIStyle.label(str(def["desc"]), 10, UIStyle.HINT)
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.max_lines_visible = 3
	desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(desc_label)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 3)
	foot.alignment = BoxContainer.ALIGNMENT_BEGIN
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(foot)
	var keycap := PanelContainer.new()
	keycap.custom_minimum_size = Vector2(16, 14)
	keycap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	keycap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	keycap.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.keycap_box(), 2, 0, 2, 0))
	var key_label := UIStyle.label("", 9, UIStyle.KEYCAP_TEXT, 700)
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	keycap.add_child(key_label)
	foot.add_child(keycap)
	var foot_spacer := Control.new()
	foot_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(foot_spacer)
	var check_icon := UIIcon.new("check", UIStyle.ACCENT, 9.0)
	check_icon.visible = false
	foot.add_child(check_icon)
	var status_label := UIStyle.label("Bereit", 10, UIStyle.MINT, 700)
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
	var hint_style := UIStyle.make_box(Color(0.02, 0.04, 0.07, 0.62), Color(0.015, 0.03, 0.055, 0.66), Color(0.62, 0.82, 1.0, 0.16), 0.0, 1.0)
	hint_style.chamfer = 4.0
	hint_style.chamfer_mask = 5
	_view_hint.add_theme_stylebox_override("panel", UIStyle.padded(hint_style, 8, 3, 8, 3))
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
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view_hint.add_child(row)
	var view_icon := UIIcon.new("reset_view", UIStyle.HOLO_SOFT, 10.0)
	view_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(view_icon)
	for i in VIEW_HINT_BOLD.size():
		row.add_child(UIStyle.label(VIEW_HINT_BOLD[i], 9, UIStyle.TEXT_BRIGHT, 600))
		row.add_child(UIStyle.label(VIEW_HINT_TEXT[i], 9, UIStyle.TEXT, 400))


func _build_help() -> void:
	_help_panel = PanelContainer.new()
	_help_panel.name = "Help"
	_help_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_panel_box(UIStyle.AMBER, 9.0, 5), 11, 9, 11, 10))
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
	head.add_theme_constant_override("separation", 7)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	head.add_child(UIIcon.new("help", UIStyle.AMBER, 14.0))
	var title := UIStyle.eyebrow("Steuerung & Hilfe", UIStyle.HOLO_SOFT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close_hint := UIStyle.label("Esc schließt", 10, UIStyle.HINT_DIM)
	close_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(close_hint)
	var head_gap := Control.new()
	head_gap.custom_minimum_size = Vector2(0, 6)
	head_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head_gap)
	_help_label = UIStyle.rich_label(HELP_TEXT, 11, UIStyle.TEXT_SOFT, 2)
	_help_label.custom_minimum_size = Vector2(HELP_WIDTH - 22.0, 0)
	_help_label.add_theme_font_size_override("bold_font_size", 11)
	_help_label.add_theme_color_override("default_color", UIStyle.TEXT_SOFT)
	col.add_child(_help_label)


func _build_phase_badge() -> void:
	_phase_badge = PanelContainer.new()
	_phase_badge.name = "PhaseBadge"
	_phase_badge.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.phase_badge_box(), 9, 3, 9, 3))
	_phase_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phase_badge.anchor_left = 0.5
	_phase_badge.anchor_right = 0.5
	_phase_badge.anchor_top = 0.0
	_phase_badge.anchor_bottom = 0.0
	_phase_badge.offset_left = 0.0
	_phase_badge.offset_right = 0.0
	_phase_badge.offset_top = 8.0
	_phase_badge.offset_bottom = 8.0
	_phase_badge.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_phase_badge.grow_vertical = Control.GROW_DIRECTION_END
	_phase_badge.visible = false
	_root.add_child(_phase_badge)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phase_badge.add_child(row)
	var phase_icon := UIIcon.new("info", UIStyle.HOLO, 10.0)
	phase_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(phase_icon)
	_phase_badge_label = UIStyle.label("", 11, UIStyle.TEXT, 500)
	_phase_badge_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_phase_badge_label)


func _build_pause_badge() -> void:
	_pause_badge = PanelContainer.new()
	_pause_badge.name = "PauseBadge"
	_pause_badge.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.pause_badge_box(), 8, 3, 10, 3))
	_pause_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_badge.anchor_left = 0.5
	_pause_badge.anchor_right = 0.5
	_pause_badge.anchor_top = 0.0
	_pause_badge.anchor_bottom = 0.0
	_pause_badge.offset_left = 0.0
	_pause_badge.offset_right = 0.0
	_pause_badge.offset_top = 36.0
	_pause_badge.offset_bottom = 36.0
	_pause_badge.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_pause_badge.grow_vertical = Control.GROW_DIRECTION_END
	_pause_badge.visible = false
	_root.add_child(_pause_badge)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_badge.add_child(row)
	var pause_icon := UIIcon.new("pause", UIStyle.PAUSE_BADGE_TEXT, 9.0)
	pause_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pause_icon)
	_pause_label = UIStyle.label("PAUSIERT", 10, UIStyle.PAUSE_BADGE_TEXT, 700, false, false, 1.0)
	row.add_child(_pause_label)


func _build_boss_bar() -> void:
	_boss_bar = PanelContainer.new()
	_boss_bar.name = "BossBar"
	_boss_bar.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.holo_boss_box(), 12, 6, 12, 7))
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
	_boss_bar.custom_minimum_size = Vector2(420, 0)
	_boss_bar.visible = false
	_root.add_child(_boss_bar)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_bar.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var boss_icon := UIIcon.new("boss", UIStyle.WARNING, 12.0)
	boss_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(boss_icon)
	var boss_tag := UIStyle.label("BOSS-KAMPF", 10, UIStyle.WARNING, 700, false, false, 1.0)
	boss_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(boss_tag)
	# Phasenanzeige kompakt in der Kopfzeile (Bossname, LP-Balken und Phase bleiben lesbar).
	_boss_phase_label = UIStyle.label("Phase 1 · Vormarsch", 10, UIStyle.WARNING, 700)
	_boss_phase_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_boss_phase_label)
	var head_spacer := Control.new()
	head_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(head_spacer)
	_boss_percent = UIStyle.label("100 %", 11, UIStyle.WARNING, 700, true)
	head.add_child(_boss_percent)
	_boss_title = UIStyle.label("", 12, UIStyle.TEXT_BRIGHT, 600)
	_boss_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_boss_title)
	var track := Control.new()
	track.custom_minimum_size = Vector2(0, 8)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(track)
	_boss_ghost_bar = HudProgressBar.new()
	_boss_ghost_bar.bg_color = UIStyle.BOSS_BAR_BG
	_boss_ghost_bar.corner_radius = 2.0
	_boss_ghost_bar.gradient_colors = [Color(1.0, 0.86, 0.55, 0.85), Color(1.0, 0.72, 0.35, 0.85)]
	_boss_ghost_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	track.add_child(_boss_ghost_bar)
	_boss_progress = HudProgressBar.new()
	_boss_progress.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	_boss_progress.corner_radius = 2.0
	_boss_progress.gradient_colors = UIStyle.BOSS_BAR_COLORS.duplicate()
	_boss_progress.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	track.add_child(_boss_progress)
	_boss_flash = ColorRect.new()
	_boss_flash.color = Color(1.0, 0.86, 0.70, 0.0)
	_boss_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	track.add_child(_boss_flash)
	# Schwellenmarken der Bossphasen (66 % und 33 %).
	for threshold in BOSS_THRESHOLDS:
		var mark := ColorRect.new()
		mark.name = "PhaseMark%d" % int(round(threshold * 100.0))
		mark.color = Color(1.0, 1.0, 1.0, 0.55)
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.anchor_left = threshold
		mark.anchor_right = threshold
		mark.anchor_top = 0.0
		mark.anchor_bottom = 1.0
		mark.offset_left = -1.0
		mark.offset_right = 1.0
		mark.offset_top = -1.0
		mark.offset_bottom = 1.0
		track.add_child(mark)


func _build_toast() -> void:
	_toast = PanelContainer.new()
	_toast.name = "Toast"
	var style := UIStyle.make_box(Color(0.030, 0.056, 0.092, 0.97), Color(0.014, 0.030, 0.052, 0.98), Color(0.62, 0.82, 1.0, 0.40), 0.0, 1.1)
	style.chamfer = 6.0
	style.chamfer_mask = 5
	style.shadow_color = Color(0.0, 0.01, 0.03, 0.45)
	style.shadow_size = 6.0
	style.shadow_offset = Vector2(0.0, 2.0)
	style.accent_left_color = UIStyle.EMBER
	style.accent_left_width = 2.5
	_toast.add_theme_stylebox_override("panel", UIStyle.padded(style, 12, 5, 12, 5))
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.anchor_left = 0.5
	_toast.anchor_right = 0.5
	_toast.anchor_top = 0.0
	_toast.anchor_bottom = 0.0
	_toast.offset_left = 0.0
	_toast.offset_right = 0.0
	_toast.offset_top = 136.0
	_toast.offset_bottom = 136.0
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.grow_vertical = Control.GROW_DIRECTION_END
	_toast.visible = false
	_root.add_child(_toast)
	_toast_label = UIStyle.label("", 11, UIStyle.TEXT, 500)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_child(_toast_label)


## Kleine, dezente Speicheranzeige oben rechts (Autosave, manuelles Speichern, Fehler).
## Blendet sich nach kurzer Zeit selbst aus und blockiert keine Eingabe.
func _build_save_indicator() -> void:
	_save_indicator = PanelContainer.new()
	_save_indicator.name = "SaveIndicator"
	var style := UIStyle.make_box(Color(0.030, 0.056, 0.092, 0.94), Color(0.014, 0.030, 0.052, 0.96), Color(0.62, 0.82, 1.0, 0.36), 0.0, 1.1)
	style.chamfer = 6.0
	style.chamfer_mask = 5
	style.shadow_color = Color(0.0, 0.01, 0.03, 0.42)
	style.shadow_size = 6.0
	style.shadow_offset = Vector2(0.0, 2.0)
	style.accent_left_color = UIStyle.SUCCESS_BRIGHT
	style.accent_left_width = 2.5
	_save_indicator.add_theme_stylebox_override("panel", UIStyle.padded(style, 10, 5, 12, 5))
	_save_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_save_indicator.anchor_left = 1.0
	_save_indicator.anchor_right = 1.0
	_save_indicator.anchor_top = 0.0
	_save_indicator.anchor_bottom = 0.0
	_save_indicator.offset_left = -24.0
	_save_indicator.offset_right = -24.0
	_save_indicator.offset_top = 92.0
	_save_indicator.offset_bottom = 92.0
	_save_indicator.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_save_indicator.grow_vertical = Control.GROW_DIRECTION_END
	_save_indicator.visible = false
	_root.add_child(_save_indicator)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_save_indicator.add_child(row)
	_save_indicator_icon = UIIcon.new("save", UIStyle.SUCCESS_BRIGHT, 13.0)
	_save_indicator_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_save_indicator_icon)
	_save_indicator_label = UIStyle.label("", 10, UIStyle.TEXT_BRIGHT, 700, false, true, 1.2)
	_save_indicator_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_save_indicator_label)


## Zeigt "SPEICHERN …", "SPIELSTAND GESPEICHERT", "SPEICHERUNG VORGEMERKT" oder
## "SPEICHERN FEHLGESCHLAGEN" für kurze Zeit an (Standard 2,2 s bei ok, 3,2 s bei Fehler).
func show_save_indicator(text: String, ok: bool = true, duration: float = -1.0) -> void:
	if _save_indicator == null:
		return
	var accent := UIStyle.SUCCESS_BRIGHT if ok else UIStyle.DANGER_BRIGHT
	var style := UIStyle.make_box(Color(0.030, 0.056, 0.092, 0.94), Color(0.014, 0.030, 0.052, 0.96), Color(0.62, 0.82, 1.0, 0.36), 0.0, 1.1)
	style.chamfer = 6.0
	style.chamfer_mask = 5
	style.shadow_color = Color(0.0, 0.01, 0.03, 0.42)
	style.shadow_size = 6.0
	style.shadow_offset = Vector2(0.0, 2.0)
	style.accent_left_color = accent
	style.accent_left_width = 2.5
	_save_indicator.add_theme_stylebox_override("panel", UIStyle.padded(style, 10, 5, 12, 5))
	_save_indicator_label.text = text.to_upper()
	_save_indicator_label.add_theme_color_override("font_color", UIStyle.TEXT_BRIGHT if ok else UIStyle.DANGER_TEXT)
	_save_indicator_icon.set_icon("save" if ok else "info", accent)
	_save_indicator.visible = true
	_save_indicator.modulate.a = 1.0
	_save_indicator_visible = true
	if _save_indicator_tween != null and _save_indicator_tween.is_valid():
		_save_indicator_tween.kill()
	var hold := duration if duration > 0.0 else (2.2 if ok else 3.4)
	if not is_inside_tree():
		return
	_save_indicator_tween = create_tween()
	_save_indicator_tween.set_ignore_time_scale(true)
	_save_indicator_tween.tween_interval(hold)
	_save_indicator_tween.tween_property(_save_indicator, "modulate:a", 0.0, 0.35)
	_save_indicator_tween.tween_callback(func() -> void:
		if _save_indicator != null:
			_save_indicator.visible = false
		_save_indicator_visible = false)


func get_save_indicator_text() -> String:
	return _save_indicator_label.text if _save_indicator_label != null else ""


func is_save_indicator_visible() -> bool:
	return _save_indicator_visible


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
	_end_panel.custom_minimum_size = Vector2(520, 0)
	_end_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_end_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.holo_sheet_box(UIStyle.SUCCESS_BRIGHT, 18.0), 24, 16, 24, 16))
	center.add_child(_end_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	_end_panel.add_child(col)

	_end_emblem = PanelContainer.new()
	_end_emblem.custom_minimum_size = Vector2(46, 46)
	_end_emblem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_end_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_emblem.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_inset_box(UIStyle.SUCCESS_BRIGHT, true), 9, 9, 9, 9))
	col.add_child(_end_emblem)
	_end_emblem_icon = UIIcon.new("star", UIStyle.SUCCESS_BRIGHT, 24.0)
	_end_emblem.add_child(_end_emblem_icon)

	_end_eyebrow = UIStyle.eyebrow("Schlacht gewonnen", UIStyle.SUCCESS_BRIGHT)
	_end_eyebrow.add_theme_font_size_override("font_size", 11)
	_end_eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var eyebrow_margin := MarginContainer.new()
	eyebrow_margin.add_theme_constant_override("margin_top", 8)
	eyebrow_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eyebrow_margin.add_child(_end_eyebrow)
	col.add_child(eyebrow_margin)

	_end_title = UIStyle.label("", 26, UIStyle.TEXT_BRIGHT, 700, true)
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_constant_override("line_spacing", -4)
	var title_margin := MarginContainer.new()
	title_margin.add_theme_constant_override("margin_top", 3)
	title_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_margin.add_child(_end_title)
	col.add_child(title_margin)

	_end_text = UIStyle.label("", 12, UIStyle.TEXT_SOFT)
	_end_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_text.add_theme_constant_override("line_spacing", 2)
	var text_margin := MarginContainer.new()
	text_margin.add_theme_constant_override("margin_top", 6)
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

	# Phase 2: Zielliste (✓ / ✗) getrennt von den Kennzahlen-Chips.
	_end_objectives_margin = MarginContainer.new()
	_end_objectives_margin.add_theme_constant_override("margin_top", 8)
	_end_objectives_margin.visible = false
	_end_objectives_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_end_objectives_margin)
	var objectives_box := PanelContainer.new()
	objectives_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objectives_box.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_inset_box(), 9, 6, 9, 6))
	_end_objectives_margin.add_child(objectives_box)
	var objectives_col := VBoxContainer.new()
	objectives_col.add_theme_constant_override("separation", 3)
	objectives_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objectives_box.add_child(objectives_col)
	var objectives_head := UIStyle.eyebrow("Missionsziele", UIStyle.HOLO_SOFT)
	objectives_col.add_child(objectives_head)
	_end_objectives_grid = GridContainer.new()
	_end_objectives_grid.columns = 2
	_end_objectives_grid.add_theme_constant_override("h_separation", 12)
	_end_objectives_grid.add_theme_constant_override("v_separation", 2)
	_end_objectives_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objectives_col.add_child(_end_objectives_grid)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	col.add_child(actions)
	_end_primary_button = _make_action_button("Neue Schlacht", "wave", 38, 14)
	_end_primary_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_end_primary_button.pressed.connect(func() -> void: new_game_pressed.emit())
	UIStyle.attach_motion(_end_primary_button, 1.012, 0.98)
	actions.add_child(_end_primary_button)
	_end_campaign_button = _make_action_button("Hauptquartier", "upgrade", 38, 11)
	_end_campaign_button.name = "EndCampaignButton"
	_end_campaign_button.custom_minimum_size = Vector2(132, 38)
	_end_campaign_button.tooltip_text = "Zur holografischen Planetenauswahl"
	_end_campaign_button.pressed.connect(func() -> void: campaign_pressed.emit())
	UIStyle.attach_motion(_end_campaign_button, 1.012, 0.98)
	actions.add_child(_end_campaign_button)
	_end_menu_button = _make_action_button("Hauptmenü", "ghost", 38, 12)
	_end_menu_button.custom_minimum_size = Vector2(132, 38)
	_end_menu_button.pressed.connect(func() -> void: main_menu_pressed.emit())
	UIStyle.attach_motion(_end_menu_button, 1.012, 0.98)
	actions.add_child(_end_menu_button)


func _make_action_button(text: String, kind: String, min_height: int = 38, font_size: int = 13) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, min_height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	var top_pad := maxi(4, int((min_height - font_size - 6) * 0.5))
	var text_color := UIStyle.TEXT
	match kind:
		"wave":
			text_color = Color("#ecfff8")
		"skill":
			text_color = Color("#fff0b8")
		"upgrade":
			text_color = UIStyle.HOLO_BRIGHT
		"danger":
			text_color = Color("#ffe1e4")
		"ghost":
			text_color = UIStyle.BTN_GHOST_TEXT
	UIStyle.apply_button(button,
		UIStyle.padded(UIStyle.holo_button_box(kind), 10, top_pad, 10, top_pad),
		UIStyle.padded(UIStyle.holo_button_box(kind, true), 10, top_pad, 10, top_pad),
		UIStyle.padded(UIStyle.holo_button_box(kind, true), 10, top_pad, 10, top_pad),
		UIStyle.padded(UIStyle.holo_button_box(kind, false, true), 10, top_pad, 10, top_pad),
		text_color, font_size, 600, false, null, null, text_color, 3.0)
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


# =====================================================================================
#  Phase 2: Einsatzlage-Panel, Routenvorschau, Vorbereitungsfenster, Ereignisbanner
# =====================================================================================

const SITUATION_WIDTH := 224.0
const SITUATION_TOP := 58.0
const PREP_WINDOW_WIDTH := 424.0
const PREP_WINDOW_TOP := 64.0


func _section_caption(text: String) -> Label:
	return UIStyle.label(text.to_upper(), 9, UIStyle.MUTED, 700, false, true, 0.8)


## Linkes Einsatzlage-Panel: primäres Ziel, optionale Missionsziele mit Fortschritt,
## Routenübersicht (Gegnerzahl + Bedrohungsstufe) und Ereignisstatus.
func _build_situation_panel() -> void:
	_situation_panel = PanelContainer.new()
	_situation_panel.name = "SituationPanel"
	_situation_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.hud_panel_box(UIStyle.HOLO, 9.0, 5), 9, 7, 9, 7))
	_situation_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_situation_panel.anchor_left = 0.0
	_situation_panel.anchor_top = 0.0
	_situation_panel.anchor_right = 0.0
	_situation_panel.anchor_bottom = 0.0
	_situation_panel.offset_left = DOCK_MARGIN
	_situation_panel.offset_top = SITUATION_TOP
	_situation_panel.offset_right = DOCK_MARGIN + SITUATION_WIDTH
	_situation_panel.offset_bottom = SITUATION_TOP
	_situation_panel.grow_horizontal = Control.GROW_DIRECTION_END
	_situation_panel.grow_vertical = Control.GROW_DIRECTION_END
	_situation_panel.custom_minimum_size = Vector2(SITUATION_WIDTH, 0)
	_root.add_child(_situation_panel)
	_blockers.append(_situation_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_situation_panel.add_child(col)

	# Kopf: Titel, Zielzähler und Aufklapp-Knopf. Standardmäßig nur Kopf + Primärziel.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 5)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var info_icon := UIIcon.new("info", UIStyle.HOLO, 11.0)
	info_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(info_icon)
	var title := UIStyle.eyebrow("Einsatzlage", UIStyle.HOLO_SOFT)
	title.add_theme_font_size_override("font_size", 9)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title)
	_situation_objectives_count = UIStyle.label("0 / 7", 10, UIStyle.HOLO_BRIGHT, 700)
	_situation_objectives_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_situation_objectives_count)
	_situation_toggle_button = Button.new()
	_situation_toggle_button.name = "SituationToggle"
	_situation_toggle_button.text = "Details ▾"
	_situation_toggle_button.focus_mode = Control.FOCUS_NONE
	_situation_toggle_button.custom_minimum_size = Vector2(0, 18)
	_situation_toggle_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_situation_toggle_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_store_tooltip(_situation_toggle_button, "Ziele, Routen und Ereignis ein- oder ausblenden")
	UIStyle.apply_button(_situation_toggle_button,
		UIStyle.padded(UIStyle.holo_button_box("ghost"), 5, 0, 5, 0),
		UIStyle.padded(UIStyle.holo_button_box("ghost", true), 5, 0, 5, 0),
		UIStyle.padded(UIStyle.holo_button_box("ghost", true), 5, 0, 5, 0),
		UIStyle.padded(UIStyle.holo_button_box("ghost", false, true), 5, 0, 5, 0),
		UIStyle.BTN_GHOST_TEXT, 9, 700, false, UIStyle.TEXT_BRIGHT, UIStyle.TEXT_BRIGHT, UIStyle.BTN_GHOST_TEXT, 2.0)
	_situation_toggle_button.pressed.connect(_toggle_situation)
	head.add_child(_situation_toggle_button)

	_situation_primary_label = UIStyle.label("Primär: 10/10 Wellen + AT-AT-Boss besiegen", 10, UIStyle.TEXT_SOFT, 600)
	_situation_primary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_situation_primary_label)

	# Aufklappbarer Detailteil (Ziele, Routen, Ereignis) – bleibt im Baum, damit Getter funktionieren.
	_situation_body = VBoxContainer.new()
	_situation_body.name = "SituationBody"
	_situation_body.visible = _situation_expanded
	_situation_body.add_theme_constant_override("separation", 2)
	_situation_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_situation_body)

	var div1 := MarginContainer.new()
	div1.add_theme_constant_override("margin_top", 3)
	div1.add_theme_constant_override("margin_bottom", 1)
	div1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	div1.add_child(_make_h_divider(UIStyle.DIVIDER))
	_situation_body.add_child(div1)

	_situation_body.add_child(_section_caption("Missionsziele"))
	_situation_objectives_box = VBoxContainer.new()
	_situation_objectives_box.add_theme_constant_override("separation", 0)
	_situation_objectives_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_situation_body.add_child(_situation_objectives_box)
	for def in MissionObjectives.DEFS:
		var obj_id := str(def["id"])
		var row := UIStyle.label("○ %s" % str(def["name"]), 10, UIStyle.TEXT_SOFT)
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_theme_constant_override("line_spacing", -1)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_situation_objectives_box.add_child(row)
		_situation_obj_rows[obj_id] = row

	var div2 := MarginContainer.new()
	div2.add_theme_constant_override("margin_top", 4)
	div2.add_theme_constant_override("margin_bottom", 1)
	div2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	div2.add_child(_make_h_divider(UIStyle.DIVIDER))
	_situation_body.add_child(div2)

	_situation_body.add_child(_section_caption("Routen"))
	_situation_routes_box = VBoxContainer.new()
	_situation_routes_box.add_theme_constant_override("separation", 1)
	_situation_routes_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_situation_body.add_child(_situation_routes_box)
	for route_id in RouteData.ORDER:
		_add_situation_route_row(route_id)

	var div3 := MarginContainer.new()
	div3.add_theme_constant_override("margin_top", 4)
	div3.add_theme_constant_override("margin_bottom", 1)
	div3.mouse_filter = Control.MOUSE_FILTER_IGNORE
	div3.add_child(_make_h_divider(UIStyle.DIVIDER))
	_situation_body.add_child(div3)

	_situation_body.add_child(_section_caption("Ereignis"))
	_situation_event_label = UIStyle.label("Kein aktives Ereignis.", 10, UIStyle.MUTED)
	_situation_event_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_situation_body.add_child(_situation_event_label)


## Aktualisiert das Einsatzlage-Panel (ereignisbasiert aus Game, nie pro Frame).
## objectives: Array aus MissionObjectives.get_all_states(); routes: Array aus
## { id, count, threat_label, threat_color }.
func set_situation(primary_text: String, objectives: Array, routes: Array, event_text: String) -> void:
	if _situation_panel == null:
		return
	_situation_primary_label.text = primary_text
	var done := 0
	for raw_state in objectives:
		if not raw_state is Dictionary:
			continue
		var state: Dictionary = raw_state
		var obj_id := str(state.get("id", ""))
		var row: Label = _situation_obj_rows.get(obj_id, null)
		if row == null:
			continue
		var status := str(state.get("status", MissionObjectives.STATUS_PENDING))
		var mark := "○"
		var color := UIStyle.TEXT_SOFT
		if status == MissionObjectives.STATUS_COMPLETED:
			mark = "✓"
			color = UIStyle.SUCCESS_BRIGHT
			done += 1
		elif status == MissionObjectives.STATUS_FAILED:
			mark = "✗"
			color = UIStyle.MUTED
		row.text = "%s %s · %s" % [mark, str(state.get("name", obj_id)), str(state.get("progress_text", ""))]
		row.add_theme_color_override("font_color", color)
	_situation_objectives_count.text = "%d / %d" % [done, objectives.size()]
	_ensure_situation_route_rows()
	for raw_route in routes:
		if not raw_route is Dictionary:
			continue
		var info: Dictionary = raw_route
		var route_id := str(info.get("id", ""))
		var entry: Dictionary = _situation_route_rows.get(route_id, {})
		if entry.is_empty():
			continue
		var count := int(info.get("count", 0))
		var threat_label := str(info.get("threat_label", "frei"))
		var threat_color: Color = info.get("threat_color", UIStyle.MUTED)
		var route_label: Label = entry["label"]
		route_label.text = "%s · %d · %s" % [str(info.get("name", route_id)), count, threat_label]
		route_label.add_theme_color_override("font_color", threat_color if count > 0 else UIStyle.MUTED)
		var dot: ColorRect = entry["dot"]
		dot.color = info.get("color", Color.WHITE) if count > 0 else Color(0.45, 0.52, 0.60, 0.6)
	set_situation_event_text(event_text)


## Aktualisiert nur die Ereigniszeile der Einsatzlage (z. B. Restzeit-Tick, ohne Neuaufbau).
func set_situation_event_text(event_text: String) -> void:
	if _situation_event_label == null:
		return
	if _situation_event_label.text == event_text:
		return
	_situation_event_label.text = event_text
	if event_text.begins_with("Warnung"):
		_situation_event_label.add_theme_color_override("font_color", UIStyle.AMBER)
	elif event_text.begins_with("Kein"):
		_situation_event_label.add_theme_color_override("font_color", UIStyle.MUTED)
	else:
		_situation_event_label.add_theme_color_override("font_color", UIStyle.HOLO_BRIGHT)


func is_situation_visible() -> bool:
	return _situation_panel != null and _situation_panel.visible


func is_situation_expanded() -> bool:
	return _situation_expanded


func set_situation_expanded(expanded: bool) -> void:
	_situation_expanded = expanded
	if _situation_body != null:
		_situation_body.visible = expanded
	if _situation_toggle_button != null:
		_situation_toggle_button.text = "Zuklappen ▴" if expanded else "Details ▾"


func _toggle_situation() -> void:
	set_situation_expanded(not _situation_expanded)


func get_situation_toggle_button() -> Button:
	return _situation_toggle_button


func get_situation_panel() -> PanelContainer:
	return _situation_panel


func get_situation_primary_text() -> String:
	return _situation_primary_label.text if _situation_primary_label != null else ""


func get_situation_objective_text(id: String) -> String:
	var row: Label = _situation_obj_rows.get(id, null)
	return row.text if row != null else ""


func get_situation_objectives_count_text() -> String:
	return _situation_objectives_count.text if _situation_objectives_count != null else ""


func get_situation_route_text(id: String) -> String:
	var entry: Dictionary = _situation_route_rows.get(id, {})
	if entry.is_empty():
		return ""
	var row: Label = entry["label"]
	return row.text


func get_situation_event_text() -> String:
	return _situation_event_label.text if _situation_event_label != null else ""


func get_situation_texts() -> Array[String]:
	var texts: Array[String] = []
	if _situation_panel == null:
		return texts
	for text in collect_label_texts(_situation_panel):
		texts.append(text)
	return texts


## Kompakte Routenvorschau unter dem Wellen-Infotext (Klartext + farbiges BBCode).
func set_wave_preview(routes_text: String, routes_bbcode: String) -> void:
	_wave_routes_text = routes_text
	if _wave_routes_label == null:
		return
	_wave_routes_label.text = routes_bbcode
	_wave_routes_label.visible = not routes_text.is_empty() and not routes_bbcode.is_empty()


func get_wave_routes_text() -> String:
	return _wave_routes_text


## Legt eine Routenzeile der Einsatzlage an (Level können 1–3 Routen besitzen).
func _add_situation_route_row(route_id: String) -> void:
	if _situation_routes_box == null or _situation_route_rows.has(route_id):
		return
	var route_def: Dictionary = RouteData.get_route(route_id)
	var route_row := HBoxContainer.new()
	route_row.add_theme_constant_override("separation", 5)
	route_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_situation_routes_box.add_child(route_row)
	var dot := ColorRect.new()
	dot.color = route_def.get("color", Color.WHITE)
	dot.custom_minimum_size = Vector2(6, 6)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	route_row.add_child(dot)
	var route_label := UIStyle.label("%s · 0 · frei" % str(route_def.get("name", route_id)), 10, UIStyle.MUTED)
	route_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	route_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	route_row.add_child(route_label)
	_situation_route_rows[route_id] = {"dot": dot, "label": route_label}


## Baut die Routenzeilen neu, wenn sich die Routen des aktiven Levels geändert haben.
func _ensure_situation_route_rows() -> void:
	if _situation_routes_box == null:
		return
	var matches := _situation_route_rows.size() == RouteData.ORDER.size()
	if matches:
		for route_id in RouteData.ORDER:
			if not _situation_route_rows.has(route_id):
				matches = false
				break
	if matches:
		return
	for child in _situation_routes_box.get_children():
		_situation_routes_box.remove_child(child)
		child.queue_free()
	_situation_route_rows.clear()
	for route_id in RouteData.ORDER:
		_add_situation_route_row(route_id)


func _build_prep_window() -> void:
	_prep_panel = PanelContainer.new()
	_prep_panel.name = "PrepWindow"
	_prep_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.holo_sheet_box(UIStyle.HOLO, 12.0), 12, 8, 12, 9))
	_prep_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_prep_panel.anchor_left = 0.5
	_prep_panel.anchor_right = 0.5
	_prep_panel.anchor_top = 0.0
	_prep_panel.anchor_bottom = 0.0
	_prep_panel.offset_left = 0.0
	_prep_panel.offset_right = 0.0
	_prep_panel.offset_top = PREP_WINDOW_TOP
	_prep_panel.offset_bottom = PREP_WINDOW_TOP
	_prep_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prep_panel.grow_vertical = Control.GROW_DIRECTION_END
	_prep_panel.custom_minimum_size = Vector2(PREP_WINDOW_WIDTH, 0)
	_prep_panel.visible = false
	_root.add_child(_prep_panel)
	_blockers.append(_prep_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prep_panel.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var prep_icon := UIIcon.new("wave", UIStyle.HOLO, 11.0)
	prep_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(prep_icon)
	var eyebrow := UIStyle.eyebrow("Vorbereitung", UIStyle.HOLO_SOFT)
	eyebrow.add_theme_font_size_override("font_size", 10)
	eyebrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eyebrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(eyebrow)
	_prep_countdown = UIStyle.label("Start in 10.0 s", 11, UIStyle.HOLO_BRIGHT, 700)
	_prep_countdown.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_prep_countdown)

	_prep_title = UIStyle.label("Welle abgeschlossen", 14, UIStyle.TEXT_BRIGHT, 700, true)
	_prep_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_prep_title)

	_prep_summary = UIStyle.rich_label("", 11, UIStyle.TEXT_SOFT, 1)
	_prep_summary.fit_content = true
	_prep_summary.scroll_active = false
	_prep_summary.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.rich_label_sizes(_prep_summary, 11, 12)
	col.add_child(_prep_summary)

	var div := MarginContainer.new()
	div.add_theme_constant_override("margin_top", 3)
	div.add_theme_constant_override("margin_bottom", 2)
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	div.add_child(_make_h_divider(UIStyle.DIVIDER))
	col.add_child(div)

	_prep_next_title = UIStyle.label("", 12, UIStyle.WAVE, 700)
	_prep_next_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_prep_next_title)
	_prep_next_detail = UIStyle.label("", 10, UIStyle.TEXT, 400)
	_prep_next_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_prep_next_detail)
	_prep_routes = UIStyle.rich_label("", 10, UIStyle.TEXT_SOFT, 0)
	_prep_routes.fit_content = true
	_prep_routes.scroll_active = false
	_prep_routes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_prep_routes)
	_prep_specials = UIStyle.label("", 10, UIStyle.TEXT_SOFT, 400)
	_prep_specials.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_prep_specials)

	var button_margin := MarginContainer.new()
	button_margin.add_theme_constant_override("margin_top", 5)
	button_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(button_margin)
	_prep_start_button = _make_action_button("Nächste Welle starten", "wave", 30, 12)
	_prep_start_button.name = "PrepStartButton"
	_prep_start_button.focus_mode = Control.FOCUS_NONE
	_prep_start_button.pressed.connect(func() -> void: start_wave_pressed.emit())
	button_margin.add_child(_prep_start_button)

	_prep_hint = UIStyle.label("", 9, UIStyle.MUTED, 400)
	_prep_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prep_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_prep_hint)


## Zeigt das Vorbereitungsfenster nach einer abgeschlossenen Welle.
## summary: { wave, label, credits, lives, max_lives, kills }.
## next: wie von Game._build_wave_preview geliefert (wave, label, enemy_count,
## enemies_text, routes_text, routes_bbcode, specials_text, boss_text, start_bonus).
func show_prep_window(summary: Dictionary, next: Dictionary, countdown: float, autostart: bool) -> void:
	if _prep_panel == null:
		return
	var done_wave := int(summary.get("wave", 1))
	var done_label := str(summary.get("label", ""))
	var label_colon := (": " + done_label) if not done_label.is_empty() else ""
	var checkpoint_loaded := bool(summary.get("checkpoint_loaded", false))
	if checkpoint_loaded and done_wave <= 0:
		_prep_title.text = "Vorbereitung auf Welle 1"
	else:
		_prep_title.text = "Welle %d%s abgeschlossen" % [done_wave, label_colon]
	var credits := int(summary.get("credits", 0))
	var lives := int(summary.get("lives", 0))
	var max_lives := int(summary.get("max_lives", GameData.START_LIVES))
	var kills := int(summary.get("kills", 0))
	if checkpoint_loaded:
		_prep_summary_text = "Checkpoint geladen · Basis %d / %d Leben · Besiegte Gegner gesamt %d" % [lives, max_lives, kills]
		_prep_summary.text = "[color=#74e3b2][b]Checkpoint geladen[/b][/color]  ·  Basis [color=#ff8f9c]%d / %d Leben[/color]  ·  Besiegte Gegner gesamt [color=#8fe8ff]%d[/color]" % [lives, max_lives, kills]
	else:
		_prep_summary_text = "Abschlussbonus +%d Credits · Basis %d / %d Leben · Besiegte Gegner gesamt %d" % [credits, lives, max_lives, kills]
		_prep_summary.text = "[color=#f5d142][b]Abschlussbonus +%d Credits[/b][/color]  ·  Basis [color=#ff8f9c]%d / %d Leben[/color]  ·  Besiegte Gegner gesamt [color=#8fe8ff]%d[/color]" % [credits, lives, max_lives, kills]
	var next_wave := int(next.get("wave", done_wave + 1))
	var next_label := str(next.get("label", ""))
	var next_label_colon := (": " + next_label) if not next_label.is_empty() else ""
	_prep_next_title.text = "Nächste Welle %d%s" % [next_wave, next_label_colon]
	var enemies_text := str(next.get("enemies_text", ""))
	var boss_text := str(next.get("boss_text", ""))
	var detail_parts: Array[String] = []
	if not enemies_text.is_empty():
		detail_parts.append("Gegner: " + enemies_text)
	if not boss_text.is_empty():
		detail_parts.append(boss_text)
	_prep_next_detail.text = "\n".join(detail_parts)
	_prep_next_detail.visible = not detail_parts.is_empty()
	_prep_next_text = _prep_next_title.text + (("\n" + _prep_next_detail.text) if not _prep_next_detail.text.is_empty() else "")
	_prep_routes_text = str(next.get("routes_text", ""))
	var routes_bbcode := str(next.get("routes_bbcode", ""))
	_prep_routes.text = routes_bbcode
	_prep_routes.visible = not routes_bbcode.is_empty()
	var specials := str(next.get("specials_text", ""))
	_prep_specials_text = ("Besonderheiten: " + specials) if not specials.is_empty() else ""
	_prep_specials.text = _prep_specials_text
	_prep_specials.visible = not specials.is_empty()
	_prep_start_button.text = "Welle %d starten" % next_wave
	_prep_start_button.disabled = false
	_prep_panel.visible = true
	update_prep_countdown(countdown, autostart)
	# Läuft gerade ein Toast, neu starten: so landet er unter dem Panel statt darin
	# (ein laufender Tween würde die Position sonst wieder auf den alten Wert ziehen).
	if _toast != null and _toast.visible:
		toast(_toast_label.text)


## Aktualisiert Countdown/Hinweis im Vorbereitungsfenster (bei Autostart aus: manuell).
func update_prep_countdown(seconds: float, autostart: bool) -> void:
	if _prep_countdown == null:
		return
	_prep_autostart = autostart
	if autostart:
		_prep_countdown_text = "Start in %.1f s" % maxf(0.0, seconds)
		_prep_countdown.add_theme_color_override("font_color", UIStyle.HOLO_BRIGHT)
		_prep_hint.text = "Autostart aktiv · Knopf oder Leertaste startet die Welle sofort."
	else:
		_prep_countdown_text = "Manuell starten"
		_prep_countdown.add_theme_color_override("font_color", UIStyle.MUTED)
		_prep_hint.text = "Autostart aus · Welle jederzeit über den Knopf oder Leertaste starten."
	_prep_countdown.text = _prep_countdown_text


func hide_prep_window() -> void:
	if _prep_panel != null:
		_prep_panel.visible = false


func is_prep_window_visible() -> bool:
	return _prep_panel != null and _prep_panel.visible


func get_prep_panel() -> PanelContainer:
	return _prep_panel


func get_prep_title() -> String:
	return _prep_title.text if _prep_title != null else ""


func get_prep_summary_text() -> String:
	return _prep_summary_text


func get_prep_next_text() -> String:
	return _prep_next_text


func get_prep_routes_text() -> String:
	return _prep_routes_text


func get_prep_specials_text() -> String:
	return _prep_specials_text


func get_prep_countdown_text() -> String:
	return _prep_countdown_text


func get_prep_start_button() -> Button:
	return _prep_start_button


func get_prep_texts() -> Array[String]:
	var texts: Array[String] = []
	if _prep_panel == null:
		return texts
	for text in collect_label_texts(_prep_panel):
		texts.append(text)
	texts.append(_prep_summary_text)
	texts.append(_prep_routes_text)
	return texts


func _build_event_banner() -> void:
	_event_banner = PanelContainer.new()
	_event_banner.name = "EventBanner"
	_event_banner.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.holo_sheet_box(UIStyle.WARNING, 9.0), 10, 5, 10, 6))
	_event_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_event_banner.anchor_left = 0.5
	_event_banner.anchor_right = 0.5
	_event_banner.anchor_top = 0.0
	_event_banner.anchor_bottom = 0.0
	_event_banner.offset_left = 0.0
	_event_banner.offset_right = 0.0
	_event_banner.offset_top = 64.0
	_event_banner.offset_bottom = 64.0
	_event_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_event_banner.grow_vertical = Control.GROW_DIRECTION_END
	_event_banner.custom_minimum_size = Vector2(360, 0)
	_event_banner.visible = false
	_root.add_child(_event_banner)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_event_banner.add_child(row)
	_event_banner_icon = UIIcon.new("info", UIStyle.WARNING, 13.0)
	_event_banner_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_event_banner_icon)
	var text_col := VBoxContainer.new()
	text_col.add_theme_constant_override("separation", -1)
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text_col)
	_event_banner_title = UIStyle.label("", 11, UIStyle.TEXT_BRIGHT, 700, true)
	text_col.add_child(_event_banner_title)
	_event_banner_desc = UIStyle.label("", 10, UIStyle.TEXT_SOFT)
	_event_banner_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_col.add_child(_event_banner_desc)
	_event_banner_status = UIStyle.label("", 10, UIStyle.WARNING, 700)
	_event_banner_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_event_banner_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_event_banner_status)


## Zeigt das Ereignisbanner (Vorwarnung oder aktives Ereignis) mittig unter der Kommandozeile.
func show_event_banner(title: String, desc: String, status: String, accent: Color, icon: String = "info") -> void:
	if _event_banner == null:
		return
	_event_banner_accent = accent
	_event_banner.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.holo_sheet_box(accent, 9.0), 10, 5, 10, 6))
	_event_banner_icon.set_icon(icon, accent)
	_event_banner_title.text = title
	_event_banner_title.add_theme_color_override("font_color", accent.lerp(Color.WHITE, 0.35))
	_event_banner_desc.text = desc
	_event_banner_status.text = status
	_event_banner_status.add_theme_color_override("font_color", accent)
	_event_banner.visible = true
	_event_banner_visible_state = true
	_layout_top_badges.call_deferred()


func update_event_banner_status(status: String) -> void:
	if _event_banner_status == null:
		return
	if _event_banner_status.text != status:
		_event_banner_status.text = status


func hide_event_banner() -> void:
	if _event_banner != null:
		_event_banner.visible = false
		_event_banner_visible_state = false
		_layout_top_badges.call_deferred()


func is_event_banner_visible() -> bool:
	return _event_banner != null and _event_banner.visible


func get_event_banner_title() -> String:
	return _event_banner_title.text if _event_banner_title != null else ""


func get_event_banner_desc() -> String:
	return _event_banner_desc.text if _event_banner_desc != null else ""


func get_event_banner_status() -> String:
	return _event_banner_status.text if _event_banner_status != null else ""
