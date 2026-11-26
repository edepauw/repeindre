shader_type spatial;

uniform float seed = 0.0;
uniform vec3 c1 : source_color = vec3(0.8, 0.3, 0.2);
uniform vec3 c2 : source_color = vec3(0.2, 0.4, 0.7);
uniform vec3 c3 : source_color = vec3(0.95, 0.85, 0.5);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 13.1) * 43758.5453);
}

void fragment() {
	vec2 p = UV;
	vec3 col = c3;
	for (int i = 0; i < 6; i++) {
		vec2 c = vec2(hash(vec2(float(i), 1.0)), hash(vec2(float(i), 2.0)));
		float r = 0.08 + 0.2 * hash(vec2(float(i), 3.0));
		float d = length((p - c) * vec2(1.0, 0.8));
		float m = 1.0 - smoothstep(r, r + 0.01, d);
		col = mix(col, i % 2 == 0 ? c1 : c2, m * 0.9);
	}
	float stroke = step(0.97, fract((p.x + p.y * 0.3 + seed) * 7.0));
	col = mix(col, vec3(0.1), stroke * 0.6);
	ALBEDO = col;
	ROUGHNESS = 0.6;
	EMISSION = col * 0.05;
}
