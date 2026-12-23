shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
#include "res://naia/kirana/motion.gdshaderinc"
uniform float width;
uniform vec4 ink : source_color;

void vertex() {
	VERTEX = displace(VERTEX, UV) + width * NORMAL;
}

void fragment() {
	ALBEDO = ink.rgb;
}
