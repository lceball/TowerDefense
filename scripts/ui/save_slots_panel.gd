class_name SaveSlotsPanel
extends CanvasLayer
## Speicherplatz-Auswahl im Stil der Hologramm-/Sci-Fi-Menüs: drei unabhängige
## Kampagnen-Spielstände mit Übersicht, Fortsetzen, neuer Kampagne, Löschen
## (mit Sicherheitsabfrage) und Wiederherstellung aus einer Sicherung.
##
## Die Dateiverwaltung liegt vollständig beim SaveManager; das Panel zeigt nur an,
## fragt nach und sendet continue_requested / new_campaign_requested an das Spiel.

signal continue_requested(slot_id: int)
signal new_campaign_requested(slot_id: int)
signal close_requested

const PANEL_MAX_WIDTH := 1600.0

var _manager: SaveManager = null
var _active_slot: int = 0
var _open: bool = false
var _root: Control
var _margin: MarginContainer
var _panel: PanelContainer
var _cards_row: HBoxContainer
var _banner: PanelContainer
var _banner_label: Label
var _banner_ok: bool = true
var _back_button: Button
var _confirm: ConfirmDialog = null
var _cards: Dictionary = {}
var _slot_buttons: Dictionary = {}
var _pending: Dictionary = {}
var _tween: Tween = null


func _ready() -> void:
	layer = 65
	_build()
	_confirm = ConfirmDialog.new()
	_confirm.name = "SlotConfirm"
	add_child(_confirm)
	_confirm.confirmed.connect(_on_confirmed)
	_root.visible = false


# --- Öffentliche API ------------------------------------------------------------------

func open(manager: SaveManager, active_slot: int = 0, message: String = "", ok: bool = true, animated: bool = true) -> void:
	if manager == null:
		return
	_manager = manager
	_active_slot = active_slot
	_open = true
	refresh()
	set_banner(message, ok)
	_root.visible = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if animated and is_inside_tree():
		_root.modulate.a = 0.0
		_panel.scale = Vector2(0.97, 0.97)
		_panel.pivot_offset = _panel.size * 0.5
		_tween = create_tween()
		_tween.set_ignore_time_scale(true)
		_tween.set_parallel(true)
		_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tween.tween_property(_root, "modulate:a", 1.0, 0.18)
		_tween.tween_property(_panel, "scale", Vector2.ONE, 0.24)
	else:
		_root.modulate.a = 1.0
		_panel.scale = Vector2.ONE
	_focus_default.call_deferred()


func close() -> void:
	if _confirm != null and _confirm.is_open():
		_confirm.close()
	_pending.clear()
	_open = false
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_root.visible = false
	_root.modulate.a = 1.0
	_panel.scale = Vector2.ONE


func is_open() -> bool:
	return _open


func get_card(slot_id: int) -> PanelContainer:
	return _cards.get(slot_id, null)


func get_slot_button(slot_id: int, action: String) -> Button:
	var buttons: Dictionary = _slot_buttons.get(slot_id, {})
	return buttons.get(action, null)


func get_confirm() -> ConfirmDialog:
	return _confirm


func get_back_button() -> Button:
	return _back_button


func get_cards_row() -> HBoxContainer:
	return _cards_row


func get_banner_text() -> String:
	return _banner_label.text if _banner_label != null else ""


func is_banner_visible() -> bool:
	return _banner != null and _banner.visible


func set_banner(text: String, ok: bool = true) -> void:
	if _banner == null or _banner_label == null:
		return
	_banner_ok = ok
	_banner.visible = not text.is_empty()
	if text.is_empty():
		return
	var accent := UIStyle.SUCCESS_BRIGHT if ok else UIStyle.DANGER_BRIGHT
	_banner.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.make_box(
		Color(0.03, 0.07, 0.11, 0.88), Color(0.015, 0.035, 0.06, 0.9), Color(accent.r, accent.g, accent.b, 0.42), 0.0, 1.0), 12, 7, 12, 7))
	_banner_label.text = text
	_banner_label.add_theme_color_override("font_color", UIStyle.TEXT_BRIGHT if ok else UIStyle.DANGER_TEXT)


