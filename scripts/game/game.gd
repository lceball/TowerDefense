class_name Game
extends Node3D
## Spielsteuerung: verbindet Karte, Wirtschaft, Wellen, Gegner-Pool, Türme, Projektile und
## Oberfläche. Schritt 2 ergänzt Hauptmenü, Einstellungen und die HUD-Bedienung (Baukarten,
## Tempo, Autostart, Pause, End-Overlay). Die Kernmechanik aus Schritt 1 bleibt erhalten.

enum Mode { MENU, PLAYING }

const STARTING_RESOURCES := GameData.START_CREDITS
const STARTING_LIVES := GameData.START_LIVES
const ENEMY_POOL_INITIAL := 16
const TOWER_COLLISION_MASK := 1 << 0  # physics layer 1: Towers
const CLICK_RAY_LENGTH := 200.0
## Echo Base belegt die Ostseite des Spielfelds; dort darf kein Turm stehen (x, z, Breite, Tiefe).
const ECHO_BASE_BLOCKER := Rect2(13.6, -2.4, 5.0, 11.6)
const DRAG_THRESHOLD := 5.0
const DOUBLE_CLICK_MS := 320
const DOUBLE_CLICK_DIST := 8.0
const MSG_NO_SPACE := "Dort ist kein Platz zum Bauen."

const TOWER_SCENE := preload("res://scenes/towers/tower_basic.tscn")
const ENEMY_SCENE := preload("res://scenes/enemies/enemy_basic.tscn")
const PAUSE_MENU_SCRIPT := preload("res://scripts/ui/pause_menu.gd")
const GUIDE_PANEL_SCRIPT := preload("res://scripts/ui/guide_panel.gd")
const PLACEMENT_PREVIEW_SCRIPT := preload("res://scripts/entities/placement_preview.gd")
const SPACE_BACKDROP_SCRIPT := preload("res://scripts/world/space_backdrop.gd")
const CAMPAIGN_SCREEN_SCRIPT := preload("res://scripts/ui/campaign_screen.gd")

@onready var map: HothWorld = $HothWorld
@onready var camera: CameraRig = $Camera
@onready var wave_manager: WaveManager = $WaveManager
@onready var projectile_pool: ProjectilePool = $ProjectilePool
@onready var hud: HUD = $HUD
@onready var towers_root: Node3D = $Towers
@onready var sun: DirectionalLight3D = $Sun
@onready var snow: SnowOverlay = $Snow/SnowOverlay
@onready var main_menu: MainMenu = $MainMenu
@onready var settings_panel: SettingsPanel = $SettingsPanel

var economy: Economy = Economy.new(STARTING_RESOURCES, STARTING_LIVES)
var settings: GameSettings = GameSettings.new()
var mode: int = Mode.MENU
var pause_menu: CanvasLayer = null
var guide_panel: CanvasLayer = null
var campaign_screen: CAMPAIGN_SCREEN_SCRIPT = null

var _enemy_pool: NodePool
var _combat_fx: CombatFX = null
var _placement_preview: Node3D = null
var _space_backdrop: Node3D = null
var _space_mode: bool = false
var _trooper_spawn_counter: int = 0
var _game_over: bool = false
var _victory: bool = false
var _build_type: String = ""
## Alle drei Original-Turmtypen aus GameData sind baubar.
var _available_tower_types: Array[String] = GameData.tower_types()
var _selected_tower: Tower = null
var _speed: int = 1
var _autostart: bool = false
var _auto_timer: float = 0.0
var _auto_paused: bool = false
var _paused_for_settings: bool = false
var _paused_for_menu: bool = false
var _paused_for_guide: bool = false
var _left_down: bool = false
var _right_down: bool = false
var _middle_down: bool = false
var _left_dragged: bool = false
var _right_dragged: bool = false
var _drag_pan_mode: bool = false
var _press_pos := Vector2.ZERO
var _right_press_pos := Vector2.ZERO
var _last_click_ms: int = -1000000
var _last_click_pos := Vector2.ZERO


func _ready() -> void:
	_enemy_pool = NodePool.new(_create_enemy, map.path, ENEMY_POOL_INITIAL)
	# Originalwellen aus GameData (zehn benannte Wellen, datengetrieben im WaveManager).
	wave_manager.set_wave_definitions(GameData.WAVES)
	_combat_fx = CombatFX.new()
	_combat_fx.name = "CombatFX"
	add_child(_combat_fx)
	_placement_preview = PLACEMENT_PREVIEW_SCRIPT.new()
	_placement_preview.name = "PlacementPreview"
	_placement_preview.visible = false
	add_child(_placement_preview)
	_space_backdrop = SPACE_BACKDROP_SCRIPT.new()
	_space_backdrop.name = "SpaceBackdrop"
	_space_backdrop.visible = false
	add_child(_space_backdrop)
	projectile_pool.projectile_hit.connect(_on_projectile_hit)
	projectile_pool.projectile_exploded.connect(_on_projectile_exploded)

	wave_manager.wave_started.connect(_on_wave_started)
	wave_manager.enemy_spawn_requested.connect(_on_enemy_spawn_requested)
	wave_manager.enemy_type_spawn_requested.connect(_on_enemy_type_spawn_requested)
	wave_manager.wave_completed.connect(_on_wave_completed)

	economy.resources_changed.connect(_on_resources_changed)
	economy.lives_changed.connect(_on_lives_changed)
	economy.depleted.connect(_on_depleted)

	hud.start_wave_pressed.connect(_on_wave_button_pressed)
	hud.build_type_selected.connect(_on_build_type_requested)
	hud.speed_selected.connect(_on_speed_selected)
	hud.autostart_toggled.connect(_on_autostart_toggled)
	hud.sound_pressed.connect(_on_sound_pressed)
	hud.reset_view_pressed.connect(_on_reset_view_pressed)
	hud.settings_pressed.connect(func() -> void: open_settings())
	hud.pause_pressed.connect(open_pause_menu)
	hud.upgrade_pressed.connect(_on_upgrade_pressed)
	hud.sell_pressed.connect(_on_sell_pressed)
	hud.new_game_pressed.connect(start_new_game)
	hud.main_menu_pressed.connect(_return_to_menu)

	main_menu.start_pressed.connect(_open_campaign)
	main_menu.settings_pressed.connect(func() -> void: open_settings())
	main_menu.help_pressed.connect(func() -> void: open_guide_from_menu())
	main_menu.quit_pressed.connect(_on_quit_pressed)

	pause_menu = PAUSE_MENU_SCRIPT.new()
	pause_menu.name = "PauseMenu"
	add_child(pause_menu)
	pause_menu.resume_pressed.connect(close_pause_menu)
	pause_menu.settings_pressed.connect(_on_pause_settings)
	pause_menu.guide_pressed.connect(func() -> void: open_guide(false, true))
	pause_menu.new_game_pressed.connect(func() -> void: start_new_game())
	pause_menu.main_menu_pressed.connect(_return_to_menu)

	guide_panel = GUIDE_PANEL_SCRIPT.new()
	guide_panel.name = "GuidePanel"
	add_child(guide_panel)
	guide_panel.closed.connect(_on_guide_closed)

	campaign_screen = CAMPAIGN_SCREEN_SCRIPT.new()
	campaign_screen.name = "CampaignScreen"
	add_child(campaign_screen)
	campaign_screen.map_selected.connect(_on_campaign_map_selected)
	campaign_screen.back_pressed.connect(_on_campaign_back)

	settings_panel.applied.connect(_on_settings_applied)
	settings_panel.cancelled.connect(_on_settings_cancelled)
	settings_panel.return_to_menu_requested.connect(_return_to_menu)

	camera.set_height_probe(Callable(map.get_terrain(), "height_at"))
	snow.bind(settings)
	settings.changed.connect(_on_settings_changed)
	settings.load_from_disk()
	settings.apply_current()

	_enter_menu(true)


