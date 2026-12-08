shader_type canvas_item;

// Purple Gem Crystal Shield Dome shader (180-degree semicircular dome).
// Clips cleanly along the flat ground chord (UV.y == 0.5) while preserving the
// upper semicircular violet gemstone dome, facet pattern, neon rim, and shimmer.

uniform sampler2D facet_tex : repeat_enable, filter_linear_mipmap;

uniform vec4 deep_violet : source_color = vec4(0.28, 0.05, 0.58, 1.0);
uniform vec4 gem_purple : source_color = vec4(0.62, 0.16, 0.94, 1.0);
uniform vec4 neon_magenta : source_color = vec4(0.95, 0.30, 1.0, 1.0);
uniform vec4 rim_highlight : source_color = vec4(1.0, 0.72, 1.0, 1.0);

uniform float dome_opacity : hint_range(0.0, 1.0) = 0.0;
uniform float center_transparency : hint_range(0.0, 1.0) = 0.13;
uniform float facet_scale : hint_range(0.5, 4.0) = 1.85;
uniform float shimmer_speed : hint_range(0.0, 3.0) = 0.72;
uniform float flash_boost : hint_range(0.0, 2.0) = 0.0;

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	if (base.a <= 0.004 || dome_opacity <= 0.004) {
		COLOR = vec4(0.0);
	} else {
		// Normalized coordinates inside the circle (-1..1), upper semicircle is p.y <= 0.0.
		vec2 p = (UV - vec2(0.5)) * 2.0;
		float r = clamp(length(p), 0.0, 1.0);

		// Hard-clean anti-aliased clip along the flat bottom chord (p.y = 0.0).
		float semi_mask = smoothstep(0.015, -0.015, p.y);
		if (semi_mask <= 0.001) {
			COLOR = vec4(0.0);
		} else {
			float edge_factor = smoothstep(0.28, 0.94, r);
			float arc_rim_band = smoothstep(0.82, 0.92, r) * (1.0 - smoothstep(0.955, 1.0, r));
			// Crisp glowing base chord line along p.y == 0 inside the semicircle radius.
			float base_rim_band = exp(-pow(p.y * 22.0, 2.0)) * (1.0 - smoothstep(0.88, 0.98, abs(p.x)));

			// Spherical dome warp for crystal facet pattern.
			float dome_curve = 1.0 + 0.48 * dot(p, p);
			vec2 facet_uv = p * 0.5 * facet_scale * dome_curve + vec2(0.5);

			vec4 f1 = texture(facet_tex, facet_uv + vec2(TIME * 0.011, -TIME * 0.007));
			vec4 f2 = texture(facet_tex, facet_uv * 0.66 - vec2(TIME * 0.009, TIME * 0.005));

			float raw1 = f1.r * f1.a;
			float raw2 = f2.r * f2.a;
			float facet_val = clamp(raw1 * 0.95 + raw2 * 0.50, 0.0, 1.0);
			float facet_lines = smoothstep(0.10, 0.44, facet_val);
			float facet_sharp = smoothstep(0.28, 0.70, facet_val);

			// Smooth diagonal shimmer sweep + gentle pulse.
			float wave_pos = mod(TIME * shimmer_speed, 3.4) - 1.7;
			float diag = p.x * 0.74 + p.y * 0.56;
			float shimmer_band = exp(-pow((diag - wave_pos) * 3.0, 2.0));
			float pulse = 0.93 + 0.07 * sin(TIME * 2.5);

			float tex_rim = pow(clamp(base.r, 0.0, 1.0), 1.45);
			vec3 col = mix(deep_violet.rgb, gem_purple.rgb, edge_factor * 0.76 + facet_lines * 0.34);
			col += neon_magenta.rgb * facet_lines * (0.58 + 0.65 * edge_factor);
			col += rim_highlight.rgb * facet_sharp * 0.56;
			col += rim_highlight.rgb * shimmer_band * (0.16 + 0.78 * facet_lines);

			float rim_mix = clamp(tex_rim * 0.82 + arc_rim_band * 0.80 + base_rim_band * 0.72, 0.0, 1.0);
			vec3 rim_col = mix(neon_magenta.rgb, rim_highlight.rgb, max(arc_rim_band, base_rim_band) * 0.82 + shimmer_band * 0.18);
			col = mix(col, rim_col * 1.24, rim_mix);
			col += rim_highlight.rgb * flash_boost * (0.42 + 0.58 * tex_rim);

			float interior_alpha = center_transparency + facet_lines * 0.28 + facet_sharp * 0.18 + shimmer_band * facet_lines * 0.18;
			float rim_alpha = clamp(tex_rim * 0.84 + arc_rim_band * 0.80 + base_rim_band * 0.75, 0.0, 0.95);
			float alpha = mix(interior_alpha, rim_alpha, max(edge_factor, base_rim_band * 0.85));
			alpha = clamp(alpha + flash_boost * 0.24, 0.0, 1.0) * base.a * dome_opacity * pulse * semi_mask;

			COLOR = vec4(col, alpha);
		}
	}
}
