shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 paint : source_color;
uniform bool deck = true;
uniform bool warm;
varying vec3 world;
varying vec3 facing;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float hash(vec2 id) {
	return fract(sin(dot(id, vec2(137.3, 217.1))) * 4281.1);
}

void fragment() {
	vec2 p = abs(facing.y) > 0.5 ? world.xz : vec2(abs(facing.x) > 0.5 ? world.z : world.x, world.y);
	vec2 grid = deck ? vec2(2., 2.) : vec2(2.6, 1.3);
	vec2 st = p / grid;
	vec2 edge = (0.5 - abs(fract(st) - 0.5)) * grid;
	float gap = min(edge.x, edge.y);
	float aa = min(0.075, fwidth(gap) + 0.001);
	float n = texture(grain, p * vec2(0.07, 0.11)).r;
	float f = texture(grain, p * 1.9).r;
	float wear = texture(grain,p*vec2(.16,.053)+vec2(.13,.39)).r;
	float wet = smoothstep(.45,.67,wear-.24*(f-.5)+.14*(n-.5));
	float seam = smoothstep(0.005 - aa, 0.008 + aa, gap);
	float lip = smoothstep(0.012 + aa, 0.014 + aa * 2., gap);
	float bolt = 1.0 - smoothstep(0.009, 0.014 + aa, length(edge - 0.059));
	float shade = 0.84 + hash(floor(st)) * 0.24 + 0.51 * (n - 0.5) + 0.34 * (f - 0.5);
	shade *= 0.16 + 1.35 * seam - 0.51 * lip - bolt * 0.52;
	float grading = 0.;
	vec2 ridge = (1.-smoothstep(vec2(.003),vec2(.024),edge))*sign(.5-fract(st));
	if (!deck) {
		shade *= 0.52 + 0.48 * smoothstep(-0.1, 1.1, world.y);
		float drip = texture(grain, p*vec2(1.4,.047)).r;
		shade *= 1.+(drip-.5)*.42*max(0.,.9-edge.y);
	} else {
		float streaks = texture(grain, p * vec2(0.7, 0.011)).g;
		shade *= (.86+.32*streaks)*(1.-.21*wet);
		float vent = abs(abs(p.x)-(warm?2.63:2.74));
		float track = 1.-smoothstep(.104,.11+aa,vent);
		float holes = smoothstep(.14-aa*5.,.24+aa*5.,abs(fract(p.y*12.)-.5));
		float grate = holes*(1.-smoothstep(.072,.08+aa,vent));
		shade *= 1.-track*(.27+.69*grate);
		shade += .49*(1.-smoothstep(.003,.005+aa,abs(vent-.096)));
		grading = track;
		float brush = texture(grain, p*vec2(6.,.27)).r;
		float skid = smoothstep(.59,.76,brush*.47+wear*.34+streaks*.24);
		shade *= 1.-.26*skid;
		vec3 ray = normalize(world - CAMERA_POSITION_WORLD);
		vec2 reflected = p + ray.xz * 6.8 / max(0.09, -ray.y);
		reflected += vec2(n - 0.5, streaks - 0.5) * (1.8-wet);
		vec2 tile = abs(mod(reflected + vec2(3.,warm ? 2. : 1.),vec2(6.,4.))-vec2(3.,2.));
		float glint = (1.0-smoothstep(0.5,1.9,tile.x))*(1.0-smoothstep(0.05,1.33,tile.y));
		glint *= (1.0 - smoothstep(13.,20.,abs(reflected.y))) * (1.0 - smoothstep(8.,10.,abs(reflected.x)));
		vec3 light = warm ? vec3(1.,.56,.25) : vec3(.51,.83,1.);
		EMISSION = light*glint*seam*(.058+.16*wet);
		vec3 lane_color = warm ? vec3(1.,.24,.036) : vec3(.018,.73,.92);
		float beam = abs(abs(p.x)-(warm ? 2.38 : 2.51));
		float band = smoothstep(warm ? -11. : -9.,-6.,p.y)*(1.-smoothstep(warm ? 11. : 4.65,warm ? 12. : 5.,p.y));
		EMISSION += lane_color*band*exp(-beam*5.7)*(.041+wet*.094);
	}
	ALBEDO = paint * shade;
	METALLIC = deck ? .38+grading*.27 : .42;
	ROUGHNESS = (deck ? .28-.19*wet : .37)+.19*n+.07*f+(1.-seam)*.12;
	NORMAL_MAP = vec3(vec2(.5)+(vec2(n,f)-.5)*(.14-.06*wet)+ridge*.27,1.);
}
