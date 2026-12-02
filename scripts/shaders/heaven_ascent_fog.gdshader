shader_type canvas_item;
render_mode blend_mix;

// Heaven Ascent Mist / Fog Concealment Shader (Godot 4.7 Mobile Vulkan)
// Ramps organically from soft drifting wisps into complete pale-mist screen coverage
// at peak climb (fog_density >= 0.85 covers 100% of screen corners so the atomic
// biome switch in BiomeEnvironmentHost is never visible on a clear frame).

uniform float fog_density : hint_range(0.0, 1.0) = 0.0;
uniform float time_offset : hint_range(0.0, 1000.0) = 0.0;
uniform vec4 mist_color : source_color = vec4(0.96, 0.98, 1.0, 1.0);
uniform vec4 warm_tint : source_color = vec4(1.0, 0.96, 0.86, 1.0);
uniform float warmth : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 uv) {
	vec2 i = floor(uv);
	vec2 f = fract(uv);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	if (fog_density <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		vec2 centered = UV - vec2(0.5);
		float aspect = SCREEN_PIXEL_SIZE.y / max(SCREEN_PIXEL_SIZE.x, 0.00001);
		centered.x *= aspect;
		float dist = length(centered);

		// Drifting multi-scale mist wisps
		vec2 drift_uv = UV * vec2(3.5, 2.2) + vec2(time_offset * 0.22, time_offset * 0.14);
		float n1 = value_noise(drift_uv);
		float n2 = value_noise(drift_uv * 2.1 - vec2(time_offset * 0.12, -time_offset * 0.18));
		float wisp = n1 * 0.65 + n2 * 0.35;

		// At low fog_density: soft radial mist blooming from top & center with wisp variation.
		// As fog_density approaches 0.75..1.0: coverage smoothly fills 100% of screen including corners.
		float radial = 1.0 - smoothstep(0.05, 0.95, dist);
		float wisp_layer = clamp(radial * 0.55 + wisp * 0.45 + (1.0 - UV.y) * 0.18, 0.0, 1.0);
		float uniform_fill = smoothstep(0.45, 0.85, fog_density);
		float alpha = clamp(mix(fog_density * (0.45 + 0.75 * wisp_layer), 1.0, uniform_fill) * smoothstep(0.0, 0.12, fog_density), 0.0, 1.0);

		// When fog_density >= 0.75, guarantee minimum opacity rises smoothly to >= 0.96 across entire screen
		float swap_floor = smoothstep(0.68, 0.86, fog_density);
		alpha = max(alpha, swap_floor * 0.985);

		vec3 col = mix(mist_color.rgb, warm_tint.rgb, warmth * 0.55 + wisp * warmth * 0.25);
		COLOR = vec4(col, alpha);
	}
}
