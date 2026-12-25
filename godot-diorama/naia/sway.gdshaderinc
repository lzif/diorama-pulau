instance uniform float drift : instance_index(1) = 0.;
instance uniform float clearance : instance_index(4) = 0.;
instance uniform float tuck : instance_index(5) = 0.;
vec3 sway(vec3 local) {
	float loose = 1.-smoothstep(1.01,1.53,local.y);
	local.x += loose * drift * (.017 + .006*sin(local.x*36.));
	local.z -= loose * .009 * drift;
	local.z += clearance * (1.-smoothstep(1.30,1.43,local.y));
	local.y += tuck * (1.-smoothstep(1.22,1.43,local.y));
	return local;
}
