extends TestCase
## Tests der Planeten- und Kartenauswahl nach „Spiel starten“: sechs Planeten (nur Hoth frei),
## pro Planet sechs Karten (nur Echo Base frei), Schlösser auf allen gesperrten Einträgen,
## Start der Schlacht über Hoth → Echo Base sowie Zurück- und Esc-Verhalten.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const CAMPAIGN_SCRIPT := preload("res://scripts/ui/campaign_screen.gd")
const TEST_SETTINGS_PATH := "user://test_campaign_screen_settings.cfg"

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
	GameSettings.release_actions()
	OS.set_environment("EB_SETTINGS_PATH", "")
	if FileAccess.file_exists(TEST_SETTINGS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_PATH))


func _key(keycode: int) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode as Key
	event.pressed = true
	return event


func _open_campaign() -> void:
	_game.main_menu.get_button("start").pressed.emit()


func test_start_button_opens_planet_selection_with_five_locks() -> void:
	check(_game.is_in_menu())
	_open_campaign()
	check(_game.is_in_menu(), "Planetenauswahl bleibt im Menü")
	check(_game.is_campaign_open())
	check(_game.campaign_screen.is_open())
	check_eq(_game.campaign_screen.get_stage(), "planets")
	check(not _game.main_menu.is_open(), "Hauptmenü tritt hinter die Auswahl zurück")
	check(_game.main_menu.is_closing(), "Hauptmenü blendet weich aus")
	check(_game.get_space_backdrop().visible, "Weltraum bleibt im Hintergrund sichtbar")
	check(not _game.hud.visible)
	check(not _game.is_playing())
	var cards: Dictionary = _game.campaign_screen.get_planet_cards()
	check_eq(cards.size(), 6, "sechs Planeten zur Auswahl")
	check(not (cards["hoth"] as Button).disabled, "Hoth ist freigeschaltet")
	check((cards["hoth"] as Button).find_child("Padlock", true, false) == null, "Hoth trägt kein Schloss")
	check_not_null((cards["hoth"] as Button).find_child("Image", true, false))
	var locked := 0
	for id in cards:
		var card := cards[id] as Button
		if id == "hoth":
			continue
		check(card.disabled, "%s ist gesperrt" % id)
		check_not_null(card.find_child("Padlock", true, false), "%s trägt ein Schloss" % id)
		var locked_image := card.find_child("Image", true, false) as TextureRect
		check(locked_image != null and locked_image.modulate.r < 0.8, "%s ist abgedunkelt" % id)
		locked += 1
	check_eq(locked, 5, "fünf gesperrte Planeten")
	for id in ["tatooine", "dagobah", "bespin", "mustafar", "endor"]:
		check(cards.has(id), "Planet %s ist in der Auswahl" % id)


func test_locked_planet_cannot_be_selected() -> void:
	_open_campaign()
	var screen = _game.campaign_screen
	var seen: Array = []
	screen.planet_selected.connect(func(planet_id: String) -> void: seen.append(planet_id))
	(screen.get_planet_card("tatooine") as Button).pressed.emit()
	check_eq(screen.get_stage(), "planets", "gesperrter Planet öffnet keine Kartenauswahl")
	check_eq(screen.get_selected_planet(), "")
	check_eq(seen.size(), 0, "gesperrter Planet löst kein Signal aus")
	check(_game.is_campaign_open() and not _game.is_playing())


func test_hoth_opens_map_selection_with_five_locks() -> void:
	_open_campaign()
	var screen = _game.campaign_screen
	var seen: Array = []
	screen.planet_selected.connect(func(planet_id: String) -> void: seen.append(planet_id))
	screen.get_planet_card("hoth").pressed.emit()
	check_eq(seen, ["hoth"])
	check_eq(screen.get_stage(), "maps")
	check_eq(screen.get_selected_planet(), "hoth")
	check(not _game.is_playing(), "Kartenauswahl startet noch keine Schlacht")
	check(_game.is_in_menu())
	check_eq(screen.get_planet_cards().size(), 0, "Planetenkarten sind ausgeblendet")
	var maps: Dictionary = screen.get_map_cards()
	check_eq(maps.size(), 6, "sechs Karten auf Hoth")
	var echo_base := maps["echo_base"] as Button
	check(not echo_base.disabled, "Echo Base ist freigeschaltet")
	check(echo_base.find_child("Padlock", true, false) == null, "Echo Base trägt kein Schloss")
	check_not_null(echo_base.find_child("Image", true, false))
	var locked := 0
	for id in maps:
		var card := maps[id] as Button
		if id == "echo_base":
			continue
		check(card.disabled, "%s ist gesperrt" % id)
		check_not_null(card.find_child("Padlock", true, false), "%s trägt ein Schloss" % id)
		locked += 1
	check_eq(locked, 5, "fünf gesperrte Karten")
	for id in ["eiswind_kamm", "wampa_hoehlen", "gletscherspalte", "atat_korridor", "nordlicht_plateau"]:
		check(maps.has(id), "Karte %s ist in der Auswahl" % id)
	(maps["wampa_hoehlen"] as Button).pressed.emit()
	check(_game.is_in_menu() and not _game.is_playing(), "gesperrte Karte startet keine Schlacht")


