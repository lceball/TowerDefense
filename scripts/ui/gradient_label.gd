class_name GradientLabel
extends Label
## Label mit vertikalem Farbverlauf in der Schrift (CSS: background-clip: text).
## Wird für den großen "BASE"-Titel im Hauptmenü benutzt. Der Verlauf läuft über
## die Tintenfläche der Glyphen (ink_top bis ink_top + ink_height).

const SHADER_CODE := """shader_type canvas_item;
uniform vec4 color_top : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 color_mid : source_color = vec4(0.812, 0.906, 0.984, 1.0);
uniform vec4 color_bottom : source_color = vec4(0.525, 0.725, 0.886, 1.0);
uniform float mid_stop = 0.48;
uniform float ink_top = 0.0;
uniform float gradient_height = 120.0;
varying vec2 local_pos;
void vertex() {
	local_pos = VERTEX.xy;
}
void fragment() {
	float t = clamp((local_pos.y - ink_top) / max(gradient_height, 1.0), 0.0, 1.0);
	vec3 grad = t < mid_stop
		? mix(color_top.rgb, color_mid.rgb, t / mid_stop)
		: mix(color_mid.rgb, color_bottom.rgb, (t - mid_stop) / max(1.0 - mid_stop, 0.001));
	// Langsamer Glanz, der schraeg ueber die Schrift wandert.
	float wave = fract(local_pos.x * 0.003 + local_pos.y * 0.007 - TIME * 0.16);
	float sweep = smoothstep(0.54, 0.62, wave) * (1.0 - smoothstep(0.62, 0.70, wave));
	grad += vec3(0.55, 0.72, 0.92) * sweep * 0.35;
	// Dezentes Atmen der Helligkeit.
	grad *= 0.96 + 0.04 * sin(TIME * 1.3);
	COLOR.rgb = grad;
}
"""

static var _shader: Shader = null

var color_top: Color = Color("#ffffff")
var color_mid: Color = Color("#cfe7fb")
var color_bottom: Color = Color("#86b9e2"):
	set(value):
		color_bottom = value
		_update_material()
var mid_stop: float = 0.48
var ink_top: float = 0.0
var ink_height: float = 0.0
var gradient_height: float = 120.0

var _material: ShaderMaterial = null


func _init() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	_material = ShaderMaterial.new()
	_material.shader = _shader
	material = _material


func _ready() -> void:
	resized.connect(_update_material)
	_update_material()


## Setzt die drei Verlaufsfarben und die Zwischenstufe (CSS: 8 %, 48 %, 100 %).
func set_gradient(top: Color, mid: Color, bottom: Color, stop: float = 0.48) -> void:
	color_top = top
	color_mid = mid
	color_bottom = bottom
	mid_stop = stop
	_update_material()


## Legt fest, wo im Label die Tintenfläche der Glyphen beginnt und wie hoch sie ist.
func set_ink(top_px: float, height_px: float) -> void:
	ink_top = top_px
	ink_height = height_px
	_update_material()


func _update_material() -> void:
	if _material == null:
		return
	_material.set_shader_parameter("color_top", color_top)
	_material.set_shader_parameter("color_mid", color_mid)
	_material.set_shader_parameter("color_bottom", color_bottom)
	_material.set_shader_parameter("mid_stop", mid_stop)
	_material.set_shader_parameter("ink_top", ink_top)
	var height := ink_height if ink_height > 0.0 else maxf(size.y, 1.0)
	if height <= 0.0:
		height = float(get_theme_font_size("font_size"))
	_material.set_shader_parameter("gradient_height", height)