# --- Modus und Rundensteuerung ------------------------------------------------

func is_playing() -> bool:
	return mode == Mode.PLAYING


func is_in_menu() -> bool:
	return mode == Mode.MENU


func is_game_over() -> bool:
	return _game_over


func is_victory() -> bool:
	return _victory


## Öffnet nach „Spiel starten“ die Planetenauswahl über dem Hauptmenü.
func _open_campaign() -> void:
	if mode != Mode.MENU or campaign_screen == null or campaign_screen.is_open():
		return
	if settings_panel.is_open() or is_guide_open():
		return
	main_menu.close_animated()
	campaign_screen.open()


## Kartenauswahl abgeschlossen: vorerst führt nur Hoth / Echo Base in die Schlacht.
func _on_campaign_map_selected(planet_id: String, map_id: String) -> void:
	if planet_id == "hoth" and map_id == "echo_base":
		start_new_game()


## Zurück aus der Planetenauswahl ins Hauptmenü.
func _on_campaign_back() -> void:
	if campaign_screen != null:
		campaign_screen.close_instant()
	if mode == Mode.MENU:
		main_menu.open(true)


## True, solange die Planeten- oder Kartenauswahl sichtbar ist.
func is_campaign_open() -> bool:
	return campaign_screen != null and campaign_screen.is_open()


## Startet eine neue Schlacht (aus dem Hauptmenü oder vom End-Overlay).
func start_new_game() -> void:
	if not is_inside_tree():
		return
	_clear_transient_state()
	_reset_world()
	_set_space_mode(false)
	mode = Mode.PLAYING
	camera.go_to_gameplay(true)
	_autostart = settings.data["gameplay"]["auto_start_new"] == true
	_auto_timer = GameData.AUTOSTART_DELAY if _autostart else 0.0
	main_menu.close_animated()
	hud.hide_end_overlay()
	hud.play_enter()
	_refresh_all_hud()
	_update_time_scale()


func _enter_menu(initial: bool = false) -> void:
	mode = Mode.MENU
	_clear_transient_state()
	_reset_world()
	_set_space_mode(true)
	hud.hide_immediately()
	main_menu.open(not initial)
	camera.go_to_menu(not initial)
	_update_time_scale()


## Weltraum-Hauptbildschirm ein/aus: zeigt die Raumschiff-Kulisse, schaltet den
## Himmel auf Sternenmodus und blendet den Schneefall aus.
func _set_space_mode(enabled: bool) -> void:
	if _space_mode == enabled:
		return
	_space_mode = enabled
	if _space_backdrop != null:
		_space_backdrop.visible = enabled
	var env := map.get_environment()
	if env != null:
		env.set_space_mode(enabled)
	if snow != null:
		snow.set_space_suppressed(enabled)


func is_space_menu() -> bool:
	return _space_mode


func get_space_backdrop() -> Node3D:
	return _space_backdrop


func _return_to_menu() -> void:
	if mode == Mode.MENU:
		return
	_enter_menu(false)


func _on_quit_pressed() -> void:
	get_tree().quit()


func _clear_transient_state() -> void:
	_auto_paused = false
	_paused_for_settings = false
	_paused_for_menu = false
	_paused_for_guide = false
	_reset_pointer_state()
	if settings_panel != null:
		settings_panel.close()
	if pause_menu != null:
		pause_menu.close()
	if guide_panel != null:
		guide_panel.close()
	if campaign_screen != null:
		campaign_screen.close_instant()


func _reset_pointer_state() -> void:
	_left_down = false
	_right_down = false
	_middle_down = false
	_left_dragged = false
	_right_dragged = false
	_drag_pan_mode = false
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func _reset_world() -> void:
	wave_manager.abort()
	_release_all_enemies()
	projectile_pool.cancel_all()
	if _combat_fx != null:
		_combat_fx.clear_all()
	_set_selected_tower_quiet(null)
	for child in towers_root.get_children():
		towers_root.remove_child(child)
		child.free()
	if _placement_preview != null:
		_placement_preview.hide_preview()
	_build_type = ""
	_trooper_spawn_counter = 0
	_game_over = false
	_victory = false
	_speed = 1
	_autostart = false
	_auto_timer = 0.0
	wave_manager.reset()
	economy.reset(STARTING_RESOURCES, STARTING_LIVES)
	hud.hide_end_overlay()
	hud.set_speed(1)
	hud.set_autostart(false)
	hud.show_tower_idle()


func _refresh_all_hud() -> void:
	hud.set_resources(economy.resources)
	hud.set_lives(economy.lives)
	hud.set_wave(wave_manager.current_wave, GameData.total_waves())
	hud.set_enemies_remaining(get_active_enemy_count())
	hud.set_towers(towers_root.get_child_count())
	hud.set_speed(_speed)
	hud.set_autostart(_autostart)
	hud.set_sound_muted(settings.is_muted())
	hud.set_hotkey_labels(_hotkey_dict())
	hud.set_help_visible(false)
	hud.set_pause_badge(false)
	hud.hide_boss_bar()
	hud.set_wave_ready(1, wave_manager.enemy_count_for_wave(1), wave_manager.get_wave_label(1), GameData.wave_start_bonus(1))
	_refresh_build_state()
	_refresh_tower_dock()
	_refresh_wave_ready_texts()


func _show_all_hp() -> bool:
	return settings.data["gameplay"]["show_all_hp"] == true


func _hotkey_dict() -> Dictionary:
	var keys: Dictionary = settings.data["keys"]
	return {
		"clone_trooper": int(keys["clone_trooper"]),
		"clone_heavy": int(keys["clone_heavy"]),
		"ahsoka": int(keys["ahsoka"]),
		"anakin": int(keys["anakin"]),
	}


