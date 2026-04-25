shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 dirt_color : source_color = vec4(0.35, 0.18, 0.08, 1.0);
uniform float dirt : hint_range(0.0, 1.0) = 1.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.35;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float emission_strength : hint_range(0.0, 8.0) = 0.0;
uniform vec4 emission_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float dirt_scale : hint_range(1.0, 40.0) = 14.0;
uniform float sheen : hint_range(0.0, 1.0) = 0.1;

// Procedural noise for dirt splotches.
float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * value_noise(p);
		p *= 2.02;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV * dirt_scale;
	float n = fbm(uv);
	float dirty = smoothstep(1.0 - dirt * 0.9 - 0.05, 1.0 - dirt * 0.9 + 0.15, n + dirt * 0.4);
	vec3 albedo = mix(base_color.rgb, dirt_color.rgb, clamp(dirty, 0.0, 1.0));
	ALBEDO = albedo;
	ROUGHNESS = mix(roughness, 0.8, dirty);
	METALLIC = metallic;
	EMISSION = emission_color.rgb * emission_strength;
	SPECULAR = sheen;
}
