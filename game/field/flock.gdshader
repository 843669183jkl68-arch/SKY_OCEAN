shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float seed;

void fragment() {
	vec2 p = UV - .5;
	float flap = sin(TIME * (15. + 1.28 * mod(seed, 4.)) + seed * 4.);
	float u = abs(p.x) * 2.;
	float arc = -.155 * sin(u * 3.14159) + .31 * flap * u * u;
	float feather = .07 * (1. - u) + .018;
	float wing = abs(p.y - arc - .14 * p.x) - feather;
	float body = length((p - vec2(-.025,.048)) * vec2(.63,1.1)) - .07;
	ALBEDO = vec3(.019,.031,.039);
	ALPHA = 1. - smoothstep(-.012,.02,min(wing,body));
}
