class_name GalaxySelection
extends CanvasLayer
## Vollstaendig neu aufgebautes 3D-Hologramm-Planetennavigationssystem.
##
## Aufbau:
##  - Eigener SubViewport (1920x1080, transparent, eigene World3D) mit Kamera,
##    Licht, Projektionskonsole (HologramProjector), PlanetCarousel mit drei
##    PlanetProjection-Koerpern (Hoth + zwei Platzhalter) und schwachen
##    Projektions-Verbindungen zu den Nebenplaneten.
##  - 2D: neuer Weltraum-/Konsolen-Hintergrund, GalaxyConnector-Overlay,
##    eigenes UI-System (GalaxyUiKit): Top-Leiste, linke Planetenauswahl,
##    rechte Kontextpanels (Systemdaten / Missionskontrolle / Platzhalter),
##    Missionsdetailkarte, Rueckseiten-Hinweis, Hinweiszeile.
##  - Zustandsmaschine: CLOSED -> ACTIVATING -> OVERVIEW -> ZOOMING -> ZOOMED
##    <-> SWITCHING, ZOOMED -> RETURNING -> OVERVIEW, -> DEACTIVATING, -> STARTING.
## Datenquelle bleibt CampaignData/HothLevels/CampaignProgress; Platzhalter
## stammen ausschliesslich aus GalaxyPlanetData und haben keine Level.

signal planet_selected(planet_id: String)
signal mission_selected(planet_id: String, level_id: String)
signal mission_started(planet_id: String, level_id: String)
## Kompatibilitaetssignal; wird einmalig parallel zu mission_started emittiert.
signal map_selected(planet_id: String, level_id: String)
signal back_pressed

enum State { CLOSED, ACTIVATING, OVERVIEW, ZOOMING, ZOOMED, SWITCHING, RETURNING, DEACTIVATING, STARTING }

const DESIGN_SIZE := Vector2(1280, 720)
const VIEWPORT_SIZE := Vector2i(1920, 1080)
const DRAG_THRESHOLD := 5.0
const MARKER_PICK_RADIUS := 30.0
const WHEEL_ZOOM_STEP := 0.065
const ZOOM_MIN := 1.0
const ZOOM_MAX := 1.28
const CARD_ANCHOR_Y := 96.0
const BEAM_BASE_Y := 0.22

const CAM_OVERVIEW_POS := Vector3(0.62, 1.62, 8.70)
const CAM_OVERVIEW_TARGET := Vector3(0.62, 0.62, 0.0)
const CAM_ZOOM_POS := Vector3(0.56, 2.02, 7.15)
const CAM_ZOOM_TARGET := Vector3(0.56, 0.54, 0.0)
const PROJECTOR_OVERVIEW_POS := Vector3(0.0, -1.98, 0.0)
const PROJECTOR_ZOOM_POS := Vector3(0.0, -1.94, 0.0)

const PLANET_SCENE := preload("res://scenes/galaxy/planet_projection.tscn")
const PROJECTOR_SCENE := preload("res://scenes/galaxy/hologram_projector.tscn")
const CARD_SCENE := preload("res://scenes/galaxy/mission_detail_card.tscn")
const BACKDROP_SHADER := preload("res://shaders/galaxy_backdrop.gdshader")
const BEAM_SHADER := preload("res://shaders/galaxy_projector_beam.gdshader")

# --- 3D-Welt ---------------------------------------------------------------
var _viewport: SubViewport
var _world_env: WorldEnvironment
var _camera: Camera3D
var _sun: DirectionalLight3D
var _fill: DirectionalLight3D
var _carousel: PlanetCarousel
var _projector: HologramProjector
var _tether_nodes: Array[MeshInstance3D] = []
var _tether_mats: Array[ShaderMaterial] = []

# --- 2D-Aufbau -------------------------------------------------------------
var _root: Control
var _backdrop: ColorRect
var _backdrop_mat: ShaderMaterial
var _view_rect: TextureRect
var _overlay: GalaxyConnector
var _ui: Control
var _top_bar: PanelContainer
var _back_button: Button
var _title_label: Label
var _subtitle_label: Label
var _counter_label: Label
var _zoom_indicator_label: Label
var _selector_panel: PanelContainer
var _selector_count_label: Label
var _selector_list: VBoxContainer
var _planet_entries: Dictionary = {}
var _prev_button: Button
var _next_button: Button
var _system_view_button: Button
var _overview_panel: PanelContainer
var _planet_panel: PanelContainer
var _overview_index_label: Label
var _overview_name_label: Label
var _overview_status_chip: PanelContainer
var _overview_status_label: Label
var _overview_subtitle_label: Label
var _overview_desc_label: Label
var _overview_progress_block: VBoxContainer
var _planet_progress_value: Label
var _planet_progress_bar: ProgressBar
var _overview_placeholder_block: VBoxContainer
var _overview_fact_values: Array[Label] = []
var _overview_action_button: Button
var _hoth_row_sub: Label
var _zoom_panel: PanelContainer
var _zoom_progress_label: Label
var _zoom_meter: ProgressBar
var _placeholder_panel: PanelContainer
var _placeholder_system_label: Label
var _placeholder_headline_label: Label
var _placeholder_text_label: Label
var _placeholder_fact_values: Array[Label] = []
var _placeholder_back_button: Button
var _placeholder_radar: PlaceholderRadar
var _hint_bar: PanelContainer
var _hint_label: Label
var _carousel_hints: CarouselHintLayer
var _hint_alpha := 0.0
var _backside_notice: PanelContainer
var _backside_mission_label: Label
var _backside_button: Button
var _card: MissionDetailCard

# --- Zustand / Daten -------------------------------------------------------
var _state: int = State.CLOSED
var _active_id: String = ""
var _planet_id: String = ""
var _profile: Dictionary = {}
var _return_state_after_switch: int = State.ZOOMED
var _switching_in_zoom := false
var _progress: CampaignProgress = null
var _fallback_progress: CampaignProgress = null
var _marker_meta: Dictionary = {}
var _markers_cache: Dictionary = {}
var _marker_screen: Array[Dictionary] = []
var _marker_screen_by_id: Dictionary = {}
var _disc_center := Vector2.ZERO
var _disc_radius := 0.0
var _selected_level_id: String = ""
var _hovered_level_id: String = ""
var _selected_on_back := false
var _reduce_motion := false
var _glow_enabled := true
var _state_time := 0.0
var _cam_blend := 0.0
var _zoom_target := 1.0
var _zoom_display := 1.0
var _starting_level := ""
var _start_guard := false
var _ui_built := false

# --- Eingabe / Rotation ----------------------------------------------------
var _left_down := false
var _drag_candidate := false
var _drag_active := false
var _flank_candidate := ""
var _pressed_marker := ""
var _press_body := ""
var _press_pos := Vector2.ZERO
var _last_drag_pos := Vector2.ZERO
var _drag_vel_rad := Vector2.ZERO
var _last_motion_usec := 0
var _last_pointer_pos := Vector2.ZERO
var _pointer_inside := false

# --- Tweens ----------------------------------------------------------------
var _flow_tween: Tween = null
var _marker_tween: Tween = null
var _rot_tween: Tween = null


func _ready() -> void:
	layer = 32
	_active_id = GalaxyPlanetData.PLANET_ID
	_planet_id = _active_id
	_profile = GalaxyPlanetData.planet_profile(_active_id)
	_build_world()
	_build_ui()
	_refresh_markers()
	_ui_built = true
	_shutdown_visuals()
	GalaxyPreviewArt.start_prewarm()


func _exit_tree() -> void:
	GalaxyPreviewArt.cancel_prewarm()


func _process(delta: float) -> void:
	if _state == State.CLOSED:
		return
	_state_time += delta
	_sync_planet_view_axes()
	if _carousel != null:
		_carousel.advance(delta)
	_update_zoom_display(delta)
	if _ui_built:
		_update_markers_screen()
		_update_hover()
		_update_selection_view()
		_update_connector_entries()
		_update_carousel_hints(delta)
	_update_beam_span()
	_update_tethers()
	GalaxyPreviewArt.finish_prewarm(false)


# ===========================================================================
# Oeffentliche Steuerung
# ===========================================================================

func set_progress(progress: CampaignProgress) -> void:
	_progress = progress
	if _ui_built:
		_refresh_markers()


func get_progress() -> CampaignProgress:
	return _progress


func refresh_progress() -> void:
	if _ui_built:
		_refresh_markers()


func set_reduce_motion(enabled: bool) -> void:
	_reduce_motion = enabled
	if _projector != null:
		_projector.set_reduce_motion(enabled)
	if _carousel != null:
		for pid in _carousel.planet_ids():
			var p := _carousel.get_planet(pid)
			if p != null and p.controller != null:
				p.controller.velocity = Vector2.ZERO
		if enabled and _state == State.OVERVIEW:
			_active_planet().set_idle_rotation(false)
		elif not enabled and _state == State.OVERVIEW:
			_active_planet().set_idle_rotation(true)


func set_glow_enabled(enabled: bool) -> void:
	_glow_enabled = enabled
	if _backdrop_mat != null:
		_backdrop_mat.set_shader_parameter("energy", 1.0 if enabled else 0.86)


func is_open() -> bool:
	return _state != State.CLOSED and _root != null and _root.visible


func get_state() -> int:
	return _state


func get_state_name() -> String:
	match _state:
		State.CLOSED: return "CLOSED"
		State.ACTIVATING: return "ACTIVATING"
		State.OVERVIEW: return "OVERVIEW"
		State.ZOOMING: return "ZOOMING"
		State.ZOOMED: return "ZOOMED"
		State.SWITCHING: return "SWITCHING"
		State.RETURNING: return "RETURNING"
		State.DEACTIVATING: return "DEACTIVATING"
		State.STARTING: return "STARTING"
	return "CLOSED"


func get_selected_planet() -> String:
	if _state == State.ZOOMING or _state == State.ZOOMED or _state == State.STARTING:
		return _active_id
	if _state == State.SWITCHING and _return_state_after_switch == State.ZOOMED:
		return _active_id
	return ""


## Aktiver Koerper unabhaengig vom Zustand (auch in Systemansicht).
func get_active_planet_id() -> String:
	return _active_id


func get_selected_mission() -> String:
	return _selected_level_id


func get_hovered_mission() -> String:
	return _hovered_level_id


func get_back_button() -> Button:
	return _back_button


func get_hoth_button() -> Button:
	return get_planet_entry(GalaxyPlanetData.PLANET_ID)


func get_planet_entry(planet_id: String) -> Button:
	var entry: Dictionary = _planet_entries.get(planet_id, {})
	return entry.get("button") as Button


func get_planet_selector() -> PanelContainer:
	return _selector_panel


func get_prev_button() -> Button:
	return _prev_button


func get_next_button() -> Button:
	return _next_button


func get_system_view_button() -> Button:
	return _system_view_button


func get_overview_panel() -> PanelContainer:
	return _overview_panel


func get_planet_panel() -> PanelContainer:
	return _planet_panel


func get_zoom_panel() -> PanelContainer:
	return _zoom_panel


func get_placeholder_panel() -> PanelContainer:
	return _placeholder_panel


func get_backside_notice() -> PanelContainer:
	return _backside_notice


func get_backside_button() -> Button:
	return _backside_button


func get_hint_bar() -> PanelContainer:
	return _hint_bar


func get_top_bar() -> PanelContainer:
	return _top_bar


func get_card() -> MissionDetailCard:
	return _card


func get_connector() -> GalaxyConnector:
	return _overlay


func get_planet() -> PlanetProjection:
	return _active_planet()


func get_planet_by_id(planet_id: String) -> PlanetProjection:
	if _carousel == null:
		return null
	return _carousel.get_planet(planet_id)


func get_hoth_planet() -> PlanetProjection:
	return get_planet_by_id(GalaxyPlanetData.PLANET_ID)


func get_carousel() -> PlanetCarousel:
	return _carousel


func get_projector() -> HologramProjector:
	return _projector


func get_camera() -> Camera3D:
	return _camera


func get_viewport_node() -> SubViewport:
	return _viewport


func get_root_control() -> Control:
	return _root


func get_zoom_indicator() -> Label:
	return _zoom_indicator_label


func get_zoom_target() -> float:
	return _zoom_target


func get_zoom_display() -> float:
	return _zoom_display


func get_marker_meta(level_id: String) -> Dictionary:
	return (_marker_meta.get(level_id, {}) as Dictionary).duplicate(true)


func get_marker_screen(level_id: String) -> Dictionary:
	return (_marker_screen_by_id.get(level_id, {}) as Dictionary).duplicate(true)


func get_marker_screen_pos(level_id: String) -> Vector2:
	var entry: Dictionary = _marker_screen_by_id.get(level_id, {})
	return entry.get("pos", Vector2(-9999, -9999)) as Vector2


func get_visible_marker_ids() -> Array[String]:
	var out: Array[String] = []
	for entry in _marker_screen:
		if float(entry.get("fade", 0.0)) > 0.3 and float(entry.get("reveal", 0.0)) > 0.5:
			out.append(str(entry.get("level_id", "")))
	return out


func _active_planet() -> PlanetProjection:
	if _carousel == null:
		return null
	return _carousel.active_planet()


func _hoth_planet() -> PlanetProjection:
	return get_planet_by_id(GalaxyPlanetData.PLANET_ID)


func _active_index() -> int:
	if _carousel == null:
		return 0
	return maxi(0, _carousel.planet_ids().find(_active_id))


# ===========================================================================
# Oeffnen, Schliessen, Zustandswechsel
# ===========================================================================

