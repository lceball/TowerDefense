extends TestCase
## Tests der Planeten- und Kartenauswahl nach „Spiel starten“: Es werden ausschließlich
## vorhandene spielbare Inhalte angezeigt (Hoth mit Echo Base), keine gesperrten Karten
## oder Platzhalter. Start der Schlacht über Hoth → Echo Base sowie Zurück- und Esc-Verhalten.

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


func test_start_button_opens_planet_selection_with_only_playable_content() -> void:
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
	check_eq(cards.size(), 1, "nur der vorhandene Planet wird angezeigt")
	check(cards.has("hoth"))
	var hoth := cards["hoth"] as Button
	check_not_null(hoth)
	check(not hoth.disabled, "Hoth ist spielbar")
	check(hoth.find_child("Padlock", true, false) == null, "kein Schloss auf Hoth")
	check_not_null(hoth.find_child("Image", true, false))
	check(has_text(hoth, "HOTH"))
	check(has_text(hoth, "Eiswelt"))
	check(has_text(hoth, "VERFÜGBAR"))
	for id in cards:
		check(not (cards[id] as Button).disabled, "%s ist anklickbar" % id)
		check((cards[id] as Button).find_child("Padlock", true, false) == null, "%s trägt kein Schloss" % id)
	check_eq(_game.campaign_screen._grid.get_child_count(), 1, "keine weiteren Planetenkarten im Raster")
	check(not _game.campaign_screen._subtitle.text.contains("freigeschaltet"), "kein Hinweis auf spätere Freischaltungen")
	check_eq(_game.campaign_screen._count_label.text, "1 von 1 Planeten verfügbar")


func test_unknown_planet_cannot_be_selected() -> void:
	_open_campaign()
	var screen = _game.campaign_screen
	var seen: Array = []
	screen.planet_selected.connect(func(planet_id: String) -> void: seen.append(planet_id))
	check_null(screen.get_planet_card("tatooine"), "nicht vorhandener Planet hat keine Karte")
	screen._on_planet_pressed("tatooine")
	check_eq(screen.get_stage(), "planets", "unbekannter Planet öffnet keine Kartenauswahl")
	check_eq(screen.get_selected_planet(), "")
	check_eq(seen.size(), 0, "unbekannter Planet löst kein Signal aus")
	check(_game.is_campaign_open() and not _game.is_playing())


func test_hoth_opens_map_selection_with_echo_base_only() -> void:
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
	check_eq(maps.size(), 1, "nur die vorhandene Karte wird angezeigt")
	var echo_base := maps["echo_base"] as Button
	check_not_null(echo_base)
	check(not echo_base.disabled, "Echo Base ist spielbar")
	check(echo_base.find_child("Padlock", true, false) == null, "Echo Base trägt kein Schloss")
	check_not_null(echo_base.find_child("Image", true, false))
	check(has_text(echo_base, "ECHO BASE"))
	check(has_text(echo_base, "VERFÜGBAR"))
	check_eq(screen._grid.get_child_count(), 1, "keine weiteren Karten im Raster")
	check(not screen._subtitle.text.contains("freigeschaltet") and not screen._subtitle.text.contains("nach und nach"))
	check_eq(screen._count_label.text, "1 von 1 Karten verfügbar")
	# Nicht vorhandene Karten lassen sich auch über die Eingabefunktion nicht starten.
	screen._on_map_pressed("wampa_hoehlen")
	check(_game.is_in_menu() and not _game.is_playing(), "unbekannte Karte startet keine Schlacht")
	check_eq(screen.get_stage(), "maps")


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


func test_planet_and_map_previews_are_distinct_procedural_images() -> void:
	for map_def in CampaignData.levels_for("hoth"):
		check(str(map_def.get("subtitle", "")) != "", "jede Karte beschreibt kurz ihren Inhalt")
	var hoth := CAMPAIGN_SCRIPT.planet_texture("ice", 11)
	var tatooine := CAMPAIGN_SCRIPT.planet_texture("desert", 23)
	var mustafar := CAMPAIGN_SCRIPT.planet_texture("lava", 53)
	check_not_null(hoth)
	check_eq(hoth.get_width(), 120)
	check(hoth.get_image().get_pixel(45, 60) != tatooine.get_image().get_pixel(45, 60), "Planetenbilder unterscheiden sich")
	check(hoth.get_image().get_pixel(45, 60) != mustafar.get_image().get_pixel(45, 60), "Vulkanplanet unterscheidet sich von Hoth")
	var echo_def := CampaignData.get_level("hoth", "echo_base")
	var echo_tex := CAMPAIGN_SCRIPT.map_texture(echo_def, "ice", GameData.tower_color("clone_trooper"))
	var other_tex := CAMPAIGN_SCRIPT.map_texture({"id": "test_karte", "seed": 29}, "ice", GameData.tower_color("clone_trooper"))
	check_not_null(echo_tex)
	check(echo_tex.get_image().get_pixel(10, 10) != other_tex.get_image().get_pixel(10, 10), "Kartenvorschauen unterscheiden sich")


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
