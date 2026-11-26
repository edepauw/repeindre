shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform vec3 tint : source_color = vec3(0.13, 0.3, 0.62);
uniform int shape = 0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float seed = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = 0.0;
	if (shape == 0) {
		vec2 q = p * vec2(1.0, 0.55);
		float sole = 1.0 - smoothstep(0.55, 0.62, length(q * vec2(1.6, 1.0) - vec2(0.0, 0.08)));
		float heel = 1.0 - smoothstep(0.32, 0.38, length((p - vec2(0.0, -0.62)) * vec2(1.5, 1.6)));
		float toes = 0.0;
		for (int i = 0; i < 4; i++) {
			vec2 c = vec2(-0.22 + float(i) * 0.15, 0.78 - abs(float(i) - 1.2) * 0.06);
			toes = max(toes, 1.0 - smoothstep(0.08, 0.11, length(p - c)));
		}
		a = max(max(sole * step(-0.3, p.y), heel), toes);
		a *= 0.85;
	} else if (shape == 1) {
		float n = texture(noise_tex, UV * 1.3 + vec2(seed)).r;
		float d = length(p);
		a = 1.0 - smoothstep(0.55, 0.7, d + (n - 0.5) * 0.7);
		float drip = step(abs(p.x - (n - 0.5)), 0.06) * step(p.y, 0.0) * step(-0.95 + n * 0.3, p.y);
		a = max(a, drip);
	} else if (shape == 2) {
		float n = texture(noise_tex, UV * 0.9 + vec2(seed)).r;
		a = 1.0 - smoothstep(0.75, 0.95, length(p) + (n - 0.5) * 0.5);
	}
	if (a < 0.5) {
		discard;
	}
	ALBEDO = tint;
	ROUGHNESS = 0.45;
}
