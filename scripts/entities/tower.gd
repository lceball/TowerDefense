class_name Tower
extends Node3D
## Verteidigungsturm mit prozeduralem 3D-Modell (TowerVisual). Typ und Basiswerte kommen
## aus GameData (zwei Klonkrieger mit Blaster, zwei Jedi mit Lichtschwert). Alle
## Verbesserungen kommen ausschließlich aus dem individuellen Skill Tree dieser Einheit
## (TowerProgress): Jedi kämpfen ohne Skills im Nahkampf und werfen ihr Lichtschwert erst
## mit dem Knoten Lichtschwertwurf; die Modell-Ausführung (1–3) hängt von der höchsten
## Skill-Stufe ab. Der Turm sucht Ziele im Angriffsbereich, dreht die Figur weich zum Ziel
## und feuert über fire_requested. Ohne configure() gelten die Exportwerte.

## damage = bereits mit Skill-Multiplikatoren (Volltreffer, Wut) verrechneter Schaden.
signal fire_requested(origin: Vector3, target: Enemy, damage: float)
## Aktive Spezialfähigkeit: startet, meldet jeden einzelnen Tick (Schuss/Trefferwelle)
## und endet. Die eigentliche Wirkung setzt das Spiel (Game) im Tick-Handler um.
signal ability_started(tower: Tower, type: String)
signal ability_tick(tower: Tower, type: String, step: int)
signal ability_finished(tower: Tower, type: String)
## Der individuelle Fortschritt (XP/Stufe/Punkte) dieser Einheit hat sich geändert.
signal progress_changed(tower: Tower)
## Freigeschaltete Fähigkeiten oder erhaltene Auren haben sich geändert (Stats neu berechnet).
signal skills_changed(tower: Tower)
## Die Einheit hat eine neue Charakterstufe erreicht (Game zeigt Feedback).
signal level_up(tower: Tower, new_level: int)

@export var attack_range: float = 5.2
@export var fire_rate: float = 1.2
@export var damage: float = 20.0
@export var targeting_interval: float = 0.1
@export var turn_speed: float = 9.0
@export var enemy_group: StringName = &"enemies"

var tower_type: String = ""
## Modell-Ausführung der Basis (1). Die Skill-Stufe führt `visual_tier()`/`_visual.level`.
var level: int = 1
var stats: Dictionary = {}
var spent: int = 0
var kills: int = 0
var shots: int = 0
var min_range: float = 0.0
## Reichweitenfaktor durch dynamische Ereignisse (z. B. Schneesturm 0.8; 1.0 = normal).
var event_range_mult: float = 1.0
## Optionaler Modell-Vorrat des Spiels: dann kommen die Turmmodelle fertig aus dem
## Cache, statt bei jedem Bau, Verkauf oder Stufenwechsel neu erzeugt zu werden.
var visual_pool: TowerVisualPool = null

var _think_timer: float = 0.0
var _attack_cooldown: float = 0.0
var _target: Enemy = null
var _visual: TowerVisual = null
var _head: Node3D = null
var _selected: bool = false
var _upgrade_flash: float = 0.0

# --- Individueller Skill-Fortschritt (nur diese Instanz) ---------------------
## Wird in configure() frisch angelegt und mit dem Turm (Verkauf/Reset) verworfen.
var progress: TowerProgress = null
## Von unterstützenden Türmen (501st/212th-Auren) erhaltene Boni, z. B. damage_pct.
var aura_mods: Dictionary = {}
## Aus Skills + Auren zusammengerechnete Modifikatoren (Basis für alle Werte).
var _mods: Dictionary = {}
var _base_stats: Dictionary = {}
## Phase-1-Synergieboni (relativ, 0.0 = keine Synergie); werden auf die Basis aufgerechnet.
var _synergy_bonus: Dictionary = {"damage_mult": 0.0, "range_mult": 0.0, "fire_rate_mult": 0.0}
var _attack_counter: int = 0
var _atk_strike: bool = false
var _atk_stun: bool = false
var _atk_knock: bool = false
var _atk_nova: bool = false
var _ramp_stacks: int = 0
var _ramp_timer: float = 0.0
var _frenzy_stacks: int = 0
var _frenzy_timer: float = 0.0
var _skill_ring: MeshInstance3D = null
var _skill_mat: StandardMaterial3D = null
var _skill_ring_scale: float = 1.0

# Aktive Spezialfähigkeit
var ability_cooldown_left: float = 0.0
var ability_cooldown_total: float = 0.0
var _ability_active: bool = false
var _ability_plan: Array = []
var _ability_elapsed: float = 0.0
var _ability_target: Enemy = null
var _ability_origin: Vector3 = Vector3.ZERO

# Reichweiten-, Mindestreichweiten- und Auswahlringe
var _ring_root: Node3D = null
var _range_ring: MeshInstance3D = null
var _min_ring: MeshInstance3D = null
var _range_fill: MeshInstance3D = null
var _select_ring: MeshInstance3D = null
var _upgrade_ring: MeshInstance3D = null
var _ring_mat: StandardMaterial3D = null
var _fill_mat: StandardMaterial3D = null
var _select_mat: StandardMaterial3D = null
var _upgrade_mat: StandardMaterial3D = null