## Oeffnet die Hologramm-Auswahl mit cineastischer Projektor-Aktivierung.
func open() -> void:
	if _state != State.CLOSED or not _ui_built:
		return
	_kill_flow_tween()
	_kill_marker_tween()
	_kill_rot_tween()
	_active_id = GalaxyPlanetData.PLANET_ID
	_planet_id = _active_id
	_profile = GalaxyPlanetData.planet_profile(_active_id)
	_selected_level_id = ""
	_hovered_level_id = ""
	_selected_on_back = false
	_zoom_target = 1.0
	_zoom_display = 1.0
	_cam_blend = 0.0
	_reset_pointer()
	_refresh_markers()
	for pid in _carousel.planet_ids():
		var p := _carousel.get_planet(pid)
		if p != null:
			p.reset_orientation()
			p.set_idle_rotation(false)
			p.set_marker_reveal(0.0)
			p.set_dragging(false)
			if p.controller != null:
				p.controller.velocity = Vector2.ZERO
	_hoth_planet().set_marker_focus("", "")
	_card.hide_card(true)
	_card.set_start_busy(false)
	_overlay.reset_connector()
	_backside_notice.visible = false
	_zoom_panel.visible = false
	_placeholder_panel.visible = false
	_zoom_panel.modulate.a = 1.0
	_placeholder_panel.modulate.a = 1.0
	_overview_panel.visible = true
	_overview_panel.modulate.a = 0.0
	_selector_panel.modulate.a = 0.0
	_top_bar.modulate.a = 0.0
	_hint_bar.modulate.a = 0.0
	_ui.modulate = Color(1, 1, 1, 1)
	visible = true
	_root.visible = true
	_viewport.size = VIEWPORT_SIZE
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	set_process(true)
	for pid in _carousel.planet_ids():
		var p := _carousel.get_planet(pid)
		if p != null:
			p.set_process(true)
			p.set_process_mode(Node.PROCESS_MODE_ALWAYS)
	_projector.set_process(true)
	_projector.set_process_mode(Node.PROCESS_MODE_ALWAYS)
	_overlay.set_process(true)
	_overlay.set_process_mode(Node.PROCESS_MODE_ALWAYS)
	set_process_mode(Node.PROCESS_MODE_ALWAYS)
	_relayout()
	_state = State.ACTIVATING
	_state_time = 0.0
	_apply_state_start_pose()
	_update_active_ui()
	_update_hint()
	var t := _start_flow_tween()
	t.set_parallel(true)
	t.tween_method(_projector.set_activation, 0.0, 1.0, _dur(1.85)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_method(_projector.set_beam_energy, 0.0, 1.0, _dur(0.95)).set_delay(_dur(0.62)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_method(_carousel.set_global_reveal, 0.0, 1.0, _dur(1.15)).set_delay(_dur(0.52)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_top_bar, "modulate:a", 1.0, _dur(0.38)).set_delay(_dur(0.34))
	t.tween_property(_selector_panel, "modulate:a", 1.0, _dur(0.42)).set_delay(_dur(0.42))
	t.tween_property(_overview_panel, "modulate:a", 1.0, _dur(0.46)).set_delay(_dur(0.78))
	t.tween_property(_hint_bar, "modulate:a", 1.0, _dur(0.40)).set_delay(_dur(0.92))
	t.chain().tween_callback(_on_activation_finished)


## Schliesst sofort ohne Animation/Signal (Szenenwechsel, Menue-Reset, Tests).
func close_instant() -> void:
	_kill_flow_tween()
	_kill_marker_tween()
	_kill_rot_tween()
	_reset_pointer()
	_state = State.CLOSED
	_state_time = 0.0
	_selected_level_id = ""
	_hovered_level_id = ""
	_selected_on_back = false
	_zoom_target = 1.0
	_zoom_display = 1.0
	_cam_blend = 0.0
	_starting_level = ""
	_start_guard = false
	if _card != null:
		_card.hide_card(true)
		_card.set_start_busy(false)
	if _overlay != null:
		_overlay.reset_connector()
		_overlay.set_marker_entries([], {}, 0.0)
	if _backside_notice != null:
		_backside_notice.visible = false
	if _zoom_panel != null:
		_zoom_panel.visible = false
		_zoom_panel.modulate.a = 1.0
	if _placeholder_panel != null:
		_placeholder_panel.visible = false
		_placeholder_panel.modulate.a = 1.0
	if _overview_panel != null:
		_overview_panel.visible = true
		_overview_panel.modulate.a = 1.0
	if _selector_panel != null:
		_selector_panel.modulate.a = 1.0
	if _top_bar != null:
		_top_bar.modulate.a = 1.0
	if _hint_bar != null:
		_hint_bar.modulate.a = 1.0
	if _ui != null:
		_ui.modulate = Color(1, 1, 1, 1)
	if _system_view_button != null:
		_system_view_button.visible = false
	if _zoom_indicator_label != null:
		_zoom_indicator_label.visible = false
	if _carousel != null:
		_active_id = GalaxyPlanetData.PLANET_ID
		_planet_id = _active_id
		_profile = GalaxyPlanetData.planet_profile(_active_id)
		_carousel.set_global_reveal(1.0)
		_carousel.set_layout(_active_id, false, 0.0, true)
		for pid in _carousel.planet_ids():
			var p := _carousel.get_planet(pid)
			if p != null:
				p.reset_orientation()
				p.set_dragging(false)
				p.set_marker_reveal(0.0)
				p.set_marker_focus("", "")
				p.set_energy(1.0)
				p.set_focus(0.5)
				p.set_idle_rotation(false)
				if p.controller != null:
					p.controller.velocity = Vector2.ZERO
		_carousel.set_global_reveal(0.0)
		_carousel.set_zoom_display(1.0)
		_update_active_ui()
		_update_panels_for_state(true)
	if _projector != null:
		_projector.reset_state()
	if _root != null:
		_root.visible = false
	visible = false
	_shutdown_visuals()


## Springt in den Endzustand der laufenden Uebergangsanimation (Tests/QA).
func complete_transition_now() -> void:
	if _state == State.CLOSED:
		return
	match _state:
		State.ACTIVATING:
			_kill_flow_tween()
			_on_activation_finished()
		State.ZOOMING:
			_kill_flow_tween()
			_apply_zoom_final()
			_on_zoom_finished()
		State.SWITCHING:
			_kill_flow_tween()
			_on_switch_finished(true)
		State.RETURNING:
			_kill_flow_tween()
			_apply_return_final()
			_on_return_finished(true)
		State.DEACTIVATING:
			_kill_flow_tween()
			_apply_deactivate_final()
			_on_deactivate_finished()


## Waehlt einen Planeten: in der Systemansicht wechselt ein anderer Koerper den Fokus,
## der bereits aktive Koerper wird geoeffnet. In der Fokusansicht wird direkt gewechselt.
func select_planet(planet_id: String) -> void:
	if not GalaxyPlanetData.has_body(planet_id):
		return
	if _state == State.OVERVIEW:
		if planet_id == _active_id:
			_begin_zoom()
		else:
			_begin_switch(planet_id, false)
	elif _state == State.ZOOMED:
		if planet_id != _active_id:
			_begin_switch(planet_id, true)


## Waehlt eine Mission auf Hoth (fuer Tests/QA; im UI ueber Marker-Klick).
func select_mission(level_id: String) -> void:
	if _state == State.ZOOMED:
		_on_marker_clicked(level_id)


func return_to_overview() -> void:
	_return_to_overview()


func back_to_planet_overview() -> void:
	_on_back_pressed()


## Setzt einen fehlgeschlagenen Startversuch zurueck (falls Game den Start ablehnt).
func abort_start() -> void:
	if _state != State.STARTING:
		return
	_start_guard = false
	_starting_level = ""
	_state = State.ZOOMED
	_zoom_target = 1.0
	if _card != null:
		_card.set_start_busy(false)
	if _projector != null:
		_projector.set_beam_energy(1.24)
	_update_selection_view()
	_update_panels_for_state(true)
	_update_hint()


func _start_flow_tween() -> Tween:
	_kill_flow_tween()
	_flow_tween = create_tween()
	_flow_tween.set_ignore_time_scale(true)
	return _flow_tween


func _kill_flow_tween() -> void:
	if _flow_tween != null and _flow_tween.is_valid():
		_flow_tween.kill()
	_flow_tween = null


func _kill_marker_tween() -> void:
	if _marker_tween != null and _marker_tween.is_valid():
		_marker_tween.kill()
	_marker_tween = null


func _kill_rot_tween() -> void:
	if _rot_tween != null and _rot_tween.is_valid():
		_rot_tween.kill()
	_rot_tween = null


func _dur(seconds: float) -> float:
	return maxf(0.06, seconds * (0.35 if _reduce_motion else 1.0))


func _apply_state_start_pose() -> void:
	_cam_blend = 0.0
	_apply_camera_blend(0.0)
	_carousel.set_global_reveal(0.0)
	_carousel.set_layout(_active_id, false, 0.0, true)
	_zoom_display = 1.0
	_zoom_target = 1.0
	_projector.position = PROJECTOR_OVERVIEW_POS
	_projector.reset_state()
	_projector.set_beam_energy(0.0)
	_projector.set_zoom_boost(0.0)
	_update_beam_span()
	_update_tethers()


func _set_hoth_marker_reveal(v: float) -> void:
	var hoth := _hoth_planet()
	if hoth != null:
		hoth.set_marker_reveal(clampf(v, 0.0, 1.0))


func _start_marker_reveal(instant: bool) -> void:
	_kill_marker_tween()
	var hoth := _hoth_planet()
	if hoth == null:
		return
	if _active_id != GalaxyPlanetData.PLANET_ID or _state != State.ZOOMED:
		hoth.set_marker_reveal(0.0)
		return
	if instant or _reduce_motion:
		hoth.set_marker_reveal(1.0)
		return
	hoth.set_marker_reveal(0.0)
	_marker_tween = create_tween()
	_marker_tween.set_ignore_time_scale(true)
	_marker_tween.tween_method(_set_hoth_marker_reveal, 0.0, 1.0, _dur(0.75)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _on_activation_finished() -> void:
	if _state != State.ACTIVATING:
		return
	_apply_overview_final()
	_state = State.OVERVIEW
	_state_time = 0.0
	_update_hint()
	_active_planet().set_idle_rotation(not _reduce_motion)
	_focus_default.call_deferred()


func _apply_overview_final() -> void:
	_cam_blend = 0.0
	_apply_camera_blend(0.0)
	_carousel.set_global_reveal(1.0)
	_carousel.set_layout(_active_id, false, 0.0, true)
	_zoom_display = 1.0
	_zoom_target = 1.0
	for pid in _carousel.planet_ids():
		var p := _carousel.get_planet(pid)
		if p != null:
			p.set_idle_rotation(false)
	var hoth := _hoth_planet()
	if hoth != null:
		hoth.set_marker_reveal(0.0)
		hoth.set_marker_focus("", "")
	_projector.position = PROJECTOR_OVERVIEW_POS
	_projector.set_activation(1.0)
	_projector.set_beam_energy(1.0)
	_projector.set_zoom_boost(0.0)
	_top_bar.modulate.a = 1.0
	_selector_panel.modulate.a = 1.0
	_hint_bar.modulate.a = 1.0
	_update_panels_for_state(true)
	_update_active_ui()
	_update_hint()
	_update_beam_span()


func _begin_zoom() -> void:
	if _state != State.OVERVIEW:
		return
	_kill_flow_tween()
	_kill_marker_tween()
	_kill_rot_tween()
	_reset_pointer()
	_selected_level_id = ""
	_hovered_level_id = ""
	_selected_on_back = false
	_set_hovered("")
	_zoom_target = 1.0
	_zoom_display = 1.0
	_carousel.set_zoom_display(1.0)
	for pid in _carousel.planet_ids():
		var p := _carousel.get_planet(pid)
		if p != null:
			p.set_idle_rotation(false)
			if p.controller != null:
				p.controller.velocity = Vector2.ZERO
	var planet := _active_planet()
	planet.reset_orientation()
	planet.set_dragging(false)
	planet.set_marker_reveal(0.0)
	_hoth_planet().set_marker_focus("", "")
	_hoth_planet().set_marker_reveal(0.0)
	_card.hide_card(true)
	_connector_reset()
	_backside_notice.visible = false
	_state = State.ZOOMING
	_state_time = 0.0
	planet_selected.emit(_active_id)
	AudioManager.play_ui("ui_select")
	_fade_panel(_overview_panel, false, 0.22)
	_zoom_panel.visible = false
	_placeholder_panel.visible = false
	_backside_notice.visible = false
	_system_view_button.visible = false
	_update_hint()
	var dur := _dur(1.10)
	_carousel.set_layout(_active_id, true, dur, _reduce_motion)
	var t := _start_flow_tween()
	t.set_parallel(true)
	t.tween_method(_apply_camera_blend, _cam_blend, 1.0, _dur(1.16)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_projector, "position", PROJECTOR_ZOOM_POS, _dur(1.06)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_method(_projector.set_zoom_boost, _projector.zoom_boost, 1.0, _dur(1.05)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_method(_projector.set_beam_energy, _projector.beam_energy, 1.24, _dur(0.90)).set_delay(_dur(0.20)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if _active_id == GalaxyPlanetData.PLANET_ID:
		t.tween_method(_set_hoth_marker_reveal, 0.0, 1.0, _dur(0.95)).set_delay(_dur(0.30)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.chain().tween_callback(_on_zoom_finished)


func _apply_zoom_final() -> void:
	_kill_marker_tween()
	_cam_blend = 1.0
	_apply_camera_blend(1.0)
	_carousel.set_layout(_active_id, true, 0.0, true)
	_zoom_display = 1.0
	_zoom_target = 1.0
	_carousel.set_zoom_display(1.0)
	var planet := _active_planet()
	planet.set_idle_rotation(false)
	planet.set_dragging(false)
	if planet.controller != null:
		planet.controller.velocity = Vector2.ZERO
	_projector.position = PROJECTOR_ZOOM_POS
	_projector.set_activation(1.0)
	_projector.set_beam_energy(1.24)
	_projector.set_zoom_boost(1.0)
	if _active_id == GalaxyPlanetData.PLANET_ID:
		_hoth_planet().set_marker_reveal(1.0)
	else:
		_hoth_planet().set_marker_reveal(0.0)
	_zoom_panel.visible = false
	_placeholder_panel.visible = false
	_update_panels_for_state(true)
	_update_beam_span()
	_update_hint()


func _on_zoom_finished() -> void:
	if _state != State.ZOOMING:
		return
	_state = State.ZOOMED
	_state_time = 0.0
	_zoom_target = 1.0
	_refresh_markers()
	_update_panels_for_state(false)
	_update_active_ui()
	_update_hint()
	_update_markers_screen()
	_update_camera_and_tethers_now()


## direction: +1/-1 erzwingt die Drehrichtung des Karussells; 0 waehlt den kuerzesten Weg.
func _begin_switch(target_id: String, in_zoom: bool, direction: int = 0) -> void:
	if not GalaxyPlanetData.has_body(target_id) or target_id == _active_id:
		return
	if in_zoom and _state != State.ZOOMED:
		return
	if not in_zoom and _state != State.OVERVIEW:
		return
	_kill_flow_tween()
	_kill_marker_tween()
	_kill_rot_tween()
	_reset_pointer()
	_selected_level_id = ""
	_hovered_level_id = ""
	_selected_on_back = false
	_set_hovered("")
	_card.hide_card(true)
	_connector_reset()
	_backside_notice.visible = false
	var old_planet := _active_planet()
	if old_planet != null:
		old_planet.set_idle_rotation(false)
		old_planet.set_dragging(false)
		old_planet.set_marker_reveal(0.0)
		if old_planet.controller != null:
			old_planet.controller.velocity = Vector2.ZERO
	_hoth_planet().set_marker_focus("", "")
	_active_id = target_id
	_planet_id = target_id
	_profile = GalaxyPlanetData.planet_profile(target_id)
	var new_planet := _active_planet()
	if new_planet != null:
		new_planet.reset_orientation()
		new_planet.set_dragging(false)
		new_planet.set_marker_reveal(0.0)
		new_planet.set_idle_rotation(false)
		if new_planet.controller != null:
			new_planet.controller.velocity = Vector2.ZERO
	_switching_in_zoom = in_zoom
	_return_state_after_switch = State.ZOOMED if in_zoom else State.OVERVIEW
	_zoom_target = 1.0
	_zoom_display = 1.0
	_carousel.set_zoom_display(1.0)
	_state = State.SWITCHING
	_state_time = 0.0
	planet_selected.emit(_active_id)
	AudioManager.play_ui("ui_select")
	_fade_panel(_overview_panel, false, 0.18)
	_fade_panel(_zoom_panel, false, 0.16)
	_fade_panel(_placeholder_panel, false, 0.16)
	_system_view_button.visible = false
	_back_button.visible = true
	_update_hint()
	_update_selector()
	_update_top_labels()
	var dur := _dur(0.95)
	var switch_dir := signi(direction)
	if switch_dir == 0:
		switch_dir = _carousel.direction_to(target_id)
	_carousel.set_layout(_active_id, in_zoom, dur, _reduce_motion, switch_dir)
	var base_beam := 1.24 if in_zoom else 1.0
	var t := _start_flow_tween()
	t.set_parallel(true)
	t.tween_method(_switch_beam_pulse.bind(base_beam), 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.chain().tween_callback(_on_switch_finished.bind(false))


func _switch_beam_pulse(v: float, base_beam: float) -> void:
	if _projector != null:
		_projector.set_beam_energy(clampf(base_beam + sin(v * PI) * 0.22, 0.0, 1.7))


func _apply_switch_final(in_zoom: bool) -> void:
	_carousel.snap()
	_zoom_target = 1.0
	_zoom_display = 1.0
	_carousel.set_zoom_display(1.0)
	_cam_blend = 1.0 if in_zoom else 0.0
	_apply_camera_blend(_cam_blend)
	_projector.set_activation(1.0)
	_projector.set_zoom_boost(1.0 if in_zoom else 0.0)
	_projector.set_beam_energy(1.24 if in_zoom else 1.0)
	if in_zoom:
		_projector.position = PROJECTOR_ZOOM_POS
	else:
		_projector.position = PROJECTOR_OVERVIEW_POS
	var planet := _active_planet()
	if planet != null:
		planet.set_idle_rotation(false)
		planet.set_dragging(false)
		if planet.controller != null:
			planet.controller.velocity = Vector2.ZERO
	_update_beam_span()
	_update_tethers()


func _on_switch_finished(instant: bool = false) -> void:
	if _state != State.SWITCHING:
		return
	var in_zoom := _switching_in_zoom
	_apply_switch_final(in_zoom)
	_state = _return_state_after_switch
	_state_time = 0.0
	if in_zoom:
		_start_marker_reveal(instant or _reduce_motion)
		_update_panels_for_state(instant)
		_update_active_ui()
		_update_hint()
		_update_markers_screen()
	else:
		_hoth_planet().set_marker_reveal(0.0)
		var planet := _active_planet()
		if planet != null:
			planet.reset_orientation()
			planet.set_idle_rotation(not _reduce_motion)
		_update_panels_for_state(instant)
		_update_active_ui()
		_update_hint()
		_focus_default.call_deferred()


func _return_to_overview() -> void:
	if _state != State.ZOOMED:
		return
	_kill_flow_tween()
	_kill_marker_tween()
	_kill_rot_tween()
	_reset_pointer()
	AudioManager.play_ui("ui_back")
	_selected_level_id = ""
	_hovered_level_id = ""
	_selected_on_back = false
	_set_hovered("")
	_hoth_planet().set_marker_focus("", "")
	_hoth_planet().set_marker_reveal(0.0)
	_connector_reset()
	_card.hide_card(true)
	_zoom_panel.visible = false
	_placeholder_panel.visible = false
	_backside_notice.visible = false
	_system_view_button.visible = false
	var planet := _active_planet()
	if planet != null:
		planet.set_idle_rotation(false)
		planet.set_dragging(false)
		if planet.controller != null:
			planet.controller.velocity = Vector2.ZERO
	_zoom_target = 1.0
	_zoom_display = 1.0
	_carousel.set_zoom_display(1.0)
	_state = State.RETURNING
	_state_time = 0.0
	_update_hint()
	var dur := _dur(0.92)
	_carousel.set_layout(_active_id, false, dur, _reduce_motion)
	var t := _start_flow_tween()
	t.set_parallel(true)
	t.tween_method(_apply_camera_blend, _cam_blend, 0.0, _dur(0.96)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_projector, "position", PROJECTOR_OVERVIEW_POS, _dur(0.90)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_method(_projector.set_zoom_boost, _projector.zoom_boost, 0.0, _dur(0.86)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_method(_projector.set_beam_energy, _projector.beam_energy, 1.0, _dur(0.78)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.chain().tween_callback(_on_return_finished.bind(false))


func _apply_return_final() -> void:
	_carousel.snap()
	_zoom_target = 1.0
	_zoom_display = 1.0
	_carousel.set_zoom_display(1.0)
	_cam_blend = 0.0
	_apply_camera_blend(0.0)
	_projector.position = PROJECTOR_OVERVIEW_POS
	_projector.set_activation(1.0)
	_projector.set_beam_energy(1.0)
	_projector.set_zoom_boost(0.0)
	_hoth_planet().set_marker_reveal(0.0)
	_hoth_planet().set_marker_focus("", "")
	_update_beam_span()
	_update_tethers()
	_update_panels_for_state(true)
	_update_hint()


func _on_return_finished(_instant: bool = false) -> void:
	if _state != State.RETURNING:
		return
	_apply_return_final()
	_state = State.OVERVIEW
	_state_time = 0.0
	var planet := _active_planet()
	if planet != null:
		planet.reset_orientation()
		planet.set_idle_rotation(not _reduce_motion)
		planet.set_marker_reveal(0.0)
	_update_panels_for_state(_instant)
	_update_active_ui()
	_update_hint()
	_focus_default.call_deferred()


## Startet die Deaktivierungsanimation und meldet danach back_pressed an Game.
func _begin_deactivate() -> void:
	if _state == State.CLOSED or _state == State.DEACTIVATING or _state == State.STARTING:
		return
	_kill_flow_tween()
	_kill_marker_tween()
	_kill_rot_tween()
	_reset_pointer()
	_selected_level_id = ""
	_hovered_level_id = ""
	_selected_on_back = false
	_set_hovered("")
	_hoth_planet().set_marker_focus("", "")
	_hoth_planet().set_marker_reveal(0.0)
	for pid in _carousel.planet_ids():
		var p := _carousel.get_planet(pid)
		if p != null:
			p.set_idle_rotation(false)
			p.set_dragging(false)
			if p.controller != null:
				p.controller.velocity = Vector2.ZERO
	_connector_reset()
	_card.hide_card(true)
	_backside_notice.visible = false
	_state = State.DEACTIVATING
	_state_time = 0.0
	AudioManager.play_ui("ui_back")
	var t := _start_flow_tween()
	t.set_parallel(true)
	t.tween_property(_ui, "modulate:a", 0.0, _dur(0.22))
	t.tween_method(_projector.set_beam_energy, _projector.beam_energy, 0.0, _dur(0.34)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_method(_projector.set_activation, _projector.activation, 0.0, _dur(0.46)).set_delay(_dur(0.06)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_method(_projector.set_zoom_boost, _projector.zoom_boost, 0.0, _dur(0.40))
	t.tween_method(_carousel.set_global_reveal, _carousel._global_reveal, 0.0, _dur(0.44)).set_delay(_dur(0.04)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_method(_apply_camera_blend, _cam_blend, 0.0, _dur(0.46)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.chain().tween_callback(_on_deactivate_finished)


func _apply_deactivate_final() -> void:
	_ui.modulate.a = 0.0
	_projector.set_beam_energy(0.0)
	_projector.set_activation(0.0)
	_projector.set_zoom_boost(0.0)
	_carousel.set_global_reveal(0.0)
	_cam_blend = 0.0
	_apply_camera_blend(0.0)


func _on_deactivate_finished() -> void:
	if _state != State.DEACTIVATING:
		return
	_shutdown_visuals()
	_ui.modulate = Color(1, 1, 1, 1)
	_state = State.CLOSED
	_state_time = 0.0
	_selected_level_id = ""
	back_pressed.emit()


func _shutdown_visuals() -> void:
	if _viewport != null:
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	set_process(false)
	if _carousel != null:
		for pid in _carousel.planet_ids():
			var p := _carousel.get_planet(pid)
			if p != null:
				p.set_process(false)
				p.set_process_mode(Node.PROCESS_MODE_DISABLED)
	if _projector != null:
		_projector.set_process(false)
		_projector.set_process_mode(Node.PROCESS_MODE_DISABLED)
	if _overlay != null:
		_overlay.set_process(false)
		_overlay.set_process_mode(Node.PROCESS_MODE_DISABLED)
	if _root != null:
		_root.visible = false
	visible = false
	if _ui != null:
		_ui.modulate = Color(1, 1, 1, 1)


# ===========================================================================
# Auswahl, Karte, Rueckseiten-Fokus
# ===========================================================================

func _on_marker_clicked(level_id: String) -> void:
	if _state != State.ZOOMED or _active_id != GalaxyPlanetData.PLANET_ID:
		return
	if not _marker_meta.has(level_id) or level_id == _selected_level_id:
		return
	var entry: Dictionary = _marker_screen_by_id.get(level_id, {})
	if entry.is_empty():
		return
	if float(entry.get("fade", 0.0)) < 0.32 or float(entry.get("reveal", 0.0)) < 0.6:
		return
	_selected_level_id = level_id
	_selected_on_back = false
	_hovered_level_id = ""
	var hoth := _hoth_planet()
	hoth.set_marker_focus(_selected_level_id, "")
	if hoth.controller != null:
		hoth.controller.velocity = Vector2.ZERO
	var meta: Dictionary = _marker_meta.get(level_id, {})
	_zoom_panel.visible = false
	_zoom_panel.modulate.a = 1.0
	_backside_notice.visible = false
	_card.set_occluded(false)
	_card.position = _card_home_position()
	_card.show_mission(meta, true)
	_overlay.set_connector(true, get_marker_screen_pos(level_id), _planet_center_screen(), _planet_screen_radius(), _card_anchor_screen())
	_overlay.set_reveal(0.0)
	AudioManager.play_ui("ui_select")
	_update_hover()
	_update_hint()
	mission_selected.emit(_active_id, level_id)


func _clear_mission_selection(instant: bool = false) -> void:
	if _selected_level_id.is_empty():
		return
	_selected_level_id = ""
	_selected_on_back = false
	_hoth_planet().set_marker_focus("", _hovered_level_id)
	_connector_reset()
	_backside_notice.visible = false
	_card.hide_card(instant)
	if _state == State.ZOOMED and _active_id == GalaxyPlanetData.PLANET_ID:
		_zoom_panel.visible = true
		if instant:
			_zoom_panel.modulate.a = 1.0
		else:
			_zoom_panel.modulate.a = 0.0
			_fade_panel(_zoom_panel, true, 0.22)
	_update_hint()


func _on_card_close_requested() -> void:
	if _state != State.ZOOMED:
		return
	AudioManager.play_ui("ui_back")
	_clear_mission_selection()


func _on_card_start_requested(planet_id: String, level_id: String) -> void:
	if _start_guard or _state != State.ZOOMED:
		return
	if _active_id != GalaxyPlanetData.PLANET_ID or planet_id != _active_id or level_id != _selected_level_id:
		return
	var meta: Dictionary = _marker_meta.get(level_id, {})
	if meta.is_empty() or not bool(meta.get("unlocked", false)):
		_card.set_start_busy(false)
		return
	if not CampaignData.has_planet(planet_id) or not HothLevels.has_level(level_id):
		_card.set_start_busy(false)
		return
	_start_guard = true
	_starting_level = level_id
	_state = State.STARTING
	_state_time = 0.0
	if _hoth_planet().controller != null:
		_hoth_planet().controller.velocity = Vector2.ZERO
	_card.set_start_busy(true)
	# Projektor-Spitzenwert als Startimpuls (Game schliesst die Szene synchron).
	_projector.set_beam_energy(1.55)
	AudioManager.play_ui("ui_confirm")
	mission_started.emit(planet_id, level_id)
	map_selected.emit(planet_id, level_id)


func _on_back_pressed() -> void:
	match _state:
		State.ZOOMED:
			if not _selected_level_id.is_empty():
				AudioManager.play_ui("ui_back")
				_clear_mission_selection()
			else:
				_return_to_overview()
		State.OVERVIEW, State.ACTIVATING:
			_begin_deactivate()
		_:
			pass


func _on_planet_entry_pressed(planet_id: String) -> void:
	if _state == State.OVERVIEW:
		if planet_id == _active_id:
			_begin_zoom()
		else:
			_begin_switch(planet_id, false)
	elif _state == State.ZOOMED:
		if planet_id != _active_id:
			_begin_switch(planet_id, true)


func _on_overview_action_pressed() -> void:
	if _state == State.OVERVIEW:
		_begin_zoom()


func _on_prev_pressed() -> void:
	_cycle_planet(-1)


func _on_next_pressed() -> void:
	_cycle_planet(1)


func _cycle_planet(step: int) -> void:
	if _state != State.OVERVIEW and _state != State.ZOOMED:
		return
	var ids := _carousel.planet_ids()
	if ids.is_empty():
		return
	var idx := ids.find(_active_id)
	var target_id := ids[posmod(idx + step, ids.size())]
	# Die Auswahl dreht immer in Richtung der Aktion: +1 -> naechster von rechts,
	# -1 -> vorheriger von links, auch ueber den Rand hinweg.
	if _state == State.OVERVIEW:
		_begin_switch(target_id, false, signi(step))
	else:
		_begin_switch(target_id, true, signi(step))


func _focus_default() -> void:
	if _state != State.OVERVIEW:
		return
	var btn := get_planet_entry(_active_id)
	if btn != null and btn.is_visible_in_tree():
		btn.grab_focus()


## Rahmt alle drei Planetenkontroller auf die aktuelle Kameraansicht.
func _sync_planet_view_axes() -> void:
	if _carousel == null or _camera == null:
		return
	var view_basis := _camera.global_transform.basis.orthonormalized()
	for pid in _carousel.planet_ids():
		var p := _carousel.get_planet(pid)
		if p != null:
			p.set_view_basis(view_basis)


## Zielquaternion (Welt-Zusatzdrehung), das den gewaehlten Marker exakt zur
## Kamera dreht: kuerzester Bogen von der aktuellen Markrichtung zur Kamerarichtung.
func _focus_rotation_target() -> Quaternion:
	var hoth := _hoth_planet()
	if hoth == null or hoth.controller == null or _selected_level_id.is_empty() or _camera == null:
		return hoth.controller.get_world_extra_quaternion() if hoth != null and hoth.controller != null else Quaternion.IDENTITY
	var marker := hoth.get_marker(_selected_level_id)
	if marker == null:
		return hoth.controller.get_world_extra_quaternion()
	var dir_now := (marker.anchor_world() - hoth.global_position).normalized()
	var dir_target := (_camera.global_position - hoth.global_position).normalized()
	var current := hoth.controller.get_world_extra_quaternion()
	var angle := dir_now.angle_to(dir_target)
	if angle < 0.0005:
		return current
	var axis := dir_now.cross(dir_target)
	if axis.length_squared() < 0.000001:
		axis = _camera.global_transform.basis.x
	var arc := Quaternion(axis.normalized(), angle)
	return (arc * current).normalized()


func _on_backside_focus_pressed() -> void:
	focus_selected_marker(false)


## Dreht den Planeten weich (oder sofort) so, dass der gewaehlte Marker vorne liegt.
func focus_selected_marker(instant: bool = false) -> void:
	if _state != State.ZOOMED or _active_id != GalaxyPlanetData.PLANET_ID:
		return
	if _selected_level_id.is_empty() or _selected_on_back == false:
		return
	var hoth := _hoth_planet()
	if hoth == null or hoth.controller == null:
		return
	_kill_rot_tween()
	hoth.set_dragging(false)
	hoth.controller.velocity = Vector2.ZERO
	var start_q := hoth.controller.get_world_extra_quaternion()
	var target_q := _focus_rotation_target()
	if instant or _reduce_motion or start_q.angle_to(target_q) < 0.001:
		hoth.controller.set_world_extra_quaternion(target_q)
		hoth._apply_rotation()
		return
	_rot_tween = create_tween()
	_rot_tween.set_ignore_time_scale(true)
	_rot_tween.tween_method(_rot_tween_step.bind(start_q, target_q), 0.0, 1.0, _dur(0.65)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _rot_tween_step(t: float, from_q: Quaternion, to_q: Quaternion) -> void:
	var hoth := _hoth_planet()
	if hoth == null or hoth.controller == null:
		return
	hoth.controller.set_world_extra_quaternion(from_q.slerp(to_q, t))
	hoth._apply_rotation()
	_sync_overlays_now()


# ===========================================================================
# Eingabe: Rotation, Klick vs. Drag, Picking, Mausrad
# ===========================================================================

func _on_root_gui_input(event: InputEvent) -> void:
	if _state == State.CLOSED or _state == State.DEACTIVATING or _state == State.STARTING:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		_last_pointer_pos = mb.position
		_pointer_inside = true
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_on_wheel(-1)
			_root.accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_on_wheel(1)
			_root.accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if _state == State.SWITCHING:
				_root.accept_event()
				return
			if mb.pressed:
				pointer_down(mb.position)
			else:
				pointer_up(mb.position)
			_root.accept_event()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		_last_pointer_pos = mm.position
		_pointer_inside = true
		if _state != State.SWITCHING:
			pointer_move(mm.position)
		_root.accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open():
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var handled := true
	match key.keycode:
		KEY_ESCAPE:
			_on_back_pressed()
		KEY_LEFT:
			if _selected_level_id.is_empty():
				_cycle_planet(-1)
		KEY_A:
			if _selected_level_id.is_empty():
				_cycle_planet(-1)
		KEY_RIGHT:
			if _selected_level_id.is_empty():
				_cycle_planet(1)
		KEY_D:
			if _selected_level_id.is_empty():
				_cycle_planet(1)
		KEY_1:
			_activate_body_index(0)
		KEY_2:
			_activate_body_index(1)
		KEY_3:
			_activate_body_index(2)
		KEY_EQUAL:
			if _state == State.ZOOMED:
				_adjust_zoom(WHEEL_ZOOM_STEP)
		KEY_KP_ADD:
			if _state == State.ZOOMED:
				_adjust_zoom(WHEEL_ZOOM_STEP)
		KEY_MINUS:
			if _state == State.ZOOMED:
				_adjust_zoom(-WHEEL_ZOOM_STEP)
		KEY_KP_SUBTRACT:
			if _state == State.ZOOMED:
				_adjust_zoom(-WHEEL_ZOOM_STEP)
		_:
			handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _activate_body_index(idx: int) -> void:
	if _carousel == null:
		return
	var ids := _carousel.planet_ids()
	if idx >= 0 and idx < ids.size():
		_on_planet_entry_pressed(ids[idx])


func _on_wheel(direction: int) -> void:
	if _state == State.ZOOMED:
		_adjust_zoom(-float(direction) * WHEEL_ZOOM_STEP)
	elif _state == State.OVERVIEW:
		_cycle_planet(direction)


func _adjust_zoom(delta: float) -> void:
	if _state != State.ZOOMED:
		return
	_zoom_target = clampf(snappedf(_zoom_target + delta, 0.005), ZOOM_MIN, ZOOM_MAX)
	if _reduce_motion:
		_zoom_display = _zoom_target
	AudioManager.play_ui("ui_hover")
	_update_zoom_ui()


func pointer_down(pos: Vector2) -> void:
	_set_hovered("")
	_reset_pointer()
	_last_pointer_pos = pos
	_pointer_inside = true
	if _state != State.OVERVIEW and _state != State.ZOOMED:
		return
	var marker_hit := ""
	if _state == State.ZOOMED and _active_id == GalaxyPlanetData.PLANET_ID:
		marker_hit = _marker_at(pos)
	var body := _planet_at(pos)
	if body.is_empty() and marker_hit.is_empty():
		return
	if body.is_empty():
		body = _active_id
	_left_down = true
	_press_pos = pos
	if body == _active_id:
		# Marker und freie Planetenflaeche teilen sich denselben Kandidaten:
		# ein Klick waehlt, ein Zug ab der Schwelle dreht und verwirft den Klick.
		_drag_candidate = true
		_press_body = body
		_pressed_marker = marker_hit
		_last_drag_pos = pos
		_drag_vel_rad = Vector2.ZERO
	else:
		_flank_candidate = body
	_refresh_cursor()


func pointer_move(pos: Vector2) -> void:
	_last_pointer_pos = pos
	_pointer_inside = true
	if not _left_down:
		return
	if _drag_active:
		_apply_drag_to(pos)
		return
	if _drag_candidate:
		if pos.distance_to(_press_pos) < DRAG_THRESHOLD:
			return
		# Ab hier ist es ein Zug: Klick auf Marker/Flaeche wird verworfen.
		_pressed_marker = ""
		_drag_active = true
		_drag_candidate = false
		_drag_vel_rad = Vector2.ZERO
		_last_motion_usec = Time.get_ticks_usec()
		var offset := pos - _press_pos
		_last_drag_pos = _press_pos + offset.normalized() * DRAG_THRESHOLD
		var planet := _active_planet()
		if planet != null:
			planet.controller.velocity = Vector2.ZERO
			planet.set_dragging(true)
		_set_hovered("")
		_apply_drag_to(pos)
		_refresh_cursor()
		return
	if not _flank_candidate.is_empty():
		if pos.distance_to(_press_pos) >= DRAG_THRESHOLD:
			_flank_candidate = ""


func _apply_drag_to(pos: Vector2) -> void:
	var delta := pos - _last_drag_pos
	_last_drag_pos = pos
	if delta.length_squared() < 0.000001:
		return
	var planet := _active_planet()
	if planet == null or planet.controller == null:
		return
	# Greif-Drehung: Ziehen nach rechts dreht die Vorderseite nach rechts, Ziehen
	# nach unten nach unten. Der Rad-pro-Pixel-Faktor richtet sich nach dem
	# sichtbaren Planetenradius, damit der gegriffene Punkt in Uebersicht und
	# Zoom gleich stark unter dem Zeiger klebt. Oberflaeche, Marker und Weg
	# haengen an derselben Planetenbasis und bewegen sich starr mit; die Halo-
	# Ringe liegen fest um die Scheibe (siehe PlanetProjection._apply_rotation).
	var gain := _drag_radians_per_pixel()
	var yaw_d := delta.x * gain
	var pitch_d := delta.y * gain
	planet.rotate_view(yaw_d, pitch_d)
	_sync_overlays_now()
	var now := Time.get_ticks_usec()
	var dt := clampf(float(now - _last_motion_usec) / 1000000.0, 0.004, 0.05)
	_last_motion_usec = now
	var inst := Vector2(yaw_d, pitch_d) / dt
	_drag_vel_rad = _drag_vel_rad.lerp(inst, 0.5).limit_length(PlanetRotationController.MAX_ANGULAR_SPEED)


## Greif-Drehung: Rad pro Pixel so gewaehlt, dass ein Punkt vorne in der
## Planetenmitte (Perspektive eingerechnet) dem Mauszeiger 1:1 folgt.
func _drag_radians_per_pixel() -> float:
	var focal := 937.0
	if _view_rect != null and _camera != null:
		focal = (_view_rect.size.y * 0.5) / maxf(tan(deg_to_rad(_camera.fov * 0.5)), 0.05)
	var radius := maxf(_planet_screen_radius(), 24.0)
	var inflate := 1.03
	var depth_term := clampf(1.0 - radius / (inflate * maxf(focal, 1.0)), 0.35, 1.0)
	return inflate * depth_term / radius


func pointer_up(pos: Vector2) -> void:
	if not _left_down:
		_reset_pointer()
		return
	_left_down = false
	if _drag_active:
		_drag_active = false
		var planet := _active_planet()
		if planet != null:
			planet.set_dragging(false)
			var now := Time.get_ticks_usec()
			var vel := _drag_vel_rad
			# Stand der Zeiger vor dem Loslassen still, gibt es keinen Nachlauf.
			if float(now - _last_motion_usec) > 110000.0:
				vel = Vector2.ZERO
			planet.release_inertia(vel, _reduce_motion)
		_drag_vel_rad = Vector2.ZERO
		_pressed_marker = ""
		_press_body = ""
		_refresh_cursor()
		return
	if _drag_candidate:
		_drag_candidate = false
		var marker_id := _pressed_marker
		_pressed_marker = ""
		if pos.distance_to(_press_pos) < DRAG_THRESHOLD:
			if not marker_id.is_empty() and _state == State.ZOOMED and _active_id == GalaxyPlanetData.PLANET_ID:
				_on_marker_clicked(marker_id)
			elif _state == State.OVERVIEW and _press_body == _active_id:
				_begin_zoom()
			elif _state == State.ZOOMED and _press_body == _active_id:
				if not _selected_level_id.is_empty():
					_clear_mission_selection()
		_press_body = ""
		_refresh_cursor()
		return
	if not _flank_candidate.is_empty():
		var body := _flank_candidate
		_flank_candidate = ""
		if pos.distance_to(_press_pos) < DRAG_THRESHOLD:
			if _state == State.ZOOMED:
				_begin_switch(body, true)
			elif _state == State.OVERVIEW:
				_begin_switch(body, false)
		_refresh_cursor()


func _reset_pointer() -> void:
	_pointer_inside = false
	_left_down = false
	_drag_candidate = false
	_drag_active = false
	_flank_candidate = ""
	_pressed_marker = ""
	_press_body = ""
	_drag_vel_rad = Vector2.ZERO
	if _carousel != null:
		for pid in _carousel.planet_ids():
			var p := _carousel.get_planet(pid)
			if p != null:
				p.set_dragging(false)
	if _root != null:
		_root.mouse_default_cursor_shape = Control.CURSOR_ARROW


func _marker_at(pos: Vector2) -> String:
	var best := ""
	var best_d := MARKER_PICK_RADIUS
	for entry in _marker_screen:
		if float(entry.get("reveal", 0.0)) < 0.55 or float(entry.get("fade", 0.0)) < 0.32:
			continue
		var p: Vector2 = entry.get("pos", Vector2(-9999, -9999))
		if p.x < -5000.0:
			continue
		var d := p.distance_to(pos)
		if d < best_d:
			best_d = d
			best = str(entry.get("level_id", ""))
	return best


## Bildschirmgeometrie eines Planeten (Mittelpunkt + sichtbarer Radius) in logischen Pixeln.
func _planet_screen_geom(planet: PlanetProjection) -> Dictionary:
	if planet == null or _camera == null or _view_rect == null:
		return {}
	if not planet.visible or _camera.is_position_behind(planet.global_position):
		return {}
	var s := _screen_scale_xy()
	var local := _camera.unproject_position(planet.global_position)
	var center := _view_rect.position + Vector2(local.x * s.x, local.y * s.y)
	var right := _camera.global_transform.basis.x.normalized()
	var edge_world := planet.global_position + right * planet.scale.x * 1.03
	if _camera.is_position_behind(edge_world):
		return {}
	var edge_local := _camera.unproject_position(edge_world)
	var edge := _view_rect.position + Vector2(edge_local.x * s.x, edge_local.y * s.y)
	return {"center": center, "radius": maxf(center.distance_to(edge), 4.0)}


## Koerper unter dem Mauszeiger: aktiver Planet zuerst, dann Nebenplaneten.
func _planet_at(pos: Vector2) -> String:
	if _carousel == null:
		return ""
	var active := _active_planet()
	var geom := _planet_screen_geom(active)
	if not geom.is_empty():
		var c: Vector2 = geom["center"]
		var r := float(geom["radius"])
		if pos.distance_to(c) <= r * 0.99 + 4.0:
			return _active_id
	for pid in _carousel.planet_ids():
		if pid == _active_id:
			continue
		var p := _carousel.get_planet(pid)
		var g := _planet_screen_geom(p)
		if g.is_empty():
			continue
		var fc: Vector2 = g["center"]
		var fr := float(g["radius"])
		if pos.distance_to(fc) <= fr + 10.0:
			return pid
	return ""


func _planet_under_pointer(pos: Vector2) -> bool:
	if _state != State.OVERVIEW and _state != State.ZOOMED:
		return false
	return _planet_at(pos) == _active_id


func _refresh_cursor() -> void:
	if _root == null:
		return
	var shape := Control.CURSOR_ARROW
	if _drag_active:
		shape = Control.CURSOR_DRAG
	elif _left_down and not _pressed_marker.is_empty():
		shape = Control.CURSOR_POINTING_HAND
	elif (_state == State.OVERVIEW or _state == State.ZOOMED) and not _left_down:
		if _pointer_over_free_canvas():
			var pos := _pointer_logical_pos()
			if _state == State.ZOOMED and not _hovered_level_id.is_empty():
				shape = Control.CURSOR_POINTING_HAND
			elif not _planet_at(pos).is_empty():
				shape = Control.CURSOR_POINTING_HAND
	_root.mouse_default_cursor_shape = shape


# ===========================================================================
# Frame-Aktualisierungen, Picking-Daten, Panels
# ===========================================================================

## Haelt das 2D-Overlay (Reticle, Verbindungslinie, Karte) im selben Schritt wie
## die 3D-Drehung aktuell, damit Marker und Overlay nie auseinanderlaufen.
func _sync_overlays_now() -> void:
	if not _ui_built:
		return
	_update_markers_screen()
	_update_selection_view()
	_update_connector_entries()

func _update_zoom_display(delta: float) -> void:
	if _carousel == null:
		return
	if _reduce_motion:
		_zoom_display = _zoom_target
	else:
		var k := 1.0 - exp(-11.0 * maxf(delta, 0.0001))
		_zoom_display = lerpf(_zoom_display, _zoom_target, k)
		if absf(_zoom_display - _zoom_target) < 0.0008:
			_zoom_display = _zoom_target
	_carousel.set_zoom_display(_zoom_display)
	if _state == State.ZOOMED and _projector != null:
		var norm := clampf((_zoom_display - 1.0) / maxf(ZOOM_MAX - 1.0, 0.001), 0.0, 1.0)
		_projector.set_zoom_boost(1.0 + 0.20 * norm)
	_update_zoom_ui()


func _update_zoom_ui() -> void:
	if _zoom_indicator_label != null:
		_zoom_indicator_label.text = "ZOOM %.2f×" % _zoom_display


func _screen_scale() -> Vector2:
	if _view_rect == null or _viewport == null:
		return Vector2.ONE
	var vp := Vector2(_viewport.size)
	if vp.x < 1.0 or vp.y < 1.0:
		return Vector2.ONE
	return Vector2(_view_rect.size.x / vp.x, _view_rect.size.y / vp.y)


func _screen_scale_xy() -> Vector2:
	return _screen_scale()


func _update_markers_screen() -> void:
	if _carousel == null or _camera == null or _root == null:
		return
	var hoth := _hoth_planet()
	if hoth == null:
		return
	var views := hoth.update_marker_views(_camera)
	_markers_cache = views
	var entries: Array[Dictionary] = []
	_marker_screen_by_id.clear()
	var show_markers := _active_id == GalaxyPlanetData.PLANET_ID and (_state == State.ZOOMED or _state == State.STARTING)
	if not show_markers:
		_marker_screen = entries
		return
	var scale := _screen_scale_xy()
	var geom := _planet_screen_geom(hoth)
	var disc_center: Vector2 = geom.get("center", Vector2.ZERO)
	var disc_radius := float(geom.get("radius", 0.0))
	_disc_center = disc_center
	_disc_radius = disc_radius
	for i in hoth.marker_order.size():
		var lid: String = hoth.marker_order[i]
		var v: Dictionary = views.get(lid, {})
		var fade := float(v.get("fade", 0.0))
		var reveal := float(v.get("reveal", 0.0))
		var pos := Vector2(-9999, -9999)
		var anchor: Vector3 = v.get("anchor", Vector3.ZERO)
		if not _camera.is_position_behind(anchor):
			var vp := _camera.unproject_position(anchor)
			pos = _view_rect.position + Vector2(vp.x * scale.x, vp.y * scale.y)
			if disc_radius > 1.0:
				# Randblende: Marker blenden weich aus, bevor sie den leuchtenden
				# Atmosphaerensaum der Hologramm-Blase erreichen. So bleiben sie immer
				# sichtbar AUF der Oberflaeche des inneren Planeten und wandern beim
				# Drehen nie auf die Blase oder den Halo drumherum.
				var edge_margin := disc_radius - pos.distance_to(disc_center)
				fade = minf(fade, smoothstep(0.0, disc_radius * 0.20, edge_margin))
		# Dieselbe Blende steuert das 3D-Modell im Viewport (Einblenden, Groesse).
		var marker := hoth.get_marker(lid)
		if marker != null:
			marker.apply_view(fade, reveal)
		var meta: Dictionary = _marker_meta.get(lid, {})
		var entry := {
			"level_id": lid,
			"pos": pos,
			"fade": fade,
			"reveal": reveal,
			"facing": float(v.get("facing", 0.0)),
			"status": str(meta.get("status", GalaxyPlanetData.STATUS_AVAILABLE)),
			"selected": lid == _selected_level_id,
			"hovered": lid == _hovered_level_id and lid != _selected_level_id,
			"level_number": int(meta.get("level_number", i + 1)),
			"name": str(meta.get("name", "")),
			"coords": _coords_text(meta),
		}
		entries.append(entry)
		_marker_screen_by_id[lid] = entry
	_marker_screen = entries


func _coords_text(meta: Dictionary) -> String:
	if meta.is_empty():
		return ""
	var lon := float(meta.get("lon", 0.0))
	var lat := float(meta.get("lat", 0.0))
	return "%s %02d° / %s %02d°" % [
		"W" if lon < 0.0 else "O", int(round(absf(lon))),
		"S" if lat < 0.0 else "N", int(round(absf(lat))),
	]


func _pointer_logical_pos() -> Vector2:
	if _root == null:
		return Vector2(-9999, -9999)
	var actual := _root.get_local_mouse_position()
	# Ueber UI-Platten hat der echte Zeiger Vorrang (dort wird nicht rotiert/gepickt).
	if _pointer_over_ui(actual):
		return actual
	if _pointer_inside:
		return _last_pointer_pos
	return actual


func _pointer_over_ui(pos: Vector2) -> bool:
	if _root == null:
		return false
	var global := _root.get_global_transform() * pos
	for panel in [_top_bar, _selector_panel, _overview_panel, _zoom_panel, _placeholder_panel, _backside_notice]:
		var c := panel as Control
		if c != null and c.visible and c.modulate.a > 0.05 and c.get_global_rect().has_point(global):
			return true
	if _card != null and _card.visible and _card.get_global_rect().has_point(global):
		return true
	return false


func _pointer_over_free_canvas() -> bool:
	if _root == null or not _root.visible:
		return false
	var pos := _pointer_logical_pos()
	if _pointer_over_ui(pos):
		return false
	if _view_rect == null:
		return true
	return _view_rect.get_global_rect().has_point(_root.get_global_transform() * pos)


func _update_hover() -> void:
	if _state != State.ZOOMED or _active_id != GalaxyPlanetData.PLANET_ID or _left_down or _drag_active:
		_set_hovered("")
		_refresh_cursor()
		return
	var hit := ""
	var mouse := _pointer_logical_pos()
	if _pointer_over_free_canvas():
		hit = _marker_at(mouse)
		if hit == _selected_level_id:
			hit = ""
	_set_hovered(hit)
	_refresh_cursor()


func _set_hovered(level_id: String) -> void:
	if level_id == _hovered_level_id:
		return
	_hovered_level_id = level_id
	var hoth := _hoth_planet()
	if hoth != null:
		if _active_id == GalaxyPlanetData.PLANET_ID and _state == State.ZOOMED:
			hoth.set_marker_focus(_selected_level_id, _hovered_level_id)
		else:
			hoth.set_marker_focus("", "")


func _update_selection_view() -> void:
	var active_hoth := _active_id == GalaxyPlanetData.PLANET_ID
	if _state != State.ZOOMED or not active_hoth or _selected_level_id.is_empty():
		_selected_on_back = false
		if _overlay != null:
			_overlay.set_connector(false, Vector2.ZERO, Vector2.ZERO, 0.0, Vector2.ZERO)
		if _card != null and _card.is_showing():
			_card.set_occluded(false)
		if _backside_notice != null:
			_backside_notice.visible = false
		return
	var entry: Dictionary = _marker_screen_by_id.get(_selected_level_id, {})
	var fade := float(entry.get("fade", 0.0))
	var reveal := float(entry.get("reveal", 0.0))
	var on_back := entry.is_empty() or fade < 0.30 or reveal < 0.85
	_selected_on_back = on_back
	if on_back:
		_overlay.set_connector(false, Vector2.ZERO, Vector2.ZERO, 0.0, Vector2.ZERO)
		_card.set_occluded(true)
		_backside_notice.visible = true
		_backside_notice.move_to_front()
		_zoom_panel.visible = false
		_placeholder_panel.visible = false
		var meta: Dictionary = _marker_meta.get(_selected_level_id, {})
		if _backside_mission_label != null and not meta.is_empty():
			_backside_mission_label.text = "MISSION %02d // %s" % [int(meta.get("level_number", 1)), str(meta.get("name", "")).to_upper()]
	else:
		_card.set_occluded(false)
		_backside_notice.visible = false
		var pos: Vector2 = entry.get("pos", Vector2.ZERO)
		_overlay.set_connector(true, pos, _planet_center_screen(), _planet_screen_radius(), _card_anchor_screen())


func _update_connector_entries() -> void:
	if _overlay == null:
		return
	var hovered: Dictionary = {}
	if not _hovered_level_id.is_empty() and _state == State.ZOOMED and _active_id == GalaxyPlanetData.PLANET_ID:
		var meta: Dictionary = _marker_meta.get(_hovered_level_id, {})
		if not meta.is_empty():
			var e: Dictionary = _marker_screen_by_id.get(_hovered_level_id, {})
			var pos: Vector2 = e.get("pos", Vector2.ZERO)
			var status := str(meta.get("status", GalaxyPlanetData.STATUS_AVAILABLE))
			var locked := status == GalaxyPlanetData.STATUS_LOCKED
			var line1 := ""
			var line2 := ""
			if locked:
				line1 = "GESPERRT · Nicht startbar"
				line2 = "Schließe zuerst Mission %02d ab." % maxi(1, int(meta.get("level_number", 2)) - 1)
			else:
				line1 = "SCHWIERIGKEIT: %s" % str(meta.get("difficulty", "")).to_upper()
				line2 = "%d Wege · %d Wellen · %s" % [int(meta.get("route_count", 1)), int(meta.get("wave_count", 0)), str(meta.get("status_text", ""))]
			hovered = {
				"pos": pos,
				"status": status,
				"locked": locked,
				"eyebrow": "HOTH // MISSION %02d · %s" % [int(meta.get("level_number", 1)), str(meta.get("status_text", ""))],
				"title": str(meta.get("name", "")).to_upper(),
				"line1": line1,
				"line2": line2,
			}
	var right_limit := _root.size.x - 16.0
	if _card != null and _card.is_showing() and not _card.is_occluded():
		right_limit = _card.position.x - 10.0
	elif _zoom_panel != null and _zoom_panel.visible:
		right_limit = _zoom_panel.position.x - 10.0
	elif _placeholder_panel != null and _placeholder_panel.visible:
		right_limit = _placeholder_panel.position.x - 10.0
	elif _overview_panel != null and _overview_panel.visible:
		right_limit = _overview_panel.position.x - 10.0
	_overlay.set_marker_entries(_marker_screen, hovered, right_limit, _disc_center, _disc_radius)


## Dezente Richtungshinweise unter den Nebenplaneten: zeigen, welcher Koerper
## links/rechts liegt und beim Drehen der Auswahl als naechster ins Zentrum rueckt.
func _update_carousel_hints(delta: float) -> void:
	if _carousel_hints == null or _carousel == null:
		return
	var show := (_state == State.OVERVIEW or _state == State.ZOOMED) and not _left_down and not _drag_active and not _carousel.is_transitioning()
	if show:
		_hint_alpha = 1.0
	else:
		_hint_alpha = move_toward(_hint_alpha, 0.0, maxf(delta, 0.001) * 8.0)
	_carousel_hints.alpha = _hint_alpha
	_carousel_hints.entries.clear()
	if _hint_alpha > 0.01:
		var rect := _layout_rect()
		var s := rect.size.x / DESIGN_SIZE.x
		var o := rect.position
		var max_x := o.x + (DESIGN_SIZE.x - 20.0 - 274.0 - 16.0) * s
		if _card != null and _card.is_showing() and not _card.is_occluded():
			max_x = minf(max_x, _card.position.x - 16.0 * s)
		_carousel_hints.min_center_x = o.x + (20.0 + 228.0 + 16.0) * s
		_carousel_hints.max_center_x = max_x
		_carousel_hints.pixel_scale = s
		for pid in _carousel.planet_ids():
			if pid == _active_id:
				continue
			var p := _carousel.get_planet(pid)
			var geom := _planet_screen_geom(p)
			if geom.is_empty():
				continue
			var center: Vector2 = geom["center"]
			var radius := float(geom["radius"])
			var prof: Dictionary = GalaxyPlanetData.planet_profile(pid)
			var short_name := str(prof.get("short_name", pid)).to_upper()
			var left_side := _carousel.slot_of(pid) < 0
			var text := ("‹  %s" % short_name) if left_side else ("%s  ›" % short_name)
			_carousel_hints.entries.append({
				"anchor": Vector2(center.x, center.y + radius + 24.0 * s),
				"text": text,
				"accent": _accent_for(pid),
			})
	_carousel_hints.queue_redraw()


func _planet_center_screen() -> Vector2:
	var geom := _planet_screen_geom(_active_planet())
	if geom.is_empty():
		return Vector2(568, 320)
	return geom["center"] as Vector2


func _planet_screen_radius() -> float:
	var geom := _planet_screen_geom(_active_planet())
	if geom.is_empty():
		return 160.0
	return float(geom["radius"])


func _card_anchor_screen() -> Vector2:
	var base := _card_home_position()
	return Vector2(base.x, base.y + CARD_ANCHOR_Y)


func _update_beam_span() -> void:
	if _projector == null or _carousel == null:
		return
	var planet := _active_planet()
	if planet == null:
		return
	# Der Strahl endet am unteren Rand der Planetenscheibe, nie auf der Vorderseite:
	# so bleiben Oberflaeche, Marker und Details frei von Ueberstrahlung.
	var radius_world := planet.scale.x
	var bottom_y := planet.global_position.y - radius_world * 0.96
	var span := bottom_y - (_projector.global_position.y + 0.22)
	_projector.set_beam_span(clampf(span, 0.5, 4.9))


## Schmale Projektions-Verbindungen vom Chip zu den beiden Nebenplaneten.
func _update_tethers() -> void:
	if _projector == null or _carousel == null:
		return
	var emitter := _projector.global_position + Vector3(0.0, 0.32, 0.0)
	var flank_ids: Array[String] = []
	for pid in _carousel.planet_ids():
		if pid != _active_id:
			flank_ids.append(pid)
	for i in _tether_nodes.size():
		var node := _tether_nodes[i]
		if node == null:
			continue
		if i >= flank_ids.size():
			node.visible = false
			continue
		var planet := _carousel.get_planet(flank_ids[i])
		if planet == null or not planet.visible:
			node.visible = false
			continue
		# Auch die Nebenplanet-Strahlen enden am unteren Rand der jeweiligen Kugel.
		var target := planet.global_position - Vector3(0.0, planet.scale.x * 0.86, 0.0)
		var dir := target - emitter
		var length := dir.length()
		if length < 0.05:
			node.visible = false
			continue
		var ndir := dir / length
		node.visible = true
		node.transform = Transform3D(Basis(Quaternion(Vector3.UP, ndir)).scaled(Vector3(1.0, length / HologramProjector.BEAM_HEIGHT, 1.0)), emitter + dir * 0.5)
		var mat := _tether_mats[i]
		var look: Dictionary = planet.profile.get("look", {}) as Dictionary
		var col: Color = look.get("ring", Color(0.42, 0.80, 1.0))
		mat.set_shader_parameter("color", col)
		mat.set_shader_parameter("energy", clampf(planet._reveal * (0.20 + 0.08 * planet._energy), 0.0, 0.42))


func _update_camera_and_tethers_now() -> void:
	_apply_camera_blend(_cam_blend)
	_update_beam_span()
	_update_tethers()


func _apply_camera_blend(t: float) -> void:
	_cam_blend = clampf(t, 0.0, 1.0)
	if _camera == null:
		return
	var pos := CAM_OVERVIEW_POS.lerp(CAM_ZOOM_POS, _cam_blend)
	var target := CAM_OVERVIEW_TARGET.lerp(CAM_ZOOM_TARGET, _cam_blend)
	_camera.position = pos
	_camera.look_at(target, Vector3.UP)


# --- Fortschritt / Panels --------------------------------------------------

func _effective_progress() -> CampaignProgress:
	if _progress != null:
		return _progress
	if _fallback_progress == null:
		_fallback_progress = CampaignProgress.new()
	return _fallback_progress


func _refresh_markers() -> void:
	if _carousel == null:
		return
	var tracker := _effective_progress()
	_marker_meta.clear()
	for def in GalaxyPlanetData.markers_for(GalaxyPlanetData.PLANET_ID):
		var lid := str(def.get("level_id", ""))
		_marker_meta[lid] = GalaxyPlanetData.mission_details(GalaxyPlanetData.PLANET_ID, lid, tracker)
	var hoth := _hoth_planet()
	if hoth != null:
		hoth.refresh_markers(tracker)
		hoth.set_marker_focus(_selected_level_id, _hovered_level_id)
	_update_progress_ui()
	if not _selected_level_id.is_empty() and _marker_meta.has(_selected_level_id) and _card != null and _card.is_showing():
		_card.refresh_mission(_marker_meta[_selected_level_id])
	_update_markers_screen()


func _update_progress_ui() -> void:
	var tracker := _effective_progress()
	var total := CampaignData.level_ids_for(GalaxyPlanetData.PLANET_ID).size()
	var completed := 0
	for lid in CampaignData.level_ids_for(GalaxyPlanetData.PLANET_ID):
		if tracker.is_completed(GalaxyPlanetData.PLANET_ID, lid):
			completed += 1
	if _planet_progress_value != null:
		_planet_progress_value.text = "%d / %d ABGESCHLOSSEN" % [completed, total]
	if _planet_progress_bar != null:
		_planet_progress_bar.max_value = maxf(1.0, float(total))
		_planet_progress_bar.value = float(completed)
	if _hoth_row_sub != null:
		_hoth_row_sub.text = "%d/%d Missionen" % [completed, total]
	if _zoom_progress_label != null:
		_zoom_progress_label.text = "%d / %d Missionen abgeschlossen" % [completed, total]
	if _zoom_meter != null:
		_zoom_meter.max_value = maxf(1.0, float(total))
		_zoom_meter.value = float(completed)
	_update_selector()
	_update_overview_panel()


func _accent_for(planet_id: String) -> Color:
	var profile := GalaxyPlanetData.planet_profile(planet_id)
	var look: Dictionary = profile.get("look", {}) as Dictionary
	if look.has("ring"):
		return look["ring"] as Color
	return GalaxyUiKit.CYAN


func _update_active_ui() -> void:
	_update_top_labels()
	_update_overview_panel()
	_update_placeholder_panel()
	_update_selector()
	_update_zoom_ui()


func _update_top_labels() -> void:
	if _title_label != null:
		_title_label.text = str(_profile.get("short_name", _profile.get("name", ""))).to_upper()
	if _subtitle_label != null:
		_subtitle_label.text = str(_profile.get("subtitle", "")).to_upper()
	if _counter_label != null:
		_counter_label.text = "%02d / %02d" % [_active_index() + 1, _carousel.planet_ids().size()]


func _update_overview_panel() -> void:
	if _overview_panel == null:
		return
	var playable := bool(_profile.get("playable", false))
	var accent := _accent_for(_active_id)
	_overview_panel.add_theme_stylebox_override("panel", GalaxyUiKit.panel_box(accent, 16.0, true))
	if _overview_index_label != null:
		_overview_index_label.text = "%02d / %02d" % [_active_index() + 1, _carousel.planet_ids().size()]
	if _overview_name_label != null:
		_overview_name_label.text = str(_profile.get("name", "")).to_upper()
	if _overview_subtitle_label != null:
		_overview_subtitle_label.text = str(_profile.get("subtitle", "")).to_upper()
	if _overview_desc_label != null:
		_overview_desc_label.text = str(_profile.get("description", ""))
	var status_col := GalaxyUiKit.GREEN if playable else GalaxyUiKit.WARM
	if _overview_status_chip != null:
		var chip := GalaxyUiKit.inset_box(status_col, true)
		chip.content_margin_left = 7.0
		chip.content_margin_right = 7.0
		chip.content_margin_top = 2.0
		chip.content_margin_bottom = 2.0
		_overview_status_chip.add_theme_stylebox_override("panel", chip)
	if _overview_status_label != null:
		_overview_status_label.text = "SPIELBAR" if playable else "PLATZHALTER"
		_overview_status_label.add_theme_color_override("font_color", status_col)
	if _overview_progress_block != null:
		_overview_progress_block.visible = playable
	if _overview_placeholder_block != null:
		_overview_placeholder_block.visible = not playable
	if _hoth_row_sub != null:
		# Der Fortschritts-Zusatz gehoert nur an den spielbaren Planeten.
		_hoth_row_sub.visible = playable
	var facts: Array[String] = []
	if _active_id == GalaxyPlanetData.PLANET_ID:
		facts = ["Eiswelt · Schnee & Gletscher", "Äußerer Rand · Äußere Zone", "6 Missionspunkte · 6 Einsätze"]
	elif _active_id == GalaxyPlanetData.PLACEHOLDER_02:
		facts = ["Wüstenwelt · Sand & Canyon", "Unkartierter Sektor", "Keine Missionen"]
	else:
		facts = ["Ozeanwelt · Landmassen", "Unkartierter Sektor", "Keine Missionen"]
	for i in _overview_fact_values.size():
		if i < facts.size():
			_overview_fact_values[i].text = facts[i]
	if _overview_action_button != null:
		if _active_id == GalaxyPlanetData.PLANET_ID:
			_overview_action_button.text = "HOTH ÖFFNEN"
		else:
			_overview_action_button.text = "PROJEKTION ANSEHEN"
		GalaxyUiKit.style_button(_overview_action_button, "primary" if playable else "warm", 11, accent, true, 700)


func _update_placeholder_panel() -> void:
	if _placeholder_panel == null:
		return
	var placeholder := bool(_profile.get("placeholder", false))
	var accent := GalaxyUiKit.WARM
	if _active_id == GalaxyPlanetData.PLACEHOLDER_03:
		accent = Color(0.34, 0.90, 0.78)
	_placeholder_panel.add_theme_stylebox_override("panel", GalaxyUiKit.panel_box(accent, 16.0, true))
	if _placeholder_radar != null:
		_placeholder_radar.accent = accent
		_placeholder_radar.queue_redraw()
	if _placeholder_system_label != null:
		_placeholder_system_label.text = str(_profile.get("name", "")).to_upper()
	if _placeholder_headline_label != null:
		_placeholder_headline_label.text = str(_profile.get("placeholder_headline", "PLANET NOCH NICHT VERFÜGBAR"))
		_placeholder_headline_label.add_theme_color_override("font_color", accent)
	if _placeholder_text_label != null:
		_placeholder_text_label.text = str(_profile.get("placeholder_text", ""))
	if _placeholder_fact_values.size() >= 4:
		_placeholder_fact_values[0].text = "Visuelle Vorschau"
		_placeholder_fact_values[1].text = "Keine"
		_placeholder_fact_values[2].text = "Nicht verfügbar"
		_placeholder_fact_values[3].text = "Frei drehbar"
	if not placeholder and _placeholder_system_label != null:
		_placeholder_system_label.text = "PLATZHALTER"


func _update_selector() -> void:
	if _planet_entries.is_empty():
		return
	var tracker := _effective_progress()
	var hoth_total := CampaignData.level_ids_for(GalaxyPlanetData.PLANET_ID).size()
	var hoth_done := 0
	for lid in CampaignData.level_ids_for(GalaxyPlanetData.PLANET_ID):
		if tracker.is_completed(GalaxyPlanetData.PLANET_ID, lid):
			hoth_done += 1
	if _selector_count_label != null:
		_selector_count_label.text = "%d KÖRPER" % _planet_entries.size()
	for raw_pid in _planet_entries.keys():
		var pid := str(raw_pid)
		var entry: Dictionary = _planet_entries[pid]
		var active := pid == _active_id
		var accent := _accent_for(pid)
		var button := entry.get("button") as Button
		if button != null:
			var kind := "selected" if active else "ghost"
			button.add_theme_stylebox_override("normal", GalaxyUiKit.button_box(kind, "normal", accent))
			button.add_theme_stylebox_override("hover", GalaxyUiKit.button_box("selected" if active else "ghost", "hover", accent))
			button.add_theme_stylebox_override("pressed", GalaxyUiKit.button_box(kind, "pressed", accent))
			button.add_theme_stylebox_override("disabled", GalaxyUiKit.button_box("ghost", "disabled", accent))
			var focus := GalaxyUiKit.button_box(kind, "hover", accent)
			focus.bg_color = Color(0, 0, 0, 0)
			focus.expand_margin_left = 2.0
			focus.expand_margin_right = 2.0
			focus.expand_margin_top = 2.0
			focus.expand_margin_bottom = 2.0
			button.add_theme_stylebox_override("focus", focus)
			button.tooltip_text = "%s auswählen" % str((GalaxyPlanetData.body_def(pid)).get("name", pid))
		var name_label := entry.get("name_label") as Label
		if name_label != null:
			name_label.add_theme_color_override("font_color", GalaxyUiKit.WHITE if active else GalaxyUiKit.SOFT)
		var index_label := entry.get("index_label") as Label
		if index_label != null:
			index_label.add_theme_color_override("font_color", Color(accent.r, accent.g, accent.b, 1.0 if active else 0.55))
		var bar := entry.get("bar") as ColorRect
		if bar != null:
			bar.color = Color(accent.r, accent.g, accent.b, 0.95 if active else 0.0)
		var sub_label := entry.get("sub_label") as Label
		if sub_label != null:
			if pid == GalaxyPlanetData.PLANET_ID:
				sub_label.text = "SPIELBAR · %d/%d" % [hoth_done, hoth_total]
				add_theme_color_override_safe(sub_label, GalaxyUiKit.GREEN if active else Color(0.52, 0.82, 0.70, 0.85))
			else:
				sub_label.text = "PLATZHALTER"
				add_theme_color_override_safe(sub_label, Color(accent.r, accent.g, accent.b, 0.95) if active else GalaxyUiKit.MUTED)
		var swatch := entry.get("swatch") as TextureRect
		if swatch != null:
			swatch.modulate = Color(1, 1, 1, 1.0 if active else 0.62)
		if button != null:
			button.modulate = Color(1, 1, 1, 1.0 if active else 0.90)


func add_theme_color_override_safe(label: Label, color: Color) -> void:
	label.add_theme_color_override("font_color", color)


func _set_panel_visible(panel: Control, show: bool, instant: bool = false) -> void:
	if panel == null:
		return
	if instant:
		if panel.has_meta("fade_tween"):
			var prev: Variant = panel.get_meta("fade_tween")
			if prev != null and prev is Tween and (prev as Tween).is_valid():
				(prev as Tween).kill()
		panel.visible = show
		panel.modulate.a = 1.0 if show else 0.0
		return
	if show and panel.visible and panel.modulate.a > 0.95:
		return
	if not show and not panel.visible:
		return
	_fade_panel(panel, show, 0.22)


func _update_panels_for_state(instant: bool = false) -> void:
	var overview_state := _state == State.OVERVIEW or _state == State.ACTIVATING
	var zoomed_state := _state == State.ZOOMED or _state == State.STARTING
	var active_hoth := _active_id == GalaxyPlanetData.PLANET_ID
	if _system_view_button != null:
		_system_view_button.visible = zoomed_state
	if _zoom_indicator_label != null:
		_zoom_indicator_label.visible = zoomed_state
	if overview_state:
		_set_panel_visible(_overview_panel, true, instant)
		_set_panel_visible(_zoom_panel, false, instant)
		_set_panel_visible(_placeholder_panel, false, instant)
		if _backside_notice != null:
			_backside_notice.visible = false
		if _card != null and _state != State.ACTIVATING:
			_card.hide_card(true)
	elif zoomed_state:
		_set_panel_visible(_overview_panel, false, instant)
		if active_hoth:
			_set_panel_visible(_placeholder_panel, false, instant)
			var has_card := not _selected_level_id.is_empty() and _card.is_showing()
			if has_card:
				_set_panel_visible(_zoom_panel, false, instant)
				if _backside_notice != null:
					_backside_notice.visible = _selected_on_back
			else:
				_set_panel_visible(_zoom_panel, true, instant)
				if _backside_notice != null:
					_backside_notice.visible = false
		else:
			_set_panel_visible(_zoom_panel, false, instant)
			_set_panel_visible(_placeholder_panel, true, instant)
			if _backside_notice != null:
				_backside_notice.visible = false
			if _card != null:
				_card.hide_card(true)
	else:
		_set_panel_visible(_overview_panel, false, instant)
		_set_panel_visible(_zoom_panel, false, instant)
		_set_panel_visible(_placeholder_panel, false, instant)
		if _backside_notice != null:
			_backside_notice.visible = false
	_update_selector()
	_update_hint()


func _update_hint() -> void:
	if _hint_label == null:
		return
	match _state:
		State.ACTIVATING:
			_hint_label.text = "PROJEKTOR WIRD AKTIVIERT …"
		State.OVERVIEW:
			_hint_label.text = "KLICK: PLANET WÄHLEN\nRAD / ← →: AUSWAHL DREHEN\nESC: ZURÜCK ZUM MENÜ"
		State.ZOOMING:
			_hint_label.text = "PROJEKTION WIRD FOKUSSIERT …"
		State.SWITCHING:
			_hint_label.text = "AUSWAHL DREHT WEITER …"
		State.RETURNING:
			_hint_label.text = "RÜCKKEHR ZUR SYSTEMANSICHT …"
		State.DEACTIVATING:
			_hint_label.text = "PROJEKTOR WIRD DEAKTIVIERT …"
		State.STARTING:
			_hint_label.text = "MISSION STARTET …"
		State.ZOOMED:
			if _active_id == GalaxyPlanetData.PLANET_ID:
				_hint_label.text = "ZIEHEN: PLANET DREHEN\nRAD: ZOOM  ·  MARKER: MISSION\n← →: PLANET  ·  ESC: ZURÜCK"
			else:
				_hint_label.text = "ZIEHEN: PLANET DREHEN\nRAD: ZOOM  ·  ← →: PLANET\nESC: ZURÜCK"
		_:
			_hint_label.text = ""
	_place_hint_bar()


## Verankert die Steuerungskarte unten links; die Hoehe folgt der Zeilenzahl.
func _place_hint_bar() -> void:
	if _hint_bar == null or _root == null:
		return
	var rect := _layout_rect()
	var o := rect.position
	var s := rect.size.x / DESIGN_SIZE.x
	_hint_bar.reset_size()
	_hint_bar.size = Vector2(228.0 * s, _hint_bar.get_combined_minimum_size().y)
	_hint_bar.position = Vector2(o.x + 20.0 * s, o.y + (DESIGN_SIZE.y - 14.0) * s - _hint_bar.size.y)


func _connector_reset() -> void:
	if _overlay != null:
		_overlay.reset_connector()
		_overlay.set_marker_entries([], {}, 0.0)
	if _backside_notice != null:
		_backside_notice.visible = false
	_selected_on_back = false


# ===========================================================================
# Aufbau: 3D-Welt
# ===========================================================================

func _build_world() -> void:
	_viewport = SubViewport.new()
	_viewport.name = "GalaxyViewport"
	_viewport.size = VIEWPORT_SIZE
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_viewport.handle_input_locally = false
	_viewport.gui_disable_input = true
	add_child(_viewport)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.008, 0.016, 0.032, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.36, 0.50, 0.80)
	env.ambient_light_energy = 0.40
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.98
	env.glow_enabled = true
	env.glow_intensity = 0.44
	env.glow_strength = 0.90
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.05
	_world_env = WorldEnvironment.new()
	_world_env.name = "WorldEnvironment"
	_world_env.environment = env
	_viewport.add_child(_world_env)

	_camera = Camera3D.new()
	_camera.name = "GalaxyCamera"
	_camera.fov = 42.0
	_camera.near = 0.1
	_camera.far = 60.0
	_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	_camera.current = true
	_viewport.add_child(_camera)
	_apply_camera_blend(0.0)

	_sun = DirectionalLight3D.new()
	_sun.name = "KeyLight"
	_sun.rotation_degrees = Vector3(-46.0, -34.0, 0.0)
	_sun.light_color = Color(0.86, 0.94, 1.0)
	_sun.light_energy = 0.98
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 22.0
	_viewport.add_child(_sun)
	_fill = DirectionalLight3D.new()
	_fill.name = "FillLight"
	_fill.rotation_degrees = Vector3(-16.0, 144.0, 0.0)
	_fill.light_color = Color(0.36, 0.56, 0.96)
	_fill.light_energy = 0.34
	_viewport.add_child(_fill)

	_carousel = PlanetCarousel.new()
	_carousel.name = "PlanetCarousel"
	_viewport.add_child(_carousel)
	_carousel.setup(_effective_progress())
	# Planeten aktualisieren ihre Rotation vor GalaxySelection, damit Markerscreen-Positionen
	# und Verbindungslinie im selben Frame exakt zur gerenderten Oberflaeche passen.
	for pid in _carousel.planet_ids():
		var planet_node := _carousel.get_planet(pid)
		if planet_node != null:
			planet_node.process_priority = -10

	_projector = PROJECTOR_SCENE.instantiate() as HologramProjector
	_projector.name = "HologramProjector"
	_viewport.add_child(_projector)
	_projector.position = PROJECTOR_OVERVIEW_POS
	_projector.process_priority = -5
	_projector.set_reduce_motion(_reduce_motion)

	# Zwei schwache Projektions-Verbindungen vom Chip zu den Nebenplaneten.
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.name = "ProjectionTether%d" % i
		mi.mesh = HothGeometry.build_cyl_mesh(0.17, 0.035, HologramProjector.BEAM_HEIGHT, 10, false, false)
		var mat := ShaderMaterial.new()
		mat.shader = BEAM_SHADER
		mat.set_shader_parameter("color", Color(0.42, 0.80, 1.0))
		mat.set_shader_parameter("energy", 0.0)
		mat.set_shader_parameter("boost", 1.0)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		_viewport.add_child(mi)
		_tether_nodes.append(mi)
		_tether_mats.append(mat)


# ===========================================================================
# Aufbau: 2D-Interface
# ===========================================================================

func _build_ui() -> void:
	_root = Control.new()
	_root.name = "GalaxyRoot"
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.focus_mode = Control.FOCUS_NONE
	add_child(_root)
	_root.position = Vector2.ZERO
	_root.size = get_viewport().get_visible_rect().size
	_root.gui_input.connect(_on_root_gui_input)
	if not get_viewport().size_changed.is_connected(_relayout):
		get_viewport().size_changed.connect(_relayout)

	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop_mat = ShaderMaterial.new()
	_backdrop_mat.shader = BACKDROP_SHADER
	_backdrop_mat.set_shader_parameter("energy", 1.0)
	_backdrop_mat.set_shader_parameter("warm_shift", 0.0)
	_backdrop.material = _backdrop_mat
	_root.add_child(_backdrop)

	_view_rect = TextureRect.new()
	_view_rect.name = "ProjectionView"
	_view_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_view_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_view_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view_rect.texture = _viewport.get_texture()
	_root.add_child(_view_rect)

	_overlay = GalaxyConnector.new()
	_overlay.name = "GalaxyConnector"
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_overlay)

	_ui = Control.new()
	_ui.name = "InterfaceLayer"
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_ui)
	_ui.position = Vector2.ZERO
	_ui.size = _root.size

	_carousel_hints = CarouselHintLayer.new()
	_carousel_hints.name = "CarouselHints"
	_ui.add_child(_carousel_hints)

	_build_top_bar()
	_build_selector_panel()
	_build_overview_panel()
	_build_zoom_panel()
	_build_placeholder_panel()
	_build_backside_notice()
	_build_hint_bar()

	_card = CARD_SCENE.instantiate() as MissionDetailCard
	_card.name = "MissionDetailCard"
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_ui.add_child(_card)
	_card.visible = false
	_card.size = MissionDetailCard.CARD_SIZE
	_card.start_requested.connect(_on_card_start_requested)
	_card.close_requested.connect(_on_card_close_requested)

	_relayout()


func _build_top_bar() -> void:
	_top_bar = PanelContainer.new()
	_top_bar.name = "TopBar"
	_top_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	var box := GalaxyUiKit.panel_box(GalaxyUiKit.CYAN, 14.0, false)
	box.content_margin_top = 8.0
	box.content_margin_bottom = 8.0
	box.content_margin_left = 12.0
	box.content_margin_right = 14.0
	_top_bar.add_theme_stylebox_override("panel", box)
	_ui.add_child(_top_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(row)

	_back_button = Button.new()
	_back_button.name = "BackButton"
	_back_button.text = "‹  ZURÜCK"
	_back_button.custom_minimum_size = Vector2(104, 34)
	_back_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_back_button.focus_mode = Control.FOCUS_ALL
	_back_button.tooltip_text = "Eine Ebene zurück (Esc)"
	GalaxyUiKit.style_button(_back_button, "ghost", 10, GalaxyUiKit.CYAN, true, 700)
	_back_button.pressed.connect(_on_back_pressed)
	row.add_child(_back_button)
	row.add_child(_v_separator(22.0))

	var brand := VBoxContainer.new()
	brand.add_theme_constant_override("separation", 0)
	brand.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(brand)
	brand.add_child(GalaxyUiKit.label("HOLO-PLANETENSYSTEM // PROJEKTOR 07", 9, Color(0.60, 0.74, 0.87, 0.94), 600, true, true, 1.1))
	_title_label = GalaxyUiKit.label("HOTH", 19, GalaxyUiKit.WHITE, 700, true, false, 0.9)
	_title_label.name = "TitleLabel"
	brand.add_child(_title_label)
	_subtitle_label = GalaxyUiKit.label("", 9, GalaxyUiKit.CYAN, 600, true, true, 0.8)
	_subtitle_label.name = "SubtitleLabel"
	_subtitle_label.add_theme_color_override("font_color", Color(0.62, 0.88, 1.0, 0.86))
	brand.add_child(_subtitle_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)

	var online := HBoxContainer.new()
	online.add_theme_constant_override("separation", 6)
	online.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	online.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(online)
	var dot := ColorRect.new()
	dot.color = GalaxyUiKit.GREEN
	dot.custom_minimum_size = Vector2(7, 7)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	online.add_child(dot)
	online.add_child(GalaxyUiKit.label("PROJEKTOR ONLINE", 9, GalaxyUiKit.GREEN, 700, true, true, 1.0))
	row.add_child(_v_separator(22.0))

	_zoom_indicator_label = GalaxyUiKit.label("ZOOM 1.00×", 10, GalaxyUiKit.CYAN, 700, true, true, 0.8)
	_zoom_indicator_label.name = "ZoomIndicatorLabel"
	_zoom_indicator_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_zoom_indicator_label.visible = false
	row.add_child(_zoom_indicator_label)
	row.add_child(_v_separator(22.0))

	var counter_col := VBoxContainer.new()
	counter_col.add_theme_constant_override("separation", 0)
	counter_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	counter_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(counter_col)
	counter_col.add_child(GalaxyUiKit.label("KÖRPER", 8, GalaxyUiKit.MUTED, 600, true, true, 1.2))
	_counter_label = GalaxyUiKit.label("01 / 03", 14, GalaxyUiKit.WHITE, 700, true, false, 0.7)
	_counter_label.name = "CounterLabel"
	counter_col.add_child(_counter_label)


func _v_separator(height: float) -> ColorRect:
	var sep := ColorRect.new()
	sep.color = Color(0.52, 0.82, 1.0, 0.16)
	sep.custom_minimum_size = Vector2(1, height)
	sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return sep


func _h_separator(accent: Color = GalaxyUiKit.CYAN, alpha: float = 0.14) -> ColorRect:
	return GalaxyUiKit.divider(accent, alpha)


func _build_selector_panel() -> void:
	# Planetenwaehler: feste Reihenfolge 01-03, aktive Karte leuchtet, darunter
	# die beiden Richtungen des Karussells (voriger links, naechster rechts).
	_selector_panel = PanelContainer.new()
	_selector_panel.name = "PlanetSelectorPanel"
	_selector_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var box := GalaxyUiKit.panel_box(GalaxyUiKit.CYAN, 14.0, false)
	box.content_margin_left = 10.0
	box.content_margin_right = 10.0
	box.content_margin_top = 11.0
	box.content_margin_bottom = 11.0
	_selector_panel.add_theme_stylebox_override("panel", box)
	_ui.add_child(_selector_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_selector_panel.add_child(col)

	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 6)
	col.add_child(head)
	head.add_child(GalaxyUiKit.label("PLANETEN", 10, GalaxyUiKit.CYAN, 700, true, true, 1.4))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(sp)
	_selector_count_label = GalaxyUiKit.label("03 KÖRPER", 8, GalaxyUiKit.MUTED, 600, true, true, 0.9)
	_selector_count_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_selector_count_label)
	col.add_child(_h_separator())

	var list := VBoxContainer.new()
	list.name = "PlanetEntries"
	list.add_theme_constant_override("separation", 6)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(list)
	_selector_list = list
	var bodies := GalaxyPlanetData.bodies()
	for i in bodies.size():
		var def: Dictionary = bodies[i]
		var id := str(def.get("id", ""))
		var entry := _make_planet_entry(def, i)
		list.add_child(entry["button"] as Button)
		_planet_entries[id] = entry
	col.add_child(_h_separator())

	var nav_label := GalaxyUiKit.label("AUSWAHL DREHEN", 8, Color(0.56, 0.70, 0.83, 0.88), 700, true, true, 1.2)
	nav_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(nav_label)

	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 6)
	nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(nav)
	_prev_button = Button.new()
	_prev_button.name = "PrevPlanetButton"
	_prev_button.text = "‹  VORIGER"
	_prev_button.tooltip_text = "Voriger Planet – kommt von links (←)"
	_prev_button.custom_minimum_size = Vector2(0, 32)
	_prev_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prev_button.focus_mode = Control.FOCUS_ALL
	GalaxyUiKit.style_button(_prev_button, "ghost", 9, GalaxyUiKit.CYAN, true, 700)
	_prev_button.pressed.connect(_on_prev_pressed)
	nav.add_child(_prev_button)
	_next_button = Button.new()
	_next_button.name = "NextPlanetButton"
	_next_button.text = "NÄCHSTER  ›"
	_next_button.tooltip_text = "Nächster Planet – kommt von rechts (→)"
	_next_button.custom_minimum_size = Vector2(0, 32)
	_next_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next_button.focus_mode = Control.FOCUS_ALL
	GalaxyUiKit.style_button(_next_button, "ghost", 9, GalaxyUiKit.CYAN, true, 700)
	_next_button.pressed.connect(_on_next_pressed)
	nav.add_child(_next_button)


func _make_planet_entry(def: Dictionary, index: int) -> Dictionary:
	var id := str(def.get("id", ""))
	var look: Dictionary = def.get("look", {}) as Dictionary
	var accent: Color = look.get("ring", GalaxyUiKit.CYAN) as Color
	var btn := Button.new()
	btn.name = "PlanetEntry_%s" % id
	btn.text = ""
	btn.custom_minimum_size = Vector2(0, 66)
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.pressed.connect(_on_planet_entry_pressed.bind(id))

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	btn.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8.0
	row.offset_right = -8.0
	row.offset_top = 6.0
	row.offset_bottom = -6.0

	var bar := ColorRect.new()
	bar.custom_minimum_size = Vector2(2, 0)
	bar.color = Color(accent.r, accent.g, accent.b, 0.0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)

	var swatch := TextureRect.new()
	swatch.texture = GalaxyUiKit.planet_swatch(str(def.get("style", "ice")), 64)
	swatch.custom_minimum_size = Vector2(48, 48)
	swatch.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	swatch.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(swatch)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)
	var index_label := GalaxyUiKit.label("%02d" % (index + 1), 9, accent, 700, true, false, 0.6)
	index_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(index_label)
	var name_label := GalaxyUiKit.label(str(def.get("short_name", id)), 13, GalaxyUiKit.SOFT, 700, true, true, 0.5)
	name_label.clip_text = true
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(name_label)
	var sub_label := GalaxyUiKit.label("", 8, GalaxyUiKit.MUTED, 600, true, true, 0.45)
	sub_label.clip_text = true
	col.add_child(sub_label)

	return {
		"button": btn,
		"name_label": name_label,
		"index_label": index_label,
		"sub_label": sub_label,
		"swatch": swatch,
		"bar": bar,
	}


# ===========================================================================
# Aufbau: Kontextpanels rechts
# ===========================================================================

func _make_progress_bar(accent: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 7)
	bar.max_value = 6.0
	bar.value = 0.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.015, 0.05, 0.09, 0.92)
	bg.border_color = Color(accent.r, accent.g, accent.b, 0.28)
	bg.set_border_width_all(1)
	bg.corner_radius_top_left = 1
	bg.corner_radius_top_right = 2
	bg.corner_radius_bottom_right = 1
	bg.corner_radius_bottom_left = 2
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(accent.r, accent.g, accent.b, 0.92)
	fill.corner_radius_top_left = 1
	fill.corner_radius_top_right = 2
	fill.corner_radius_bottom_right = 1
	fill.corner_radius_bottom_left = 2
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	return bar


## Beschriftete Faktenzeile (Caption links, umbrechender Wert rechts) fuer 246px Innenbreite.
func _make_info_row(parent: Control, caption: String, initial: String) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var cap := GalaxyUiKit.label(caption, 8, Color(0.54, 0.66, 0.78, 0.95), 700, true, true, 0.9)
	cap.custom_minimum_size = Vector2(78, 15)
	cap.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(cap)
	var value := GalaxyUiKit.label(initial, 10, GalaxyUiKit.SOFT, 500)
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.add_theme_constant_override("line_spacing", 2)
	GalaxyUiKit.wrap_label(value, 152.0)
	row.add_child(value)
	return value


func _make_inset(content: Control, accent: Color, active: bool = false) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", GalaxyUiKit.inset_box(accent, active))
	panel.add_child(content)
	return panel


func _build_overview_panel() -> void:
	# Systemdaten: klare Hierarchie - Kennung, Name, Status, Beschreibung,
	# Fortschritt (nur spielbar), Fakten und eine Hauptaktion.
	_overview_panel = PanelContainer.new()
	_overview_panel.name = "PlanetPanel"
	_overview_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_overview_panel.add_theme_stylebox_override("panel", GalaxyUiKit.panel_box(GalaxyUiKit.CYAN, 16.0, true))
	_ui.add_child(_overview_panel)
	_planet_panel = _overview_panel

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overview_panel.add_child(col)

	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	head.add_child(GalaxyUiKit.label("SYSTEMDATEN", 10, GalaxyUiKit.CYAN, 700, true, true, 1.4))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(sp)
	_overview_index_label = GalaxyUiKit.label("01 / 03", 9, GalaxyUiKit.MUTED, 600, true, true, 0.8)
	_overview_index_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_overview_index_label)
	col.add_child(_h_separator())

	_overview_name_label = GalaxyUiKit.label("HOTH", 21, GalaxyUiKit.WHITE, 700, true, true, 0.5)
	_overview_name_label.name = "PlanetNameLabel"
	GalaxyUiKit.wrap_label(_overview_name_label, 240.0)
	_overview_name_label.add_theme_constant_override("line_spacing", 0)
	col.add_child(_overview_name_label)

	_overview_subtitle_label = GalaxyUiKit.label("", 9, Color(0.64, 0.86, 1.0, 0.9), 600, true, true, 0.9)
	col.add_child(_overview_subtitle_label)

	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 8)
	status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(status_row)
	_overview_status_chip = PanelContainer.new()
	_overview_status_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overview_status_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_overview_status_chip.add_theme_stylebox_override("panel", GalaxyUiKit.inset_box(GalaxyUiKit.GREEN, true))
	status_row.add_child(_overview_status_chip)
	_overview_status_label = GalaxyUiKit.label("SPIELBAR", 8, GalaxyUiKit.GREEN, 700, true, true, 0.9)
	_overview_status_label.name = "PlanetStatusLabel"
	_overview_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overview_status_chip.add_child(_overview_status_label)
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_row.add_child(sp2)
	_hoth_row_sub = GalaxyUiKit.label("", 9, GalaxyUiKit.MUTED, 600, false)
	_hoth_row_sub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	status_row.add_child(_hoth_row_sub)

	col.add_child(_h_separator())
	_overview_desc_label = GalaxyUiKit.label("", 10, GalaxyUiKit.SOFT, 500)
	GalaxyUiKit.wrap_label(_overview_desc_label, 240.0)
	_overview_desc_label.add_theme_constant_override("line_spacing", 4)
	col.add_child(_overview_desc_label)

	# Kampagnenfortschritt (nur spielbarer Planet)
	_overview_progress_block = VBoxContainer.new()
	_overview_progress_block.add_theme_constant_override("separation", 6)
	_overview_progress_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_overview_progress_block)
	_overview_progress_block.add_child(_h_separator())
	_overview_progress_block.add_child(GalaxyUiKit.label("KAMPAGNENFORTSCHRITT", 8, GalaxyUiKit.CYAN, 700, true, true, 1.3))
	_planet_progress_value = GalaxyUiKit.label("0 / 6 ABGESCHLOSSEN", 11, GalaxyUiKit.WHITE, 700, true, false, 0.5)
	_overview_progress_block.add_child(_planet_progress_value)
	_planet_progress_bar = _make_progress_bar(GalaxyUiKit.CYAN)
	_overview_progress_block.add_child(_planet_progress_bar)

	# Platzhalterhinweis (nur fuer die beiden visuellen Platzhalter)
	_overview_placeholder_block = VBoxContainer.new()
	_overview_placeholder_block.add_theme_constant_override("separation", 4)
	_overview_placeholder_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_overview_placeholder_block)
	_overview_placeholder_block.add_child(_h_separator(GalaxyUiKit.WARM, 0.22))
	var ph_col := VBoxContainer.new()
	ph_col.add_theme_constant_override("separation", 4)
	ph_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overview_placeholder_block.add_child(_make_inset(ph_col, GalaxyUiKit.WARM, true))
	ph_col.add_child(GalaxyUiKit.label("PLANET NOCH NICHT VERFÜGBAR", 9, GalaxyUiKit.WARM, 700, true, true, 0.6))
	var ph_note := GalaxyUiKit.label("Reine Projektionsvorschau – ohne Missionen und ohne Startfunktion.", 9, GalaxyUiKit.SOFT, 500)
	GalaxyUiKit.wrap_label(ph_note, 222.0)
	ph_note.add_theme_constant_override("line_spacing", 2)
	ph_col.add_child(ph_note)

	col.add_child(_h_separator())
	_overview_fact_values.append(_make_info_row(col, "TYP", "Eiswelt · Schnee & Gletscher"))
	_overview_fact_values.append(_make_info_row(col, "SEKTOR", "Äußerer Rand · Äußere Zone"))
	_overview_fact_values.append(_make_info_row(col, "MISSIONEN", "6 Missionspunkte · 6 Einsätze"))

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 2)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)
	_overview_action_button = Button.new()
	_overview_action_button.name = "OverviewActionButton"
	_overview_action_button.text = "HOTH ÖFFNEN"
	_overview_action_button.custom_minimum_size = Vector2(0, 38)
	_overview_action_button.focus_mode = Control.FOCUS_ALL
	_overview_action_button.tooltip_text = "Planet fokussieren und vergrößern"
	GalaxyUiKit.style_button(_overview_action_button, "primary", 11, GalaxyUiKit.CYAN, true, 700)
	_overview_action_button.pressed.connect(_on_overview_action_pressed)
	col.add_child(_overview_action_button)


func _build_zoom_panel() -> void:
	# Missionskontrolle: fokussierter Hoth mit Fortschritt, kurzer Bedienhilfe und
	# genau einer Rueck-Aktion (der Systemansicht-Knopf lebt hier, nicht doppelt).
	_zoom_panel = PanelContainer.new()
	_zoom_panel.name = "ZoomPanel"
	_zoom_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_zoom_panel.visible = false
	_zoom_panel.add_theme_stylebox_override("panel", GalaxyUiKit.panel_box(GalaxyUiKit.CYAN, 16.0, true))
	_ui.add_child(_zoom_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zoom_panel.add_child(col)

	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	head.add_child(GalaxyUiKit.label("MISSIONSKONTROLLE", 10, GalaxyUiKit.CYAN, 700, true, true, 1.4))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(sp)
	var head_right := GalaxyUiKit.label("HOTH // FOKUS", 8, GalaxyUiKit.MUTED, 600, true, true, 0.8)
	head_right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(head_right)
	col.add_child(_h_separator())

	var title := GalaxyUiKit.label("EINSATZZENTRALE", 18, GalaxyUiKit.WHITE, 700, true, true, 0.6)
	col.add_child(title)
	col.add_child(GalaxyUiKit.label("HOTH · EISWELT · ÄUSSERER RAND", 9, Color(0.64, 0.86, 1.0, 0.9), 600, true, true, 0.8))

	var desc := GalaxyUiKit.label("Sechs Einsatzorte sind fest auf der Oberfläche verankert. Wähle einen leuchtenden Marker für Missionsdaten und Startfreigabe.", 10, GalaxyUiKit.SOFT, 500)
	GalaxyUiKit.wrap_label(desc, 240.0)
	desc.add_theme_constant_override("line_spacing", 4)
	col.add_child(desc)

	col.add_child(_h_separator())
	col.add_child(GalaxyUiKit.label("KAMPAGNENFORTSCHRITT", 8, GalaxyUiKit.CYAN, 700, true, true, 1.3))
	_zoom_progress_label = GalaxyUiKit.label("0 / 6 Missionen abgeschlossen", 11, GalaxyUiKit.WHITE, 600)
	col.add_child(_zoom_progress_label)
	_zoom_meter = _make_progress_bar(GalaxyUiKit.CYAN)
	col.add_child(_zoom_meter)

	var hint_col := VBoxContainer.new()
	hint_col.add_theme_constant_override("separation", 4)
	hint_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_make_inset(hint_col, GalaxyUiKit.CYAN, false))
	hint_col.add_child(GalaxyUiKit.label("MARKER SITZEN FEST AUF DER OBERFLÄCHE", 8, GalaxyUiKit.CYAN, 700, true, true, 0.9))
	var hint_a := GalaxyUiKit.label("Ziehen dreht den Planeten – Marker und Weg bleiben fest auf der Oberfläche.", 9, GalaxyUiKit.SOFT, 500)
	GalaxyUiKit.wrap_label(hint_a, 220.0)
	hint_a.add_theme_constant_override("line_spacing", 2)
	hint_col.add_child(hint_a)
	var hint_b := GalaxyUiKit.label("Mausrad zoomt auf 1.00–1.28×. Pfeiltasten drehen die Auswahl weiter.", 9, GalaxyUiKit.SOFT, 500)
	GalaxyUiKit.wrap_label(hint_b, 220.0)
	hint_b.add_theme_constant_override("line_spacing", 2)
	hint_col.add_child(hint_b)

	col.add_child(_h_separator())
	_make_info_row(col, "PROJEKTION", "Holo-Projektion · Live")
	_make_info_row(col, "KAMERA", "Fokus 1.00–1.28×")
	_make_info_row(col, "EINSÄTZE", "6 Missionen · 1 Planet")

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 2)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)
	_system_view_button = Button.new()
	_system_view_button.name = "SystemViewButton"
	_system_view_button.text = "‹  SYSTEMANSICHT"
	_system_view_button.tooltip_text = "Zurück zur Systemansicht (Esc)"
	_system_view_button.custom_minimum_size = Vector2(0, 36)
	_system_view_button.focus_mode = Control.FOCUS_ALL
	_system_view_button.visible = false
	GalaxyUiKit.style_button(_system_view_button, "ghost", 10, GalaxyUiKit.CYAN, true, 700)
	_system_view_button.pressed.connect(_return_to_overview)
	col.add_child(_system_view_button)


func _build_placeholder_panel() -> void:
	_placeholder_panel = PanelContainer.new()
	_placeholder_panel.name = "PlaceholderPanel"
	_placeholder_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_placeholder_panel.visible = false
	_placeholder_panel.add_theme_stylebox_override("panel", GalaxyUiKit.panel_box(GalaxyUiKit.WARM, 16.0, true))
	_ui.add_child(_placeholder_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_placeholder_panel.add_child(col)

	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	head.add_child(GalaxyUiKit.label("PLATZHALTER", 10, GalaxyUiKit.WARM, 700, true, true, 1.4))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(sp)
	var head_right := GalaxyUiKit.label("NICHT KARTIERT", 8, GalaxyUiKit.MUTED, 600, true, true, 0.8)
	head_right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(head_right)
	col.add_child(_h_separator(GalaxyUiKit.WARM, 0.20))

	_placeholder_system_label = GalaxyUiKit.label("UNBEKANNTES SYSTEM 02", 19, GalaxyUiKit.WHITE, 700, true, true, 0.5)
	_placeholder_system_label.name = "PlaceholderSystemLabel"
	GalaxyUiKit.wrap_label(_placeholder_system_label, 240.0)
	_placeholder_system_label.add_theme_constant_override("line_spacing", 0)
	col.add_child(_placeholder_system_label)

	_placeholder_radar = PlaceholderRadar.new()
	_placeholder_radar.name = "PlaceholderRadar"
	_placeholder_radar.custom_minimum_size = Vector2(0, 82)
	col.add_child(_placeholder_radar)

	_placeholder_headline_label = GalaxyUiKit.label("PLANET NOCH NICHT VERFÜGBAR", 15, GalaxyUiKit.WARM, 700, true, true, 0.5)
	_placeholder_headline_label.name = "PlaceholderHeadline"
	GalaxyUiKit.wrap_label(_placeholder_headline_label, 240.0)
	_placeholder_headline_label.add_theme_constant_override("line_spacing", 1)
	col.add_child(_placeholder_headline_label)

	_placeholder_text_label = GalaxyUiKit.label("", 10, GalaxyUiKit.SOFT, 500)
	_placeholder_text_label.name = "PlaceholderText"
	GalaxyUiKit.wrap_label(_placeholder_text_label, 240.0)
	_placeholder_text_label.add_theme_constant_override("line_spacing", 4)
	col.add_child(_placeholder_text_label)

	col.add_child(_h_separator(GalaxyUiKit.WARM, 0.20))
	_placeholder_fact_values.append(_make_info_row(col, "STATUS", "Visuelle Vorschau"))
	_placeholder_fact_values.append(_make_info_row(col, "MISSIONEN", "Keine"))
	_placeholder_fact_values.append(_make_info_row(col, "FREISCHALTUNG", "Nicht verfügbar"))
	_placeholder_fact_values.append(_make_info_row(col, "PROJEKTION", "Frei drehbar"))

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 2)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(gap)
	_placeholder_back_button = Button.new()
	_placeholder_back_button.name = "PlaceholderBackButton"
	_placeholder_back_button.text = "‹  ZURÜCK ZU HOTH"
	_placeholder_back_button.tooltip_text = "Hoth fokussieren"
	_placeholder_back_button.custom_minimum_size = Vector2(0, 36)
	_placeholder_back_button.focus_mode = Control.FOCUS_ALL
	GalaxyUiKit.style_button(_placeholder_back_button, "ghost", 10, GalaxyUiKit.CYAN, true, 700)
	_placeholder_back_button.pressed.connect(_on_planet_entry_pressed.bind(GalaxyPlanetData.PLANET_ID))
	col.add_child(_placeholder_back_button)


func _build_backside_notice() -> void:
	_backside_notice = PanelContainer.new()
	_backside_notice.name = "BacksideNotice"
	_backside_notice.mouse_filter = Control.MOUSE_FILTER_STOP
	_backside_notice.visible = false
	_backside_notice.add_theme_stylebox_override("panel", GalaxyUiKit.panel_box(GalaxyUiKit.WARM, 14.0, true))
	_ui.add_child(_backside_notice)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backside_notice.add_child(col)
	col.add_child(GalaxyUiKit.label("RÜCKSEITE // MARKER VERDECKT", 9, GalaxyUiKit.WARM, 700, true, true, 1.1))
	_backside_mission_label = GalaxyUiKit.label("", 10, GalaxyUiKit.WHITE, 700, true, true, 0.6)
	_backside_mission_label.clip_text = true
	col.add_child(_backside_mission_label)
	col.add_child(_h_separator(GalaxyUiKit.WARM, 0.20))
	var desc := GalaxyUiKit.label("Der gewählte Missionspunkt liegt hinter dem Planeten. Die Detailkarte ist ausgeblendet, die Verbindungslinie bleibt inaktiv.", 9, GalaxyUiKit.SOFT, 500)
	GalaxyUiKit.wrap_label(desc, 240.0)
	desc.add_theme_constant_override("line_spacing", 2)
	col.add_child(desc)
	_backside_button = Button.new()
	_backside_button.name = "BacksideFocusButton"
	_backside_button.text = "ZUR MISSION DREHEN"
	_backside_button.tooltip_text = "Hoth so drehen, dass der Missionspunkt sichtbar wird"
	_backside_button.custom_minimum_size = Vector2(0, 34)
	_backside_button.focus_mode = Control.FOCUS_ALL
	GalaxyUiKit.style_button(_backside_button, "primary", 10, GalaxyUiKit.CYAN, true, 700)
	_backside_button.pressed.connect(_on_backside_focus_pressed)
	col.add_child(_backside_button)


func _build_hint_bar() -> void:
	# Steuerungshinweise als ruhige Karte unten links unter dem Planetenwaehler:
	# so bleibt die Buehne samt Projektor frei von Overlays.
	_hint_bar = PanelContainer.new()
	_hint_bar.name = "HintBar"
	_hint_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := GalaxyUiKit.panel_box(GalaxyUiKit.CYAN, 12.0, false)
	box.bg_color = Color(0.016, 0.045, 0.08, 0.78)
	box.border_color = Color(0.52, 0.82, 1.0, 0.20)
	box.content_margin_left = 12.0
	box.content_margin_right = 12.0
	box.content_margin_top = 9.0
	box.content_margin_bottom = 10.0
	box.shadow_size = 8
	box.shadow_offset = Vector2(0, 3)
	_hint_bar.add_theme_stylebox_override("panel", box)
	_ui.add_child(_hint_bar)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_bar.add_child(col)
	col.add_child(GalaxyUiKit.label("STEUERUNG", 8, GalaxyUiKit.CYAN, 700, true, true, 1.3))
	col.add_child(_h_separator(GalaxyUiKit.CYAN, 0.12))
	_hint_label = GalaxyUiKit.label("", 9, Color(0.80, 0.90, 0.98, 0.92), 600, true, false, 0.55)
	_hint_label.name = "HintLabel"
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_hint_label.add_theme_constant_override("line_spacing", 3)
	col.add_child(_hint_label)


# ===========================================================================
# Layout (16:9-Buehne, logische Koordinaten des Root-Controls)
# ===========================================================================

func _layout_rect() -> Rect2:
	var root_size := DESIGN_SIZE
	if _root != null and _root.size.x > 1.0 and _root.size.y > 1.0:
		root_size = _root.size
	var s := minf(root_size.x / DESIGN_SIZE.x, root_size.y / DESIGN_SIZE.y)
	var stage := DESIGN_SIZE * s
	var origin := (root_size - stage) * 0.5
	return Rect2(origin, stage)


## Heimatposition der Detailkarte in Root-Koordinaten (rechte Spalte, unter der Top-Leiste).
func _card_home_position() -> Vector2:
	var rect := _layout_rect()
	var o := rect.position
	var s := rect.size.x / DESIGN_SIZE.x
	return Vector2(o.x + (DESIGN_SIZE.x - 20.0 - MissionDetailCard.CARD_SIZE.x) * s, o.y + 76.0 * s)


func _relayout() -> void:
	if _root == null or _ui == null:
		return
	var view_size := get_viewport().get_visible_rect().size
	if view_size.x >= 2.0 and view_size.y >= 2.0:
		_root.position = Vector2.ZERO
		_root.size = view_size
	var root_size := _root.size
	if root_size.x < 2.0 or root_size.y < 2.0:
		root_size = DESIGN_SIZE
	_backdrop.position = Vector2.ZERO
	_backdrop.size = root_size
	var rect := _layout_rect()
	var o := rect.position
	var s := rect.size.x / DESIGN_SIZE.x
	_view_rect.position = rect.position
	_view_rect.size = rect.size
	_overlay.position = Vector2.ZERO
	_overlay.size = root_size
	_ui.position = Vector2.ZERO
	_ui.size = root_size

	_top_bar.position = o + Vector2(20.0, 14.0) * s
	_top_bar.size = Vector2((DESIGN_SIZE.x - 40.0) * s, 56.0 * s)

	_selector_panel.position = o + Vector2(20.0, 82.0) * s
	_selector_panel.reset_size()
	_selector_panel.size.x = 228.0 * s

	var right_x := DESIGN_SIZE.x - 20.0 - 274.0
	for raw in [_overview_panel, _zoom_panel, _placeholder_panel]:
		var panel := raw as PanelContainer
		if panel == null:
			continue
		panel.position = o + Vector2(right_x, 82.0) * s
		panel.reset_size()
		panel.size.x = 274.0 * s
	_backside_notice.position = o + Vector2(right_x, 190.0) * s
	_backside_notice.reset_size()
	_backside_notice.size.x = 274.0 * s

	_place_hint_bar()
	if _carousel_hints != null:
		_carousel_hints.position = Vector2.ZERO
		_carousel_hints.size = root_size

	if _card != null:
		_card.scale = Vector2.ONE
		_card.size = MissionDetailCard.CARD_SIZE * s
		var home := _card_home_position()
		_card.position = home
		_card._home_position = home


func _hide_panel_if_faded(panel: Control) -> void:
	if panel != null and is_instance_valid(panel) and panel.modulate.a < 0.05:
		panel.visible = false


func _fade_panel(panel: Control, show: bool, duration: float) -> void:
	if panel == null:
		return
	if panel.has_meta("fade_tween"):
		var old: Variant = panel.get_meta("fade_tween")
		if old != null and old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
	var dur := maxf(0.06, duration * (0.4 if _reduce_motion else 1.0))
	var t := create_tween()
	t.set_ignore_time_scale(true)
	panel.set_meta("fade_tween", t)
	if show:
		panel.visible = true
		if panel.modulate.a < 0.02:
			panel.modulate.a = 0.0
		t.tween_property(panel, "modulate:a", 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		t.tween_property(panel, "modulate:a", 0.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		t.tween_callback(_hide_panel_if_faded.bind(panel))


## Dekorative Radarflaeche fuer Platzhalterplaneten (zeigt "nicht kartiert").
class PlaceholderRadar extends Control:
	var accent := Color(1.0, 0.77, 0.42)
	var _time := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 40.0 or h < 30.0:
			return
		draw_rect(Rect2(0, 0, w, h), Color(0.008, 0.03, 0.055, 0.66), true)
		draw_rect(Rect2(0.5, 0.5, w - 1.0, h - 1.0), Color(accent.r, accent.g, accent.b, 0.22), false, 1.0)
		var c := Vector2(46.0, h * 0.5)
		var r := minf(31.0, h * 0.5 - 8.0)
		var dim := Color(accent.r, accent.g, accent.b, 0.20)
		draw_arc(c, r, 0.0, TAU, 44, Color(accent.r, accent.g, accent.b, 0.34), 1.0, true)
		draw_arc(c, r * 0.66, 0.0, TAU, 32, dim, 1.0, true)
		draw_arc(c, r * 0.33, 0.0, TAU, 24, dim, 1.0, true)
		draw_line(c - Vector2(r, 0), c + Vector2(r, 0), dim, 1.0, true)
		draw_line(c - Vector2(0, r), c + Vector2(0, r), dim, 1.0, true)
		var a := fposmod(_time * 0.85, TAU)
		var dir := Vector2(cos(a), sin(a))
		draw_line(c, c + dir * r, Color(accent.r, accent.g, accent.b, 0.78), 1.4, true)
		draw_arc(c, r * 0.74, a - 0.55, a, 14, Color(accent.r, accent.g, accent.b, 0.38), 2.4, true)
		draw_circle(c, 5.5, Color(accent.r, accent.g, accent.b, 0.20))
		draw_arc(c, 5.5, 0.0, TAU, 18, Color(accent.r, accent.g, accent.b, 0.78), 1.2, true)
		for k in 4:
			var ang := float(k) * PI * 0.5 + PI * 0.25
			var p0 := c + Vector2(cos(ang), sin(ang)) * (r + 2.0)
			var p1 := c + Vector2(cos(ang), sin(ang)) * (r + 5.0)
			draw_line(p0, p1, Color(accent.r, accent.g, accent.b, 0.42), 1.0, true)
		var font_title := UIStyle.body_font(700)
		var font_body := UIStyle.body_font(600)
		var x := 92.0
		if w - x < 80.0:
			return
		draw_string(font_title, Vector2(x, 23.0), "SEKTOR // UNKARTIERT", HORIZONTAL_ALIGNMENT_LEFT, w - x - 6.0, 9, Color(0.86, 0.94, 1.0, 0.92))
		draw_string(font_body, Vector2(x, 39.0), "ERFASSUNG 04 %", HORIZONTAL_ALIGNMENT_LEFT, w - x - 6.0, 8, Color(accent.r, accent.g, accent.b, 0.92))
		draw_string(font_body, Vector2(x, 53.0), "KEINE SIGNALQUELLE", HORIZONTAL_ALIGNMENT_LEFT, w - x - 6.0, 8, Color(0.62, 0.72, 0.82, 0.85))
		var bar_w := minf(w - x - 8.0, 110.0)
		draw_rect(Rect2(x, 61.0, bar_w, 3.0), Color(1.0, 1.0, 1.0, 0.08), true)
		draw_rect(Rect2(x, 61.0, bar_w * 0.04, 3.0), Color(accent.r, accent.g, accent.b, 0.85), true)
		for k in 7:
			var tx := x + float(k) * (bar_w / 6.0)
			draw_line(Vector2(tx, 60.0), Vector2(tx, 65.0), Color(accent.r, accent.g, accent.b, 0.30), 1.0)


## Richtungslabels unter den Nebenplaneten (Karussell-Hinweis, nicht interaktiv).
class CarouselHintLayer extends Control:
	var entries: Array[Dictionary] = []
	var alpha := 0.0
	var min_center_x := 0.0
	var max_center_x := 0.0
	var pixel_scale := 1.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if alpha <= 0.01:
			return
		var font := UIStyle.spaced(UIStyle.display_font(700), 0.8)
		var fs := maxi(8, int(round(9.0 * pixel_scale)))
		var h := 24.0 * pixel_scale
		for raw in entries:
			var e: Dictionary = raw
			var text := str(e.get("text", ""))
			if text.is_empty():
				continue
			var accent: Color = e.get("accent", Color(0.43, 0.88, 1.0))
			var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var w := tw + 28.0 * pixel_scale
			var anchor: Vector2 = e.get("anchor", Vector2.ZERO)
			var cx := anchor.x
			if max_center_x - min_center_x > w:
				cx = clampf(cx, min_center_x + w * 0.5, max_center_x - w * 0.5)
			var rect := Rect2(round(cx - w * 0.5), round(anchor.y - h * 0.5), round(w), round(h))
			var box := StyleBoxFlat.new()
			box.bg_color = Color(0.016, 0.045, 0.08, 0.82 * alpha)
			box.border_color = Color(accent.r, accent.g, accent.b, 0.44 * alpha)
			box.set_border_width_all(1)
			box.corner_radius_top_left = 2
			box.corner_radius_top_right = int(9.0 * pixel_scale)
			box.corner_radius_bottom_right = 2
			box.corner_radius_bottom_left = int(9.0 * pixel_scale)
			box.anti_aliasing = true
			draw_style_box(box, rect)
			var baseline := rect.position.y + rect.size.y * 0.5 + float(fs) * 0.36
			draw_string(font, Vector2(rect.position.x + 14.0 * pixel_scale, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.86, 0.94, 1.0, 0.96 * alpha))

