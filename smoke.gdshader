shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 smoke_color : source_color = vec4(0.12, 0.11, 0.1, 1.0);
uniform float noise_scale : hint_range(1.0, 10.0) = 3.2;
uniform float noise_speed : hint_range(0.0, 2.0) = 0.12;
uniform float softness : hint_range(0.1, 1.0) = 0.55;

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
	float noise_value = fbm2(p * noise_scale + vec2(TIME * noise_speed, TIME * noise_speed * 0.4));
	float mask = 1.0 - smoothstep(0.15, 1.0, distance_from_center + (noise_value - 0.5) * softness);
	vec3 color = smoke_color.rgb * (0.65 + noise_value * 0.7);
	ALBEDO = color;
	ALPHA = clamp(mask, 0.0, 1.0) * COLOR.a;
}
