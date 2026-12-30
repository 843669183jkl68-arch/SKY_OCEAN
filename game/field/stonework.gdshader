shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D shingles : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D road : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D turf : source_color, filter_linear_mipmap, repeat_enable;
uniform float north = 0.;
instance uniform float coverage = 1.;

varying vec3 world;
varying vec3 face;
varying float kind;

float grain(vec2 p){
	vec3 f=fract(vec3(p.xyx)*vec3(.1031,.1137,.0973));
	f+=dot(f,f.yzx+33.33);
	return fract((f.x+f.y)*f.z);
}

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=NORMAL;
	kind=UV.x;
	if(kind>4.5 && kind<6.5){
		float sway=sin(TIME*1.55+world.x*.8+world.y*.83+world.z)*.045;
		VERTEX.x+=sway;
	}
}

void fragment(){
	// Use cutout coverage so a fading roof never becomes a transparent
	// sorting layer in front of the characters or their markers.
	if(coverage<.999 && grain(floor(FRAGCOORD.xy))>coverage) discard;
	vec3 n=abs(face);
	vec2 uv=n.y>max(n.x,n.z)?world.xz:(n.x>n.z?world.zy:world.xy);
	vec2 p=floor(uv*26.)/26.;
	float a=grain(p), b=grain(floor(p*4.)), c=grain(floor(p*1.45));
	float rough=.73+.25*a+.19*b+.16*c;
	vec3 col=COLOR.rgb;
	// 1 masonry, 2 shake shingles, 3 timber, 4 road, 5 leaves, 6 meadow, 7 glass
	if(kind>.5 && kind<2.5){
		bool tile=kind>1.5;
		vec2 masonry_uv=p*vec2(.193,-.193);
		if(tile){
			vec3 pigment=texture(shingles,p*vec2(.16,.215)).rgb;
			float value=dot(pigment,vec3(.36,.53,.11));
			col*=.33+value*3.4;
		}else{
			col*=texture(stone,masonry_uv).rgb*2.26+.14;
		}
	}else if(kind>2.5 && kind<3.5){
		col*=.61+.67*grain(floor(p*vec2(2.,14.)))+.13*a;
	}else if(kind>3.5 && kind<4.5){
		// Worn central road. The verge meanders along both sides.
		float edge=abs(p.y+.39*sin(p.x*.75)+.42*sin(p.x*.29));
		if(p.y>-3. && p.x<36.){
			float east=p.x+.19*sin(p.y*.76)+.14*sin(p.y*1.68);
			float south=p.y+.29*sin(p.x*.69);
			float lanes=min(abs(east+20.),min(abs(east-4.),abs(east-26.)));
			float streets=min(abs(south-20.),abs(south-38.));
			float vertical=length(vec2(lanes,p.y-clamp(p.y,0.,38.)));
			float horizontal=length(vec2(streets,p.x-clamp(p.x,-24.,30.)));
			edge=min(edge,min(vertical,horizontal)*.93);
		}
		float verge=edge;
		edge+=.63*c+.21*b;
		float path=1.-smoothstep(2.35,4.75,edge);
		vec3 dirt=texture(road,p*.133).rgb;
		vec3 moss=texture(turf,p*.19).rgb;
		float country=smoothstep(36.,49.,p.x);
		float blend=smoothstep(.07,.9,path+.25*(a-.5)+.25*(b-.5)-country*.24);
		col=mix(moss*.75,dirt*1.13,blend);
		col*=1.-.39*smoothstep(2.6,6.8,verge);
		col*=.89+.18*c;
	}else if(kind>4.5 && kind<6.5){
		if(kind<5.5 && a*.56+b*.44<.25) discard;
		col*=.54+.88*b+.29*c;
		if(a>.83) col*=vec3(1.46,1.29,.81);
	}else if(kind>6.5){
		EMISSION=col*(.85+.53*b);
	}
	float haze=smoothstep(9.,30.,north-world.z);
	ALBEDO=col*rough*(1.-haze*.49);
	EMISSION+=vec3(.27,.35,.40)*haze;
	ROUGHNESS=1.;
}
