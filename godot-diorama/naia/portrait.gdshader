shader_type spatial;
render_mode ambient_light_disabled, cull_disabled;

uniform int region;
instance uniform vec2 wrap_lift : instance_index(6) = vec2(0.);
instance uniform float surprise : instance_index(3) = 0.;
instance uniform float blink : instance_index(0) = 0.0;
#include "res://naia/sway.gdshaderinc"
instance uniform float gaze : instance_index(2) = 0.;
uniform vec3 dye;
uniform vec4 lowlight : source_color = vec4(.875,.60,.42,1.);
uniform vec3 iris_color = vec3(.39,.81,1.);
varying vec3 local;

void vertex() {
	local = VERTEX;
	if (wrap_lift.x > 0.) {
		// Gather the lower folds as the hips sink, keeping the waistband fixed.
		float fold = smoothstep(.015, .37, wrap_lift.y-local.y);
		VERTEX.y += wrap_lift.x * fold;
	} else if (region == 4) {
		VERTEX = sway(local);
	} else if (region == 6) {
		float loose = 1.-smoothstep(.94,1.31,local.y);
		VERTEX.x += loose * .014 * drift;
		VERTEX.z += loose * (.009+.005*drift);
	}
}

float spot(vec2 p, float r) {
	return 1.0 - smoothstep(r - 0.025, r + 0.025, length(p));
}

