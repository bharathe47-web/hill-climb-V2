shader_type canvas_item;

// Alpha semicircle clip shader for the translucent glass highlight layer.
uniform float bottom_softness : hint_range(0.005, 0.1) = 0.018;
uniform float cutoff_v : hint_range(0.4, 0.65) = 0.535;

void fragment() {
	vec4 tex = texture(TEXTURE, UV) * COLOR;
	float mask = smoothstep(cutoff_v + bottom_softness, cutoff_v - bottom_softness, UV.y);
	COLOR = vec4(tex.rgb, tex.a * mask);
}
