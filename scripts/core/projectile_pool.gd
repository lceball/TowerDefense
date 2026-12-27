class_name ProjectilePool
extends Node3D
## Besitzt einen NodePool von Projektilen. Türme erzeugen nie selbst Projektile; das Spiel
## leitet fire_requested über fire_typed() hierher. Meldet Treffer und Artillerie-Einschläge
## über Signale an das Spiel weiter (Schaden, Effekte, Abschusszuordnung).
## fire(origin, target, damage) bleibt als alte Schnittstelle für den Blasterbolzen erhalten.

signal projectile_hit(projectile: Projectile, target: Enemy, damage: float)
signal projectile_exploded(projectile: Projectile, position: Vector3)

@export var projectile_scene: PackedScene
@export var initial_size: int = 24
@export var projectile_speed: float = 26.0

var _pool: NodePool
var _projectiles_parent: Node3D

## Zentraler Schadensauflöser (Game), wird an jedes Projektil durchgereicht.
## Signatur: (enemy, base, ion_bonus, kind, armor_pierce, tower) -> angewandter Schaden.
var damage_resolver: Callable = Callable()


func _ready() -> void:
	_projectiles_parent = Node3D.new()
	_projectiles_parent.name = "Projectiles"
	add_child(_projectiles_parent)
	_pool = NodePool.new(_create_projectile, _projectiles_parent, initial_size)


## Alte Schnittstelle: zielsuchender Blasterbolzen mit der Pool-Geschwindigkeit.
func fire(origin: Vector3, target: Enemy, damage: float) -> Projectile:
	if _pool == null or target == null:
		return null
	var projectile := _pool.acquire() as Projectile
	projectile.damage_resolver = damage_resolver
	projectile.launch(origin, target, damage, projectile_speed)
	return projectile


## Typisierter Schuss: kind = "blaster" | "ion" | "sabre" (geworfenes Lichtschwert).
## options: speed, level, ion_bonus, slow, slow_duration, splash, land_pos, travel_time,
## armor_pierce, sabre_color, tower.
func fire_typed(origin: Vector3, target: Enemy, damage: float, options: Dictionary) -> Projectile:
	if _pool == null:
		return null
	var kind := str(options.get("kind", "blaster"))
	if kind != "sabre" and target == null:
		return null
	var projectile := _pool.acquire() as Projectile
	projectile.damage_resolver = damage_resolver
	projectile.launch_shot(origin, target, damage, projectile_speed, options)
	return projectile


func active_count() -> int:
	return _pool.active_count() if _pool != null else 0


func created_count() -> int:
	return _pool.created_count if _pool != null else 0


## Bricht alle aktiven Projektile ab und gibt sie in den Pool zurück.
func cancel_all() -> void:
	if _pool == null:
		return
	for node in _pool.active_nodes():
		var projectile := node as Projectile
		if projectile != null:
			projectile.cancel()


func _create_projectile() -> Node:
	var projectile := projectile_scene.instantiate() as Projectile
	projectile.expired.connect(_on_projectile_expired)
	projectile.hit.connect(_on_projectile_hit.bind(projectile))
	projectile.exploded.connect(_on_projectile_exploded)
	return projectile


func _on_projectile_hit(target: Enemy, damage: float, projectile: Projectile) -> void:
	projectile_hit.emit(projectile, target, damage)


func _on_projectile_exploded(projectile: Projectile, position: Vector3) -> void:
	projectile_exploded.emit(projectile, position)


func _on_projectile_expired(projectile: Projectile) -> void:
	_pool.release(projectile)
