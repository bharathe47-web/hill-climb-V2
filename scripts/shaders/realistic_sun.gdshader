shader_type canvas_item;
render_mode blend_mix;

// Realistic Atmospheric Sun Shader
// Continuous Gaussian solar core + smooth multi-band exponential atmospheric scattering.
// Zero circular hard edges, zero stepped rings, zero outer quad cutoff artifacts.

uniform vec4 core_color : source_color = vec4(1.0, 0.99, 0.95, 1.0);
uniform vec4 limb_color : source_color = vec4(1.0, 0.91, 0.64, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, 0.85, 0.52, 1.0);
uniform float disc_radius : hint_range(0.02, 0.25) = 0.068;
uniform float glow_strength : hint_range(0.0, 1.5) = 0.65;
uniform float glow_falloff : hint_range(2.0, 14.0) = 4.4;
uniform float sun_visibility : hint_range(0.0, 1.0) = 1.0;
uniform bool ignore_texture_alpha = false;

void fragment() {
	vec4 base_mod = COLOR;
	float d = length(UV - vec2(0.5)) * 2.0;

	// Soft luminous solar core + gentle Gaussian limb falloff (no hard circle rim)
	float sigma = max(0.015, disc_radius);
	float core_gauss = exp(-(d * d) / (sigma * sigma * 0.82));
	float limb_gauss = exp(-(d * d) / (sigma * sigma * 3.1));

	// Continuous exponential atmospheric corona fading smoothly to zero inside quad bounds
	float inner_bloom = exp(-d * (glow_falloff * 1.55)) * 0.62;
	float outer_bloom = exp(-d * (glow_falloff * 0.68)) * 0.34;
	float edge_fade = 1.0 - smoothstep(0.48, 0.96, d);

	float raw_glow = (inner_bloom + outer_bloom) * glow_strength * edge_fade;
	float raw_disc = clamp(core_gauss * 0.94 + limb_gauss * 0.50, 0.0, 1.0) * (1.0 - smoothstep(0.42, 0.90, d));

	float out_alpha = clamp(raw_disc + raw_glow * (1.0 - raw_disc * 0.65), 0.0, 1.0);
	float heat = clamp(core_gauss * 0.88 + limb_gauss * 0.34, 0.0, 1.0);
	vec3 warm_rgb = mix(glow_color.rgb, limb_color.rgb, clamp(limb_gauss * 0.82 + inner_bloom * 0.42, 0.0, 1.0));
	vec3 out_rgb = mix(warm_rgb, core_color.rgb, heat);

	float vis_a = ignore_texture_alpha ? sun_visibility : (base_mod.a * sun_visibility);
	COLOR = vec4(out_rgb * base_mod.rgb, out_alpha * vis_a);
}