# --- Einstellungen ------------------------------------------------------------

## Wendet Kantenglättung, 3D-Auflösung und Schatten auf das laufende Fenster an.
func apply_graphics_settings(effective: Dictionary) -> void:
	var vp := get_viewport()
	var aa := str(effective.get("aa", "fxaa"))
	vp.msaa_3d = Viewport.MSAA_4X if aa == "msaa4" else (Viewport.MSAA_2X if aa == "msaa2" else Viewport.MSAA_DISABLED)
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if aa == "fxaa" else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.use_taa = false
	vp.scaling_3d_scale = clampf(float(effective.get("scaling", 1.0)), 0.25, 2.0)
	sun.shadow_enabled = str(effective.get("shadows", "high")) != "off"


func _on_settings_changed() -> void:
	var graphics: Dictionary = settings.data["graphics"]
	apply_graphics_settings(GameSettings.effective_graphics(graphics))
	snow.refresh()
	map.apply_graphics(graphics)
	camera.set_camera_options(float(settings.data["gameplay"]["camera_sensitivity"]), settings.data["gameplay"]["camera_inertia"] == true)
	hud.set_sound_muted(settings.is_muted())
	hud.set_hotkey_labels(_hotkey_dict())
	for enemy in get_active_enemies():
		enemy.set_always_show_health_bar(_show_all_hp())
	_refresh_build_state()


func open_settings() -> void:
	if settings_panel.is_open():
		return
	if mode == Mode.PLAYING:
		_paused_for_settings = true
		hud.set_help_visible(false)
	else:
		_paused_for_settings = false
	settings_panel.open(settings, mode == Mode.MENU, mode == Mode.PLAYING)
	_update_time_scale()


func _on_settings_applied(next: Dictionary) -> void:
	settings_panel.close()
	_paused_for_settings = false
	settings.apply(next)
	if mode == Mode.PLAYING:
		hud.toast("Einstellungen übernommen.")
	_update_time_scale()


func _on_settings_cancelled() -> void:
	settings_panel.close()
	settings.apply_sound_preview(settings.data["sound"])
	hud.set_sound_muted(settings.is_muted())
	_paused_for_settings = false
	_update_time_scale()


func is_paused_for_settings() -> bool:
	return _paused_for_settings


func is_auto_paused() -> bool:
	return _auto_paused


func is_game_paused() -> bool:
	return _paused_for_settings or _auto_paused or _paused_for_menu or _paused_for_guide


# --- Pausenmenü und Handbuch --------------------------------------------------

## Öffnet das Pausenmenü (Button „Ⅱ“ im Status-Dock) und hält die Schlacht an.
func open_pause_menu() -> void:
	if mode != Mode.PLAYING or _game_over or pause_menu == null:
		return
	if pause_menu.is_open() or settings_panel.is_open() or guide_panel.is_open():
		return
	_paused_for_menu = true
	hud.set_help_visible(false)
	pause_menu.open()
	_update_time_scale()


func close_pause_menu() -> void:
	if pause_menu == null:
		return
	if not _paused_for_menu and not pause_menu.is_open():
		return
	_paused_for_menu = false
	pause_menu.close()
	_update_time_scale()


func is_pause_menu_open() -> bool:
	return pause_menu != null and pause_menu.is_open()


func _on_pause_settings() -> void:
	if pause_menu != null:
		pause_menu.close()
	_paused_for_menu = false
	open_settings()


## Öffnet das Handbuch aus dem Hauptmenü.
func open_guide_from_menu() -> void:
	if mode != Mode.MENU or guide_panel == null:
		return
	if settings_panel.is_open() or guide_panel.is_open():
		return
	guide_panel.open("Hauptmenü", settings.data["keys"])


## Öffnet das Handbuch aus der laufenden Schlacht (optional aus dem Pausenmenü).
func open_guide(_from_menu: bool = false, from_pause: bool = false) -> void:
	if guide_panel == null or guide_panel.is_open():
		return
	if mode != Mode.PLAYING or _game_over:
		return
	if not from_pause:
		_paused_for_guide = true
		if pause_menu != null and pause_menu.is_open():
			pause_menu.close()
	hud.set_help_visible(false)
	guide_panel.open("Pausenmenü" if from_pause else "Laufende Schlacht · pausiert", settings.data["keys"])
	_update_time_scale()


func is_guide_open() -> bool:
	return guide_panel != null and guide_panel.is_open()


func _on_guide_closed() -> void:
	if _paused_for_guide:
		_paused_for_guide = false
		_update_time_scale()


# --- Pause, Tempo und Fokus ---------------------------------------------------

func _update_time_scale() -> void:
	if mode == Mode.MENU or _game_over:
		Engine.time_scale = 1.0
	elif is_game_paused():
		Engine.time_scale = 0.0
	else:
		Engine.time_scale = float(_speed)
	_update_pause_badge()


func _update_pause_badge() -> void:
	var overlay_open := is_pause_menu_open() or is_guide_open()
	var show := mode == Mode.PLAYING and not _game_over and is_game_paused() and not overlay_open
	hud.set_pause_badge(show)
	if show:
		var confirm_open := settings_panel.is_open() and settings_panel.get_confirm().is_open()
		hud.set_pause_badge_text("Bestätigung offen" if confirm_open else "Pausiert")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_on_focus_lost()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_on_focus_gained()


func _on_focus_lost() -> void:
	if mode != Mode.PLAYING or _game_over:
		return
	if not (settings.data["gameplay"]["pause_on_blur"] == true):
		return
	_auto_paused = true
	_update_time_scale()


func _on_focus_gained() -> void:
	if not _auto_paused:
		return
	_auto_paused = false
	_update_time_scale()


func get_speed() -> int:
	return _speed


func _on_speed_selected(speed: int) -> void:
	if mode != Mode.PLAYING or _game_over:
		return
	_speed = clampi(speed, 1, GameData.SPEEDS[GameData.SPEEDS.size() - 1])
	hud.set_speed(_speed)
	_update_time_scale()


func _step_speed(direction: int) -> void:
	var index := GameData.SPEEDS.find(_speed)
	if index < 0:
		index = 0
	_on_speed_selected(GameData.SPEEDS[clampi(index + direction, 0, GameData.SPEEDS.size() - 1)])


func is_autostart() -> bool:
	return _autostart


func get_autostart_timer() -> float:
	return _auto_timer


