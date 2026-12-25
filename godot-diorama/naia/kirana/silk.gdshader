shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://naia/kirana/motion.gdshaderinc"
instance uniform float blink : instance_index(0) = 0.;
instance uniform float gaze : instance_index(2) = 0.;
instance uniform float surprise : instance_index(3) = 0.;
uniform int region;
// Palette and painting operations in sRGB. Convert to linear at output.
uniform vec3 paint;
uniform vec3 tip;
varying vec3 point;

void vertex() {
	point = VERTEX;
	VERTEX = displace(VERTEX, UV);
}

float spot(vec2 p, float radius) {
	return 1. - smoothstep(radius-.032, radius+.032, length(p));
}

float soft(vec2 p) {
	return exp(-dot(p,p));
}

vec3 iris(vec2 p) {
	float r = length(p);
	vec3 white = mix(vec3(1.,.956,.926),vec3(.66,.518,.548),smoothstep(.07,.86,p.y));
	vec3 color = mix(paint,paint*vec3(.31,.18,.21),smoothstep(-.56,.54,p.y));
	color += vec3(.093,.099,.173)*spot(vec2(p.x*.57,p.y+.63),.24);
	color *= 1.-.19*spot(vec2(p.x,p.y-.1),.59);
	color += vec3(.064,.046,.039)*sin(atan(p.y,p.x)*24.)*smoothstep(.09,.85,-p.y);
	color = mix(color,vec3(.33,.175,.094),smoothstep(.76,.98,r));
	color = mix(color,vec3(.21,.105,.083),spot((p-vec2(0.,.1))*vec2(1.41,.94),.41));
	color = mix(white,color,spot(p,1.));
	color = mix(color,vec3(1.,.94,.843),spot(p-vec2(.41,-.45),.125));
	color = mix(color,vec3(1.),spot(p-vec2(-.39,.14),.145));
	return mix(color,vec3(1.),spot(p-vec2(-.19,.28),.066));
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float d = dot(n,normalize(vec3(-.49,.64,.76)));
	float rim = abs(dot(n,VIEW));
	float pearl = max(0.,dot(n,normalize(vec3(-.38,.39,.87))));
	vec3 col = paint;
	if (region==1) {
		vec2 p = vec2(abs(UV.x),UV.y);
		col *= mix(vec3(.975,.926,.896),vec3(1.),smoothstep(-.46,.32,d));
		float nose = soft((p-vec2(3.2,986.))/vec2(2.2,5.1))*smoothstep(-2.,-1.,-UV.x);
		col *= 1.-nose*vec3(.073,.162,.169);
		col = mix(col,vec3(.96,.514,.448),.117*soft((p-vec2(49.,965.))/vec2(26.,14.)));
		col = mix(col,vec3(.91,.482,.37),.17*soft((p-vec2(0.,989.))/vec2(7.,6.)));
		col += .093*soft((vec2(UV.x,p.y)-vec2(.8,978.))/vec2(1.3,6.));
		col *= mix(vec3(.94,.759,.68),vec3(1.),smoothstep(869.,941.,p.y));
		col = mix(col,vec3(.477,.25,.24),.53*(1.-smoothstep(.02,.17,rim)));
	} else if (region==2) {
		float side = point.x < 0. ? -1. : 1.;
		float u = clamp((UV.x*side*10.05+20.)/46.,0.,1.);
		float closed = (-6.2+10.5*u-5.7*pow(max(0.,sin(PI*u)),.74))/10.4;
		col = iris(vec2(UV.x-gaze,mix(UV.y*(1.+.42*surprise),closed,blink)));
	} else if (region==3) {
		col = mix(col,vec3(1.,.92,.87),.84*soft((UV-vec2(.0,.62))/vec2(.31,.123)));
	} else if (region==4 && surprise>.5) {
		col = mix(vec3(.3,.095,.127),vec3(.88,.432,.36),spot(vec2(.57*UV.x,UV.y-1.13),.455));
	} else if (region>=5 && region<=8) {
		float u = UV.x;
		float v = UV.y;
		float base = region==7 ? smoothstep(.29,.89,v+.1*sin(83.*point.x+137.*point.z)) : (region==6 ? .46*smoothstep(.66,1.,v) : 0.);
		vec3 hair = mix(paint,tip,base);
		float fiber = sin(u*95.+sin(v*8.))*.016 + sin(161.*u)*.009;
		float trace = .5+.5*sin(u*258.+2.*sin(v*5.));
		float stripe = .5+.5*cos(u*28.+v*2.);
		float illum = smoothstep(-.45,.56,d);
		col = hair*(.51+.57*illum+stripe*.054+fiber*2.+trace*.027);
		col *= 1.-.46*smoothstep(.1,.24,abs(u-.5));
		col *= 1.-.36*smoothstep(.63,.91,v)*(1.-base);
		col += vec3(.102,.104,.147) * pow(1.-rim,2.);
		float arc = (point.y-1.617)*229. - abs(point.x)*24. + point.z*4. + .31*sin(32.*u)+fiber*16.;
		float glint = exp(-arc*arc)*(.41+.29*stripe+fiber*13.+trace*.25);
		col += vec3(.234,.219,.283)*glint*smoothstep(-.16,.63,d);
		col += vec3(.045,.043,.063)*pow(pearl,18.);
		col += vec3(.075,.065,.085)*soft(vec2((u-.368)*96.,(v-.34)*4.));
		col *= 1.-.156*soft(vec2((u-.63)*95.,(v-.57)*4.));
		if (region==8) col *= .67;
		col = mix(col,vec3(.056,.047,.094),.91*(1.-smoothstep(.04,.27,rim)));
	} else if (region==20) {
		col *= .64+.39*smoothstep(-.29,.6,d);
		col += vec3(.34,.38,.49)*smoothstep(.87,.99,pearl)*(1.-smoothstep(.61,.78,UV.y));
		col += .18*soft(vec2((UV.y-.86)*28.,0.));
		col *= mix(.59,1.,smoothstep(.02,.48,rim));
	} else if (region==21) {
		col *= .6+.35*smoothstep(-.28,.6,d);
		col += vec3(.22,.234,.26)*soft(vec2((UV.y-.42)*4.5,0.));
		col += .14*pow(pearl,16.);
		col *= .71+.29*smoothstep(.02,.3,rim);
	} else if (region==22) {
		float ray = .5+.5*cos(UV.x*PI*16.);
		col *= .58+.44*ray+.22*smoothstep(.55,.88,UV.y);
		col += .12*pow(ray,8.);
	} else if (region==19) {
		float fold = UV.y+.14*sin(PI*UV.x);
		float gold = .48+.43*cos(17.*fold+.53)+.095*cos(34.*fold);
		col = mix(vec3(.54,.32,.18),vec3(1.,.88,.59),gold);
		col += .23*soft(vec2((fold-.42)*23.,(UV.x-.5)*2.));
		col += .08*pearl;
	} else if (region==9) {
		col *= .58 + .26*smoothstep(-.31,-.21,d) + .15*smoothstep(.1,.46,d);
		col += vec3(.255,.29,.352)*smoothstep(.81,.95,pearl);
		col += .126*smoothstep(.61,.74,n.y);
		col *= mix(.53,1.,smoothstep(.04,.36,rim));
	} else if (region==10) {
		float lobe = smoothstep(.3,.95,UV.y*sin(TAU*UV.x));
		col *= mix(vec3(.786,.477,.39),vec3(1.),smoothstep(.29,.84,UV.y));
		col *= 1.-.137*soft(vec2((UV.y-.69)*14.,0.))*(1.-lobe);
		col = mix(col,vec3(.97,.774,.68),.74*lobe);
	} else if (region==11 || region==18) {
		vec3 p = vec3(UV,point.z/.0023494);
		col *= mix(vec3(.831,.674,.65),vec3(1.),smoothstep(-.33,.37,d));
		col += vec3(.07,.083,.091)*pow(pearl,18.);
		col += .096*pow(pearl,128.);
		col = mix(col,vec3(.873,.457,.385),.29*soft((vec2(abs(p.x),p.y)-vec2(36.,492.))/vec2(19.,16.)));
		float waist = soft((p.xy-vec2(.0,250.))/vec2(1.13,3.4))*smoothstep(20.,24.,p.z);
		col *= 1.-.45*waist;
		float shade = region==18 ? (1.-smoothstep(221.,230.,p.y))*smoothstep(207.,221.,p.y) : 0.;
		shade += (1.-smoothstep(376.,401.,p.y))*smoothstep(341.,368.,p.y)*(1.-smoothstep(68.,78.,abs(p.x)));
		shade += (1.-smoothstep(104.,124.,p.y));
		col *= mix(vec3(1.),vec3(.88,.721,.657),shade);
		if (p.y<117.) {
			float neck = smoothstep(97.,111.,p.y+.39*p.x);
			col += vec3(.09,.153,.158)*neck*(1.-smoothstep(111.,117.,p.y));
		}
		col += vec3(.105,.113,.139)*(1.-smoothstep(0.,.31,rim));
		col *= mix(vec3(.66,.49,.44),vec3(1.),smoothstep(.0,.25,rim));
	} else if (region>=12 && region<=16) {
		vec3 shade = region==12 ? vec3(.49,.43,.55) : vec3(.721,.654,.65);
		col *= mix(shade,vec3(1.),.32*smoothstep(-.18,-.04,d)+.68*smoothstep(-.46,.74,d));
		col += .065*pow(pearl,13.);
		if (region==12 || region==15) {
			col += .134*pow(pearl,68.);
			col += .061*pow(1.-rim,2.);
		}
		if (region==14) {
			float wave = 17.*UV.x+19.*UV.y;
			float folds = .5+.5*sin(wave+sin(wave*1.31+UV.x*12.));
			col *= .908+.091*folds;
		}
		if (region==16) col *= .94+.11*cos(91.*UV.x);
		col *= mix(.73,1.,smoothstep(.02,.17,rim));
	} else if (region==17) {
		col *= .63+.37*smoothstep(-.55,.16,sin(4.8*UV.y+2.3*UV.x));
	}
	ALBEDO = pow(clamp((col+.055)/1.055,vec3(0.),vec3(1.)),vec3(2.4));
}