func _ready() -> void:
	_ensure_visual()
	_ensure_rings()
	_refresh_rings()


## Legt Turmtyp und Basiswerte fest, legt den individuellen Fortschritt (Level 1, 0 XP,
## 0 Punkte) neu an. Es gibt keine kaufbaren Ausbau-Stufen mehr.
func configure(type: String) -> void:
	if not GameData.is_tower_type(type):
		return
	tower_type = type
	level = 1
	progress = TowerProgress.new(tower_type)
	aura_mods = {}
	event_range_mult = 1.0
	_synergy_bonus = {"damage_mult": 0.0, "range_mult": 0.0, "fire_rate_mult": 0.0}
	_attack_counter = 0
	_atk_strike = false
	_atk_stun = false
	_atk_knock = false
	_atk_nova = false
	_ramp_stacks = 0
	_ramp_timer = 0.0
	_frenzy_stacks = 0
	_frenzy_timer = 0.0
	_think_timer = 0.0
	_attack_cooldown = 0.0
	_cancel_ability()
	ability_cooldown_left = 0.0
	ability_cooldown_total = 0.0
	_apply_level_stats()
	ability_cooldown_total = get_ability_cooldown()
	spent = int(GameData.tower(type)["cost"])
	if _visual != null:
		_acquire_visual(tower_type, level)
	_refresh_skill_visual()
	if _ring_root != null:
		_refresh_rings()


## Stellt den individuellen Fortschritt aus einem Checkpoint her (nach configure()).
## XP, Stufe und Knoten kommen aus den gespeicherten Daten; alle Kampfwerte werden
## anschließend frisch aus Basiswerten + Modifikatoren berechnet (keine Doppelanwendung).
func restore_progress_from_save(data: Dictionary) -> void:
	if progress == null or tower_type.is_empty():
		return
	progress.restore_from_save(data)
	level = progress.level
	_apply_level_stats()
	ability_cooldown_left = 0.0
	ability_cooldown_total = get_ability_cooldown()
	if _visual != null:
		_acquire_visual(tower_type, level)
	_refresh_visual_tier(false)
	_refresh_skill_visual()
	if _ring_root != null:
		_refresh_rings()


## Zeigt oder blendet Reichweitenring, Mindestreichweite und Auswahlring ein/aus.
func set_selected(enabled: bool) -> void:
	_selected = enabled
	_refresh_rings()


func is_selected() -> bool:
	return _selected


func _apply_level_stats() -> void:
	if tower_type.is_empty():
		return
	_recompute_stats()


## Neuberechnung der Kampfwerte aus Basisausführung + eigenen Skill-Mods + Auren +
## Synergieboni. Ohne Fähigkeiten sind alle Werte identisch mit GameData.tower_stats().
## Den Lichtschwertwurf der Jedi schaltet der Skill Tree frei (unlock_throw).
## Wird nur bei Freischalten, Zurücksetzen, Aura- und Synergieänderungen aufgerufen.
func _recompute_stats() -> void:
	if tower_type.is_empty():
		return
	var base: Dictionary = GameData.tower_stats(tower_type, 1)
	_base_stats = base
	stats = base.duplicate(true)
	_mods = _compute_mods()
	var dmg_pct := float(_mods.get("damage_pct", 0.0))
	var rate_pct := float(_mods.get("fire_rate_pct", 0.0))
	var range_pct := float(_mods.get("range_pct", 0.0))
	var splash_pct := float(_mods.get("splash_pct", 0.0))
	var ion_pct := float(_mods.get("ion_pct", 0.0))
	var syn_dmg := 1.0 + float(_synergy_bonus.get("damage_mult", 0.0))
	var syn_range := 1.0 + float(_synergy_bonus.get("range_mult", 0.0))
	var syn_rate := 1.0 + float(_synergy_bonus.get("fire_rate_mult", 0.0))
	stats["damage"] = float(base["damage"]) * (1.0 + dmg_pct) * syn_dmg
	stats["fire_rate"] = float(base["fire_rate"]) * (1.0 + rate_pct) * syn_rate
	if bool(base.get("melee", false)):
		var melee_range := float(base.get("melee_range", 0.0)) * (1.0 + range_pct) * syn_range * event_range_mult
		stats["melee_range"] = melee_range
		stats["min_range"] = melee_range
		if get_mod("unlock_throw", 0.0) >= 0.5:
			# Freigeschalteter Lichtschwertwurf: neue Attacke auf Wurfreichweite.
			stats["sabre_throw"] = true
			stats["weapon_kind"] = "sabre"
			stats["range"] = float(base.get("throw_range", 0.0)) * (1.0 + range_pct) * syn_range * event_range_mult
			stats["splash"] = float(base.get("throw_splash", 0.0)) * (1.0 + splash_pct)
		else:
			stats["sabre_throw"] = false
			stats["weapon_kind"] = "melee"
			stats["range"] = melee_range
			stats["splash"] = 0.0
	else:
		stats["range"] = float(base["range"]) * (1.0 + range_pct) * syn_range * event_range_mult
		if float(base.get("splash", 0.0)) > 0.0 and splash_pct > 0.0:
			stats["splash"] = float(base["splash"]) * (1.0 + splash_pct)
		if float(base.get("ion_bonus", 0.0)) > 0.0 and ion_pct > 0.0:
			stats["ion_bonus"] = float(base["ion_bonus"]) * (1.0 + ion_pct)
		if float(base.get("slow", 0.0)) > 0.0:
			var slow_add := float(_mods.get("slow_add", 0.0))
			stats["slow"] = maxf(0.15, float(base["slow"]) - slow_add)
			stats["slow_duration"] = float(base["slow_duration"]) + float(_mods.get("slow_duration_add", 0.0))
	# Rüstungsdurchdringung gilt für alle Waffen: Basiswert (Jedi-Klinge) plus Skill-Zuschlag.
	stats["armor_pierce"] = clampf(float(base.get("armor_pierce", 0.0)) + float(_mods.get("armor_pierce_add", 0.0)), 0.0, 1.0)
	attack_range = float(stats["range"])
	damage = float(stats["damage"])
	fire_rate = float(stats["fire_rate"])
	min_range = float(stats.get("min_range", 0.0))
	if _visual != null:
		_visual.set_attack_period(1.0 / maxf(fire_rate, 0.001))
	if AbilityData.has_ability(tower_type):
		ability_cooldown_total = get_ability_cooldown()
		ability_cooldown_left = minf(ability_cooldown_left, ability_cooldown_total)
	if _ring_root != null:
		_refresh_rings()


