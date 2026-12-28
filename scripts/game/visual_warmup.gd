class_name VisualWarmup
extends Node
## Hält die Render-Pipelines der Turmmodelle, Vorschaumodelle, Ringe und Gegner warm.
##
## Nach einem Grafikwechsel (z. B. MSAA oder SSAO/SSR) verwirft der Renderer seine
## Pipelines und kompiliert sie beim ersten Zeichnen neu. Ohne Warm-up ruckelt deshalb
## die erste Bauauswahl bzw. das erste Platzieren jedes Turmtyps. Dieses Node rendert
## alle Modelle einmal in einem kleinen Unter-Viewport, der dieselben 3D-Einstellungen
## (MSAA, Kantenglättung, Skalierung) wie das Spielfenster nutzt und dieselbe Welt teilt.
## Die Modelle liegen auf einer eigenen Render-Ebene weit unter der Karte und sind für
## die Spielkamera unsichtbar. Zusätzlich werden die Modelle im Vorrat (TowerVisualPool)
## und die Vorschaumodelle (PlacementPreview) einmalig vorgebaut.

signal warmup_completed(generation: int)

## Eigene Render-Ebene (Bit 19) für die Warm-up-Modelle; die Spielkamera blendet sie aus.
const WARM_LAYER_BIT := 1 << 19
const STAGE_ORIGIN := Vector3(0.0, -6000.0, 0.0)
const VIEW_SIZE := Vector2i(480, 270)
const CAMERA_FOV := 42.0
## Kurze Sammelpause: hält mehrere schnelle Änderungen (z. B. Reglerziehen) zu einem Lauf zusammen.
const DEBOUNCE_SECONDS := 0.10
const MIN_JOB_FRAMES := 2
const STABLE_FRAMES_REQUIRED := 2
const MAX_JOB_FRAMES := 12
const TOWER_ROW_SPACING := 1.55
## Zusätzliche Gegner-Varianten (Sturmtruppler-Kommandant mit orangefarbenem Schulterstück).
const ENEMY_VARIANTS: Array = [["stormtrooper", 1]]

## Nur für Tests: führt die Warm-up-Aufträge auch ohne Grafikkarte (headless) aus.
var force_headless_jobs: bool = false

var _game: Node = null
var _pool: TowerVisualPool = null
var _preview: PlacementPreview = null
var _sub: SubViewport = null
var _camera: Camera3D = null
var _stage: Node3D = null
var _key_light: DirectionalLight3D = null
var _jobs: Array = []
var _job_index: int = -1
var _job_nodes: Array[Node] = []
var _job_frames: int = 0
var _stable_frames: int = 0
var _last_counters: PackedInt64Array = PackedInt64Array()
var _active: bool = false
var _debounce_left: float = 0.0
var _queued_reason: String = ""
var _generation: int = 0
var _completed_generation: int = 0
var _completed_jobs: int = 0
var _planned_jobs: int = 0
var _last_reason: String = ""
var _last_duration_ms: float = 0.0
var _run_started_ms: int = 0
var _runs: int = 0
var _job_spawn_ms: Array[float] = []


## Wird vom Spiel nach dem Erzeugen von Vorrat, Vorschau und Kamera aufgerufen.
func setup(game: Node, pool: TowerVisualPool, preview: PlacementPreview, main_camera: Camera3D) -> void:
	_game = game
	_pool = pool
	_preview = preview
	process_mode = Node.PROCESS_MODE_ALWAYS
	if main_camera != null:
		# Die Warm-up-Modelle liegen auf der eigenen Ebene und bleiben für die Spielkamera unsichtbar.
		main_camera.cull_mask = main_camera.cull_mask & ~WARM_LAYER_BIT
	_build_viewport()
	_build_stage()


func _build_viewport() -> void:
	_sub = SubViewport.new()
	_sub.name = "WarmupViewport"
	_sub.size = VIEW_SIZE
	_sub.own_world_3d = false
	_sub.transparent_bg = false
	_sub.gui_disable_input = true
	_sub.handle_input_locally = false
	_sub.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_sub)
	_camera = Camera3D.new()
	_camera.name = "WarmupCamera"
	_camera.cull_mask = WARM_LAYER_BIT
	_camera.fov = CAMERA_FOV
	_camera.near = 0.05
	_camera.far = 140.0
	_sub.add_child(_camera)
	_camera.current = true


