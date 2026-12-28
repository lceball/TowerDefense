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
const TOWER_VISUAL_POOL_SCRIPT := preload("res://scripts/entities/tower_visual_pool.gd")
const VISUAL_WARMUP_SCRIPT := preload("res://scripts/game/visual_warmup.gd")
const SPACE_BACKDROP_SCRIPT := preload("res://scripts/world/space_backdrop.gd")
const GALAXY_SELECTION_SCENE := preload("res://scenes/galaxy_selection.tscn")
const HEADQUARTERS_SCENE := preload("res://scenes/headquarters.tscn")
const SKILL_PANEL_SCRIPT := preload("res://scripts/ui/skill_tree_panel.gd")
const SAVE_SLOTS_PANEL_SCRIPT := preload("res://scripts/ui/save_slots_panel.gd")
## Dauer der Ionenschwäche nach Ionentreffern (Sekunden, Grundlage für „Kontrollierter Angriff").
const ION_WEAK_TIME := 3.5
## Gegnertypen mit eigenem Ersthinweis (einmal je Schlacht, als Toast in der Warteschlange).
const INTRO_HINT_TYPES: Array[String] = ["scout", "shield_bearer", "technician", "atAt"]
## Synergie-Markboni (relativ; werden mit synergy_power_mult des Turms skaliert).
const SYNERGY_CLONE_MARK_BONUS := 0.25
const SYNERGY_SUPPORT_MARK_BONUS := 0.15
const SYNERGY_CONTROLLED_MARK_BONUS := 0.30
const SYNERGY_CONTROLLED_PUSH_BONUS := 0.25
## Zusätzliche Slow-Dauer des Machtstoßes gegen ionengeschwächte Gegner (Sekunden).
const PUSH_SLOW_DURATION_BONUS := 0.8
## Phase 2: Takt des Eisflächen-Ereignisses (4 Hz) und dessen Verlangsamungsfaktor.
const ICE_TICK_INTERVAL := 0.25
## Phase 2: Reichweitenfaktor des Schneesturm-Ereignisses (Türme −20 %).
const BLIZZARD_RANGE_MULT := 0.8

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
## Neue Hologramm-Planetenauswahl (3D-Projektor). `campaign_screen` bleibt als Alias
## auf dieselbe Instanz erhalten, damit bestehende Prüfungen weiter funktionieren.
var galaxy_selection: GalaxySelection = null
var campaign_screen: GalaxySelection = null
## Phase 3: Interaktives 3D-Hauptquartier (Hub zwischen Hauptmenue, Planetenauswahl und Missionen).
var headquarters: Headquarters = null
## True, solange die Planetenauswahl ueber den Strategietisch des Hauptquartiers geoeffnet wurde.
var _galaxy_from_hq: bool = false
## Gewaehltes Level fuer den naechsten HQ-Besuch (z. B. nach einer Mission).
var _hq_selected_level_hint: String = ""

var _enemy_pool: NodePool
var _combat_fx: CombatFX = null
var _placement_preview: Node3D = null
## Vorrat fertig gebauter Turmmodelle (verhindert Bau-Ruckler beim Auswählen/Platzieren).
var _tower_visual_pool: TowerVisualPool = null
## Hält nach Grafikwechseln die Render-Pipelines der Turm-/Gegnermodelle warm.
var _visual_warmup: VisualWarmup = null
var _warmup_graphics_signature: String = ""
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
var _display_confirm: DisplayConfirmDialog = null
var _pending_display: Dictionary = {}
var _texture_materials_updated: int = 0
var audio: AudioManager = null
var _enemy_loops: Dictionary = {}
var _boss_health_stage: Dictionary = {}
var _last_resources_audio: int = -1
var _quitting: bool = false
## Schlachtstatistik nur für die Endbildschirme (verändert keine Spielwerte).
var _battle_credits_earned: int = 0
var _battle_kills: int = 0
var _battle_enemy_deaths: int = 0
var _battle_towers_built: int = 0
var _last_resource_value: int = -1

# --- Kampfsystem-Overhaul: Fraktion, Fortschritt, Synergien, Support, Fähigkeiten ------
var _faction_id: String = EnemyFactionData.DEFAULT_FACTION_ID
var _progress: CampaignProgress = null
## Aktives Hoth-Level der Planetenkampagne (sechs Level, siehe HothLevels).
var current_level_id: String = HothLevels.DEFAULT_LEVEL_ID
var current_level: Dictionary = {}
var _level_start_credits: int = STARTING_RESOURCES
var _level_start_lives: int = STARTING_LIVES
var _skill_panel: SkillTreePanel = null
var _paused_for_skill_tree: bool = false
var _synergy_state: Dictionary = {"active": {}, "by_tower": {}, "active_ids": []}
var _active_synergy_ids: Array = []
var _intro_hints_shown: Dictionary = {}
var _aura_sources: Array[Enemy] = []
var _repair_fx_timers: Dictionary = {}
var _ability_ready_flags: Dictionary = {}
var _refreshing_auras: bool = false

# --- Phase 2: Kampagnen-Speichersystem (drei Speicherplätze, Autosave, Checkpoints) ------
var save_manager: SaveManager = null
var save_slots_panel: SaveSlotsPanel = null
## Aktiver Speicherplatz 1..3 (0 = keiner; im Legacy-Testmodus oder ohne Speicherrecht).
var active_slot: int = 0
var _playtime_base: float = 0.0
var _playtime_session: float = 0.0
var _manual_save_pending: bool = false
var _last_save_ok: bool = true
var _last_checkpoint_wave: int = -1
var _last_checkpoint_level: String = ""
var _last_checkpoint_saved_at: String = ""

# --- Phase 2: Routen, dynamische Ereignisse, Vorbereitungsfenster, Missionsziele ------
var dynamic_events: DynamicEventManager = null
var objectives: MissionObjectives = null
var _prep_active: bool = false
var _prep_completed_wave: int = 0
var _prep_clear_bonus: int = 0
var _battle_time: float = 0.0
var _boss_phase_lock_left: float = 0.0
var _active_event_zone: Dictionary = {}
var _event_ice_slow: float = 0.65
var _event_ice_radius: float = 3.2
var _ice_tick_accum: float = 0.0
var _event_ui_key: String = ""
var _support_accum: float = 0.0


## Vor dem Erzeugen der Szene: Anisotropie-Stärke (globale Projekteinstellung) setzen.
func _enter_tree() -> void:
	settings.load_from_disk()
	GameSettings.apply_aniso_project_setting(str(settings.data["graphics"]["aniso"]))


func _ready() -> void:
	audio = AudioManager.new()
	audio.name = "Audio"
	add_child(audio)
	_enemy_pool = NodePool.new(_create_enemy, map.path, ENEMY_POOL_INITIAL)
	# Originalwellen aus GameData (zehn benannte Wellen, datengetrieben im WaveManager).
	wave_manager.set_wave_definitions(GameData.WAVES)
	_combat_fx = CombatFX.new()
	_combat_fx.name = "CombatFX"
	add_child(_combat_fx)
	_tower_visual_pool = TOWER_VISUAL_POOL_SCRIPT.new()
	_tower_visual_pool.name = "TowerVisualPool"
	add_child(_tower_visual_pool)
	# Vorlagen aller Turmmodelle einmal beim Laden bauen, nicht erst beim Grafikwechsel/Warm-up.
	_tower_visual_pool.prewarm()
	_placement_preview = PLACEMENT_PREVIEW_SCRIPT.new()
	_placement_preview.name = "PlacementPreview"
	_placement_preview.visible = false
	add_child(_placement_preview)
	_visual_warmup = VISUAL_WARMUP_SCRIPT.new()
	_visual_warmup.name = "VisualWarmup"
	add_child(_visual_warmup)
	_visual_warmup.setup(self, _tower_visual_pool, _placement_preview as PlacementPreview, camera as Camera3D)
	_space_backdrop = SPACE_BACKDROP_SCRIPT.new()
	_space_backdrop.name = "SpaceBackdrop"
	_space_backdrop.visible = false
	add_child(_space_backdrop)
	projectile_pool.projectile_hit.connect(_on_projectile_hit)
	projectile_pool.projectile_exploded.connect(_on_projectile_exploded)
	# Zentraler Schadensauflöser: Schildträger-Aura, Energieschilde, Bossphasen-Schild,
	# Synergie-Markierungen und Ionen-Effekte laufen für alle Projektile über _apply_damage.
	projectile_pool.damage_resolver = Callable(self, "_resolve_projectile_damage")
	_init_save_system()

	# Phase 2: zentrale Manager für dynamische Ereignisse und Missionsziele.
	dynamic_events = DynamicEventManager.new()
	dynamic_events.name = "DynamicEvents"
	add_child(dynamic_events)
	dynamic_events.event_warned.connect(_on_event_warned)
	dynamic_events.event_started.connect(_on_event_started)
	dynamic_events.event_finished.connect(_on_event_finished)
	dynamic_events.reinforcements_requested.connect(_on_event_reinforcements)
	dynamic_events.supply_arrival.connect(_on_event_supply_arrival)
	objectives = MissionObjectives.new()
	objectives.changed.connect(_on_objectives_changed)
	objectives.completed.connect(_on_objective_completed)
	objectives.failed.connect(_on_objective_failed)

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
	hud.pause_pressed.connect(open_pause_menu)
	hud.sell_pressed.connect(_on_sell_pressed)
	hud.new_game_pressed.connect(_on_restart_pressed)
	hud.main_menu_pressed.connect(_return_to_menu)
	hud.campaign_pressed.connect(_on_end_campaign_pressed)
	hud.ability_pressed.connect(_on_ability_pressed)
	hud.skill_tree_pressed.connect(_on_skill_tree_pressed)

	main_menu.start_pressed.connect(_on_menu_start_pressed)
	main_menu.continue_pressed.connect(_on_continue_pressed)
	main_menu.slots_pressed.connect(func() -> void: _on_save_slots_pressed())
	main_menu.settings_pressed.connect(func() -> void: open_settings())
	main_menu.help_pressed.connect(func() -> void: open_guide_from_menu())
	main_menu.quit_pressed.connect(_on_quit_pressed)
	main_menu.slot_continue_requested.connect(_on_slot_continue_requested)
	main_menu.slot_new_campaign_requested.connect(_on_slot_new_campaign_requested)
	main_menu.ui_sound_requested.connect(_on_menu_ui_sound_requested)

	pause_menu = PAUSE_MENU_SCRIPT.new()
	pause_menu.name = "PauseMenu"
	add_child(pause_menu)
	pause_menu.resume_pressed.connect(close_pause_menu)
	pause_menu.settings_pressed.connect(_on_pause_settings)
	pause_menu.guide_pressed.connect(func() -> void: open_guide(false, true))
	pause_menu.save_pressed.connect(_on_save_pressed)
	pause_menu.new_game_pressed.connect(func() -> void: _on_restart_pressed())
	pause_menu.main_menu_pressed.connect(_return_to_menu)
	pause_menu.quit_pressed.connect(_on_quit_pressed)

	guide_panel = GUIDE_PANEL_SCRIPT.new()
	guide_panel.name = "GuidePanel"
	add_child(guide_panel)
	guide_panel.closed.connect(_on_guide_closed)

	galaxy_selection = GALAXY_SELECTION_SCENE.instantiate() as GalaxySelection
	galaxy_selection.name = "GalaxySelection"
	add_child(galaxy_selection)
	campaign_screen = galaxy_selection
	galaxy_selection.mission_started.connect(_on_campaign_mission_started)
	galaxy_selection.back_pressed.connect(_on_campaign_back)
	galaxy_selection.set_progress(_progress)
	_apply_galaxy_settings()

	headquarters = HEADQUARTERS_SCENE.instantiate() as Headquarters
	headquarters.name = "Headquarters"
	add_child(headquarters)
	headquarters.strategy_table_requested.connect(_on_hq_strategy_table_requested)
	headquarters.mission_start_requested.connect(_on_hq_mission_start_requested)
	headquarters.resume_checkpoint_requested.connect(_on_hq_resume_checkpoint_requested)
	headquarters.main_menu_requested.connect(_on_hq_main_menu_requested)
	headquarters.settings_requested.connect(_on_hq_settings_requested)
	headquarters.ui_sound_requested.connect(_on_hq_ui_sound_requested)
	_apply_hq_settings()

	_skill_panel = SKILL_PANEL_SCRIPT.new()
	_skill_panel.name = "SkillTreePanel"
	add_child(_skill_panel)
	_skill_panel.unlock_requested.connect(_on_skill_unlock_requested)
	_skill_panel.reset_requested.connect(_on_skill_reset_requested)
	_skill_panel.closed.connect(_on_skill_tree_closed)

	save_slots_panel = SAVE_SLOTS_PANEL_SCRIPT.new()
	save_slots_panel.name = "SaveSlotsPanel"
	add_child(save_slots_panel)
	save_slots_panel.continue_requested.connect(_on_slot_continue_requested)
	save_slots_panel.new_campaign_requested.connect(_on_slot_new_campaign_requested)
	save_slots_panel.close_requested.connect(_on_save_slots_closed)

	settings_panel.applied.connect(_on_settings_applied)
	settings_panel.cancelled.connect(_on_settings_cancelled)
	settings_panel.preview_changed.connect(_on_settings_preview)
	settings_panel.return_to_menu_requested.connect(_return_to_menu)
	_display_confirm = DisplayConfirmDialog.new()
	_display_confirm.name = "DisplayConfirm"
	add_child(_display_confirm)
	_display_confirm.confirmed.connect(_confirm_display_change)
	_display_confirm.reverted.connect(_revert_display_change)

	camera.set_height_probe(Callable(map.get_terrain(), "height_at"))
	snow.bind(settings)
	settings.changed.connect(_on_settings_changed)
	settings.load_from_disk()
	settings.apply_current()
	# Beenden über das Fensterkreuz läuft über denselben geordneten Pfad wie „Spiel beenden“.
	get_tree().auto_accept_quit = false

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


## „Spiel starten“ im Hauptmenü: richtet den Speicherplatz ein und öffnet das Hauptquartier.
func _on_menu_start_pressed() -> void:
	if mode != Mode.MENU:
		return
	if settings_panel.is_open() or is_guide_open() or (save_slots_panel != null and save_slots_panel.is_open()):
		return
	if galaxy_selection != null and galaxy_selection.is_open():
		return
	if headquarters != null and headquarters.is_open():
		return
	if not _ensure_slot_for_campaign_start():
		return
	_open_headquarters()


## Öffnet das 3D-Hauptquartier über dem Hauptmenü (Hub zwischen Menü und Kampagne).
func _open_headquarters(selected_level_id: String = "") -> bool:
	if mode != Mode.MENU or headquarters == null:
		return false
	if settings_panel.is_open() or is_guide_open() or (save_slots_panel != null and save_slots_panel.is_open()):
		return false
	if galaxy_selection != null and galaxy_selection.is_open():
		return false
	if active_slot <= 0 and save_manager != null and save_manager.storage_allowed() and not SaveManager.legacy_compat_mode():
		if not _ensure_slot_for_campaign_start():
			return false
	_galaxy_from_hq = false
	if galaxy_selection != null:
		galaxy_selection.close_instant()
	_apply_hq_settings()
	var suggested := selected_level_id
	if not HothLevels.has_level(suggested):
		suggested = _hq_selected_level_hint if HothLevels.has_level(_hq_selected_level_hint) else _hq_suggested_level_id()
	main_menu.close_instant()
	headquarters.open(_progress, _hq_context(suggested))
	if audio != null:
		audio.play("ui_open")
		audio.set_ambience_state("hq")
		audio.play_music("campaign")
	return true


## Naechste sinnvolle Mission: erste freigeschaltete, noch offene Mission; sonst die letzte freie.
func _hq_suggested_level_id() -> String:
	if _progress != null:
		for lid in HothLevels.ORDER:
			if _progress.is_unlocked("hoth", lid) and not _progress.is_completed("hoth", lid):
				return lid
		for i in range(HothLevels.ORDER.size() - 1, -1, -1):
			var lid2 := HothLevels.ORDER[i]
			if _progress.is_unlocked("hoth", lid2):
				return lid2
	return HothLevels.DEFAULT_LEVEL_ID


## Kontext fuer das Hauptquartier: Speicherplatz, Checkpoint und Missionsvorschlag.
## Alle Werte kommen aus SaveManager/CampaignProgress; das HQ speichert nichts selbst.
func _hq_context(suggested: String = "") -> Dictionary:
	var ctx := {
		"slot_label": "Lokaler Fortschritt",
		"has_checkpoint": false,
		"checkpoint_level_id": "",
		"checkpoint_level_name": "",
		"checkpoint_wave": 0,
		"suggested_level_id": suggested if HothLevels.has_level(suggested) else _hq_suggested_level_id(),
	}
	if active_slot > 0 and save_manager != null and save_manager.storage_allowed():
		ctx["slot_label"] = "Speicherplatz %d" % active_slot
		var info := save_manager.slot_info(active_slot)
		if bool(info.get("has_checkpoint", false)):
			ctx["has_checkpoint"] = true
			ctx["checkpoint_level_id"] = str(info.get("checkpoint_level_id", ""))
			ctx["checkpoint_level_name"] = str(info.get("checkpoint_level_name", ""))
			ctx["checkpoint_wave"] = int(info.get("checkpoint_wave", 0))
	return ctx


func get_headquarters() -> Headquarters:
	return headquarters


func is_headquarters_open() -> bool:
	return headquarters != null and headquarters.is_open()


## Strategietisch: oeffnet die bestehende 3D-Planetenauswahl ueber dem Hauptquartier.
func _on_hq_strategy_table_requested() -> void:
	if mode != Mode.MENU or headquarters == null or not headquarters.is_open():
		return
	_open_campaign(true)


## Missionsstart aus der Besprechung: nutzt die bestehende Freischaltungspruefung und
## die bestehende Startlogik (start_new_game).
func _on_hq_mission_start_requested(level_id: String) -> void:
	if mode != Mode.MENU or headquarters == null or not headquarters.is_open():
		return
	if not HothLevels.has_level(level_id):
		return
	if _progress != null and not _progress.is_unlocked("hoth", level_id):
		if audio != null:
			audio.play("ui_error")
		return
	_hq_selected_level_hint = level_id
	start_new_game(level_id)


## „Einsatz fortsetzen“ im Hauptquartier: laedt den Checkpoint aus dem aktiven Slot
## und nimmt die Schlacht ueber die bestehende Checkpoint-Wiederaufnahme wieder auf.
func _on_hq_resume_checkpoint_requested() -> void:
	if mode != Mode.MENU or headquarters == null or not headquarters.is_open():
		return
	if save_manager == null or active_slot <= 0 or not save_manager.storage_allowed() or SaveManager.legacy_compat_mode():
		headquarters.refresh(_progress, _hq_context(_hq_selected_level_hint))
		return
	var res := save_manager.load_slot(active_slot)
	if not bool(res.get("ok", false)):
		headquarters.refresh(_progress, _hq_context(_hq_selected_level_hint))
		return
	var data: Dictionary = res["data"]
	_apply_save_data(data, active_slot, false)
	var checkpoint: Dictionary = data.get("active_checkpoint", {}) if data.get("active_checkpoint") is Dictionary else {}
	if checkpoint.is_empty() or not HothLevels.has_level(str(checkpoint.get("level_id", ""))):
		headquarters.refresh(_progress, _hq_context(_hq_selected_level_hint))
		return
	_start_checkpoint_battle(checkpoint)


func _on_hq_main_menu_requested() -> void:
	if mode != Mode.MENU:
		return
	if audio != null:
		audio.play("ui_back")
	_enter_menu(false)


func _on_hq_settings_requested() -> void:
	if mode != Mode.MENU or headquarters == null or not headquarters.is_open():
		return
	headquarters.set_input_enabled(false)
	open_settings()


func _on_hq_ui_sound_requested(event_name: String) -> void:
	if audio != null and not event_name.is_empty() and AudioDefs.events().has(event_name):
		audio.play(event_name)


## Hover-/Klicklaute des Hauptmenüs über dieselbe UI-Sound-Architektur wie im HQ.
func _on_menu_ui_sound_requested(event_name: String) -> void:
	if audio != null and not event_name.is_empty() and AudioDefs.events().has(event_name):
		audio.play(event_name)


## Öffnet die bestehende holografische Planetenauswahl. `from_hq` = über den
## Strategietisch des Hauptquartiers (Zurück führt dann wieder ins HQ statt ins Menü).
## Ohne aktiven Speicherplatz wird im Normalbetrieb automatisch eine neue Kampagne im
## ersten freien Speicherplatz begonnen; sind alle drei belegt, öffnet sich die Auswahl.
func _open_campaign(from_hq: bool = false) -> void:
	if mode != Mode.MENU or galaxy_selection == null or galaxy_selection.is_open():
		return
	if settings_panel.is_open() or is_guide_open() or (save_slots_panel != null and save_slots_panel.is_open()):
		return
	if not _ensure_slot_for_campaign_start():
		if from_hq and headquarters != null and headquarters.is_open():
			headquarters.set_galaxy_open(false)
		return
	_apply_galaxy_settings()
	galaxy_selection.set_progress(_progress)
	if from_hq and headquarters != null and headquarters.is_open():
		_galaxy_from_hq = true
		headquarters.set_galaxy_open(true)
	else:
		_galaxy_from_hq = false
		if headquarters != null:
			headquarters.close_instant()
		main_menu.close_animated()
	galaxy_selection.open()
	if audio != null:
		audio.play("ui_open")
		audio.play_music("campaign")


# =====================================================================================
#  Phase 2: Speichersystem – Initialisierung, Speicherplätze, Autosave, Checkpoints
# =====================================================================================

