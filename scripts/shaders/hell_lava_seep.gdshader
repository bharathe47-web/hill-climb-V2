shader_type canvas_item;

// Lightweight Mobile-safe viscous magma shimmer for rock-face lava drips.
// Expects UV.x centered across stream width (~0.5 at spine, 0/1 at cooled crust rims)
// and UV.y carrying world-scaled flow distance + per-seep phase offset.
uniform float flow_speed : hint_range(0.0, 2.0) = 0.24;
uniform float shimmer_amount : hint_range(0.0, 0.4) = 0.14;

void fragment() {
	float dist_from_center = abs(UV.x - 0.5) * 2.0; // 0.0 at spine -> 1.0 at cooled rim
	float core_mask = 1.0 - smoothstep(0.05, 0.72, dist_from_center);

	// Slow downward viscous magma pulse + subtle internal vein ripple
	float flow_wave = sin(UV.y * 2.2 - TIME * flow_speed * 6.283185);
	float fine_ripple = sin(UV.y * 5.3 - TIME * flow_speed * 9.5 + UV.x * 4.0);
	float pulse = 1.0 + (flow_wave * 0.65 + fine_ripple * 0.35) * shimmer_amount * core_mask;

	vec3 col = COLOR.rgb * pulse;
	// Subtle warm amber-orange inner heat boost along flowing core beads
	float core_boost = max(0.0, flow_wave) * shimmer_amount * 0.45 * core_mask;
	col += vec3(core_boost * 0.9, core_boost * 0.38, core_boost * 0.04);

	COLOR = vec4(col, COLOR.a);
}
