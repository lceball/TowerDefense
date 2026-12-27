extends TestCase
## Tests des neuen Ingame-UI/UX: Rucksack-Hover, Schließverzögerung, Einheitenauswahl,
## Platzierung, Trupp-Panel, Boss-Leiste, Endstatistiken und UI-Komponenten.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const TEST_SETTINGS_PATH := "user://test_ui_ux_overhaul_settings.cfg"
const FREE_POINT := Vector2(-15.0, 2.0)
const FREE_POINT_2 := Vector2(-12.0, 2.0)

var _game: Game = null


func before_each() -> void:
	OS.set_environment("EB_SETTINGS_PATH", TEST_SETTINGS_PATH)
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))
	_game = MAIN_SCENE.instantiate() as Game
	root.add_child(_game)


func after_each() -> void:
	if _game != null:
		root.remove_child(_game)
		_game.free()
		_game = null
	Engine.time_scale = 1.0
	Engine.max_fps = 0
	GameSettings.release_actions()
	OS.set_environment("EB_SETTINGS_PATH", "")
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))


func _begin_battle() -> void:
	_game.start_new_game()
	_game.main_menu.close_instant()
	_game.camera.snap_to_gameplay()


func _wait_ms(ms: int) -> void:
	var until := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < until:
		await tree.process_frame


func _frames(count: int) -> void:
	for i in count:
		await tree.process_frame


func _screen(point: Vector2) -> Vector2:
	return _game.camera.unproject_position(Vector3(point.x, 0.0, point.y))


func _mouse(index: int, pressed: bool, pos: Vector2) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = index as MouseButton
	event.pressed = pressed
	event.position = pos
	event.global_position = pos
	return event


func _key(keycode: int) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode as Key
	event.pressed = true
	return event


func _find_portrait(node: Node) -> UnitPortrait:
	if node is UnitPortrait:
		return node as UnitPortrait
	for child in node.get_children():
		var found := _find_portrait(child)
		if found != null:
			return found
	return null


func _tab_center(hud: HUD) -> Vector2:
	return hud.get_backpack_tab().get_global_rect().get_center()


func _open_with_pointer(hud: HUD) -> void:
	hud.debug_update_pointer(_tab_center(hud), Time.get_ticks_msec())
	await _wait_ms(280)


# --- Rucksack: geschlossen, Hover, Schließen --------------------------------------

func test_backpack_closed_state_is_compact_and_holds_all_four_units() -> void:
	_begin_battle()
	await _frames(2)
	var hud := _game.hud
	check_eq(hud.get_backpack_state(), "closed")
	check_eq(hud.get_backpack_state_history(), ["closed"])
	check(not hud.is_backpack_open())
	check(hud.get_backpack_tab().visible, "Öffnungssymbol ist sichtbar")
	check(not hud.get_backpack_panel().visible, "Einheitenpanel ist im Ruhezustand verborgen")
	var tab_rect := hud.get_backpack_tab().get_global_rect()
	check(tab_rect.size.x <= 74.0 and tab_rect.size.y <= 100.0, "geschlossener Rucksack bleibt kompakt")
	check(tab_rect.get_area() < 9000.0)
	var view_rect := hud._root.get_global_rect()
	check(tab_rect.position.x >= 8.0 and tab_rect.end.y <= view_rect.end.y - 8.0 + 0.5, "Rucksack sitzt am unteren linken Rand")
	check_eq(hud.get_blocker_rects().size(), 5, "geschlossen blockieren Docks, Einsatzlage und der kompakte Tab")
	check(hud.is_inside_tree())
	for type in ["clone_trooper", "clone_heavy", "ahsoka", "anakin"]:
		var card := hud.get_card(type)
		check(not card.is_visible_in_tree(), "%s ist im geschlossenen Rucksack verborgen" % type)
		check_not_null(_find_portrait(card), "%s besitzt ein Charakterporträt" % type)
	check(not hud.is_pointer_over_ui(Vector2(640.0, 360.0)), "Spielfeldmitte bleibt frei")
	# Alle Icons sind prozedurale Vektor-Icons, keine Unicode-Zeichen.
	for id in ["sound", "reset_view", "help", "pause"]:
		check_eq(hud.get_icon_kind(id), id)
		check_eq(hud.get_icon_button(id).text, "")
	check(hud.get_icon_button("settings") == null, "Einstellungsrad ist aus dem HUD entfernt")


func test_backpack_opens_on_hover_and_shows_four_units_with_real_data() -> void:
	_begin_battle()
	await _frames(2)
	var hud := _game.hud
	hud.debug_update_pointer(_tab_center(hud), Time.get_ticks_msec())
	check(hud.is_backpack_open(), "Hover über dem Symbol öffnet sofort")
	check(hud.get_backpack_panel().visible)
	check_eq(hud.get_backpack_state(), "open")
	check_eq(hud.get_backpack_close_delay_ms(), HUD.BACKPACK_CLOSE_DELAY_MS)
	check(hud.get_backpack_close_delay_ms() >= 150 and hud.get_backpack_close_delay_ms() <= 250, "Schließverzögerung 150–250 ms")
	await _wait_ms(280)
	var panel := hud.get_backpack_panel()
	check_almost_eq(panel.modulate.a, 1.0, 0.02, "Panel ist nach der Öffnung voll sichtbar")
	check_almost_eq(panel.position.x, HUD.BACKPACK_PANEL_X, 0.5, "Panel ist ausgefahren")
	check(panel.get_global_rect().size.x >= 500.0 and panel.get_global_rect().size.x <= 540.0, "Rucksack-Panel kompakt (516 px breit)")
	check(panel.get_global_rect().size.y >= 175.0 and panel.get_global_rect().size.y <= 205.0, "Rucksack-Panel kompakt (186 px hoch)")
	check_eq(hud.get_blocker_rects().size(), 6, "geöffneter Rucksack blockiert Panel und Tab")
	var expected_costs := {"clone_trooper": 60, "clone_heavy": 110, "ahsoka": 120, "anakin": 130}
	var tints: Array[Color] = []
	for type in ["clone_trooper", "clone_heavy", "ahsoka", "anakin"]:
		var card := hud.get_card(type)
		var def := GameData.tower(type)
		check(card.is_visible_in_tree(), "%s ist im geöffneten Rucksack sichtbar" % type)
		check_almost_eq(card.modulate.a, 1.0, 0.03, "%s ist nach der Öffnung eingeblendet" % type)
		check(has_text(card, str(def["name"])))
		check(has_text(card, "%d Credits" % expected_costs[type]))
		check(has_text(card, str(def["desc"])))
		check_eq(hud.get_card_affordability_text(type), "Bereit")
		var portrait := _find_portrait(card)
		check_not_null(portrait)
		check_eq(portrait.unit_type, type)
		tints.append(portrait.get_tint())
	for i in tints.size():
		for j in range(i + 1, tints.size()):
			check(tints[i] != tints[j], "Porträts der Einheiten sind unterscheidbar")
	check(not hud.is_pointer_over_ui(Vector2(640.0, 360.0)), "Rucksack blockiert die Spielfeldmitte nicht")