func _on_autostart_toggled(enabled: bool) -> void:
	if mode != Mode.PLAYING or _game_over:
		return
	_autostart = enabled
	if enabled:
		_auto_timer = GameData.AUTOSTART_DELAY
		hud.toast("Autostart ein: nächste Welle beginnt nach 2.5 s.")
	else:
		_auto_timer = 0.0
		hud.toast("Autostart aus.")
	hud.set_autostart(_autostart)
	if not wave_manager.is_wave_active():
		var next_wave := wave_manager.current_wave + 1
		if enabled:
			_refresh_wave_ready_texts()
		else:
			hud.set_wave_ready(next_wave, wave_manager.enemy_count_for_wave(next_wave), wave_manager.get_wave_label(next_wave), GameData.wave_start_bonus(next_wave))
			_refresh_wave_ready_texts()


func _process(delta: float) -> void:
	if mode != Mode.PLAYING or _game_over:
		update_placement_preview(Vector2.ZERO)
		return
	update_placement_preview(get_viewport().get_mouse_position())
	if _paused_for_settings:
		_update_pause_badge()
		return
	if _auto_paused:
		return
	if _autostart and not wave_manager.is_wave_active() and wave_manager.has_more_waves():
		_auto_timer = maxf(0.0, _auto_timer - delta)
		if _auto_timer <= 0.0:
			start_wave()
		else:
			_refresh_wave_ready_texts()


# --- Player input ----------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if mode != Mode.PLAYING or settings_panel.is_open() or is_pause_menu_open() or is_guide_open():
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		if key.keycode == KEY_ESCAPE:
			_handle_escape()
			get_viewport().set_input_as_handled()
			return
		for action in GameSettings.ACTIONS:
			var id: String = action["id"]
			if key.is_action_pressed(GameSettings.action_name(id)):
				_handle_action(id)
				get_viewport().set_input_as_handled()
				return
	elif event is InputEventMouseButton and event.pressed:
		var mouse := event as InputEventMouseButton
		# Klicks auf HUD-Flächen dürfen nie die Kamera starten oder Türme platzieren.
		if hud.is_pointer_over_ui(mouse.position):
			return
		_handle_mouse_press(mouse)


# --- Maus: Bauen und freie Orbitkamera ---------------------------------------

func _handle_mouse_press(mouse: InputEventMouseButton) -> void:
	match mouse.button_index:
		MOUSE_BUTTON_LEFT:
			_left_down = true
			_left_dragged = false
			_drag_pan_mode = false
			_press_pos = mouse.position
			camera.begin_drag()
		MOUSE_BUTTON_RIGHT:
			_right_down = true
			_right_dragged = false
			_right_press_pos = mouse.position
			camera.begin_drag()
			# Rechtsklick hebt Bau- und Turmauswahl auf (Rechtsziehen verschiebt danach die Ansicht).
			if not _game_over and (_build_type != "" or _selected_tower != null):
				_build_type = ""
				if _placement_preview != null:
					_placement_preview.hide_preview()
				set_selected_tower(null)
				_refresh_build_state()
		MOUSE_BUTTON_MIDDLE:
			_middle_down = true
			_press_pos = mouse.position
			camera.begin_drag()
		MOUSE_BUTTON_WHEEL_UP:
			camera.zoom_at(mouse.position, 1.0)
		MOUSE_BUTTON_WHEEL_DOWN:
			camera.zoom_at(mouse.position, -1.0)


## Bewegungen und Loslassen laufen über _input, damit ein Ziehen auch über dem HUD endet.
func _input(event: InputEvent) -> void:
	if mode != Mode.PLAYING or settings_panel.is_open() or is_pause_menu_open() or is_guide_open():
		return
	if event is InputEventMouseMotion:
		_handle_mouse_motion(event as InputEventMouseMotion)
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if not button.pressed:
			# Loslassen über dem HUD: Ziehen beenden, aber keinen Welt-Klick auslösen.
			if button.button_index == MOUSE_BUTTON_LEFT and _left_down and hud.is_pointer_over_ui(button.position):
				_left_down = false
				_left_dragged = false
				_drag_pan_mode = false
				Input.set_default_cursor_shape(Input.CURSOR_ARROW)
				camera.end_drag()
				return
			_handle_mouse_release(button)


func _handle_mouse_motion(motion: InputEventMouseMotion) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	if _left_down:
		if not _left_dragged and motion.position.distance_to(_press_pos) >= DRAG_THRESHOLD:
			_left_dragged = true
			_drag_pan_mode = Input.is_key_pressed(KEY_SHIFT)
			Input.set_default_cursor_shape(Input.CURSOR_MOVE if _drag_pan_mode else Input.CURSOR_DRAG)
		if _left_dragged:
			_apply_camera_drag(motion, _drag_pan_mode, viewport_size)
	elif _right_down:
		if not _right_dragged and motion.position.distance_to(_right_press_pos) >= DRAG_THRESHOLD:
			_right_dragged = true
			Input.set_default_cursor_shape(Input.CURSOR_MOVE)
		if _right_dragged:
			_apply_camera_drag(motion, true, viewport_size)
	elif _middle_down:
		_apply_camera_drag(motion, true, viewport_size)


func _apply_camera_drag(motion: InputEventMouseMotion, pan: bool, viewport_size: Vector2) -> void:
	if pan:
		camera.drag_pan(motion.relative, viewport_size)
	else:
		camera.drag_rotate(motion.relative)
	get_viewport().set_input_as_handled()


func _handle_mouse_release(button: InputEventMouseButton) -> void:
	match button.button_index:
		MOUSE_BUTTON_LEFT:
			if not _left_down:
				return
			_left_down = false
			Input.set_default_cursor_shape(Input.CURSOR_ARROW)
			camera.end_drag()
			var was_drag := _left_dragged or _drag_pan_mode
			_left_dragged = false
			_drag_pan_mode = false
			if was_drag or _game_over:
				return
			var now := Time.get_ticks_msec()
			var is_double := now - _last_click_ms <= DOUBLE_CLICK_MS and button.position.distance_to(_last_click_pos) <= DOUBLE_CLICK_DIST
			_last_click_ms = now
			_last_click_pos = button.position
			if is_double and _build_type == "":
				camera.reset_view()
				hud.toast("Ansicht zurückgesetzt.")
				_last_click_ms = -1000000
				return
			_handle_world_click(button.position)
		MOUSE_BUTTON_RIGHT:
			if _right_down:
				_right_down = false
				_right_dragged = false
				Input.set_default_cursor_shape(Input.CURSOR_ARROW)
				camera.end_drag()
		MOUSE_BUTTON_MIDDLE:
			if _middle_down:
				_middle_down = false
				Input.set_default_cursor_shape(Input.CURSOR_ARROW)
				camera.end_drag()


