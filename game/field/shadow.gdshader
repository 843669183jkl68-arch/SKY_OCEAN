shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D sheet : filter_linear, repeat_disable;
uniform vec2 tiles;
uniform vec2 tile;
uniform bool flipped;
varying float strength;

void vertex() {
	float h = VERTEX.y;
	bool room = length(MODEL_MATRIX[0].xyz) > 1.4;
	vec2 slope = room ? vec2(.32,.62) : vec2(.59,.90);
	VERTEX = vec3(VERTEX.x + h*slope.x,.008,h*slope.y);
	strength = room ? .27 : .42;
}

void fragment() {
	vec2 pixel = 1./vec2(textureSize(sheet,0));
	vec2 p = vec2(flipped ? 1.-UV.x : UV.x,UV.y);
	vec2 uv = (tile+p)/tiles;
	float h = 1.-UV.y;
	vec2 d = pixel * (1.05 + 2.16*h);
	vec2 low = tile/tiles + .5*pixel;
	vec2 high = (tile+vec2(1.))/tiles - .5*pixel;
	float a = texture(sheet,uv).a*2.;
	for (int i=0; i<8; i++) {
		float angle = float(i)*.78539816;
		vec2 pos = uv + vec2(cos(angle),sin(angle))*d;
		a += texture(sheet,clamp(pos,low,high)).a;
	}
	ALBEDO = vec3(.008,.012,.038);
	ALPHA = .1*a * strength * (1.-.53*h);
}
