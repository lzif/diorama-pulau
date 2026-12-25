instance uniform float drift : instance_index(1) = 0.0;
uniform int motion = 0;

vec3 displace(vec3 p, vec2 uv) {
	if (motion == 1) {
		float k = smoothstep(.42, 1., uv.y) * drift;
		p.x += .0048 * k;
		p.z -= .003 * k;
	} else if (motion == 2) {
		float k = smoothstep(0., 1., uv.y) * drift;
		p.x += .014 * k;
		p.z += .006 * k;
	}
	return p;
}