func _handle_escape() -> void:
	if is_guide_open() or is_pause_menu_open():
		return
	if _game_over:
		return
	if _build_type != "":
		_build_type = ""
		if _placement_preview != null:
			_placement_preview.hide_preview()
		_refresh_build_state()
	elif _selected_tower != null:
		set_selected_tower(null)
	elif hud.is_help_visible():
		hud.set_help_visible(false)
	else:
		open_settings()


func _handle_action(id: String) -> void:
	if _game_over:
		if id == "settings":
			open_settings()
		return
	match id:
		"clone_trooper", "clone_heavy", "ahsoka", "anakin":
			_on_build_type_requested(id)
		"upgrade":
			_on_upgrade_pressed()
		"wave":
			_on_wave_button_pressed()
		"auto_start":
			_on_autostart_toggled(not _autostart)
		"speed_up":
			_step_speed(1)
		"speed_down":
			_step_speed(-1)
		"sound":
			_on_sound_pressed()
		"reset_view":
			_on_reset_view_pressed()
		"settings":
			open_settings()
		"rotate_left", "rotate_right", "tilt_up", "tilt_down":
			pass  # Gedrückt halten wird direkt in der Orbitkamera ausgewertet.


func _handle_world_click(screen_position: Vector2) -> void:
	if mode != Mode.PLAYING or _game_over or camera == null:
		return
	if hud.is_pointer_over_ui(screen_position):
		return
	if _build_type != "":
		var point = _ground_point(screen_position)
		if point == null:
			hud.toast(MSG_NO_SPACE)
			return
		place_tower_at(point, _build_type)
		update_placement_preview(screen_position)
		return
	var hit_tower := _tower_under_pointer(screen_position)
	if hit_tower != null:
		set_selected_tower(hit_tower)
		return
	var ground = _ground_point(screen_position)
	if ground != null:
		var tower_nodes := _tower_nodes()
		var index := PlacementRules.tower_index_at(ground, _tower_positions(), GameData.PICK_RADIUS)
		if index >= 0:
			set_selected_tower(tower_nodes[index])
			return
	set_selected_tower(null)


## Schnittpunkt des Mausstrahls mit dem Spielfeldboden (y = 0) als Punkt (x, z).
## Gibt null zurück, wenn der Strahl in den Himmel zeigt.
func _ground_point(screen_position: Vector2) -> Variant:
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	if direction.y >= -0.0001:
		return null
	var distance := -origin.y / direction.y
	if distance < 0.0:
		return null
	var hit := origin + direction * distance
	return Vector2(hit.x, hit.z)


## Turm unter dem Mauszeiger über die Klickfläche des Turmmodells (Physik-Ebene 1).
func _tower_under_pointer(screen_position: Vector2) -> Tower:
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * CLICK_RAY_LENGTH, TOWER_COLLISION_MASK)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	var body := hit.get("collider") as Node
	if body == null:
		return null
	return body.get_parent() as Tower


func _tower_nodes() -> Array[Tower]:
	var result: Array[Tower] = []
	for child in towers_root.get_children():
		var tower := child as Tower
		if tower != null:
			result.append(tower)
	return result


func _tower_positions() -> Array[Vector2]:
	var result: Array[Vector2] = []
	for tower in _tower_nodes():
		result.append(Vector2(tower.global_position.x, tower.global_position.z))
	return result


## Grund für eine ungültige Baufläche an point (x, z); leer = frei bebaubar.
func placement_reason(point: Vector2) -> String:
	var corners: Array[Vector2] = map.path_points_2d()
	var base := map.get_echo_base()
	var base_point := Vector2(base.position.x, base.position.z) if base != null else GameData.base_point_world()
	var blockers: Array[Rect2] = [ECHO_BASE_BLOCKER]
	return PlacementRules.check(point, _tower_positions(), corners, base_point, GameData.BOARD_HALF, blockers)


## True, wenn auf dem Spielfeld an point (x, z) ein Turm gebaut werden darf.
func can_place_at(point: Vector2) -> bool:
	return placement_reason(point).is_empty()


## Vorschau beim Bauen (Modell, Reichweite, gültig/ungültig).
func get_placement_preview() -> Node3D:
	return _placement_preview


## Aktualisiert die Platzierungsvorschau für eine Mausposition (Bildschirm-Pixel).
## Sie erscheint nur im Baumenue über dem Spielfeld und verschwindet über dem HUD, im
## Himmel und außerhalb des Spielfelds.
func update_placement_preview(screen_position: Vector2) -> void:
	if _placement_preview == null:
		return
	var hide := mode != Mode.PLAYING or _game_over or _build_type == ""
	if not hide and camera != null and not _left_dragged and not is_paused():
		if hud.is_pointer_over_ui(screen_position):
			hide = true
		else:
			var point: Variant = _ground_point(screen_position)
			if point == null or absf(point.x) > GameData.BOARD_HALF.x or absf(point.y) > GameData.BOARD_HALF.y:
				hide = true
			else:
				_placement_preview.configure(_build_type)
				_placement_preview.show_at(point, can_place_at(point))
	if hide:
		_placement_preview.hide_preview()


func is_paused() -> bool:
	return _paused_for_settings or _paused_for_menu or _paused_for_guide or _auto_paused


# --- Public game actions (also used by tests) ------------------------------

func start_wave() -> bool:
	if mode != Mode.PLAYING or _game_over or wave_manager.is_wave_active():
		return false
	var started := wave_manager.start_next_wave()
	if started:
		_auto_timer = 0.0
	return started


func _on_wave_button_pressed() -> void:
	start_wave()


## Wählt einen gebauten Turm aus (Reichweitenring, Auswahlring, Turm-Dock).
func set_selected_tower(tower: Tower) -> void:
	if _selected_tower != null and is_instance_valid(_selected_tower) and _selected_tower != tower:
		_selected_tower.set_selected(false)
	if tower != null and is_instance_valid(tower):
		_selected_tower = tower
		_selected_tower.set_selected(true)
	else:
		_selected_tower = null
	_refresh_tower_dock()


func get_selected_tower() -> Tower:
	return _selected_tower


func get_build_type() -> String:
	return _build_type


func get_available_tower_types() -> Array[String]:
	return _available_tower_types.duplicate()


func _on_build_type_requested(type: String) -> void:
	if mode != Mode.PLAYING or _game_over:
		return
	var def: Dictionary = GameData.tower(type)
	if def.is_empty():
		return
	if not _available_tower_types.has(type):
		return
	if _build_type == type:
		_build_type = ""
	else:
		_build_type = type
		set_selected_tower(null)
		if economy.resources < int(def["cost"]):
			hud.toast("Nicht genug Credits für %s." % str(def["name"]))
	_refresh_build_state()