## Lädt beim Start den letzten gültigen Speicherplatz (bzw. migriert die alte
## CampaignProgress-Datei) und bindet den Kampagnenfortschritt an das Spiel.
func _init_save_system() -> void:
	_progress = CampaignProgress.new()
	save_manager = SaveManager.new()
	active_slot = 0
	_playtime_base = 0.0
	_playtime_session = 0.0
	if not save_manager.storage_allowed():
		_progress = CampaignProgress.new()
		return
	if not SaveManager.legacy_compat_mode():
		save_manager.migrate_legacy_if_needed()
	var slot_id := save_manager.last_slot()
	if slot_id > 0:
		var res := save_manager.load_slot(slot_id)
		if bool(res.get("ok", false)):
			_apply_save_data(res["data"] as Dictionary, slot_id, false)
			return
	if SaveManager.legacy_compat_mode():
		# Bisheriges Verhalten für Tests/QA mit EB_PROGRESS_PATH (ohne Speicherordner):
		# Fortschritt wie früher direkt laden, aber keine echten Speicherplätze anzeigen.
		active_slot = 0
		_progress = CampaignProgress.load_default()


## Bindet einen geladenen Spielstand an das laufende Spiel, ohne die CampaignProgress-
## Instanz auszutauschen (laufende Referenzen, z. B. Tests, bleiben gültig).
func _apply_save_data(data: Dictionary, slot_id: int, keep_session_time: bool = false) -> void:
	if _progress == null:
		_progress = CampaignProgress.new()
	if data.get("campaign_data") is Dictionary:
		_progress.from_dict(data["campaign_data"] as Dictionary)
	if data.get("mission_records") is Dictionary:
		_progress.apply_mission_records(data["mission_records"] as Dictionary)
	active_slot = slot_id
	var lp: Dictionary = data.get("level_progress", {}) if data.get("level_progress") is Dictionary else {}
	_playtime_base = maxf(0.0, float(lp.get("playtime_seconds", 0.0)))
	if not keep_session_time:
		_playtime_session = 0.0
	if galaxy_selection != null:
		galaxy_selection.set_progress(_progress)
	_refresh_menu_save_state()


## Aktualisiert „Fortsetzen" und die Speicherplatz-Zeile im Hauptmenü nach echtem Zustand.
func _refresh_menu_save_state() -> void:
	if main_menu == null or save_manager == null:
		return
	var occupied := 0
	if SaveManager.legacy_compat_mode():
		occupied = 0
	elif save_manager.storage_allowed():
		for s in range(1, SaveManager.SLOT_COUNT + 1):
			if FileAccess.file_exists(save_manager.slot_path(s)):
				occupied += 1
	var slots_sub := "%d von %d Speicherplätzen belegt" % [occupied, SaveManager.SLOT_COUNT]
	var has_continue := false
	var continue_sub := ""
	var last := save_manager.last_slot()
	if last > 0:
		var info := save_manager.slot_info(last)
		if bool(info.get("occupied", false)):
			has_continue = true
			if bool(info.get("has_checkpoint", false)):
				continue_sub = "Platz %d · %s · Welle %d" % [last, _short_level_name(str(info.get("checkpoint_level_id", ""))), int(info.get("checkpoint_wave", 0))]
			else:
				continue_sub = "Platz %d · %s · %s" % [last, str(info.get("planet_name", "Hoth")), str(info.get("last_level_name", ""))]
		elif bool(info.get("corrupt", false)):
			slots_sub = "Platz %d beschädigt · Sicherung prüfen" % last
	main_menu.set_save_state(has_continue, continue_sub, slots_sub)
	if save_manager != null:
		main_menu.set_slot_summaries(save_manager.list_slots())


func _short_level_name(level_id: String) -> String:
	var def := CampaignData.get_level("hoth", level_id)
	return str(def.get("name", level_id))


## „Spiel starten": ohne aktiven Speicherplatz wird eine neue Kampagne im ersten freien
## Platz begonnen. Sind alle Plätze belegt oder beschädigt, öffnet sich die Speicherplatzwahl.
func _ensure_slot_for_campaign_start() -> bool:
	if active_slot > 0 and _progress != null:
		return true
	if save_manager == null or not save_manager.storage_allowed():
		return true
	if SaveManager.legacy_compat_mode():
		if active_slot == 0:
			active_slot = 1
		return true
	if save_manager.last_slot() > 0:
		var last_res := save_manager.load_slot(save_manager.last_slot())
		if bool(last_res.get("ok", false)):
			_apply_save_data(last_res["data"] as Dictionary, save_manager.last_slot(), false)
			return true
	var infos := save_manager.list_slots()
	for info in infos:
		if bool(info.get("empty", false)) and not bool(info.get("backup_available", false)):
			var slot_id := int(info.get("slot_id", 0))
			var res := save_manager.create_new_campaign(slot_id, false)
			if bool(res.get("ok", false)):
				_apply_save_data(res["data"] as Dictionary, slot_id, false)
				return true
	_on_save_slots_pressed("Alle Speicherplätze sind belegt. Wähle einen Platz zum Fortsetzen oder überschreibe ihn.", true)
	return false


## „Fortsetzen": lädt den zuletzt verwendeten gültigen Speicherplatz und stellt entweder
## den sicheren Checkpoint oder die Kampagnenkarte wieder her.
func _on_continue_pressed() -> void:
	if mode != Mode.MENU or save_manager == null or galaxy_selection == null:
		return
	if galaxy_selection.is_open() or settings_panel.is_open() or is_guide_open() or (save_slots_panel != null and save_slots_panel.is_open()):
		return
	if headquarters != null and headquarters.is_open():
		return
	var slot_id := save_manager.continue_slot()
	if slot_id <= 0:
		var last := save_manager.last_slot()
		if last > 0:
			var info := save_manager.slot_info(last)
			var msg := "Spielstand auf Speicherplatz %d konnte nicht geladen werden. %s" % [last, "Eine Sicherung ist vorhanden und kann wiederhergestellt werden." if bool(info.get("backup_available", false)) else "Der Spielstand ist beschädigt."]
			_on_save_slots_pressed(msg, false)
		else:
			_on_save_slots_pressed("Keine gespeicherten Kampagnen vorhanden.", false)
		_refresh_menu_save_state()
		return
	_load_and_resume_slot(slot_id)


func _load_and_resume_slot(slot_id: int) -> bool:
	var res := save_manager.load_slot(slot_id)
	if not bool(res.get("ok", false)):
		if save_slots_panel != null:
			save_slots_panel.open(save_manager, active_slot, str(res.get("message", "Spielstand konnte nicht geladen werden.")), false)
		return false
	var data: Dictionary = res["data"]
	_apply_save_data(data, slot_id, false)
	if save_slots_panel != null:
		save_slots_panel.close()
	if audio != null:
		audio.play("ui_confirm")
	# Phase 3: Fortsetzen oeffnet immer das Hauptquartier. Ein vorhandener Checkpoint
	# wird dort in der Missionsbesprechung angezeigt und ueber „Einsatz fortsetzen“
	# ueber die bestehende Checkpoint-Wiederaufnahme geladen.
	_hq_selected_level_hint = ""
	_open_headquarters()
	return true


## Öffnet die Speicherplatz-Auswahl aus dem Hauptmenü (Kampagne laden / Fehlerfall).
func _on_save_slots_pressed(message: String = "", ok: bool = true) -> void:
	if mode != Mode.MENU or save_slots_panel == null:
		return
	if settings_panel.is_open() or is_guide_open():
		return
	if headquarters != null and headquarters.is_open():
		return
	# Hauptmenü bleibt als Brückenkulisse stehen; die Kamera steht an der Datenkonsole.
	if main_menu.is_open():
		main_menu.enter_station_view("archive", false)
	else:
		main_menu.close_instant()
	if galaxy_selection != null and galaxy_selection.is_open():
		galaxy_selection.close_instant()
	save_slots_panel.open(save_manager, active_slot, message, ok)
	if audio != null:
		audio.play("ui_open")


func _on_save_slots_closed() -> void:
	if save_slots_panel != null:
		save_slots_panel.close()
	# Wurde der aktive Speicherplatz im Menü gelöscht, beginnt „Spiel starten" wieder frisch.
	if mode == Mode.MENU and active_slot > 0 and save_manager != null and save_manager.storage_allowed() and not SaveManager.legacy_compat_mode():
		var info := save_manager.slot_info(active_slot)
		if not bool(info.get("occupied", false)):
			active_slot = 0
			_playtime_base = 0.0
			_playtime_session = 0.0
			if _progress != null:
				_progress.from_dict(CampaignProgress.new().to_dict())
			if galaxy_selection != null:
				galaxy_selection.set_progress(_progress)
	if mode == Mode.MENU and galaxy_selection != null and not galaxy_selection.is_open():
		_refresh_menu_save_state()
		main_menu.open(true)
		if audio != null:
			audio.play("ui_back")
			audio.play_music("menu")


func _on_slot_continue_requested(slot_id: int) -> void:
	if save_manager == null:
		return
	_load_and_resume_slot(slot_id)


func _on_slot_new_campaign_requested(slot_id: int) -> void:
	if save_manager == null:
		return
	var res := save_manager.create_new_campaign(slot_id, true)
	if not bool(res.get("ok", false)):
		if save_slots_panel != null:
			save_slots_panel.refresh()
			save_slots_panel.set_banner(str(res.get("message", "Neue Kampagne konnte nicht angelegt werden.")), false)
		return
	_apply_save_data(res["data"] as Dictionary, slot_id, false)
	if save_slots_panel != null:
		save_slots_panel.close()
	if audio != null:
		audio.play("ui_confirm")
	_hq_selected_level_hint = ""
	_open_headquarters()


func get_save_manager() -> SaveManager:
	return save_manager


func get_active_slot() -> int:
	return active_slot


func get_save_slots_panel() -> SaveSlotsPanel:
	return save_slots_panel


## Reicht die relevanten Anzeige-Optionen an die Hologramm-Auswahl weiter.
func _apply_galaxy_settings() -> void:
	if galaxy_selection == null:
		return
	var a11y: Dictionary = settings.data.get("a11y", {})
	var graphics: Dictionary = settings.data.get("graphics", {})
	galaxy_selection.set_reduce_motion(a11y.get("reduce_motion", false) == true)
	galaxy_selection.set_glow_enabled(graphics.get("glow", true) == true)


## Missionsstart aus der Hologramm-Auswahl: prüft Planet, Level und Freischaltung.
func _on_campaign_mission_started(planet_id: String, level_id: String) -> void:
	if planet_id != "hoth" or not HothLevels.has_level(level_id):
		if galaxy_selection != null:
			galaxy_selection.abort_start()
		return
	if _progress != null and not _progress.is_unlocked(planet_id, level_id):
		if galaxy_selection != null:
			galaxy_selection.abort_start()
		if hud != null:
			hud.toast("Level gesperrt – schließe zuerst das vorherige Level ab.")
		return
	start_new_game(level_id)


## Kompatibilitaets-Wrapper zum frueheren Kartenauswahl-Signal.
func _on_campaign_map_selected(planet_id: String, map_id: String) -> void:
	_on_campaign_mission_started(planet_id, map_id)


## Zurück aus der Hologramm-Auswahl: aus dem Strategietisch zurueck ins Hauptquartier,
## sonst wie bisher ins Hauptmenue.
func _on_campaign_back() -> void:
	if galaxy_selection != null:
		galaxy_selection.close_instant()
	if _galaxy_from_hq:
		_galaxy_from_hq = false
		if mode == Mode.MENU and headquarters != null and headquarters.is_open():
			headquarters.refresh(_progress, _hq_context(_hq_selected_level_hint))
			headquarters.set_galaxy_open(false)
			if audio != null:
				audio.play("ui_back")
				audio.set_ambience_state("hq")
				audio.play_music("campaign")
			return
	if mode == Mode.MENU:
		_refresh_menu_save_state()
		main_menu.open(true)
		if audio != null:
			audio.play("ui_back")
			audio.play_music("menu")


## Ergebnisbildschirm: kehrt in den Menuezustand zurueck und oeffnet das Hauptquartier.
## Die Missionsbesprechung zeigt dort den aktualisierten Kampagnenstand (Rekorde,
## Freischaltungen) direkt aus CampaignProgress/SaveManager.
func _on_end_campaign_pressed() -> void:
	if mode != Mode.PLAYING:
		return
	if audio != null:
		audio.play("ui_back")
	# Nach der Partie schlaegt die Besprechung die naechste offene Mission vor.
	_hq_selected_level_hint = ""
	_enter_menu(false)
	_open_headquarters()


## True, solange die Hologramm-Planetenauswahl sichtbar ist.
func is_campaign_open() -> bool:
	return galaxy_selection != null and galaxy_selection.is_open()


## True, solange die bestehende Planetenauswahl ueber den Strategietisch geoeffnet ist.
func is_galaxy_from_hq() -> bool:
	return _galaxy_from_hq


## Startet eine neue Schlacht (aus dem Hauptmenü oder vom End-Overlay).
## level_id = "" startet das aktuelle Level (Neustart); sonst wird das Level gewechselt.
func start_new_game(level_id: String = "") -> void:
	if not is_inside_tree():
		return
	if not level_id.is_empty() and HothLevels.has_level(level_id):
		current_level_id = level_id
	if headquarters != null:
		headquarters.close_instant()
	_galaxy_from_hq = false
	_clear_transient_state()
	_reset_world()
	_set_space_mode(false)
	mode = Mode.PLAYING
	if audio != null:
		audio.play("ui_start")
		audio.set_ambience_state("gameplay")
		audio.set_snow_level(str(settings.data["graphics"]["snow"]))
		audio.update_camera(camera.global_position)
	camera.go_to_gameplay(true)
	_autostart = settings.data["gameplay"]["auto_start_new"] == true
	_auto_timer = GameData.AUTOSTART_DELAY if _autostart else 0.0
	main_menu.close_animated()
	hud.hide_end_overlay()
	hud.play_enter()
	hud.set_situation_expanded(settings.data["gameplay"].get("situation_expanded", false) == true)
	_speed = _default_speed()
	hud.set_speed(_speed)
	_refresh_all_hud()
	_update_time_scale()
	_update_music_state()
	if hud != null and not current_level.is_empty():
		hud.toast_queued("%s · %s" % [str(current_level.get("name", current_level_id)), str(current_level.get("difficulty", ""))])
	# Modelle und Pipelines für die neue Schlacht vorwärmen (Fraktion kann wechseln).
	if _visual_warmup != null:
		_visual_warmup.request_warmup("battle")


## Neustart aus Pausenmenü oder End-Overlay: startet das aktuelle Level neu.
func _on_restart_pressed() -> void:
	if audio != null:
		audio.play("ui_restart")
	start_new_game(current_level_id)


func _enter_menu(initial: bool = false) -> void:
	mode = Mode.MENU
	if headquarters != null:
		headquarters.close_instant()
	_galaxy_from_hq = false
	_clear_transient_state()
	_reset_world()
	_set_space_mode(true)
	hud.hide_immediately()
	_refresh_menu_save_state()
	main_menu.open(not initial)
	camera.go_to_menu(not initial)
	_update_time_scale()
	if audio != null:
		audio.release_all_loops()
		audio.set_ambience_state("menu")
		audio.play_music("menu")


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
	if map != null:
		# Im Weltraum-Menü bleibt die ferne Dekoration unabhängig von der Sichtweite sichtbar.
		map.set_decor_space_mode(enabled)
	if snow != null:
		snow.set_space_suppressed(enabled)


func is_space_menu() -> bool:
	return _space_mode


func get_space_backdrop() -> Node3D:
	return _space_backdrop


func _return_to_menu() -> void:
	if mode == Mode.MENU:
		if headquarters != null and headquarters.is_open():
			_enter_menu(false)
		return
	if audio != null:
		audio.play("ui_back")
	_enter_menu(false)


func _on_quit_pressed() -> void:
	if _quitting:
		return
	_quitting = true
	AudioManager.play_ui("ui_quit")
	# Abschiedston kurz ausklingen lassen, dann Quellen geordnet freigeben.
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 300:
		await get_tree().process_frame
	if audio != null:
		audio.stop_all_sources()
	for i in 4:
		await get_tree().process_frame
	get_tree().quit()


func _clear_transient_state() -> void:
	_auto_paused = false
	_paused_for_settings = false
	_paused_for_menu = false
	_paused_for_guide = false
	_paused_for_skill_tree = false
	if _skill_panel != null:
		_skill_panel.close_instant()
	_reset_pointer_state()
	if settings_panel != null:
		settings_panel.close()
	if pause_menu != null:
		pause_menu.close()
	if guide_panel != null:
		guide_panel.close()
	if save_slots_panel != null:
		save_slots_panel.close()
	if galaxy_selection != null:
		galaxy_selection.close_instant()


func _reset_pointer_state() -> void:
	_left_down = false
	_right_down = false
	_middle_down = false
	_left_dragged = false
	_right_dragged = false
	_drag_pan_mode = false
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if camera != null:
		camera.end_drag()


func _reset_world() -> void:
	_last_resources_audio = -1
	_manual_save_pending = false
	_last_checkpoint_wave = -1
	_last_checkpoint_level = ""
	_last_checkpoint_saved_at = ""
	_battle_credits_earned = 0
	_battle_kills = 0
	_battle_enemy_deaths = 0
	_battle_towers_built = 0
	_last_resource_value = -1
	if audio != null:
		audio.release_loops_with_prefix("enemy_")
		audio.release_loops_with_prefix("tower_")
	_enemy_loops.clear()
	_boss_health_stage.clear()
	_intro_hints_shown.clear()
	_repair_fx_timers.clear()
	_aura_sources.clear()
	_ability_ready_flags.clear()
	_active_synergy_ids.clear()
	_synergy_state = {"active": {}, "by_tower": {}, "active_ids": []}
	_paused_for_skill_tree = false
	# Phase 2: Vorbereitung, Ereignisse und Ziele für die neue Schlacht zurücksetzen.
	_prep_active = false
	_prep_completed_wave = 0
	_prep_clear_bonus = 0
	_battle_time = 0.0
	_boss_phase_lock_left = 0.0
	_active_event_zone = {}
	_event_ice_slow = 0.65
	_event_ice_radius = 3.2
	_ice_tick_accum = 0.0
	_support_accum = 0.0
	if dynamic_events != null:
		dynamic_events.reset()
		dynamic_events.set_enabled(true)
	if objectives != null:
		objectives.reset()
	if hud != null:
		hud.hide_prep_window()
		hud.hide_event_banner()
		hud.set_wave_preview("", "")
	if _skill_panel != null:
		_skill_panel.close_instant()
	_refreshing_auras = false
	_faction_id = str(EnemyFactionData.faction_for_planet("hoth").get("id", EnemyFactionData.DEFAULT_FACTION_ID))
	hud.clear_toast_queue()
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
	if map != null:
		map.reset_dynamic_events()
	_apply_current_level()
	economy.reset(_level_start_credits, _level_start_lives)
	hud.hide_end_overlay()
	hud.set_speed(1)
	hud.set_autostart(false)
	hud.show_tower_idle()


## Lädt Routen, Wellen, Ereignisse, Ziele, Karte und Wirtschaft des aktiven Levels.
func _apply_current_level() -> void:
	if not HothLevels.has_level(current_level_id):
		current_level_id = HothLevels.DEFAULT_LEVEL_ID
	current_level = HothLevels.get_level(current_level_id)
	_level_start_credits = int(current_level.get("start_credits", STARTING_RESOURCES))
	_level_start_lives = int(current_level.get("lives", STARTING_LIVES))
	RouteData.apply_level(current_level_id)
	if map != null:
		map.apply_level(current_level_id)
	if dynamic_events != null:
		dynamic_events.configure_level(current_level.get("events", {}))
	if objectives != null:
		objectives.configure_level(current_level.get("objectives", {}))
	wave_manager.set_wave_definitions(current_level.get("waves", []))
	if hud != null:
		hud.set_level_name(str(current_level.get("short_name", current_level.get("name", "Echo Base"))))
	if galaxy_selection != null:
		galaxy_selection.set_progress(_progress)


## Gesamtzahl der Wellen des aktiven Levels (Fallback: Original-Wellen).
func _wave_total() -> int:
	if wave_manager != null and wave_manager.uses_definitions():
		return wave_manager.total_waves()
	return GameData.total_waves()


func get_current_level_id() -> String:
	return current_level_id


func get_current_level_def() -> Dictionary:
	return current_level


func _refresh_all_hud() -> void:
	hud.set_resources(economy.resources)
	hud.set_lives(economy.lives)
	hud.set_wave(wave_manager.current_wave, _wave_total())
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
	_refresh_route_display()


func _show_all_hp() -> bool:
	return settings.data["gameplay"]["show_all_hp"] == true


func _show_damage_numbers() -> bool:
	return settings.data["gameplay"]["show_damage_numbers"] == true


func _default_speed() -> int:
	var speed := int(settings.data["gameplay"].get("default_speed", 1))
	return clampi(speed, 1, int(GameData.SPEEDS[GameData.SPEEDS.size() - 1]))


func _hotkey_dict(keys: Dictionary = {}) -> Dictionary:
	if keys.is_empty():
		keys = settings.data["keys"]
	return {
		"clone_trooper": int(keys["clone_trooper"]),
		"clone_heavy": int(keys["clone_heavy"]),
		"ahsoka": int(keys["ahsoka"]),
		"anakin": int(keys["anakin"]),
	}


# --- Einstellungen ------------------------------------------------------------

