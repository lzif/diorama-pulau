shader_type spatial;
render_mode unshaded, cull_disabled;

uniform bool kirana;
uniform bool covered;
uniform int region;

// Only the duet sets these on Digits and Forearms. UV.y is the bind
// pattern coordinate (1 unit = 1.56 / 664 m), shared by both fits.
uniform float left_curl;
uniform float right_curl;
uniform float left_knuckle;
uniform float right_knuckle;
uniform vec3 left_axis;
uniform vec3 right_axis;
uniform vec3 left_down;
uniform vec3 right_down;
uniform vec4 left_elbow;
uniform vec4 right_elbow;

void vertex() {
	bool is_left = UV.x > 0.;
	vec4 elbow = is_left ? left_elbow : right_elbow;
	if (elbow.w > 0. && abs(UV.y-230.) < 23.) {
		// Restore some of the volume lost to linear skinning at flexion.
		vec3 radial = VERTEX-elbow.xyz;
		float w = (1.-smoothstep(2.,23.,abs(UV.y-230.)))*elbow.w*.46;
		vec3 dir = normalize(radial+NORMAL*.008);
		VERTEX += dir*max(0.,.032-length(radial))*w;
		NORMAL = normalize(mix(NORMAL,dir,w*.68));
	}
	float curl = is_left ? left_curl : right_curl;
	if (curl > 0. && UV.y > 372.) {
		vec3 outwards = is_left ? left_axis : right_axis;
		vec3 down = is_left ? left_down : right_down;
		vec3 across = cross(down,outwards)*(is_left ? 1. : -1.);
		// Measure across the posed palm. Index leads, little finger curls
		// further. Let the pads and nails travel together past the last joint.
		float lateral = dot(VERTEX,across)-(is_left ? left_knuckle : right_knuckle);
		float digit = clamp(-lateral/.018, -1.,2.);
		float bend = curl*(.84+.31*digit);
		float u = clamp((UV.y-372.)/31.,0.,1.);
		float angle = bend*u;
		float radius = .07283/bend;
		float c = cos(angle);
		float s = sin(angle);
		VERTEX += radius*((s-angle)*down+(c-1.)*outwards);
		VERTEX += across*digit*.0016*u;
		float x = dot(NORMAL,outwards);
		float y = dot(NORMAL,down);
		NORMAL += ((c-1.)*x-s*y)*outwards + ((c-1.)*y+s*x)*down;
	}
}

float gaussian(float v) {
	return exp(-v*v);
}

