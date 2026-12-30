shader_type spatial;
render_mode ambient_light_disabled, specular_schlick_ggx;

uniform float response;
uniform float flash;
uniform float skylight;
uniform int room_id;
uniform vec3 sunlight = vec3(1., .79, .45);
varying vec3 local;
varying vec3 axis;

float rand(vec2 q) {
	vec3 p = fract(q.xyx * vec3(.1031,.1030,.0973));
	p += dot(p,p.yxz+33.33);
	return fract((p.x+p.y)*p.z);
}

float cloud(vec2 p) {
	vec2 t = floor(p);
	vec2 u = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(rand(t),rand(t+vec2(1.,0.)),u.x),
		mix(rand(t+vec2(0.,1.)),rand(t+1.),u.x),u.y);
}

void vertex() {
	if (UV.x > 14.5 && UV.x < 15.5) {
		float wave = sin(TIME*6.+VERTEX.x*4.)+.55*sin(TIME*9.8+VERTEX.z*5.2);
		float lift = smoothstep(1.55,2.61,VERTEX.y);
		VERTEX.y += .25*lift*wave;
		VERTEX.x += .09*lift*sin(VERTEX.y*4.+TIME*5.5);
	}
	local = VERTEX;
	axis = NORMAL;
}

float shelter(vec2 q, vec2 centre, vec2 size) {
	vec2 distance_outside = max(abs(q-centre)-size,vec2(.0));
	return 1.-smoothstep(0.,1.21,length(distance_outside));
}

float underfoot(vec2 q) {
	// Occlusion under the widest pieces, in addition to cast shadows.
	float dim = 1.-smoothstep(-6.,-1.,q.y);
	if (room_id==7) {
		dim += .86*shelter(q,vec2(-7.45,-2.85),vec2(3.31,1.54));
		dim += .52*shelter(q,vec2(0.,-2.36),vec2(2.45,.91));
		dim += .87*shelter(q,vec2(7.95,-2.41),vec2(2.11,1.1));
	} else if (room_id==8) {
		dim += .87*shelter(q,vec2(-7.,-3.22),vec2(2.61,1.5));
		dim += .97*(1.-smoothstep(.95,1.9,length(q-vec2(.3,-2.34))));
		dim += .85*shelter(q,vec2(7.18,-3.51),vec2(2.66,1.42));
	} else if (room_id>=10) {
		dim += .88*shelter(vec2(abs(q.x),q.y),vec2(7.,-2.82),vec2(2.42,1.41));
		dim += .95*shelter(q,vec2(0.,-2.74),vec2(2.59,1.28));
	} else {
		dim += .95*shelter(abs(q),vec2(8.9,2.56),vec2(2.52,1.14))*step(q.y,0.);
		dim += .61*shelter(q,vec2(-1.95,-2.36),vec2(2.21,.95));
	}
	dim += .84*shelter(vec2(abs(q.x),q.y),vec2(12.93,-3.6),vec2(.94,1.));
	return 1.-.75*min(dim,1.);
}