## Wendet Kantenglättung, 3D-Renderauflösung, Skalierungsmodus, Texturfilter und Schatten
## auf das laufende Fenster an. Jede Option setzt eine echte Engine-Eigenschaft.
func apply_graphics_settings(effective: Dictionary) -> void:
	var vp := get_viewport()
	var aa := str(effective.get("aa", "fxaa"))
	var msaa := Viewport.MSAA_DISABLED
	var screen_aa := Viewport.SCREEN_SPACE_AA_DISABLED
	var use_taa := false
	match aa:
		"fxaa":
			screen_aa = Viewport.SCREEN_SPACE_AA_FXAA
		"msaa2":
			msaa = Viewport.MSAA_2X
		"msaa4":
			msaa = Viewport.MSAA_4X
		"msaa8":
			msaa = Viewport.MSAA_8X
		"taa":
			use_taa = true
	vp.msaa_3d = msaa
	vp.screen_space_aa = screen_aa
	vp.use_taa = use_taa
	# Banding-Glättung (Dithering gegen Streifen in Himmel- und Nebelverläufen).
	vp.use_debanding = effective.get("debanding", true) == true
	vp.scaling_3d_scale = clampf(float(effective.get("scaling", 1.0)), 0.25, 2.0)
	var scaling_mode := str(effective.get("scaling_mode", "bilinear"))
	if scaling_mode == "fsr1":
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	elif scaling_mode == "fsr2":
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
	else:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	sun.shadow_enabled = str(effective.get("shadows", "high")) != "off"
	_texture_materials_updated = MaterialQuality.apply_texture_filter(self, str(effective.get("texture_filter", "trilinear")))


## Wendet alle Laufzeit-Einstellungen aus einem (auch ungespeicherten Vorschau-)Datenblock an.
## Auflösung/Fenstermodus bleiben settings.apply_current() vorbehalten (Bestätigungsdialog).
func _apply_hq_settings() -> void:
	if headquarters == null:
		return
	var a11y: Dictionary = settings.data.get("a11y", {})
	var graphics: Dictionary = settings.data.get("graphics", {})
	var effective := GameSettings.effective_graphics(graphics)
	headquarters.set_reduce_motion(a11y.get("reduce_motion", false) == true)
	headquarters.set_glow_enabled(graphics.get("glow", true) == true)
	# Partikel (Brückenstaub) nur bei mittlerer oder hoeherer Partikelqualitaet.
	headquarters.set_effects_enabled(str(effective.get("particles", "high")) != "low")
	if main_menu != null:
		main_menu.set_reduce_motion(a11y.get("reduce_motion", false) == true)
		main_menu.set_glow_enabled(graphics.get("glow", true) == true)


func _apply_runtime(data: Dictionary) -> void:
	var graphics: Dictionary = data["graphics"]
	var camera_data: Dictionary = data["camera"]
	var gameplay: Dictionary = data["gameplay"]
	var a11y: Dictionary = data["a11y"]
	var effective := GameSettings.effective_graphics(graphics)
	apply_graphics_settings(effective)
	_sync_warmup_signature(effective)
	if audio != null:
		audio.set_snow_level(str(graphics["snow"]))
	snow.apply_graphics(graphics)
	map.apply_graphics(graphics, a11y["high_contrast"] == true)
	camera.set_camera_options(float(camera_data["sensitivity"]), camera_data["inertia"] == true)
	camera.set_advanced_options(float(camera_data["rotate_speed"]), float(camera_data["zoom_speed"]), camera_data["invert_x"] == true, camera_data["invert_y"] == true, camera_data.get("invert_zoom", false) == true)
	var reduce_motion: bool = a11y["reduce_motion"] == true
	camera.set_reduce_motion(reduce_motion)
	camera.set_shake_enabled(gameplay["screen_shake"] == true and not reduce_motion)
	if _combat_fx != null:
		_combat_fx.set_particle_quality(str(effective["particles"]))
	var window := get_window()
	if window != null:
		window.content_scale_factor = clampf(float(a11y["ui_scale"]) / 100.0, 0.5, 2.0)
	Engine.max_fps = int(graphics["fps_limit"])
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if graphics["vsync"] == true else DisplayServer.VSYNC_DISABLED)
	hud.set_sound_muted(GameSettings.to_bool(data["sound"]["mute"]))
	hud.set_hotkey_labels(_hotkey_dict(data["keys"]))
	hud.set_show_tooltips(gameplay["show_tooltips"] == true)
	hud.set_show_hints(gameplay["show_hints"] == true)
	hud.set_show_fps(gameplay.get("show_fps", false) == true)
	for enemy in get_active_enemies():
		enemy.set_always_show_health_bar(gameplay["show_all_hp"] == true)
	_apply_galaxy_settings()
	_apply_hq_settings()
	_refresh_build_state()


func get_texture_materials_updated() -> int:
	return _texture_materials_updated


## Signatur der Render-Optionen, deren Änderung die Pipelines des Renderers ungültig macht
## (Kantenglättung/MSAA, Renderauflösung, SSAO/SSR/Glow, Schatten, Nebel, Tonemapping).
func _pipeline_signature(effective: Dictionary) -> String:
	return "%s|%.3f|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [
		str(effective.get("aa", "")),
		float(effective.get("scaling", 1.0)),
		str(effective.get("scaling_mode", "")),
		str(effective.get("ssao", "")),
		str(effective.get("ssr", "")),
		str(effective.get("glow", "")),
		str(effective.get("shadows", "")),
		str(effective.get("fog", "")),
		str(effective.get("height_fog", "")),
		str(effective.get("tonemap", "")),
		str(effective.get("debanding", "")),
	]


## Startet das Pipeline-Warm-up neu, sobald sich eine pipeline-relevante Grafikoption ändert.
func _sync_warmup_signature(effective: Dictionary) -> void:
	var sig := _pipeline_signature(effective)
	if sig == _warmup_graphics_signature:
		return
	_warmup_graphics_signature = sig
	if _visual_warmup != null:
		_visual_warmup.request_warmup("graphics")


## Vorrat der fertig gebauten Turmmodelle (auch für Tests).
func get_tower_visual_pool() -> TowerVisualPool:
	return _tower_visual_pool


## Pipeline-Warm-up der Modelle (auch für Tests und Messungen).
func get_visual_warmup() -> VisualWarmup:
	return _visual_warmup


func _on_settings_changed() -> void:
	_apply_runtime(settings.data)


func open_settings() -> void:
	if settings_panel.is_open() or _display_confirm.is_open():
		return
	if mode == Mode.PLAYING:
		_paused_for_settings = true
		hud.set_help_visible(false)
		_reset_pointer_state()
	else:
		_paused_for_settings = false
	settings_panel.open(settings, mode == Mode.MENU, mode == Mode.PLAYING)
	if audio != null:
		audio.play("ui_settings_open")
	_update_time_scale()


## Live-Vorschau aus dem Einstellungsfenster: Entwurf sofort anwenden, nicht speichern.
func _on_settings_preview(draft: Dictionary) -> void:
	if not settings_panel.is_open():
		return
	_apply_runtime(GameSettings.sanitize(draft))


func _on_settings_applied(next: Dictionary) -> void:
	var clean := GameSettings.sanitize(next)
	var previous_graphics: Dictionary = settings.data["graphics"]
	var next_graphics: Dictionary = clean["graphics"]
	var display_changed := str(previous_graphics["resolution"]) != str(next_graphics["resolution"]) or str(previous_graphics["display_mode"]) != str(next_graphics["display_mode"])
	settings_panel.close()
	_if_menu_return_overview()
	hud.set_situation_expanded(clean["gameplay"].get("situation_expanded", false) == true)
	if audio != null:
		audio.play("ui_confirm")
	_paused_for_settings = false
	if display_changed:
		# Anzeige vorübergehend aktivieren und erst nach Bestätigung dauerhaft speichern.
		_pending_display = {"previous": settings.data.duplicate(true), "next": clean.duplicate(true)}
		settings.data = clean
		settings.apply_current()
		_update_time_scale()
		var size := GameSettings.resolution_size(str(next_graphics["resolution"]))
		var mode_label := str(next_graphics["display_mode"])
		if mode_label == "full":
			mode_label = "Vollbild"
		elif mode_label == "borderless":
			mode_label = "Randloses Fenster"
		else:
			mode_label = "Fenster"
		_display_confirm.open("Auflösung %d × %d, Modus %s. Behalten?" % [size.x, size.y, mode_label])
		return
	settings.apply(clean)
	if headquarters != null and headquarters.is_open():
		headquarters.set_input_enabled(true)
	if mode == Mode.PLAYING:
		hud.toast("Einstellungen übernommen.")
	_update_time_scale()


## Bestätigung der Anzeigeänderung: dauerhaft speichern.
func _confirm_display_change() -> void:
	if _pending_display.is_empty():
		return
	_pending_display.clear()
	settings.save_to_disk()
	if headquarters != null and headquarters.is_open():
		headquarters.set_input_enabled(true)
	if mode == Mode.PLAYING:
		hud.toast("Einstellungen übernommen.")


## Keine Bestätigung (Zurück oder Zeitablauf): vorherige Anzeige wiederherstellen.
func _revert_display_change() -> void:
	if _pending_display.is_empty():
		return
	var previous: Dictionary = _pending_display["previous"]
	_pending_display.clear()
	settings.data = GameSettings.sanitize(previous)
	settings.apply_current()
	if headquarters != null and headquarters.is_open():
		headquarters.set_input_enabled(true)
	if mode == Mode.PLAYING:
		hud.toast("Anzeige nicht bestätigt – vorherige Einstellungen wiederhergestellt.")
	_update_time_scale()


func has_pending_display_change() -> bool:
	return not _pending_display.is_empty()


func get_display_confirm() -> DisplayConfirmDialog:
	return _display_confirm


func _on_settings_cancelled() -> void:
	settings_panel.close()
	if audio != null:
		audio.play("ui_back")
	settings.apply_sound_preview(settings.data["sound"])
	_apply_runtime(settings.data)
	if headquarters != null and headquarters.is_open():
		headquarters.set_input_enabled(true)
	_if_menu_return_overview()
	_paused_for_settings = false
	_update_time_scale()


func _if_menu_return_overview() -> void:
	if mode == Mode.MENU and main_menu != null and main_menu.is_open():
		main_menu.return_to_overview(true)


func is_paused_for_settings() -> bool:
	return _paused_for_settings


func is_auto_paused() -> bool:
	return _auto_paused


func is_game_paused() -> bool:
	return _paused_for_settings or _auto_paused or _paused_for_menu or _paused_for_guide or _paused_for_skill_tree


# --- Pausenmenü und Handbuch --------------------------------------------------

## Öffnet das Pausenmenü (Button „Ⅱ“ im Status-Dock) und hält die Schlacht an.
func open_pause_menu() -> void:
	if mode != Mode.PLAYING or _game_over or pause_menu == null:
		return
	if pause_menu.is_open() or settings_panel.is_open() or guide_panel.is_open():
		return
	_paused_for_menu = true
	_reset_pointer_state()
	hud.set_help_visible(false)
	_refresh_pause_save_status()
	pause_menu.open()
	if audio != null:
		audio.play("ui_pause")
	_update_time_scale()


func close_pause_menu() -> void:
	if pause_menu == null:
		return
	if not _paused_for_menu and not pause_menu.is_open():
		return
	_paused_for_menu = false
	pause_menu.close()
	if audio != null:
		audio.play("ui_resume")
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
	if audio != null:
		audio.play("ui_open")


## Öffnet das Handbuch aus der laufenden Schlacht (optional aus dem Pausenmenü).
func open_guide(_from_menu: bool = false, from_pause: bool = false) -> void:
	if guide_panel == null or guide_panel.is_open():
		return
	if mode != Mode.PLAYING or _game_over:
		return
	_reset_pointer_state()
	if not from_pause:
		_paused_for_guide = true
		if pause_menu != null and pause_menu.is_open():
			pause_menu.close()
	hud.set_help_visible(false)
	guide_panel.open("Pausenmenü" if from_pause else "Laufende Schlacht · pausiert", settings.data["keys"])
	if audio != null:
		audio.play("ui_open")
	_update_time_scale()


func is_guide_open() -> bool:
	return guide_panel != null and guide_panel.is_open()


func _on_guide_closed() -> void:
	if audio != null:
		audio.play("ui_close")
	_if_menu_return_overview()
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
	var overlay_open := is_pause_menu_open() or is_guide_open() or is_skill_tree_open()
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
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		_on_quit_pressed()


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
		# Nach einer abgeschlossenen Welle gilt die Vorbereitungszeit (Standard 10 s),
		# vor Welle 1 bleibt die kurze Startpause von 2.5 s erhalten.
		_auto_timer = prep_duration() if _prep_active else GameData.AUTOSTART_DELAY
		if audio != null:
			audio.play("event_autostart")
		hud.toast("Autostart ein: nächste Welle beginnt nach %.1f s." % _auto_timer)
	else:
		_auto_timer = 0.0
		hud.toast("Autostart aus.")
	hud.set_autostart(_autostart)
	if not wave_manager.is_wave_active():
		var next_wave := wave_manager.current_wave + 1
		if enabled:
			_refresh_wave_ready_texts()
			_refresh_prep_countdown()
		else:
			hud.set_wave_ready(next_wave, wave_manager.enemy_count_for_wave(next_wave), wave_manager.get_wave_label(next_wave), GameData.wave_start_bonus(next_wave))
			_refresh_wave_ready_texts()
			_refresh_prep_countdown()


func _process(delta: float) -> void:
	if mode != Mode.PLAYING or _game_over:
		update_placement_preview(Vector2.ZERO)
		return
	update_placement_preview(get_viewport().get_mouse_position())
	if _paused_for_settings or _paused_for_skill_tree:
		_update_pause_badge()
		return
	if _auto_paused:
		return
	_battle_time += delta
	_playtime_session += delta
	_boss_phase_lock_left = maxf(0.0, _boss_phase_lock_left - delta)
	_update_audio_loops()
	# Support-/Technikerlogik in 10-Hz-Schritten (gleiche Raten, weniger Gegnerdurchläufe pro Frame).
	_support_accum += delta
	if _support_accum >= 0.1:
		_update_support_units(_support_accum)
		_support_accum = 0.0
	_update_ability_ready_audio()
	_refresh_ability_hud()
	_update_dynamic_events(delta)
	if _autostart and not wave_manager.is_wave_active() and wave_manager.has_more_waves():
		_auto_timer = maxf(0.0, _auto_timer - delta)
		if _auto_timer <= 0.0:
			start_wave()
		else:
			_refresh_wave_ready_texts()
			_refresh_prep_countdown()


# --- Player input ----------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if is_skill_tree_open():
		# Skill-Tree-Overlay: nur Esc/T schließen, alles andere gehört dem Overlay.
		if event is InputEventKey and event.pressed and not event.echo:
			var panel_key := event as InputEventKey
			if panel_key.keycode == KEY_ESCAPE or panel_key.keycode == KEY_T:
				close_skill_tree()
				get_viewport().set_input_as_handled()
		return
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
		if key.keycode == KEY_X:
			_on_ability_pressed()
			get_viewport().set_input_as_handled()
			return
		if key.keycode == KEY_T:
			toggle_skill_tree()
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
	if mode != Mode.PLAYING or settings_panel.is_open() or is_pause_menu_open() or is_guide_open() or is_skill_tree_open():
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
	if is_skill_tree_open():
		close_skill_tree()
		return
	if is_guide_open() or is_pause_menu_open():
		return
	if _game_over:
		return
	if _build_type != "":
		_build_type = ""
		if _placement_preview != null:
			_placement_preview.hide_preview()
		_refresh_build_state()
		if audio != null:
			audio.play("ui_back")
	elif _selected_tower != null:
		set_selected_tower(null)
		if audio != null:
			audio.play("ui_back")
	elif hud.is_help_visible():
		hud.set_help_visible(false)
	else:
		open_pause_menu()


func _handle_action(id: String) -> void:
	if _game_over:
		if id == "settings":
			open_settings()
		return
	match id:
		"clone_trooper", "clone_heavy", "ahsoka", "anakin":
			_on_build_type_requested(id)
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
			AudioManager.play_ui("ui_error")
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
## Phase 2: Der Mindestabstand gilt zu allen drei Angriffsrouten (Hauptweg, Nordrinne,
## Südschneise), jeweils einzeln geprüft (keine Phantom-Verbindung zwischen Routen).
func placement_reason(point: Vector2) -> String:
	var base := map.get_echo_base()
	var base_point := Vector2(base.position.x, base.position.z) if base != null else GameData.base_point_world()
	var blockers: Array[Rect2] = []
	var blocker_raw: Variant = current_level.get("base_blocker", ECHO_BASE_BLOCKER)
	if blocker_raw is Rect2:
		blockers.append(blocker_raw)
	else:
		blockers.append(ECHO_BASE_BLOCKER)
	for raw_rect in current_level.get("build_blocked", []):
		if raw_rect is Rect2:
			blockers.append(raw_rect)
	var tower_positions := _tower_positions()
	for route_id in RouteData.ORDER:
		var corners: Array[Vector2] = map.route_points_2d(route_id)
		var reason := PlacementRules.check(point, tower_positions, corners, base_point, GameData.BOARD_HALF, blockers)
		if not reason.is_empty():
			return reason
	return ""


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
		_prep_active = false
		hud.hide_prep_window()
	return started


func _on_wave_button_pressed() -> void:
	start_wave()


## Wählt einen gebauten Turm aus (Reichweitenring, Auswahlring, Turm-Dock).
func set_selected_tower(tower: Tower) -> void:
	if _selected_tower != null and is_instance_valid(_selected_tower) and _selected_tower != tower:
		_selected_tower.set_selected(false)
	if tower != null and is_instance_valid(tower):
		var newly_selected := _selected_tower != tower
		_selected_tower = tower
		_selected_tower.set_selected(true)
		if newly_selected and audio != null:
			audio.play("ui_select")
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
		if _placement_preview != null:
			_placement_preview.hide_preview()
	else:
		_build_type = type
		set_selected_tower(null)
		if economy.resources < int(def["cost"]):
			hud.toast("Nicht genug Credits für %s." % str(def["name"]))
			AudioManager.play_ui("ui_error")
	_refresh_build_state()


## Baut einen Turm an einem freien Punkt (x, z) auf dem Spielfeld.
## Abgelehnt werden Stellen auf der Straße, außerhalb des Spielfelds, in Echo Base,
## zu nah an einem anderen Turm oder bei zu wenig Credits.
func place_tower_at(point: Vector2, type: String) -> bool:
	if mode != Mode.PLAYING or _game_over:
		return false
	if type.is_empty() or not _available_tower_types.has(type) or GameData.tower(type).is_empty():
		hud.toast("Dieser Turmtyp ist nicht verfügbar.")
		AudioManager.play_ui("ui_error")
		return false
	if not can_place_at(point):
		hud.toast(MSG_NO_SPACE)
		AudioManager.play_ui("ui_error")
		return false
	var def: Dictionary = GameData.tower(type)
	var cost := int(def["cost"])
	if not economy.spend(cost):
		hud.toast("Nicht genug Credits für %s." % str(def["name"]))
		AudioManager.play_ui("ui_error")
		return false
	var tower := TOWER_SCENE.instantiate() as Tower
	tower.visual_pool = _tower_visual_pool
	tower.configure(type)
	tower.set_event_range_mult(_current_event_range_mult())
	towers_root.add_child(tower)
	tower.position = Vector3(point.x, 0.0, point.y)
	tower.rotation.y = atan2(point.x, point.y)
	tower.set_think_phase(float(towers_root.get_child_count() % 6) * 0.017)
	tower.fire_requested.connect(_on_tower_fired.bind(tower))
	tower.ability_started.connect(_on_ability_started)
	tower.ability_tick.connect(_on_ability_tick)
	tower.ability_finished.connect(_on_ability_finished)
	tower.progress_changed.connect(_on_tower_progress_changed)
	tower.skills_changed.connect(_on_tower_skills_changed)
	tower.level_up.connect(_on_tower_level_up)
	_ability_ready_flags[tower.get_instance_id()] = true
	_refresh_support_auras()
	_recompute_synergies()
	_set_selected_tower_quiet(null)
	if economy.resources < cost:
		_build_type = ""
	if audio != null:
		var tpos := Vector3(point.x, 0.0, point.y)
		audio.play("event_build_tower", tpos)
		if type == "ahsoka" or type == "anakin":
			var sabre_pos := tpos + Vector3(0.0, 1.6, 0.0)
			var is_ahsoka := type == "ahsoka"
			audio.acquire_loop("tower_%d" % tower.get_instance_id(), "sabre_hum_ahsoka" if is_ahsoka else "sabre_hum_anakin", sabre_pos)
			audio.play("sabre_ignite_ahsoka" if is_ahsoka else "sabre_ignite_anakin", sabre_pos)
	_battle_towers_built += 1
	hud.notify_tower_placed()
	_refresh_build_state()
	return true


## Verkauft den ausgewählten Turm und erstattet 60 % der ausgegebenen Credits.
func _on_sell_pressed() -> void:
	if mode != Mode.PLAYING or _game_over or _selected_tower == null or not is_instance_valid(_selected_tower):
		return
	var tower := _selected_tower
	var refund := tower.get_sell_value()
	var sold_pos := tower.global_position
	var sold_type := tower.get_type()
	var sold_id := tower.get_instance_id()
	_ability_ready_flags.erase(sold_id)
	set_selected_tower(null)
	towers_root.remove_child(tower)
	tower.queue_free()
	# Fortschritt (TowerProgress) ist an die Instanz gebunden und wird mit ihr verworfen.
	_refresh_support_auras()
	_recompute_synergies()
	if audio != null:
		if sold_type == "ahsoka" or sold_type == "anakin":
			audio.release_loop("tower_%d" % sold_id)
			var sold_sabre := sold_pos + Vector3(0.0, 1.6, 0.0)
			audio.play("sabre_retract_ahsoka" if sold_type == "ahsoka" else "sabre_retract_anakin", sold_sabre)
		audio.play("event_tower_sell", sold_pos)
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
	if audio != null and not muted:
		audio.play("ui_toggle")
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


