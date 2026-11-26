shader_type spatial;
render_mode cull_disabled;

uniform sampler2D progress : filter_nearest, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float face_width = 20.4;
uniform float spacing = 4.0;
uniform float floors = 100.0;
uniform bool use_progress = true;
uniform float y_offset = 0.0;
uniform vec3 stone : source_color = vec3(0.70, 0.64, 0.55);
uniform float time_glow = 0.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float x = UV.x * face_width;
	float y = wpos.y + y_offset;
	float fl = floor(y / spacing);
	float ly = mod(y, spacing);
	float colw = face_width / 4.0;
	float col = floor(x / colw);
	float lx = mod(x, colw);
	float n1 = texture(noise_tex, vec2(x * 0.08, y * 0.01)).r;
	float n2 = texture(noise_tex, vec2(x * 0.5, y * 0.04)).r;
	vec3 base = stone * (0.82 + 0.3 * n1);
	base *= 1.0 - 0.25 * smoothstep(0.55, 0.85, n2) * smoothstep(1.0, 3.5, ly);
	float cornice = 1.0 - step(0.28, ly);
	base = mix(base, base * 0.72, cornice);
	base = mix(base, base * 1.12, step(3.75, ly));
	vec3 albedo = base;
	vec3 emit = vec3(0.0);
	float rough = 0.9;
	float metal = 0.0;
	bool in_win = ly > 0.95 && ly < 3.05 && lx > 1.35 && lx < colw - 1.35 && fl >= 1.0 && fl <= floors;
	bool frame = ly > 0.85 && ly < 3.15 && lx > 1.25 && lx < colw - 1.25 && fl >= 1.0 && fl <= floors;
	if (frame && !in_win) {
		albedo = vec3(0.86, 0.83, 0.76);
		rough = 0.7;
	}
	if (in_win) {
		vec4 pr = vec4(0.0);
		if (use_progress) {
			pr = texelFetch(progress, ivec2(int(col), int(fl) - 1), 0);
		} else {
			float h = hash(vec2(col + 17.0 * floor(wpos.x + wpos.z), fl));
			pr = h > 0.82 ? vec4(1.0, 0.78, 0.5, 0.5) : vec4(0.0);
		}
		float mull = step(abs(lx - colw * 0.5), 0.05) + step(abs(ly - 2.2), 0.04);
		vec3 glass = vec3(0.08, 0.1, 0.13) + vec3(0.25, 0.22, 0.3) * smoothstep(0.2, 0.9, n1) * 0.5;
		if (pr.a > 0.9) {
			vec3 c = pr.rgb;
			albedo = c * 0.5;
			emit = c * c * (0.85 + 0.12 * sin(time_glow + fl));
			rough = 0.3;
		} else if (pr.a > 0.4) {
			albedo = vec3(0.2, 0.16, 0.1);
			emit = vec3(1.0, 0.7, 0.4) * 0.55;
		} else if (pr.a > 0.1) {
			albedo = glass * 1.2;
			rough = 0.15;
			metal = 0.6;
		} else {
			albedo = glass * 0.7;
			rough = 0.25;
			metal = 0.5;
		}
		albedo = mix(albedo, vec3(0.85, 0.82, 0.75), clamp(mull, 0.0, 1.0));
		emit *= 1.0 - clamp(mull, 0.0, 1.0);
	}
	ALBEDO = albedo;
	EMISSION = emit;
	ROUGHNESS = rough;
	METALLIC = metal;
}
