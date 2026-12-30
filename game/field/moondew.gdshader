shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D sprig : source_color, filter_linear_mipmap, repeat_disable;
uniform float breeze;
uniform float focus;
uniform float cut;
uniform float phase;
uniform bool mirrored;
uniform vec2 grid;

void fragment() {
	// Lock the art to the same pixel scale as the two companions. Bend the
	// stems more than the leaves and leave the root at the original UV.
	vec2 p = (floor(UV * grid) + .5) / grid;
	float h = max(0., .83 - p.y);
	p.x += .064 * breeze * h * h;
	if (mirrored) {
		p.x = 1.0 - p.x;
	}
	vec4 texel = textureLod(sprig, p, 1.0);
	float sun = .5 + .5 * sin(TIME * 1.8 + 4. * p.x + phase);
	float shine = smoothstep(.08, .19, texel.g) * (.035 + .075 * focus);
	vec3 tint = mix(vec3(1.06, 1.02, .93), vec3(.71, .89, .9), p.y);
	vec3 dew = vec3(.52, .90, 1.0) * (sun * shine + cut * .60);
	ALBEDO = texel.rgb * tint + dew;
	ALPHA = smoothstep(.2, .6, texel.a);
}
