shader_type spatial;
render_mode cull_disabled;
uniform vec3 dye : source_color;

void vertex(){
	float wind = TIME*2.3+VERTEX.x*4.0+UV.y*3.7;
	VERTEX.z += UV.y*(sin(wind)*0.108+0.14);
	VERTEX.x += UV.y*0.112*cos(TIME*1.31+UV.y);
}
void fragment(){
	vec2 point = abs(UV-vec2(0.5,0.475));
	float crest = abs(point.x+point.y*1.37-0.306);
	float mark = max(1.0-smoothstep(0.028,0.052,crest),step(0.443,point.x));
	mark = max(mark,1.0-smoothstep(0.083,0.098,point.x+point.y*1.37));
	ALBEDO = mix(dye,vec3(1.0,0.654,0.183),mark);
	ROUGHNESS = 0.92;
}
