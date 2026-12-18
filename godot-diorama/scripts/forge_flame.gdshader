shader_type spatial;

varying float height;
void vertex(){
	height = VERTEX.y;
	float flutter = TIME*6.7 + VERTEX.x*8.3;
	VERTEX.y *= 1.0+0.135*sin(flutter)+0.082*cos(flutter*1.65);
	VERTEX.x += 0.104*sin(flutter*0.82)*height;
}
void fragment(){
	vec3 heat = mix(vec3(1.0,0.562,0.039),vec3(1.0,0.081,0.008),smoothstep(0.0,1.02,height));
	ALBEDO = heat;
	EMISSION = heat * (2.347+0.33*sin(TIME*8.4));
}
