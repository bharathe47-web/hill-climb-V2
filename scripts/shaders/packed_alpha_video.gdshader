shader_type canvas_item;
render_mode blend_premul_alpha;

// Plays a "packed alpha" video: Godot's Theora videos have no alpha channel, so each frame
// stores the colour (premultiplied over black) in its TOP half and the alpha mask as greyscale
// in its BOTTOM half. This recombines them into a properly transparent image with no black box.
// Draw the video in a rect with the aspect of ONE half (e.g. 16:9 for a 960x1080 packed video).

// Alpha below this is treated as fully transparent (removes faint compression noise).
uniform float alpha_floor : hint_range(0.0, 0.2) = 0.03;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;
// Half a texel of the packed texture height, keeps bilinear filtering from bleeding across halves.
uniform float half_texel_y = 0.000463;

void fragment() {
	vec2 uv_color = vec2(UV.x, min(UV.y * 0.5, 0.5 - half_texel_y));
	vec2 uv_alpha = vec2(UV.x, max(UV.y * 0.5 + 0.5, 0.5 + half_texel_y));
	vec3 color = texture(TEXTURE, uv_color).rgb;
	float a = texture(TEXTURE, uv_alpha).r;
	a = clamp((a - alpha_floor) / (1.0 - alpha_floor), 0.0, 1.0);
	// Premultiplied colour can never exceed its alpha: clamps chroma noise in transparent areas.
	color = min(color, vec3(a));
	COLOR = vec4(color, a) * opacity;
}