## Baut einen Turm an einem freien Punkt (x, z) auf dem Spielfeld.
## Abgelehnt werden Stellen auf der Straße, außerhalb des Spielfelds, in Echo Base,
## zu nah an einem anderen Turm oder bei zu wenig Credits.
func place_tower_at(point: Vector2, type: String) -> bool:
	if mode != Mode.PLAYING or _game_over:
		return false
	if type.is_empty() or not _available_tower_types.has(type) or GameData.tower(type).is_empty():
		hud.toast("Dieser Turmtyp ist nicht verfügbar.")
		return false
	if not can_place_at(point):
		hud.toast(MSG_NO_SPACE)
		return false
	var def: Dictionary = GameData.tower(type)
	var cost := int(def["cost"])
	if not economy.spend(cost):
		hud.toast("Nicht genug Credits für %s." % str(def["name"]))
		return false
	var tower := TOWER_SCENE.instantiate() as Tower
	tower.configure(type)
	towers_root.add_child(tower)
	tower.position = Vector3(point.x, 0.0, point.y)
	tower.rotation.y = atan2(point.x, point.y)
	tower.set_think_phase(float(towers_root.get_child_count() % 6) * 0.017)
	tower.fire_requested.connect(_on_tower_fired.bind(tower))
	_set_selected_tower_quiet(null)
	if economy.resources < cost:
		_build_type = ""
	_refresh_build_state()
	return true


## Wertet den ausgewählten Turm auf, wenn genug Credits vorhanden sind.
func _on_upgrade_pressed() -> void:
	if mode != Mode.PLAYING or _game_over or _selected_tower == null or not is_instance_valid(_selected_tower):
		return
	var tower := _selected_tower
	var up: Dictionary = tower.get_upgrade_info()
	if up.is_empty():
		hud.toast("Maximale Stufe erreicht.")
		return
	var cost := int(up["cost"])
	if economy.resources < cost or not economy.spend(cost):
		hud.toast("Nicht genug Credits für %s." % str(up["name"]))
		return
	if not tower.upgrade():
		economy.earn(cost)
		return
	tower.spent += cost
	hud.toast("%s – Stufe %d erreicht!" % [str(up["name"]), tower.get_level()])
	_refresh_tower_dock()


## Verkauft den ausgewählten Turm und erstattet 60 % der ausgegebenen Credits.
func _on_sell_pressed() -> void:
	if mode != Mode.PLAYING or _game_over or _selected_tower == null or not is_instance_valid(_selected_tower):
		return
	var tower := _selected_tower
	var refund := tower.get_sell_value()
	set_selected_tower(null)
	towers_root.remove_child(tower)
	tower.queue_free()
	economy.earn(refund)
	hud.toast("Turm verkauft: +%d Credits" % refund)
	_refresh_tower_dock()
	_refresh_build_state()
	if _placement_preview != null:
		_placement_preview.hide_preview()


func _on_sound_pressed() -> void:
	if mode != Mode.PLAYING:
		return
	var muted := not settings.is_muted()
	settings.data["sound"]["mute"] = muted
	settings.apply(settings.data)
	hud.toast("Ton aus." if muted else "Ton ein.")


func _on_reset_view_pressed() -> void:
	camera.reset_view()
	hud.toast("Ansicht zurückgesetzt.")


func get_active_enemies() -> Array[Enemy]:
	var result: Array[Enemy] = []
	for node in _enemy_pool.active_nodes():
		var enemy := node as Enemy
		if enemy != null and enemy.is_alive():
			result.append(enemy)
	return result


func get_active_enemy_count() -> int:
	return get_active_enemies().size()


func get_combat_fx() -> CombatFX:
	return _combat_fx


# --- Internal flow ---------------------------------------------------------

func _refresh_build_state() -> void:
	hud.set_build_state(economy.resources, _build_type, _available_tower_types)
	hud.set_towers(towers_root.get_child_count())
	_refresh_tower_dock()


func _set_selected_tower_quiet(tower: Tower) -> void:
	if _selected_tower != null and is_instance_valid(_selected_tower) and _selected_tower != tower:
		_selected_tower.set_selected(false)
	_selected_tower = tower


## Füllt das Turm-Dock: Name, Sterne/Stufe, Werte, Upgrade- und Verkaufsknopf.
func _refresh_tower_dock() -> void:
	if _selected_tower == null or not is_instance_valid(_selected_tower):
		_selected_tower = null
		hud.show_tower_idle()
		return
	var tower := _selected_tower
	var def: Dictionary = GameData.tower(tower.get_type())
	var st: Dictionary = tower.stats if not tower.stats.is_empty() else GameData.tower_stats(tower.get_type(), tower.level)
	var lvl := tower.level
	var max_lvl := GameData.max_level_for(tower.get_type())
	var stars := "★".repeat(lvl) + "☆".repeat(maxi(0, max_lvl - lvl))
	var html := "[b]%s[/b]  [color=#f5d142]%s Stufe %d[/color]" % [str(def["name"]), stars, lvl]
	if lvl > 1:
		var upgrades: Array = def["upgrades"]
		if lvl - 2 < upgrades.size():
			html += "\n[color=#9fb4cc]%s[/color]" % str(upgrades[lvl - 2]["name"])
	if bool(st.get("melee", false)):
		if bool(st.get("sabre_throw", false)):
			html += "\n[color=#9fb4cc]Lichtschwertwurf freigeschaltet[/color]"
		else:
			html += "\n[color=#9fb4cc]Nur Nahkampf mit Lichtschwert[/color]"
	var range_px := int(round(float(st["range"]) / GameData.PX))
	var min_px := int(round(float(st.get("min_range", 0.0)) / GameData.PX))
	if min_px >= range_px or bool(st.get("melee", false)):
		min_px = 0
	html += "\nSchaden: %s · " % _fmt_stat(float(st["damage"]))
	if min_px > 0:
		html += "RW: %d–%d" % [min_px, range_px]
	else:
		html += "RW: %d" % range_px
	html += "\nFeuerrate: %s / s" % _fmt_stat(float(st["fire_rate"]))
	if float(st.get("splash", 0.0)) > 0.0:
		html += " · Fläche: %d" % int(round(float(st["splash"]) / GameData.PX))
	if float(st.get("slow", 0.0)) > 0.0:
		html += "\nTempo: %d%% für %s s" % [int(round(float(st["slow"]) * 100.0)), _fmt_stat(float(st["slow_duration"]))]
	if float(st.get("ion_bonus", 0.0)) > 0.0:
		html += " · ×%s gegen Panzer" % _fmt_stat(float(st["ion_bonus"]))
	html += "\nAbschüsse: %d · Verkauf: +%d" % [tower.kills, tower.get_sell_value()]
	var up: Dictionary = tower.get_upgrade_info()
	var upgrade_text := "Maximale Stufe erreicht"
	var upgrade_enabled := false
	if not up.is_empty():
		upgrade_text = "Upgrade: %s (%d)" % [str(up["name"]), int(up["cost"])]
		upgrade_enabled = economy.resources >= int(up["cost"])
	var sell_text := "Verkaufen (+%d)" % tower.get_sell_value()
	hud.show_tower_info(html, upgrade_text, upgrade_enabled, sell_text, true)


