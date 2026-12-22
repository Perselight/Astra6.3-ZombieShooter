shader_type spatial;

uniform int kind;
uniform int section;
uniform vec3 fabric : source_color;
uniform vec3 skin : source_color;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform int stain_count;
uniform vec4 dye[24];
varying vec3 p;

void vertex() {
	p = VERTEX;
}

float stripe(float x, float center, float width) {
	float aa = min(fwidth(x), 0.006);
	return 1.0 - smoothstep(width, width + aa + 0.0001, abs(x - center));
}

float patch(vec2 relative, vec2 radius) {
	vec2 d = abs(relative)-radius;
	float edge = length(max(d,vec2(0.0)))+min(max(d.x,d.y),0.);
	return 1.-smoothstep(-.001,.001+fwidth(edge),edge);
}

float smooth_grain(vec3 pos) {
	return texture(grain,pos.xy + vec2(pos.z*.28,pos.z*.16)).r*.6
			+texture(grain,pos.zy - vec2(pos.x*.13,pos.x*.24)).r*.4;
}

void fragment() {
	bool chest = section == 1;
	bool head = section == 2;
	bool sleeve = section == 3 || section == 4;
	bool wrist = section == 5 || section == 6;
	bool flesh = head || (section >= 7 && section <= 8) || (wrist && p.y > 0.085);
	vec3 cloth = fabric;
	vec3 dark = vec3(0.013, 0.019, 0.026);
	vec3 yellow = vec3(0.99,0.54,0.045);
	vec3 silver = vec3(0.62,0.68,0.68);
	float wear = smooth_grain(p*5.7);
	float mottle = smooth_grain(p*0.83)-0.5;
	float broad = smooth_grain(p*.26)-0.5;
	float pores = smooth_grain(p*32.0)-0.5;
	float folds = cos(p.y*94.+sin(p.x*22.+p.z*14.)*2.9+p.z*28.+mottle*2.8);
	float rough = 0.8;
	float height = 0.;
	float metal = 0.;
	float x = abs(p.x);
	float y = p.y;
	vec2 fabric_uv = vec2(p.x+p.z*.65,p.y);
	float fine = 1.-smoothstep(.0004,.003,length(fwidth(fabric_uv)));
	float stitch = smoothstep(.28,.39,fract(y*168.)) * fine;
	float front = 1.-smoothstep(-.065,-.012,p.z);
	if (flesh) {
		float vein = abs(mottle+sin(p.x*28.+p.y*21.)*.12+(wear-.5)*.24);
		float web = (1.-smoothstep(.003,.024,vein))*smoothstep(-.05,.19,broad);
		float blush = smoothstep(.14,.32,abs(mottle+broad*.68));
		cloth = skin*(.96+0.48*mottle+.26*pores+.28*(wear-.5));
		cloth = mix(cloth,vec3(.163,.121,.141),blush*.61+web*.42);
		rough = 0.48+wear*.12;
		height = mottle*.0012+(wear-.5)*.00061+pores*.00023;
		if (head) {
			float temple = smoothstep(.047,.09,x)*smoothstep(.16,.24,y);
			float jaw = (1.-smoothstep(.0,.024,abs(y-x*.38-.126)))*front;
			float ridge = (1.-smoothstep(.0,.023,abs(x-.049-sin(y*25.)*.013)))*front;
			float neck = 1.-smoothstep(.072,.128,y);
			height += jaw*.0031+ridge*.0028+sin(p.x*115.+y*19.)*.0016*neck;
			cloth *= .66+.34*smoothstep(.075,.17,y);
			cloth *= 1.-temple*.22-jaw*.085;
			cloth = mix(cloth,vec3(.18,.09,.094),smoothstep(.11,.28,broad+wear*.23-.07)*temple);
			float tag = stripe(y,.041,.017);
			cloth = mix(cloth,dark,tag);
			cloth += stripe(y,.048,.002)*vec3(.24,.21,.12);
			height += .003*tag;
		} else {
			float tendon = sin((p.x+p.z*.52)*178.+y*12.+mottle*2.);
			height += .00082*tendon;
			cloth *= 0.83+0.042*tendon;
			if (wrist) {
				float band = stripe(y,.236,.016);
				cloth = mix(cloth,vec3(.68,.61,.42),band);
				cloth = mix(cloth,dark,band*stripe(y,.236,.009)*step(.45,fract(p.x*387.0+sin(p.x*179.0))));
				height += .0015*band;
			}
		}
	} else if (chest || sleeve || wrist) {
		float ripples = .51*folds+.22*sin(y*149.+p.x*37.+mottle*1.25)+mottle*.64;
		float loose = chest ? (1.-smoothstep(.08,.26,abs(y-.21)))*.72 : smoothstep(.024,.19,y);
		height += ripples*loose*.0054;
		cloth *= .93+.17*ripples+.12*wear;
		if (chest) {
			float seam = stripe(x,.147,.0023);
			float collar = smoothstep(.521,.531,y+.048*front-.43*x*front);
			float hem = 1.-smoothstep(.053,.057,y);
			float zip = stripe(p.x,0.,.009)*front;
			cloth *= 1.-seam*.38;
			cloth = mix(cloth,dark,max(max(collar,hem),zip));
			cloth += vec3(.15,.145,.141)*stripe(p.x,0.,.0038)*front*(.29+stitch);
			height += zip*.0024+stripe(x,.012,.002)*front*.0019+collar*.004;
			height -= .0021*seam;
			float shoulder = smoothstep(.448,.451,y-.061*x);
			height += .004*shoulder;
			cloth *= 1.-shoulder*.13;
			if (kind == 1) {
				float plate = patch(vec2(x,y-.334),vec2(.164-max(0.,y-.409)*.74,.152));
				float ribs = step(.12,y)*(1.-step(.281,y))*stripe(fract(y*28.),.52,.28);
				float straps = stripe(x,.154-.17*(y-.33),.025);
				float clasp = stripe(x,.149,.023)*stripe(y,.436,.022);
				cloth = mix(dark,vec3(.042,.055,.065),plate);
				cloth = mix(cloth,vec3(.024,.031,.037),max(ribs,straps));
				cloth = mix(cloth,vec3(.126,.138,.139),clasp);
				cloth = mix(cloth,yellow,stripe(y-x*.54,.326,.024)*step(x,.115));
				cloth += vec3(.18,.11,.02)*stripe(y-x*.54,.289,.0028)*step(x,.115);
				height = plate*.008+straps*.007+clasp*.006+ribs*.0037;
				metal = .33*plate+.41*clasp;
				rough = .58;
			} else if (kind == 3) {
				float off = x - .11*(y-.33);
				float trim = stripe(off,.161,.016)+stripe(off,.124,.005);
				cloth = mix(cloth,silver,trim);
				height += .0027*trim;
				cloth = mix(cloth,dark,stripe(y-x*.54,.081,.005)*front*step(.055,x));
			} else {
				float pocket = patch(vec2(x-.088,y-.313),vec2(.052,.062))*front;
				float flap = patch(vec2(x-.088,y-.36),vec2(.055,.017))*front;
				float snap = stripe(length(vec2(x-.088,y-.356)),0.,.0058)*front;
				cloth *= 1.-pocket*.24+flap*.16;
				cloth = mix(cloth,dark,flap*stripe(y,.346,.0018));
				cloth = mix(cloth,silver*.43,snap);
				float seams = stripe(x,.042,.0014)+stripe(x,.135,.0014);
				cloth += vec3(.15)*seams*pocket*stitch;
				height += .0041*pocket+.0028*flap+.0025*snap;
				metal += snap*.8;
				if (kind == 2) {
					cloth = mix(cloth,dark,stripe(y,.43,.017));
					cloth += stripe(y,.448,.005)*silver*.46;
					cloth = mix(cloth,dark*.85,stripe(x,.116,.018)*smoothstep(.32,.52,y));
					height += .004*stripe(x,.116,.018);
				}
			}
			float plate = patch(vec2(p.x+.087,y-.403),vec2(.054,.017))*front;
			float badge = patch(vec2(p.x-.078,y-.405),vec2(.031,.02))*front;
			if (kind!=1) {
				vec3 barcode = vec3(.63,.67,.61)*(1.-.96*step(.32,fract(p.x*279.+sin(p.x*171.)))*stripe(y,.403,.011));
				cloth = mix(cloth,barcode,plate);
				cloth = mix(cloth,dark,badge);
				float logo = step(.39,fract((p.x-y*.31)*76.))*stripe(y,.405,.012)*stripe(p.x,.078,.018);
				cloth = mix(cloth,yellow,logo*badge);
				height += .0023*(badge+plate);
			}
		} else {
			float crease = stripe(y,.26+.012*sin(p.x*60.),.007);
			float cuff = wrist ? stripe(y,.057,.024) : stripe(y,.279,.017);
			height += .0037*cuff-.003*crease;
			cloth *= 1.-.48*cuff-.21*crease;
			if (sleeve) {
				float armband = stripe(y,.136,.042);
				float id_tag = patch(vec2(p.z,y-.139),vec2(.034,.023));
				cloth = mix(cloth,dark,armband*.83);
				cloth = mix(cloth,yellow,id_tag*stripe(y,.14,.013)*step(.44,fract(65.*(p.z+y*.27))));
				height += .0021*armband+.0034*id_tag;
			}
			if (kind == 3) {
				cloth = mix(cloth,silver,stripe(p.y,0.15,0.025) + stripe(p.y,0.2,0.007));
			}
			if (kind == 2) {
				cloth = mix(cloth,dark,stripe(y,.21,.018));
				cloth = mix(cloth,silver,stripe(y,.196,.004));
			}
		}
	} else {
		cloth = vec3(0.043,0.058,0.07)*(.92+.14*folds+.17*wear);
		height = folds*.0027+mottle*.0011;
		if (section == 0) {
			float belt = stripe(y,.181,.046);
			float buckle = patch(vec2(x,y-.179),vec2(.044,.031))*front;
			float strap = stripe(x,.099,.014);
			cloth = mix(cloth,dark,belt);
			cloth = mix(cloth,vec3(.21,.24,.24),buckle);
			cloth += strap*belt*.026;
			metal = .71*buckle;
			height += .005*belt+.006*buckle+.003*strap;
		} else if (section < 11) {
			float pocket = patch(vec2(p.z,y-.211),vec2(.072,.092));
			float band = stripe(y,.183,.019);
			cloth *= 1.-pocket*.31-band*.27;
			cloth += stripe(abs(p.z),.064,.0018)*pocket*stitch*.085;
			height += .008*pocket+.004*band;
		} else if (section>12 || y>.271) {
			float sole = float(section>12)*smoothstep(.12,.128,y);
			float laces = (1.-sole)*stripe(fract(55.*(y+x*.29)),.5,.14)*front*step(x,.034)*(1.-smoothstep(.004,.012,fwidth(y)));
			cloth = dark*(.86+.14*folds-.52*sole)+vec3(.035)*laces;
			rough = .5;
			height = sole*.0044+laces*.0028;
		} else if (y<.095) {
			cloth *= .51;
			height += stripe(y,.068,.006)*.004;
		}
	}
	if (!flesh) {
		vec2 weave = sin(fabric_uv*3880.);
		float dirt = smoothstep(.105,.4,broad+.55*mottle+.37*(wear-.5));
		cloth *= 1.+mottle*.52+pores*.52+fine*weave.x*weave.y*.19;
		cloth = mix(cloth,vec3(.065,.038,.024),dirt*.64);
		height += pores*.00025+(wear-.5)*.00091+fine*weave.x*weave.y*.00012;
	}
	for (int i=0; i<stain_count; ++i) {
		float d = distance(p, dye[i].xyz)/dye[i].w;
		float rim = 1.0 - smoothstep(0.54,1.0,d+mottle*.5+(wear-.5)*.44+pores*.29);
		cloth = mix(cloth,vec3(0.14,0.0025,0.005),rim*0.96);
		rough = mix(rough,0.25,rim);
	}
	vec3 a = dFdx(VERTEX);
	vec3 b = dFdy(VERTEX);
	vec3 u = cross(b,NORMAL);
	vec3 v = cross(NORMAL,a);
	float det = dot(a,u);
	vec3 grad = sign(det)*(u*dFdx(height)+v*dFdy(height));
	NORMAL = normalize(NORMAL-grad/max(abs(det),.0000001));
	ALBEDO = cloth;
	ROUGHNESS = rough;
	METALLIC = metal;
	RIM = flesh ? 0.19 : 0.32;
	RIM_TINT = 0.35;
}