func _build_stage() -> void:
	_stage = Node3D.new()
	_stage.name = "WarmupStage"
	_stage.position = STAGE_ORIGIN
	add_child(_stage)
	_key_light = DirectionalLight3D.new()
	_key_light.name = "WarmupLight"
	_key_light.light_cull_mask = WARM_LAYER_BIT
	# Schattenwurf aktiv, damit auch die Schatten-Pass-Pipelines der Modelle entstehen.
	_key_light.shadow_enabled = true
	_key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_key_light.directional_shadow_max_distance = 60.0
	_key_light.light_energy = 1.7
	_key_light.light_color = Color(1.0, 0.95, 0.88)
	_key_light.transform = Transform3D(Basis.looking_at(Vector3(-0.35, -0.85, -0.45).normalized(), Vector3.UP), Vector3.ZERO)
	_stage.add_child(_key_light)


func _can_render() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	return RenderingServer.get_rendering_device() != null


## Fordert einen neuen Warm-up-Lauf an (z. B. nach Grafikwechsel oder Schlachtstart).
## Ein laufender Lauf wird abgebrochen; schnelle Mehrfachaufrufe laufen zusammengefasst.
func request_warmup(reason: String = "manual") -> void:
	_generation += 1
	_queued_reason = reason
	_stop_job()
	_active = false
	if not _can_render() and not force_headless_jobs:
		# Ohne Grafikkarte (headless) gibt es keine Pipelines zu kompilieren.
		_debounce_left = 0.0
		_completed_generation = _generation
		_completed_jobs = 0
		_planned_jobs = 0
		_last_reason = reason
		_last_duration_ms = 0.0
		warmup_completed.emit(_completed_generation)
		return
	_debounce_left = DEBOUNCE_SECONDS
	set_process(true)


func _stop_job() -> void:
	_clear_job_nodes()
	if _sub != null:
		_sub.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _process(delta: float) -> void:
	if _debounce_left > 0.0:
		_debounce_left -= delta
		if _debounce_left > 0.0:
			return
		_debounce_left = 0.0
		_begin_run(_queued_reason)
		return
	if not _active:
		return
	_job_frames += 1
	var counters := _pipeline_counters()
	if counters == _last_counters:
		_stable_frames += 1
	else:
		_stable_frames = 0
		_last_counters = counters
	if (_job_frames >= MIN_JOB_FRAMES and _stable_frames >= STABLE_FRAMES_REQUIRED) or _job_frames >= MAX_JOB_FRAMES:
		_advance_job()


## Treiber der Pipeline-Schritte (Draw, Surface, Mesh), die beim ersten Zeichnen anfallen.
func _pipeline_counters() -> PackedInt64Array:
	return PackedInt64Array([
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH),
	])


func _begin_run(reason: String) -> void:
	_last_reason = reason
	_run_started_ms = Time.get_ticks_msec()
	_jobs.clear()
	_job_index = -1
	_job_spawn_ms.clear()
	if _pool == null or _preview == null or _stage == null:
		_finish_run()
		return
	if not _can_render() and not force_headless_jobs:
		_finish_run()
		return
	_mirror_viewport_settings()
	_build_jobs()
	_planned_jobs = _jobs.size()
	_active = true
	_advance_job()


## Übernimmt die 3D-Einstellungen des Spielfensters, damit der Renderer dieselben
## Pipelines kompiliert (MSAA-Stufe, Kantenglättung, TAA, Skalierung, Debanding).
func _mirror_viewport_settings() -> void:
	var rv := get_viewport()
	if rv == null or _sub == null:
		return
	_sub.msaa_3d = rv.msaa_3d
	_sub.screen_space_aa = rv.screen_space_aa
	_sub.use_taa = rv.use_taa
	_sub.use_debanding = rv.use_debanding
	_sub.scaling_3d_scale = rv.scaling_3d_scale
	_sub.scaling_3d_mode = rv.scaling_3d_mode
	_sub.fsr_sharpness = rv.fsr_sharpness
	_sub.mesh_lod_threshold = rv.mesh_lod_threshold