func _compute_mods() -> Dictionary:
	var own: Dictionary = progress.mods() if progress != null else {}
	if aura_mods.is_empty():
		return own
	return SkillTrees.merge_mods(own, aura_mods)


# --- Skill-Tree-API (individuell je Turm) -------------------------------------

## Liefert den Fortschritt dieser Einheit (legt ihn bei Bedarf an).
func ensure_progress() -> TowerProgress:
	if progress == null or progress.tower_type != tower_type:
		progress = TowerProgress.new(tower_type)
	return progress


func get_progress() -> TowerProgress:
	return progress


## Aktueller kombinierter Modifikatorwert (eigene Skills + Auren).
func get_mod(key: String, default_value: float = 0.0) -> float:
	return float(_mods.get(key, default_value))


## Kompatibilitätsname für den zusammengerechneten Modifikatorsatz.
func get_skill_modifiers() -> Dictionary:
	return _mods.duplicate()


func get_base_stats() -> Dictionary:
	return _base_stats.duplicate(true)


## Setzt die Synergie-Boni (relativ, 0.0 = keine Synergie) und rechnet die Werte neu.
func set_synergy_bonuses(bonus: Dictionary) -> void:
	var normalized := {
		"damage_mult": float(bonus.get("damage_mult", 0.0)),
		"range_mult": float(bonus.get("range_mult", 0.0)),
		"fire_rate_mult": float(bonus.get("fire_rate_mult", 0.0)),
	}
	if normalized == _synergy_bonus:
		return
	_synergy_bonus = normalized
	if not tower_type.is_empty():
		_recompute_stats()


func get_synergy_bonuses() -> Dictionary:
	return _synergy_bonus.duplicate()


## Fügt Erfahrung hinzu. Gibt die Anzahl neu erreichter Stufen zurück (0 = kein Aufstieg).
func add_xp(amount: float) -> int:
	if progress == null or tower_type.is_empty():
		return 0
	var before_xp := progress.xp
	var before_level := progress.level
	var gained := progress.add_xp(amount)
	if progress.xp != before_xp or progress.level != before_level:
		progress_changed.emit(self)
	if gained > 0:
		skills_changed.emit(self)
		level_up.emit(self, progress.level)
	return gained


## Schaltet eine Fähigkeit frei (Prüfung von Voraussetzung und Punkten in TowerProgress).
## Wirkung wird sofort angewendet. Gibt true zurück, wenn freigeschaltet wurde.
func unlock_skill(node_id: String) -> bool:
	if progress == null or tower_type.is_empty():
		return false
	if not progress.unlock(node_id):
		return false
	_recompute_stats()
	_refresh_visual_tier(true)
	_refresh_skill_visual()
	skills_changed.emit(self)
	progress_changed.emit(self)
	return true


## Setzt alle Fähigkeiten dieser Einheit zurück und gibt die Punkte zurück.
func reset_skills() -> int:
	if progress == null:
		return 0
	var refunded := progress.reset_skills()
	if refunded > 0 or progress.unlocked.is_empty():
		_recompute_stats()
		_refresh_visual_tier(true)
		_refresh_skill_visual()
		skills_changed.emit(self)
		progress_changed.emit(self)
	return refunded


