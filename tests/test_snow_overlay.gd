extends TestCase
## Tests für die Schneefall-Ebene vor der Szene.

var _overlay: SnowOverlay
var _settings: GameSettings


func before_each() -> void:
	_settings = GameSettings.new()
	_settings.data = GameSettings.defaults()
	_overlay = SnowOverlay.new()
	root.add_child(_overlay)


func after_each() -> void:
	root.remove_child(_overlay)
	_overlay.free()


func test_bind_uses_settings_and_default_count() -> void:
	_overlay.bind(_settings)
	check_eq(_overlay.get_flake_count(), 130, "Normal entspricht 130 Flocken wie im Original")
	check(_overlay.visible)


func test_snow_off_hides_overlay() -> void:
	_settings.data["graphics"]["quality"] = "custom"
	_settings.data["graphics"]["snow"] = "off"
	_overlay.bind(_settings)
	check_eq(_overlay.get_flake_count(), 0)
	check(not _overlay.visible)


func test_snow_levels_and_quality_factor() -> void:
	_overlay.bind(_settings)
	# Einzeloptionen gelten bei Benutzerdefiniert.
	_settings.data["graphics"]["quality"] = "custom"
	_settings.data["graphics"]["snow"] = "low"
	_overlay.refresh()
	check_eq(_overlay.get_flake_count(), 55)
	_settings.data["graphics"]["snow"] = "high"
	_overlay.refresh()
	check_eq(_overlay.get_flake_count(), 220)
	_settings.data["graphics"]["env_detail"] = "low"
	_overlay.refresh()
	check_eq(_overlay.get_flake_count(), 121, "Umgebungsdetail Niedrig skaliert das Overlay auf 55 %")
	_settings.data["graphics"]["env_detail"] = "medium"
	_settings.data["graphics"]["snow"] = "normal"
	_overlay.refresh()
	check_eq(_overlay.get_flake_count(), 104)
	_settings.data["graphics"]["env_detail"] = "low"
	_settings.data["graphics"]["snow"] = "off"
	_overlay.refresh()
	check_eq(_overlay.get_flake_count(), 0)
	check(not _overlay.visible)
	# Ein Profil ist maßgeblich, sobald es gewählt ist: Niedrig = wenig Schnee + wenig Detail.
	_settings.data["graphics"]["quality"] = "low"
	_settings.data["graphics"]["snow"] = "normal"
	_overlay.refresh()
	check_eq(_overlay.get_flake_count(), 30, "Profil Niedrig: 55 Flocken × Faktor 0,55")
	# Ausblenden ohne Einstellungsänderung (Weltraum-Hauptmenü).
	_settings.data["graphics"]["quality"] = "high"
	_overlay.refresh()
	check_eq(_overlay.get_flake_count(), 130)
	_overlay.set_space_suppressed(true)
	check(not _overlay.visible)
	_overlay.set_space_suppressed(false)
	check(_overlay.visible)


func test_overlay_ignores_mouse() -> void:
	check_eq(_overlay.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	check_eq(_overlay.process_mode, Node.PROCESS_MODE_ALWAYS)
