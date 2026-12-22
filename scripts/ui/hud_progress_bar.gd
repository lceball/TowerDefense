class_name HudProgressBar
extends Control
## Schlanker Fortschrittsbalken mit horizontalem Farbverlauf
## (CSS: #waveBar mit #58c7ff -> #8be28b, Boss-Leiste mit Orange -> Rot).

var progress: float = 0.0:
	get:
		return _progress
	set(value):
		var clamped := clampf(value, 0.0, 1.0)
		if not is_equal_approx(clamped, _progress):
			_progress = clamped
			queue_redraw()

var bg_color: Color = UIStyle.WAVE_BAR_BG
var gradient_colors: Array[Color] = [UIStyle.WAVE_BAR_START, UIStyle.WAVE_BAR_END]
var corner_radius: float = 3.0

var _progress: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0.0, 5.0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	_fill_rounded(Rect2(Vector2.ZERO, size), bg_color, minf(corner_radius, size.y * 0.5), false)
	if _progress <= 0.0:
		return
	var width := size.x * _progress
	if width <= 0.1:
		return
	_fill_rounded(Rect2(0.0, 0.0, width, size.y), Color.WHITE, minf(corner_radius, width * 0.5), true)


func _fill_rounded(rect: Rect2, base_color: Color, radius: float, gradient: bool) -> void:
	var points := GlassStyleBox._rounded_rect(rect, radius)
	var colors := PackedColorArray()
	colors.resize(points.size())
	for i in points.size():
		colors[i] = _gradient_at(points[i].x / maxf(size.x, 1.0)) if gradient else base_color
	draw_polygon(points, colors)


func _gradient_at(t: float) -> Color:
	if gradient_colors.is_empty():
		return Color.WHITE
	if gradient_colors.size() == 1:
		return gradient_colors[0]
	var pos := clampf(t, 0.0, 1.0) * float(gradient_colors.size() - 1)
	var index := mini(int(floor(pos)), gradient_colors.size() - 2)
	return gradient_colors[index].lerp(gradient_colors[index + 1], pos - float(index))
