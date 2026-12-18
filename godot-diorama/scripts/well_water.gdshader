shader_type spatial;
varying vec2 point;
void vertex(){
	point = VERTEX.xz;
	VERTEX.y += sin(TIME * 3.5 + 8.0 * VERTEX.x) * 0.008;
}
void fragment(){
	float d = length(point - vec2(0.463, 0.1));
	float wave = sin(d*22.0 - TIME*3.75 + sin(point.y*9.0 + TIME)*0.3);
	float glint = smoothstep(0.9, 1.0, wave) * (1.0 - smoothstep(0.2, 1.2, d));
	ALBEDO = mix(vec3(0.015,0.23,0.29), vec3(0.4,0.88,0.94), glint);
	EMISSION = ALBEDO * 0.22;
	ROUGHNESS = 0.32;
}