## Baut alle drei Karten neu aus den tatsächlichen Speicherdaten auf.
func refresh() -> void:
	if _manager == null or _cards_row == null:
		return
	for child in _cards_row.get_children():
		# Erst lösen, dann freigeben: Ein Button, dessen pressed-Signal gerade läuft
		# (z. B. Sicherung wiederherstellen), darf nicht mitten in der Emission sterben.
		_cards_row.remove_child(child)
		child.queue_free()
	_cards.clear()
	_slot_buttons.clear()
	for slot_id in range(1, SaveManager.SLOT_COUNT + 1):
		var card := _build_card(slot_id)
		_cards_row.add_child(card)
		_cards[slot_id] = card
	_layout()
	panel_resized_pivot()


func panel_resized_pivot() -> void:
	if _panel != null:
		_panel.pivot_offset = _panel.size * 0.5


# --- Aufbau ---------------------------------------------------------------------------

func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UIStyle.build_theme()
	add_child(_root)
	_root.resized.connect(_layout)

	var gradient_tex := GradientTexture2D.new()
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	gradient.colors = PackedColorArray([
		Color(0.012, 0.035, 0.07, 0.90),
		Color(0.01, 0.028, 0.055, 0.93),
		Color(0.004, 0.014, 0.03, 0.97),
	])
	gradient_tex.gradient = gradient
	gradient_tex.width = 256
	gradient_tex.height = 256
	gradient_tex.fill = GradientTexture2D.FILL_RADIAL
	gradient_tex.fill_from = Vector2(0.42, 0.32)
	gradient_tex.fill_to = Vector2(1.0, 1.0)
	var backdrop := TextureRect.new()
	backdrop.name = "Backdrop"
	backdrop.texture = gradient_tex
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(backdrop)

	# Feine Scanlinien wie im Hauptmenü, sehr dezent.
	var scan := ColorRect.new()
	scan.name = "ScanShade"
	scan.color = Color(0.03, 0.08, 0.14, 0.14)
	scan.set_anchors_preset(Control.PRESET_FULL_RECT)
	scan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(scan)

	_margin = MarginContainer.new()
	_margin.name = "Margin"
	_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_margin)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_margin.add_child(center)

	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.holo_sheet_box(UIStyle.EMBER, 18.0), 26, 20, 26, 18))
	_panel.resized.connect(panel_resized_pivot)
	center.add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	_panel.add_child(col)

	# Kopfzeile.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var accent_bar := ColorRect.new()
	accent_bar.color = UIStyle.EMBER
	accent_bar.custom_minimum_size = Vector2(3, 44)
	accent_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(accent_bar)
	var title_box := VBoxContainer.new()
	title_box.add_theme_constant_override("separation", -2)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(title_box)
	var eyebrow := UIStyle.eyebrow("Kampagnenverwaltung · Sektor Hoth", UIStyle.HOLO_SOFT)
	eyebrow.add_theme_font_size_override("font_size", 10)
	title_box.add_child(eyebrow)
	var title := UIStyle.label("Speicherplätze", 30, UIStyle.TEXT_BRIGHT, 700, true)
	title.add_theme_constant_override("line_spacing", -6)
	title_box.add_child(title)
	var subtitle := UIStyle.label("Drei unabhängige Kampagnen · Fortschritt, Medaillen, Rekorde und Einheiten-Checkpoints", 11, UIStyle.TEXT_SOFT)
	subtitle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(subtitle)
	_back_button = _make_button("Zurück", "ghost", 36, 12)
	_back_button.name = "SlotsBack"
	_back_button.custom_minimum_size = Vector2(120, 36)
	_back_button.pressed.connect(func() -> void: close_requested.emit())
	head.add_child(_back_button)

	var top_divider := ColorRect.new()
	top_divider.color = Color(0.62, 0.82, 1.0, 0.16)
	top_divider.custom_minimum_size = Vector2(0, 1)
	top_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top_divider)

	# Meldungsleiste (Erfolg / Fehler / Ladefehler mit Sicherungshinweis).
	_banner = PanelContainer.new()
	_banner.name = "Banner"
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.visible = false
	_banner_label = UIStyle.label("", 11, UIStyle.TEXT_BRIGHT, 600)
	_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner.add_child(_banner_label)
	col.add_child(_banner)

	_cards_row = HBoxContainer.new()
	_cards_row.name = "Cards"
	_cards_row.add_theme_constant_override("separation", 16)
	_cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_cards_row)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(foot)
	var foot_tick := ColorRect.new()
	foot_tick.color = Color(UIStyle.ICE.r, UIStyle.ICE.g, UIStyle.ICE.b, 0.72)
	foot_tick.custom_minimum_size = Vector2(10, 2)
	foot_tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(foot_tick)
	var foot_label := UIStyle.label("Autosave nach jeder Welle · Manuelles Speichern im Pausenmenü · Überschreiben und Löschen nur mit Bestätigung", 10, Color(0.62, 0.75, 0.88, 0.82))
	foot_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(foot_label)
	var foot_hint := UIStyle.label("Esc · Zurück", 10, UIStyle.FOOTER_TEXT)
	foot.add_child(foot_hint)


