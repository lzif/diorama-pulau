shader_type canvas_item;
uniform float ground=.414;
uniform bool floor_visible = true;
void fragment() {
	vec2 p = UV-.5;
	p.x *= SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x;
	vec3 sky = mix(vec3(.77,.57,.55),vec3(1.,.91,.813),smoothstep(-.65,.52,p.y));
	sky += .073 * (1.-smoothstep(.12,.7,length(p+vec2(.16,.12))));
	float arc = length(p+vec2(0.,.01));
	sky += (1.-smoothstep(.001,.003,abs(arc-.375)))*.093;
	sky += (1.-smoothstep(.0006,.002,abs(arc-.389)))*.06;
	if (floor_visible) {
		vec2 q = (p-vec2(0.,ground))*vec2(5.5,42.);
		sky -= vec3(.19,.23,.21)*exp(-dot(q,q));
	}
	COLOR = vec4(sky,1.);
}