## Füllt das Turm-Dock: Name, Basiswerte, Skill-Fortschritt, Skill-Tree- und Verkaufsknopf.
func _refresh_tower_dock() -> void:
	if _selected_tower == null or not is_instance_valid(_selected_tower):
		_selected_tower = null
		hud.show_tower_idle()
		return
	var tower := _selected_tower
	var def: Dictionary = GameData.tower(tower.get_type())
	var st: Dictionary = tower.stats if not tower.stats.is_empty() else GameData.tower_stats(tower.get_type(), 1)
	var html := "[b]%s[/b]  [color=#f5d142]★ Basisausführung[/color]" % str(def["name"])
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
	var sell_text := "Verkaufen (+%d)" % tower.get_sell_value()
	var range_text := ("%d–%d" % [min_px, range_px]) if min_px > 0 else str(range_px)
	var ability_parts: Array[String] = []
	if bool(st.get("melee", false)):
		if bool(st.get("sabre_throw", false)):
			ability_parts.append("Lichtschwertwurf freigeschaltet")
		else:
			ability_parts.append("Nur Nahkampf mit Lichtschwert")
	if float(st.get("splash", 0.0)) > 0.0:
		ability_parts.append("Fläche: %d" % int(round(float(st["splash"]) / GameData.PX)))
	if float(st.get("slow", 0.0)) > 0.0:
		ability_parts.append("Tempo: %d%% für %s s" % [int(round(float(st["slow"]) * 100.0)), _fmt_stat(float(st["slow_duration"]))])
	if float(st.get("ion_bonus", 0.0)) > 0.0:
		ability_parts.append("×%s gegen Panzer" % _fmt_stat(float(st["ion_bonus"])))
	var info := {
		"html": html,
		"type": tower.get_type(),
		"name": str(def["name"]),
		"damage": _fmt_stat(float(st["damage"])),
		"range": range_text,
		"fire_rate": _fmt_stat(float(st["fire_rate"])),
		"kills": str(tower.kills),
		"sell": "+%d" % tower.get_sell_value(),
		"ability": " · ".join(ability_parts),
	}
	# Individueller Skill-Fortschritt genau dieser Einheit (Level, XP, Punkte, Spezialisierung).
	var progress := tower.get_progress()
	if progress != null:
		info["skill_line"] = progress.summary_line()
		info["skill_points"] = progress.available_points()
		info["specialization"] = progress.specialization_name()
		info["skill_used"] = progress.spent_points()
		info["skill_total"] = progress.unlocked.size()
	# Aktive Spezialfähigkeit und Synergien für das Trupp-Panel.
	if tower.has_ability():
		info["has_ability"] = true
		info["ability_name"] = tower.get_ability_name()
		info["ability_state"] = tower.get_ability_block_reason()
		info["ability_cooldown_left"] = tower.get_ability_cooldown_left()
		info["ability_cooldown_total"] = tower.get_ability_cooldown()
	else:
		info["has_ability"] = false
	var summary := SynergyData.panel_summary(tower.get_type(), tower.get_instance_id(), _synergy_state)
	info["synergy_html"] = str(summary.get("text", ""))
	# Lebenspunkte nur anzeigen, wenn der Einheitentyp tatsächlich einen Wert besitzt.
	if st.has("hp"):
		info["health"] = _fmt_stat(float(st["hp"]))
	elif st.has("health"):
		info["health"] = _fmt_stat(float(st["health"]))
	elif st.has("max_health"):
		info["health"] = _fmt_stat(float(st["max_health"]))
	hud.show_tower_selection(info, sell_text, true)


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
	if _prep_active:
		hud.update_prep_countdown(_auto_timer if _autostart else 0.0, _autostart)


func _update_wave_progress() -> void:
	hud.set_wave(wave_manager.current_wave, _wave_total())
	hud.set_enemies_remaining(get_active_enemy_count())
	if wave_manager.is_wave_active():
		hud.update_wave_progress(wave_manager.get_spawned_count(), wave_manager.get_total_to_spawn(), wave_manager.wave_progress(), wave_manager.current_wave_label())


func _create_enemy() -> Node:
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	enemy.died.connect(_on_enemy_died)
	enemy.death_finished.connect(_on_enemy_death_finished)
	enemy.reached_goal.connect(_on_enemy_reached_goal)
	enemy.health_changed.connect(_on_enemy_health_changed)
	enemy.boss_phase_changed.connect(_on_boss_phase_changed)
	enemy.shield_state_changed.connect(_on_enemy_shield_state_changed)
	return enemy


## Erzeugt einen Gegner des angegebenen Originaltyps aus dem Pool.
## variant = -1 wählt beim Sturmtruppler automatisch jeden fünften als Kommandanten.
func spawn_enemy(type: String, wave_number: int = 1, health_multiplier: float = 1.0, speed_multiplier: float = 1.0, variant: int = -1, route: String = RouteData.DEFAULT_ROUTE) -> Enemy:
	var route_id := RouteData.normalize(route)
	var route_path := map.get_route_path(route_id)
	# Pool-Wiederverwendung: Gegner wird direkt an die Path3D seiner Route gehängt.
	var enemy := _enemy_pool.acquire_in(route_path) as Enemy
	var chosen_variant := variant
	if chosen_variant < 0:
		if type == "stormtrooper":
			chosen_variant = 1 if (_trooper_spawn_counter % 5) == 4 else 0
			_trooper_spawn_counter += 1
		else:
			chosen_variant = 0
	enemy.configure(type, chosen_variant, _faction_id, route_id)
	enemy.set_always_show_health_bar(_show_all_hp())
	var hp_scale := health_multiplier
	if is_equal_approx(hp_scale, 1.0) and wave_number > 1:
		hp_scale = GameData.enemy_health_multiplier(wave_number, enemy.is_boss())
	var speed_scale := speed_multiplier
	var boss_cfg: Dictionary = current_level.get("boss", {})
	if enemy.is_boss():
		# Bosswerte je Level (Level 1 = 1.0): Leben, Tempo und Schildpool.
		hp_scale *= float(boss_cfg.get("hp_mult", 1.0))
		speed_scale *= float(boss_cfg.get("speed_mult", 1.0))
	else:
		hp_scale *= float(current_level.get("enemy_hp_mult", 1.0))
		speed_scale *= float(current_level.get("enemy_speed_mult", 1.0))
	enemy.activate(hp_scale, speed_scale)
	if enemy.is_boss():
		var shield_mult := float(boss_cfg.get("shield_mult", 1.0))
		if not is_equal_approx(shield_mult, 1.0):
			enemy.boss_shield_max *= shield_mult
			enemy.boss_shield_pool = enemy.boss_shield_max
		_show_boss_bar(enemy)
		_boss_phase_lock_left = DynamicEventManager.BOSS_PHASE_LOCK
		if objectives != null:
			objectives.on_boss_spawned(_battle_time)
	if INTRO_HINT_TYPES.has(type) and not _intro_hints_shown.has(type):
		_intro_hints_shown[type] = true
		var hint := str(EnemyFactionData.INTRO_HINTS.get(type, ""))
		if not hint.is_empty():
			hud.toast_queued(hint)
	# Aura-Quellen sofort aktualisieren (auch für direkte Schadensaufrufe in Tests).
	_update_support_units(0.0)
	if audio != null:
		var etype := enemy.get_type()
		if etype == "atSt" or etype == "atAt":
			var loop_key := "enemy_%d" % enemy.get_instance_id()
			var loop_event := "enemy_motor_atst" if etype == "atSt" else "enemy_motor_atat"
			_enemy_loops[loop_key] = loop_event
			audio.acquire_loop(loop_key, loop_event, enemy.global_position)
		if enemy.is_boss():
			_boss_health_stage[enemy.get_instance_id()] = 4
			audio.play("event_boss_appear")
			_update_music_state()
	if enemy.is_boss():
		hud.set_boss_phase(1)
	_update_wave_progress()
	return enemy


func get_enemy_pool_created_count() -> int:
	return _enemy_pool.created_count


func get_enemy_pool_available_count() -> int:
	return _enemy_pool.available_count()


func get_enemy_pool_active_count() -> int:
	return _enemy_pool.active_count()


func _on_resources_changed(value: int) -> void:
	if _last_resource_value >= 0 and value > _last_resource_value:
		_battle_credits_earned += value - _last_resource_value
	_last_resource_value = value
	hud.set_resources(value)
	_refresh_build_state()
	if _last_resources_audio >= 0 and audio != null and value != _last_resources_audio:
		audio.play("ui_credits_gain" if value > _last_resources_audio else "ui_credits_spend")
	_last_resources_audio = value


func _on_lives_changed(value: int) -> void:
	hud.set_lives(value)
	if objectives != null:
		objectives.on_lives_changed(value)


func _on_wave_started(wave: int, _enemy_count: int) -> void:
	# Original: Startbonus 10 + 2 je bereits gespielter Welle, sofort beim Wellenstart.
	economy.earn(GameData.wave_start_bonus(wave))
	hud.set_wave(wave, _wave_total())
	hud.set_wave_running(wave)
	hud.set_phase_badge("")
	var label := wave_manager.current_wave_label()
	if not label.is_empty():
		hud.toast("Welle %d: %s" % [wave, label])
	_update_wave_progress()
	_refresh_route_display()
	if audio != null:
		audio.play("event_wave_start")
		_update_music_state()


func _on_enemy_spawn_requested(_wave: int, health_multiplier: float, speed_multiplier: float) -> void:
	if _game_over or mode != Mode.PLAYING:
		return
	# Skalierungsmodus (Altprototyp ohne Wellendefinitionen, z. B. für Tests): Sturmtruppler.
	spawn_enemy("stormtrooper", 1, health_multiplier, speed_multiplier)


func _on_enemy_type_spawn_requested(wave: int, enemy_type: String) -> void:
	if _game_over or mode != Mode.PLAYING:
		return
	# Route kommt aus der Spawn-Queue des WaveManagers (Wellendaten oder Verstärkung).
	spawn_enemy(enemy_type, wave, 1.0, 1.0, -1, wave_manager.get_last_spawn_route())


func _on_wave_completed(wave: int) -> void:
	_update_wave_progress()
	# Original: Abschlussbonus 25 + 5 je Wellennummer, auch nach der letzten Welle.
	var clear_bonus := GameData.wave_clear_bonus(wave)
	economy.earn(clear_bonus)
	if wave_manager.uses_definitions() and wave >= wave_manager.total_waves():
		_prep_active = false
		_auto_timer = 0.0
		hud.hide_prep_window()
		_finish_battle(true)
		return
	if audio != null:
		audio.play("event_wave_clear")
		_update_music_state()
	var next_wave := wave + 1
	hud.set_wave(wave, _wave_total())
	hud.set_wave_ready(next_wave, wave_manager.enemy_count_for_wave(next_wave), wave_manager.get_wave_label(next_wave), GameData.wave_start_bonus(next_wave))
	# Phase 2: taktisches Vorbereitungsfenster mit Countdown (Autostart) oder manuellem Start.
	_prep_active = true
	_prep_completed_wave = wave
	_prep_clear_bonus = clear_bonus
	if _autostart:
		_auto_timer = prep_duration()
	else:
		_auto_timer = 0.0
	_start_prep_window()
	_refresh_wave_ready_texts()
	_refresh_route_display()
	# Sicherer Speicherpunkt zwischen zwei Wellen (Autosave; vormerkt manuelles Speichern ein).
	_save_checkpoint_after_wave(wave)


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
			if audio != null:
				if type == "ahsoka":
					audio.play("sabre_swing_ahsoka", origin)
				else:
					# Anakin holt weiter aus: der Hieb setzt kurz nach dem Angriffsstart ein.
					audio.play_delayed("sabre_swing_anakin", origin, 80)
			_resolve_sabre_melee(tower, target, st, damage)
			return
		if kind != "sabre":
			return
		if audio != null:
			audio.play("sabre_throw_ahsoka" if type == "ahsoka" else "sabre_throw_anakin", origin)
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
			"vs_armored": tower.get_mod("vs_armored_pct", 0.0),
			"vs_boss": tower.get_mod("vs_boss_pct", 0.0),
			"execute_pct": tower.get_mod("execute_pct", 0.0),
			"opening_pct": tower.get_mod("opening_pct", 0.0),
			"vs_slowed_pct": tower.get_mod("vs_slowed_pct", 0.0),
			"special": tower.was_strike_attack(),
			"nova": tower.was_nova_attack(),
		}
		projectile_pool.fire_typed(origin, target, damage, throw_options)
		return
	if audio != null:
		if kind == "ion":
			audio.play("ion_shot", origin)
			if type == "clone_heavy":
				# Schwerer Klon: Ionenschuss plus wuchtige Entladung als eigene Klangsignatur.
				audio.play("blaster_heavy_shot", origin, {"volume_db": -4.0, "pitch": 1.08})
		else:
			audio.play("blaster_shot", origin)
	var options := {"kind": kind, "level": tower.get_level(), "tower": tower}
	if st.has("projectile_speed"):
		options["speed"] = float(st["projectile_speed"])
	# Skill-Modifikatoren für Projektile: Panzerbrechen, Schaden gegen Panzer/Bosse,
	# Volltreffer-Kennzeichnung (Spezialangriff) und ggf. Markierungs-Bremse (501st).
	options["armor_pierce"] = float(st.get("armor_pierce", 0.0))
	options["vs_armored"] = tower.get_mod("vs_armored_pct", 0.0)
	options["vs_boss"] = tower.get_mod("vs_boss_pct", 0.0)
	options["special"] = tower.was_strike_attack()
	options["nova"] = tower.was_nova_attack()
	options["execute_pct"] = tower.get_mod("execute_pct", 0.0)
	options["opening_pct"] = tower.get_mod("opening_pct", 0.0)
	options["vs_slowed_pct"] = tower.get_mod("vs_slowed_pct", 0.0)
	# 501st-Meisterfähigkeit "Schockmunition": jeder N-te Blasterschuss betäubt.
	options["stun"] = tower.get_mod("stun_duration", 0.0) if tower.was_stun_attack() else 0.0
	if kind == "ion":
		options["ion_bonus"] = float(st.get("ion_bonus", 0.0))
		options["slow"] = float(st.get("slow", 0.0))
		options["slow_duration"] = float(st.get("slow_duration", 0.0))
	else:
		var mark_slow := tower.get_mod("mark_slow_add", 0.0)
		var mark_slow_duration := tower.get_mod("mark_slow_duration", 0.0)
		if mark_slow > 0.0 and mark_slow_duration > 0.0:
			options["slow"] = clampf(1.0 - mark_slow, 0.05, 1.0)
			options["slow_duration"] = mark_slow_duration
	projectile_pool.fire_typed(origin, target, damage, options)


## Klingenfarbe der Jedi für Hieb, Wurf und Einschlag.
func _sabre_color_for(type: String) -> Color:
	if type == "ahsoka":
		return Color(0.72, 1.0, 0.40)
	return Color(0.28, 0.62, 1.0)


## Sofortiger Nahkampftreffer mit dem Lichtschwert: Panzerung zählt nur teilweise.
## base_damage enthält bereits Volltreffer- und Wut-Multiplikatoren des Turms.
func _resolve_sabre_melee(tower: Tower, target: Enemy, st: Dictionary, base_damage: float = -1.0) -> void:
	var dmg := base_damage if base_damage >= 0.0 else tower.damage
	var center := target.global_position
	var pierce := clampf(float(st.get("armor_pierce", 0.0)), 0.0, 1.0)
	var critical := tower.was_strike_attack()
	var impact := _combat_impact_point(target)
	var sabre_color := _sabre_color_for(tower.get_type())
	var dealt := _apply_damage(target, dmg, "melee", tower, {"armor_pierce": pierce})
	_combat_fx.play_hit(impact, false, 1.6 if critical else 1.25, sabre_color)
	if audio != null:
		audio.play("hit_sabre", impact)
	if critical and _show_damage_numbers() and dealt > 0.0:
		_combat_fx.play_damage_number(center + Vector3(0.0, target.health_bar_height * 0.85 + 0.25, 0.0), dealt, sabre_color.lightened(0.35), true)
	# Kontrolle: Rückstoß und Lähmung (jeder N-te Nahkampfangriff).
	if target.is_alive() and tower.was_knock_attack():
		var knock_distance := tower.get_mod("knock_distance", 0.0)
		if knock_distance > 0.0:
			target.push_back(knock_distance)
	if target.is_alive() and tower.was_stun_attack():
		var stun_duration := tower.get_mod("stun_duration", 0.0)
		if stun_duration > 0.0:
			target.stun(stun_duration)
			_combat_fx.play_hit(impact, true, 1.05, Color(0.70, 0.58, 1.0))
	# Neue Attacke Schockwelle (Machtstoß, Machtbeben, Flächenladung): Fläche am Ziel.
	if tower.was_nova_attack():
		_apply_nova(tower, target, center)
	# Wirbelsturm: weitere Ziele im Umkreis des getroffenen Ziels.
	var cleave_targets := int(roundf(tower.get_mod("cleave_targets", 0.0)))
	if cleave_targets > 0:
		var cleave_frac := tower.get_mod("cleave_frac", 0.0)
		var cleave_radius := tower.get_mod("cleave_radius", 2.0)
		var cleave_slow := tower.get_mod("cleave_slow_add", 0.0)
		var cleave_slow_duration := tower.get_mod("cleave_slow_duration", 0.0)
		var cleave_kills := 0
		var cleave_kill_xp := 0
		for other in _nearest_enemies(center, target, cleave_radius, cleave_targets):
			if not other.is_alive():
				continue
			_apply_damage(other, dmg * cleave_frac, "melee", tower, {"armor_pierce": pierce, "secondary": true})
			_combat_fx.play_hit(_combat_impact_point(other), false, 0.85, sabre_color)
			# Ahsoka-Meisterfähigkeit "Sog des Sturms": Wirbelziele werden gebremst.
			if other.is_alive() and cleave_slow > 0.0 and cleave_slow_duration > 0.0:
				other.apply_slow(clampf(1.0 - cleave_slow, 0.05, 1.0), cleave_slow_duration)
			if not other.is_alive():
				cleave_kills += 1
				cleave_kill_xp += SkillTrees.kill_xp(other.get_type())
		if cleave_kills > 0:
			_credit_kill(tower, cleave_kills, cleave_kill_xp)
	if not target.is_alive():
		_credit_kill(tower, 1, SkillTrees.kill_xp(target.get_type()))


## Treffer eines zielsuchenden Projektils: Schaden ist bereits im Projektil angewendet.
## damage = tatsächlich verlorene Lebenspunkte (inkl. Zielmarkierung, ohne Überkill).
func _on_projectile_hit(projectile: Projectile, target: Enemy, damage: float) -> void:
	if _game_over or target == null or not is_instance_valid(target):
		return
	# Vor dem Treffer gemerkt: Kettenaufschaltung löst auch aus, wenn das Ziel stirbt.
	var target_was_marked := projectile.was_target_marked() or target.is_marked()
	var kind := projectile.get_kind()
	var ion := kind == "ion"
	var special := projectile.is_special()
	var impact := _combat_impact_point(target)
	var center := target.global_position
	var hit_color := Color(1.0, 0.80, 0.36) if special and not ion else (Color(0.45, 0.88, 1.0) if special else Color(0.0, 0.0, 0.0, 0.0))
	_combat_fx.play_hit(impact, ion, 1.55 if special else (1.3 if ion else 1.0), hit_color)
	if audio != null:
		if kind == "sabre":
			audio.play("hit_sabre", impact)
		elif ion:
			audio.play("hit_ion", impact)
		else:
			match target.get_type():
				"atSt":
					audio.play("hit_blaster_atst", impact)
				"atAt":
					audio.play("hit_blaster_atat", impact)
				"scout":
					audio.play("hit_scout", impact)
				"shield_bearer":
					audio.play("hit_shield", impact)
				_:
					audio.play("hit_blaster_trooper", impact)
	if _show_damage_numbers() and damage > 0.0:
		var number_color := Color(1.0, 0.82, 0.38) if special else (Color(0.55, 0.85, 1.0) if ion else Color(1.0, 0.97, 0.9))
		_combat_fx.play_damage_number(center + Vector3(0.0, target.health_bar_height * 0.85 + 0.25, 0.0), damage, number_color, special)
	var tower := projectile.get_tower()
	if tower != null and not is_instance_valid(tower):
		tower = null
	var kill_xp_total := 0
	if not target.is_alive():
		kill_xp_total += SkillTrees.kill_xp(target.get_type())
	if tower != null:
		# Zielmarkierung (501st): Blastertreffer markieren das Ziel für alle Türme.
		var mark_bonus := tower.get_mod("mark_bonus", 0.0)
		var mark_duration := tower.get_mod("mark_duration_add", 0.0)
		if kind != "sabre" and mark_bonus > 0.0 and mark_duration > 0.0 and target.is_alive():
			target.apply_mark(mark_bonus, mark_duration)
			tower.add_xp(float(SkillTrees.SUPPORT_XP_MARK))
		# Unterstützungs-XP für Ionentreffer (Verlangsamung).
		if kind == "ion":
			tower.add_xp(float(SkillTrees.SUPPORT_XP_SLOW))
		# 501st "Schockmunition": sichtbarer violetter Trefferblitz (Betäubung wirkt im Projektil).
		if projectile.get_stun() > 0.0:
			_combat_fx.play_hit(impact, true, 1.05, Color(0.70, 0.58, 1.0))
		if kind != "sabre":
			# 212th: Schwerer Angriff (Volltreffer-Schuss) trifft zusätzlich den Umkreis.
			if special:
				_apply_special_splash(tower, target, center)
			# 212th: Ionenentladung um das getroffene Ziel.
			if ion:
				_apply_ion_splash(tower, target, center)
				# 212th "Kettenblitz": Überschlag auf einen weiteren Gegner.
				_apply_ion_chain(tower, target, center)
			# 501st/212th: Durchschlag auf einen weiteren Gegner in der Nähe.
			_apply_pierce(tower, projectile, target, center)
			# Neue Attacke Schockwelle (Schrapnellschuss, Ionen-Nova): Fläche am Ziel.
			if projectile.is_nova():
				_apply_nova(tower, target, center)
	if not target.is_alive():
		_credit_kill(tower, 1, kill_xp_total)
		# 501st "Kettenaufschaltung": Markierung springt beim Tod auf Gegner in der Nähe.
		if target_was_marked and tower != null:
			_spread_mark_from(tower, center, target)