func _layout() -> void:
	if _margin == null or _root == null:
		return
	var w := _root.size.x
	var h := _root.size.y
	if w <= 0.0 or h <= 0.0:
		return
	var margin_x := clampf(w * 0.045, 20.0, 90.0)
	var margin_y := clampf(h * 0.045, 18.0, 54.0)
	_margin.add_theme_constant_override("margin_left", int(margin_x))
	_margin.add_theme_constant_override("margin_right", int(margin_x))
	_margin.add_theme_constant_override("margin_top", int(margin_y))
	_margin.add_theme_constant_override("margin_bottom", int(margin_y))
	if _panel != null:
		_panel.custom_minimum_size = Vector2(minf(PANEL_MAX_WIDTH, maxf(360.0, w - margin_x * 2.0)), 0.0)


func _build_card(slot_id: int) -> PanelContainer:
	var info: Dictionary = _manager.slot_info(slot_id)
	var occupied := bool(info.get("occupied", false))
	var corrupt := bool(info.get("corrupt", false))
	var backup := bool(info.get("backup_available", false))
	var is_active := slot_id == _active_slot and occupied
	var accent := UIStyle.ICE
	if corrupt:
		accent = UIStyle.DANGER_BRIGHT
	elif is_active:
		accent = UIStyle.EMBER
	elif occupied:
		accent = UIStyle.SUCCESS_BRIGHT
	elif not backup:
		accent = Color(0.44, 0.55, 0.68)

	var card := PanelContainer.new()
	card.name = "SlotCard_%d" % slot_id
	card.custom_minimum_size = Vector2(360, 430)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.holo_sheet_box(accent, 14.0), 16, 14, 16, 14))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	card.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	var tick := ColorRect.new()
	tick.color = accent
	tick.custom_minimum_size = Vector2(3, 14)
	tick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(tick)
	var slot_title := UIStyle.label("SPEICHERPLATZ %02d" % slot_id, 11, UIStyle.TEXT, 700, false, true, 1.8)
	slot_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(slot_title)
	var status_text := "LEER"
	if corrupt:
		status_text = "BESCHÄDIGT"
	elif occupied and is_active:
		status_text = "AKTIV"
	elif occupied:
		status_text = "BEREIT"
	elif backup:
		status_text = "SICHERUNG"
	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.tag_box(accent, true), 8, 2, 8, 2))
	chip.add_child(UIStyle.label(status_text, 9, accent.lightened(0.18), 700, false, true, 0.8))
	head.add_child(chip)

	var headline := ""
	if corrupt:
		headline = "Spielstand beschädigt"
	elif occupied:
		headline = str(info.get("campaign_status", "Kampagne"))
	elif backup:
		headline = "Sicherung verfügbar"
	else:
		headline = "Nicht belegt"
	var title_label := UIStyle.label(headline, 18, UIStyle.TEXT_BRIGHT, 600)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.custom_minimum_size.x = 280.0
	col.add_child(title_label)
	var rule := ColorRect.new()
	rule.color = Color(accent.r, accent.g, accent.b, 0.28)
	rule.custom_minimum_size = Vector2(0, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(rule)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 5)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(body)

	if occupied:
		_add_info_row(body, "Planet", "%s · Eiswelt" % str(info.get("planet_name", "Hoth")), UIStyle.ICE)
		_add_info_row(body, "Letzte Mission", str(info.get("last_level_name", "–")), UIStyle.TEXT_BRIGHT)
		_add_info_row(body, "Fortschritt", "Abgeschlossen %d / %d · %d %%" % [
			int(info.get("completed_levels", 0)), int(info.get("total_levels", 6)), int(info.get("progress_pct", 0))], UIStyle.HOLO_BRIGHT)
		var bar := _make_progress_bar(float(info.get("progress_pct", 0)), accent)
		body.add_child(bar)
		var tier := str(info.get("best_medal_tier", ""))
		var medal_text := "Noch keine Medaille"
		if not tier.is_empty():
			medal_text = "%s · %d Medaillen" % [CampaignProgress.medal_display_name(tier), int(info.get("medals_total", 0))]
		_add_info_row(body, "Beste Stufe", medal_text, _tier_color(tier))
		_add_info_row(body, "Spielzeit", format_playtime(float(info.get("playtime_seconds", 0.0))), UIStyle.TEXT_BRIGHT)
		_add_info_row(body, "Gespeichert", format_save_date(str(info.get("last_saved_at", ""))), UIStyle.TEXT_SOFT)
		if bool(info.get("has_checkpoint", false)):
			var cp_row := PanelContainer.new()
			cp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cp_row.add_theme_stylebox_override("panel", UIStyle.padded(UIStyle.make_box(
				Color(0.05, 0.11, 0.17, 0.78), Color(0.02, 0.05, 0.08, 0.8), Color(UIStyle.SUCCESS_BRIGHT.r, UIStyle.SUCCESS_BRIGHT.g, UIStyle.SUCCESS_BRIGHT.b, 0.36), 0.0, 1.0), 8, 5, 8, 5))
			var cp_box := VBoxContainer.new()
			cp_box.add_theme_constant_override("separation", 1)
			cp_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cp_row.add_child(cp_box)
			cp_box.add_child(UIStyle.label("SICHERER CHECKPOINT", 9, UIStyle.SUCCESS_BRIGHT, 700, false, true, 1.0))
			var cp_wave := int(info.get("checkpoint_wave", 0))
			var cp_text := "Welle %d abgeschlossen · bereit für Welle %d" % [cp_wave, cp_wave + 1]
			var cp_label := UIStyle.label(_shorten(str(info.get("checkpoint_level_name", "")), 26) + " · " + cp_text, 10, UIStyle.TEXT, 500)
			cp_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cp_label.custom_minimum_size.x = 280.0
			cp_box.add_child(cp_label)
			body.add_child(cp_row)
	elif corrupt:
		var msg := str(info.get("message", "Spielstand konnte nicht geladen werden."))
		var error_label := UIStyle.label(msg, 12, UIStyle.DANGER_TEXT, 600)
		error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		error_label.custom_minimum_size.x = 280.0
		body.add_child(error_label)
		var hint_text := "Eine gültige Sicherung ist vorhanden und kann wiederhergestellt werden." if backup else "Es ist keine Sicherung vorhanden. Der beschädigte Platz kann gelöscht werden."
		var hint_label := UIStyle.label(hint_text, 11, UIStyle.TEXT_SOFT)
		hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint_label.custom_minimum_size.x = 280.0
		body.add_child(hint_label)
	elif backup:
		var gap_label := UIStyle.label("Die aktuelle Spielstanddatei fehlt. Eine Sicherung des letzten Stands ist vorhanden.", 12, UIStyle.TEXT_SOFT)
		gap_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		gap_label.custom_minimum_size.x = 280.0
		body.add_child(gap_label)
	else:
		var empty_label := UIStyle.label("Keine Kampagne vorhanden. Starte eine neue Kampagne auf diesem Speicherplatz.", 12, UIStyle.TEXT_SOFT)
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_label.custom_minimum_size.x = 280.0
		body.add_child(empty_label)
		var tip_label := UIStyle.label("Jeder Speicherplatz besitzt eigenen Fortschritt, eigene Medaillen, Rekorde und sichere Checkpoints zwischen den Wellen.", 11, Color(0.56, 0.68, 0.80, 0.82))
		tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip_label.custom_minimum_size.x = 280.0
		body.add_child(tip_label)

	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	col.add_child(actions)
	var buttons := {}
	if corrupt:
		if backup:
			var restore_btn := _make_button("Sicherung wiederherstellen", "signal", 38, 12)
			restore_btn.name = "Slot%d_Restore" % slot_id
			restore_btn.pressed.connect(func() -> void: _restore_backup(slot_id))
			actions.add_child(restore_btn)
			buttons["restore"] = restore_btn
		var new_corrupt_btn := _make_button("Neue Kampagne starten", "ghost", 34, 12)
		new_corrupt_btn.name = "Slot%d_New" % slot_id
		new_corrupt_btn.pressed.connect(func() -> void: _request_new(slot_id))
		actions.add_child(new_corrupt_btn)
		buttons["new"] = new_corrupt_btn
		var delete_corrupt_btn := _make_button("Beschädigten Platz löschen", "danger", 32, 11)
		delete_corrupt_btn.name = "Slot%d_Delete" % slot_id
		delete_corrupt_btn.pressed.connect(func() -> void: _request_delete(slot_id))
		actions.add_child(delete_corrupt_btn)
		buttons["delete"] = delete_corrupt_btn
	elif occupied:
		var continue_btn := _make_button("Fortsetzen", "signal", 40, 13)
		continue_btn.name = "Slot%d_Continue" % slot_id
		continue_btn.pressed.connect(func() -> void: continue_requested.emit(slot_id))
		actions.add_child(continue_btn)
		buttons["continue"] = continue_btn
		var new_btn := _make_button("Neue Kampagne", "ghost", 34, 12)
		new_btn.name = "Slot%d_New" % slot_id
		new_btn.pressed.connect(func() -> void: _request_new(slot_id))
		actions.add_child(new_btn)
		buttons["new"] = new_btn
		var delete_btn := _make_button("Löschen", "danger", 32, 11)
		delete_btn.name = "Slot%d_Delete" % slot_id
		delete_btn.pressed.connect(func() -> void: _request_delete(slot_id))
		actions.add_child(delete_btn)
		buttons["delete"] = delete_btn
	else:
		if backup:
			var restore_only_btn := _make_button("Sicherung wiederherstellen", "signal", 40, 13)
			restore_only_btn.name = "Slot%d_Restore" % slot_id
			restore_only_btn.pressed.connect(func() -> void: _restore_backup(slot_id))
			actions.add_child(restore_only_btn)
			buttons["restore"] = restore_only_btn
		var new_empty_btn := _make_button("Neue Kampagne starten", "signal" if not backup else "ghost", 40 if not backup else 34, 13 if not backup else 12)
		new_empty_btn.name = "Slot%d_New" % slot_id
		new_empty_btn.pressed.connect(func() -> void: _request_new(slot_id))
		actions.add_child(new_empty_btn)
		buttons["new"] = new_empty_btn
		if backup:
			var delete_backup_btn := _make_button("Platz löschen", "danger", 32, 11)
			delete_backup_btn.name = "Slot%d_Delete" % slot_id
			delete_backup_btn.pressed.connect(func() -> void: _request_delete(slot_id))
			actions.add_child(delete_backup_btn)
			buttons["delete"] = delete_backup_btn
	_slot_buttons[slot_id] = buttons
	return card


