shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float height01 = 0.0;
uniform float t_off = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 p = vec2(UV.x, 1.0 - UV.y);
	float hz = mix(0.75, 0.05, height01);
	vec3 sky_top = vec3(0.32, 0.45, 0.75);
	vec3 sky_low = vec3(1.0, 0.7, 0.45);
	vec3 col = mix(sky_top, sky_low, smoothstep(0.0, hz + 0.1, p.y));
	float x = p.x * 12.0 + t_off;
	float bh = hz + 0.04 + 0.22 * hash(vec2(floor(x), 1.0)) * (1.0 - height01 * 0.8);
	if (p.y > bh) {
		col = mix(vec3(0.18, 0.16, 0.24), vec3(0.32, 0.26, 0.3), hash(vec2(floor(x), 2.0)));
		vec2 w = fract(vec2(x * 3.0, p.y * 30.0));
		if (w.x > 0.4 && w.x < 0.8 && w.y > 0.3 && w.y < 0.7 && hash(floor(vec2(x * 3.0, p.y * 30.0))) > 0.6) {
			col = vec3(1.0, 0.8, 0.5);
		}
	}
	float frame = step(abs(p.x - 0.5), 0.015) + step(abs(p.y - 0.35), 0.02);
	col = mix(col, vec3(0.9, 0.88, 0.82), clamp(frame, 0.0, 1.0));
	ALBEDO = col * 1.15;
}
