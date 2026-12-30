shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;

uniform vec2 offset;
uniform float curtain;
uniform bool grove;
uniform bool tower;
uniform bool interior;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;

float hash(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float noise(vec2 p) {
	vec2 q = floor(p);
	vec2 k = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(q), hash(q + vec2(1, 0)), k.x),
			mix(hash(q + vec2(0, 1)), hash(q + vec2(1, 1)), k.x), k.y);
}

// Slow, independent layers of pollen at two distances from the lens.
float dust(vec2 coord, float time) {
	vec2 drift = coord + vec2(-.13, .22) * time;
	vec2 id = floor(drift);
	float seed = hash(id);
	vec2 center = .26 + .48 * vec2(seed, hash(id + 4.28));
	center.x += .16 * sin(time + seed * 38.0);
	float r = length(fract(drift) - center);
	float pulse = .54 + .46 * sin(time * 1.7 + seed * 29.0);
	return (1.0 - smoothstep(.006, .026, r) + .21 * exp(-27.0 * r)) * pulse;
}

void fragment() {
	vec2 uv = UV + offset;
	float t = TIME;
	// Forward+ reverse-Z. Stop light at the first opaque surface, including
	// the cutout actors. Branch shadows are projected in world coordinates.
	float depth = texture(scene_depth, SCREEN_UV).r;
	vec4 camera_pos = INV_PROJECTION_MATRIX * vec4(SCREEN_UV*2.-1., depth, 1.);
	vec3 view_pos = camera_pos.xyz / camera_pos.w;
	vec3 world = (INV_VIEW_MATRIX * vec4(view_pos,1.)).xyz;
	// Keep the projected light continuous across lintels, door slabs and
	// their registered wall. Retain actual depth on the path and horizon.
	float wall = interior ? 0. : smoothstep(6.,7.3,-world.z)*(1.-smoothstep(11.8,15.,-world.z));
	float air = smoothstep(13.,52.,mix(-view_pos.z,38.,wall));
	float floor_mask = 1.-smoothstep(.16,.92,abs(world.y));
	float head = smoothstep(.62,1.55,world.y) * (1.-smoothstep(4.,7.,-world.z));
	// Narrow rays and broad shafts change optical length through the relief.
	float skew = UV.x - UV.y * .34 + sin(offset.x * 1.7) * .12;
	float ray = noise(vec2(skew * 22.0, t * .11));
	ray *= noise(vec2(5.0 * skew + 1.3, t * .086));
	float shafts = (.006 + ray * (grove ? .18 : .12)) * (1.0 - smoothstep(.12, .87, uv.y));
	// A bright slit in the canopy, with finer streaks at the edges.
	float beam = skew - (grove ? .13 : .17);
	shafts += exp(-beam*beam*320.) * (.053 + .14 * noise(vec2(skew*96.,t*.09)))
		* (1.0 - smoothstep(.44, .78, uv.y));
	shafts *= (1.0 - smoothstep(.49, .89, skew))*(.39+1.33*air)*(1.-.69*head);
	shafts *= grove ? .74 : .48;
	vec2 projected = world.xz + world.y * vec2(.59,.90);
	vec2 floor_uv = projected * vec2(1.21,.84) + vec2(.18, .08) * t;
	float leaves = noise(floor_uv + sin(floor_uv.yx * .8 + t * .55) * .32);
	leaves = .65 * leaves + .35 * noise(floor_uv * .39);
	float ground = (1.-smoothstep(5.,7.,abs(world.z))) * (.28+.72*floor_mask);
	float shadow = smoothstep(.49, .75, leaves) * ground * .22;
	float sun = shafts + ground * (1.0 - smoothstep(.21, .46, leaves)) * .019;
	float motes = dust(uv * vec2(21, 12), t) + .68 * dust((UV + 1.24 * offset) * vec2(13, 7), t * .67);
	motes *= .28 + 1.9 * shafts;
	if (interior) {
		shadow *= .18;
		sun *= .55;
		motes *= .72;
	}
	vec3 glow = tower ? vec3(.64, .88, 1.0) : vec3(1.0, .90, .71);
	float edge = smoothstep(.33, .69, length(SCREEN_UV - .5)) * .34;
	float dark = min(shadow + edge, .44);
	float lit = min(sun + motes, .90);
	float opacity = lit + dark;
	vec3 color = (glow * lit + vec3(.013, .037, .058) * dark) / max(opacity, .0001);
	// Composite the transition over the translucent dust in premultiplied
	// space. Otherwise even near-invisible particles become opaque blotches.
	float a = min(opacity, .95);
	float coverage = mix(a, 1.0, curtain);
	ALBEDO = mix(color * a, vec3(.006, .019, .022), curtain) / max(coverage, .0001);
	ALPHA = coverage;
}