## Einschlag eines geworfenen Lichtschwerts: Schaden für jeden lebenden Gegner im Radius.
## Die Klinge durchdringt einen Großteil der Panzerung (armor_pierce).
func _on_projectile_exploded(projectile: Projectile, position: Vector3) -> void:
	if _game_over:
		return
	var tower := projectile.get_tower()
	if tower != null and not is_instance_valid(tower):
		tower = null
	var splash := projectile.get_splash()
	var hits := Combat.splash_targets(get_active_enemies(), position, splash)
	var armor_pierce := clampf(projectile.get_armor_pierce(), 0.0, 1.0)
	# Kontroll-Effekte des Wurfs aus dem Skill Tree (Machtband/Machtbruch).
	var splash_slow := tower.get_mod("splash_slow_add", 0.0) if tower != null else 0.0
	var splash_slow_duration := tower.get_mod("splash_slow_duration", 0.0) if tower != null else 0.0
	var splash_stun := tower.get_mod("splash_stun", 0.0) if tower != null else 0.0
	var splash_knock := tower.get_mod("splash_knock", 0.0) if tower != null else 0.0
	var kills := 0
	var kills_xp := 0
	var number_color := Color(1.0, 0.82, 0.45) if not projectile.is_sabre() else projectile.get_sabre_color().lightened(0.35)
	var blast_kind := "sabre" if projectile.is_sabre() else "artillery"
	for enemy in hits:
		if not enemy.is_alive():
			continue
		var dealt := _apply_damage(enemy, projectile.get_damage(), blast_kind, tower, {"armor_pierce": armor_pierce})
		if _show_damage_numbers() and dealt > 0.0:
			_combat_fx.play_damage_number(enemy.global_position + Vector3(0.0, enemy.health_bar_height * 0.85 + 0.25, 0.0), dealt, number_color, true)
		if enemy.is_alive():
			if splash_slow > 0.0 and splash_slow_duration > 0.0:
				enemy.apply_slow(clampf(1.0 - splash_slow, 0.05, 1.0), splash_slow_duration)
			if splash_stun > 0.0:
				enemy.stun(splash_stun)
			if splash_knock > 0.0:
				enemy.push_back(splash_knock)
		else:
			kills += 1
			kills_xp += SkillTrees.kill_xp(enemy.get_type())
	# Neue Attacke Schockwelle (Machtbeben) auch beim Wurf-Einschlag.
	if projectile.is_nova() and tower != null:
		_apply_nova(tower, null, position)
	if projectile.is_sabre():
		_combat_fx.play_sabre_explosion(position, maxf(splash, 0.8), projectile.get_sabre_color())
		camera.add_shake(0.05, 0.2)
		if audio != null:
			audio.play("explosion_sabre", position)
	else:
		_combat_fx.play_artillery_explosion(position, maxf(splash, 0.8))
		camera.add_shake(0.07, 0.22)
		if audio != null:
			audio.play("explosion_artillery", position)
	if kills > 0:
		_credit_kill(tower, kills, kills_xp)


func _combat_impact_point(enemy: Enemy) -> Vector3:
	return enemy.global_position + Vector3(0.0, clampf(enemy.health_bar_height * 0.45, 0.6, 2.0), 0.0)


## Verbucht Abschüsse auf den Turm und vergibt die Abschluss-XP (kill_xp_total) genau einmal.
func _credit_kill(tower: Tower, count: int, kill_xp_total: int = 0) -> void:
	if count <= 0 or tower == null or not is_instance_valid(tower):
		return
	tower.kills += count
	_battle_kills += count
	# Anakin-Meisterfähigkeit "Kriegsrausch": Abschüsse nähren den Rausch (bei anderen Türmen wirkungslos).
	tower.add_kill_frenzy(count)
	if kill_xp_total > 0:
		tower.add_xp(float(kill_xp_total))
	if _selected_tower == tower:
		_refresh_tower_dock()


func _on_enemy_died(enemy: Enemy) -> void:
	# Belohnung und Todeseffekte genau einmal (died feuert einmal je Gegner).
	_battle_enemy_deaths += 1
	economy.earn(enemy.reward)
	var death_pos := enemy.global_position
	var death_type := enemy.get_type()
	var was_boss := enemy.is_boss()
	if objectives != null:
		var boss_elapsed := -1.0
		if was_boss and objectives.get_boss_spawn_time() >= 0.0:
			boss_elapsed = maxf(0.0, _battle_time - objectives.get_boss_spawn_time())
		objectives.on_enemy_killed(death_type, was_boss, boss_elapsed)
	_repair_fx_timers.erase(enemy.get_instance_id())
	if audio != null:
		_release_enemy_loop(enemy)
		match death_type:
			"atSt":
				audio.play("explosion_atst", death_pos)
				audio.play_delayed("enemy_death_atst", death_pos, 110)
			"atAt":
				# Mehrstufige AT-AT-Explosion (3 s), synchron zu den CombatFX-Sekundärexplosionen.
				if was_boss:
					audio.play("boss_destroy", death_pos)
				audio.play("enemy_death_atat", death_pos)
			"scout":
				audio.play("enemy_death_scout", death_pos)
			"shield_bearer", "technician":
				audio.play("explosion_trooper", death_pos, {"volume_db": -3.0})
				audio.play_delayed("enemy_death_trooper", death_pos, 60, {"volume_db": -4.0})
			_:
				audio.play("explosion_trooper", death_pos)
				audio.play_delayed("enemy_death_trooper", death_pos, 60, {"volume_db": -3.0})
	if enemy.is_boss():
		hud.hide_boss_bar()
		camera.add_shake(0.42, 0.85)
	elif enemy.get_type() == "atSt":
		camera.add_shake(0.06, 0.24)
	_combat_fx.play_death(enemy)
	# Belohnungstext knapp über dem Modell (nicht über der Boss-Leiste), steigt dann auf.
	_combat_fx.play_reward(enemy.global_position + Vector3(0.0, enemy.health_bar_height * 0.55 + 0.35, 0.0), "+%d" % enemy.reward)
	# Laufende Todesanimation: Freigabe in den Pool erst nach death_finished.
	if not enemy.is_dying():
		_enemy_pool.release(enemy)
	wave_manager.notify_enemy_resolved()
	_update_wave_progress()
	if was_boss:
		_boss_health_stage.erase(enemy.get_instance_id())
		if not _game_over:
			_update_music_state()


func _on_enemy_death_finished(enemy: Enemy) -> void:
	# Vor der Pool-Freigabe Routen-/Pfadbezüge und Visualzustand zurücksetzen.
	enemy.deactivate()
	_enemy_pool.release(enemy)


func _on_enemy_health_changed(enemy: Enemy, health: float, max_health: float) -> void:
	if enemy.is_boss() and enemy.is_alive():
		var ratio := clampf(health / maxf(max_health, 1.0), 0.0, 1.0)
		var title := "%s  ·  %d / %d" % [enemy.display_name, int(ceil(health)), int(round(max_health))]
		hud.update_boss_bar(title, ratio)
		var boss_id := enemy.get_instance_id()
		if audio != null and _boss_health_stage.has(boss_id):
			# Neue Schadensstufe unter 75 %, 50 % oder 25 %: markanter Boss-Treffer-Stinger.
			var stage := clampi(int(ceil(ratio * 4.0)), 0, 4)
			var prev := int(_boss_health_stage.get(boss_id, 4))
			if stage < prev:
				_boss_health_stage[boss_id] = stage
				if stage >= 1 and stage <= 3:
					audio.play("event_boss_damage")


func _show_boss_bar(enemy: Enemy) -> void:
	var title := "%s  ·  %d / %d" % [enemy.display_name, int(ceil(enemy.health)), int(round(enemy.max_health))]
	hud.show_boss_bar(title, clampf(enemy.health / maxf(enemy.max_health, 1.0), 0.0, 1.0))


func _on_enemy_reached_goal(enemy: Enemy) -> void:
	var damage := enemy.damage_to_base
	camera.add_shake(0.16, 0.3)
	var goal_boss := enemy.is_boss()
	if objectives != null:
		objectives.on_breach()
		if goal_boss:
			objectives.on_boss_breached()
	_repair_fx_timers.erase(enemy.get_instance_id())
	if audio != null:
		_release_enemy_loop(enemy)
		_boss_health_stage.erase(enemy.get_instance_id())
		audio.play("event_base_breach")
	if enemy.is_boss():
		hud.hide_boss_bar()
	enemy.deactivate()
	_enemy_pool.release(enemy)
	economy.lose_lives(damage)
	if not _game_over:
		wave_manager.notify_enemy_resolved()
		_update_wave_progress()
		if goal_boss:
			_update_music_state()


func _on_depleted() -> void:
	_finish_battle(false)


func _finish_battle(victory: bool) -> void:
	if _game_over:
		return
	_game_over = true
	_victory = victory
	_auto_timer = 0.0
	_prep_active = false
	hud.hide_prep_window()
	hud.hide_event_banner()
	_clear_dynamic_event_state()
	close_skill_tree()
	# Optionale Missionsziele abschließen (siegabhängige Ziele prüfen, offene verfehlen).
	if objectives != null:
		objectives.finalize(victory)
	var objectives_done := objectives.completed_count() if objectives != null else 0
	var objectives_total := objectives.total_count() if objectives != null else 0
	var medals := objectives.medals() if objectives != null else 0
	var rating := objectives.get_rating() if objectives != null else ""
	var rating_score := objectives.rating_score() if objectives != null else 0
	_manual_save_pending = false
	var medal_tier := ""
	var new_record := false
	var ledger_note := ""
	if _progress != null:
		var prev_completed := _progress.is_completed("hoth", current_level_id)
		var prev_tier_rank := _progress.best_medal_rank("hoth", current_level_id)
		var prev_lives := _progress.best_lives("hoth", current_level_id)
		var prev_rating_score := int(((_progress.to_dict().get("levels", {}) as Dictionary).get("hoth/" + current_level_id, {}) as Dictionary).get("rating_score", -1)) if prev_completed else -1
		var prev_best_time := _progress.best_time_seconds("hoth", current_level_id)
		if victory:
			var boss_defeated := objectives == null or objectives.was_boss_defeated()
			medal_tier = CampaignProgress.medal_tier_for(true, economy.lives, _level_start_lives, objectives_done, objectives_total, boss_defeated)
			# Levelabschluss dauerhaft vermerken (inkl. Rekorde, Medaillenstufe, Bestzeit).
			var achieved := {}
			if objectives != null:
				for state in objectives.get_all_states():
					if str((state as Dictionary).get("status", "")) == MissionObjectives.STATUS_COMPLETED:
						achieved[str((state as Dictionary)["id"])] = true
			_progress.complete("hoth", current_level_id, {
				"best_wave": maxi(1, wave_manager.current_wave),
				"lives_left": economy.lives,
				"objectives": achieved,
				"medals": medals,
				"rating": rating,
				"rating_score": rating_score,
				"best_time_seconds": _battle_time,
				"medal_tier": medal_tier,
			})
			var tier_rank_now := _progress.best_medal_rank("hoth", current_level_id)
			var time_better := _battle_time > 0.0 and (prev_best_time <= 0.0 or _battle_time < prev_best_time - 0.01)
			new_record = (not prev_completed) or tier_rank_now > prev_tier_rank or economy.lives > prev_lives or rating_score > prev_rating_score or time_better
			var record_parts: Array[String] = []
			if not prev_completed:
				record_parts.append("Erster Abschluss")
			if tier_rank_now > prev_tier_rank:
				record_parts.append("Medaillenstufe %s" % CampaignProgress.medal_display_name(medal_tier))
			if prev_completed and economy.lives > prev_lives:
				record_parts.append("Bestwert Basis %d Leben" % economy.lives)
			if time_better:
				record_parts.append("Bestzeit %s" % format_time(_battle_time))
			ledger_note = " · ".join(record_parts)
		else:
			_progress.record_failure("hoth", current_level_id)
			ledger_note = "Niederlage vermerkt · Versuche gesamt %d" % _progress.attempt_count("hoth", current_level_id)
	# Autosave: Sieg/Niederlage, Freischaltung, Rekorde und Medaillen sofort sichern.
	# Ein aktiver Checkpoint wird mit dem Schlachtende ungültig und geleert.
	var save_ok := _save_progress("saved_victory" if victory else "saved_defeat", {}, true, false, ledger_note)
	set_selected_tower(null)
	_build_type = ""
	if _placement_preview != null:
		_placement_preview.hide_preview()
	if audio != null:
		audio.play("event_victory" if victory else "event_defeat")
		audio.play_music("victory" if victory else "defeat")
		if not victory:
			audio.release_loops_with_prefix("enemy_")
			audio.release_loops_with_prefix("tower_")
			_enemy_loops.clear()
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
	var stats := {
		"total_waves": _wave_total(),
		"level_name": str(current_level.get("short_name", current_level.get("name", "Echo Base"))),
		"credits_earned": _battle_credits_earned,
		"kills": _battle_kills,
		"towers": towers_root.get_child_count(),
		"objectives_done": objectives_done,
		"objectives_total": objectives_total,
		"medals": medals,
		"rating": rating,
		"medal_tier": medal_tier,
		"new_record": new_record,
		"save_ok": save_ok,
		"objective_lines": objectives.objective_lines() if objectives != null else [],
	}
	hud.show_end_overlay(victory, maxi(1, wave_manager.current_wave), economy.lives, stats)
	_update_time_scale()


func _release_all_enemies() -> void:
	for node in _enemy_pool.active_nodes():
		var enemy := node as Enemy
		if enemy != null:
			_release_enemy_loop(enemy)
			enemy.deactivate()
		_enemy_pool.release(node)
	_repair_fx_timers.clear()
	_aura_sources.clear()
	hud.hide_boss_bar()


## Gibt die Motor-Schleife eines Gegners frei (Tod, Basisdurchbruch, Reset).
func _release_enemy_loop(enemy: Enemy) -> void:
	var key := "enemy_%d" % enemy.get_instance_id()
	if _enemy_loops.has(key):
		if audio != null:
			audio.release_loop(key)
		_enemy_loops.erase(key)
	_repair_fx_timers.erase(enemy.get_instance_id())


## Aktualisiert räumliche Schleifen (Jedi-Brummen, Gegnermotoren) und die
## kamerabhängige Windmischung. Läuft nur im laufenden Spiel (nicht in Menüs).
func _update_audio_loops() -> void:
	if audio == null:
		return
	audio.update_camera(camera.global_position)
	# Nur aktive Motor-Schleifen aktualisieren (statt alle Gegner pro Frame zu durchlaufen).
	for key in _enemy_loops:
		var enemy := instance_from_id(int(str(key).substr(6))) as Enemy
		if enemy == null or not is_instance_valid(enemy) or not enemy.is_alive():
			continue
		var ratio := enemy.get_current_speed() / maxf(enemy.move_speed, 0.01)
		audio.update_loop(str(key), enemy.global_position, clampf(0.85 + 0.15 * ratio, 0.6, 1.15))
	for child in towers_root.get_children():
		var tower := child as Tower
		if tower == null:
			continue
		var ttype := tower.get_type()
		if ttype == "ahsoka" or ttype == "anakin":
			var tkey := "tower_%d" % tower.get_instance_id()
			if audio.has_loop(tkey):
				audio.update_loop(tkey, tower.global_position + Vector3(0.0, 1.6, 0.0), 1.0 + 0.05 * float(tower.get_level() - 1))


func _has_active_boss() -> bool:
	for node in _enemy_pool.active_nodes():
		var enemy := node as Enemy
		if enemy != null and enemy.is_alive() and enemy.is_boss():
			return true
	return false


## Wählt die Musik passend zur Spielsituation: Menü/Kampagne, ruhig, Kampf, Boss.
## Boss > laufende Welle (Kampf) > ruhig. Sieg/Niederlage setzt _finish_battle.
func _update_music_state() -> void:
	if audio == null:
		return
	if mode == Mode.MENU:
		audio.play_music("campaign" if is_campaign_open() else "menu")
		return
	if _game_over:
		return
	if _has_active_boss():
		audio.play_music("boss")
	elif wave_manager.is_wave_active():
		audio.play_music("combat")
	else:
		audio.play_music("calm")


func _stop_towers() -> void:
	for child in towers_root.get_children():
		var tower := child as Tower
		if tower != null:
			tower.set_physics_process(false)


# =====================================================================================
#  Kampfsystem-Overhaul: Fraktion, Schaden, Support, Fähigkeiten, Synergien, Skill Trees
# =====================================================================================

func get_enemy_faction_id() -> String:
	return _faction_id


func get_progress() -> CampaignProgress:
	return _progress


func get_skill_panel() -> SkillTreePanel:
	return _skill_panel


func get_skill_tree_panel() -> SkillTreePanel:
	return _skill_panel


func get_synergy_state() -> Dictionary:
	return _synergy_state


func get_active_synergies() -> Array:
	return _synergy_state.get("active_ids", [])


## True, wenn irgendein Türme-Paar die Synergie `id` gerade bildet.
func is_synergy_active(id: String) -> bool:
	var active: Dictionary = _synergy_state.get("active", {})
	return active.has(id) and not (active[id] as Array).is_empty()


func _flat_dist_sq(a: Vector3, b: Vector3) -> float:
	var dx := a.x - b.x
	var dz := a.z - b.z
	return dx * dx + dz * dz


# --- Zentraler Schadenspfad -----------------------------------------------------------

## Resolver für Projektil-Treffer (ProjectilePool.damage_resolver).
func _resolve_projectile_damage(enemy: Enemy, base: float, ion_bonus: float, kind: String, armor_pierce: float, tower: Tower) -> float:
	if enemy == null or not is_instance_valid(enemy) or _game_over:
		return 0.0
	return _apply_damage(enemy, base, kind, tower, {"ion_bonus": ion_bonus, "armor_pierce": armor_pierce})


## Einziger Schadenspfad für Projektile, Nahkampf, Flächenschaden und Fähigkeiten.
## Reihenfolge: Ion-Bonus → Synergie-Markierung → bedingte Skill-Multiplikatoren
## (vs_armored, vs_boss, execute, opening, vs_slowed – je einmal) → Panzerung (flach) →
## Schildträger-Aura (nicht stapelnd, nie für den Schildträger selbst) → persönlicher
## Energieschild → Boss-Verteidigungsschild (Phase 2) → enemy.take_damage (inkl.
## Zielmarkierung, gibt tatsächlich verlorene LP zurück) → Schadens-XP →
## Ioneneffekte/Markierungen (nicht bei Sekundärschaden).
## Rückgabe: tatsächlich an die Lebenspunkte übergebener Schaden (ohne Überkill).
func _apply_damage(enemy: Enemy, base: float, kind: String, tower: Tower, opts: Dictionary = {}) -> float:
	if enemy == null or not is_instance_valid(enemy) or not enemy.is_alive() or _game_over:
		return 0.0
	var ion_bonus := float(opts.get("ion_bonus", 0.0))
	var pierce := clampf(float(opts.get("armor_pierce", 0.0)), 0.0, 1.0)
	var secondary := bool(opts.get("secondary", false))
	var has_tower := tower != null and is_instance_valid(tower)
	var tower_type := tower.get_type() if has_tower else ""
	var syn_ids := _tower_synergy_ids(tower) if has_tower else []
	var syn_power := _tower_synergy_power(tower) if has_tower else 1.0
	var raw := base
	if ion_bonus > 0.0:
		raw *= ion_bonus
	var is_ion := kind == "ion" or ion_bonus > 0.0
	# --- Synergie-Markierungen (begrenzt; nur mit aktiver Synergie des Turms) --------
	if kind == "blaster" and tower_type == "clone_trooper" and syn_ids.has("clone_coordination") and enemy.has_ion_mark():
		raw *= 1.0 + SYNERGY_CLONE_MARK_BONUS * syn_power
	if kind == "blaster" and (tower_type == "clone_trooper" or tower_type == "clone_heavy") and syn_ids.has("support_link") and enemy.has_sabre_mark():
		raw *= 1.0 + SYNERGY_SUPPORT_MARK_BONUS * syn_power
	if tower_type == "anakin" and syn_ids.has("controlled_attack") and enemy.is_ion_weak():
		raw *= 1.0 + (SYNERGY_CONTROLLED_MARK_BONUS + (SYNERGY_CONTROLLED_PUSH_BONUS if kind == "push" else 0.0)) * syn_power
	# --- Bedingte Skill-Multiplikatoren (jeweils nur einmal, aus den Mods des Turms) ---
	if has_tower:
		var vs_armored := tower.get_mod("vs_armored_pct", 0.0)
		if vs_armored > 0.0 and enemy.get_armor() > 0.0:
			raw *= 1.0 + vs_armored
		var vs_boss := tower.get_mod("vs_boss_pct", 0.0)
		if vs_boss > 0.0 and enemy.is_boss():
			raw *= 1.0 + vs_boss
		# Finisher (Meisterfähigkeit): Bonusschaden gegen Gegner unter 35 % Leben.
		var execute_pct := tower.get_mod("execute_pct", 0.0)
		if execute_pct > 0.0 and enemy.health / maxf(enemy.max_health, 1.0) <= SkillTrees.EXECUTE_THRESHOLD:
			raw *= 1.0 + execute_pct
		# Eröffnungsbonus gegen Gegner mit vollem Leben (z. B. Kopfschuss, Eröffnungshieb).
		var opening_pct := tower.get_mod("opening_pct", 0.0)
		if opening_pct > 0.0 and enemy.health >= enemy.max_health - 0.001:
			raw *= 1.0 + opening_pct
		# Jagdbonus gegen Gegner, die schon vor diesem Treffer gebremst waren.
		var vs_slowed := tower.get_mod("vs_slowed_pct", 0.0)
		if vs_slowed > 0.0 and enemy.get_slow_factor() < 0.999:
			raw *= 1.0 + vs_slowed
	# --- Panzerung (flach, wie GameData.hit_damage; Durchdringung senkt sie anteilig) ---
	var through := maxf(1.0, raw - enemy.get_armor() * (1.0 - pierce))
	var impact := _combat_impact_point(enemy)
	# --- Schildträger-Aura -----------------------------------------------------------------
	var aura := _aura_reduction_for(enemy)
	if aura > 0.0:
		through *= 1.0 - aura
	# --- Persönlicher Energieschild des Schildträgers -------------------------------------
	if enemy.get_behavior() == "shield":
		var personal := enemy.absorb_personal_shield(through, GameData.SHIELD_ION_DRAIN_MULT if is_ion else 1.0)
		if float(personal.get("absorbed", 0.0)) > 0.0:
			through = float(personal.get("through", through))
			_combat_fx.play_hit(impact, true, 0.9, Color(0.45, 0.82, 1.0))
			if audio != null:
				audio.play("hit_shield", impact)
		if bool(personal.get("overloaded", false)):
			_combat_fx.play_hit(impact, true, 1.8, Color(0.55, 0.92, 1.0))
			camera.add_shake(0.05, 0.18)
	# --- Boss-Verteidigungsschild (Phase 2) -------------------------------------------------
	if enemy.is_boss():
		var boss_res := enemy.absorb_boss_shield(through, GameData.BOSS_SHIELD_ION_DRAIN_MULT if is_ion else 1.0)
		if float(boss_res.get("absorbed", 0.0)) > 0.0:
			through = float(boss_res.get("through", through))
			_combat_fx.play_hit(impact, true, 1.1, Color(0.42, 0.80, 1.0))
		if bool(boss_res.get("broke", false)):
			_on_boss_shield_broken(enemy)
	# --- Lebenspunkte (Zielmarkierung wirkt in take_damage; Rückgabe = tatsächlicher Verlust) ---
	var applied := maxf(0.0, through)
	var dealt: float = enemy.take_damage(applied)
	if dealt > 0.0 and has_tower:
		# Erfahrung für tatsächlich zugefügten Schaden (0,10 XP je HP, kein Überkill).
		tower.add_xp(dealt * SkillTrees.XP_PER_DAMAGE)
	if enemy.is_alive() and not secondary:
		if is_ion:
			enemy.apply_ion_weak(ION_WEAK_TIME)
			if enemy.get_behavior() == "technician":
				enemy.interrupt_actions(GameData.REPAIR_INTERRUPT_TIME, 0.0)
		if has_tower:
			if tower_type == "ahsoka" and syn_ids.has("support_link") and (kind == "melee" or kind == "sabre" or kind == "whirl"):
				enemy.apply_sabre_mark(GameData.SABRE_MARK_DURATION)
			if tower_type == "clone_heavy" and is_ion and (syn_ids.has("clone_coordination") or syn_ids.has("support_link")):
				enemy.apply_ion_mark(GameData.ION_MARK_DURATION)
	return dealt


