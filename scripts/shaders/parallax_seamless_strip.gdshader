shader_type canvas_item;
render_mode blend_mix;

// Eliminates horizontal wrap seams on mirrored ParallaxLayer landscape strips (x=0 <-> x=1)
// and feathers the top rectangular alpha edge cleanly into sky/haze without touching painted art.

uniform float seam_blend_width : hint_range(0.01, 0.16) = 0.095;
uniform float sun_crest_boost : hint_range(0.0, 0.25) = 0.045;

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	float w = max(0.005, seam_blend_width);

	if (UV.x < w || UV.x > (1.0 - w)) {
		float dist_norm = UV.x < w ? (1.0 - UV.x / w) : (1.0 - (1.0 - UV.x) / w);
		dist_norm = clamp(dist_norm, 0.0, 1.0);
		float wrap_u = clamp(1.0 - UV.x, 0.0, 1.0);
		vec4 opp = texture(TEXTURE, vec2(wrap_u, UV.y));

		// Case 1: One border has an alpha-feathered fade/cutoff while the partner is solid -> mirror-fill smoothly
		if (base.a < 0.85 && opp.a > base.a + 0.04) {
			float fill_w = smoothstep(0.0, 1.0, dist_norm);
			base = mix(base, opp, fill_w);
		} else if (base.a > 0.25 && opp.a > 0.25) {
			// Case 2: Both borders opaque -> symmetric 50/50 join at u=0 and u=1 so left(0) == right(1)
			float sym_w = smoothstep(0.0, 1.0, dist_norm) * 0.5;
			base = mix(base, opp, sym_w);
		}
	}

	// Feather top 5.5% border alpha so translucent upper sky strips never draw a rectangular horizontal cutoff line
	float top_feather = smoothstep(0.0, 0.055, UV.y);
	float final_a = base.a * top_feather;

	// Subtle sunlit upper-edge bloom on opaque art crests matching Endless's atmospheric depth
	float crest_lift = (1.0 - smoothstep(0.14, 0.56, UV.y)) * sun_crest_boost * final_a;
	vec3 rgb = clamp(base.rgb + vec3(1.0, 0.94, 0.82) * crest_lift, 0.0, 1.0);
	COLOR = vec4(rgb, final_a) * COLOR;
}