func _build_jobs() -> void:
	_jobs.clear()
	# 1. Ringe der Vorschau: sie erscheinen gleichzeitig mit der ersten Bauauswahl.
	_jobs.append({"kind": "rings", "fit": 5.8, "lift": 0.30})
	# 2. Je Turmtyp zuerst der Geist (Bauauswahl), dann die drei Ausführungen (Platzieren, Stufen).
	for type in GameData.tower_types():
		_jobs.append({"kind": "ghost", "type": type, "fit": 1.5, "lift": 0.50})
		_jobs.append({"kind": "tower", "type": type, "fit": 2.7, "lift": 0.42})
	# 3. Alle Gegnertypen der aktuellen Fraktion (inkl. Kommandanten-Variante).
	var faction_id := EnemyFactionData.DEFAULT_FACTION_ID
	if _game != null and _game.has_method("get_enemy_faction_id"):
		var active := str(_game.call("get_enemy_faction_id"))
		if not EnemyFactionData.get_faction(active).is_empty():
			faction_id = active
	for type in GameData.enemy_types():
		_jobs.append({"kind": "enemy", "type": type, "variant": 0, "faction": faction_id, "fit": _enemy_fit(type, 0, faction_id), "lift": 0.46})
	for pair in ENEMY_VARIANTS:
		var v_type := str(pair[0])
		var v_variant := int(pair[1])
		_jobs.append({"kind": "enemy", "type": v_type, "variant": v_variant, "faction": faction_id, "fit": _enemy_fit(v_type, v_variant, faction_id), "lift": 0.46})


func _enemy_fit(type: String, variant: int, faction_id: String) -> float:
	var spec := EnemyModels.get_spec(type, variant, faction_id)
	var radius := float(spec.get("radius", 0.7))
	var height := float(spec.get("height", 1.8))
	return maxf(radius * 2.2, height * 0.85)


func _advance_job() -> void:
	_clear_job_nodes()
	_job_index += 1
	while _job_index < _jobs.size():
		var spawn_started := Time.get_ticks_msec()
		var spawned := _spawn_job(_jobs[_job_index])
		_job_spawn_ms.append(float(Time.get_ticks_msec() - spawn_started))
		if spawned:
			_job_frames = 0
			_stable_frames = 0
			_last_counters = _pipeline_counters()
			if _sub != null:
				_sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			return
		_job_index += 1
	_finish_run()


func _finish_run() -> void:
	_clear_job_nodes()
	_active = false
	_debounce_left = 0.0
	if _sub != null:
		_sub.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_completed_generation = _generation
	_completed_jobs = _planned_jobs
	_last_duration_ms = float(Time.get_ticks_msec() - _run_started_ms)
	_runs += 1
	warmup_completed.emit(_completed_generation)


func _clear_job_nodes() -> void:
	for node in _job_nodes:
		if is_instance_valid(node):
			if node.get_parent() != null:
				node.get_parent().remove_child(node)
			node.free()
	_job_nodes.clear()


func _spawn_job(job: Dictionary) -> bool:
	var spawned := 0
	match str(job.get("kind", "")):
		"rings":
			spawned = _spawn_ring_copies()
		"ghost":
			spawned = _spawn_ghost_copy(str(job.get("type", "")))
		"tower":
			spawned = _spawn_tower_copies(str(job.get("type", "")))
		"enemy":
			spawned = _spawn_enemy_visual(job)
	if spawned <= 0:
		return false
	_place_camera(float(job.get("fit", 2.0)), float(job.get("lift", 0.5)))
	return true


## Kopien der Vorschau-Ringe (Reichweitenring, Fläche, Mindestreichweite, Cursor).
func _spawn_ring_copies() -> int:
	if _preview == null:
		return 0
	var specs := [
		["RangeFill", 5.0],
		["RangeRing", 5.0],
		["MinRangeRing", 1.8],
		["CursorRing", 1.0],
	]
	var count := 0
	for spec in specs:
		var original := _preview.get_ring_node(str(spec[0]))
		if original == null:
			continue
		var copy := original.duplicate() as MeshInstance3D
		if copy == null:
			continue
		copy.name = "Warm_%s" % str(spec[0])
		copy.visible = true
		var s := float(spec[1])
		copy.transform = Transform3D(Basis.IDENTITY.scaled(Vector3(s, 1.0, s)), Vector3(0.0, 0.02 * float(count), 0.0))
		_add_job_node(copy)
		count += 1
	return count


func _spawn_ghost_copy(type: String) -> int:
	if _preview == null or type.is_empty():
		return 0
	var ghost := _preview.get_ghost_visual(type)
	if ghost == null:
		return 0
	var copy := ghost.duplicate() as Node3D
	if copy == null:
		return 0
	copy.name = "Warm_Ghost_%s" % type
	copy.visible = true
	copy.transform = Transform3D.IDENTITY
	for child in copy.find_children("MuzzleFlash", "MeshInstance3D", true, false):
		(child as MeshInstance3D).visible = false
	_add_job_node(copy)
	return 1


