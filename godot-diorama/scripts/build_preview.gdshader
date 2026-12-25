shader_type spatial;
render_mode unshaded;
uniform vec4 tint : source_color;

void fragment() {
	// Pertahankan perbedaan sirap, ambang, kaca dan dinding. Tulis
	// kedalaman agar permukaan belakang tidak menimpa detail fasad.
	float light = clamp(dot(NORMAL, normalize(vec3(-0.4, 0.8, 0.5))), 0.0, 1.0);
	float value = dot(COLOR.rgb, vec3(0.30, 0.58, 0.12));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 paint = mix(COLOR.rgb * COLOR.rgb, tint.rgb * (0.09 + value * value * 1.65), 0.65);
	ALBEDO = paint * (0.65 + light * 0.7) + tint.rgb * (0.10 + rim * 0.48);
}
