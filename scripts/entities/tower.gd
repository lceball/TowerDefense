class_name Tower
extends Node3D
## Verteidigungsturm mit prozeduralem 3D-Modell (TowerVisual). Typ und Basiswerte kommen
## aus GameData (zwei Klonkrieger mit Blaster, zwei Jedi mit Lichtschwert). Alle
## Verbesserungen kommen aus dem Skill Tree (TowerProgress): Jedi kämpfen ohne Skills im
## Nahkampf und werfen ihr Lichtschwert erst mit dem Knoten Lichtschwertwurf; die
## Modell-Ausführung (1–3) hängt von der höchsten Skill-Stufe ab. Der Turm sucht Ziele im
## Angriffsbereich, dreht die Figur weich zum Ziel und feuert über fire_requested.
## Ohne configure() gelten die Exportwerte.

## damage = bereits mit Skill-Multiplikatoren (Volltreffer, Wut) verrechneter Schaden.
signal fire_requested(origin: Vector3, target: Enemy, damage: float)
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
var level: int = 1
var stats: Dictionary = {}
var spent: int = 0
var kills: int = 0
var shots: int = 0
var min_range: float = 0.0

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
var _mods: Dictionary = {}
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


## Legt Turmtyp und Startstufe fest und übernimmt die Werte aus GameData.
func configure(type: String) -> void:
	if not GameData.is_tower_type(type):
		return
	tower_type = type
	level = 1
	progress = TowerProgress.new(tower_type)
	aura_mods = {}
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
	_apply_level_stats()
	spent = int(GameData.tower(type)["cost"])
	if _visual != null:
		_visual.build(tower_type, level)
	_head = _visual.get_head() if _visual != null else null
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


## Neuberechnung der Kampfwerte aus Basiswerten + eigenen Skill-Mods + Auren.
## Ohne Fähigkeiten sind alle Werte identisch mit GameData.tower_stats().
## Den Lichtschwertwurf der Jedi schaltet der Skill Tree frei (unlock_throw).
## Wird nur bei Freischalten, Zurücksetzen und Aura-Änderungen aufgerufen, nie pro Frame.
func _recompute_stats() -> void:
	if tower_type.is_empty():
		return
	var base: Dictionary = GameData.tower_stats(tower_type, 1)
	stats = base.duplicate()
	_mods = _compute_mods()
	var dmg_pct := float(_mods.get("damage_pct", 0.0))
	var rate_pct := float(_mods.get("fire_rate_pct", 0.0))
	var range_pct := float(_mods.get("range_pct", 0.0))
	var splash_pct := float(_mods.get("splash_pct", 0.0))
	var ion_pct := float(_mods.get("ion_pct", 0.0))
	stats["damage"] = float(base["damage"]) * (1.0 + dmg_pct)
	stats["fire_rate"] = float(base["fire_rate"]) * (1.0 + rate_pct)
	if bool(base.get("melee", false)):
		var melee_range := float(base.get("melee_range", 0.0)) * (1.0 + range_pct)
		stats["melee_range"] = melee_range
		stats["min_range"] = melee_range
		if get_mod("unlock_throw", 0.0) >= 0.5:
			# Freigeschalteter Lichtschwertwurf: neue Attacke auf Wurfreichweite.
			stats["sabre_throw"] = true
			stats["weapon_kind"] = "sabre"
			stats["range"] = float(base.get("throw_range", 0.0)) * (1.0 + range_pct)
			stats["splash"] = float(base.get("throw_splash", 0.0)) * (1.0 + splash_pct)
		else:
			stats["sabre_throw"] = false
			stats["weapon_kind"] = "melee"
			stats["range"] = melee_range
			stats["splash"] = 0.0
	else:
		stats["range"] = float(base["range"]) * (1.0 + range_pct)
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


func get_aura_radius() -> float:
	return float(_mods.get("aura_radius", 0.0))


## Anzahl Blasterschüsse je Salve inkl. Skill-Zusatzschüsse (501st: Doppelschütze,
## Veteranen-Trupp usw.). Basis ist immer 1 Schuss; es gibt keine Ausbau-Stufen mehr.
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
	_visual.build(tower_type, want)
	_head = _visual.get_head()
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
## Wird nur bei Freischalten/Zurücksetzen/Upgrade/Aura-Änderung aufgerufen.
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
		if unlocked_count > 0:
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
	_visual = TowerVisual.new()
	_visual.name = "Visual"
	add_child(_visual)
	_visual.build(tower_type if not tower_type.is_empty() else "clone_trooper", level)
	_visual.set_attack_period(1.0 / maxf(fire_rate, 0.001))
	_head = _visual.get_head()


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
		if _attack_cooldown <= 0.0:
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
				# Klon-Soldat: 1 Blasterschuss je Salve plus Skill-Zusatzschüsse
				# (Doppelschütze, Doppelsalve, Elite der Republik), jeweils aus dem Lauf.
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


## Schaden dieses Angriffs inkl. Volltreffer, Wut- und Rauschstapeln (Panzerung und
## Zielmarkierung kommen später im Trefferpfad dazu).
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


# --- Abfragen (auch für HUD und Tests) ----------------------------------------

func get_type() -> String:
	return tower_type


func get_level() -> int:
	return level


func get_visual() -> TowerVisual:
	return _visual


func get_visual_head() -> Node3D:
	return _head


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