func test_echo_base_starts_battle_and_closes_selection() -> void:
	_open_campaign()
	var screen = _game.campaign_screen
	var seen: Array = []
	screen.map_selected.connect(func(planet_id: String, map_id: String) -> void: seen.append("%s/%s" % [planet_id, map_id]))
	screen.get_planet_card("hoth").pressed.emit()
	screen.get_map_card("echo_base").pressed.emit()
	check_eq(seen, ["hoth/echo_base"])
	check(_game.is_playing(), "Hoth / Echo Base startet die Schlacht")
	check(_game.hud.visible)
	check(not screen.is_open())
	check(not _game.is_campaign_open())
	check(not _game.get_space_backdrop().visible)
	check_eq(_game.economy.resources, 200)
	check_eq(_game.economy.lives, 20)
	_game.camera.complete_transition()
	check(not _game.camera.is_transitioning())


func test_back_button_and_escape_step_back_through_selection() -> void:
	_open_campaign()
	var screen = _game.campaign_screen
	screen.get_planet_card("hoth").pressed.emit()
	check_eq(screen.get_stage(), "maps")
	# Esc in der Kartenauswahl: zurück zu den Planeten.
	screen._unhandled_input(_key(KEY_ESCAPE))
	check_eq(screen.get_stage(), "planets")
	check_eq(screen.get_selected_planet(), "")
	check(screen.is_open() and not _game.is_playing())
	check_not_null(screen.get_planet_card("hoth"), "Planetenkarten sind wieder da")
	# Zurück-Knopf in der Planetenauswahl: zurück ins Hauptmenü.
	screen.get_back_button().pressed.emit()
	check(not screen.is_open())
	check(not _game.is_campaign_open())
	check(_game.main_menu.is_open(), "Hauptmenü erscheint wieder")
	check(_game.is_in_menu() and not _game.is_playing())
	# Erneuter Start öffnet wieder die Planetenauswahl.
	_open_campaign()
	check(screen.is_open())
	check_eq(screen.get_stage(), "planets")
	# Esc in der Planetenauswahl führt ebenfalls ins Hauptmenü.
	screen._unhandled_input(_key(KEY_ESCAPE))
	check(not screen.is_open())
	check(_game.main_menu.is_open())
	check(_game.is_in_menu())


func test_planets_have_distinct_procedural_images() -> void:
	for map_def in CAMPAIGN_SCRIPT.HOTH_MAPS:
		if str(map_def["id"]) != "echo_base":
			check(str(map_def.get("subtitle", "")) != "Gesperrt", "gesperrte Karte beschreibt kurz ihren Inhalt")
	var hoth := CAMPAIGN_SCRIPT.planet_texture("ice", 11)
	var tatooine := CAMPAIGN_SCRIPT.planet_texture("desert", 23)
	var mustafar := CAMPAIGN_SCRIPT.planet_texture("lava", 53)
	check_not_null(hoth)
	check_eq(hoth.get_width(), 120)
	check(hoth.get_image().get_pixel(45, 60) != tatooine.get_image().get_pixel(45, 60), "Planetenbilder unterscheiden sich")
	check(hoth.get_image().get_pixel(45, 60) != mustafar.get_image().get_pixel(45, 60), "Vulkanplanet unterscheidet sich von Hoth")
	var echo_tex := CAMPAIGN_SCRIPT.map_texture(CAMPAIGN_SCRIPT.HOTH_MAPS[0], "ice", GameData.tower_color("clone_trooper"))
	var locked_tex := CAMPAIGN_SCRIPT.map_texture(CAMPAIGN_SCRIPT.HOTH_MAPS[1], "ice", GameData.tower_color("clone_trooper"))
	check_not_null(echo_tex)
	check(echo_tex.get_image().get_pixel(10, 10) != locked_tex.get_image().get_pixel(10, 10), "Kartenvorschauen unterscheiden sich")


func test_campaign_layers_keep_settings_and_help_on_top() -> void:
	_open_campaign()
	var screen = _game.campaign_screen
	check(screen.layer > _game.main_menu.layer, "Auswahl liegt über dem Hauptmenü")
	check(screen.layer < _game.settings_panel.layer, "Einstellungen liegen über der Auswahl")
	check(screen.layer < _game.guide_panel.layer, "Hilfe liegt über der Auswahl")
	check(_game.get_node("CampaignScreen") == screen)
	# Solange die Auswahl offen ist, öffnet der Startknopf sie nicht doppelt.
	_game._open_campaign()
	check_eq(screen.get_stage(), "planets")
	# Ein neues Spiel schließt die Auswahl sofort.
	_game.start_new_game()
	check(not screen.is_open() and _game.is_playing())