func _fmt_stat(value: float) -> String:
	if absf(value - roundf(value)) < 0.05:
		return str(int(roundf(value)))
	return "%.1f" % value


func _refresh_wave_ready_texts() -> void:
	if _game_over or wave_manager.is_wave_active():
		return
	if not wave_manager.has_more_waves():
		hud.set_phase_badge("")
		return
	var next_wave := wave_manager.current_wave + 1
	var label := wave_manager.get_wave_label(next_wave)
	var label_colon := (": " + label) if not label.is_empty() else ""
	var label_paren := (" („%s“)" % label) if not label.is_empty() else ""
	if _autostart:
		var remaining := maxf(0.0, _auto_timer)
		hud.set_phase_badge("Autostart · Welle %d%s beginnt in %.1f s" % [next_wave, label_paren, remaining])
		hud.set_wave_info("Autostart: Welle %d%s beginnt in %.1f s" % [next_wave, label_paren, remaining])
	else:
		hud.set_phase_badge("Bereit · Nächste Welle %d%s" % [next_wave, label_colon])


func _update_wave_progress() -> void:
	hud.set_wave(wave_manager.current_wave, GameData.total_waves())
	hud.set_enemies_remaining(get_active_enemy_count())
	if wave_manager.is_wave_active():
		hud.update_wave_progress(wave_manager.get_spawned_count(), wave_manager.get_total_to_spawn(), wave_manager.wave_progress(), wave_manager.current_wave_label())


func _create_enemy() -> Node:
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	enemy.died.connect(_on_enemy_died)
	enemy.death_finished.connect(_on_enemy_death_finished)
	enemy.reached_goal.connect(_on_enemy_reached_goal)
	enemy.health_changed.connect(_on_enemy_health_changed)
	return enemy


## Erzeugt einen Gegner des angegebenen Originaltyps aus dem Pool.
## variant = -1 wählt beim Sturmtruppler automatisch jeden fünften als Kommandanten.
func spawn_enemy(type: String, wave_number: int = 1, health_multiplier: float = 1.0, speed_multiplier: float = 1.0, variant: int = -1) -> Enemy:
	var enemy := _enemy_pool.acquire() as Enemy
	var chosen_variant := variant
	if chosen_variant < 0:
		if type == "stormtrooper":
			chosen_variant = 1 if (_trooper_spawn_counter % 5) == 4 else 0
			_trooper_spawn_counter += 1
		else:
			chosen_variant = 0
	enemy.configure(type, chosen_variant)
	enemy.set_always_show_health_bar(_show_all_hp())
	var hp_scale := health_multiplier
	if is_equal_approx(hp_scale, 1.0) and wave_number > 1:
		hp_scale = GameData.enemy_health_multiplier(wave_number, enemy.is_boss())
	enemy.activate(hp_scale, speed_multiplier)
	if enemy.is_boss():
		_show_boss_bar(enemy)
	_update_wave_progress()
	return enemy


func get_enemy_pool_created_count() -> int:
	return _enemy_pool.created_count


func get_enemy_pool_available_count() -> int:
	return _enemy_pool.available_count()


func get_enemy_pool_active_count() -> int:
	return _enemy_pool.active_count()


func _on_resources_changed(value: int) -> void:
	hud.set_resources(value)
	_refresh_build_state()


func _on_lives_changed(value: int) -> void:
	hud.set_lives(value)


func _on_wave_started(wave: int, _enemy_count: int) -> void:
	# Original: Startbonus 10 + 2 je bereits gespielter Welle, sofort beim Wellenstart.
	economy.earn(GameData.wave_start_bonus(wave))
	hud.set_wave(wave, GameData.total_waves())
	hud.set_wave_running(wave)
	hud.set_phase_badge("")
	var label := wave_manager.current_wave_label()
	if not label.is_empty():
		hud.toast("Welle %d: %s" % [wave, label])
	_update_wave_progress()


func _on_enemy_spawn_requested(_wave: int, health_multiplier: float, speed_multiplier: float) -> void:
	if _game_over or mode != Mode.PLAYING:
		return
	# Skalierungsmodus (Altprototyp ohne Wellendefinitionen, z. B. für Tests): Sturmtruppler.
	spawn_enemy("stormtrooper", 1, health_multiplier, speed_multiplier)


func _on_enemy_type_spawn_requested(wave: int, enemy_type: String) -> void:
	if _game_over or mode != Mode.PLAYING:
		return
	spawn_enemy(enemy_type, wave, 1.0, 1.0)


func _on_wave_completed(wave: int) -> void:
	_update_wave_progress()
	# Original: Abschlussbonus 25 + 5 je Wellennummer, auch nach der letzten Welle.
	economy.earn(GameData.wave_clear_bonus(wave))
	if wave_manager.uses_definitions() and wave >= wave_manager.total_waves():
		_finish_battle(true)
		return
	var next_wave := wave + 1
	hud.set_wave(wave, GameData.total_waves())
	hud.set_wave_ready(next_wave, wave_manager.enemy_count_for_wave(next_wave), wave_manager.get_wave_label(next_wave), GameData.wave_start_bonus(next_wave))
	if _autostart:
		_auto_timer = GameData.AUTOSTART_DELAY
	_refresh_wave_ready_texts()


func _on_tower_fired(origin: Vector3, target: Enemy, damage: float, tower: Tower) -> void:
	if _game_over or mode != Mode.PLAYING:
		return
	if target == null or not is_instance_valid(target) or not target.is_alive():
		return
	var type := tower.get_type()
	var st: Dictionary = tower.stats
	var kind := str(st.get("weapon_kind", "blaster"))
	if kind == "melee" or kind == "sabre":
		# Jedi: Nahkampf, solange das Ziel in Reichweite der Klinge ist; sonst Wurf.
		var offset := target.global_position - tower.global_position
		offset.y = 0.0
		if offset.length() <= float(st.get("melee_range", 0.0)):
			_resolve_sabre_melee(tower, target, st)
			return
		if kind != "sabre":
			return
		var speed := float(st.get("projectile_speed", projectile_pool.projectile_speed))
		var aim := Combat.artillery_aim(tower.global_position, target, speed)
		var throw_options := {
			"kind": "sabre",
			"level": tower.get_level(),
			"tower": tower,
			"speed": speed,
			"splash": float(st.get("splash", 0.0)),
			"armor_pierce": float(st.get("armor_pierce", 0.0)),
			"sabre_color": _sabre_color_for(type),
			"land_pos": aim["land_pos"],
			"travel_time": aim["travel_time"],
		}
		projectile_pool.fire_typed(origin, target, damage, throw_options)
		return
	var options := {"kind": kind, "level": tower.get_level(), "tower": tower}
	if st.has("projectile_speed"):
		options["speed"] = float(st["projectile_speed"])
	if kind == "ion":
		options["ion_bonus"] = float(st.get("ion_bonus", 0.0))
		options["slow"] = float(st.get("slow", 0.0))
		options["slow_duration"] = float(st.get("slow_duration", 0.0))
	projectile_pool.fire_typed(origin, target, damage, options)


