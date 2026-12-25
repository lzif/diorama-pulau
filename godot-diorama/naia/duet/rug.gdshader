shader_type spatial;
render_mode unshaded, cull_disabled;

float shade(vec2 p, vec2 foot) {
	vec2 d = (p-foot)/vec2(.078,.154);
	return .66*exp(-dot(d,d));
}

void fragment() {
	vec2 p = UV*2.-1.;
	float r = length(p);
	if (r>1.) discard;
	float petals = cos(24.*atan(p.y,p.x));
	float edge = min(abs(r-.95),abs(r-.87-.018*petals));
	vec3 base = mix(vec3(.096,.035,.077),vec3(.225,.066,.103),1.-smoothstep(.35,.91,r));
	base += vec3(.44,.21,.08)*(1.-smoothstep(.003,.011,edge));
	base *= .58+.42*smoothstep(.0,.68,r);
	vec2 m = p*.87-vec2(0.,.08);
	base *= 1.-shade(m, vec2(.14,.217))-shade(m, vec2(-.14,.135));
	base *= 1.-shade(m, vec2(.24,-.267))-shade(m, vec2(-.15,-.179));
	ALBEDO = base;
}
