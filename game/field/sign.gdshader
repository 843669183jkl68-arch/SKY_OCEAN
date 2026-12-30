shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;

// A door, a four-point sparkle and the return arrow share a thin enamel rim.
uniform int kind;
uniform bool examined;

float ink(float d) {
	return 1.0 - smoothstep(-.015, .015, d);
}

void fragment() {
	vec2 p = UV - vec2(.5);
	float radius = length(p);
	float line = 0.;
	if (kind == 0) {
		vec2 frame = abs(p - vec2(0.,.017)) - vec2(.127,.185);
		line = ink(abs(max(frame.x, frame.y)) - .021);
		line += ink(length(p - vec2(.057,.035)) - .026);
		line += ink(max(abs(p.x) - .191, abs(p.y - .206) - .02));
	} else if (kind == 1) {
		vec2 q = sqrt(abs(p) * vec2(1.1, .82));
		line = ink(q.x + q.y - .52);
	} else {
		float stem = max(abs(p.x) - .029, abs(p.y + .035) - .181);
		float point = max(abs(p.x) - .16, abs(p.y + abs(p.x) - .17) - .042);
		line = ink(min(stem, point));
	}
	vec3 gold = kind == 1 ? vec3(.95, .91, .51) : vec3(.55, .97, .94);
	vec3 dark = vec3(.007, .028, .039);
	float trim = ink(abs(radius - .338) - .016);
	ALBEDO = mix(dark, gold, max(trim * .84, min(line, 1.)));
	ALPHA = ink(radius - .38) * (examined ? .38 : .96);
}