func test_hover_switch_from_tab_to_panel_never_closes_or_flickers() -> void:
	_begin_battle()
	await _frames(2)
	var hud := _game.hud
	await _open_with_pointer(hud)
	check(hud.is_backpack_open())
	var tab_rect := hud.get_backpack_tab().get_global_rect()
	var panel_rect := hud.get_backpack_panel().get_global_rect()
	var card_rect := hud.get_card("clone_trooper").get_global_rect()
	# Zwischen Tab und Panel liegt eine zusammenhängende Hover-Zone (inkl. 8-px-Toleranz).
	var gap_point := Vector2((tab_rect.end.x + panel_rect.position.x) * 0.5, panel_rect.get_center().y)
	check(hud._point_in_backpack_area(gap_point), "Lücke zwischen Tab und Panel gehört zum Hover-Bereich")
	hud.debug_update_pointer(gap_point, Time.get_ticks_msec())
	await _wait_ms(250)
	check(hud.is_backpack_open(), "Bewegung durch die Lücke schließt nicht")
	hud.debug_update_pointer(card_rect.get_center(), Time.get_ticks_msec())
	await _wait_ms(340)
	check(hud.is_backpack_open(), "Maus auf Einheitenkarte hält den Rucksack offen")
	check(not hud._backpack_closing)
	check_eq(hud.get_backpack_state(), "open")
	hud.debug_update_pointer(panel_rect.position + Vector2(24.0, 20.0), Time.get_ticks_msec())
	await _wait_ms(300)
	check(hud.is_backpack_open(), "Bewegung im Panel (Kopfbereich) hält den Rucksack offen")
	check_eq(hud.get_backpack_state_history(), ["closed", "open"], "kein Flattern zwischen offen und geschlossen")


func test_close_delay_cancels_on_reenter_and_closes_cleanly_after_leaving() -> void:
	_begin_battle()
	await _frames(2)
	var hud := _game.hud
	await _open_with_pointer(hud)
	var panel_center := hud.get_backpack_panel().get_global_rect().get_center()
	var world := Vector2(640.0, 360.0)
	# Verlassen: Schließen darf erst nach der Verzögerung beginnen.
	var leave_at := Time.get_ticks_msec()
	hud.debug_update_pointer(world, leave_at)
	check_eq(hud._backpack_close_at, leave_at + HUD.BACKPACK_CLOSE_DELAY_MS)
	check(hud.is_backpack_open())
	await _wait_ms(90)
	check(hud.is_backpack_open(), "vor Ablauf der Verzögerung bleibt der Rucksack offen")
	check(not hud._backpack_closing)
	# Wiedereintritt bricht das Schließen ab.
	hud.debug_update_pointer(panel_center, Time.get_ticks_msec())
	check_eq(hud._backpack_close_at, 0, "Wiedereintritt setzt den Schließtimer zurück")
	await _wait_ms(300)
	check(hud.is_backpack_open() and not hud._backpack_closing, "Rucksack bleibt nach Abbruch dauerhaft offen")
	check_eq(hud.get_backpack_state(), "open")
	# Erneut verlassen: nach Ablauf schließen, danach kompakt und blockfrei.
	hud.debug_update_pointer(world, Time.get_ticks_msec())
	await _wait_ms(110)
	check(hud.is_backpack_open(), "110 ms nach dem Verlassen noch offen")
	await _wait_ms(140)
	check(not hud.is_backpack_open(), "nach ~250 ms ist das Schließen gestartet")
	await _wait_ms(260)
	check(not hud.is_backpack_open())
	check(not hud._backpack_closing)
	check(not hud.get_backpack_panel().visible, "Panel ist nach dem Schließen verborgen")
	check_almost_eq(hud.get_backpack_panel().modulate.a, 1.0, 0.01, "Panel ist für das nächste Öffnen zurückgesetzt")
	check_eq(hud.get_backpack_state(), "closed")
	check_eq(hud.get_blocker_rects().size(), 5, "geschlossener Rucksack blockiert nur noch den Tab")
	check_eq(hud.get_backpack_state_history(), ["closed", "open", "closed"])
	# erneutes Öffnen funktioniert zuverlässig
	await _open_with_pointer(hud)
	check(hud.is_backpack_open())
	check_almost_eq(hud.get_backpack_panel().modulate.a, 1.0, 0.03)


# --- Rucksack: Auswahl, Credits, Platzierung --------------------------------------

func test_selecting_all_four_units_marks_card_and_activates_preview() -> void:
	_begin_battle()
	_game.economy.earn(430)
	await _frames(2)
	var hud := _game.hud
	await _open_with_pointer(hud)
	hud.debug_update_pointer(hud.get_backpack_panel().get_global_rect().get_center(), Time.get_ticks_msec())
	var preview := _game.get_placement_preview()
	for type in ["clone_trooper", "clone_heavy", "ahsoka", "anakin"]:
		hud.get_card(type).pressed.emit()
		check_eq(_game.get_build_type(), type, "%s wird per Karte ausgewählt" % type)
		check(hud.is_card_selected(type))
		check_eq(hud.get_card_affordability_text(type), "Aktiv")
		var check_icon: UIIcon = hud._card_nodes[type]["check_icon"]
		check(check_icon.visible, "Auswahl-Häkchen ist sichtbar")
		var border: GlassStyleBox = hud.get_card(type).get_theme_stylebox("normal") as GlassStyleBox
		check_eq(border.border_color, UIStyle.ACCENT, "ausgewählte Karte hat den Akzentrahmen")
		for other in ["clone_trooper", "clone_heavy", "ahsoka", "anakin"]:
			if other != type:
				check(not hud.is_card_selected(other), "nur %s ist markiert" % type)
		_game.update_placement_preview(_screen(FREE_POINT))
		check(preview.visible, "Platzierungsvorschau erscheint")
		check_eq(preview.get_preview_type(), type)
		check(preview.is_valid_state(), "freie Schneefläche ist gültig")
		check_eq(hud.get_backpack_state(), "placing")
		check(hud.is_backpack_open(), "Rucksack bleibt während der Auswahl offen")
		# zweiter Klick hebt die Auswahl wieder auf
		hud.get_card(type).pressed.emit()
		check_eq(_game.get_build_type(), "")
		check(not hud.is_card_selected(type))
		check_eq(hud.get_backpack_state(), "cancelled")
		check(not preview.visible, "Vorschau verschwindet beim Abwählen")
		check(hud.is_backpack_open(), "Rucksack bleibt bei Maus im Panel offen")
	# Hotkeys wählen dieselben vier Einheiten und öffnen den Rucksack.
	hud.clear_backpack_pointer_override()
	hud._close_backpack(true)
	await _frames(1)
	for pair in [[KEY_1, "clone_trooper"], [KEY_2, "clone_heavy"], [KEY_3, "ahsoka"], [KEY_4, "anakin"]]:
		_game._unhandled_input(_key(pair[0]))
		check_eq(_game.get_build_type(), pair[1], "Hotkey %s wählt %s" % [OS.get_keycode_string(pair[0]), pair[1]])
		check(hud.is_backpack_open(), "Auswahl per Hotkey öffnet den Rucksack")
		check(hud.is_card_selected(pair[1]))
		check_eq(hud.get_backpack_state(), "placing")
	_game._unhandled_input(_key(KEY_ESCAPE))
	check_eq(_game.get_build_type(), "")
	check_eq(hud.get_backpack_state(), "cancelled")
	var history := hud.get_backpack_state_history()
	check(history.has("unit_selected") and history.has("placing") and history.has("cancelled"))