## Nächstgelegene lebende Gegner im Radius (ohne exclude), nach Entfernung sortiert.
func _nearest_enemies(center: Vector3, exclude: Enemy, radius: float, max_count: int) -> Array[Enemy]:
	var result: Array[Enemy] = []
	if radius <= 0.0 or max_count <= 0:
		return result
	var found: Array = []
	var radius_sq := radius * radius
	for enemy in get_active_enemies():
		if enemy == exclude or not enemy.is_alive():
			continue
		var off := enemy.global_position - center
		off.y = 0.0
		var d := off.length_squared()
		if d <= radius_sq:
			found.append([d, enemy])
	found.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for i in mini(max_count, found.size()):
		result.append(found[i][1] as Enemy)
	return result


## 212th "Schwerer Angriff": Flächenschaden um das getroffene Ziel.
func _apply_special_splash(tower: Tower, target: Enemy, center: Vector3) -> void:
	var radius := tower.get_mod("splash_on_special_radius", 0.0)
	var frac := tower.get_mod("splash_on_special_frac", 0.0)
	if radius <= 0.0 or frac <= 0.0:
		return
	var armor_pierce := clampf(float(tower.stats.get("armor_pierce", 0.0)), 0.0, 1.0)
	for other in _nearest_enemies(center, target, radius, 64):
		if not other.is_alive():
			continue
		_apply_damage(other, tower.damage * frac, "splash", tower, {"armor_pierce": armor_pierce, "secondary": true})
		var impact := _combat_impact_point(other)
		_combat_fx.play_hit(impact, false, 1.0, Color(1.0, 0.76, 0.38))
		if _show_damage_numbers():
			_combat_fx.play_damage_number(other.global_position + Vector3(0.0, other.health_bar_height * 0.85 + 0.25, 0.0), tower.damage * frac, Color(1.0, 0.82, 0.45))
		if not other.is_alive():
			_credit_kill(tower, 1, SkillTrees.kill_xp(other.get_type()))


## 212th "Ionenentladung": Ionenentladung mit Schaden und Bremse um das getroffene Ziel.
func _apply_ion_splash(tower: Tower, target: Enemy, center: Vector3) -> void:
	var radius := tower.get_mod("ion_splash_radius", 0.0)
	var frac := tower.get_mod("ion_splash_frac", 0.0)
	if radius <= 0.0:
		return
	var slow_add := tower.get_mod("ion_splash_slow_add", 0.0)
	var slow_duration := tower.get_mod("ion_splash_slow_duration", 0.0)
	var armor_pierce := clampf(float(tower.stats.get("armor_pierce", 0.0)), 0.0, 1.0)
	for other in _nearest_enemies(center, target, radius, 64):
		if not other.is_alive():
			continue
		if frac > 0.0:
			_apply_damage(other, tower.damage * frac, "ion", tower, {"armor_pierce": armor_pierce, "secondary": true})
			if not other.is_alive():
				_credit_kill(tower, 1, SkillTrees.kill_xp(other.get_type()))
		if other.is_alive() and slow_add > 0.0 and slow_duration > 0.0:
			other.apply_slow(clampf(1.0 - slow_add, 0.05, 1.0), slow_duration)
		_combat_fx.play_hit(_combat_impact_point(other), true, 0.9, Color(0.35, 0.85, 1.0))


## 212th-Meisterfähigkeit "Kettenblitz": Ein Ionentreffer springt auf einen weiteren
## Gegner im Umkreis von ion_chain_radius über. Ziele innerhalb der Ionenentladung
## (ion_splash_radius) sind ausgenommen, weil die Entladung sie bereits getroffen hat.
func _apply_ion_chain(tower: Tower, target: Enemy, center: Vector3) -> void:
	if tower == null or not is_instance_valid(tower):
		return
	var chain_radius := tower.get_mod("ion_chain_radius", 0.0)
	var chain_targets := int(roundf(tower.get_mod("ion_chain_targets", 0.0)))
	var chain_frac := tower.get_mod("ion_chain_frac", 0.0)
	if chain_radius <= 0.0 or chain_targets <= 0 or chain_frac <= 0.0:
		return
	var splash_radius := tower.get_mod("ion_splash_radius", 0.0)
	var slow_add := tower.get_mod("ion_chain_slow_add", 0.0)
	var slow_duration := tower.get_mod("ion_chain_slow_duration", 0.0)
	var armor_pierce := clampf(float(tower.stats.get("armor_pierce", 0.0)), 0.0, 1.0)
	var candidates: Array[Enemy] = []
	for other in _nearest_enemies(center, target, chain_radius, 64):
		if not other.is_alive():
			continue
		if splash_radius > 0.0:
			var off := other.global_position - center
			off.y = 0.0
			if off.length() <= splash_radius:
				continue
		candidates.append(other)
		if candidates.size() >= chain_targets:
			break
	for other in candidates:
		var other_pos := other.global_position
		_apply_damage(other, tower.damage * chain_frac, "ion", tower, {"armor_pierce": armor_pierce, "secondary": true})
		var impact := _combat_impact_point(other)
		_combat_fx.play_hit(impact, true, 1.15, Color(0.35, 0.85, 1.0))
		if _show_damage_numbers() and other.last_damage_taken > 0.0:
			_combat_fx.play_damage_number(other_pos + Vector3(0.0, other.health_bar_height * 0.85 + 0.25, 0.0), other.last_damage_taken, Color(0.55, 0.85, 1.0), true)
		if other.is_alive() and slow_add > 0.0 and slow_duration > 0.0:
			other.apply_slow(clampf(1.0 - slow_add, 0.05, 1.0), slow_duration)
		if not other.is_alive():
			_credit_kill(tower, 1, SkillTrees.kill_xp(other.get_type()))


## 501st-Meisterfähigkeit "Kettenaufschaltung": Stirbt ein markierter Gegner, werden alle
## Gegner im Umkreis von mark_spread_radius für mark_spread_duration markiert.
func _spread_mark_from(tower: Tower, center: Vector3, dead_enemy: Enemy) -> void:
	if tower == null or not is_instance_valid(tower):
		return
	var radius := tower.get_mod("mark_spread_radius", 0.0)
	var mark_bonus := tower.get_mod("mark_bonus", 0.0)
	var duration := tower.get_mod("mark_spread_duration", 0.0)
	if radius <= 0.0 or mark_bonus <= 0.0 or duration <= 0.0:
		return
	for other in _nearest_enemies(center, dead_enemy, radius, 64):
		if other.is_alive():
			other.apply_mark(mark_bonus, duration)


## 501st/212th: Schuss durchschlägt weitere Gegner in der Nähe (PIERCE_RADIUS).
func _apply_pierce(tower: Tower, projectile: Projectile, target: Enemy, center: Vector3) -> void:
	var pierce_targets := int(roundf(tower.get_mod("pierce_targets", 0.0)))
	var pierce_frac := tower.get_mod("pierce_frac", 0.0)
	if pierce_targets <= 0 or pierce_frac <= 0.0:
		return
	var armor_pierce := clampf(projectile.get_armor_pierce(), 0.0, 1.0)
	var ion_bonus := projectile.get_ion_bonus() if projectile.get_kind() == "ion" else 0.0
	for other in _nearest_enemies(center, target, SkillTrees.PIERCE_RADIUS, pierce_targets):
		if not other.is_alive():
			continue
		var other_pos := other.global_position
		var pierced_was_marked := other.is_marked()
		_apply_damage(other, projectile.get_damage() * pierce_frac, "pierce", tower, {"armor_pierce": armor_pierce, "ion_bonus": ion_bonus, "secondary": true})
		_combat_fx.play_hit(_combat_impact_point(other), projectile.get_kind() == "ion", 0.9, Color(0.0, 0.0, 0.0, 0.0))
		if _show_damage_numbers() and other.last_damage_taken > 0.0:
			_combat_fx.play_damage_number(other_pos + Vector3(0.0, other.health_bar_height * 0.85 + 0.25, 0.0), other.last_damage_taken, Color(1.0, 0.92, 0.72))
		if not other.is_alive():
			_credit_kill(tower, 1, SkillTrees.kill_xp(other.get_type()))
			if pierced_was_marked:
				_spread_mark_from(tower, other_pos, other)


## Neue Attacke Schockwelle: Flächenschaden (Anteil des Turmschadens) und optionale
## Lähmung rund um den Einschlagpunkt. Das Primärziel ist ausgenommen, wenn source
## gesetzt ist (es hat den Haupttreffer bereits erhalten); die Lähmung trifft alle.
func _apply_nova(tower: Tower, source: Enemy, center: Vector3) -> void:
	if tower == null or not is_instance_valid(tower):
		return
	var radius := tower.get_mod("nova_radius", 0.0)
	var frac := tower.get_mod("nova_frac", 0.0)
	if radius <= 0.0 or frac <= 0.0:
		return
	var stun_s := tower.get_mod("nova_stun", 0.0)
	var pierce := clampf(float(tower.stats.get("armor_pierce", 0.0)), 0.0, 1.0)
	var hits := Combat.splash_targets(get_active_enemies(), center, radius)
	var kills := 0
	var kills_xp := 0
	for enemy in hits:
		if stun_s > 0.0 and enemy.is_alive():
			enemy.stun(stun_s)
		if enemy == source or not enemy.is_alive():
			continue
		_apply_damage(enemy, tower.damage * frac, "nova", tower, {"armor_pierce": pierce, "secondary": true})
		_combat_fx.play_hit(_combat_impact_point(enemy), true, 1.15, Color(0.72, 0.62, 1.0))
		if not enemy.is_alive():
			kills += 1
			kills_xp += SkillTrees.kill_xp(enemy.get_type())
	_combat_fx.play_artillery_explosion(center, maxf(radius * 0.6, 0.7))
	camera.add_shake(0.05, 0.18)
	if audio != null:
		audio.play("explosion_artillery", center)
	if kills > 0:
		_credit_kill(tower, kills, kills_xp)


func _aura_reduction_for(enemy: Enemy) -> float:
	if _aura_sources.is_empty() or enemy.get_behavior() == "shield":
		return 0.0
	var r2 := GameData.SHIELD_AURA_RADIUS * GameData.SHIELD_AURA_RADIUS
	var pos := enemy.global_position
	for src in _aura_sources:
		if src == null or not is_instance_valid(src) or not src.is_alive():
			continue
		if src.get_shield_state() == "disabled":
			continue
		if _flat_dist_sq(src.global_position, pos) <= r2:
			return GameData.SHIELD_AURA_REDUCTION
	return 0.0


