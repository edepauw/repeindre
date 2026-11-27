shader_type spatial;
render_mode cull_disabled;

uniform sampler2D mask : filter_nearest, repeat_disable, hint_default_black;
uniform sampler2D palette : source_color, filter_nearest;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 paint_color : source_color = vec3(0.95, 0.93, 0.87);
uniform vec3 dirty_color : source_color = vec3(0.74, 0.69, 0.55);
uniform float full = 0.0;
uniform float seed = 0.0;
uniform vec2 wall_size = vec2(4.0, 2.6);
uniform float wet = 0.0;

vec4 tap(ivec2 p, ivec2 ts) {
	p = clamp(p, ivec2(0), ts - 1);
	float v = texelFetch(mask, p, 0).r * 255.0;
	if (v < 0.5) {
		return vec4(0.0);
	}
	if (v > 254.5) {
		return vec4(0.0, 0.0, 0.0, -1.0);
	}
	return vec4(texelFetch(palette, ivec2(int(v + 0.5) - 1, 0), 0).rgb, 1.0);
}

float sample_mask(vec2 uv, ivec2 ts, float wgt, inout vec3 col_sum, inout float k_sum) {
	vec2 st = uv * vec2(ts) - 0.5;
	ivec2 i0 = ivec2(floor(st));
	vec2 f = fract(st);
	vec4 a = tap(i0, ts);
	vec4 b = tap(i0 + ivec2(1, 0), ts);
	vec4 c = tap(i0 + ivec2(0, 1), ts);
	vec4 d = tap(i0 + ivec2(1, 1), ts);
	float wa = (1.0 - f.x) * (1.0 - f.y);
	float wb = f.x * (1.0 - f.y);
	float wc = (1.0 - f.x) * f.y;
	float wd = f.x * f.y;
	float cov = wa * abs(a.a) + wb * abs(b.a) + wc * abs(c.a) + wd * abs(d.a);
	float ka = wa * max(a.a, 0.0);
	float kb = wb * max(b.a, 0.0);
	float kc = wc * max(c.a, 0.0);
	float kd = wd * max(d.a, 0.0);
	float k = ka + kb + kc + kd;
	vec3 col = a.rgb * ka + b.rgb * kb + c.rgb * kc + d.rgb * kd;
	col_sum += col * wgt;
	k_sum += k * wgt;
	return cov * wgt;
}

void fragment() {
	vec2 wuv = UV * wall_size;
	float n1 = texture(noise_tex, wuv * 0.23 + vec2(seed, seed * 0.7)).r;
	float n2 = texture(noise_tex, wuv * 1.3 + vec2(seed * 3.1, 0.2)).r;
	float n3 = texture(noise_tex, wuv * vec2(0.9, 0.07) + vec2(seed * 1.7, 0.0)).r;
	float n4 = texture(noise_tex, wuv * 4.5 + vec2(0.3, seed)).r;
	float fiber = texture(noise_tex, wuv * vec2(9.0, 2.5) + vec2(seed * 0.37, 0.0)).r;
	vec3 board = vec3(0.74, 0.745, 0.735) * (0.965 + 0.05 * n1 + 0.025 * fiber);
	board = mix(board, vec3(0.74, 0.74, 0.72), 0.25 * smoothstep(0.55, 0.8, n3));
	float bx = mod(wuv.x, 1.2);
	float dv = min(bx, 1.2 - bx);
	float dh = wall_size.y > 2.52 ? abs(wuv.y - 2.5) : 10.0;
	float jn_v = texture(noise_tex, vec2(wuv.y * 1.7, floor(wuv.x / 1.2 + 0.5) * 3.1 + seed)).r;
	float jn_h = texture(noise_tex, vec2(wuv.x * 1.7, 7.3 + seed)).r;
	float band_v = 0.085 + 0.05 * (jn_v - 0.5) + 0.015 * (n2 - 0.5);
	float band_h = 0.085 + 0.05 * (jn_h - 0.5) + 0.015 * (n2 - 0.5);
	float joint = max(1.0 - smoothstep(band_v - 0.025, band_v + 0.006, dv), 1.0 - smoothstep(band_h - 0.025, band_h + 0.006, dh));
	float ring = max(smoothstep(band_v - 0.03, band_v, dv) - smoothstep(band_v, band_v + 0.012, dv), smoothstep(band_h - 0.03, band_h, dh) - smoothstep(band_h, band_h + 0.012, dh));
	float tape = max(1.0 - smoothstep(0.024, 0.027, dv), 1.0 - smoothstep(0.024, 0.027, dh));
	vec2 screw_grid = vec2(0.6, 0.3);
	vec2 sp = vec2(round(wuv.x / screw_grid.x) * screw_grid.x, round((wuv.y - 0.15) / screw_grid.y) * screw_grid.y + 0.15);
	vec2 sd = (wuv - sp) * vec2(1.0, 0.75);
	float screw = 1.0 - smoothstep(0.01, 0.015 + 0.006 * n4, length(sd));
	screw *= step(0.04, wuv.y) * step(wuv.y, wall_size.y - 0.04);
	vec3 plaster = vec3(0.95, 0.945, 0.925) *(0.975 + 0.035 * n4 + 0.02 * fiber);
	plaster -= vec3(0.025) * smoothstep(0.6, 0.9, texture(noise_tex, wuv * vec2(6.0, 0.8) + vec2(seed)).r);
	float compound = clamp(max(joint, screw), 0.0, 1.0);
	vec3 dirty = mix(board, plaster, compound);
	dirty = mix(dirty, dirty * 0.97, tape * joint * 0.6);
	dirty *= 1.0 - 0.035 * ring;
	dirty *= 1.0 - 0.06 * (1.0 - smoothstep(0.0, 0.08, UV.y));
	ivec2 ts = textureSize(mask, 0);
	vec2 px = 1.0 / vec2(ts);
	vec3 col_sum = vec3(0.0);
	float k_sum = 0.0;
	float m = sample_mask(UV, ts, 0.4, col_sum, k_sum);
	m += sample_mask(UV + vec2(px.x, 0.0), ts, 0.15, col_sum, k_sum);
	m += sample_mask(UV - vec2(px.x, 0.0), ts, 0.15, col_sum, k_sum);
	m += sample_mask(UV + vec2(0.0, px.y), ts, 0.15, col_sum, k_sum);
	m += sample_mask(UV - vec2(0.0, px.y), ts, 0.15, col_sum, k_sum);
	vec3 base_paint = k_sum > 0.0005 ? col_sum / k_sum : paint_color;
	base_paint = mix(base_paint, paint_color, full);
	float edge = (texture(noise_tex, wuv * 3.5 + vec2(seed)).r - 0.5) * 0.3;
	float a = smoothstep(0.42, 0.58, m + edge);
	float fill_noise = texture(noise_tex, wuv * 0.6 + vec2(seed * 2.3, seed)).r;
	a = max(a, step(fill_noise, full * 1.08 - 0.04));
	vec3 paint = base_paint * (0.97 + 0.05 * texture(noise_tex, wuv * vec2(0.25, 6.0)).r);
	ALBEDO = mix(dirty, paint, a);
	ROUGHNESS = mix(mix(0.82, 0.96, compound), 0.5 - wet * 0.3, a);
	SPECULAR = mix(0.15, 0.45, a);
}
