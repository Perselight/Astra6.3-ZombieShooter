shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform float metal;
uniform float finish;
uniform int pattern;
varying vec3 p;
varying vec3 local;
varying vec3 face;
varying vec3 span;
varying mat3 orientation;

void vertex() {
	span = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	local = VERTEX;
	p = VERTEX*span;
	face = NORMAL;
	orientation = mat3(MODELVIEW_MATRIX[0].xyz/span.x,MODELVIEW_MATRIX[1].xyz/span.y,MODELVIEW_MATRIX[2].xyz/span.z);
}

void fragment() {
	vec3 side = abs(face);
	vec2 uv = side.x > max(side.y,side.z) ? p.zy : (side.y>side.z ? p.xz : p.xy);
	vec2 footprint = fwidth(uv);
	float detail = 1.0-smoothstep(0.00035,0.0014,length(footprint));
	float clouds = texture(grain,uv*1.71).r;
	float grit = texture(grain,uv*39.2).r;
	float patina = texture(grain,uv*0.29+0.17).r;
	float variation = 0.58*(grit-0.5)+0.42*(clouds-0.5)+0.22*(patina-0.5);
	vec3 base = tint*(1.0+variation);
	float rough = finish + 0.32*variation;
	float bump = variation*0.00012;
	if (pattern==0) {
		// Box coordinates stay unit-sized before instancing. Round the highlights
		// in metres, so even very long structural beams catch a narrow rim.
		vec3 edge = (0.5-abs(local))*span;
		vec3 mask = vec3(1.0)-side;
		vec3 bevel = (1.0-smoothstep(vec3(0.0),min(vec3(0.009),span*0.075),edge))*mask;
		float box = float(abs(dot(abs(local),side)-0.5)<0.00001 && max(side.x,max(side.y,side.z))>0.9999);
		bevel *= box;
		float wear = clamp(length(bevel)*(0.58+variation*1.55),0.,1.);
		float brush = texture(grain,uv*vec2(1.9,112.)).r-0.5;
		float scuff = smoothstep(0.67,0.8,texture(grain,mat2(vec2(3.1,33.),vec2(-1.2,91.))*uv).r)*detail;
		base = mix(base,vec3(0.38,0.419,0.447),clamp(wear*0.74+scuff*0.22,0.,1.)*metal);
		base *= 1.0+brush*0.36;
		if (span.y < 0.008 && span.x > 0.02 && span.z > 0.03 && metal < .3) {
			float chips = smoothstep(.66,.78,clouds*.36+grit*.8);
			base = mix(base,vec3(.055,.067,.077),chips*.83);
		}
		rough += brush*0.23-wear*0.14;
		NORMAL = normalize(NORMAL+orientation*(sign(local)*bevel*0.51));
	} else if (pattern==1) {
		vec2 threads = uv*4200.;
		vec2 crosshatch = sin(threads+sin(threads.yx*0.5)*1.7);
		float weave = dot(crosshatch,vec2(0.35,0.57))*detail;
		base *= 0.93+weave*0.21+variation*0.39;
		bump += weave*0.000067;
		RIM = 0.32;
		RIM_TINT = 0.65;
	} else if (pattern==2) {
		float fiber = texture(grain,uv*vec2(0.94,14.)+clouds*0.024).r;
		float band = sin(fiber*42.0+uv.y*160.0)*0.35+fiber;
		base *= 0.55+0.78*band;
		rough -= band*0.08;
		bump += band*0.00019;
	} else {
		float tread = sin(uv.x*2400.)*sin(uv.y*2400.)*detail;
		base *= 0.83+tread*0.22;
		bump += tread*0.00013;
	}
	vec3 u = dFdx(VERTEX);
	vec3 v = dFdy(VERTEX);
	vec3 du = cross(v,NORMAL);
	vec3 dv = cross(NORMAL,u);
	float det = dot(u,du);
	vec3 slope = sign(det)*(dFdx(bump)*du+dFdy(bump)*dv);
	NORMAL = normalize(NORMAL-slope/max(abs(det),0.00000001));
	ALBEDO = max(base,vec3(0.001));
	ROUGHNESS = clamp(rough,0.13,0.96);
	METALLIC = metal;
}
