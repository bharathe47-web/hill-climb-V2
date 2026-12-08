shader_type canvas_item;
render_mode blend_add;

// Additive semicircle clip shader for outer dome glow & rim pulse layers.
uniform float bottom_softness : hint_range(0.005, 0.15) = 0.04;
uniform float cutoff_v : hint_range(0.4, 0.65) = 0.5;

void fragment() {
	vec4 tex = texture(TEXTURE, UV) * COLOR;
	float mask = smoothstep(cutoff_v + bottom_softness, cutoff_v - bottom_softness * 0.35, UV.y);
	COLOR = vec4(tex.rgb, tex.a * mask);
}
