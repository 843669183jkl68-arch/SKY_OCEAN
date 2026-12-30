shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

float edge(float d, float size) {
	return 1.0 - smoothstep(size - .014, size + .014, d);
}

void fragment() {
	vec2 p = UV - .5;
	float d = dot(abs(p), vec2(1.32, 1.0));
	float rim = edge(d, .39) - edge(d, .275);
	float gold = max(rim, edge(d, .21));
	ALBEDO = mix(vec3(.19, .069, .006), vec3(1, .63, .074), gold)
		+ vec3(.43, .37, .2) * edge(p.y, .0) * gold;
	ALPHA = max(edge(d, .437), .24 * exp(-length(p) * 3.0));
}
