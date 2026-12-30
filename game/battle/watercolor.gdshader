shader_type canvas_item;
render_mode unshaded;

// Pixel coordinates are local to a painting. Only the surrounding wash moves.
uniform vec2 extent;
uniform vec2 eyes;
uniform vec2 anchor;
uniform float zoom;
uniform float reveal;
uniform float sweep;
uniform float fade;
uniform float direction;
uniform vec4 pigment : source_color;
uniform bool paired;
uniform bool healing;
uniform float slope;

float hash(vec2 p) {
	vec3 a = fract(vec3(p.xyx) * vec3(.1031,.1030,.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i), hash(i+vec2(1.,0.)), f.x),
		mix(hash(i+vec2(0.,1.)), hash(i+1.), f.x), f.y);
}

void fragment() {
	vec2 p = UV*extent;
	vec2 local = p-anchor;
	vec2 uv = eyes + local * vec2(direction,1.) / zoom;
	vec3 paint = texture(TEXTURE, clamp(uv,vec2(0.01),vec2(.99))).rgb;
	vec2 brush = vec2(p.x,p.y+slope*local.x);
	float fibres = noise(brush*vec2(.022,.59));
	float tooth = hash(floor(p*1.4));
	float bloom = noise(p*.031)*.57 + noise(p*.084)*.29 + noise(p*.23)*.14;
	float dry = (fibres-.5)*17. + (tooth-.5)*5.;
	// A sloped broken brush edge, cut diagonally at the advancing end.
	float half_height = paired ? 89. : (healing ? 66. : 148.);
	float y = brush.y - extent.y*.5;
	float across = abs(y) - half_height + dry + (bloom-.5)*23.;
	float tip = paired ? 637. - slope * 6. * (p.y-140.) : 453. - (p.y-174.)*.53;
	float along = p.x-tip + dry*1.35 + 41.*(bloom-.5);
	float stroke = max(across,along);
	float ink = 1.-smoothstep(-6.,15.,stroke);
	float front = p.x + .31*y + (bloom-.5)*98. + dry*3. - mix(-65.,extent.x+95.,reveal);
	float mask = ink*(1.-smoothstep(-30.,10.,front));
	float clip_y = min(p.y,extent.y-p.y);
	mask *= smoothstep(0.,18.,clip_y)*smoothstep(0.,22.,extent.x-p.x);

	// Retain the original watercolour grain in the face. Pigment pools at the perimeter.
	vec2 ellipse = local / (paired ? vec2(305.,149.) : vec2(196.,200.));
	float margin = length(ellipse)+.52*(bloom-.5)+.12*(fibres-.5);
	float portrait = 1.-smoothstep(.68,1.16,margin);
	float paper = smoothstep(.72,.96,min(paint.r,min(paint.g,paint.b)));
	portrait *= 1.-paper*smoothstep(.43,.89,margin);
	portrait *= 1.-smoothstep(-34.,-8.,stroke);
	vec3 wash = mix(vec3(.028,.046,.129),pigment.rgb*.71,bloom*bloom);
	wash += vec3(.038,.037,.034)*(tooth-.5);
	vec3 rgb = mix(wash,paint,portrait);
	float gilt = smoothstep(.61,.76,bloom+.25*(tooth-.5));
	float foil = gilt * smoothstep(-42.,-16.,stroke)*(1.-smoothstep(-11.,4.,stroke));
	float stripe = abs(p.x+.44*y-sweep*extent.x);
	vec3 gold = mix(vec3(.77,.48,.19),vec3(1.,.92,.67),fibres);
	rgb = mix(rgb,gold,foil);
	rgb += (1.-smoothstep(0.,73.,stripe))*mix(gold,pigment.rgb,.28)*(.29-.20*portrait);
	COLOR = vec4(rgb,fade*mask);
}
