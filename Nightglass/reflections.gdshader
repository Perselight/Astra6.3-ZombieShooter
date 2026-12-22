shader_type sky;

uniform vec3 light_color : source_color;

void sky() {
	vec3 dir = EYEDIR;
	vec3 room = mix(vec3(0.015,0.021,0.03),vec3(0.21,0.28,0.34),smoothstep(-0.34,0.77,dir.y));
	vec2 ceiling = dir.xz / max(0.001,dir.y);
	vec2 strip = abs(fract(ceiling*vec2(0.53,0.87)+0.5)-0.5);
	float panels = (1.-smoothstep(0.23,0.3,strip.x))*(1.-smoothstep(0.035,0.074,strip.y));
	room += light_color * panels * smoothstep(0.12,0.67,dir.y)*3.1;
	room += vec3(0.37,0.64,1.0)*smoothstep(0.89,1.0,-dir.x)*1.35;
	room += light_color*exp(-abs(dir.y+0.07)*27.0)*0.53;
	COLOR = room;
}
