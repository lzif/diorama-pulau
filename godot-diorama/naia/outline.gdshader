shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

#include "res://naia/sway.gdshaderinc"
uniform bool hair = false;
uniform vec3 line : source_color;
uniform float thickness = 0.00065;

void vertex() {
	if (hair) VERTEX = sway(VERTEX);
	VERTEX += NORMAL * thickness;
}

void fragment() {
	ALBEDO = line;
}