func _spawn_tower_copies(type: String) -> int:
	if _pool == null or type.is_empty():
		return 0
	var count := 0
	for lv in range(1, 4):
		var visual := _pool.ensure_built(type, lv)
		if visual == null:
			continue
		var copy := visual.duplicate() as Node3D
		if copy == null:
			continue
		copy.name = "Warm_Tower_%s_%d" % [type, lv]
		copy.visible = true
		copy.transform = Transform3D(Basis.IDENTITY, Vector3((float(lv) - 1.0) * TOWER_ROW_SPACING, 0.0, 0.0))
		# Mündungsfeuer einmal sichtbar zeichnen, damit auch sein additives Material kompiliert.
		for child in copy.find_children("MuzzleFlash", "MeshInstance3D", true, false):
			(child as MeshInstance3D).visible = true
		_add_job_node(copy)
		count += 1
	return count


func _spawn_enemy_visual(job: Dictionary) -> int:
	var vis := EnemyVisual.new()
	vis.name = "Warm_Enemy_%s" % str(job.get("type", ""))
	_stage.add_child(vis)
	vis.build(str(job.get("type", "")), int(job.get("variant", 0)), str(job.get("faction", "")))
	vis.visible = true
	_apply_warm_layer(vis)
	_job_nodes.append(vis)
	return 1


## Legt die Kopie auf die eigene Render-Ebene, hängt sie an die Bühne und merkt sie zum Abbau.
func _add_job_node(node: Node3D) -> void:
	_apply_warm_layer(node)
	_stage.add_child(node)
	_job_nodes.append(node)


func _apply_warm_layer(node: Node) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = WARM_LAYER_BIT
	for child in node.get_children():
		_apply_warm_layer(child)


## Setzt die Warm-up-Kamera so, dass alle Modelle des Auftrags vollständig im Bild liegen.
func _place_camera(fit: float, lift: float) -> void:
	if _camera == null:
		return
	var tan_half := tan(deg_to_rad(CAMERA_FOV * 0.5))
	var aspect := float(VIEW_SIZE.x) / float(VIEW_SIZE.y)
	var half_extent := fit * 1.20
	var dist_v := half_extent / tan_half
	var dist_h := half_extent / (tan_half * aspect)
	var dist := maxf(dist_v, dist_h) + fit * 0.5 + 0.4
	var center_y := fit * lift
	_camera.position = STAGE_ORIGIN + Vector3(0.0, center_y + fit * 0.45, dist)
	_camera.look_at(STAGE_ORIGIN + Vector3(0.0, center_y, 0.0), Vector3.UP)


# --- Abfragen (für Tests, Messungen und QA) ----------------------------------------

func get_state() -> String:
	if _active:
		return "running"
	if _debounce_left > 0.0:
		return "queued"
	return "idle"


func get_generation() -> int:
	return _generation


func get_completed_generation() -> int:
	return _completed_generation


func is_completed() -> bool:
	return not _active and _debounce_left <= 0.0 and _completed_generation == _generation


func get_completed_jobs() -> int:
	return _completed_jobs


func get_planned_jobs() -> int:
	return _planned_jobs


func get_pending_jobs() -> int:
	if not _active:
		return 0
	return maxi(0, _planned_jobs - (_job_index + 1))


func get_job_count() -> int:
	return _jobs.size()


func get_job_labels() -> Array[String]:
	var labels: Array[String] = []
	for job in _jobs:
		var kind := str(job.get("kind", ""))
		if kind == "enemy":
			labels.append("enemy_%s_%d" % [str(job.get("type", "")), int(job.get("variant", 0))])
		elif kind == "rings":
			labels.append("rings")
		else:
			labels.append("%s_%s" % [kind, str(job.get("type", ""))])
	return labels


func get_last_reason() -> String:
	return _last_reason


func get_last_duration_ms() -> float:
	return _last_duration_ms


func get_runs() -> int:
	return _runs


func is_job_active() -> bool:
	return _active


func get_job_spawn_ms() -> Array[float]:
	return _job_spawn_ms.duplicate()


func get_warm_viewport() -> SubViewport:
	return _sub


func get_warm_stage() -> Node3D:
	return _stage


func get_warm_camera() -> Camera3D:
	return _camera
