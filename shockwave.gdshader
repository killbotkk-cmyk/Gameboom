shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 wave_color : source_color = vec4(1.0, 0.8, 0.45, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 1.0, 0.95, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float thickness : hint_range(0.01, 1.0) = 0.25;
uniform float distortion : hint_range(0.0, 1.0) = 0.18;
uniform float noise_scale = 3.5;
uniform float noise_speed = 1.4;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;
uniform float rim_power : hint_range(0.5, 8.0) = 2.2;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	float x00 = mix(n000, n100, u.x);
	float x10 = mix(n010, n110, u.x);
	float x01 = mix(n001, n101, u.x);
	float x11 = mix(n011, n111, u.x);
	return mix(mix(x00, x10, u.y), mix(x01, x11, u.y), u.z);
}

float fbm(vec3 p) {
	float value = 0.0;
	float amplitude = 0.5;
	for (int i = 0; i < 4; i++) {
		value += amplitude * vnoise(p);
		p *= 2.03;
		amplitude *= 0.5;
	}
	return value;
}

void vertex() {
	vec3 direction = normalize(VERTEX);
	float turbulence = fbm(direction * noise_scale + vec3(0.0, TIME * noise_speed, TIME * noise_speed * 0.37));
	float radius = mix(0.012, 1.0, progress) * (1.0 + (turbulence - 0.5) * distortion);
	VERTEX = direction * radius;
}

void fragment() {
	vec3 view_normal = normalize(NORMAL);
	float fresnel = pow(1.0 - abs(dot(view_normal, VIEW)), rim_power);
	float turbulence = fbm(view_normal * noise_scale * 2.0 + vec3(TIME * noise_speed * 0.5));
	float fade = pow(1.0 - progress, 1.5);
	float band = smoothstep(0.0, 0.08, progress);
	float alpha = clamp(fresnel * (0.55 + 0.75 * turbulence) * fade * band * opacity, 0.0, 1.0);
	vec3 color = mix(wave_color.rgb, core_color.rgb, clamp(fresnel * 1.2, 0.0, 1.0));
	ALBEDO = color * (1.4 + 2.6 * fresnel);
	ALPHA = alpha;
}
