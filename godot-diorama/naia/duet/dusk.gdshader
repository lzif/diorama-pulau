shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never, cull_disabled;

void vertex() {
	POSITION = vec4(VERTEX.xy, 0.00001, 1.0);
}

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(17.3,91.7)))*3621.58);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	uv.x *= VIEWPORT_SIZE.x/VIEWPORT_SIZE.y;
	vec3 sky = mix(vec3(.023,.024,.073), vec3(.22,.089,.17), smoothstep(.03,.65,uv.y));
	float glow = exp(-5.*abs(uv.y-.49));
	sky += glow*vec3(.34,.122,.049);
	float ridge = .52+.028*sin(uv.x*13.)+.017*sin(uv.x*24.);
	sky = mix(sky,vec3(.101,.047,.116),smoothstep(ridge-.01,ridge+.01,uv.y));
	sky = mix(sky,vec3(.026,.047,.092),smoothstep(.56,.65,uv.y));
	for(int i=0; i<2; i++){
		vec2 p = uv*(i==0 ? 13. : 7.);
		float n = hash(floor(p));
		vec2 center = vec2(.18+.64*n,.5+.26*sin(n*87.));
		float r = length(fract(p)-center);
		float spark = .019+.046*n*n;
		sky += vec3(.86,.55,.22)*(.6*(1.-smoothstep(0.,spark*1.6,r))+.2*exp(-13.*r))*step(.54,n);
	}
	ALBEDO = sky * (1.-.37*pow(abs(SCREEN_UV.x-.5)*2.,2.));
}