func test_insufficient_credits_show_clear_feedback_and_never_overspend() -> void:
	_begin_battle()
	_game.economy.spend(_game.economy.resources - 20)
	await _frames(2)
	check_eq(_game.economy.resources, 20)
	var hud := _game.hud
	await _open_with_pointer(hud)
	check_eq(hud.get_card_affordability_text("clone_trooper"), "Fehlt 40")
	check_eq(hud.get_card_affordability_text("clone_heavy"), "Fehlt 90")
	check_eq(hud.get_card_affordability_text("ahsoka"), "Fehlt 100")
	check_eq(hud.get_card_affordability_text("anakin"), "Fehlt 110")
	for type in ["clone_trooper", "clone_heavy", "ahsoka", "anakin"]:
		check(not hud.get_card(type).disabled, "%s bleibt für die Rückmeldung anklickbar" % type)
		check_almost_eq(hud.get_card(type).modulate.a, 1.0, 0.01, "%s bleibt lesbar" % type)
		check(has_text(hud.get_card(type), "Fehlt"))
	hud.get_card("clone_trooper").pressed.emit()
	check_eq(_game.get_build_type(), "clone_trooper", "bestehendes Verhalten: Auswahl trotz Warnung möglich")
	check_eq(hud.get_toast_text(), "Nicht genug Credits für Klon-Soldat.")
	check_eq(hud.get_backpack_state(), "placing")
	check(hud.is_backpack_open(), "Auswahl hält den Rucksack sichtbar")
	check(not _game.place_tower_at(FREE_POINT, "clone_trooper"), "Bau scheitert an fehlenden Credits")
	_game.update_placement_preview(_screen(FREE_POINT))
	_game._handle_world_click(_screen(FREE_POINT))
	check_eq(_game.towers_root.get_child_count(), 0, "kein Turm gebaut")
	check_eq(_game.economy.resources, 20, "Credits bleiben unverändert")
	check_eq(hud.get_toast_text(), "Nicht genug Credits für Klon-Soldat.")
	check_eq(hud.get_credits_value(), "20")
	_game._unhandled_input(_key(KEY_ESCAPE))
	check_eq(_game.get_build_type(), "")
	check_eq(hud.get_backpack_state(), "cancelled")
	check_eq(hud.get_card_affordability_text("clone_trooper"), "Fehlt 40")


func test_placement_mode_cancel_with_right_click_and_escape_and_clean_close() -> void:
	_begin_battle()
	_game.economy.earn(300)
	await _frames(2)
	var hud := _game.hud
	await _open_with_pointer(hud)
	hud.debug_update_pointer(hud.get_card("clone_trooper").get_global_rect().get_center(), Time.get_ticks_msec())
	hud.get_card("clone_trooper").pressed.emit()
	check_eq(_game.get_build_type(), "clone_trooper")
	check(hud.is_backpack_open())
	# Maus verlässt den Rucksack in Richtung Spielfeld: Auswahl sperrt das Schließen.
	var world := Vector2(640.0, 360.0)
	hud.debug_update_pointer(world, Time.get_ticks_msec())
	await _wait_ms(320)
	check(hud.is_backpack_open(), "bei aktiver Auswahl schließt der Rucksack nicht")
	check_eq(hud.get_backpack_state(), "placing")
	check(not hud._backpack_closing)
	check(not hud.is_pointer_over_ui(world), "Spielfeld bleibt trotz offenem Rucksack bedienbar")
	# Rechtsklick im Spielfeld bricht die Platzierung ab.
	_game._unhandled_input(_mouse(MOUSE_BUTTON_RIGHT, true, world))
	_game._unhandled_input(_mouse(MOUSE_BUTTON_RIGHT, false, world))
	check_eq(_game.get_build_type(), "", "Rechtsklick hebt die Auswahl auf")
	check(not _game.get_placement_preview().visible)
	check_eq(hud.get_backpack_state(), "cancelled")
	check_eq(_game.towers_root.get_child_count(), 0)
	# Maus ist außerhalb: nach Verzögerung + Animation schließt der Rucksack.
	await _wait_ms(110)
	check(hud.is_backpack_open(), "Schließen beginnt nicht vor Ablauf der Verzögerung")
	await _wait_ms(150)
	check(not hud.is_backpack_open(), "nach der Verzögerung beginnt das Schließen")
	await _wait_ms(240)
	check_eq(hud.get_backpack_state(), "closed")
	check(not hud.get_backpack_panel().visible, "Rucksack ist nach dem Abbruch sauber geschlossen")
	check_eq(hud.get_blocker_rects().size(), 5)
	# Erneut auswählen und mit Escape abbrechen.
	hud.debug_update_pointer(_tab_center(hud), Time.get_ticks_msec())
	await _wait_ms(260)
	hud.get_card("ahsoka").pressed.emit()
	check_eq(_game.get_build_type(), "ahsoka")
	hud.debug_update_pointer(world, Time.get_ticks_msec())
	await _wait_ms(60)
	_game._unhandled_input(_key(KEY_ESCAPE))
	check_eq(_game.get_build_type(), "")
	check(not _game.get_placement_preview().visible)
	check_eq(hud.get_backpack_state(), "cancelled")
	await _wait_ms(420)
	check(not hud.is_backpack_open() and not hud.get_backpack_panel().visible)
	check_eq(hud.get_backpack_state(), "closed")
	check(_game.is_playing() and _game.get_build_type() == "", "normaler Spielmodus ist wieder aktiv")