func _enemies_in_radius(enemies: Array[Enemy], origin: Vector3, radius: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for e in enemies:
		if e == null or not is_instance_valid(e) or not e.is_alive():
			continue
		var p := e.global_position
		var dx := p.x - origin.x
		var dz := p.z - origin.z
		var reach := radius + e.get_radius()
		if dx * dx + dz * dz <= reach * reach:
			out.append(e)
	return out


func _on_boss_shield_broken(enemy: Enemy) -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	var pos := enemy.global_position + Vector3(0.0, 1.6, 0.0)
	_combat_fx.play_hit(pos, true, 2.4, Color(0.45, 0.85, 1.0))
	_combat_fx.play_sabre_explosion(enemy.global_position, 2.2, Color(0.45, 0.85, 1.0))
	camera.add_shake(0.10, 0.25)
	if audio != null:
		audio.play("shield_overload", pos)
	hud.toast_queued("AT-AT-Schild zusammengebrochen – Angriffsfenster!")


## Signal: Bossphasenwechsel (2 = Verteidigungssystem, 3 = kritischer Zustand).
func _on_boss_phase_changed(enemy: Enemy, phase: int) -> void:
	if enemy == null or not is_instance_valid(enemy) or _game_over:
		return
	# Keine dynamischen Ereignisse mitten im Bossphasenwechsel (Fairness-Regel).
	_boss_phase_lock_left = DynamicEventManager.BOSS_PHASE_LOCK
	var pos := enemy.global_position + Vector3(0.0, 2.0, 0.0)
	hud.set_boss_phase(phase)
	match phase:
		2:
			if audio != null:
				audio.play("boss_phase_shield", pos)
			_combat_fx.play_sabre_explosion(enemy.global_position, 2.4, Color(0.42, 0.80, 1.0))
			_combat_fx.play_hit(pos, true, 2.2, Color(0.45, 0.82, 1.0))
			camera.add_shake(0.16, 0.4)
			hud.toast_queued("AT-AT: Verteidigungsschild aktiv – Ionenwaffen (212th) knacken es!")
		3:
			if audio != null:
				audio.play("boss_phase_critical", pos)
			_combat_fx.play_sabre_explosion(enemy.global_position, 2.2, Color(1.0, 0.55, 0.3))
			_combat_fx.play_hit(pos, false, 2.2, Color(1.0, 0.6, 0.3))
			camera.add_shake(0.20, 0.45)
			hud.toast_queued("AT-AT im kritischen Zustand – jetzt voll zuschlagen!")


## Signal: Schildzustand eines Schildträgers (active/weakened/disabled).
func _on_enemy_shield_state_changed(enemy: Enemy, state: String) -> void:
	if enemy == null or not is_instance_valid(enemy) or _game_over:
		return
	if state == "disabled":
		_combat_fx.play_hit(_combat_impact_point(enemy), true, 1.6, Color(0.5, 0.9, 1.0))
		camera.add_shake(0.04, 0.16)
		hud.toast_queued("Schildträger-Schild überlastet – Angriffsfenster!")


# --- Unterstützungseinheiten: Aura-Quellen und Techniker-Reparatur -------------------------

func get_aura_sources() -> Array[Enemy]:
	return _aura_sources.duplicate()


## Aktualisiert Schildträger-Auren und lässt Techniker mechanische Einheiten in Reichweite
## reparieren (begrenzte Rate und Reserve, Abbruch bei Unterbrechung/leerer Reserve).
## Öffentlich, damit Tests ihn direkt antreiben können.
func _update_support_units(delta: float) -> void:
	_aura_sources.clear()
	var techs: Array[Enemy] = []
	var mechs: Array[Enemy] = []
	for node in _enemy_pool.active_nodes():
		var e := node as Enemy
		if e == null or not e.is_alive():
			continue
		var beh := e.get_behavior()
		if beh == "shield" and e.get_shield_state() != "disabled":
			_aura_sources.append(e)
		elif beh == "technician":
			techs.append(e)
		if GameData.is_mechanical(e.get_type()):
			mechs.append(e)
	var r2 := GameData.REPAIR_RADIUS * GameData.REPAIR_RADIUS
	for tech in techs:
		var target: Enemy = null
		var best := INF
		if tech.can_repair():
			for m in mechs:
				if m == tech or m.health >= m.max_health - 0.01:
					continue
				var d2 := _flat_dist_sq(tech.global_position, m.global_position)
				if d2 <= r2 and d2 < best:
					best = d2
					target = m
		if target != null:
			var amount := minf(GameData.REPAIR_RATE * delta, tech.get_repair_reserve())
			var healed := target.heal_from_repair(amount)
			tech.repair_reserve = maxf(0.0, tech.repair_reserve - healed)
			# Reparatur gilt nur als aktiv, solange danach noch Schaden oder Reserve bleibt.
			var still_working := healed > 0.0 and target.health < target.max_health - 0.01 and tech.repair_reserve > 0.5
			if still_working:
				tech.set_repairing(true, target.global_position)
				var tkey := tech.get_instance_id()
				var timer := float(_repair_fx_timers.get(tkey, 0.0)) - delta
				if timer <= 0.0:
					timer = GameData.REPAIR_FX_INTERVAL
					if audio != null:
						audio.play("repair_weld", tech.global_position)
					_combat_fx.play_hit(_combat_impact_point(target), false, 0.75, Color(1.0, 0.72, 0.30))
				_repair_fx_timers[tkey] = timer
			else:
				if tech.is_repairing():
					tech.set_repairing(false)
				_repair_fx_timers.erase(tech.get_instance_id())
		else:
			if tech.is_repairing():
				tech.set_repairing(false)
			_repair_fx_timers.erase(tech.get_instance_id())


# --- Synergien ---------------------------------------------------------------------------------

func _tower_synergy_ids(tower: Tower) -> Array:
	if tower == null or not is_instance_valid(tower):
		return []
	var by_tower: Dictionary = _synergy_state.get("by_tower", {})
	var entry: Dictionary = by_tower.get(tower.get_instance_id(), {})
	return entry.get("ids", [])


func _tower_synergy_power(tower: Tower) -> float:
	if tower == null or not is_instance_valid(tower):
		return 1.0
	# Synergie-Verstärkung aus dem Skill Tree (synergy_pct, Cap 40 %).
	return clampf(1.0 + tower.get_mod("synergy_pct", 0.0), 1.0, 1.7)


## Wertet alle Synergien neu aus (nur bei Bau/Upgrade/Verkauf/Reset/Skill-Änderung – nie je Frame).
func _recompute_synergies() -> void:
	var towers := _tower_nodes()
	var computed := SynergyData.compute(towers)
	_synergy_state = computed
	var by_tower: Dictionary = computed.get("by_tower", {})
	for tower in towers:
		var entry: Dictionary = by_tower.get(tower.get_instance_id(), {})
		var sp := _tower_synergy_power(tower)
		tower.set_synergy_bonuses({
			"damage_mult": float(entry.get("damage_mult", 0.0)) * sp,
			"range_mult": float(entry.get("range_mult", 0.0)) * sp,
			"fire_rate_mult": float(entry.get("fire_rate_mult", 0.0)) * sp,
		})
	var active_ids: Array = computed.get("active_ids", [])
	for sid in active_ids:
		if not _active_synergy_ids.has(str(sid)):
			_on_synergy_activated(str(sid))
	_active_synergy_ids = active_ids.duplicate()
	_refresh_tower_dock()


func _on_synergy_activated(id: String) -> void:
	if audio != null:
		audio.play("event_synergy")
	if mode == Mode.PLAYING and not _game_over:
		hud.toast_queued("Synergie aktiv: %s" % SynergyData.synergy_name(id))
	if objectives != null:
		objectives.on_synergy_activated(id)


# --- Individuelle Skill Trees -------------------------------------------------

func _on_skill_tree_pressed() -> void:
	if is_skill_tree_open():
		close_skill_tree()
	else:
		open_skill_tree()


## Öffnet die Skill-Tree-Ansicht der ausgewählten (oder übergebenen) Einheit und pausiert die Schlacht.
func open_skill_tree(tower: Tower = null) -> bool:
	if mode != Mode.PLAYING or _game_over or _skill_panel == null:
		return false
	if tower == null:
		tower = _selected_tower
	if tower == null or not is_instance_valid(tower) or tower.get_progress() == null:
		return false
	if _skill_panel.is_open() or is_pause_menu_open() or settings_panel.is_open() or is_guide_open() or _display_confirm.is_open() or has_pending_display_change():
		return false
	_paused_for_skill_tree = true
	_reset_pointer_state()
	hud.set_help_visible(false)
	_skill_panel.open_for(tower)
	if audio != null:
		audio.play("ui_open")
	_update_time_scale()
	return true


func close_skill_tree() -> void:
	if _skill_panel != null and _skill_panel.is_open():
		_skill_panel.close()


func is_skill_tree_open() -> bool:
	return _skill_panel != null and _skill_panel.is_open()


func toggle_skill_tree() -> void:
	if is_skill_tree_open():
		close_skill_tree()
	else:
		open_skill_tree()


func _on_skill_tree_closed() -> void:
	if audio != null:
		audio.play("ui_close")
	if _paused_for_skill_tree:
		_paused_for_skill_tree = false
		_update_time_scale()


func _on_skill_unlock_requested(node_id: String) -> void:
	if _skill_panel == null:
		return
	var tower := _skill_panel.get_tower()
	if tower == null or not is_instance_valid(tower):
		return
	if not tower.unlock_skill(node_id):
		return
	tower.pulse_skill_flash()
	if _combat_fx != null:
		_combat_fx.play_reward(tower.global_position + Vector3(0.0, 2.3, 0.0), SkillTrees.node_name(tower.get_type(), node_id))
	if audio != null:
		audio.play("ui_confirm")
	_refresh_support_auras()
	_recompute_synergies()
	_refresh_tower_dock()
	_skill_panel.refresh_from_tower()
	if objectives != null and tower != null and is_instance_valid(tower):
		objectives.on_unit_level(tower.get_level())


func _on_skill_reset_requested() -> void:
	if _skill_panel == null:
		return
	var tower := _skill_panel.get_tower()
	if tower == null or not is_instance_valid(tower) or tower.get_progress() == null:
		return
	if tower.get_progress().unlocked.is_empty():
		return
	var cost := SkillTrees.RESET_COST
	if economy.resources < cost or not economy.spend(cost):
		hud.toast("Nicht genug Credits für das Zurücksetzen (%d Credits)." % cost)
		_skill_panel.set_status_text("Nicht genug Credits für das Zurücksetzen (%d Credits)." % cost)
		if audio != null:
			AudioManager.play_ui("ui_error")
		return
	var refunded := tower.reset_skills()
	tower.pulse_skill_flash()
	if audio != null:
		audio.play("ui_confirm")
	hud.toast("Skills zurückgesetzt: %d Skillpunkte zurückerstattet (−%d Credits)." % [refunded, cost])
	_refresh_support_auras()
	_recompute_synergies()
	_refresh_tower_dock()
	_skill_panel.refresh_from_tower()
	_skill_panel.set_status_text("Skills zurückgesetzt: %d Skillpunkte zurückerstattet (−%d Credits)." % [refunded, cost])


func _on_tower_progress_changed(tower: Tower) -> void:
	if tower == null:
		return
	if tower == _selected_tower:
		_refresh_tower_dock()
	if is_skill_tree_open() and _skill_panel.get_tower() == tower:
		_skill_panel.refresh_from_tower()


func _on_tower_skills_changed(tower: Tower) -> void:
	if _refreshing_auras:
		return
	_refresh_support_auras()
	_recompute_synergies()
	if tower != null and tower == _selected_tower:
		_refresh_tower_dock()
	if is_skill_tree_open() and tower != null and _skill_panel.get_tower() == tower:
		_skill_panel.refresh_from_tower()


func _on_tower_level_up(tower: Tower, new_level: int) -> void:
	if tower == null or not is_instance_valid(tower):
		return
	if objectives != null:
		objectives.on_unit_level(new_level)
	var unit_name := str(GameData.tower(tower.get_type()).get("name", "Einheit"))
	hud.toast("%s erreicht Level %d – +1 Skillpunkt!" % [unit_name, new_level])
	if _combat_fx != null:
		_combat_fx.play_reward(tower.global_position + Vector3(0.0, 2.3, 0.0), "LEVEL %d" % new_level)
	if audio != null:
		audio.play("ui_confirm")
	if tower == _selected_tower:
		_refresh_tower_dock()
	if is_skill_tree_open() and _skill_panel.get_tower() == tower:
		_skill_panel.refresh_from_tower()


## Berechnet die Auren der unterstützenden Klone (501st taktisch, 212th technisch) neu.
## Läuft nur bei Platzieren, Verkauf, Freischalten, Zurücksetzen und Welt-Reset – nie pro Frame.
## Auren stapeln sich nicht: je Wert zählt der stärkste Turm im Radius. Der Spender selbst
## erhält seine eigene Aura nicht.
func _refresh_support_auras() -> void:
	if _refreshing_auras:
		return
	_refreshing_auras = true
	var towers: Array[Tower] = []
	for child in towers_root.get_children():
		var t := child as Tower
		if t != null and t.get_progress() != null:
			towers.append(t)
	var sources: Array = []
	for t in towers:
		var radius := t.get_aura_radius()
		if radius <= 0.0:
			continue
		var aura := {
			"radius": radius,
			"damage_pct": t.get_mod("aura_damage_pct", 0.0),
			"fire_rate_pct": t.get_mod("aura_fire_rate_pct", 0.0),
			"range_pct": t.get_mod("aura_range_pct", 0.0),
		}
		if float(aura["damage_pct"]) > 0.0 or float(aura["fire_rate_pct"]) > 0.0 or float(aura["range_pct"]) > 0.0:
			sources.append({"tower": t, "aura": aura})
	for t in towers:
		var bonus: Dictionary = {}
		for s in sources:
			var src: Tower = s["tower"]
			if src == t:
				continue
			var aura: Dictionary = s["aura"]
			var off := t.global_position - src.global_position
			off.y = 0.0
			if off.length() > float(aura["radius"]):
				continue
			for key in ["damage_pct", "fire_rate_pct", "range_pct"]:
				var value := float(aura[key])
				if value > float(bonus.get(key, 0.0)):
					bonus[key] = value
		t.set_aura_mods(bonus)
	_refreshing_auras = false


# --- Aktive Spezialfähigkeiten -------------------------------------------------------------------

func _on_ability_pressed() -> void:
	if mode != Mode.PLAYING or _game_over or _paused_for_settings or _paused_for_menu or _paused_for_guide or _paused_for_skill_tree:
		return
	use_selected_ability()


## Löst die Spezialfähigkeit des ausgewählten Trupps aus (Taste X oder Panel-Knopf).
func use_selected_ability() -> bool:
	if mode != Mode.PLAYING or _game_over:
		return false
	var tower := _selected_tower
	if tower == null or not is_instance_valid(tower) or not tower.has_ability():
		return false
	var reason := tower.get_ability_block_reason()
	if reason != "":
		match reason:
			"cooldown":
				hud.toast("%s noch %.1f s." % [tower.get_ability_name(), tower.get_ability_cooldown_left()])
			"no_target":
				hud.toast("%s: kein Ziel in Reichweite." % tower.get_ability_name())
		AudioManager.play_ui("ui_error")
		hud.flash_ability_denied()
		return false
	return tower.start_ability()


func _on_ability_started(tower: Tower, type: String) -> void:
	if audio != null:
		var snd := str(AbilityData.def(type).get("sound", ""))
		if not snd.is_empty():
			audio.play(snd, tower.global_position)
	if objectives != null:
		objectives.on_ability_used(type)
	if tower == _selected_tower:
		_refresh_tower_dock()


func _on_ability_finished(tower: Tower, _type: String) -> void:
	if tower == _selected_tower:
		_refresh_ability_hud()


func _on_ability_tick(tower: Tower, type: String, step: int) -> void:
	if _game_over or mode != Mode.PLAYING or tower == null or not is_instance_valid(tower):
		return
	var def := AbilityData.def(type)
	var power := tower.get_ability_power()
	var radius := tower.get_ability_radius()
	var origin := tower.global_position
	var enemies := get_active_enemies()
	match type:
		"clone_trooper":
			# Präzisionssalve: einzelner gezielter Hochgeschwindigkeitsschuss auf das Ziel.
			var target := tower.get_ability_target()
			if target == null or not is_instance_valid(target) or not target.is_alive():
				return
			var shot_origin := tower.get_ability_origin()
			var speed := float(tower.stats.get("projectile_speed", projectile_pool.projectile_speed)) * float(def.get("speed_mult", 1.45))
			var pierce := clampf(float(tower.stats.get("armor_pierce", 0.0)) + float(def.get("armor_pierce", 0.4)), 0.0, 0.95)
			if audio != null:
				audio.play("blaster_shot", shot_origin)
			projectile_pool.fire_typed(shot_origin, target, tower.damage * power, {
				"kind": "blaster", "level": tower.get_level(), "tower": tower, "speed": speed, "armor_pierce": pierce,
			})
		"ahsoka":
			# Doppelklingenwirbel: drei schnelle Treffer rundherum.
			var mults: Array = def.get("tick_mults", [1.0])
			var step_mult := float(mults[clampi(step, 0, mults.size() - 1)])
			var whirl_pierce := clampf(float(tower.stats.get("armor_pierce", 0.0)) + float(def.get("armor_pierce", 0.6)), 0.0, 0.95)
			if audio != null:
				audio.play("sabre_swing_ahsoka", origin + Vector3(0.0, 1.4, 0.0))
			for e in _enemies_in_radius(enemies, origin, radius):
				_ability_hit(tower, e, tower.damage * power * step_mult, "whirl", whirl_pierce, {}, 1.2, "hit_sabre")
			_combat_fx.play_sabre_explosion(origin, radius * 0.72, _sabre_color_for(type))
			camera.add_shake(0.05, 0.14)
		"anakin":
			# Machtstoß: Schaden, Slow, Unterbrechung von Reparatur und Ausweichmanövern.
			var slow := float(def.get("slow", 0.5))
			var duration := float(def.get("slow_duration", 2.0))
			var interrupt := float(def.get("interrupt", 3.0))
			var slow_bonus := tower.get_mod("slow_add", 0.0)
			var slow_dur_bonus := tower.get_mod("slow_duration_add", 0.0)
			var controlled := _tower_synergy_ids(tower).has("controlled_attack")
			var syn_power := _tower_synergy_power(tower)
			for e in _enemies_in_radius(enemies, origin, radius):
				var was_ion_weak := e.is_ion_weak()
				_ability_hit(tower, e, tower.damage * power, "push", float(def.get("armor_pierce", 0.3)), {}, 1.25, "")
				if not e.is_alive():
					continue
				var slow_now := slow
				var dur_now := duration
				if was_ion_weak and controlled:
					slow_now *= 1.0 - clampf(float(def.get("push_slow_bonus", 0.35)), 0.0, 0.6) * syn_power
					dur_now += PUSH_SLOW_DURATION_BONUS * syn_power
				e.apply_slow(clampf(slow_now - slow_bonus, 0.15, 0.9), dur_now + slow_dur_bonus)
				e.interrupt_actions(interrupt, interrupt)
			_combat_fx.play_sabre_explosion(origin, radius * 0.7, Color(0.45, 0.72, 1.0))
			_combat_fx.play_hit(origin + Vector3(0.0, 1.2, 0.0), false, 2.0, Color(0.5, 0.75, 1.0))
			camera.add_shake(0.10, 0.25)
		"clone_heavy":
			# Ionen-EMP: Ionenschaden, Slow für Mechanik, Reparatur-Stopp, Schild-Entzug.
			var ion_bonus := float(def.get("ion_bonus", 1.5))
			if float(tower.stats.get("ion_bonus", 0.0)) > 0.0:
				ion_bonus = maxf(ion_bonus, float(tower.stats["ion_bonus"]))
			var emp_pierce := clampf(float(tower.stats.get("armor_pierce", 0.0)), 0.0, 0.95)
			var emp_interrupt := float(def.get("interrupt", 3.0))
			var shield_drain := float(def.get("shield_drain", 70.0))
			var boss_drain := float(def.get("boss_shield_drain", 130.0))
			var emp_slow := clampf(float(def.get("mech_slow", 0.40)) - tower.get_mod("slow_add", 0.0), 0.15, 0.9)
			var emp_slow_dur := float(def.get("mech_slow_duration", 3.0)) + tower.get_mod("slow_duration_add", 0.0)
			for e in _enemies_in_radius(enemies, origin, radius):
				_ability_hit(tower, e, tower.damage * power, "ion", emp_pierce, {"ion_bonus": ion_bonus}, 1.2, "")
				if not e.is_alive():
					continue
				if e.get_behavior() == "shield" and e.get_shield_state() != "disabled":
					if e.drain_personal_shield(shield_drain):
						_combat_fx.play_hit(_combat_impact_point(e), true, 1.7, Color(0.45, 0.88, 1.0))
				if e.is_boss() and e.is_boss_shield_active():
					if e.drain_boss_shield(boss_drain):
						_on_boss_shield_broken(e)
				if GameData.is_mechanical(e.get_type()):
					e.apply_slow(emp_slow, emp_slow_dur)
				e.interrupt_actions(emp_interrupt, 0.0)
			_combat_fx.play_sabre_explosion(origin, radius * 0.8, Color(0.35, 0.80, 1.0))
			_combat_fx.play_hit(origin + Vector3(0.0, 1.3, 0.0), true, 2.6, Color(0.40, 0.85, 1.0))
			camera.add_shake(0.12, 0.30)


## Trifft einen Gegner mit Fähigkeiten-Schaden über den zentralen Schadenspfad
## (FX, optionale Trefferzahl, Abschusszuordnung). Rückgabe: angewandter Schaden.
func _ability_hit(tower: Tower, enemy: Enemy, base: float, kind: String, pierce: float, opts: Dictionary = {}, hit_scale: float = 1.1, hit_sound: String = "") -> float:
	if enemy == null or not is_instance_valid(enemy) or not enemy.is_alive():
		return 0.0
	var o := opts.duplicate()
	o["armor_pierce"] = pierce
	var applied := _apply_damage(enemy, base, kind, tower, o)
	if applied <= 0.0:
		return 0.0
	var impact := _combat_impact_point(enemy)
	var ion_like := kind == "ion" or kind == "emp"
	_combat_fx.play_hit(impact, ion_like, hit_scale, Color(0.72, 0.95, 1.0) if ion_like else Color(0.0, 0.0, 0.0, 0.0))
	if _show_damage_numbers():
		_combat_fx.play_damage_number(enemy.global_position + Vector3(0.0, enemy.health_bar_height * 0.85 + 0.25, 0.0), applied, Color(0.55, 0.85, 1.0) if ion_like else Color(1.0, 0.97, 0.9), kind == "push" or kind == "whirl")
	if not hit_sound.is_empty() and audio != null and enemy.is_alive():
		audio.play(hit_sound, impact)
	if not enemy.is_alive():
		_credit_kill(tower, 1)
	return applied


# --- HUD-Anzeige für Fähigkeiten ---------------------------------------------------------------

func _refresh_ability_hud() -> void:
	var tower := _selected_tower
	if tower == null or not is_instance_valid(tower) or not tower.has_ability():
		return
	var reason := ""
	if tower.is_ability_active():
		reason = "active"
	elif tower.ability_cooldown_left > 0.0:
		reason = "cooldown"
	elif bool(tower.get_ability_def().get("needs_target", false)):
		var target := tower.get_target()
		if target == null or not is_instance_valid(target) or not target.is_alive():
			reason = "no_target"
	hud.set_ability_state(tower.get_ability_name(), tower.ability_cooldown_left, tower.get_ability_cooldown(), reason)


func _update_ability_ready_audio() -> void:
	for tower in _tower_nodes():
		if not tower.has_ability():
			continue
		var id := tower.get_instance_id()
		var ready := tower.ability_cooldown_left <= 0.0 and not tower.is_ability_active()
		var was: bool = bool(_ability_ready_flags.get(id, true))
		if ready and not was and audio != null:
			audio.play("ability_ready")
		_ability_ready_flags[id] = ready


# =====================================================================================
#  Phase 2: Vorbereitungsfenster, Routenanzeige, dynamische Ereignisse, Missionsziele
# =====================================================================================

## Baut den Checkpoint-Datenstand für einen sicheren Zeitpunkt zwischen zwei Wellen.
## Gibt {} zurück, solange eine Welle läuft oder die Schlacht beendet ist.
func _build_checkpoint_snapshot(manual: bool) -> Dictionary:
	if mode != Mode.PLAYING or _game_over:
		return {}
	if wave_manager == null or wave_manager.is_wave_active():
		return {}
	if not HothLevels.has_level(current_level_id):
		return {}
	var towers: Array = []
	for child in towers_root.get_children():
		var tower := child as Tower
		if tower == null or tower.get_progress() == null:
			continue
		var p: TowerProgress = tower.get_progress()
		var entry := p.to_save_dict()
		entry["pos"] = [tower.global_position.x, tower.global_position.z]
		entry["rotation_y"] = tower.rotation.y
		towers.append(entry)
	var completed := clampi(wave_manager.current_wave, 0, maxi(0, wave_manager.total_waves() - 1))
	return {
		"planet_id": "hoth",
		"level_id": current_level_id,
		"completed_waves": completed,
		"next_wave": completed + 1,
		"credits": economy.resources,
		"lives": economy.lives,
		"max_lives": _level_start_lives,
		"battle_time": _battle_time,
		"towers": towers,
		"objectives": objectives.snapshot() if objectives != null else {},
		"battle_stats": {
			"credits_earned": _battle_credits_earned,
			"kills": _battle_kills,
			"enemy_deaths": _battle_enemy_deaths,
			"towers_built": _battle_towers_built,
		},
		"saved_at": Time.get_datetime_string_from_system(false, true),
		"manual": manual,
	}


## Speichert den aktiven Speicherplatz (Kampagnenfortschritt + Metadaten + Checkpoint).
## Aktualisiert den Speicherindikator und – falls offen – den Statustext im Pausenmenü.
func _save_progress(reason: String, checkpoint: Dictionary, show_indicator: bool = true, manual: bool = false, ledger_note: String = "") -> bool:
	if save_manager == null or not SaveManager.storage_allowed() or _progress == null:
		_last_save_ok = false
		return false
	if active_slot <= 0:
		if SaveManager.legacy_compat_mode():
			active_slot = 1
		else:
			_last_save_ok = false
			if show_indicator and hud != null:
				hud.show_save_indicator("Speichern fehlgeschlagen – kein Speicherplatz", false)
			if pause_menu != null:
				pause_menu.set_save_status("Speichern fehlgeschlagen – kein Speicherplatz aktiv. Bitte im Hauptmenü eine Kampagne wählen.", false)
			return false
	var total_time := _playtime_base + _playtime_session
	var meta := {
		"last_planet_id": "hoth",
		"last_level_id": current_level_id if HothLevels.has_level(current_level_id) else "",
		"playtime_seconds": total_time,
		"last_played_at": Time.get_datetime_string_from_system(false, true),
	}
	var res: Dictionary
	if SaveManager.legacy_compat_mode():
		res = save_manager.save_slot(1, _progress, meta, {})
	else:
		res = save_manager.save_slot(active_slot, _progress, meta, checkpoint)
	_last_save_ok = bool(res.get("ok", false))
	if _last_save_ok:
		_playtime_base = total_time
		_playtime_session = 0.0
		if not checkpoint.is_empty():
			_last_checkpoint_wave = int(checkpoint.get("completed_waves", 0))
			_last_checkpoint_level = str(checkpoint.get("level_id", current_level_id))
			var saved_data: Dictionary = res.get("data", {}) if res.get("data") is Dictionary else {}
			_last_checkpoint_saved_at = str(saved_data.get("last_saved_at", ""))
		else:
			_last_checkpoint_wave = -1
			_last_checkpoint_level = ""
			_last_checkpoint_saved_at = ""
		if mode == Mode.MENU:
			_refresh_menu_save_state()
		if show_indicator and hud != null and not SaveManager.legacy_compat_mode():
			hud.show_save_indicator("Spielstand gespeichert", true)
		if pause_menu != null and pause_menu.is_open():
			_set_pause_saved_status(checkpoint, ledger_note)
	else:
		var msg := str(res.get("message", "Speichern fehlgeschlagen."))
		print("Spiel speichern fehlgeschlagen (%s): %s" % [reason, msg])
		if show_indicator and hud != null:
			hud.show_save_indicator("Speichern fehlgeschlagen", false)
		if pause_menu != null:
			pause_menu.set_save_status("Speichern fehlgeschlagen – erneut versuchen. Der letzte Speicherpunkt bleibt erhalten.", false)
		if audio != null:
			AudioManager.play_ui("ui_error")
	return _last_save_ok


func _set_pause_saved_status(checkpoint: Dictionary, ledger_note: String = "") -> void:
	if pause_menu == null:
		return
	var text := "Spielstand gespeichert."
	if not checkpoint.is_empty():
		var wave := int(checkpoint.get("completed_waves", 0))
		if wave <= 0:
			text = "Spielstand gespeichert (vor Welle 1). Beim Fortsetzen startet Welle 1 erst auf deinen Befehl."
		else:
			text = "Spielstand gespeichert · Welle %d abgeschlossen · bereit für Welle %d." % [wave, wave + 1]
	if not ledger_note.is_empty():
		text += " " + ledger_note
	pause_menu.set_save_status(text, true)


## Nach jedem Wellenabschluss (Wellen 1..9) entsteht im Vorbereitungsfenster automatisch
## ein sicherer Speicherpunkt. Eine während der Welle vorgemerkte manuelle Speicherung
## wird hier ausgeführt und bestätigt.
func _save_checkpoint_after_wave(wave: int) -> void:
	var was_manual := _manual_save_pending
	_manual_save_pending = false
	if save_manager == null or not SaveManager.storage_allowed():
		return
	if active_slot <= 0 and not SaveManager.legacy_compat_mode():
		return
	var checkpoint := _build_checkpoint_snapshot(was_manual)
	if checkpoint.is_empty():
		return
	var ok := _save_progress("saved_checkpoint_wave", checkpoint, true, was_manual, "")
	if ok and was_manual and hud != null and not SaveManager.legacy_compat_mode():
		hud.show_save_indicator("Spielstand gespeichert · Welle %d" % wave, true)


## Manuelles Speichern aus dem Pausenmenü. Läuft eine Welle, wird die Speicherung nur
## vorgemerkt und nach dem Wellenabschluss am sicheren Speicherpunkt ausgeführt.
func _on_save_pressed() -> void:
	if mode != Mode.PLAYING or _game_over:
		return
	if not SaveManager.storage_allowed():
		if pause_menu != null:
			pause_menu.set_save_status("Speichern ist in diesem Modus nicht verfügbar.", false)
		return
	if wave_manager != null and wave_manager.is_wave_active():
		_manual_save_pending = true
		if pause_menu != null:
			pause_menu.set_save_status("Speicherung vorgemerkt – erfolgt automatisch nach Abschluss von Welle %d. Letzter Speicherpunkt: %s." % [wave_manager.current_wave, _checkpoint_summary()], true)
		if hud != null and not SaveManager.legacy_compat_mode():
			hud.show_save_indicator("Speicherung vorgemerkt", true, 2.0)
		if audio != null:
			audio.play("ui_confirm")
		return
	if active_slot <= 0 and not SaveManager.legacy_compat_mode():
		if pause_menu != null:
			pause_menu.set_save_status("Kein Speicherplatz aktiv – bitte über das Hauptmenü eine Kampagne wählen.", false)
		return
	var checkpoint := _build_checkpoint_snapshot(true)
	if checkpoint.is_empty():
		if pause_menu != null:
			pause_menu.set_save_status("Speichern ist gerade nicht möglich.", false)
		return
	_save_progress("saved_manual", checkpoint, true, true, "")


func _checkpoint_summary() -> String:
	if _last_checkpoint_wave < 0:
		return "noch keiner"
	var wave_text := "vor Welle 1" if _last_checkpoint_wave == 0 else "Welle %d" % _last_checkpoint_wave
	return "%s (%s)" % [wave_text, _short_level_name(_last_checkpoint_level)]


## Zeigt im Pausenmenü immer den tatsächlichen Speicherzustand – nie ein falsches Versprechen.
func _refresh_pause_save_status() -> void:
	if pause_menu == null:
		return
	if not SaveManager.storage_allowed():
		pause_menu.set_save_status("Speichern ist in diesem Modus nicht verfügbar.", false)
	elif _manual_save_pending:
		pause_menu.set_save_status("Speicherung vorgemerkt – erfolgt nach Abschluss der laufenden Welle. Letzter Speicherpunkt: %s." % _checkpoint_summary(), true)
	elif wave_manager != null and wave_manager.is_wave_active():
		pause_menu.set_save_status("Welle %d läuft – Speichern erst nach Wellenende. Letzter Speicherpunkt: %s." % [wave_manager.current_wave, _checkpoint_summary()], true)
	elif _prep_active or (wave_manager != null and wave_manager.current_wave == 0):
		if _last_checkpoint_wave >= 0:
			pause_menu.set_save_status("Zwischen zwei Wellen – letzter Speicherpunkt: %s. Erneutes Speichern ist sofort möglich." % _checkpoint_summary(), true)
		else:
			pause_menu.set_save_status("Zwischen zwei Wellen – Speichern erstellt sofort einen sicheren Speicherpunkt.", true)
	else:
		pause_menu.set_save_status("Speicherpunkte entstehen nach jeder Welle.", true)


## Lädt einen sicheren Checkpoint: Vorbereitungsfenster zwischen zwei Wellen, alle
## Einheiten mit individuellem Fortschritt, Credits, Leben und Ziele wiederhergestellt.
## Keine Welle startet automatisch.
func _start_checkpoint_battle(checkpoint: Dictionary) -> void:
	if not is_inside_tree():
		return
	var level_id := str(checkpoint.get("level_id", ""))
	if not HothLevels.has_level(level_id):
		print("SaveManager: Checkpoint verweist auf unbekanntes Level: %s" % level_id)
		return
	current_level_id = level_id
	if headquarters != null:
		headquarters.close_instant()
	_galaxy_from_hq = false
	_clear_transient_state()
	_reset_world()
	_set_space_mode(false)
	mode = Mode.PLAYING
	_restore_checkpoint_state(checkpoint)
	if audio != null:
		audio.play("ui_start")
		audio.set_ambience_state("gameplay")
		audio.set_snow_level(str(settings.data["graphics"]["snow"]))
		audio.update_camera(camera.global_position)
	camera.go_to_gameplay(true)
	# Beim Laden eines Checkpoints startet nie automatisch eine Welle.
	_autostart = false
	_auto_timer = 0.0
	main_menu.close_instant()
	hud.hide_end_overlay()
	hud.play_enter()
	hud.set_situation_expanded(settings.data["gameplay"].get("situation_expanded", false) == true)
	_speed = _default_speed()
	hud.set_speed(_speed)
	hud.set_autostart(false)
	_refresh_all_hud()
	_update_time_scale()
	_update_music_state()
	_prep_active = true
	_prep_completed_wave = clampi(int(checkpoint.get("completed_waves", 0)), 0, maxi(0, wave_manager.total_waves() - 1))
	_prep_clear_bonus = 0
	# Wellen-Dock rechts oben auf den geladenen Stand bringen (nächste Welle vorbereiten).
	var loaded_wave := wave_manager.current_wave
	var next_wave_num := loaded_wave + 1
	if next_wave_num <= wave_manager.total_waves():
		hud.set_wave(loaded_wave, _wave_total())
		hud.set_wave_ready(next_wave_num, wave_manager.enemy_count_for_wave(next_wave_num), wave_manager.get_wave_label(next_wave_num), GameData.wave_start_bonus(next_wave_num))
	_start_prep_window(true)
	_refresh_wave_ready_texts()
	_refresh_route_display()
	_update_wave_progress()
	var wave := int(checkpoint.get("completed_waves", 0))
	var wave_text := "vor Welle 1" if wave <= 0 else "Welle %d abgeschlossen" % wave
	hud.toast_queued("Checkpoint geladen · %s · %s" % [_short_level_name(current_level_id), wave_text])
	if _visual_warmup != null:
		_visual_warmup.request_warmup("battle")


func _restore_checkpoint_state(checkpoint: Dictionary) -> void:
	var credits := int(checkpoint.get("credits", _level_start_credits))
	var lives := int(checkpoint.get("lives", _level_start_lives))
	economy.reset(credits, lives)
	wave_manager.restore_completed_waves(int(checkpoint.get("completed_waves", 0)))
	var stats: Dictionary = checkpoint.get("battle_stats", {}) if checkpoint.get("battle_stats") is Dictionary else {}
	_battle_credits_earned = int(stats.get("credits_earned", 0))
	_battle_kills = int(stats.get("kills", 0))
	_battle_enemy_deaths = int(stats.get("enemy_deaths", 0))
	_battle_towers_built = int(stats.get("towers_built", 0))
	_battle_time = float(checkpoint.get("battle_time", 0.0))
	var raw_towers: Array = checkpoint.get("towers", []) if checkpoint.get("towers") is Array else []
	for raw in raw_towers:
		if raw is Dictionary:
			_restore_tower_from_checkpoint(raw as Dictionary)
	_refresh_support_auras()
	_recompute_synergies()
	if objectives != null:
		if checkpoint.get("objectives") is Dictionary and not (checkpoint["objectives"] as Dictionary).is_empty():
			objectives.restore_snapshot(checkpoint["objectives"] as Dictionary)
		else:
			objectives.reset()
			objectives.on_lives_changed(lives)
	_last_checkpoint_wave = wave_manager.current_wave
	_last_checkpoint_level = current_level_id
	_last_checkpoint_saved_at = str(checkpoint.get("saved_at", ""))


## Stellt eine einzelne platzierte Einheit wieder her: Typ, Position, Orientierung,
## XP/Stufe/Skillpunkte/Knoten. Werte und Modifikatoren werden frisch berechnet.
func _restore_tower_from_checkpoint(entry: Dictionary) -> bool:
	var type := str(entry.get("type", ""))
	if not GameData.is_tower_type(type) or GameData.tower(type).is_empty():
		return false
	var pos_raw: Variant = entry.get("pos", [])
	if not (pos_raw is Array) or (pos_raw as Array).size() != 2:
		return false
	var point := Vector2(float((pos_raw as Array)[0]), float((pos_raw as Array)[1]))
	if not can_place_at(point):
		print("SaveManager: Einheit %s bei %s kann nicht wiederhergestellt werden (Platzierung ungültig)." % [type, str(point)])
		return false
	var tower := TOWER_SCENE.instantiate() as Tower
	tower.visual_pool = _tower_visual_pool
	tower.configure(type)
	tower.set_event_range_mult(1.0)
	towers_root.add_child(tower)
	tower.position = Vector3(point.x, 0.0, point.y)
	tower.rotation.y = float(entry.get("rotation_y", atan2(point.x, point.y)))
	tower.set_think_phase(float(towers_root.get_child_count() % 6) * 0.017)
	tower.fire_requested.connect(_on_tower_fired.bind(tower))
	tower.ability_started.connect(_on_ability_started)
	tower.ability_tick.connect(_on_ability_tick)
	tower.ability_finished.connect(_on_ability_finished)
	tower.progress_changed.connect(_on_tower_progress_changed)
	tower.skills_changed.connect(_on_tower_skills_changed)
	tower.level_up.connect(_on_tower_level_up)
	tower.restore_progress_from_save(entry)
	_ability_ready_flags[tower.get_instance_id()] = true
	if audio != null and (type == "ahsoka" or type == "anakin"):
		var tpos := Vector3(point.x, 0.0, point.y)
		audio.acquire_loop("tower_%d" % tower.get_instance_id(), "sabre_hum_ahsoka" if type == "ahsoka" else "sabre_hum_anakin", tpos + Vector3(0.0, 1.6, 0.0))
	return true


func format_time(seconds: float) -> String:
	var total := int(maxf(0.0, seconds))
	return "%02d:%02d" % [total / 60, total % 60]


## Dauer des Vorbereitungsfensters nach einer Welle (Einstellung gameplay.prep_time).
func prep_duration() -> float:
	var value := int(settings.data["gameplay"].get("prep_time", GameSettings.PREP_TIME_DEFAULT))
	if value <= 0:
		value = GameSettings.PREP_TIME_DEFAULT
	return float(value)


func is_prep_active() -> bool:
	return _prep_active


func get_prep_remaining() -> float:
	return _auto_timer if _prep_active else 0.0


func get_dynamic_events() -> DynamicEventManager:
	return dynamic_events


func get_objectives() -> MissionObjectives:
	return objectives


func get_battle_time() -> float:
	return _battle_time


func _start_prep_window(checkpoint_loaded: bool = false) -> void:
	if not _prep_active or hud == null:
		return
	var next_wave := wave_manager.current_wave + 1
	if next_wave > wave_manager.total_waves():
		hud.hide_prep_window()
		return
	var summary := {
		"wave": _prep_completed_wave,
		"label": wave_manager.get_wave_label(_prep_completed_wave),
		"credits": _prep_clear_bonus,
		"lives": economy.lives,
		"max_lives": _level_start_lives,
		"kills": _battle_enemy_deaths,
		"checkpoint_loaded": checkpoint_loaded,
	}
	var preview := _build_wave_preview(next_wave)
	hud.show_prep_window(summary, preview, _auto_timer if _autostart else 0.0, _autostart)


func _refresh_prep_countdown() -> void:
	if not _prep_active or hud == null:
		return
	if not hud.is_prep_window_visible():
		_start_prep_window()
	else:
		hud.update_prep_countdown(_auto_timer if _autostart else 0.0, _autostart)


## Wellenvorschau (Gegner, Routen mit Bedrohungsstufe, Besonderheiten, Boss/Elite).
## Datengetrieben aus GameData.WAVES + RouteData; auch für Tests/HUD nutzbar.
func _build_wave_preview(wave_number: int) -> Dictionary:
	return WaveBriefing.build_wave_preview(wave_number, wave_manager)


func get_wave_preview(wave_number: int) -> Dictionary:
	return _build_wave_preview(wave_number)


func _routes_plain(counts: Dictionary, prefix: String) -> String:
	return WaveBriefing.routes_plain(counts, prefix)


func _routes_bbcode(counts: Dictionary, prefix: String) -> String:
	return WaveBriefing.routes_bbcode(counts, prefix)


## Routenverteilung, die gerade angezeigt wird: laufende Welle, sonst nächste Welle.
func _route_counts_for_display() -> Dictionary:
	return WaveBriefing.route_counts_for_display(wave_manager)


## Aktualisiert Routenwarnungen auf der Karte, Routenvorschau im Wellen-Dock und Einsatzlage.
func _refresh_route_display() -> void:
	if map == null or hud == null:
		return
	var counts := _route_counts_for_display()
	map.set_route_alerts(counts)
	var active := wave_manager.is_wave_active()
	var prefix := "Aktuelle Routen" if active else "Routen"
	hud.set_wave_preview(_routes_plain(counts, prefix), _routes_bbcode(counts, prefix))
	_refresh_situation()


func _situation_route_entries() -> Array:
	return WaveBriefing.situation_route_entries(wave_manager)


func _situation_event_text() -> String:
	return WaveBriefing.situation_event_text(dynamic_events)


## Aktualisiert das linke Einsatzlage-Panel (ereignisbasiert, nie pro Frame).
func _refresh_situation() -> void:
	if hud == null or objectives == null:
		return
	var total_waves := _wave_total()
	var primary := "Primär: %d/%d Wellen + AT-AT-Boss besiegen" % [mini(wave_manager.current_wave, total_waves), total_waves]
	hud.set_situation(primary, objectives.get_all_states(), _situation_route_entries(), _situation_event_text())


# --- Dynamische Ereignisse: Game-Anbindung -------------------------------------------------

func _update_dynamic_events(delta: float) -> void:
	if dynamic_events == null:
		return
	var wave_active := wave_manager.is_wave_active()
	var wave := wave_manager.current_wave
	var total := wave_manager.total_waves() if wave_manager.uses_definitions() else 0
	var boss_wave := wave_active and total > 0 and wave >= total
	var context := {
		"wave_active": wave_active,
		"wave": wave,
		"total_waves": total,
		"boss_present": _has_active_boss() or boss_wave,
		"boss_lock": _boss_phase_lock_left > 0.0,
	}
	dynamic_events.advance(delta, context)
	if not dynamic_events.is_busy():
		_event_ui_key = ""
		return
	var info := dynamic_events.get_current_info()
	var event_id := str(info.get("id", ""))
	var phase := str(info.get("phase", ""))
	var time_left := float(info.get("time_left", 0.0))
	if phase == DynamicEventManager.PHASE_ACTIVE:
		if event_id == "ice_instability":
			_ice_tick_accum += delta
			while _ice_tick_accum >= ICE_TICK_INTERVAL:
				_ice_tick_accum -= ICE_TICK_INTERVAL
				_apply_ice_zone_tick()
		elif event_id == "blizzard":
			for tower in _tower_nodes():
				if not is_equal_approx(tower.event_range_mult, BLIZZARD_RANGE_MULT):
					tower.set_event_range_mult(BLIZZARD_RANGE_MULT)
	# Banner-Status und Einsatzlage nur bei sichtbarer Änderung (0,1-s-Raster) schreiben.
	var status := ("Warnung · %.1f s" % time_left) if phase == DynamicEventManager.PHASE_WARNING else ("Aktiv · %.1f s" % time_left)
	var ui_key := phase + "|" + event_id + "|" + status
	if ui_key != _event_ui_key:
		_event_ui_key = ui_key
		hud.update_event_banner_status(status)
		hud.set_situation_event_text(_situation_event_text())


func _current_event_range_mult() -> float:
	if dynamic_events != null and dynamic_events.get_current_event_id() == "blizzard" and dynamic_events.get_phase() == DynamicEventManager.PHASE_ACTIVE:
		return BLIZZARD_RANGE_MULT
	return 1.0


## Wendet die Eisflächen-Verlangsamung an (4 Hz, nur auf die feste Zone begrenzt).
func _apply_ice_zone_tick() -> void:
	if _active_event_zone.is_empty():
		return
	var center: Vector2 = _active_event_zone.get("center", Vector2.ZERO)
	var radius_sq := _event_ice_radius * _event_ice_radius
	for enemy in get_active_enemies():
		if not enemy.is_alive():
			continue
		var pos := enemy.global_position
		var dx := pos.x - center.x
		var dz := pos.z - center.y
		var reach := _event_ice_radius + enemy.get_radius() * 0.5
		if dx * dx + dz * dz > maxf(radius_sq, reach * reach):
			continue
		enemy.apply_slow(_event_ice_slow, ICE_TICK_INTERVAL + 0.35)


func _set_tower_event_range(mult: float) -> void:
	for tower in _tower_nodes():
		tower.set_event_range_mult(mult)


## Setzt alle laufenden Ereignis-Wirkungen und -Visuals zurück (Sieg, Niederlage, Neustart).
func _clear_dynamic_event_state() -> void:
	if map != null:
		map.set_blizzard(false)
		map.stop_ice_zone()
		map.stop_supply_ship(true)
	_set_tower_event_range(1.0)
	_active_event_zone = {}
	_ice_tick_accum = 0.0


func _on_event_warned(id: String, def: Dictionary, _payload: Dictionary) -> void:
	var adverse := bool(def.get("adverse", false))
	var name_text := str(def.get("name", ""))
	var warning := float(def.get("warning", 0.0))
	var accent := UIStyle.DANGER_BRIGHT if adverse else UIStyle.SUCCESS_BRIGHT
	var title := ("Warnung: " if adverse else "Ankündigung: ") + name_text
	hud.show_event_banner(title, str(def.get("desc", "")), "in %.1f s" % warning, accent, "info")
	if audio != null:
		audio.play("event_autostart")
	var toast_text := ""
	match id:
		"enemy_reinforcement":
			toast_text = "Warnung: Feindliche Verstärkung über die %s in %.1f s!" % [RouteData.route_name(str(def.get("route", RouteData.NORTH))), warning]
		"supply_drop":
			toast_text = "Versorgungsschiff im Anflug – Landung in %.1f s." % warning
		_:
			toast_text = "%s in %.1f s!" % [title, warning]
	hud.toast_queued(toast_text)
	_refresh_situation()


func _on_event_started(id: String, def: Dictionary, payload: Dictionary) -> void:
	var adverse := bool(def.get("adverse", false))
	var accent := UIStyle.DANGER_BRIGHT if adverse else UIStyle.SUCCESS_BRIGHT
	var title := str(def.get("name", ""))
	var desc := str(def.get("desc", ""))
	var banner_desc := desc
	if id == "enemy_reinforcement":
		banner_desc = "%s – Gruppe über die %s!" % [desc, RouteData.route_name(str(payload.get("route", RouteData.NORTH)))]
	hud.show_event_banner(title, banner_desc, "Aktiv", accent, "boss" if id == "enemy_reinforcement" else "info")
	match id:
		"blizzard":
			map.set_blizzard(true)
			_set_tower_event_range(float(payload.get("range_mult", BLIZZARD_RANGE_MULT)))
			hud.toast_queued("Schneesturm: Reichweite aller Einheiten −20 %% (%.0f s)." % float(def.get("duration", 18.0)))
			if audio != null:
				audio.play("event_wave_start")
		"supply_drop":
			map.play_supply_ship(float(def.get("duration", 6.0)))
			if audio != null:
				audio.play("ui_confirm")
		"ice_instability":
			_active_event_zone = payload.get("zone", {})
			_event_ice_slow = float(payload.get("slow_factor", 0.65))
			_event_ice_radius = float(payload.get("radius", 3.2))
			_ice_tick_accum = ICE_TICK_INTERVAL
			map.play_ice_zone(_active_event_zone, _event_ice_radius)
			hud.toast_queued("Instabile Eisfläche: Gegner im markierten Feld −35 %% Tempo (%.0f s)." % float(def.get("duration", 10.0)))
			if audio != null:
				var center2: Vector2 = _active_event_zone.get("center", Vector2.ZERO)
				audio.play("amb_ice_creak", Vector3(center2.x, 0.2, center2.y))
		"enemy_reinforcement":
			pass  # Gegner kommen über reinforcements_requested (normale Spawn-Queue).
	_refresh_situation()


func _on_event_reinforcements(route: String, entries: Array) -> void:
	var added := wave_manager.queue_reinforcements(route, entries)
	if added > 0:
		hud.toast_queued("Feindliche Verstärkung: %d Gegner über die %s!" % [added, RouteData.route_name(route)])
		if audio != null:
			audio.play("event_wave_start")


func _on_event_supply_arrival(credits: int) -> void:
	if _game_over or credits <= 0:
		return
	economy.earn(credits)
	hud.toast_queued("Versorgung gelandet: +%d Credits!" % credits)
	if audio != null:
		audio.play("ui_credits_gain")


func _on_event_finished(id: String, _def: Dictionary) -> void:
	match id:
		"blizzard":
			map.set_blizzard(false)
			_set_tower_event_range(1.0)
		"ice_instability":
			map.stop_ice_zone()
			_active_event_zone = {}
			_ice_tick_accum = 0.0
		"supply_drop":
			map.stop_supply_ship(false)
	hud.hide_event_banner()
	_refresh_situation()


# --- Missionsziele: Game-Anbindung ---------------------------------------------------------

func _on_objectives_changed() -> void:
	_refresh_situation()


func _on_objective_completed(id: String, def: Dictionary, credits: int) -> void:
	if credits > 0 and not _game_over:
		economy.earn(credits)
	var title := str(def.get("name", id))
	var suffix := (" (+%d Credits)" % credits) if credits > 0 else " (Medaille)"
	if mode == Mode.PLAYING and not _game_over:
		hud.toast_queued("Missionsziel erfüllt: %s%s" % [title, suffix])
		if audio != null:
			audio.play("ui_confirm")
	_refresh_situation()


func _on_objective_failed(id: String, def: Dictionary) -> void:
	if mode == Mode.PLAYING and not _game_over:
		hud.toast_queued("Missionsziel verfehlt: %s" % str(def.get("name", id)))
		_refresh_situation()