## Übernimmt Auren-Boni anderer Türme (Game berechnet sie zentral).
func set_aura_mods(new_mods: Dictionary) -> void:
	if _same_mods(aura_mods, new_mods):
		return
	aura_mods = new_mods.duplicate()
	if tower_type.is_empty():
		return
	_recompute_stats()
	_refresh_skill_visual()
	skills_changed.emit(self)


static func _same_mods(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size():
		return false
	for key in a:
		if not b.has(key) or absf(float(a[key]) - float(b[key])) > 0.00001:
			return false
	return true


## Setzt den Reichweitenfaktor eines dynamischen Ereignisses (1.0 = normal).
## Wirkt auf alle Reichweiten (Nahkampf, Wurf, Fernkampf); der Skill Tree bleibt unberührt.
func set_event_range_mult(mult: float) -> void:
	var clamped := clampf(mult, 0.25, 1.5)
	if is_equal_approx(event_range_mult, clamped):
		return
	event_range_mult = clamped
	if not tower_type.is_empty():
		_recompute_stats()


func get_event_range_mult() -> float:
	return event_range_mult


func get_aura_radius() -> float:
	return float(_mods.get("aura_radius", 0.0))


## Anzahl Schüsse je Salve inkl. Skill-Zusatzschüsse (501st: Doppelschütze,
## Veteranen-Trupp, Dauerfeuer usw.). Basis ist immer 1 Schuss.
func get_shot_count() -> int:
	if tower_type.is_empty():
		return 1
	return maxi(1, 1 + int(roundf(float(_mods.get("extra_shots", 0.0)))))


## Modell-Ausführung: 1 = Basis, 2 = Capstone (Stufe 4) freigeschaltet, 3 = Meister
## (Stufe 5) freigeschaltet. Die alten Ausbau-Stufen sind jetzt Teil des Skill Tree.
func visual_tier() -> int:
	if progress == null or progress.unlocked.is_empty() or tower_type.is_empty():
		return 1
	var tier := 1
	for id in progress.unlocked:
		var info := SkillTrees.node(tower_type, id)
		if info.is_empty():
			continue
		var node_tier := int(info.get("tier", 1))
		if node_tier >= 5:
			return 3
		if node_tier >= 4:
			tier = maxi(tier, 2)
	return tier


## Baut das Modell neu auf, wenn die Skill-Stufe eine höhere Ausführung freischaltet.
func _refresh_visual_tier(play_fx: bool = false) -> void:
	if tower_type.is_empty():
		return
	_ensure_visual()
	if _visual == null:
		return
	var want := visual_tier()
	if _visual.level == want:
		return
	_acquire_visual(tower_type, want)
	_visual.set_attack_period(1.0 / maxf(fire_rate, 0.001))
	if play_fx:
		_visual.play_upgrade()
		_upgrade_flash = 1.0
	_refresh_skill_visual()


func get_attack_counter() -> int:
	return _attack_counter


func get_ramp_stacks() -> int:
	return _ramp_stacks


func get_frenzy_stacks() -> int:
	return _frenzy_stacks


## Anakins Meisterfähigkeit "Kriegsrausch": jeder Abschuss erhöht den Rauschschaden
## (bis frenzy_max Stapel, Verfall nach FRENZY_DECAY_SECONDS ohne Abschuss).
## Ohne freigeschaltetes Kriegsrausch (frenzy_max = 0) macht die Funktion nichts.
func add_kill_frenzy(count: int = 1) -> void:
	if count <= 0 or progress == null:
		return
	var frenzy_max := int(roundf(get_mod("frenzy_max", 0.0)))
	if frenzy_max <= 0:
		return
	_frenzy_stacks = mini(frenzy_max, _frenzy_stacks + count)
	_frenzy_timer = SkillTrees.FRENZY_DECAY_SECONDS


func was_strike_attack() -> bool:
	return _atk_strike


func was_stun_attack() -> bool:
	return _atk_stun


func was_knock_attack() -> bool:
	return _atk_knock


func was_nova_attack() -> bool:
	return _atk_nova


## Farbe des aktiven Skill-Zweigs (für Ring und Tests).
func get_skill_color() -> Color:
	if progress == null or progress.unlocked.is_empty():
		return Color.WHITE
	var spec := progress.specialization()
	for b in SkillTrees.branches(tower_type):
		if str(b["id"]) == spec:
			return Color(str(b["color"]))
	return Color.WHITE


func has_skill_ring() -> bool:
	return _skill_ring != null and _skill_ring.visible


## Kurzer sichtbarer Impuls am Sockelring (Freischalten/Zurücksetzen).
func pulse_skill_flash() -> void:
	_upgrade_flash = maxf(_upgrade_flash, 0.75)


## Aktualisiert Skill-Ring am Sockel und Leuchtenergie des Modells.
## Wird nur bei Freischalten/Zurücksetzen/Aura-Änderung aufgerufen.
func _refresh_skill_visual() -> void:
	var unlocked_count := progress.unlocked.size() if progress != null else 0
	var color := get_skill_color()
	var capstone := false
	if progress != null:
		for id in progress.unlocked:
			var info := SkillTrees.node(tower_type, id)
			if not info.is_empty() and int(info.get("cost", 0)) >= 3:
				capstone = true
	if _skill_ring != null:
		_skill_ring.visible = unlocked_count > 0
		if unlocked_count > 0 and _skill_mat != null:
			_skill_mat.albedo_color = Color(color.r, color.g, color.b, 0.95 if capstone else 0.62)
			_skill_ring_scale = 1.06 if capstone else 1.0
			_skill_ring.scale = Vector3(_skill_ring_scale, 1.0, _skill_ring_scale)
	if _visual != null:
		if unlocked_count <= 0:
			_visual.set_skill_energy(0.0, Color.WHITE)
		else:
			var spent_points := progress.spent_points()
			var strength := clampf(float(spent_points) / 7.0, 0.0, 1.0)
			_visual.set_skill_energy(1.0 if capstone else strength * 0.75, color)


func _ensure_visual() -> void:
	if _visual != null:
		return
	_acquire_visual(tower_type if not tower_type.is_empty() else "clone_trooper", level)
	_visual.set_attack_period(1.0 / maxf(fire_rate, 0.001))


## Holt das Modell für Typ und Ausführung: aus dem Vorrat des Spiels (falls vorhanden)
## oder neu gebaut. Ein bisheriges Modell geht zuvor zurück in den Vorrat.
func _acquire_visual(type: String, want_level: int) -> void:
	_release_visual()
	if visual_pool != null and is_instance_valid(visual_pool):
		_visual = visual_pool.acquire(type, want_level)
	else:
		_visual = TowerVisual.new()
		_visual.name = "Visual"
		_visual.build(type, want_level)
	if _visual.get_parent() != self:
		if _visual.get_parent() != null:
			_visual.get_parent().remove_child(_visual)
		add_child(_visual)
	_head = _visual.get_head()


## Gibt das Modell an den Vorrat zurück (nur mit visual_pool). Ohne Vorrat bleibt das
## Modell wie bisher am Turm und wird mit ihm freigegeben.
func _release_visual() -> void:
	if _visual == null or visual_pool == null or not is_instance_valid(visual_pool):
		return
	if _visual.get_parent() == self:
		remove_child(_visual)
	visual_pool.release(_visual)
	_visual = null
	_head = null


## Verkauf, Neustart und Freigeben des Turms geben das Modell in den Vorrat zurück.
func _exit_tree() -> void:
	_release_visual()


func _ensure_rings() -> void:
	if _ring_root != null:
		return
	_ring_root = Node3D.new()
	_ring_root.name = "Rings"
	add_child(_ring_root)
	var color := GameData.tower_color(tower_type) if not tower_type.is_empty() else Color(0.96, 0.82, 0.26)
	_ring_mat = _make_ring_material(color.lightened(0.10), 0.95, false)
	_fill_mat = _make_ring_material(color.lightened(0.25), 0.07, true)
	_select_mat = _make_ring_material(color.lightened(0.48), 0.98, false)
	_upgrade_mat = _make_ring_material(color.lightened(0.20), 0.9, true)
	_range_fill = _make_ring_node("RangeFill", HothGeometry.build_disc_mesh(72, 0.0), _fill_mat, 0.155)
	_range_ring = _make_ring_node("RangeRing", HothGeometry.build_range_ring_mesh(120), _ring_mat, 0.17)
	_min_ring = _make_ring_node("MinRangeRing", HothGeometry.build_ring_mesh(0.955, 1.0, 72, 0.0, 3), _ring_mat, 0.172)
	_select_ring = _make_ring_node("SelectRing", HothGeometry.build_ring_mesh(0.985, 1.085, 72), _select_mat, 0.185)
	_upgrade_ring = _make_ring_node("UpgradeRing", HothGeometry.build_ring_mesh(0.92, 1.0, 72), _upgrade_mat, 0.19)
	_skill_mat = _make_ring_material(Color(0.62, 0.89, 1.0), 0.62, true)
	_skill_ring = _make_ring_node("SkillRing", HothGeometry.build_ring_mesh(0.73, 0.86, 48, 0.0, 3), _skill_mat, 0.166)


func _make_ring_node(node_name: String, mesh: Mesh, material: Material, y: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = material
	mi.position = Vector3(0.0, y, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	_ring_root.add_child(mi)
	return mi


func _make_ring_material(color: Color, alpha: float, additive: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


func _refresh_rings() -> void:
	if _range_ring == null:
		return
	_range_ring.visible = _selected
	_range_fill.visible = _selected
	_min_ring.visible = _selected and min_range > 0.0
	_select_ring.visible = _selected
	_range_ring.scale = Vector3(attack_range, 1.0, attack_range)
	_range_fill.scale = Vector3(attack_range, 1.0, attack_range)
	_min_ring.scale = Vector3(maxf(min_range, 0.001), 1.0, maxf(min_range, 0.001))
	_upgrade_ring.visible = _upgrade_flash > 0.0


func _physics_process(delta: float) -> void:
	advance(delta)


## Aktualisiert Abklingzeit, Zielsuche, Zielverfolgung, Schuss und Animationen.
## Öffentlich, damit Tests ihn direkt antreiben können.
func advance(delta: float) -> void:
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	if ability_cooldown_left > 0.0:
		ability_cooldown_left = maxf(0.0, ability_cooldown_left - delta)
	if _ability_active:
		_advance_ability(delta)
	if _ramp_stacks > 0:
		_ramp_timer = maxf(0.0, _ramp_timer - delta)
		if _ramp_timer <= 0.0:
			_ramp_stacks = 0
	if _frenzy_stacks > 0:
		_frenzy_timer = maxf(0.0, _frenzy_timer - delta)
		if _frenzy_timer <= 0.0:
			_frenzy_stacks = 0

	_think_timer -= delta
	if _think_timer <= 0.0:
		_think_timer = targeting_interval
		_target = find_target()
	elif not _is_target_valid(_target):
		_target = null

	if _target != null:
		_aim_at(_target, delta)
		if _attack_cooldown <= 0.0 and not _ability_active:
			_attack_cooldown = 1.0 / maxf(fire_rate, 0.001)
			_ensure_visual()
			shots += 1
			if _uses_sabre():
				# Jedi: Nahkampf, wenn das Ziel in Reichweite der Klinge ist; sonst Wurf.
				var throw := _should_throw(_target)
				_begin_attack()
				var shot_damage := _attack_damage()
				var origin := _visual.play_fire(throw)
				fire_requested.emit(origin, _target, shot_damage)
			else:
				# Klon-Soldat: 1 Schuss je Salve plus Skill-Zusatzschüsse
				# (Doppelschütze, Veteranen-Trupp, Dauerfeuer), jeweils aus dem Lauf.
				var count := get_shot_count()
				var side := _fire_side_vector()
				for i in count:
					_begin_attack()
					var shot_damage := _attack_damage()
					var origin := _visual.play_fire()
					if count > 1:
						var offset := (float(i) - float(count - 1) * 0.5) * 0.11
						origin += side * offset
					fire_requested.emit(origin, _target, shot_damage)

	if _visual != null:
		if _uses_sabre():
			_visual.set_engaged(_target != null)
		_visual.advance(delta)
	_update_upgrade_flash(delta)


## Zählt einen einzelnen Angriff/Schuss und setzt Volltreffer-, Lähmungs-, Rückstoß-
## und Wut-Status für den direkt folgenden fire_requested-Emit.
func _begin_attack() -> void:
	_attack_counter += 1
	var strike_iv := int(roundf(get_mod("strike_interval", 0.0)))
	_atk_strike = strike_iv > 0 and (_attack_counter % strike_iv) == 0
	var stun_iv := int(roundf(get_mod("stun_interval", 0.0)))
	_atk_stun = stun_iv > 0 and (_attack_counter % stun_iv) == 0
	var knock_iv := int(roundf(get_mod("knock_interval", 0.0)))
	_atk_knock = knock_iv > 0 and (_attack_counter % knock_iv) == 0
	var nova_iv := int(roundf(get_mod("nova_interval", 0.0)))
	_atk_nova = nova_iv > 0 and (_attack_counter % nova_iv) == 0
	var ramp_max := int(roundf(get_mod("ramp_max", 0.0)))
	if ramp_max > 0:
		# Wutsturm (Abzweig): jeder Angriff baut mehrere Stapel auf.
		var ramp_gain := maxi(1, int(roundf(get_mod("ramp_per_attack", 1.0))))
		_ramp_stacks = mini(ramp_max, _ramp_stacks + ramp_gain)
		# Jähzorn (Anakin): Wut verfällt später.
		_ramp_timer = SkillTrees.RAMP_DECAY_SECONDS + get_mod("ramp_decay_add", 0.0)
	else:
		_ramp_stacks = 0


## Schaden dieses Angriffs inkl. Volltreffer, Wut- und Rauschstapeln (Panzerung,
## Zielmarkierung und bedingte Boni kommen im Trefferpfad von Game dazu).
func _attack_damage() -> float:
	var dmg := damage
	if _atk_strike:
		dmg *= 1.0 + get_mod("strike_bonus_pct", 0.0)
	if _ramp_stacks > 0:
		dmg *= 1.0 + float(_ramp_stacks) * get_mod("ramp_step_pct", 0.0)
	if _frenzy_stacks > 0:
		dmg *= 1.0 + float(_frenzy_stacks) * get_mod("frenzy_step_pct", 0.0)
	return dmg


func _update_upgrade_flash(delta: float) -> void:
	if _upgrade_ring == null:
		return
	if _upgrade_flash > 0.0:
		_upgrade_flash = maxf(0.0, _upgrade_flash - delta * 1.8)
		var t := 1.0 - _upgrade_flash
		_upgrade_ring.visible = true
		var sc := 1.0 + t * 1.9
		_upgrade_ring.scale = Vector3(sc, 1.0, sc)
		_upgrade_mat.albedo_color.a = _upgrade_flash * 0.95
	else:
		_upgrade_ring.visible = false


func find_target() -> Enemy:
	if not is_inside_tree():
		return null
	var candidates := Targeting.candidates(get_tree(), enemy_group)
	if _uses_sabre():
		var melee := float(stats.get("melee_range", 0.0))
		# Zuerst Nahkampf: Gegner direkt an der Klinge haben Vorrang vor dem Wurf.
		var near := Targeting.select_first(candidates, global_position, melee)
		if near != null:
			return near
		if bool(stats.get("sabre_throw", false)):
			return Targeting.select_first(candidates, global_position, attack_range, melee)
		return null
	return Targeting.select_first(candidates, global_position, attack_range, min_range)


func _uses_sabre() -> bool:
	return bool(stats.get("melee", false))


## True, wenn das Ziel außerhalb der Nahkampfreichweite liegt und der Wurf freigeschaltet ist.
func _should_throw(enemy: Enemy) -> bool:
	if not bool(stats.get("sabre_throw", false)):
		return false
	if enemy == null or not is_instance_valid(enemy):
		return false
	var offset := enemy.global_position - global_position
	offset.y = 0.0
	return offset.length() > float(stats.get("melee_range", 0.0))


func get_target() -> Enemy:
	return _target


## Versetzt den ersten Zielsuchlauf (streut die Zielerfassung mehrerer Türme über die Frames).
func set_think_phase(offset: float) -> void:
	_think_timer = maxf(0.0, offset)


## Querrichtung zur Zielachse, für die seitliche Streuung der Blasterschüsse.
func _fire_side_vector() -> Vector3:
	if _target == null or not is_instance_valid(_target):
		return Vector3.ZERO
	var to := _target.global_position - global_position
	to.y = 0.0
	if to.length_squared() < 0.0001:
		return Vector3.ZERO
	to = to.normalized()
	return Vector3(-to.z, 0.0, to.x)


func get_muzzle_position() -> Vector3:
	if _visual != null:
		return _visual.get_next_muzzle_global()
	return global_position + Vector3(0.0, 1.4, 0.0)


func _is_target_valid(target: Variant) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	var enemy := target as Enemy
	if enemy == null or not enemy.is_alive():
		return false
	if _uses_sabre():
		var offset := enemy.global_position - global_position
		offset.y = 0.0
		var distance_squared := offset.length_squared()
		var melee := float(stats.get("melee_range", 0.0))
		if distance_squared <= melee * melee:
			return true
		if not bool(stats.get("sabre_throw", false)):
			return false
		return distance_squared <= attack_range * attack_range and distance_squared >= melee * melee
	return Targeting.is_in_range(enemy, global_position, attack_range, min_range)


func _aim_at(enemy: Enemy, delta: float) -> void:
	if _head == null:
		return
	var to_target := enemy.global_position - global_position
	to_target.y = 0.0
	if to_target.length_squared() < 0.0001:
		return
	# Der Turm-Stamm kann gedreht sein (Game platziert ihn mit rotation.y).
	# Die Kopfneigung wird lokal gesetzt, daher den Zielvektor in den Stammraum drehen.
	to_target = global_transform.basis.inverse() * to_target
	to_target.y = 0.0
	if to_target.length_squared() < 0.0001:
		return
	var desired_yaw := atan2(-to_target.x, -to_target.z)
	_head.rotation.y = lerp_angle(_head.rotation.y, desired_yaw, 1.0 - exp(-turn_speed * delta))


# --- Aktive Spezialfähigkeit -----------------------------------------------------

func has_ability() -> bool:
	return AbilityData.has_ability(tower_type)


func get_ability_def() -> Dictionary:
	return AbilityData.def(tower_type)


func get_ability_name() -> String:
	return AbilityData.ability_name(tower_type)


## Wirksame Abklingzeit inklusive Skill-Tree-Modifikatoren (ability_cooldown_pct).
func get_ability_cooldown() -> float:
	if not has_ability():
		return 0.0
	var mult := clampf(1.0 - get_mod("ability_cooldown_pct", 0.0), 0.45, 1.0)
	return AbilityData.cooldown_for(tower_type, {"ability_cooldown_mult": mult})


func get_ability_cooldown_left() -> float:
	return ability_cooldown_left


func get_ability_cooldown_ratio() -> float:
	var total := get_ability_cooldown()
	if total <= 0.0:
		return 0.0
	return clampf(ability_cooldown_left / total, 0.0, 1.0)


func is_ability_ready() -> bool:
	return has_ability() and ability_cooldown_left <= 0.0 and not _ability_active


func is_ability_active() -> bool:
	return _ability_active


## Schadensfaktor der Fähigkeit inklusive ability_power_pct aus dem Skill Tree.
func get_ability_power() -> float:
	return AbilityData.power_for(tower_type, {"ability_power_mult": 1.0 + get_mod("ability_power_pct", 0.0)})


## Wirkradius inklusive ability_radius_pct aus dem Skill Tree.
func get_ability_radius() -> float:
	return AbilityData.radius_for(tower_type, {"ability_radius_mult": 1.0 + get_mod("ability_radius_pct", 0.0)})


## Zusätzliche Trefferwellen/Schüsse der Fähigkeit (ability_shots).
func get_ability_shots() -> int:
	return maxi(0, int(roundf(get_mod("ability_shots", 0.0))))


func get_ability_target() -> Enemy:
	return _ability_target


## Weltposition, von der der letzte Fähigkeits-Tick ausging (Mündung).
func get_ability_origin() -> Vector3:
	return _ability_origin


## "" = Fähigkeit jetzt einsetzbar; sonst Grund ("no_ability", "active", "cooldown", "no_target").
func get_ability_block_reason() -> String:
	if not has_ability():
		return "no_ability"
	if _ability_active:
		return "active"
	if ability_cooldown_left > 0.0:
		return "cooldown"
	if bool(get_ability_def().get("needs_target", false)):
		if not _is_target_valid(_ability_target):
			_ability_target = find_target()
		if _ability_target == null or not _is_target_valid(_ability_target):
			return "no_target"
	return ""


func can_use_ability() -> bool:
	return get_ability_block_reason() == ""


## Startet die Fähigkeit, wenn sie bereit ist. Rückgabe: True, wenn gestartet.
func start_ability() -> bool:
	if get_ability_block_reason() != "":
		return false
	var def := get_ability_def()
	ability_cooldown_total = get_ability_cooldown()
	ability_cooldown_left = ability_cooldown_total
	_ability_active = true
	_ability_elapsed = 0.0
	_ability_plan.clear()
	var ticks := maxi(1, int(def.get("ticks", def.get("shots", 1))) + get_ability_shots())
	var interval := float(def.get("tick_interval", 0.0))
	for i in ticks:
		_ability_plan.append({"time": interval * float(i), "step": i})
	if not bool(def.get("needs_target", false)):
		_ability_target = null
	var emit_step := 0
	if _ability_plan.size() > 0 and float(_ability_plan[0]["time"]) <= 0.0001:
		_ability_plan.pop_front()
		emit_step = 0
	_ensure_visual()
	if _visual != null:
		_visual.play_ability(tower_type)
	ability_started.emit(self, tower_type)
	if _fire_ability_step(emit_step) and _ability_plan.is_empty() and _ability_active:
		_finish_ability()
	return true


func _advance_ability(delta: float) -> void:
	_ability_elapsed += delta
	while _ability_active and not _ability_plan.is_empty() and float(_ability_plan[0]["time"]) <= _ability_elapsed + 0.0001:
		var step := int(_ability_plan[0]["step"])
		_ability_plan.pop_front()
		if not _fire_ability_step(step):
			break
	if _ability_active and _ability_plan.is_empty():
		_finish_ability()


func _fire_ability_step(step: int) -> bool:
	if not has_ability():
		return false
	var def := get_ability_def()
	if bool(def.get("needs_target", false)):
		if not _is_target_valid(_ability_target):
			_ability_target = find_target()
		if _ability_target == null or not _is_target_valid(_ability_target):
			_ability_target = null
			_finish_ability()
			return false
		_aim_at(_ability_target, 1.0)
		_ensure_visual()
		_ability_origin = _visual.play_fire(false)
		_target = _ability_target
	else:
		_ability_origin = get_muzzle_position()
		if _target != null and is_instance_valid(_target) and _target.is_alive():
			_aim_at(_target, 0.5)
		_ensure_visual()
		if _visual != null:
			_visual.set_engaged(true)
		if not bool(def.get("needs_target", false)):
			ability_tick.emit(self, tower_type, step)
			return true
	ability_tick.emit(self, tower_type, step)
	return true


func _finish_ability() -> void:
	if not _ability_active:
		return
	_ability_active = false
	_ability_plan.clear()
	_ability_target = null
	ability_finished.emit(self, tower_type)


func _cancel_ability() -> void:
	_ability_active = false
	_ability_plan.clear()
	_ability_elapsed = 0.0
	_ability_target = null


# --- Abfragen (auch für HUD und Tests) ----------------------------------------

func get_type() -> String:
	return tower_type


## Charakterstufe dieser Einheit (1..10) aus dem individuellen Fortschritt.
func get_level() -> int:
	return progress.level if progress != null else level


func get_visual() -> TowerVisual:
	return _visual


func get_visual_head() -> Node3D:
	return _head


## Verkaufserlös: 60 % der Baukosten (Skillpunkte kosten keine Credits).
func get_sell_value() -> int:
	return GameData.sell_refund(spent)


func is_range_visible() -> bool:
	return _range_ring != null and _range_ring.visible


func is_min_range_visible() -> bool:
	return _min_ring != null and _min_ring.visible


func get_range_ring_radius() -> float:
	return _range_ring.scale.x if _range_ring != null else 0.0


func get_min_range_ring_radius() -> float:
	return _min_ring.scale.x if _min_ring != null else 0.0