vec3 iris(vec2 p) {
	float r = length(p);
	vec3 base = mix(vec3(.93,.89,.95),vec3(.55,.42,.55),smoothstep(.2,.85,p.y));
	vec3 sea = mix(vec3(.028,.048,.133), iris_color, smoothstep(-.36,.68,-p.y));
	sea += .17 * smoothstep(.65,.88,-p.y);
	sea = mix(sea, vec3(.062,.039,.096), smoothstep(.76,.97,r));
	sea = mix(sea, vec3(.023,.013,.05), spot(p*vec2(1.28,1.),.445));
	sea += vec3(.22,.32,.35) * spot(p-vec2(.39,-.43),.107);
	vec3 color = mix(base,sea,spot(p,1.));
	color = mix(color,vec3(1.),spot(p-vec2(-.43,.21),.177));
	return mix(color,vec3(1.),spot(p-vec2(-.14,.36),.059));
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float d = dot(n,normalize(vec3(-.55,.66,.75)));
	vec3 col = dye;
	if (region == 1 || region == 2) {
		float edge = region == 1 ? smoothstep(-.24,.16,d) : smoothstep(-.13,.063,d);
		col *= mix(vec3(.959,.704,.696),vec3(1.),edge);
		if (region == 1) {
			vec2 q = vec2(abs(UV.x),1.-UV.y);
			vec2 dist = (q - vec2(.464,-.232))/vec2(.215,.128);
			col = mix(col,vec3(1.,.33,.37),.36 * exp(-dot(dist,dist)));
			col *= mix(vec3(.97,.716,.694),vec3(1.),smoothstep(-.03,.21,.41-q.y));
			// Soft colour in the lower nose plane, confined to the bridge.
			vec2 nose = (q-vec2(.012,-.416)) / vec2(.069,.052);
			col = mix(col,vec3(.953,.434,.41),.34*exp(-dot(nose,nose)));
			// Soften the transition where the jaw overlaps the neck.
			float rim = 1. - smoothstep(.04,.19,abs(dot(n,VIEW)));
			col = mix(col,vec3(.36,.105,.089),.43*rim*smoothstep(.45,.66,-q.y));
		} else {
			float knee = length(vec2((abs(local.x)-.078)*26.,(local.y-.467)*24.));
			col = mix(col,vec3(.965,.366,.382),.266*exp(-knee*knee));
			col *= mix(vec3(1.),vec3(.94,.664,.65), smoothstep(.527,.646,local.y)*(1.-smoothstep(.68,.77,local.y)));
			float chin = smoothstep(1.423,1.428,local.y-min(abs(local.x),.04)*.47) * (1.-smoothstep(.036,.063,abs(local.x)));
			col *= mix(vec3(1.), vec3(.859,.52,.526),chin);
		}
	} else if (region == 3) {
		// Same closed-lid curve as build.py, in iris radii.
		float x = UV.x;
		float sign_x = local.x < 0.0 ? -1.0 : 1.0;
		float u = clamp((x * sign_x * .111 + .37 - .143) / .509,0.,1.);
		float closed = (-.058 + .107*u - .055*pow(max(0.,sin(PI*u)),.76))/.118;
		col = iris(vec2(x-gaze,mix((1.-UV.y)*(1.+.41*surprise),closed,blink)));
	} else if (region == 8 && surprise>.5) {
		float tongue = 1.-smoothstep(.31,.39,length(vec2(.32*UV.x,UV.y-1.074)));
		col = mix(vec3(.054,.014,.034), vec3(.54,.102,.119), tongue);
	} else if (region == 9) {
		// Keep the highlight attached to the lower lip through every morph.
		vec2 gloss = (UV - vec2(0.,.64)) / vec2(.25,.078);
		float shine = 1. - smoothstep(.55, 1.1, length(gloss));
		col = mix(col, vec3(1.,.90,.84), .78 * shine);
		col *= mix(vec3(1.), vec3(.98,.78,.77), smoothstep(.74,1.,UV.y));
	} else if (region == 5 || region == 6 || region == 7) {
		if (region == 7) {
			float v = 1. - UV.y - abs(sin(UV.x*2.*PI))*.124;
			float aa = max(.002,fwidth(v)*.66);
			float stitch = min(abs(v-.695),abs(v-.65));
			col *= mix(1.,.42,smoothstep(.69,.70,v));
			col = mix(col,vec3(.94,.593,.221),1.-smoothstep(.006-aa,.006+aa,stitch));
		}
		col *= .72 + .18*smoothstep(-.22,-.14,d) + .14*smoothstep(.45,.5,d);
		col += .046*pow(max(0.,dot(n,normalize(vec3(-.34,.42,.84)))),22.);
	} else if (region == 4) {
		float across = abs(UV.x-.5);
		vec3 tint = mix(vec3(.565,.272,.131), vec3(.96,.717,.526),smoothstep(.11,.14,d));
		tint = mix(tint,vec3(1.),smoothstep(.52,.56,d));
		// Shading across the curved sections of each lock.
		float ridge = .57 + .09*sin(11.*UV.y);
		tint *= mix(vec3(1.),vec3(.89,.703,.525),1.-smoothstep(.32,.54,d));
		tint *= mix(vec3(1.),vec3(.90,.814,.714),smoothstep(ridge,ridge+.018,UV.x));
		float arc = local.y + .003*cos(27.*UV.x) + .11*abs(local.x);
		float gleam = 1.-smoothstep(.005,.009,abs(arc-1.641));
		gleam *= smoothstep(.18,.8,d) * (1.-smoothstep(.15,.211,across));
		float side = smoothstep(.10,.187,across);
		col *= mix(tint,tint*vec3(.925,.82,.775),side*.62);
		col = mix(col,lowlight.rgb,.33*(1.-smoothstep(.1,.37,d)));
		col = mix(col,vec3(1.),(.17+.35*dye.g)*gleam*smoothstep(.2,.54,d));
		col = mix(col,vec3(.298,.114,.086),.72*smoothstep(.884,.973,1.-abs(dot(n,VIEW))));
	}
	// Illustrated fill keeps the iris readable under a directional shadow.
	ALBEDO = col;
	EMISSION = col * .28;
}


void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float k = smoothstep(-.26,.08,dot(NORMAL, LIGHT));
		vec3 warm = mix(vec3(.87,.66,.60),vec3(1.),k);
		vec3 light_color = mix(vec3(1.),LIGHT_COLOR / PI,.51);
		// Keep cream highlights and blush distinct in warm, bright sunlight.
		float warmth = smoothstep(.04,.40,(LIGHT_COLOR.r-LIGHT_COLOR.b)/PI);
		float gain = region == 4 ? .61 : .816;
		DIFFUSE_LIGHT += warm * light_color * mix(.71,1.,ATTENUATION) * .72 * mix(1.,gain,warmth);
	}
}
