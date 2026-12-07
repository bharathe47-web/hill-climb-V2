shader_type canvas_item;

// Realistic submerge & char shader:
// 1) char_progress (0..1): metal scorches and heats up visibly before dissolving.
// 2) submerge_fraction (0..1): per-part waterline cut driven by real world-Y vs lava surface,
//    keeping unsubmerged metal solid until it dips beneath the churning magma.
uniform float char_progress : hint_range(0.0, 1.0) = 0.0;
uniform float submerge_fraction : hint_range(0.0, 1.0) = 0.0;
uniform float melt_progress : hint_range(0.0, 1.0) = 0.0;
uniform vec2 local_down = vec2(0.0, 1.0);
uniform float distortion_strength : hint_range(0.0, 0.12) = 0.045;
uniform vec2 scroll_velocity = vec2(0.0, -0.85);
uniform vec4 magma_tint : source_color = vec4(1.0, 0.36, 0.08, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 3; i++) {
		v += amp * value_noise(p);
		p *= 2.03;
		amp *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;
	float dist_scale = distortion_strength / 0.045;
	float n_edge = fbm(vec2(uv.x * 13.0 + 1.7, uv.y * 10.0 - t * 0.65));

	// Project UV onto world downward vector so the lava waterline stays horizontal regardless of
	// vehicle pitch or wheel spin angle (0.0 = highest world point of part, 1.0 = lowest).
	vec2 ldown = normalize(local_down);
	float span = abs(ldown.x) + abs(ldown.y);
	float v_down = clamp(dot(uv - vec2(0.5), ldown) / max(span, 0.001) + 0.5, 0.0, 1.0);

	// Waterline sits at v_down = 1.0 - submerge_fraction.
	float cut_line = 1.0 - clamp(submerge_fraction, 0.0, 1.0);
	float wavy_cut = cut_line + (n_edge - 0.5) * 0.14 * step(0.01, submerge_fraction);

	// Thermal distortion intensifies right along and below the submerge line (zero during char pre-stage).
	float below_line = smoothstep(wavy_cut - 0.14, wavy_cut + 0.06, v_down) * smoothstep(0.0, 0.08, submerge_fraction);
	float wave_x = sin(uv.y * 24.0 + t * 14.0) * 0.014 + cos(uv.y * 11.0 - t * 8.0) * 0.008;
	float wave_y = sin(uv.x * 18.0 + t * 12.0 + scroll_velocity.y * t) * 0.012;
	vec2 warped_uv = clamp(uv + vec2(wave_x, wave_y) * dist_scale * below_line, vec2(0.001), vec2(0.999));

	vec4 tex = texture(TEXTURE, warped_uv);

	// Stage 1 — Char / glow pre-stage: darkens paint into hot scorched red-amber from underside upward.
	float bottom_heat = 0.35 + 0.65 * v_down;
	float char_amt = clamp(char_progress, 0.0, 1.0) * bottom_heat;
	vec3 scorched = mix(tex.rgb, tex.rgb * vec3(0.48, 0.24, 0.18), char_amt * 0.65);
	vec3 red_heat = magma_tint.rgb * vec3(1.15, 0.62, 0.32);
	vec3 heated_rgb = mix(scorched, red_heat, clamp(char_amt * 0.52 + pow(submerge_fraction, 1.4) * 0.35, 0.0, 0.85));

	// Stage 2 — Molten waterline meniscus glow & bottom-up submerge dissolve.
	float meniscus = (1.0 - smoothstep(0.0, 0.16, abs(v_down - wavy_cut))) * smoothstep(0.0, 0.06, submerge_fraction) * (1.0 - smoothstep(0.92, 1.0, submerge_fraction));
	vec3 incandescent = vec3(1.85, 1.12, 0.38);
	vec3 final_rgb = mix(heated_rgb, incandescent, clamp(meniscus * 0.82 + below_line * 0.45, 0.0, 1.0));

	float dissolve = smoothstep(wavy_cut - 0.03, wavy_cut + 0.09, v_down) * smoothstep(0.0, 0.06, submerge_fraction);
	float full_sink_fade = 1.0 - smoothstep(0.94, 1.0, submerge_fraction);
	float final_alpha = tex.a * (1.0 - dissolve) * full_sink_fade;

	COLOR = vec4(final_rgb, final_alpha);
}
