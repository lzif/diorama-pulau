shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

uniform vec3 line : source_color;
uniform float thickness = 0.00065;

void vertex() {
	VERTEX += NORMAL * thickness;
}

void fragment() {
	ALBEDO = line;
}
