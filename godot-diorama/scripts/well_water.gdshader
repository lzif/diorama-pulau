shader_type spatial;
uniform float pump_on = 0.0;
varying vec2 point;
void vertex(){
	point = VERTEX.xz;
	VERTEX.y += sin(TIME * 3.5 + 8.0 * VERTEX.x) * 0.008;
}
void fragment(){
	float d = length(point - vec2(0.463, 0.1));
	float wave = sin(d*22.0 - TIME*3.75 + sin(point.y*9.0 + TIME)*0.3);
	float glint = smoothstep(0.9, 1.0, wave) * (1.0 - smoothstep(0.2, 1.2, d));
	vec3 water = mix(vec3(0.015,0.23,0.29), vec3(0.4,0.88,0.94), glint);
	// Satu riak lebar dari arah pipa saat pompa hidup. Pusatnya di
	// dalam air karena ujung pipa berada di luar radius permukaan.
	float pd = length(point - vec2(0.55, 0.32));
	float ring = sin(pd*15.0 - TIME*5.4);
	float machine = smoothstep(0.72, 0.98, ring);
	machine *= 1.0 - smoothstep(0.18, 0.92, pd);
	machine *= 1.0 - smoothstep(0.78, 0.90, length(point));
	water = mix(water, vec3(0.78,0.98,0.96), machine * pump_on * 0.72);
	ALBEDO = water;
	EMISSION = water * (0.22 + machine * pump_on * 0.20);
	ROUGHNESS = 0.32;
}