func test_successful_placement_deducts_credits_keeps_lock_and_closes_when_selection_ends() -> void:
	_begin_battle()
	# Genau 60 Credits: nach dem Bau bleibt die Auswahl nicht erhalten (bestehendes Verhalten).
	_game.economy.spend(_game.economy.resources - 60)
	await _frames(2)
	var hud := _game.hud
	await _open_with_pointer(hud)
	hud.debug_update_pointer(hud.get_card("clone_trooper").get_global_rect().get_center(), Time.get_ticks_msec())
	hud.get_card("clone_trooper").pressed.emit()
	check_eq(_game.get_build_type(), "clone_trooper")
	hud.debug_update_pointer(Vector2(640.0, 360.0), Time.get_ticks_msec())
	_game.update_placement_preview(_screen(FREE_POINT))
	_game._handle_world_click(_screen(FREE_POINT))
	check_eq(_game.towers_root.get_child_count(), 1, "Klick im Spielfeld platziert die Einheit")
	var tower := _game.towers_root.get_child(0) as Tower
	check_eq(tower.get_type(), "clone_trooper")
	check_eq(_game.economy.resources, 0, "Platzierungskosten werden exakt abgezogen")
	check_eq(hud.get_credits_value(), "0")
	check_eq(hud.get_towers_value(), "1")
	check_eq(_game.get_build_type(), "", "unter 60 Credits wird die Auswahl aufgehoben")
	check(not hud.is_card_selected("clone_trooper"))
	check_eq(hud.get_backpack_state(), "placed", "erfolgreiche Platzierung ist ein eigener Zustand")
	check(hud.get_backpack_state_history().has("placed"))
	check(hud.is_backpack_open(), "Rucksack bleibt für die Platzierungsbestätigung kurz sichtbar")
	check_eq(hud.get_backpack_status_text(), "PLATZIERT", "Status-Pille zeigt die Platzierungsbestätigung")
	check(not _game.get_placement_preview().visible, "Vorschau verschwindet nach der Platzierung")
	check_eq(hud.get_card_affordability_text("clone_trooper"), "Fehlt 60")
	# Nach Verzögerung + Animation schließt der Rucksack, da die Maus im Spielfeld steht.
	await _wait_ms(420)
	check(not hud.is_backpack_open() and not hud.get_backpack_panel().visible)
	check_eq(hud.get_backpack_state(), "closed")
	check_eq(hud.get_blocker_rects().size(), 5)
	# Mit genug Credits bleibt der Platzierungsmodus nach dem Bau aktiv und der Rucksack offen.
	_game.economy.earn(300)
	await _frames(2)
	check_eq(hud.get_backpack_state(), "closed", "Guthabenänderung öffnet den Rucksack nicht von selbst")
	check(not hud.is_backpack_open())
	hud.debug_update_pointer(_tab_center(hud), Time.get_ticks_msec())
	await _wait_ms(260)
	hud.get_card("clone_heavy").pressed.emit()
	hud.debug_update_pointer(Vector2(640.0, 360.0), Time.get_ticks_msec())
	_game._handle_world_click(_screen(FREE_POINT_2))
	check_eq(_game.towers_root.get_child_count(), 2)
	check_eq(_game.economy.resources, 190, "110 Credits für den Klon-Schweren abgezogen")
	check_eq(_game.get_build_type(), "clone_heavy", "bei genug Credits bleibt die Auswahl aktiv")
	check_eq(hud.get_backpack_state(), "placed")
	check(hud.is_backpack_open())
	check_eq(hud.get_backpack_status_text(), "PLATZIERT · KLON-SCHWERER", "Bestätigung nennt die platzierte Einheit")
	await _wait_ms(520)
	check(hud.is_backpack_open(), "bei weiter aktiver Auswahl bleibt der Rucksack geöffnet")
	check_eq(hud.get_backpack_state(), "placing", "nach der Platzierungsbestätigung wieder Platzierungsmodus")
	check_eq(hud.get_backpack_status_text(), "AKTIV · KLON-SCHWERER", "danach zeigt die Pille wieder die aktive Auswahl")
	_game._unhandled_input(_key(KEY_ESCAPE))
	await _wait_ms(430)
	check_eq(hud.get_backpack_state(), "closed")
	check(not hud.get_backpack_panel().visible)


# --- Trupp-Panel, Boss, Endbildschirme ---------------------------------------------

func test_selected_unit_panel_shows_real_values_skill_tree_and_sell() -> void:
	_begin_battle()
	_game.economy.earn(300)
	await _frames(2)
	_game.hud.get_card("clone_trooper").pressed.emit()
	check(_game.place_tower_at(FREE_POINT, "clone_trooper"))
	var tower := _game.towers_root.get_child(0) as Tower
	_game._unhandled_input(_key(KEY_ESCAPE))
	_game.set_selected_tower(tower)
	await _frames(2)
	var hud := _game.hud
	check(hud._tower_active_box.visible, "aktives Trupp-Panel wird angezeigt")
	check(not hud._tower_idle_box.visible)
	check_eq(hud._tower_name_label.text, "Klon-Soldat")
	check_eq(hud.get_selected_tower_portrait_type(), "clone_trooper")
	check_eq(hud._tower_level_label.text, "★ Basisausführung · nur Skill Tree", "kein Credit-Upgrade-Stufenlabel mehr")
	check_eq(hud.get_tower_detail_value("Schaden"), "9", "Basisschaden ohne Skills")
	check_eq(hud.get_tower_detail_value("Reichweite"), "130", "Basisreichweite ohne Skills")
	check_eq(hud.get_tower_detail_value("Feuerrate"), "2.2 / s", "Basisfeuerrate ohne Skills")
	check_eq(hud.get_tower_detail_value("Abschüsse"), "0")
	check_eq(hud.get_tower_detail_value("Verkauf"), "+36")
	check_eq(hud.get_tower_detail_value("Leben"), "", "keine künstlichen Lebenspunkte")
	check(not has_text(hud._tower_active_box, "Leben"), "für Einheiten ohne HP wird kein Leben-Feld gezeigt")
	check(not has_text(hud._tower_active_box, "RW "), "keine alte Fließtext-Zeile im neuen Panel")
	check(not has_text(hud._tower_active_box, "Upgrade"), "kein Credit-Upgrade mehr im Trupp-Panel")
	check(not hud.has_method("get_upgrade_button"), "kein Upgrade-Knopf mehr im HUD")
	# Der Skill Tree ist der einzige Zugang zur Einheitenentwicklung.
	var skill_button := hud.get_skill_button()
	check_eq(skill_button.text, "SKILL TREE", "ohne Punkte kein Punktezähler")
	check(not skill_button.disabled)
	check_eq(hud.get_tower_skill_text(), "Level 1/10 · 0 / 60 XP · 0 Skillpunkte", "individueller Fortschritt im Panel")
	check_eq(hud.get_tower_spec_text(), "", "noch keine Spezialisierung")
	var sell_button := hud.get_sell_button()
	check_eq(sell_button.text, "Verkaufen (+36)")
	check(not sell_button.disabled)
	# Erfahrung sammeln: Levelaufstieg vergibt Skillpunkte, keine Credits.
	tower.add_xp(60.0)
	check_eq(tower.get_level(), 2)
	check_eq(_game.economy.resources, 440, "200 + 300 - 60; XP kosten keine Credits")
	check_eq(hud.get_toast_text(), "Klon-Soldat erreicht Level 2 – +1 Skillpunkt!")
	check_eq(hud.get_skill_button().text, "SKILL TREE · 1", "Schaltfläche zeigt verfügbare Skillpunkte")
	check_eq(hud.get_tower_skill_text(), "Level 2/10 · 0 / 90 XP · 1 Skillpunkt")
	check_eq(hud.get_tower_detail_value("Schaden"), "9", "Levelaufstieg allein ändert keine Werte")
	check_eq(hud.get_tower_detail_value("Reichweite"), "130")
	check_eq(hud.get_tower_detail_value("Verkauf"), "+36")
	# Skill Tree öffnen und einen Knoten freischalten: Werte ändern sich nur über Skills.
	hud.get_skill_button().pressed.emit()
	check(_game.is_skill_tree_open(), "Skill-Schaltfläche öffnet den Skill Tree")
	check_eq(_game.get_skill_tree_panel().get_tower(), tower, "Skill Tree gehört zur ausgewählten Einheit")
	_game._on_skill_unlock_requested("ct501_a1")
	_game.close_skill_tree()
	check(not _game.is_skill_tree_open())
	check_eq(tower.get_level(), 2, "Level bleibt die Charakterstufe")
	check_eq(_game.economy.resources, 440, "Skill-Freischaltung kostet keine Credits")
	check_eq(hud.get_skill_button().text, "SKILL TREE", "Punkt verbraucht")
	check_eq(hud.get_tower_skill_text(), "Level 2/10 · 0 / 90 XP · 0 Skillpunkte · Spezialisierung: Jägerblick")
	check_eq(hud.get_tower_spec_text(), "Spezialisierung: Jägerblick", "erster Zweigknoten zeigt die Spezialisierung")
	check_eq(hud.get_tower_detail_value("Schaden"), "9", "Schaden unverändert durch Reichweiten-Knoten")
	check_eq(hud.get_tower_detail_value("Reichweite"), "146", "Reichweite 130 × 1.12 aus Skill-Knoten")
	check_eq(hud.get_tower_detail_value("Feuerrate"), "2.3 / s", "Feuerrate 2.2 × 1.05 aus Skill-Knoten")
	check_eq(hud.get_tower_detail_value("Verkauf"), "+36")
	check_eq(hud.get_sell_button().text, "Verkaufen (+36)")
	# bestehende Verkaufslogik
	hud.get_sell_button().pressed.emit()
	check_eq(_game.towers_root.get_child_count(), 0)
	check(_game.get_selected_tower() == null)
	check(hud._tower_idle_box.visible)
	check(not hud._tower_active_box.visible)
	check(has_text(hud._tower_idle_box, HUD.TOWER_IDLE_TEXT))
	check_eq(_game.economy.resources, 476, "440 + 36 Verkaufswert (nur Basiskosten)")
	check(hud.get_skill_button().disabled and hud.get_sell_button().disabled)


