shader_type canvas_item;
render_mode blend_mix;

// Lightweight 2.5D atmospheric ridge & slope depth shader for distant mountain/hill silhouettes.
// Preserves vertex/polygon COLOR so biome theme tinting (Countryside/Heaven/Hell) works seamlessly.

uniform vec3 ridge_light_tint : source_color = vec3(1.0, 0.96, 0.88);
uniform vec3 valley_mist_tint : source_color = vec3(0.76, 0.86, 0.96);
uniform float ridge_highlight : hint_range(0.0, 0.5) = 0.22;
uniform float mist_strength : hint_range(0.0, 0.7) = 0.34;
uniform float top_y : hint_range(-400.0, 600.0) = 80.0;
uniform float bottom_y : hint_range(200.0, 1800.0) = 720.0;

varying vec2 v_local_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	v_local_pos = VERTEX;
}

void fragment() {
	float h_t = clamp((v_local_pos.y - top_y) / max(1.0, bottom_y - top_y), 0.0, 1.0);
	// Multi-octave rocky/treeline strata grain without external textures
	float n1 = value_noise(v_local_pos * vec2(0.012, 0.022));
	float n2 = value_noise(v_local_pos * vec2(0.045, 0.060));
	float slope_grain = (n1 * 0.65 + n2 * 0.35) - 0.5;
	// Upper-left sunlight falloff toward lower slopes
	float crest_glow = (1.0 - smoothstep(0.0, 0.42, h_t)) * ridge_highlight;
	vec3 base = COLOR.rgb * (1.0 + slope_grain * 0.20);
	base = mix(base, base * ridge_light_tint + vec3(0.08, 0.07, 0.04), crest_glow);
	// Atmospheric valley haze near the base
	float haze = smoothstep(0.28, 0.95, h_t) * mist_strength;
	base = mix(base, valley_mist_tint, haze);
	COLOR = vec4(clamp(base, 0.0, 1.0), COLOR.a);
}
