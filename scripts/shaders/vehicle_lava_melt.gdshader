shader_type canvas_item;

// Thermal melt distortion applied to vehicle visuals while sinking into lava.
uniform float melt_progress : hint_range(0.0, 1.0) = 0.0;
uniform float distortion_strength : hint_range(0.0, 0.12) = 0.045;
uniform vec2 scroll_velocity = vec2(0.0, -0.85);
uniform vec4 magma_tint : source_color = vec4(1.0, 0.36, 0.08, 1.0);

void fragment() {
	vec2 uv = UV;
	float t = TIME;
	float wave_x = sin(uv.y * 22.0 + t * 14.0) * 0.018 + cos(uv.y * 9.0 - t * 8.0) * 0.012;
	float wave_y = sin(uv.x * 16.0 + t * 11.0 + scroll_velocity.y * t) * 0.016;
	vec2 warped_uv = clamp(uv + vec2(wave_x, wave_y) * (distortion_strength / 0.045) * melt_progress, vec2(0.0), vec2(1.0));

	// Progressive bottom-up melt dissolve
	float bottom_factor = clamp((uv.y - (1.0 - melt_progress * 1.15)) * 4.5, 0.0, 1.0);
	vec4 tex = texture(TEXTURE, warped_uv);
	vec3 glowing = mix(tex.rgb, magma_tint.rgb * 1.35, melt_progress * (0.45 + 0.55 * bottom_factor));
	float fade_alpha = tex.a * (1.0 - melt_progress * 0.85 * bottom_factor);
	COLOR = vec4(glowing, fade_alpha);
}
