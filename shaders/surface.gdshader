shader_type spatial;
render_mode cull_disabled;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform int kind = 0;
uniform vec3 color_a : source_color = vec3(0.45, 0.3, 0.18);
uniform vec3 color_b : source_color = vec3(0.35, 0.22, 0.12);
uniform float scale = 1.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 p = (kind == 4 || kind == 6) ? vec2(wpos.x + wpos.z, wpos.y) * scale : wpos.xz * scale;
	float n = texture(noise_tex, p * 0.15).r;
	float n2 = texture(noise_tex, p * 1.5).r;
	vec3 c = color_a;
	float rough = 0.8;
	if (kind == 0) {
		vec2 q = p * vec2(1.0, 6.0);
		float row = floor(q.y);
		float off = hash(vec2(row, 3.0)) * 4.0;
		float plank = floor(q.x * 0.6 + off);
		float h = hash(vec2(plank, row));
		float grain = texture(noise_tex, vec2(p.x * 0.4, p.y * 12.0) + h).r;
		c = mix(color_b, color_a, 0.35 + 0.5 * h) * (0.8 + 0.35 * grain);
		float seam = step(0.94, fract(q.y)) + step(0.985, fract(q.x * 0.6 + off));
		c *= 1.0 - 0.35 * clamp(seam, 0.0, 1.0);
		c *= 0.85 + 0.2 * n;
		rough = 0.55 + 0.3 * n2;
	} else if (kind == 1) {
		vec2 q = floor(p * 2.0);
		float chk = mod(q.x + q.y, 2.0);
		c = mix(color_a, color_b, chk) * (0.85 + 0.2 * n);
		float grout = step(0.95, fract(p.x * 2.0)) + step(0.95, fract(p.y * 2.0));
		c *= 1.0 - 0.3 * clamp(grout, 0.0, 1.0);
		rough = 0.35 + 0.3 * n2;
	} else if (kind == 2) {
		c = color_a * (0.75 + 0.35 * n) * (0.9 + 0.1 * n2);
		rough = 0.95;
	} else if (kind == 3) {
		c = color_a * (0.85 + 0.2 * n);
		float stripe = step(0.92, fract(p.y * 0.5 + 0.02)) * step(abs(p.x), 0.12);
		c = mix(c, vec3(0.85, 0.82, 0.7), stripe);
		rough = 0.9;
	} else if (kind == 4) {
		float stripes = step(0.5, fract(p.x * 1.2));
		c = mix(color_a, color_b, stripes) * (0.88 + 0.18 * n);
		c *= 0.92 + 0.08 * step(0.5, fract(p.y * 8.0));
		rough = 0.85;
	} else if (kind == 5) {
		c = color_a * (0.9 + 0.15 * n);
		float border = smoothstep(0.0, 0.04, abs(fract(p.y * 0.1) - 0.5) - 0.42);
		c = mix(c, color_b, border);
		rough = 0.95;
	} else if (kind == 7) {
		vec2 q = wpos.xz;
		float row = floor(q.y / 1.2);
		float dz = min(mod(q.y, 1.2), 1.2 - mod(q.y, 1.2));
		float xo = q.x + mod(row, 2.0) * 1.25;
		float dx = min(mod(xo, 2.5), 2.5 - mod(xo, 2.5));
		float jn = texture(noise_tex, q * vec2(1.7, 1.3)).r;
		float band = 0.085 + 0.05 * (jn - 0.5);
		float joint = max(1.0 - smoothstep(band - 0.025, band + 0.006, dz), 1.0 - smoothstep(band - 0.025, band + 0.006, dx));
		float ring = max(smoothstep(band - 0.03, band, dz) - smoothstep(band, band + 0.012, dz), smoothstep(band - 0.03, band, dx) - smoothstep(band, band + 0.012, dx));
		vec2 sp = vec2(round(q.x / 0.3) * 0.3, round(q.y / 0.4) * 0.4);
		float screw = 1.0 - smoothstep(0.01, 0.016, length(q - sp));
		vec3 board = vec3(0.74, 0.745, 0.735) * (0.965 + 0.05 * n + 0.025 * n2);
		vec3 plaster = vec3(0.95, 0.945, 0.925) * (0.975 + 0.035 * n2);
		float compound = clamp(max(joint, screw), 0.0, 1.0);
		c = mix(board, plaster, compound) * (1.0 - 0.035 * ring);
		rough = mix(0.82, 0.96, compound);
	} else if (kind == 6) {
		vec2 q = p * vec2(1.0, 1.0);
		float stripes = step(0.5, fract(q.x * 0.8));
		c = mix(color_a, color_b, stripes);
		rough = 0.8;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
}