func test_boss_bar_shows_name_live_damage_ghost_bar_and_hides_cleanly() -> void:
	_begin_battle()
	await _frames(2)
	var hud := _game.hud
	check(not hud.is_boss_bar_visible())
	hud.show_boss_bar("AT-AT · 3600 / 3600", 1.0)
	await _wait_ms(240)
	check(hud.is_boss_bar_visible())
	check_almost_eq(hud._boss_bar.modulate.a, 1.0, 0.03)
	check_eq(hud.get_boss_title_text(), "AT-AT · 3600 / 3600")
	check_eq(hud._boss_percent.text, "100 %")
	check_almost_eq(hud.get_boss_ratio(), 1.0, 0.001)
	check_almost_eq(hud.get_boss_ghost_ratio(), 1.0, 0.001)
	var bar_rect := hud._boss_bar.get_global_rect()
	check(bar_rect.size.x <= 620.0 and bar_rect.size.x >= 400.0, "Boss-Leiste nimmt nicht unnötig viel Platz ein")
	check_almost_eq(bar_rect.get_center().x, 640.0, 1.0, "Boss-Leiste ist zentriert")
	check(has_text(hud._boss_bar, "AT-AT"))
	# Schaden: Hauptbalken reagiert sofort, Schatten läuft nach, kurzer Impuls.
	hud.update_boss_bar("AT-AT · 2700 / 3600", 0.75)
	check_eq(hud._boss_percent.text, "75 %")
	check_almost_eq(hud.get_boss_ratio(), 0.75, 0.001, "Hauptbalken springt sofort auf den neuen Wert")
	check(hud._boss_flash.color.a > 0.1, "Schadensimpuls ist sichtbar")
	check(hud.get_boss_ghost_ratio() >= 0.99, "Schatten bleibt zunächst auf dem alten Wert")
	await _wait_ms(180)
	var ghost_mid := hud.get_boss_ghost_ratio()
	check(ghost_mid < 1.0 and ghost_mid > 0.75, "Schatten läuft flüssig nach")
	await _wait_ms(600)
	check_almost_eq(hud.get_boss_ghost_ratio(), 0.75, 0.01, "Schatten erreicht den neuen Wert")
	check(hud._boss_flash.color.a < 0.03, "Schadensimpuls klingt ab")
	check_almost_eq(hud.get_boss_ratio(), 0.75, 0.001)
	hud.hide_boss_bar()
	await _frames(2)
	check(not hud.is_boss_bar_visible())
	check(not hud._boss_bar.visible)
	check_almost_eq(hud.get_boss_ghost_ratio(), 0.0, 0.001)


