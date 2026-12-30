shader_type canvas_item;
render_mode unshaded;

// Battle painting. The combatants stand on the sharp band at v = 0.79.
// Keep this pass off the sprites, damage numbers, controls and portraits.
uniform float depth_scale = 1.0;

void fragment() {
	vec2 p = UV;
	float ground = p.y * depth_scale;
	// The camera keeps the actors in focus and rolls off toward the near edge.
	float near_d = max(0.0, ground - 0.84);
	p.y = min(ground,0.84) + 0.157 * (1.0 - exp(-near_d / 0.157));
	float foreground = smoothstep(0.86,1.15,ground);
	p.x = 0.5 + (p.x-0.5)*(1.0-0.05*foreground);
	float far = 1.0 - smoothstep(0.38, 0.74, p.y);
	float edge = smoothstep(0.25, 0.52, abs(p.x - 0.5));
	float blur = far * (1.0 - 0.38 * edge) + 1.3 * foreground;
	vec2 r = TEXTURE_PIXEL_SIZE * blur * 4.2;
	vec3 c = texture(TEXTURE, p).rgb * 0.2;
	for (int i=0; i<12; i++) {
		float t = float(i) * 2.39996;
		vec2 d = vec2(cos(t), sin(t)) * sqrt((float(i)+0.5)/12.0);
		c += texture(TEXTURE, p + d * r).rgb * (0.8/12.0);
	}
	float lane = p.x - 0.28*p.y + sin(TIME*0.39)*0.012;
	float sun = 1.0 - smoothstep(0.012,0.17,abs(lane - 0.16));
	float light = sun * (0.82 + 0.18*cos(91.0*lane)) * (1.0-smoothstep(0.48,0.86,p.y));
	c = mix(c, vec3(0.52,0.68,0.75), 0.13*far);
	c *= 1.0 - 0.22 * edge - 0.23 * foreground;
	c = mix(c,c * vec3(0.76,0.75,1.08),edge*0.46+foreground*0.48);
	c += light * vec3(0.16,0.123,0.064);
	COLOR = vec4(c, 1.0);
}