vec3 fabric(vec2 uv, float light, float shine, float rim) {
	vec3 base = kirana ? vec3(.185,.174,.26) : vec3(.095,.305,.37);
	vec3 trim = kirana ? vec3(.19,.71,.72) : vec3(.95,.83,.72);
	float edge = min(uv.y,1.-uv.y);
	float line = min(abs(uv.y-.10),abs(uv.y-.89));
	if (region==3) {
		float aa = max(.003,fwidth(uv.y)*.55);
		float scallop = .065+.016*cos(75.*uv.x);
		float stitch = 1.-smoothstep(.007,.007+aa,abs(edge-scallop));
		base = mix(base,trim,.77*stitch);
		base = mix(base,trim,1.-smoothstep(.026,.026+aa,edge));
		base = mix(base,vec3(.99,.78,.51),.83*(1.-smoothstep(.006,.006+aa,line)));
		float clasp = abs(uv.x)*17.+abs(uv.y-.51)*5.;
		base = mix(base,vec3(.98,.77,.48),1.-smoothstep(.87,1.,clasp));
	} else {
		base = mix(base,trim,.72*(1.-smoothstep(.08,.19,min(uv.x,1.-uv.x))));
	}
	return base*(.63+.42*smoothstep(-.4,.51,light))+.11*pow(shine,23.)+.055*pow(1.-rim,3.);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float d = dot(n,normalize(vec3(-.5,.59,.78)));
	float rim = clamp(abs(dot(n,VIEW)),0.,1.);
	float shine = clamp(dot(n,normalize(vec3(-.36,.41,.88))),0.,1.);
	float x = abs(UV.x);
	float y = UV.y;
	vec3 col = kirana ? vec3(.996,.853,.749) : vec3(1.,.851,.804);
	if (region>=3) {
		col = fabric(UV,d,shine,rim);
	} else if (region==2) {
		col = mix(vec3(.74,.37,.38),vec3(1.,.817,.764),smoothstep(-.45,.54,d))+.035*pow(shine,6.);
	} else {
		vec3 blush = kirana ? vec3(.88,.464,.387) : vec3(.966,.426,.463);
		float shade = 0.;
		if (region==0) {
			float front = 1.-smoothstep(41.,89.,x);
			float back = 1.-front;
			float a = min(x,160.-x);
			shade += .21*back*gaussian(a/3.5)*gaussian((y-195.)/49.);
			shade += .34*back*gaussian((y-353.+.008*a*a)/3.3)*gaussian((a-25.)/18.);
			shade += .18*front*gaussian((y-340.+.87*x)/3.9)*gaussian((x-21.)/11.);
			shade += .10*front*gaussian((x-15.)/4.5)*gaussian((y-237.)/24.);
			// Rest-space distances follow the deformation of the skin.
			float r = length(vec2((x-21.8)*1.05,y-176.5));
			float areola = 1.-smoothstep(5.15,6.12,r);
			col = mix(col,blush,.24*gaussian(r/10.));
			col = mix(col,blush*.90,areola*.83);
			col = mix(col,blush*.76,1.-smoothstep(1.38,1.96,r));
			shade += .24*gaussian((y-201.+.014*(x-20.)*(x-20.))/5.3)*gaussian((x-20.)/19.)*front;
			shade += .93*gaussian(x/1.26)*gaussian((y-250.)/3.);
			shade += .18*gaussian(x/2.)*gaussian((y-234.)/14.);
			shade += .82*(1.-smoothstep(103.,127.,y));
			shade += .53*gaussian((x-160.)/3.)*gaussian((y-333.)/23.)*(1.-smoothstep(348.,355.,y));
			float folds = smoothstep(329.,338.,y)*(1.-smoothstep(349.,355.,y));
			float width = .75+1.69*gaussian((y-342.)/6.);
			col = mix(col,blush,.44*folds*gaussian(x/6.2));
			shade += .38*folds*gaussian((x-width-.66)/.71);
			col += vec3(.08,.063,.046)*folds*gaussian((x-width-2.4)/1.37);
			col += vec3(.14,.08,.058)*gaussian(x/1.03)*gaussian((y-338.)/1.65);
			col = mix(col,blush*.83,.68*folds*gaussian(x/width));
			shade += .69*folds*gaussian(x/(.55*width));
			if (covered) {
				if (!kirana && y>139.) discard;
				shade += .54*gaussian((y-223.)/6.);
			}
		} else {
			float warm = .24*gaussian((y-491.)/15.)+.12*gaussian((y-232.)/12.);
			warm += .15*gaussian((y-374.)/19.)*smoothstep(83.,110.,x);
			warm += .17*gaussian((y-727.)/6.4);
			shade += .09*gaussian((y-368.)/4.2)*smoothstep(85.,105.,x);
			shade += .25*gaussian((y-731.)/1.55);
			col = mix(col,blush,warm);
			if (covered && kirana && x>83. && y>285.) discard;
			if (covered && kirana && x<85.) shade += .57*gaussian((y-371.)/21.);
		}
		// Broad diffuse key with warm bounce on the unlit planes.
		vec3 shadow = kirana ? vec3(.746,.546,.524) : vec3(.81,.542,.545);
		float diffuse = smoothstep(-.72,.97,d);
		col *= mix(shadow,vec3(1.),diffuse);
		col *= mix(vec3(1.),vec3(.68,.444,.406),min(1.,shade));
		col *= mix(vec3(.78,.57,.52),vec3(1.),smoothstep(0.,.33,rim));
	}
	ALBEDO = pow(clamp((col+.055)/1.055,vec3(0.),vec3(1.)),vec3(2.4));
}