func test_victory_and_defeat_screens_show_earned_credits_and_real_statistics() -> void:
	_begin_battle()
	_game.economy.earn(430)
	_game.hud.get_card("clone_trooper").pressed.emit()
	check(_game.place_tower_at(FREE_POINT, "clone_trooper"))
	var tower := _game.towers_root.get_child(0) as Tower
	_game._credit_kill(tower, 3)
	_game._unhandled_input(_key(KEY_ESCAPE))
	_game._finish_battle(true)
	await _wait_ms(380)
	var hud := _game.hud
	check(hud.is_end_overlay_visible(), "Sieg-Overlay ist sichtbar")
	check_almost_eq(hud._end_overlay.modulate.a, 1.0, 0.02)
	check_almost_eq(hud._end_panel.modulate.a, 1.0, 0.02)
	check_almost_eq(hud._end_panel.scale.x, 1.0, 0.01, "Endpanel ist voll eingeskaliert")
	check_eq(hud.get_end_title(), "Echo Base hält!")
	check(hud.get_end_text().contains("10 von 10 Wellen abgewehrt, 20 Leben übrig"))
	var texts := hud.get_end_stats_texts()
	check(texts.has("Wellen 10 / 10"))
	check(texts.has("Leben übrig 20"))
	check(texts.has("Erhaltene Credits +430"), "tatsächlich in der Schlacht erhaltene Credits")
	check(texts.has("Abschüsse 3"), "tatsächliche Abschüsse")
	check_eq(hud._end_stats_row.columns, 2, "Statistik-Chips stehen in einem 2er-Raster")
	check_not_null(hud._end_panel.get_theme_stylebox("panel") as GlassStyleBox)
	check(has_text(hud.get_end_primary_button(), "Neue Schlacht"))
	check(has_text(hud.get_end_menu_button(), "Hauptmenü"))
	check_not_null(hud._end_emblem_icon)
	check(hud.is_pointer_over_ui(Vector2(640.0, 360.0)), "End-Overlay blockiert Klicks auf die Spielwelt")
	# Neustart über den Endbildschirm setzt Statistik, Guthaben und HUD zurück.
	hud.get_end_primary_button().pressed.emit()
	await _frames(3)
	check(not hud.is_end_overlay_visible(), "Overlay verschwindet nach Neustart")
	check(_game.is_playing() and not _game.is_game_over())
	check_eq(_game.economy.resources, 200)
	check_eq(hud.get_credits_value(), "200")
	check_eq(_game.towers_root.get_child_count(), 0)
	check_eq(hud.get_wave_value(), "0 / 10")
	# Niederlage mit direkter Statistikprüfung.
	hud.show_end_overlay(false, 3, 0, {"credits_earned": 123, "kills": 7, "towers": 2})
	await _wait_ms(360)
	check(hud.is_end_overlay_visible())
	check_eq(hud.get_end_title(), "Echo Base gefallen")
	check_eq(hud.get_end_text(), "Die imperiale Armee hat den Eingang gestürmt. Du hast Welle 3 von 10 erreicht.")
	check(has_text(hud._end_eyebrow, "SCHLACHT VERLOREN"))
	var defeat_texts := hud.get_end_stats_texts()
	check(defeat_texts.has("Erreichte Welle 3 / 10"))
	check(defeat_texts.has("Erhaltene Credits +123"))
	check(defeat_texts.has("Abschüsse 7"))
	check(not defeat_texts.has("Türme im Einsatz 2"), "Abschüsse haben Vorrang vor der Turmzahl")
	# Sieg ohne Abschüsse zeigt stattdessen die eingesetzten Türme.
	hud.show_end_overlay(true, 10, 14, {"credits_earned": 0, "kills": 0, "towers": 2})
	await _frames(2)
	var tower_texts := hud.get_end_stats_texts()
	check(tower_texts.has("Erhaltene Credits +0"))
	check(tower_texts.has("Türme im Einsatz 2"))
	check(has_text(hud._end_eyebrow, "SCHLACHT GEWONNEN"))
	hud.get_end_menu_button().pressed.emit()
	await _frames(2)
	check(not hud.is_end_overlay_visible())
	check(_game.is_in_menu(), "Hauptmenü-Knopf führt zurück ins Menü")


# --- Runde 2: Einstellungsrad entfernt, Rucksack angeheftet/abgebrochen, Führung --------

func test_settings_gear_is_gone_and_settings_open_from_pause_menu() -> void:
	_begin_battle()
	await _frames(2)
	var hud := _game.hud
	check(hud.get_icon_button("settings") == null, "Einstellungsrad ist aus dem HUD entfernt")
	for id in ["sound", "reset_view", "pause", "help"]:
		check_not_null(hud.get_icon_button(id), "%s-Knopf bleibt erhalten" % id)
	check(hud.get_icon_button("pause").tooltip_text.contains("Einstellungen"), "Pause-Knopf nennt die Einstellungen")
	check(not _game.settings_panel.is_open())
	hud.get_icon_button("pause").pressed.emit()
	await _frames(2)
	check(_game.is_pause_menu_open(), "Pause-Knopf öffnet das Pausenmenü")
	_game.pause_menu.get_button("settings").pressed.emit()
	await _frames(2)
	check(_game.settings_panel.is_open(), "Einstellungen öffnen sich über das Pausenmenü")
	check(_game.is_paused_for_settings())
	_game.settings_panel.press_cancel()
	await _frames(2)
	check(not _game.settings_panel.is_open())
	check(_game.is_playing() and is_equal_approx(Engine.time_scale, 1.0), "nach Zurück läuft die Schlacht weiter")
	check(not _game.is_pause_menu_open())


func test_backpack_can_be_pinned_has_cancel_button_and_guidance() -> void:
	_begin_battle()
	await _frames(2)
	var hud := _game.hud
	var world := Vector2(640.0, 360.0)
	# Hover öffnet; Status-Pille, Hinweiszeile und Kopfknopf erklären den Zustand.
	await _open_with_pointer(hud)
	check(hud.is_backpack_open() and not hud.is_backpack_pinned())
	check_eq(hud.get_backpack_status_text(), "BEREIT · EINHEIT WÄHLEN")
	check(hud.is_backpack_hint_visible(), "Hinweiszeile ist im offenen Rucksack sichtbar")
	check(hud.get_backpack_hint_text().contains("freie Schneefläche"))
	var action := hud.get_backpack_action_button()
	check_not_null(action)
	check(action.visible and action.text == "Schließen", "Kopfknopf heißt ohne Auswahl Schließen")
	# Klick auf den Tab heftet an: Der Rucksack bleibt offen, auch wenn die Maus ihn verlässt.
	hud.get_backpack_tab_button().pressed.emit()
	check(hud.is_backpack_pinned(), "Klick auf den Tab heftet den Rucksack an")
	check_eq(hud.get_backpack_status_text(), "ANGEHEFTET · BLEIBT OFFEN")
	hud.debug_update_pointer(world, Time.get_ticks_msec())
	await _wait_ms(HUD.BACKPACK_CLOSE_DELAY_MS + 260)
	check(hud.is_backpack_open() and not hud._backpack_closing, "angehefteter Rucksack bleibt offen")
	check_eq(hud.get_backpack_state(), "open")
	# „Schließen“ schließt sofort und öffnet nicht wieder, solange die Maus im Panelbereich steht.
	var panel_point := hud.get_backpack_panel().get_global_rect().get_center()
	hud.debug_update_pointer(panel_point, Time.get_ticks_msec())
	await _wait_ms(40)
	action.pressed.emit()
	await _wait_ms(360)
	check(not hud.is_backpack_open() and not hud.is_backpack_pinned())
	check(not hud.get_backpack_panel().visible, "Schließen-Knopf schließt das Panel")
	check(not action.visible, "Kopfknopf verschwindet mit dem Panel")
	check_eq(hud.get_blocker_rects().size(), 5)
	hud.debug_update_pointer(panel_point + Vector2(40.0, 10.0), Time.get_ticks_msec())
	await _wait_ms(240)
	check(not hud.is_backpack_open(), "Hover im alten Panelbereich öffnet nach Schließen nicht sofort wieder")
	hud.debug_update_pointer(world, Time.get_ticks_msec())
	await _wait_ms(80)
	hud.debug_update_pointer(_tab_center(hud), Time.get_ticks_msec())
	check(hud.is_backpack_open() and not hud.is_backpack_pinned(), "nach Verlassen öffnet Hover wieder")
	# Auswahl: Kopfknopf wird zu „Abbrechen“ und hebt die Auswahl auf.
	hud.debug_update_pointer(hud.get_card("clone_trooper").get_global_rect().get_center(), Time.get_ticks_msec())
	hud.get_card("clone_trooper").pressed.emit()
	check_eq(_game.get_build_type(), "clone_trooper")
	check(hud.is_backpack_open())
	check_eq(hud.get_backpack_status_text(), "AKTIV · KLON-SOLDAT")
	check(hud.get_backpack_hint_text().contains("Esc oder Rechtsklick"))
	check(action.visible and action.text == "Abbrechen", "bei Auswahl heißt der Kopfknopf Abbrechen")
	action.pressed.emit()
	check_eq(_game.get_build_type(), "", "Abbrechen-Knopf hebt die Auswahl auf")
	check(not _game.get_placement_preview().visible, "Vorschau verschwindet beim Abbrechen")
	check_eq(hud.get_backpack_state(), "cancelled")
	check_eq(hud.get_backpack_status_text(), "AUSWAHL AUFGEHOBEN")
	check(hud.is_backpack_open(), "Rucksack bleibt offen, solange die Maus im Panel steht")
	# Anheften, auswählen, aus dem Spielfeld abbrechen: angeheftet bleibt er offen.
	hud.get_backpack_tab_button().pressed.emit()
	check(hud.is_backpack_pinned())
	hud.get_card("ahsoka").pressed.emit()
	check_eq(_game.get_build_type(), "ahsoka")
	check(action.visible and action.text == "Abbrechen")
	hud.debug_update_pointer(world, Time.get_ticks_msec())
	action.pressed.emit()
	check_eq(_game.get_build_type(), "")
	await _wait_ms(HUD.BACKPACK_CLOSE_DELAY_MS + 260)
	check(hud.is_backpack_open() and hud.is_backpack_pinned(), "angeheftet bleibt nach Abbrechen offen")
	# Zweiter Klick auf den Tab löst die Anheftung; mit Maus im Panel bleibt er offen, danach schließt er.
	hud.debug_update_pointer(_tab_center(hud), Time.get_ticks_msec())
	hud.get_backpack_tab_button().pressed.emit()
	check(not hud.is_backpack_pinned())
	hud.debug_update_pointer(world, Time.get_ticks_msec())
	await _wait_ms(HUD.BACKPACK_CLOSE_DELAY_MS + 300)
	check(not hud.is_backpack_open() and not hud.get_backpack_panel().visible)
	check_eq(hud.get_backpack_state(), "closed")