func _add_info_row(parent: VBoxContainer, caption: String, value: String, value_color: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var cap := UIStyle.label(caption, 10, Color(0.58, 0.70, 0.82, 0.90), 500)
	cap.custom_minimum_size = Vector2(98, 0)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cap)
	var val := UIStyle.label(value, 12, value_color, 600)
	val.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	val.custom_minimum_size.x = 200.0
	val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(val)


func _make_progress_bar(percent: float, accent: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = clampf(percent, 0.0, 100.0)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 7)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.04, 0.09, 0.14, 0.92)
	bg.border_color = Color(0.52, 0.70, 0.86, 0.18)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(2)
	var fill := StyleBoxFlat.new()
	fill.bg_color = accent
	fill.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	return bar


func _make_button(text: String, kind: String, min_height: int = 36, font_size: int = 12) -> Button:
	var text_color := UIStyle.TEXT
	var icon_color := UIStyle.ICE
	var box_kind := "ghost"
	match kind:
		"signal":
			text_color = UIStyle.SIGNAL_INK
			icon_color = UIStyle.SIGNAL_INK
			box_kind = "signal"
		"danger":
			text_color = Color("#ffe1e4")
			icon_color = Color("#ffb0b8")
			box_kind = "danger"
		_:
			text_color = UIStyle.TEXT
			icon_color = UIStyle.ICE
			box_kind = "ghost"
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(0, min_height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	var top_pad := maxi(4, int((min_height - font_size - 8) * 0.5))
	UIStyle.apply_button(button,
		UIStyle.padded(UIStyle.command_button_box(box_kind), 14, top_pad, 14, top_pad),
		UIStyle.padded(UIStyle.command_button_box(box_kind, true), 14, top_pad, 14, top_pad),
		UIStyle.padded(UIStyle.command_button_box(box_kind, true), 14, top_pad, 14, top_pad),
		UIStyle.padded(UIStyle.command_button_box(box_kind, false, true), 14, top_pad, 14, top_pad),
		text_color, font_size, 700 if kind == "signal" else 600, false, null, null, text_color, 2.5)
	UIStyle.attach_motion(button, 1.012, 0.98)
	return button


# --- Aktionen und Sicherheitsabfragen -------------------------------------------------

func _request_new(slot_id: int) -> void:
	if _manager == null:
		return
	var info := _manager.slot_info(slot_id)
	if bool(info.get("occupied", false)) or bool(info.get("corrupt", false)) or bool(info.get("backup_available", false)):
		_pending = {"action": "new", "slot": slot_id}
		var title := "Neue Kampagne auf Speicherplatz %d starten?" % slot_id
		var text := "Der vorhandene Spielstand auf Speicherplatz %d wird dauerhaft überschrieben. Fortschritt, Medaillen, Rekorde und der aktive Checkpoint gehen verloren." % slot_id
		if bool(info.get("corrupt", false)):
			text = "Der beschädigte Spielstand auf Speicherplatz %d wird durch eine neue Kampagne ersetzt." % slot_id
		if _confirm != null:
			_confirm.open(title, text, "Überschreiben & starten")
		return
	new_campaign_requested.emit(slot_id)


func _request_delete(slot_id: int) -> void:
	_pending = {"action": "delete", "slot": slot_id}
	if _confirm != null:
		_confirm.open("Spielstand löschen?", "Speicherplatz %d wird mit Sicherung und aktivem Checkpoint endgültig gelöscht. Dies kann nicht rückgängig gemacht werden." % slot_id, "Endgültig löschen")


func _on_confirmed() -> void:
	if _pending.is_empty() or _manager == null:
		return
	var action := str(_pending.get("action", ""))
	var slot_id := int(_pending.get("slot", 0))
	_pending.clear()
	if action == "new":
		new_campaign_requested.emit(slot_id)
	elif action == "delete":
		var res := _manager.delete_slot(slot_id)
		refresh()
		set_banner("Spielstand auf Speicherplatz %d gelöscht." % slot_id if bool(res.get("ok", false)) else str(res.get("message", "Löschen fehlgeschlagen.")), bool(res.get("ok", false)))


func _restore_backup(slot_id: int) -> void:
	if _manager == null:
		return
	var res := _manager.restore_backup(slot_id)
	refresh()
	set_banner("Sicherung wiederhergestellt – Speicherplatz %d ist wieder spielbar." % slot_id if bool(res.get("ok", false)) else str(res.get("message", "Sicherung konnte nicht wiederhergestellt werden.")), bool(res.get("ok", false)))


func _focus_default() -> void:
	if not _open or not is_inside_tree():
		return
	for slot_id in range(1, SaveManager.SLOT_COUNT + 1):
		var btn := get_slot_button(slot_id, "continue")
		if btn != null and not btn.disabled:
			btn.grab_focus()
			return
	var back := get_back_button()
	if back != null:
		back.grab_focus()


func _input(event: InputEvent) -> void:
	if not _open or not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo or key.keycode != KEY_ESCAPE:
		return
	if _confirm != null and _confirm.is_open():
		return
	get_viewport().set_input_as_handled()
	close_requested.emit()


# --- Formatierung ---------------------------------------------------------------------

static func format_playtime(seconds: float) -> String:
	var total := int(maxf(0.0, seconds))
	return "%02d:%02d:%02d" % [total / 3600, (total / 60) % 60, total % 60]


static func format_save_date(raw: String) -> String:
	if raw.is_empty():
		return "–"
	var date_part := raw.get_slice(" ", 0)
	var time_part := raw.get_slice(" ", 1) if raw.contains(" ") else ""
	var parts := date_part.split("-")
	if parts.size() == 3 and parts[0].is_valid_int() and parts[1].is_valid_int() and parts[2].is_valid_int():
		var hm := time_part.substr(0, 5) if time_part.length() >= 5 else time_part
		return "%s.%s.%s · %s" % [parts[2], parts[1], parts[0], hm] if not hm.is_empty() else "%s.%s.%s" % [parts[2], parts[1], parts[0]]
	return raw


static func _shorten(text: String, max_len: int) -> String:
	if text.length() <= max_len:
		return text
	return text.substr(0, maxi(1, max_len - 1)).strip_edges() + "…"


static func _tier_color(tier: String) -> Color:
	match tier:
		"gold": return Color(1.0, 0.84, 0.36)
		"silver": return Color(0.80, 0.87, 0.94)
		"bronze": return Color(0.80, 0.56, 0.32)
	return Color(0.56, 0.68, 0.80)