## Klingenfarbe der Jedi für Hieb, Wurf und Einschlag.
func _sabre_color_for(type: String) -> Color:
	if type == "ahsoka":
		return Color(0.72, 1.0, 0.40)
	return Color(0.28, 0.62, 1.0)


## Sofortiger Nahkampftreffer mit dem Lichtschwert: Panzerung zählt nur teilweise.
func _resolve_sabre_melee(tower: Tower, target: Enemy, st: Dictionary) -> void:
	var pierce := clampf(float(st.get("armor_pierce", 0.0)), 0.0, 1.0)
	var applied := GameData.hit_damage(tower.damage, target.get_armor() * (1.0 - pierce))
	target.take_damage(applied)
	_combat_fx.play_hit(_combat_impact_point(target), false, 1.25, _sabre_color_for(tower.get_type()))
	if not target.is_alive():
		_credit_kill(tower, 1)


## Treffer eines zielsuchenden Projektils: Schaden ist bereits im Projektil angewendet.
func _on_projectile_hit(projectile: Projectile, target: Enemy, _damage: float) -> void:
	if _game_over or target == null or not is_instance_valid(target):
		return
	var ion := projectile.get_kind() == "ion"
	_combat_fx.play_hit(_combat_impact_point(target), ion, 1.3 if ion else 1.0)
	if not target.is_alive():
		_credit_kill(projectile.get_tower(), 1)


## Einschlag eines geworfenen Lichtschwerts: Schaden für jeden lebenden Gegner im Radius.
## Die Klinge durchdringt einen Großteil der Panzerung (armor_pierce).
func _on_projectile_exploded(projectile: Projectile, position: Vector3) -> void:
	if _game_over:
		return
	var splash := projectile.get_splash()
	var hits := Combat.splash_targets(get_active_enemies(), position, splash)
	var armor_factor := 1.0 - clampf(projectile.get_armor_pierce(), 0.0, 1.0)
	var kills := 0
	for enemy in hits:
		var applied := GameData.hit_damage(projectile.get_damage(), enemy.get_armor() * armor_factor)
		enemy.take_damage(applied)
		if not enemy.is_alive():
			kills += 1
	if projectile.is_sabre():
		_combat_fx.play_sabre_explosion(position, maxf(splash, 0.8), projectile.get_sabre_color())
	else:
		_combat_fx.play_artillery_explosion(position, maxf(splash, 0.8))
	if kills > 0:
		_credit_kill(projectile.get_tower(), kills)


func _combat_impact_point(enemy: Enemy) -> Vector3:
	return enemy.global_position + Vector3(0.0, clampf(enemy.health_bar_height * 0.45, 0.6, 2.0), 0.0)


func _credit_kill(tower: Tower, count: int) -> void:
	if count <= 0 or tower == null or not is_instance_valid(tower):
		return
	tower.kills += count
	if _selected_tower == tower:
		_refresh_tower_dock()


func _on_enemy_died(enemy: Enemy) -> void:
	# Belohnung und Todeseffekte genau einmal (died feuert einmal je Gegner).
	economy.earn(enemy.reward)
	if enemy.is_boss():
		hud.hide_boss_bar()
	_combat_fx.play_death(enemy)
	# Belohnungstext knapp über dem Modell (nicht über der Boss-Leiste), steigt dann auf.
	_combat_fx.play_reward(enemy.global_position + Vector3(0.0, enemy.health_bar_height * 0.55 + 0.35, 0.0), "+%d" % enemy.reward)
	# Laufende Todesanimation: Freigabe in den Pool erst nach death_finished.
	if not enemy.is_dying():
		_enemy_pool.release(enemy)
	wave_manager.notify_enemy_resolved()
	_update_wave_progress()


func _on_enemy_death_finished(enemy: Enemy) -> void:
	_enemy_pool.release(enemy)


func _on_enemy_health_changed(enemy: Enemy, health: float, max_health: float) -> void:
	if enemy.is_boss() and enemy.is_alive():
		var title := "%s  ·  %d / %d" % [enemy.display_name, int(ceil(health)), int(round(max_health))]
		hud.update_boss_bar(title, clampf(health / maxf(max_health, 1.0), 0.0, 1.0))


func _show_boss_bar(enemy: Enemy) -> void:
	var title := "%s  ·  %d / %d" % [enemy.display_name, int(ceil(enemy.health)), int(round(enemy.max_health))]
	hud.show_boss_bar(title, clampf(enemy.health / maxf(enemy.max_health, 1.0), 0.0, 1.0))


func _on_enemy_reached_goal(enemy: Enemy) -> void:
	var damage := enemy.damage_to_base
	if enemy.is_boss():
		hud.hide_boss_bar()
	_enemy_pool.release(enemy)
	economy.lose_lives(damage)
	if not _game_over:
		wave_manager.notify_enemy_resolved()
		_update_wave_progress()


func _on_depleted() -> void:
	_finish_battle(false)


func _finish_battle(victory: bool) -> void:
	if _game_over:
		return
	_game_over = true
	_victory = victory
	_auto_timer = 0.0
	set_selected_tower(null)
	_build_type = ""
	if _placement_preview != null:
		_placement_preview.hide_preview()
	if not victory:
		wave_manager.abort()
		_release_all_enemies()
		projectile_pool.cancel_all()
		_combat_fx.clear_all()
		_stop_towers()
	hud.set_enemies_remaining(0)
	hud.set_towers(towers_root.get_child_count())
	if victory:
		hud.show_all_waves_done()
	else:
		hud.show_wave_stopped()
	_refresh_build_state()
	hud.show_end_overlay(victory, maxi(1, wave_manager.current_wave), economy.lives)
	_update_time_scale()


func _release_all_enemies() -> void:
	for node in _enemy_pool.active_nodes():
		var enemy := node as Enemy
		if enemy != null:
			enemy.deactivate()
		_enemy_pool.release(node)
	hud.hide_boss_bar()


func _stop_towers() -> void:
	for child in towers_root.get_children():
		var tower := child as Tower
		if tower != null:
			tower.set_physics_process(false)