func test_hud_guidance_layout_cards_and_compact_idle_trupp_panel() -> void:
	_begin_battle()
	await _frames(2)
	var hud := _game.hud
	# Leerzustand des Trupp-Panels: keine toten Skill-Tree-/Verkaufen-Knöpfe, kompaktere Fläche.
	check(not hud._tower_buttons_box.visible, "im Leerzustand sind Skill Tree/Verkaufen ausgeblendet")
	check(hud._tower_idle_box.visible and hud._tower_dock.get_global_rect().size.y <= 120.0, "Leerzustand bleibt kompakt")
	check_eq(hud._tower_hint.text, "Turm anklicken")
	# Rucksack und Hilfe gleichzeitig offen: keine Überlappung (auch im 720er-Raster).
	hud.set_backpack_pointer_override(_tab_center(hud))
	hud._open_backpack(true)
	hud.set_help_visible(true)
	await _frames(3)
	check(hud.get_backpack_panel().visible and hud.is_help_visible(), "Rucksack-Panel und Hilfe sind gleichzeitig sichtbar")
	var panel_rect := hud.get_backpack_panel().get_global_rect()
	var help_rect := hud._help_panel.get_global_rect()
	check(not help_rect.intersects(panel_rect), "Hilfe-Panel und offener Rucksack überlappen nicht")
	check(hud._help_panel.offset_top + help_rect.size.y <= 720.0 - 12.0 - HUD.BACKPACK_ROOT_H + HUD.BACKPACK_PANEL_Y, "Hilfe-Panel endet oberhalb des Rucksack-Panels (Raster 720)")
	var view_end := hud._root.get_global_rect().end
	check(panel_rect.end.x <= view_end.x - 8.0 and panel_rect.end.y <= view_end.y - 8.0, "Rucksack-Panel bleibt mit Rand im Fenster")
	# Karten: größere Beschreibung und Kosten, Inhalt passt in jede Karte und ins Panel.
	for type in ["clone_trooper", "clone_heavy", "ahsoka", "anakin"]:
		var card := hud.get_card(type)
		check_eq(card.custom_minimum_size, Vector2(HUD.BACKPACK_CARD_W, HUD.BACKPACK_CARD_H))
		check(HUD.BACKPACK_CARD_W >= 108.0 and HUD.BACKPACK_CARD_W <= 124.0, "Karten sind kompakt (118 px breit)")
		check(HUD.BACKPACK_CARD_H >= 112.0 and HUD.BACKPACK_CARD_H <= 130.0, "Karten sind kompakt (122 px hoch)")
		var desc: Label = hud._card_nodes[type]["desc_label"]
		check_eq(desc.get_theme_font_size("font_size"), 10, "%s: Beschreibung 10 px" % type)
		var cost: Label = hud._card_nodes[type]["cost_label"]
		check_eq(cost.get_theme_font_size("font_size"), 12, "%s: Kosten 12 px" % type)
		var card_rect := card.get_global_rect()
		for child in card.get_children():
			if child is MarginContainer:
				var content_rect: Rect2 = (child as Control).get_global_rect()
				check(content_rect.position.x >= card_rect.position.x - 0.5 and content_rect.end.x <= card_rect.end.x + 0.5, "%s: Inhalt läuft nicht seitlich aus der Karte" % type)
				check(content_rect.position.y >= card_rect.position.y - 0.5 and content_rect.end.y <= card_rect.end.y + 0.5, "%s: Inhalt läuft nicht unten aus der Karte" % type)
		check(card_rect.position.x >= panel_rect.position.x and card_rect.end.x <= panel_rect.end.x + 0.5, "%s: Karte bleibt im Panel" % type)
		check(card_rect.position.y >= panel_rect.position.y and card_rect.end.y <= panel_rect.end.y + 0.5, "%s: Karte bleibt vertikal im Panel" % type)
	# Hilfe-Text nennt den neuen Weg zu den Einstellungen und die Rucksack-Bedienung.
	check(hud.get_help_text().contains("Pausenmenü"), "Hilfe nennt das Pausenmenü")
	check(hud.get_help_text().contains("heftet ihn an"), "Hilfe erklärt das Anheften des Rucksacks")
	check(hud.get_help_text().contains("Abbrechen"), "Hilfe nennt den Abbrechen-Knopf")
	hud.set_help_visible(false)
	# Turm auswählen: Skill Tree und Verkaufen erscheinen; Abwählen blendet sie wieder aus.
	_game.economy.earn(300)
	hud.get_card("clone_trooper").pressed.emit()
	check(_game.place_tower_at(FREE_POINT, "clone_trooper"))
	var tower := _game.towers_root.get_child(0) as Tower
	_game.set_selected_tower(tower)
	await _frames(2)
	check(hud._tower_buttons_box.visible, "mit ausgewähltem Turm erscheinen Skill Tree und Verkaufen")
	check(hud.get_skill_button().visible and not hud.get_skill_button().disabled, "Skill-Tree-Schaltfläche ist zugänglich")
	check(not has_text(hud._tower_buttons_box, "Upgrade"), "kein Upgrade-Knopf im Panel")
	check(not hud._tower_idle_box.visible and hud._tower_active_box.visible, "mit ausgewähltem Turm ist die aktive Ansicht sichtbar")
	_game.set_selected_tower(null)
	await _frames(2)
	check(not hud._tower_buttons_box.visible and hud._tower_idle_box.visible, "nach Abwählen verschwinden die Knöpfe wieder")