void fragment() {
	// Pigment and grain are attached to the timber itself, not to the lens.
	vec3 xyz = floor(local*25.+.5)/25.;
	vec3 n = abs(axis);
	vec2 st = n.y>max(n.x,n.z) ? xyz.xz : (n.z>=n.x ? xyz.xy : xyz.zy);
	int k = int(UV.x+.5);
	float fleck = rand(st*25.)-.5;
	vec3 c = pow(COLOR.rgb,vec3(2.2));
	vec3 shine = vec3(0.);
	float shine_level = .17;
	float metal = 0.;
	float rough = .86;
	float grain = cloud(st*3.4);
	if (k==0 || k==1 || k==13) {
		vec2 p = k==1 ? st.yx : st;
		float wave = cloud(p*vec2(.37,1.3));
		float g = p.y*13.+wave*2.4+.35*sin(p.x*1.12);
		float knot = cloud(vec2(p.x*1.4,g));
		float groove = step(.85,fract(g+.31*knot));
		c *= .72 + .46*knot + .27*fleck + .18*wave - .17*groove;
		if (k==13) {
			float edge = smoothstep(.0,.30,abs(fract((xyz.z+7.)/.83)-.5));
			c *= 1.-.12*edge;
		}
	} else if (k==2 || k==14) {
		c *= .75 + .42*grain + .29*fleck+.10*cloud(st*.68);
	} else if (k==4 || k==5 || k==6) {
		float streak = cloud(st*vec2(5.,18.));
		c *= .87 + .24*streak + .17*fleck;
		rough = k==6 ? .18 : .38;
		metal = k==6 ? .07 : .51;
		shine_level = .73;
		float rim = pow(1.-max(dot(VIEW,NORMAL),0.),2.);
		shine += c * (.11 + .45*rim);
		if (k==6) { shine += vec3(.045,.072,.065)*rim + c*.24; }
	} else if (k==7 || k==8 || k==15) {
		float fire = sin(TIME*5.37+xyz.x*3.)*.07 + .088*sin(9.22*TIME + xyz.y*3.2);
		if (k==15) {
			float orange = smoothstep(1.62,2.7,xyz.y+.22*grain+.21*fire);
			c = mix(c,vec3(.96,.044,.008),orange);
		}
		shine += c*((k==7 ? .93 : 1.52)+fire);
	} else if (k==9) {
		// Leaded glass, a warm horizon and a cool upper pane.
		float high = smoothstep(3.,9.,xyz.y);
		vec2 panes = vec2(st.x+st.y*.67,st.x-st.y*.67);
		vec2 line = abs(fract(panes*1.12)-.5);
		float lead = step(.036,min(line.x,line.y));
		vec3 sky = mix(vec3(1.,.87,.61),vec3(.31,.71,.97),high);
		sky = mix(sky,vec3(1.,.91,.74),.77*smoothstep(.53,.79,cloud(st*vec2(.92,3.3)+TIME*.018)));
		float ridge = 4.44+.63*cloud(vec2(st.x*1.3,3.))+.28*sin(st.x*1.85);
		sky = mix(sky,vec3(.27,.56,.52),step(st.y,ridge+.55));
		sky = mix(sky,vec3(.19,.35,.24),step(st.y,ridge-.32+.54*cloud(st*6.)));
		if (room_id==10) {
			sky *= vec3(.24,.49,.82);
		} else if (room_id==11) {
			sky = mix(sky,vec3(1.,.38,.10),.42);
		}
		c = mix(vec3(.043,.030,.029),sky,lead);
		shine += c*lead*(.95+.17*rand(floor(panes*1.12)));
		c *= .07;
	} else if (k==10 || k==11) {
		// Loom pattern, alternating diamonds and embroidered crosses.
		vec2 p = st*(k==10 ? .69 : 1.36);
		vec2 d = abs(fract(p)-.5);
		float l = d.x+d.y;
		float stitch = abs(l-.39)<.065 || max(d.x,d.y)<.084 ? 1. : 0.;
		c = mix(c,vec3(.85,.48,.18),stitch*(k==10 ? .54 : .32));
		c *= .88+.24*grain+.28*fleck;
	} else { c *= .84+.33*grain+.22*fleck; }

	float wall = smoothstep(-6.7,-4.,xyz.z);
	float ao = .61+.39*smoothstep(.0,.94,xyz.y+wall);
	float edge = smoothstep(10.6,17.,abs(xyz.x))*.63 + smoothstep(8.,17.,xyz.z)*.69;
	float fade = (1.-min(edge,.81))*ao;
	if (xyz.y<.07 && axis.y>.75) { fade *= underfoot(xyz.xz); }
	fade *= 1.-.43*smoothstep(6.,10.,xyz.y)*smoothstep(3.,10.,abs(xyz.x));
	// Project the moving window lattice and the warm pool of light on the floor.
	vec2 pool = vec2(xyz.x-skylight+(xyz.z+5.)*.48,xyz.z);
	float sun = (1.-smoothstep(2.1,3.,abs(pool.x)))*(1.-smoothstep(2.6,4.2,abs(pool.y-2.7)));
	float crossbar = smoothstep(.045,.12,abs(fract(pool.x*.41+.5)-.5))*
		smoothstep(.02,.068,abs(fract(pool.y*.32)-.5));
	sun *= crossbar*(.47+.53*cloud(pool*.93+vec2(TIME*.1,.0)))*smoothstep(.2,1.,axis.y);
	c *= fade;
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = shine_level;
	EMISSION = shine*fade + c*(vec3(.15,.152,.195) + sunlight*(sun*1.35+response*.32+flash*.39));
}
