shader_type spatial;
render_mode cull_disabled;

uniform sampler2D mask : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 paint_color : source_color = vec3(0.95, 0.93, 0.87);
uniform vec3 dirty_color : source_color = vec3(0.74, 0.69, 0.55);
uniform float full = 0.0;
uniform float seed = 0.0;
uniform vec2 wall_size = vec2(4.0, 2.6);
uniform float wet = 0.0;

void fragment() {
	vec2 wuv = UV * wall_size;
	float n1 = texture(noise_tex, wuv * 0.23 + vec2(seed, seed * 0.7)).r;
	float n2 = texture(noise_tex, wuv * 1.3 + vec2(seed * 3.1, 0.2)).r;
	float n3 = texture(noise_tex, wuv * vec2(0.9, 0.07) + vec2(seed * 1.7, 0.0)).r;
	float n4 = texture(noise_tex, wuv * 4.5 + vec2(0.3, seed)).r;
	vec3 dirty = dirty_color * (0.86 + 0.2 * n1);
	dirty -= vec3(0.07, 0.06, 0.03) * smoothstep(0.6, 0.85, n2);
	float top = smoothstep(0.72, 1.0, UV.y);
	dirty *= 1.0 - 0.22 * top * n3;
	dirty *= 1.0 - 0.18 * (1.0 - smoothstep(0.0, 0.1, UV.y));
	dirty *= 0.95 + 0.05 * step(0.5, fract(wuv.x * 3.0 + n4 * 0.08));
	dirty -= vec3(0.03, 0.03, 0.02) * smoothstep(0.5, 0.9, n4);
	vec2 px = 1.0 / vec2(textureSize(mask, 0));
	float m = texture(mask, UV).r * 0.4;
	m += texture(mask, UV + vec2(px.x, 0.0)).r * 0.15;
	m += texture(mask, UV - vec2(px.x, 0.0)).r * 0.15;
	m += texture(mask, UV + vec2(0.0, px.y)).r * 0.15;
	m += texture(mask, UV - vec2(0.0, px.y)).r * 0.15;
	float edge = (texture(noise_tex, wuv * 3.5 + vec2(seed)).r - 0.5) * 0.3;
	float a = smoothstep(0.42, 0.58, m + edge);
	float fill_noise = texture(noise_tex, wuv * 0.6 + vec2(seed * 2.3, seed)).r;
	a = max(a, step(fill_noise, full * 1.08 - 0.04));
	vec3 paint = paint_color * (0.97 + 0.05 * texture(noise_tex, wuv * vec2(0.25, 6.0)).r);
	ALBEDO = mix(dirty, paint, a);
	ROUGHNESS = mix(0.93, 0.5 - wet * 0.3, a);
	SPECULAR = mix(0.15, 0.45, a);
}