# --- Wellensteuerung, Tempo, Autostart, Komponenten --------------------------------

func test_wave_speed_and_autostart_controls_in_new_layout() -> void:
	_begin_battle()
	await _frames(2)
	var hud := _game.hud
	check_eq(hud.get_wave_name_text(), "Welle 1 · Aufklärung")
	check(has_text(hud._wave_dock, "Aufklärung"))
	check(hud.get_wave_button().pressed.get_connections().size() > 0)
	hud.get_wave_button().pressed.emit()
	check(_game.wave_manager.is_wave_active(), "Welle startet über den neuen Wellenbutton")
	await _frames(2)
	check(hud.get_wave_button().disabled, "Wellenbutton ist während der Welle gesperrt")
	check(has_text(hud._wave_dock, "Läuft"), "Wellenstatus zeigt 'Läuft'")
	check(hud._wave_bar.visible, "Wellenfortschritt ist sichtbar")
	for speed in [2, 3, 4, 1]:
		hud.get_speed_button(speed).pressed.emit()
		check_eq(hud.get_speed(), speed)
		check_almost_eq(Engine.time_scale, float(speed), 0.001)
		var active_box: GlassStyleBox = hud.get_speed_button(speed).get_theme_stylebox("normal") as GlassStyleBox
		check_eq(active_box.border_color, UIStyle.holo_segment_box(true, false).border_color, "%d× ist aktiv hervorgehoben" % speed)
		check_eq(active_box.fill_top, UIStyle.holo_segment_box(true, false).fill_top)
		for other in [1, 2, 3, 4]:
			if other != speed:
				var other_box: GlassStyleBox = hud.get_speed_button(other).get_theme_stylebox("normal") as GlassStyleBox
				check_eq(other_box.fill_top, UIStyle.holo_segment_box(false, false).fill_top, "%d× ist nicht aktiv" % other)
	check(hud.get_autostart_button().pressed.get_connections().size() > 0)
	hud.get_autostart_button().pressed.emit()
	check(_game.is_autostart(), "Autostart lässt sich über den neuen Button aktivieren")
	check(hud.is_autostart_on())
	check_eq(hud._auto_state_label.text, "Ein")
	check(hud._auto_check_icon.visible)
	var auto_on_box: GlassStyleBox = hud.get_autostart_button().get_theme_stylebox("normal") as GlassStyleBox
	check_eq(auto_on_box.border_color, UIStyle.AUTO_ON_BORDER)
	hud.get_autostart_button().pressed.emit()
	check(not _game.is_autostart())
	check(not hud.is_autostart_on())
	check_eq(hud._auto_state_label.text, "Aus")
	check(not hud._auto_check_icon.visible)
	check_eq((hud.get_autostart_button().get_theme_stylebox("normal") as GlassStyleBox).border_color, UIStyle.SPEED_BORDER)


func test_ui_components_draw_without_errors_and_use_new_design_styles() -> void:
	_begin_battle()
	await _frames(2)
	var holder := Control.new()
	holder.theme = UIStyle.build_theme()
	root.add_child(holder)
	for kind in ["backpack", "credits", "lives", "wave", "enemy", "towers", "sound", "sound_off", "reset_view", "pause", "help", "settings", "skill", "sell", "autostart", "speed", "check", "star", "close", "squad", "boss", "clock", "info", "chevron_right"]:
		var icon := UIIcon.new(kind, UIStyle.HOLO, 20.0)
		holder.add_child(icon)
		check_eq(icon.custom_minimum_size, Vector2(20.0, 20.0))
		check_eq(icon.kind, kind)
	for type in ["clone_trooper", "clone_heavy", "ahsoka", "anakin"]:
		var portrait := UnitPortrait.new(type, 56.0)
		holder.add_child(portrait)
		check_eq(portrait.unit_type, type)
		check(portrait.get_tint().a > 0.5)
	await _frames(2)
	holder.queue_free()
	var panel_box := UIStyle.hud_panel_box(UIStyle.HOLO)
	check(panel_box.chamfer > 0.0, "Sci-Fi-Panels nutzen abgeschrägte Ecken")
	check(panel_box.chamfer_mask != 0)
	check_not_null(UIStyle.holo_button_box("primary", true, false, false) as GlassStyleBox)
	check_not_null(UIStyle.holo_button_box("wave", false, false, true) as GlassStyleBox)
	check_not_null(UIStyle.holo_button_box("skill", false, true, false) as GlassStyleBox)
	check_not_null(UIStyle.holo_button_box("danger", true, false, false) as GlassStyleBox)
	check_not_null(UIStyle.holo_button_box("ghost", true, false, true) as GlassStyleBox)
	check_not_null(UIStyle.unit_card_box(UIStyle.HOLO, true, true, false) as GlassStyleBox)
	check_not_null(UIStyle.end_stat_box(UIStyle.SUCCESS_BRIGHT) as GlassStyleBox)
	check_not_null(UIStyle.holo_sheet_box(UIStyle.ACCENT, 22.0) as GlassStyleBox)
	check_not_null(UIStyle.holo_boss_box() as GlassStyleBox)
	check_eq(UIStyle.AUTO_ON_BORDER, (UIStyle.autostart_button_box(true, false) as GlassStyleBox).border_color)
	check_eq(UIStyle.SPEED_BORDER, (UIStyle.autostart_button_box(false, false) as GlassStyleBox).border_color)
	check_eq(UIStyle.HOLO, (UIStyle.holo_segment_box(true, false) as GlassStyleBox).border_color)
	# Pause-, Hilfe- und Boss-Flächen im HUD nutzen die neuen Stile.
	check(_game.hud._backpack_tab.get_theme_stylebox("panel") is GlassStyleBox)
	check(_game.hud._backpack_panel.get_theme_stylebox("panel") is GlassStyleBox)
	check(_game.hud._tower_dock.get_theme_stylebox("panel") is GlassStyleBox)
	check((_game.hud._tower_dock.get_theme_stylebox("panel") as GlassStyleBox).chamfer > 0.0)
