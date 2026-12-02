shader_type canvas_item;

// Re-draws a vehicle's body art over the character inside a window (see VehicleDriverRig).
// Dark pixels (window frame, outlines, pillars) come back fully opaque so they stay in front of the
// character; light pixels (the painted glass) only add a soft tint, so the character reads as being
// behind the glass.

uniform float glass_alpha : hint_range(0.0, 1.0) = 0.3;
// x: pixels darker than this are fully opaque; y: pixels brighter than this get glass_alpha.
uniform vec2 frame_lum = vec2(0.2, 0.45);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	float a = mix(1.0, glass_alpha, smoothstep(frame_lum.x, frame_lum.y, lum));
	COLOR = vec4(c.rgb, c.a * a);
}
