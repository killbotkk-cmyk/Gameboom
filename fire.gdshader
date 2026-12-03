shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 hot_color : source_color = vec4(1.0, 0.96, 0.7, 1.0);
uniform vec4 mid_color : source_color = vec4(1.0, 0.42, 0.06, 1.0);
uniform vec4 cool_color : source_color = vec4(0.5, 0.05, 0.01, 1.0);
uniform float scroll_speed : hint_range(0.0, 3.0) = 0.7;
uniform float turbulence : hint_range(0.0, 1.0) = 0.55;
uniform float intensity : hint_range(0.0, 4.0) = 1.6;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm2(vec2 p) {
	float value = 0.0;
	float amplitude = 0.5;
	for (int i = 0; i < 4; i++) {
		value += amplitude * noise2(p);
		p *= 2.07;
		amplitude *= 0.5;
	}
	return value;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float distance_from_center = length(p);
	float noise_value = fbm2(p * 2.6 + vec2(0.0, -TIME * scroll_speed));
	float mask = 1.0 - smoothstep(0.2, 1.0, distance_from_center + (noise_value - 0.5) * turbulence);
	float heat = clamp(1.0 - distance_from_center * 0.85 + (noise_value - 0.5) * 0.5, 0.0, 1.0);
	vec3 color = mix(cool_color.rgb, mid_color.rgb, smoothstep(0.05, 0.55, heat));
	color = mix(color, hot_color.rgb, smoothstep(0.5, 1.0, heat));
	ALBEDO = color * (0.8 + heat * intensity);
	ALPHA = clamp(mask, 0.0, 1.0) * COLOR.a;
}
