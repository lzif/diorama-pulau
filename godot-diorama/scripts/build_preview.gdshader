shader_type spatial;
render_mode unshaded, depth_prepass_alpha;
uniform vec4 tint : source_color;

void fragment() {
	float light = clamp(dot(NORMAL, normalize(vec3(-0.4, 0.8, 0.5))), 0.0, 1.0);
	ALBEDO = tint.rgb * (0.42 + light * 0.45 + COLOR.r * 0.55) + vec3(COLOR.r * 0.12);
	ALPHA = tint.a;
}
